"""Master instrumental WAV originals as loopable, level-matched Battle Brothers OGG Vorbis.

Raw masters stay out of the public mod. Uses numpy, ffmpeg with libvorbis.
Run from repo root with python -B tools/wx_score.py jiuwei or with no arguments for all.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import subprocess

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / 'art/wx_huajuan'
OUT = RAW / 'wx_drafts'
SR = 44100
# Clip-in, clip-out (None = through end), length of overlap, integrated mix level.
SCORES = {
    'jiuwei': (0.0, None, 1.82, -17.8),
    'xingtian': (0.0, None, 1.78, -17.4),
}


def run(args, data=None):
    return subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-loglevel', 'info', *args],
                          input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)


def decode(src):
    return np.frombuffer(run(['-i', str(src), '-vn', '-ar', str(SR), '-ac', '2',
                              '-f', 'f32le', '-']).stdout, '<f4').reshape(-1, 2).copy()


def pcm():
    return ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', 'pipe:0']


def meters(data, level):
    result = run([*pcm(), '-af', f'loudnorm=I={level}:TP=-2.5:LRA=8:print_format=json',
                  '-f', 'null', '-'], data).stderr.decode('utf-8', 'replace')
    return json.loads(result[result.rindex('{'):result.rindex('}')+1])


def master(name):
    OUT.mkdir(exist_ok=True, parents=True)
    start, end, overlap, level = SCORES[name]
    src = RAW / f'wx_{name}.wav'
    target = OUT / f'wx_{name}.ogg'
    original = decode(src)
    song = original[round(start*SR):None if end is None else round(end*SR)].copy()
    n = round(SR*overlap)
    assert 0 < n < len(song) // 4
    tail = song[-n:]
    # Wrap the reverb *under* the attack. A full crossfade would erase the
    # first pluck. The final encoded frame then meets the next reverb sample.
    phase = np.linspace(0, np.pi/2, n, dtype='<f4')
    head = np.sin(np.minimum(phase * min(165., overlap/.012), np.pi/2))
    song[:n] = song[:n]*head[:, None] + tail*np.cos(phase[:,None])**2
    song = np.ascontiguousarray(song[:-n], dtype='<f4')
    data = song.tobytes()
    first = meters(data, level)
    opts = (f'loudnorm=I={level}:TP=-2.5:LRA=8:linear=true:measured_I={first["input_i"]}'
            f':measured_LRA={first["input_lra"]}:measured_TP={first["input_tp"]}'
            f':measured_thresh={first["input_thresh"]}:offset={first["target_offset"]}')
    mixed = np.frombuffer(run([*pcm(), '-af', opts, '-ar', str(SR), '-ac', '2',
                               '-f', 'f32le', '-'], data).stdout,'<f4').reshape(-1, 2).copy()
    # Rejoin any gain mismatch caused by dynamic loudness processing.
    if np.max(abs(mixed[-1]-mixed[0]))>.004:
        k = round(SR*.022)
        mixed[-k:] += np.linspace(0,1,k)[:,None]*(mixed[0]-mixed[-1])
    assert np.isfinite(mixed).all()
    run([*pcm(), '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '4.25',
         '-fflags', '+bitexact', '-flags:a', '+bitexact', '-y', str(target)], mixed.tobytes())
    delivered = decode(target)
    meter = meters(delivered.tobytes(), level)
    delta = float(np.max(abs(delivered[0]-delivered[-1])))
    assert abs(len(delivered) - len(song)) < .2*SR
    assert float(meter['input_tp']) < -1 and abs(float(meter['input_i'])-level) < 1.1
    assert delta < .015, 'audible loop seam, check overlap'
    print(json.dumps(dict(track=name, seconds=round(len(delivered)/SR,3), lufs=meter['input_i'],
                          lra=meter['input_lra'], peak=meter['input_tp'], join=round(delta,6),
                          source=hashlib.sha256(src.read_bytes()).hexdigest(),
                          output=hashlib.sha256(target.read_bytes()).hexdigest())))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('tracks', nargs='*')
    args = parser.parse_args()
    for key in args.tracks or SCORES:
        master(key)
