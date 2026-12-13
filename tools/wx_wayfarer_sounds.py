"""Original play cues for the Eight Methods and the travelling companies."""
import wave

import numpy as np
import wx_soundstage as stage
from wx_soundstage import (AUDIO, ROOT, SR, air, echo, export_effect, grit, line,
                           peak, resonance, ring, strike, thump, times, wind)

RITUAL = ROOT / 'mod_wuxia' / 'sounds' / 'wx_ritual'
PREVIEW = ROOT / 'dist' / 'wx_sihai' / 'wx_行功与故交.wav'


def breath():
    t = times(.64)
    # The attack and the sound of an opening already occupy the high end.
    # Leave the first 30 ms for the hit, then lift the short pulse underneath it.
    y = .38 * wind(t, .022, .32, 225, 510, .64)
    y += .36 * thump(t, .138, 109, .078, .6)
    y += .31 * air(t, 164, 570) * strike(t, .103, .11, .024)
    y += .28 * resonance(t, .142, 195.998, .115, [(1., 1.), (.64, 1.501), (.14, 2.99)], .022)
    return y


def counter():
    t = times(.55)
    y = .47 * wind(t, .002, .194, 610, 95, .85)
    y += .6 * thump(t, .109, 82, .063, .84)
    y += .38 * grit(t, .095, .055, 9, 1720, .005)
    y += .3 * ring(t, .109, 342., .062, (1, 1.71, 3.14, 5.3))
    return y


def pendant():
    t = times(.91)
    # Two jade discs meet as the knot is tightened.
    y = .27 * wind(t, .01, .24, 924, 447)
    for at, hz, strength in ((.136, 1174.66, .55), (.179, 879.7, .69)):
        y += strength * resonance(t, at, hz, .114, [(.34, 1.), (.16, 2.62), (.086, 4.68)])
        y += .22 * thump(t, at, 322, .019, 1.5)
    y += .43 * resonance(t, .166, 146.83, .206, [(.6, 1.), (.32, 2.004), (.22, 3.006), (.14, 5.09)], .009)
    return y


def barter():
    t = times(1.18)
    # A bundled pack slides, bumps the table and sets a few fittings rattling.
    drag = line(t, [(0,0),(.05,.29),(.1,.097),(.24,.44),(.373,.21),(.399,0)])
    y = (air(t, 122, 711) + .52 * air(t, 1530, 7360)) * drag * (.89 + .76 * air(t, 10, 102))
    y += .78 * thump(t, .369, 96, .059, 1.11)
    y += .41 * thump(t, .463, 188, .031, .36)
    y += .25 * grit(t, .377, .38, 16, 1200, .016)
    for at, hz, volume in ((.399,641,.48),(.44,817,.33),(.52,904,.3),(.65,944,.17),(.716,460,.13)):
        y += volume * ring(t, at, hz, .061, (1, 1.34, 1.86, 2.62))
    return y


def cups():
    t = times(1.87)
    # Two heavy stoneware bowls, with a short open fifth at the handshake.
    y = .24 * wind(t, 0., .21, 480, 278)
    for at, hz, v in ((.20,733.,.65),(.213,982.,.59),(.283,710.,.18)):
        y += v * resonance(t, at, hz, .151, [(.54,1), (.13,1.022), (.18,2.727), (.077,4.52)])
        y += .19 * ring(t, at, 347., .053, (1, 2.08, 5.34))
    y += .39 * thump(t, .192, 170, .051, 1.05)
    y += .21 * thump(t, .701, 125, .037, 1.2)
    for at, pitch, v in ((.208,98,.62),(.266,146.832,.57),(.373,246.94,.32),(.552,293.664,.31)):
        y += v * resonance(t, at, pitch, .38, [(.32,1),(.21,2.006),(.12,3.016),(.062,5.03),(.041,7.114)], .006)
    return echo(y, [(.125,.084), (.231,.093)])


def main():
    stage.rng = np.random.default_rng(482642)
    cues = [
        ('choose_breath', pendant, RITUAL, -10.5), ('breath_flow', breath, AUDIO, -10.1),
        ('breath_turn', counter, AUDIO, -9.7), ('way_barter', barter, RITUAL, -7.3),
        ('cross_cups', cups, RITUAL, -8.5),
    ]
    mix = []
    for name, make, folder, level in cues:
        export_effect(name, make(), target=level, folder=folder)
        with wave.open(str(folder / ('wx_' + name + '.wav')), 'rb') as f:
            mix.extend((np.zeros(round(.19 * SR)), np.frombuffer(f.readframes(f.getnframes()), '<i2')))
    PREVIEW.parent.mkdir(exist_ok=True, parents=True)
    with wave.open(str(PREVIEW),'wb') as f:
        f.setparams((1, 2, SR, 0, 'NONE', ''))
        f.writeframes(np.rint(peak(np.concatenate(mix)) * 26104.).astype('<i2').tobytes())


if __name__ == '__main__':
    main()
