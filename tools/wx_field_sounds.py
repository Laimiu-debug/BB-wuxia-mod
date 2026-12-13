"""Generate the company's short action cues in the engine's 44.1 kHz mono format."""
import wave
import numpy as np
import wx_soundstage as stage
from wx_soundstage import (
    AUDIO, ROOT, SR, air, echo, export_effect, grit, line, osc, peak, resonance,
    strike, thump, times, wind,
)


def crossing():
    # Near heel, leather sling and a more distant answer in the other foot.
    t = times(.56)
    y = .22*wind(t, 0, .19, 820, 210) + .31*wind(t, .087, .213, 385, 1080)
    for at, weight, hz in [(.048, .78, 144), (.211, 1.0, 102)]:
        y += weight * (.74*thump(t, at, hz, .045, .48)
                       + .3*grit(t, at+.005, .14, 13, 2180, .012))
        for off, tone in ((.002, 530), (.017, 736), (.082, 1120)):
            y += weight * resonance(t, at+off, tone, .036,
                                     [(.077,1),(.072,2.72),(.05,4.31),(.048,4.4)])
    return y


def challenge():
    # A short double beat on stretched hide. A lower, broad temple gong
    # follows the second beat, leaving the character's own voice uncovered.
    t = times(.79)
    y = np.zeros_like(t)
    for at, root, strength in ((.016, 131., .54), (.143, 82., 1.0)):
        y += strength * (.79*thump(t, at, root, .08, 1.32)
                         + .11*grit(t, at, .06, 7, 450))
        y += strength * resonance(t, at, root, .102,
                                   [(.25,1),(.19,1.592),(.12,2.14),(.094,2.92),(.076,3.64)])
    y += resonance(t, .141, 294., .151, [(.15,1),(.115,1.486),(.1,1.53),(.071,3.16),(.043,4.06)], .012, -.001)
    y += .19*wind(t, .021, .34, 425, 270)
    return echo(y, [(.078,.064),(.118,-.043)])


def step():
    t = times(.46)
    slip = line(t, [(0,0),(.027,.7),(.079,.20),(.155,.54),(.178,.4),(.215,0)])
    cloth = air(t, 350, 1340) + .51*air(t, 1520, 7730)
    y = .62*slip*cloth*(1+.51*air(t,22,62))
    y += .21*grit(t,.004,.094,14,1750,.006) + .49*wind(t,.006,.255,1470,428)
    y += .41*thump(t,.201,162,.035,.42) + .21*grit(t,.206,.105,16,1020,.005)
    return y


def signal():
    # A breathy two-note bamboo call, D to A. The body of the call ends
    # early to leave room for the next person's hit.
    t = times(.59)
    y = .11*air(t, 500, 6200)*strike(t,.003,.031,.005)
    for at, hz, dur, strength in ((.011, 587.33, .101, .82),(.119, 880., .187, .75)):
        u = np.clip((t-at)/dur, 0, 1)
        breath = np.maximum(0,np.sin(u*np.pi))**.68 * (1+.18*air(t,5,31))
        freq = hz*(1 - .19*np.exp(-18*u) - .023*u**5 + .0023*air(t,8,48))
        flute = .81*osc(freq) + .12*osc(freq*2.002) + .043*osc(freq*3)
        y += strength*breath*(.48*flute + .35*air(t,hz*.76,hz*1.2) + .17*air(t,1430,5800))
    return echo(y, [(.119,.127),(.186,.075)])


def draw():
    t = times(.33)
    return .51*wind(t, 0, .222, 1850, 236) + .36*wind(t,.02,.129, 660, 300) + .095*grit(t,.011,.102,9,960,.007)


def crack():
    # One clear downbeat. Splinters arrive at irregular intervals, without
    # repeating the impact or the existing keyed cue for a successful relay.
    t = times(.49)
    y = .96*thump(t, .005, 88, .063, 1.05)
    for at, root, weight in ((.008,214,.59),(.024,508,.26),(.045,808,.19),(.113,600,.1),(.167,1210,.055)):
        wood = resonance(t, at, root, .036, [(1,1),(.46,2.61),(.3,3.18),(.23,5.21)], .0007)
        snap = air(t,495,9780) * strike(t,at,.012,.0004)
        y += weight*(.64*wood + 1.82*snap)
    y += .22*grit(t, .01, .237, 19, 1340, .009)
    return y


def study():
    # The cord slides across a scroll, a wooden end taps the table and an
    # open fifth from a low plucked string hangs briefly in the room.
    t = times(1.14)
    pull = line(t, [(0,0),(.057,.3),(.081,.11),(.174,.85),(.227,.07),(.286,.27),(.33,0)])
    y = pull*(.47*air(t,230,1170) + .24*air(t,1500,7800))*(1+.7*air(t,30,156))
    y += .32*thump(t,.261,193,.041,1.0) + .14*grit(t,.26,.048,13,1640,.004)
    for at, root, strength in ((.242,146.832,.88),(.299,219.997,.69)):
        y += strength * resonance(t, at, root, .267, [(.21,1),(.18,2.004),(.081,3.008),(.066,4.012),(.06,5.04),(.04,7.08)], .0023, .00035)
    return echo(y, [(.053, .089),(.115,.046)])


def main():
    stage.rng = np.random.default_rng(700452)
    table = [('team_cover',crossing,-6.3), ('team_challenge',challenge,-6.9),
             ('team_swing',draw,-8.3), ('team_press',crack,-5.6),
             ('team_step',step,-8.1), ('team_signal',signal,-11.7), ('study',study,-9.6)]
    voice = {}
    for name, synth, level in table:
        folder = AUDIO if name != 'study' else ROOT/'mod_wuxia/sounds/wx_ritual'
        export_effect(name, synth(), level, folder=folder)
        with wave.open(str(folder/('wx_'+name+'.wav')), 'rb') as stream:
            voice[name] = np.frombuffer(stream.readframes(stream.getnframes()), '<i2') / 32768.
    out = ROOT/'dist/wx_tongpao/wx_同袍与寻艺.wav'
    out.parent.mkdir(parents=True,exist_ok=True)
    mix = np.zeros_like(times(7.18))
    for when, name in ((.15,'team_cover'), (1.12,'team_challenge'), (2.23,'team_swing'),
                       (2.39,'team_press'), (3.35,'team_step'), (4.16,'team_signal'), (5.31,'study')):
        onset = round(when*SR)
        mix[onset:onset+len(voice[name])] += voice[name]
    with wave.open(str(out), 'wb') as stream:
        stream.setparams((1, 2, SR, 0, 'NONE', ''))
        stream.writeframes(np.rint(peak(mix)*26500).astype('<i2').tobytes())


if __name__ == '__main__':
    main()
