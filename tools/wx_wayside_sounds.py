"""Six short location ambiences and a cloth catch for a rescue. No downloaded audio."""
import wave
import numpy as np
import wx_soundstage as stage
from wx_soundstage import (ROOT, SR, TAU, times, air, osc, band, echo, export_effect,
                           resonance, ring, thump, strike, wind, peak)

RITUAL = ROOT / "mod_wuxia/sounds/wx_ritual"
LANDS = ("ferry", "herbs", "forge", "tower", "well", "stage")
OUT = ROOT / "dist/wx_shanlu"


def fade(t, lead=.11, tail=.58):
    return np.minimum(1., t / lead) * np.minimum(1., (t[-1] - t) / tail)**1.3


def hiss(t, lo, hi, speed, gain=.7):
    return air(t, lo, hi) * (1 + gain * air(t, 1, speed))


def running_water(t, splash, length, notes, freq):
    # Each bubble is a quickly rising resonance with a band-limited surface contact.
    y = np.zeros_like(t)
    rng = stage.rng
    for _ in range(notes):
        start = splash + length * rng.uniform()**1.4
        window = round(SR*start)
        end = min(window + round(SR*.073), len(t))
        if end <= window:
            continue
        u = t[window:end] - t[window]
        hz = freq * rng.uniform(.63, 3.25)
        phase = TAU * hz * (u + 2.7*u*u)
        y[window:end] += (np.sin(phase) + .25*rng.normal(size=len(u))) * (
            strike(u, 0, rng.uniform(.006,.021), attack=.001) * rng.uniform(.08,1) / np.sqrt(hz))
    return .57*peak(y) + .82*hiss(t, 640,6500,27) * strike(t,splash,length*.51,.04)


def wood(t, at, f):
    return .77*resonance(t, at, f, .036, [(1,1),(.61,2.38),(.33,4.12)], .0005) + .5*thump(t, at, f*.43, .045)


def ferry():
    t = times(3.35)
    blanket = .50*hiss(t, 92, 550, 4) + .21*hiss(t, 1600, 10400, 21)
    y = blanket + .30*running_water(t,0,3.25,380,1250)
    for a, amp in [(.08,.64),(.90,1.0),(2.11,.69)]:
        y += amp*(hiss(t, 94,1200,16)*strike(t,a,.26,.076) + .66*running_water(t,a+.12,.68,80,425))
    # The sampan rocks against the side of the jetty. A wet rope squeaks.
    y += .66*wood(t,.39,222) + .42*wood(t,.56,181)
    creak = osc(456 + 52*np.sin(t*16) + 11*np.sin(t*58) + 21*air(t,9,63))
    y += .21*creak*strike(t,.55,.28,.095)*(.69+.85*air(t,5,90))
    return y*fade(t)


def herbs():
    t = times(3.17)
    y = .24*hiss(t, 240,5100,12)*(.5+np.sin(t*3.6)**2) + .16*hiss(t,61,425,5)
    y += .39*running_water(t,0,3.02,260,920)
    for a, length, hz, drop in [(.29,.22,2140,-380),(.55,.13,1880,466),(.80,.22,2120,-620),(1.96,.28,1660,-430),(2.23,.16,1500,150)]:
        u = np.clip((t-a)/length,0,1)
        note = osc(hz+drop*u+105*np.sin(u*5.21)+27*np.sin(39*u)+air(t,53,131)*12)
        y += (.134 if a<1 else .078)*np.sin(u*np.pi)**2*note
    # Basalt mortar and rustle of a bamboo sieve, with space around the birds.
    for a in (1.17,1.53,1.81):
        y += .43*wood(t,a,295) + .18*ring(t,a,783,.081,(1,2.81,4.66))
    y += .24*wind(t,1.75,.67,1880,615,.6)
    return echo(y,[(.081,.12),(.174,.10),(.249,.064)])*fade(t)


def forge():
    t = times(3.03)
    y = .20*hiss(t,61,680,7) + .12*hiss(t,1600,12700,41) + .34*running_water(t,0,2.91,230,690)
    # A flat plate has short, strongly inharmonic modes. Keep the impacts
    # low and dry so the sustained caravan bells stay easy to recognise.
    for a, strength, f in ((.15,1,277),(.39,.37,397),(.94,.89,256),(1.11,.41,370)):
        y += strength*(.67*thump(t,a,129,.071) + .26*resonance(t,a,f,.119,
            [(1,1),(.77,1.43),(.67,2.73),(.42,4.29),(.35,5.37)],.0007) + .24*ring(t,a,1405,.109))
        y += strength*.71*peak(hiss(t,355,12100,100)*strike(t,a,.036,.0007))
        y += strength*.17*ring(t,a+.023,2343,.16,(1,1.36,2.43))
    y += .32*wind(t,1.24,.64,1000,290,.78)
    y += .65*hiss(t,1750,13300,32)*strike(t,1.78,.40,.023)
    y += .24*running_water(t,1.76,.57,60,875)
    return y*fade(t)


def tower():
    t = times(3.82)
    y = .21*hiss(t,62,350,7) + .13*hiss(t,385,2800,11)
    y += .20*wind(t,0,3.74,430,153,.34)
    for a,f,level in ((.18,86,.85),(.68,87,.61),(1.51,81,1.)):
        for dt,vol in ((0,1),(.24,.15),(.39,.068),(.67,.043)):
            env = strike(t,a+dt,.5,.002)
            age = np.maximum(t-a-dt,0)
            main = osc(f*(1+.33*np.exp(-age/.028)-.09*age))*env
            shell = resonance(t,a+dt,f,.36,[(1,1.52),(.65,2.06),(.49,2.67),(.29,3.35)],.0015,.0045)
            y += vol*level*(.53*main+.21*shell)
        y += level*(.68*thump(t,a,95,.11) + .15*wood(t,a+.008,294))
    y += .06*wind(t,2.26,.79,650,231)
    return y*fade(t,.04,.98)


def well():
    t = times(3.51)
    y = .25*hiss(t,119,365,9)+.15*wind(t,.03,3.44,327,215,.38)
    for a, f, vol in ((.24,671,1),(.38,905,.53),(.91,670,.68),(1.18,1067,.37),(2.5,687,.25)):
        y += vol*(.19*resonance(t,a,f,.65,[(.9,1),(.65,2.29),(.57,3.08),(.25,4.2)],.002)
                  + .20*ring(t,a,f*1.4,.18,(1,1.82,3.18)))
    splash = running_water(t,1.57,.93,110,453)
    y += .26*wood(t,1.445,211) + .71*echo(splash,[(.039,.32),(.077,.2),(.104,.18),(.162,.14)])
    return y*fade(t)


def stage_play():
    t = times(3.0)
    y = .24*hiss(t,102,598,15)
    # Jingju-style wooden clappers and a bending xiaoluo. No melodic cell from the score.
    for a,f,g in ((.13,812,.48),(.31,840,.34),(.60,826,.52),(1.05,452,.27),(1.17,558,.31)):
        y += g*(wood(t,a,f)+.39*wood(t,a+.014,f*1.25))
    y += .59*thump(t,.63,158,.093) + .73*thump(t,1.32,126,.11)
    for a,v in ((.69,.4),(1.34,1.)):
        age = np.maximum(0,t-a)
        for i,(ratio,level) in enumerate(((1,.24),(1.57,.14),(2.37,.115),(2.97,.084),(4.25,.045))):
            bend = 581*ratio*(1-.20*np.exp(-age/.145)) + (1.5+i)*np.sin(t*(22+i))
            y += v*level*osc(bend)*strike(t,a,.45/(1+.25*i),.006)
        y += .20*ring(t,a,1013,.33)+.22*hiss(t,1450,9500,60)*strike(t,a,.16)
    for a in (1.87,1.95,2.17,2.24,2.42):
        y += .25*hiss(t,490,4650,40)*strike(t,a,.052,.0019)
    return echo(y,[(.061,.17),(.108,.13),(.216,.097)])*fade(t,.045,.54)


def main():
    stage.rng = np.random.default_rng(192711)
    mix = []
    for name, make, level in zip(LANDS, (ferry, herbs, forge, tower, well, stage_play), (-9.,-10.,-8.,-7.,-10.,-8.)):
        export_effect("place_"+name, make(), level, RITUAL)
        with wave.open(str(RITUAL / ("wx_place_"+name+".wav")), "rb") as f:
            mix.extend([np.frombuffer(f.readframes(f.getnframes()),"<i2"), np.zeros(round(.18*SR),"<i2")])
    t = times(.67)
    tag = .38*wind(t,.01,.235,790,390) + .37*thump(t,.134,151,.074)
    tag += .36*resonance(t,.16,610,.18,[(1.,1),(.6,1.74),(.35,3.6)]) + .17*ring(t,.204,937,.142)
    export_effect("guard_return", tag, -9.8)
    OUT.mkdir(exist_ok=True,parents=True)
    with wave.open(str(OUT/"wx_山河六声.wav"),"wb") as f:
        f.setparams((1,2,SR,0,"NONE",""))
        f.writeframes(np.concatenate(mix).tobytes())


if __name__ == "__main__":
    main()
