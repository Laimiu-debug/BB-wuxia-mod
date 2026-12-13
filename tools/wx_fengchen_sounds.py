"""Nine original, short diegetic cues. No recordings, MIDI, or network assets."""
import wave

import numpy as np

import wx_soundstage as stage
from wx_soundstage import (ROOT, SR, times, line, osc, peak, air, strike,
                           wind, grit, thump, resonance, echo, export_effect)
from wx_wayside_sounds import RITUAL, fade, running_water, hiss, wood

OUT = ROOT / "dist/wx_fengchen"


def silk(t, start, seconds):
    u = np.clip((t-start)/seconds, 0, 1)
    weave = hiss(t, 210, 650, 45) + .68*hiss(t, 1300, 7200, 73)
    return peak(weave*np.sin(u*np.pi)**1.65*(1+.26*np.sin(88*u-34*u*u)))


def cup(t, at, hz, tail):
    return resonance(t, at, hz, tail, [(1,1),(.54,1.033),(.39,2.64),(.16,4.77)], .0006)


def boats():
    t = times(2.14)
    ripple = (.45*hiss(t, 87, 530, 7)+.25*hiss(t, 750, 4600, 12))
    y = .37*ripple + .46*running_water(t, .07, 1.9, 196, 860)
    # The paddle taps the gunwale, enters the water, pulls, and drips.
    y += .63*wood(t, .15, 192) + .24*wood(t, .236, 244)
    y += .68*wind(t, .17, .69, 530, 86)
    y += .9*running_water(t, .37, .58, 254, 322)
    y += .6*running_water(t, 1.18, .55, 45, 752)
    return y*fade(t, .09, .5)


def screen():
    t = times(1.64)
    y = .3*silk(t, 0, .38)
    for a, weight, f in [(.114,.68,366),(.29,.55,321),(.442,.96,345),(.84,.8,322)]:
        y += weight*(wood(t,a,f)+.63*wood(t,a+.013,f*1.16))
    y += .32*cup(t,.39,879,.13) + .41*cup(t,.842,879,.22)
    y += .65*thump(t,.456,103,.13)+.86*thump(t,.85,82,.167)
    return echo(y, [(.061,.14),(.114,.086)])*fade(t,.06,.38)


def drum():
    t = times(2.36)
    y = np.zeros_like(t)
    for a, amp in [(.11,1.),(.59,.56),(.755,.86)]:
        y += amp*(.82*thump(t,a,69,.238,1.22)+.32*wood(t,a+.007,190)
                  +.45*resonance(t,a,87,.245,[(1,1),(.5,1.54),(.42,2.12),(.15,3.37)]))
    y = echo(y,[(.087,.19),(.186,.18),(.427,.12),(.54,.11),(.63,.082),(.83,.08)])
    return (y+.18*wind(t,.2,2.1,376,110))*fade(t,.069,.68)


def orchid():
    t = times(2.1)
    y = .19*hiss(t, 130, 620, 7)+.22*hiss(t,1150,5700,12)
    y += .63*silk(t,.012,.52)+.42*silk(t,.49,.33)+.33*grit(t,.24,.56,26,1360)
    # A bird call heard across the valley. A descending reply from farther away.
    for a, hz, shift, gain in [(.326,1740,550,.23),(.535,2260,-690,.28),(1.22,1815,-483,.12)]:
        pitch = line(t, [(a,hz-170),(a+.03,hz+105),(a+.081,hz+shift*.34),(a+.162,hz+shift)])
        env = np.sin(np.pi*np.clip((t-a)/.171,0,1))**1.6
        y += gain*osc(pitch+18*np.sin(t*185)+14*air(t,6,31))*env
    return echo(y,[(.09,.155),(.163,.114),(.255,.1)])*fade(t,.16,.61)


def caravan():
    t = times(2.41)
    y = .31*wind(t, 0, 2.39, 430, 127)
    for a, hz, gain in [(.13,558,.75),(.244,554,.25),(.715,738,.59),(1.31,558,.32),(1.48,742,.19)]:
        y += gain*(.42*resonance(t,a,hz,.361,[(1,1),(.36,1.015),(.38,2.81),(.24,4.93),(.1,6.2)])
                   +.31*wood(t,a,hz*.62)+.18*grit(t,a,.034,5,1280))
    return echo(y,[(.128,.11),(.218,.072)])*fade(t,.07,.56)


def paper():
    t = times(1.89)
    y = .33*wind(t,.022,1.81,420,240)
    # Scissors close twice. A little procession of paper slips lifts off.
    for a, amp in [(.12,.85),(.36,.96)]:
        y += amp*(.38*silk(t,a-.084,.112)+.57*grit(t,a,.081,24,1630)
                  +.5*wood(t,a,624)+.15*cup(t,a+.002,1210,.038))
    for i in range(5):
        a = .55+i*.184
        y += (.76-.095*i)*(silk(t,a,.162)+.49*grit(t,a+.056,.084,16,1890,.007))
    return y*fade(t,.041,.45)


def wing():
    t = times(1.46)
    y = .61*silk(t,0,.41)+.48*silk(t,.22,.47)
    for a,hz in [(.34,664),(.513,883)]:
        y += .22*wood(t,a,455)+.48*cup(t,a,hz,.219)+.17*running_water(t,a+.038,.16,21,992)
    y += .64*wood(t,.72,180)+.38*wood(t,.798,246)
    return y*fade(t,.053,.4)


def jade():
    t = times(1.44)
    y = .42*silk(t,0,.46)+.27*silk(t,.38,.3)
    # Two short, closely spaced stone contacts over a low wooden tabletop.
    for at, hz in [(.22,1210),(.412,907)]:
        y += .22*wood(t,at,492)+.25*cup(t,at,hz,.145)+.14*cup(t,at+.014,hz*1.39,.104)
        y += .26*thump(t,at,186,.072)
    y += .44*wood(t,.588,155)+.19*silk(t,.63,.56)
    return echo(y,[(.083,.12)])*fade(t,.052,.41)


def unwrap():
    t = times(.91)
    y = .63*silk(t,0,.28)+.74*silk(t,.232,.54)
    y += .62*grit(t,.167,.132,24,1250,.009)+.49*grit(t,.29,.27,33,1780,.008)
    y += .6*wood(t,.242,373)+.31*wood(t,.61,205)
    return y*fade(t,.042,.19)


def main():
    stage.rng = np.random.default_rng(315920)
    RITUAL.mkdir(exist_ok=True,parents=True)
    OUT.mkdir(exist_ok=True,parents=True)
    pieces = []
    cues = [('tales_'+fn.__name__,fn) for fn in (boats,screen,drum,orchid,caravan,paper)]
    cues += [('pact_wing',wing), ('pact_jade',jade), ('open_pack',unwrap)]
    for key, make in cues:
        x = make()
        export_effect(key, x, -8.2 if make not in (orchid,caravan,jade) else -10., RITUAL)
        with wave.open(str(RITUAL / ('wx_'+key+'.wav')), 'rb') as f:
            pieces.append(f.readframes(f.getnframes()))
    with wave.open(str(OUT / "wx_江湖拾声.wav"), 'wb') as f:
        f.setparams((1, 2, SR, 0, 'NONE', ''))
        f.writeframes(bytes(round(SR*.21)*2).join(pieces))


if __name__ == '__main__':
    main()
