"""Original street and costume sounds, built only from procedural instruments."""
import wave

import numpy as np
import wx_soundstage as stage
from wx_soundstage import (ROOT, SR, times, line, osc, air, strike, wind, grit,
                           thump, resonance, echo, export_effect)
from wx_wayside_sounds import RITUAL, fade, running_water, hiss, wood
from wx_fengchen_sounds import silk, cup

OUT = ROOT / "dist/wx_chaosheng"


def skin(t, at, root, decay):
    return (thump(t, at, root, decay, 1.54)
            + .38*resonance(t, at+.004, root*1.4, decay*.71, [(1,1),(.61,1.45),(.35,2.05)])
            + .21*hiss(t,210,1084,130)*strike(t,at,.031))


def river():
    t = times(2.23)
    # Wet hemp pulls tight, the pulley catches and the boat noses ashore.
    y = .73*running_water(t,.03,1.93,242,483)+.38*hiss(t,71,406,6)
    for start, hz, grip in [(.14,330,.57),(.68,400,.81)]:
        rub = osc(hz + 33*np.sin(t*27)+19*air(t,11,77))
        y += grip*(.31*rub+silk(t,start,.43))*strike(t,start,.171,.052)
        y += grip*.92*wood(t,start+.308,hz*.56)
    y += .59*wind(t,.95,.69,325,105)+.56*thump(t,1.3,92,.26)
    y += .8*running_water(t,1.28,.62,79,319)
    return y*fade(t,.05,.42)


def hamlet():
    t = times(1.81)
    # Grain rattles across a reed mat. Two full sacks hit the floor.
    y = .26*hiss(t,127,1620,14)
    for start, w in [(.02,.89),(.57,.73)]:
        y += w*silk(t,start,.54)
        y += .85*w*grit(t,start+.035,.46,131,1490,.006)
        y += .82*w*thump(t,start+.306,88,.117)
        y += .4*w*wood(t,start+.356,187)
    y += .54*grit(t,1.02,.52,65,853,.009)
    return y*fade(t,.044,.3)


def fort():
    t = times(2.42)
    # A gust, a flare of tinder, and a single answering watch drum.
    y = .64*wind(t,0,1.08,327,74)+.52*hiss(t,59,308,5)
    y += .46*grit(t,.41,1.3,96,754,.01)
    y += .74*wind(t,.46,.78,690,92)+.34*wood(t,.4,144)
    y += .84*skin(t,.71,79,.22)+1.17*skin(t,1.24,66,.4)
    return echo(y,[(.117,.21),(.315,.1)])*fade(t,.14,.55)


def peak():
    t = times(2.65)
    # Bridge planks recede underfoot. A bronze eave bell rings in the mist.
    y = .21*hiss(t,105,1420,6)+.24*wind(t,.08,1.5,422,92)
    for i, at in enumerate([.117,.387,.691,.963,1.313]):
        y += (1-i*.119)*(.72*wood(t,at,189+25*(i%2))+.39*silk(t,at,.18))
    y += .23*resonance(t,.66,586.2,.72,[(1,1),(.42,1.5),(.23,2.13),(.11,3.71)])
    y += .17*cup(t,1.168,880,.46)
    return echo(y,[(.14,.15),(.29,.084)])*fade(t,.04,.42)


def oasis():
    t = times(2.32)
    y = .53*silk(t,0,.68)+.77*grit(t,.04,.55,161,863,.007)
    y += .36*cup(t,.236,315,.17)+.31*cup(t,.414,376,.21)
    y += .34*thump(t,.428,114,.17)
    y += .93*running_water(t,.47,1.34,307,633)+.72*running_water(t,.84,.97,181,1080)
    y += .31*hiss(t,97,560,16)*strike(t,.53,.42,.11)
    return y*fade(t,.05,.39)


def city():
    t = times(2.17)
    y = .57*silk(t,0,.46)+.41*grit(t,.37,1.33,60,1770,.004)
    for a,f,loud in [(.142,98,.77),(.32,109,.58),(.52,77,.97),(.99,92,.69),(1.197,74,1.05)]:
        y += loud*skin(t,a,f,.177)+.46*wood(t,a+.035,266)
    y += .35*resonance(t,.541,266,.24,[(1,1),(.47,1.54),(.35,2.29),(.11,4.75)])
    y += .41*resonance(t,1.222,220,.43,[(1,1),(.51,1.47),(.29,2.18),(.22,4.09)])
    return echo(y,[(.084,.13),(.135,.08)])*fade(t,.031,.42)


def tally():
    t = times(.94)
    y = .6*silk(t,.03,.29)+wood(t,.182,276)+.96*wood(t,.322,181)
    y += .45*thump(t,.333,93,.1)+.16*cup(t,.413,661,.141)
    return y*fade(t,.035,.18)


def feast():
    t = times(1.75)
    y = .38*silk(t,.04,.33)+.54*wood(t,.29,165)
    for at,f,w in [(.15,493,.58),(.257,583,.59),(.547,442,.71),(.76,586,.63)]:
        y += w*cup(t,at,f,.19)+.18*cup(t,at+.013,f*1.43,.092)
    y += .64*running_water(t,.88,.56,64,1012)+.44*wood(t,1.21,198)
    return echo(y,[(.054,.17)])*fade(t,.046,.26)


def light():
    t = times(1.63)
    y = .45*silk(t,0,.37) + .23*wood(t,.13,469)
    for at,hz,w in [(.105,392,.42),(.296,587.33,.49),(.401,659.25,.21),(.54,783.991,.25)]:
        y += w*resonance(t,at,hz,.31,[(1,1),(.26,2.004),(.13,3.013),(.07,4.7)],.008)
    return echo(y,[(.055,.14),(.113,.091)])*fade(t,.017,.45)


def knot():
    t = times(.843)
    y = .72*silk(t,0,.34)+.67*silk(t,.216,.315)
    y += .43*wood(t,.39,383)+.37*cup(t,.393,797,.104)+.29*cup(t,.461,975,.083)
    return y*fade(t,.036,.169)


def master():
    t = times(2.12)
    # Gong - zhi - gong on open strings against the closing brass clasp.
    y = .85*silk(t,0,.38)+.63*skin(t,.19,78,.23)+.55*cup(t,.38,731,.21)
    for at,hz,w in [(.164,146.83,.94),(.309,220,.63),(.487,293.66,.72),(.5,73.416,.49)]:
        y += w*resonance(t,at,hz,.47,[(1,1),(.48,2.001),(.27,3.01),(.15,5.1),(.08,6.22)],.005)
    return echo(y,[(.084,.18),(.182,.095),(.322,.075)])*fade(t,.032,.55)


if __name__ == '__main__':
    stage.rng = np.random.default_rng(2149679)
    RITUAL.mkdir(parents=True,exist_ok=True)
    OUT.mkdir(parents=True,exist_ok=True)
    parts = []
    for make in [river,hamlet,fort,peak,oasis,city,tally,feast,knot,master,light]:
        key = ('silk_' if make in [knot,master] else 'tide_') + make.__name__
        export_effect(key, make(), -9.6 if make in [feast,knot,peak] else -8., RITUAL)
        with wave.open(str(RITUAL / ('wx_'+key+'.wav')), 'rb') as f:
            parts.append(f.readframes(f.getnframes()))
    with wave.open(str(OUT/'wx_六地回响.wav'), 'wb') as f:
        f.setparams((1,2,SR,0,'NONE',''))
        f.writeframes(bytes(round(SR*.22)*2).join(parts))
