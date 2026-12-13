"""Build the separate, reversible two-track option. Never writes to a game folder."""
from __future__ import annotations

import json
from pathlib import Path
import subprocess
import zipfile
from wx_stage import build, digest

ROOT = build.ROOT
AUDIO = ROOT / 'art' / 'wx_huajuan' / 'wx_drafts'
OUTPUT = ROOT / 'dist' / 'wx_qa' / 'wx_music' / 'mod_wx_journey_music.zip'


def make():
    files = {'scripts/!mods_preload/wx_journey_music.nut': Path(__file__).with_name('wx_journey_music.nut')}
    for key in ('wx_wanren', 'wx_dujiang'):
        source = AUDIO / (key + '.ogg')
        stream, = json.loads(subprocess.check_output([
            'ffprobe', '-v', 'error', '-show_entries', 'stream=codec_name,sample_rate,channels,duration',
            '-of', 'json', str(source)]))['streams']
        if (stream['codec_name'], int(stream['sample_rate']), stream['channels']) != ('vorbis', 44100, 2):
            raise ValueError('Expected 44.1 kHz stereo Vorbis')
        subprocess.run(['ffmpeg', '-v', 'error', '-xerror', '-i', str(source), '-f', 'null', '-'], check=True)
        files['music/' + source.name] = source
        print(key, stream['duration'])
    if OUTPUT.resolve() != OUTPUT:
        raise ValueError('Unexpected path')
    OUTPUT.parent.mkdir(exist_ok=True, parents=True)
    with zipfile.ZipFile(OUTPUT, 'w') as arc:
        for name, path in files.items():
            arc.writestr(zipfile.ZipInfo(name), path.read_bytes())
    with zipfile.ZipFile(OUTPUT) as arc:
        if arc.namelist() != list(files) or any(arc.read(k) != p.read_bytes() for k, p in files.items()):
            raise ValueError('Unexpected archive contents')
    print(digest(OUTPUT), OUTPUT)


if __name__ == '__main__':
    make()
