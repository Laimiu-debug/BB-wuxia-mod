"""Short original paper, stamp, bamboo and porcelain sounds for city visits.
Run python -B tools/wx_road_sounds.py. All layers are generated locally.
"""
from pathlib import Path
import wave

import numpy as np

from wx_soundstage import SR, air, export_effect, grit, line, peak, resonance, strike, thump, times

ROOT = Path(__file__).resolve().parents[1]
DIR = ROOT / 'mod_wuxia/sounds/wx_ritual'


def paper():
    # The leading edge catches the thumb, the sheet bows, then two
    # opposite corners drop onto the rest of the folio.
    t = times(.52)
    bend = line(t, [(0, 0), (.012, .2), (.05, .06), (.106, .41), (.165, 1),
                    (.20, .38), (.227, .63), (.261, .12), (.34, .2), (.385, 0)])
    fold = air(t, 500, 2550) * (1 + .5*air(t, 25, 117)) + .42*air(t, 2470, 10700)
    y = .8*fold*bend + .2*grit(t, .007, .084, 25, 2560, .006)
    y += air(t, 185, 680)*strike(t, .099, .085, .027)
    for start, gain in ((.214, .45), (.256, .31), (.311, .19)):
        y += gain*strike(t, start, .02, .0015)*(air(t, 900, 6500)+air(t, 250, 900))
    return y


def stamp():
    # Stone lands flat on folded paper, followed by a small wooden table resonance.
    t = times(.46)
    y = .19*air(t, 840, 5700)*strike(t, .005, .041, .009)
    y += .58*thump(t, .065, 128, .046, .7)
    y += .65*resonance(t, .063, 153, .041, [(1, 1), (.7, 1.64), (.41, 3.78), (.17, 6.56)])
    y += .18*grit(t, .061, .028, 12, 1240, .0031)
    y += .11*air(t, 560, 3200)*strike(t, .201, .041, .014)
    return y


def table(bowl):
    t = times(.91 if bowl else .60)
    y = np.zeros_like(t)
    # Two short, inharmonic taps. Each pair is slightly staggered.
    for k, at in enumerate((.031, .213 if bowl else .159)):
        f = (1032, 861)[k]
        body = resonance(t, at, f, .018, [(1, 1), (.61, 2.72), (.24, 5.05), (.21, 6.92)], .00027)
        other = resonance(t, at+.0028, f*.79, .013, [(.62, 1), (.39, 2.7), (.16, 4.16)], .00034)
        y += (.7 if k == 0 else 1.0)*(body + other + .93*air(t, 570, 9620)*strike(t, at, .007, .00035))
        y += .19*thump(t, at+.0006, 274, .018)
    if bowl:
        y += resonance(t, .214, 1288, .129, [(.23, 1), (.16, 1.021), (.066, 2.57), (.04, 4.72)], .00066)
        y += .09*air(t, 170, 2800)*strike(t, .279, .065, .025)
    else:
        y += .12*air(t, 520, 2500)*strike(t, .012, .048)
    return y


def main():
    DIR.mkdir(parents=True, exist_ok=True)
    layers = [('leaf_turn', paper(), -10.5), ('letter_seal', stamp(), -8),
              ('bamboo_taps', table(False), -8), ('teacup', table(True), -8)]
    demo = []
    for name, samples, db in layers:
        export_effect(name, samples, db, folder=DIR)
        with wave.open(str(DIR / ('wx_' + name + '.wav')), 'rb') as f:
            demo.append(np.frombuffer(f.readframes(f.getnframes()), dtype='<i2'))
    out = ROOT / 'dist/wx_story/wx_at_the_inn.wav'
    out.parent.mkdir(exist_ok=True, parents=True)
    silence = np.zeros(round(.55*SR), dtype='<i2')
    audio = np.concatenate([segment for take in demo for segment in (silence, take)] + [silence])
    with wave.open(str(out), 'wb') as f:
        f.setparams((1, 2, SR, 0, 'NONE', ''))
        f.writeframes(np.rint(peak(audio.astype('float64'))*26500).astype('<i2').tobytes())


if __name__ == '__main__':
    main()
