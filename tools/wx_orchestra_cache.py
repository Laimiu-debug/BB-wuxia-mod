"""Verify or fetch the CC0 VSCO 2 CE single-note bank for the original music studies.

No network without --download. Source and permission statement:
https://versilian-studios.com/vsco-community/
"""
import argparse
import concurrent.futures
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import time
import urllib.parse
import urllib.request

BASE = Path(__file__).resolve().parents[1] / 'dist/wx_qa/wx_orchestra'
REV = '440300901dfe9275fd84e0b7763af1f8443ae62e'
MANIFEST = '063247b8720a999d52cb38fc89489739ed2543af8ddaecc723034cb381b8b0c2'
parts={'horn':'Brass/F Horn/sus','brass':'Brass/Tenor Trombone/sus','tuba':'Brass/Tuba/sus',
       'vn':'Strings/Violin Section/susVib','va':'Strings/Viola Section/susvib','vc':'Strings/Cello Section/susvib',
       'vcs':'Strings/Cello Section/spic','vns':'Strings/Violin Section/Spic',
       'harp':'Strings/Harp','fl':'Woodwinds/Flute/susvib','reed':'Woodwinds/Oboe/Sus',
       'trumpet':'Brass/Trumpet/sus'}
hits=['bdrum_f_1','bdrum_ff_1','bdrum3_fff_1','bdrum_muted_ff_1','tenor_f_1','tenor_ff_1','tenor_fff_2','tenor_mf_1',
'crash_hit_ff_loose','crash_hit_ff_tight','susp_hit_hardmall_mf','gong_hit_f','gong_hit_ff','gong_roll_medium_f']

def instrument_set(download):
    tree_file = BASE / 'wx_instruments.json'
    if tree_file.resolve() != tree_file:
        raise ValueError('Unexpected bank directory')
    if not tree_file.exists():
        if not download:
            raise SystemExit('Bank missing. Use --download to cache its 165 samples (267 MiB).')
        url = f'https://api.github.com/repos/sgossner/VSCO-2-CE/git/trees/{REV}?recursive=1'
        with urllib.request.urlopen(url, timeout=35) as response:
            data = response.read(8 << 20)
    else:
        data = tree_file.read_bytes()
    tree = json.loads(data)
    if tree['sha'] != REV or tree.get('truncated'):
        raise ValueError('Wrong tree revision or truncated manifest')
    selected = {}
    for f in tree['tree']:
        path = PurePosixPath(f['path'])
        if path.suffix.lower() != '.wav' or f['type'] != 'blob':
            continue
        if path.stem in hits or re.fullmatch('Timpani[1245]_Hit_v[34]_rr1_Sum',path.stem):
            selected['perc/'+path.stem] = (0, f)
            continue
        for name, folder in parts.items():
            if str(path.parent) != folder:
                continue
            pitch = re.search(r'(?:^|_)([A-G][#b]?-?\d+)(?:_|\.)', path.name)
            if not pitch:
                continue
            vel = re.search(r'_v(\d+)', path.stem)
            key = name+'/'+pitch[1]
            strength = int(vel[1]) if vel else 1
            if key not in selected or strength > selected[key][0]:
                selected[key] = (strength, f)
    if hashlib.sha256(json.dumps(selected, sort_keys=True).encode()).hexdigest() != MANIFEST:
        raise ValueError('Unrecognized sample list')
    if not tree_file.exists():
        BASE.mkdir(parents=True, exist_ok=True)
        tree_file.write_bytes(data)
    return selected


def retrieve(key, descriptor, download):
    if not re.fullmatch(r'[a-z]+/[A-Za-z0-9_#-]+', key):
        raise ValueError(key)
    file = BASE / (key + '.wav')
    if file.resolve() != file:
        raise ValueError('Unexpected sample path')
    def matches(b):
        prefix = ('blob %d\0' % len(b)).encode()
        return (len(b) == descriptor['size'] and b[:4] == b'RIFF' and b[8:12] == b'WAVE'
                and hashlib.sha1(prefix + b).hexdigest() == descriptor['sha'])
    if file.exists():
        if matches(file.read_bytes()):
            return True
        print('Check local file before replacing:', key)
        return False
    if not download:
        print('Missing', key)
        return False
    url = f'https://raw.githubusercontent.com/sgossner/VSCO-2-CE/{REV}/' + urllib.parse.quote(descriptor['path'])
    file.parent.mkdir(exist_ok=True)
    for retry in range(3):
        try:
            with urllib.request.urlopen(url, timeout=35) as response:
                b = response.read(descriptor['size'] + 1)
            if not matches(b):
                raise ValueError('Sample hash mismatch: ' + key)
            with file.open('xb') as fp:
                fp.write(b)
            return True
        except OSError as err:
            if retry == 2:
                print('Failed',key,err)
                return False
            time.sleep(1 + retry)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--download', action='store_true')
    args = ap.parse_args()
    selected = instrument_set(args.download)
    size = sum(f['size'] for _, f in selected.values()) / 2**20
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        done = sum(pool.map(lambda key: retrieve(key, selected[key][1], args.download), selected))
    print(f'Verified {done}/{len(selected)} VSCO 2 CE wave files, {size:.1f} MiB')
    if done != len(selected):
        raise SystemExit(1)


if __name__ == '__main__':
    main()
