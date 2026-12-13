"""万里同灯 · a procession, six lamps and the river below the old city.

An original F gong tune in two antiphonal choirs, using the project's CC0
single notes, generated percussion, and a modeled double reed. No recorded
phrase or previously rendered song is sampled. Run with wx_overture's bank.
"""
from pathlib import Path
import shutil

import numpy as np
import wx_overture as band
from wx_overture import play, bow, finger, bamboo, bell, drum, roll, stroke, strike, open_sky
from wx_ridges import sheng, read_bar, xun
from wx_tianfeng import zheng, ripples

ROOT = Path(__file__).resolve().parents[1]
# Sixteenth-note counts. A skyline call on 6 5 3 2, then the first arrival
# back on the root. Dotted pickups belong to strings, reeds answer on the beat.
PROLOGUE = [
    'P c6 d2 14 24', 'B 34 14 d4 12 22', 'S 54 32 22 c6 d2', 'F 18 -3 c1 12 32',
]
PARADE = [
    'F 53 61 52 32 24 32 12', 'B d6 12 26 12', 'F c3 d1 12 22 36 52', 'S 26 12 22 -2 32 52',
    'B 66 52 32 22 34', 'F 16 c2 d4 12 32', 'S 22 32 54 32 22 d2 c2', 'F 110 -2 32 52',
]
DANCE = [
    'D 64 32 52 62 52 34', 'B 13 21 32 52 34 12 22', 'G 52 32 22 12 d4 12 22', 'S c8 22 32 52 32',
    'F 14 54 62 52 32 12', 'B 23 31 22 12 d6 12', 'G 22 12 d2 c2 g4 a2 c2', 'S d6 c2 -4 g2 a2',
]
FERRY = [
    'F c6 a2 c4 14', 'B d6 c2 a4 f2 g2', 'S g3 a1 c4 d2 c2 g4', 'P a8 -2 c2 d2 12',
    'B 36 22 14 d4', 'D c4 a4 d6 12', 'G g6 a2 c4 d2 c2', 'S g8 -2 a2 c2 d2',
]
BRIDGE = [
    'B 14 d4 12 22 34', 'F 58 32 22 14', 'G 26 12 22 32 54', 'S 22 32 54 62 52 34',
    'D 68 32 12 32 52', 'B A6 62 54 32 22', 'G 14 d2 12 22 32 52 62', 'S 54 -2 22 32 52 62 A2',
]
RIVER_OF_LIGHT = [
    'F A6 62 52 32 54', 'B 63 A1 B4 A6 62', 'F 54 32 22 18', 'S 212 32 52',
    'B 66 52 32 22 34', 'F A6 52 32 52 62 A2', 'S B4 A2 62 54 32 22', 'F 18 -2 c2 32 52',
    'B A6 62 A4 B4', 'P A4 54 32 52 64', 'G 54 32 22 14 d2 12', 'S 28 32 22 d2 c2',
]
LIGHTS_OUT = [
    'F 54 62 52 34 14', 'B d6 c2 16 22', 'S c4 d2 12 24 32 22', 'F 116',
]
TUNE = PROLOGUE + PARADE + DANCE + FERRY + BRIDGE + RIVER_OF_LIGHT + LIGHTS_OUT
TEMPO = [
    78,81,86,88, 100,104,106,103,106,108,106,101, 111,114,114,111,114,114,108,93,
    76,78,80,77,82,84,86,84, 89,91,95,96,99,102,105,103, 99,103,104,100,105,106,104,99,98,96,92,88,
    84,81,73,61,
]
ARC = [
    (0,-1.),(1.8,-1.25),(3.5,-.56),(4.,.31),(8.,.46),(11.5,-.12),(12.,.21),
    (16.,.54),(19.6,-1.51),(21.,-1.94),(25.,-1.08),(28.,-.77),(31.,.01),
    (34.,.41),(35.36,-.26),(36.,1.06),(40.,1.16),(43.5,.39),(44.,1.13),
    (46.,1.04),(48.,.39),(50.,-.12),(52.,-1.6),
]
FIVE = (41,43,45,48,50,53,55,57,60,62,65,67,69,72,74,77,79)


def reed(p,d,n,v,lip,side):
    """Suona section. Settle from the fingering below. Air pressure opens the bell."""
    sr = band.SR
    dur = band.clock(p+d)-band.clock(p)
    t = np.arange(int((dur+.064)*sr))/sr
    f = 440*2**((n-69)/12)
    shade = np.clip(t/(dur+.02),0.,1.)
    z = np.sin(2*np.pi*(5.17*t+.24*t**2))*np.clip(4*(t-.09),0.,1.)
    bend = lip*np.exp(-21*t) + .145*z-.16*np.exp(-26*np.maximum(dur-t,0))
    if d>1.45:
        # A single upward turn near the release, not a constant trill.
        bend += (3 if (n-5)%12 in (4,9) else 2)*.95*np.exp(-((t-dur*.77)/.028)**4)
    ph = np.cumsum((2*np.pi*f/sr)*np.exp2((bend+.031)/12))
    voice = np.zeros_like(t)
    for k in range(1,min(23,int(9150/f))):
        h = k*f
        color = 1.0 + 1.9*np.exp(-((h-1420)/520)**2) + 1.45*np.exp(-((h-2810)/830)**2)
        voice += np.sin(k*ph+.14*k)*color*(1 if k%2 else .83)/k**1.02
    s = .125*np.tanh(.93*voice)+.036*voice
    breath = band.tone_filter(band.noise.standard_normal(len(t)),2200,7000)
    a = (.85+.12*np.sin(np.pi*shade)+.075*z)*np.sin(np.minimum(1.,t/.039)*1.571)
    a *= np.cos(np.clip((t-dur+.082)/.146,0,1)*1.571)**2
    band.mono('suona',p,d,n,v,(s+breath*(.008+.033*np.exp(-39*t)))*a,side)


def floor(i,ch,body,brass):
    p = 4*i
    a,b,c,d,e = ch
    mode = 'rise' if i%4 in (2,3) else 'norm'
    for desk, pitch, volume, place, t in [
        ('vc',a,.82,.14,.02), ('vc',b,.47,-.23,.009), ('va',c,.46,-.33,.005),
        ('vn',e,.43,-.46,.027), ('vn',d+12,.32,.38,.05)
    ]:
        play(desk,p+t,3.91,pitch,volume*body,place,mode=mode,take=int(place<-.21))
    if brass:
        play('horn',p,3.77,c,.58*brass,-.42,mode=mode)
        play('tuba',p+.024,3.86,a,.5*brass,.04)
        play('brass',p+.033,3.8,b,.51*brass,.31,mode='rise')
    if i in (1,4,8,12,15,18,24,28,30,32,33,36,39,40,42,44,46,49,51):
        sheng(p+.025,3.56,c,.61*body,-.38)
        sheng(p+.062,3.46,e,.46*body,.41)


def footsteps(i,ch,v):
    p = 4*i
    a,b,c,d,e = ch
    # Keep a bass answer to every long note, give an eighth to the plucked
    # strings, and leave some space at the end of each line.
    notes = (b,c,d,e,d,c,e,d) if i%2==0 else (c,d,e,d,b,d,c,d)
    accents = (0,3,6) if i%2==0 else (0,2,4,7)
    for j,n in enumerate(notes):
        at=p+j*.5
        strong=j in accents
        if j==7 and i%4==3: continue
        if strong:
            play('vcs',at,.47,a if j in (0,4) else b,.85*v,.21)
            play('vns',at+.01,.41,n+12,.55*v,-.43)
            if 11<i<19: stroke(at,.78*v)
        else:
            play('vns',at+.01,.3,n if n>=60 else n+12,.34*v,-.44)
        if strong or 12<=i<=18:
            finger(at+.022,.53,n,v*(.67 if strong else .38),side=.54,down=strong)
        if j in (0,4):
            zheng(at+.038,c if j==0 else d,.65*v,-.38,1.95,.072)
    drum(p,1.12*v)
    if i%2==0:
        strike('tenor_f_1',p+1.08,.41*v,.31,1.8,.51)
        drum(p+1.54,.54*v,-1,1)
        drum(p+3,.68*v,1)
    else:
        strike('tenor_ff_1',p+1.1,.42*v,-.32,-1.4,.72)
        drum(p+2.,.66*v,0,1)
        if i%4==1:
            strike('tenor_f_1',p+3,.39*v,.39,2.3,.52)
            stroke(p+3.54,v*.72)


def procession(i,notes):
    p = 4*i
    verse = i<4 or 20<=i<28
    peak = 36<=i<48
    height = 10 if 20<=i<28 else 5
    last = None
    for n,d in notes:
        if n is None:
            p += d
            continue
        accent = d>=.72 or last is None
        heat = (1 if accent else .83)*(.98 if peak else .92)
        slide = -.91 if last is None else -1.8 if n-last>=4 and d>=1 else -.14
        high = n+12 if n<64 else n
        low = n-12 if n>=66 else n
        if verse:
            # A single voice with a plucked response. Flute over the water.
            xun(p,d,low,.72*heat)
            zheng(p,n,.83*heat,.41,2.14,.63 if d>1.28 else .06)
            if i not in (0,1,23):
                bamboo(p+.023,d-.02,high,1.04*heat,last is None,gong=height)
                play('fl',p+.037,d-.02,high,.57*heat,.32,mode='sing')
            if i in (0,1,23,24,25,26,27):
                bow(p+.007,d,n,1.03*heat,slide,d>1.3,-.12,height)
            if i<4:
                play('horn',p+.014,d,low,heat*.91,.23,mode='sing')
                play('vn',p,d,n,.73*heat,-.4,mode='sing')
        elif i>=48:
            bow(p,d,n,heat*.99,slide,False,.03,height)
            play('vc',p+.013,d,low-12,heat*.64,.3,mode='sing')
            zheng(p+.021,n,heat*.86,.39,2.9,.19)
            if i in (48,49): bamboo(p+.032,d-.03,high,.95*heat,False,gong=height)
            if i in (50,51): xun(p+.019,d,low,heat*.7)
        else:
            bow(p+.004,d,n if n<78 else n-12,heat*.93,slide,i in (7,10,15,28,33,40,46),-.19,height)
            play('vn',p,d,n,.87*heat,-.44,bend=-slide*.27,mode='sing')
            if (i<12 or i>=28) and (i not in (29,31) or accent):
                play('horn',p+.011,d,low,.91*heat,.29,bend=.16,mode='sing')
                play('vc',p+.018,d,low-12,.54*heat,.16,mode='sing')
            if peak:
                play('va',p+.013,d,low,.61*heat,-.13,mode='sing')
                if accent:
                    play('trumpet',p+.029,d,low,.46*heat,.04,mode='sing')
                    play('brass',p+.028,d,low-12,.42*heat,.34,mode='sing')
            if i in (4,5,6,7,10,11,14,15,18,19,28,29,32,33,36,38,39,41,42,44,46):
                bamboo(p+.039,d-.037,high,.88*heat,last is None,gong=5)
                play('fl',p+.041,d-.04,high,.59*heat,.42,mode='sing')
            if i in (8,9,12,13,16,17,30,31,34,35,37,40,43,44,45,47):
                reed(p+.015,d-.011,low if n>76 else n,heat*(.84 if i<20 else .65),slide,.1)
                play('reed',p+.024,d-.02,low,.59*heat,.2,mode='sing')
            if 12<=i<20 or i in (8,9,34,39,42,46):
                finger(p+.005,d,low,.82*heat,-.42,accent)
                if d>1.:
                    zheng(p+.067,n,.92*heat,.52,d+.4,.52)
        last=n
        p+=d


def bridge_drums(i):
    """Two replies flanking the road, one at a time."""
    p = i*4
    # Entrance and the two turns of the lantern parade.
    if i in (0,2,3,7,11,15,19,27,31,35,39,43,47,50):
        strike('gong_hit_f',p+.019,.73 if i in (0,35,43) else .39,-.4,-3.2,4.36)
    if i in (0,2,3,20,21,22,24,25,26,48,49,50,51): return
    full = .88 if 4<=i<19 or 35<i<48 else .57
    if i%2==0:
        strike('crash_hit_ff_tight',p+.021,.32*full,.51,3.7,.88)
        strike('tenor_fff_2',p+1.52,.62*full,-.38,2.47,.55)
        stroke(p+2.715,full*.63)
        strike('tenor_f_1',p+2.81,.5*full,-.41,3.1,.41)
        strike('crash_hit_ff_tight',p+3.036,.38*full,-.46,5.21,.69)
    elif 4<=i<19:
        stroke(p+.74,.6)
        strike('susp_hit_hardmall_mf',p+2.04,.46*full,.36,6.1,.88)
        if i%4==1:
            strike('tenor_f_1',p+2.54,.44*full,.55,1.7,.42)
            stroke(p+3.26,.78)
    if 32<=i<48:
        strike('bdrum_f_1',p+.019,.97,.15,-2.03,1.87)
        if i in (33,37,41,45): strike('bdrum_muted_ff_1',p+2.48,.71,-.28,1.3,1.17)


def reply(i):
    # Short independent flute answers above the town calls. Open spaces
    # in the main tune are filled by a different desk on the opposite bank.
    response = {
        0: (2.,[(2,72),(1,74),(1,72),(4,69)]),
        1: (1.56,[(1,65),(1,67),(4,69),(3,72)]),
        5: (2.02,[(2,62),(2,65),(4,67)]),
        7: (0.,[(2,60),(2,62),(2,65),(2,67),(4,72)]),
        11:(1.41,[(1,69),(1,72),(2,74),(2,72),(2,69),(2,67)]),
        15:(0.,[(2,65),(1,67),(1,69),(3,72)]),
        17:(2.,[(2,65),(2,67),(2,69),(2,65)]),
        23:(1.71,[(2,65),(2,67),(2,70),(2,72)]),
        27:(.59,[(3,70),(1,72),(2,74),(2,70),(2,67),(2,65)]),
        29:(0.,[(2,65),(2,67),(2,69),(2,72)]),
        31:(2.,[(2,60),(1,62),(1,65),(2,67),(2,69)]),
        35:(.12,[(2,65),(2,69),(2,72),(2,74)]),
        38:(2.,[(2,65),(2,69),(2,72),(2,74)]),
        39:(.16,[(6,72),(2,69),(2,67),(4,65)]),
        43:(1.1,[(2,65),(2,69),(2,72),(2,74),(3,77)]),
        45:(2.,[(4,72),(4,69)]),
        47:(.79,[(2,74),(2,72),(2,69),(2,67),(4,65)]),
        51:(.15,[(4,60),(2,62),(2,60),(6,53)]),
    }
    if i not in response: return
    offset, notes = response[i]
    pos = 4*i+offset
    for j,(ticks,n) in enumerate(notes):
        d=ticks*.25
        if i in (7,17,29,31,38,43,51):
            zheng(pos,n,.84,.47,1.46,.21 if j==0 else .0)
            finger(pos+.027,d,n-12,.61,.39,j%2==0)
        else:
            play('fl',pos+.026,d,n,.69,.54,mode='sing')
            bamboo(pos,d,n,.65,j==0,gong=(10 if i in (23,27) else 5))
        pos+=d


def play_score():
    for i,s in enumerate(TUNE):
        shift = 5 if 20<=i<28 else 0
        chord, line = read_bar(s,shift)
        p = 4*i
        if i<4:
            floor(i,chord,.51,.37)
            bell(p+.02,(72,74,67,65)[i],.37)
            if i%2==0: drum(p,.67)
            if i==2: roll(p+2.58,1.41,.34)
        elif i<20:
            floor(i,chord,.51 if i<12 else .43,.35 if i<12 else .24)
            footsteps(i,chord,.79 if i<12 else .72)
        elif i<28:
            floor(i,chord,.31 if i<24 else .48,0.)
            for j,q in enumerate(chord[:4]):
                zheng(p+.37*j,q,.64-.052*j,-.51,length=2.59)
            if i%2==0:
                bell(p+.06,65,.29,-.46)
                sheng(p+.14,3.67,chord[2],.29,.34)
            if i>=26: drum(p,.46)
        elif i<36:
            floor(i,chord,.68,.46)
            footsteps(i,chord,.64+.047*(i-28))
        elif i<48:
            floor(i,chord,.82,.67)
            footsteps(i,chord,1.09 if i!=43 else .62)
            if i in (36,38,40,42,44,46): bell(p+.061,chord[-1]+12,.5,.48)
        else:
            floor(i,chord,.63 if i<50 else .43,.32 if i<50 else .16)
            if i!=50: drum(p,.73 if i==48 else .57)
            if i==51:
                bell(p+.27,77,.53)
                zheng(p+.063,53,.74,.56,3.79)
        procession(i,line)
        reply(i)
        bridge_drums(i)
        if i in (3,7,11,15,19,27,31,35,39,43,47):
            span=1.96 if i in (3,27,35,43) else 1.06
            roll(p+4-span,span,.96 if i==35 else (.51 if i==19 else .71))
        if i in (3,7,11,16,27,32,35,39,43,47,50):
            ripples(p+2.47,[n+shift for n in FIVE[3:16]],.112,.83 if i in (35,43) else .59)
        if i in (4,8,12,16,28,32,36,40,44,48):
            open_sky(p,.96 if i in (4,36,44) else .54)


def render():
    assert len(TUNE)==len(TEMPO)==52
    for s in TUNE: read_bar(s,0)
    band.render(play_score,TEMPO,'wx_denghui','万里同灯',.59,ARC,-16.7)
    out = ROOT/'dist/wx_chaosheng'
    out.mkdir(exist_ok=True,parents=True)
    shutil.copyfile(band.OUT/'wx_denghui.mp3',out/'wx_万里同灯.mp3')
    shutil.copyfile(band.OUT/'wx_denghui.ogg',ROOT/'mod_wuxia/music/wx_denghui.ogg')


if __name__=='__main__':
    render()
