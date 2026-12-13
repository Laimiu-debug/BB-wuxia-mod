"""Build one self-contained offline audition from the actual encoded previews."""
import array
import base64
import json
import math
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
DRAFTS = ROOT / 'art/wx_huajuan/wx_drafts'
ART = ROOT / 'mod_wuxia/gfx/ui/screens'
OUT = ROOT / 'dist/wx_qa/wx_listen/wx_listen.html'


def embed(data, fmt='audio/mpeg'):
    return 'data:' + fmt + ';base64,' + base64.b64encode(data).decode('ascii')


def ffmpeg(*args):
    return subprocess.check_output(['ffmpeg', '-v', 'error', '-nostdin', '-xerror', *args, 'pipe:1'])


def song(key, scene):
    src = DRAFTS / (key + '.mp3')
    # 192 RMS columns from the decoded track. The audio player gets the original stereo file.
    samples = array.array('h', ffmpeg('-i', str(src), '-ar', '6000', '-ac', '1', '-f', 's16le'))
    n = len(samples)
    envelope = []
    for i in range(192):
        part = samples[n*i//192:n*(i+1)//192]
        envelope.append(math.sqrt(sum(x*x for x in part)/len(part)))
    peak = max(envelope)
    return dict(music=embed(src.read_bytes()), duration=round(n/6000, 3),
                art=embed((ART / ('wx_' + scene + '.jpg')).read_bytes(), 'image/jpeg'),
                envelope=[round(v/peak, 4) for v in envelope])


def main():
    songs = [song('wx_wanren', 'menu_bg_01'), song('wx_dujiang', 'loading_05'), song('wx_daily_mix', 'loading_08')]
    source = DRAFTS / 'wx_daily_mix.mp3'
    if abs(songs[2]['duration'] - 24) > .01:
        raise ValueError('Expected the two 12s mixes from wx_soundstage.py')
    # The 8 attacks begin 200 ms in, with 1400 ms between attacks. Trim
    # each pair identically, starting 100 ms before the first cue.
    clips = []
    for i in range(16):
        t = 12 * (i // 8) + .1 + 1.4 * (i % 8)
        clips.append(embed(ffmpeg('-i',str(source),'-ss',str(t),'-t','1.33',
                                  '-af','afade=t=in:st=0:d=0.04,afade=t=out:st=1.25:d=0.08',
                                  '-c:a','libmp3lame','-b:a','192k','-write_xing','0','-f','mp3')))
    body = Path(__file__).with_name('wx_listen.html').read_text('utf-8')
    if body.count('/*WX_AUDIO*/null') != 1 or OUT.resolve() != OUT:
        raise ValueError('Invalid template or destination')
    payload = json.dumps(dict(songs=songs, clips=clips), separators=(',', ':'))
    OUT.parent.mkdir(exist_ok=True, parents=True)
    OUT.write_text(body.replace('/*WX_AUDIO*/null', payload), encoding='utf-8')
    print('Built', OUT, [x['duration'] for x in songs], len(clips), 'clips')


if __name__ == '__main__':
    main()
