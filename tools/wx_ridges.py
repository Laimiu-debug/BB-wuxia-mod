"""云海同舟 and 千骑过关. Original related scores, one for the road and one for military encounters.

Run after populating the local VSCO 2 CE (CC0) single-note cache documented in
wx_overture.py. No recording of a song, prepared phrase or drum loop is used.
"""
import sys

import numpy as np
import wx_overture as band
from wx_overture import (play, strike, drum, roll, stroke, open_sky, finger, tremolo,
                         sweep, bell, bow, bamboo, mono, clock, SR)

# Five tones. F gong in the mountain music, D gong on the march.
NOTES = dict(zip("fgacd12356ABCE", [53,55,57,60,62,65,67,69,72,74,77,79,81,84]))
COLORS = {
    # Fundamental, supporting bass, middle, upper, top of the open sonority.
    "F": (41,48,53,57,65),
    "D": (38,45,53,57,62),
    "C": (36,43,52,55,62),
    "S": (36,43,53,55,62),
    "G": (31,43,50,58,65),
    "B": (34,41,50,57,65),
    "A": (33,45,48,55,60),
    "P": (41,48,55,60,67),
}

# 16 units per bar. The leap 1 to 5 and the answer from 6 return in the
# plainsong, on the two sides of the river and finally under the drums.
HORIZON = [
    "F f8 c4 d2 c2", "B f6 g2 a6 c2", "S d6 c2 g4 a2 g2", "F f10 -2 c2 d2",
]
BOAT = [
    "F 16 52 56 62", "D A6 62 54 34", "B 36 52 32 22 14", "S 210 -2 c2 d2",
    "F 14 22 32 54 64", "B A4 B2 A2 64 52 32", "S 26 32 12 22 d2 c2", "F 112 -2 32",
]
CLOUD = [
    "D 68 52 32 12 32", "B 54 36 22 14", "G 24 12 d2 14 24", "S 58 22 32 52 62",
    "B A6 62 54 34", "F 52 62 A4 B6 A2", "G 64 54 32 22 12 d2", "C c10 -2 a2 c2",
]
PINETOP = [
    "D d6 12 24 34", "F 58 32 22 14", "G 22 32 14 d6 12", "S c10 -4 c2",
    "B 14 32 52 66 52", "G 22 32 54 62 52 32 22", "S 52 62 A4 64 54", "C 210 32 52 62",
]
SUN = [
    "F A6 52 54 62 A2", "D C6 B2 A4 64", "B A4 64 52 32 14", "S 56 22 34 54",
    "F 34 52 62 A6 B2", "B C6 B2 A4 62 52", "S 24 54 32 22 d2 c2", "F 112 52 62",
]
DISTANT = [
    "B A6 62 54 34", "S 26 32 54 22 d2", "P 110 22 32 22", "F 116",
]
RIDGES = HORIZON + BOAT + CLOUD + PINETOP + SUN + DISTANT
TEMPO_RIVER = ([75,80,81,77] + [89,91,90,86,90,91,88,84] + [92,94,91,95,96,96,92,83]
               + [76,78,80,79,85,89,92,95] + [98,98,97,94,99,99,94,88] + [84,81,74,66])

SIGNAL = [
    "F f4 -2 c2 c4 d2 c2", "B f6 g2 a4 f4", "G g4 g2 a2 c2 d2 c4", "S c8 -2 a2 c2 d2",
]
RANKS = [
    "F 16 52 54 62 52", "D A4 62 52 36 52", "G 22 32 14 22 12 d4", "S c6 -2 c2 d2 22 d2",
    "F 12 12 52 32 54 64", "B A6 62 52 32 12 d2", "S 24 54 32 22 d2 c2", "F 110 -2 c2 d2",
]
STORM = [
    "D 62 62 32 52 64 54", "A 34 32 22 14 34", "B 52 62 A4 62 52 32 52", "C 26 52 22 12 d2 c2",
    "D d2 d2 12 32 34 54", "G 22 12 d2 12 24 54", "B 66 52 62 A2 B2 A2", "S 56 -2 52 62 32 22",
]
VOW = [
    "F 18 32 22 12 c2", "D d6 12 34 14", "B 54 62 52 32 12 d4", "S c12 -4",
    "B 14 34 58", "G 26 32 56 62", "S A4 64 52 32 22 12", "C 28 -2 c2 d2 22",
]
HORSES = [
    "D 32 32 62 52 32 52 62 A2", "B 62 52 32 12 d2 12 32 52",
    "G 22 32 52 62 A2 62 52 32", "S 24 c4 22 32 52 62",
    "B A4 A2 62 54 34", "F 52 62 A2 B2 C4 A4", "G B4 A4 62 52 32 22", "C 56 -2 52 32 22 d2",
]
PASS = [
    "F 14 54 58", "B 66 52 34 14", "S 26 32 52 32 22 d2", "F 116",
]
MARCH = SIGNAL + RANKS + STORM + VOW + HORSES + SUN + PASS
TEMPO_PASS = ([105,112,116,119] + [121,123,125,124,125,125,124,121] +
              [128,129,128,131,134,132,132,118] + [99,98,99,96,102,112,119,124] +
              [136,137,136,137,136,136,131,126] + [128,128,127,126,130,130,127,118] +
              [115,110,101,85])


def read_bar(text, shift):
    key, *words = text.split()
    line = [(None if t[0]=='-' else NOTES[t[0]] + shift, int(t[1:])/4) for t in words]
    assert sum(d for n,d in line)==4, text
    return [n+shift for n in COLORS[key]], line


def sheng(p, d, n, v, pan):
    """Soft free-reed desk. Pipe starts spread about the bellows attack."""
    duration = clock(p+d)-clock(p)
    t = np.arange(int((duration+.19)*SR), dtype=np.float32)/SR
    y = np.zeros_like(t)
    for detune, onset, amp in ((-2.7, .006,.76),(4.2, .047, .41)):
        u = np.maximum(t-onset,0.)
        f = 440*2**((n-69+detune/100)/12)
        pressure = (1-.005*np.exp(-u*16)) * (1+.0007*np.sin(27*u))
        phase = (2*np.pi*f/SR) * np.cumsum(pressure,dtype=np.float64)
        body = np.zeros_like(u)
        for k,a in ((1,.86),(2,.44),(3,.28),(4,.09),(5,.14),(6,.097),(7,.068),(9,.052)):
            body += np.sin(phase*k+.22*k) * a * (1+.81*np.exp(-((f*k-1635)/511)**2))
        gate = (1-np.exp(-u*13)) * np.clip((duration+.13-t)/.26,0,1)
        y += amp * body * gate * (.77+.21*np.sin(u*2.2)+.022*np.sin(u*23))
    mono('sheng',p,d,n,v,.12*y,pan)


def xun(p, d, n, v):
    """Low, breathy globular flute. Quiet aperture turbulence and warm lower octave."""
    dur = clock(p+d)-clock(p)
    t = np.arange(int(SR*(dur+.11)),dtype=np.float32)/SR
    f0 = 440*2**((n-69)/12)
    bend = -1.07*np.exp(-17*t) + .118*np.sin(t*28)*np.clip((t-.19)*3,0,1) - .46*np.clip((t-dur+.18)*5,0,1)
    ph = np.cumsum(f0*(2*np.pi/SR)*np.exp2(bend/12),dtype=float)
    air = band.tone_filter(band.noise.standard_normal(len(t)),640,4420)
    env = np.minimum(1,t*16)*np.cos(np.clip((t-dur+.17)/.275,0,1)*np.pi*.5)**2
    y = (.22*np.sin(ph)+.042*np.sin(2*ph+.2)+.022*np.sin(3*ph+.81)+(.02+.032*np.exp(-t*23))*air)
    mono('xun',p,d,n,v,y*env*(1+.021*np.sin(t*29)),.24)


def walls(i, chord, level, brass, march):
    p = i*4
    bass, root, third, mid, high = chord
    tone = 'rise' if i%4==3 else ('fall' if i%8==4 else 'norm')
    play('vc',p,3.94,bass,.71*level,.11,mode=tone)
    play('vc',p+.016,3.87,root,.54*level,.44,mode=tone,take=1)
    play('va',p,3.91,third,.49*level,.18,mode=tone)
    play('vn',p,3.75,mid+12,.41*level,-.48,mode=tone)
    if level > .54:
        play('vn',p+.032,3.8,high,.32*level,-.22,mode=tone,take=1)
    if brass > 0:
        play('tuba',p,3.7,bass,.42*brass,.03,mode=tone)
        play('brass',p,3.77,root,.47*brass,.38,mode=tone)
        play('horn',p+.014,3.73,mid,.4*brass,-.27,mode=tone)
        play('vc',p,3.5,max(24,bass-12),.48*brass,-.08,mode='fall')
    if march:
        for j,(off,vel) in enumerate(((0,.99),(.5,.46),(1,.47),(1.5,.82),(2,.42),(2.5,.45),(3,.79),(3.5,.48))):
            if level < .52 and j not in (0,3,6): continue
            play('vcs',p+off,.41,[root,third,root,root,third,root,bass,root][j],.94*vel*level)
            if j in (0,3,6) or i>=28:
                play('vns',p+off+.027,.39,[high,mid,third+12,mid][j%4],.65*level*vel)
    else:
        if i%2==0 or i in (7,15,27,31,35,39):
            for j,n in enumerate([bass,root,third,mid,high,high+7 if high%12==5 else mid+12]):
                play('harp',p+j*.068,1.72,n,.4*level)
        if level>=.65 and i!=39:
            for j in (0,1,3,4,5,7):
                n = (root,third,root,mid,third,root,mid,third)[j]
                play('vcs',p+j*.5,.423,n,(.43 if j%2 else .58)*level,.32)
                if j in (0,3,4,7): play('vns',p+.019+j*.5,.44,n+12,.37*level,-.47)


def sing(i, notes, style, v, shift):
    p = i*4
    gong = (5+shift)%12
    last = None
    for j,(n,d) in enumerate(notes):
        if n is None:
            p += d
            continue
        start = j==0
        full = d>=.94
        u = v * (1. if full or start else .79)
        glide = (-min(n-last, 2.3) if last and n>last and d>.61 else (-1.32 if start else -.26))
        flick = d>1.22 and i in (1,5,9,12,16,21,24,29,32,34,41)
        def flute(pitch, volume, tongue):
            bamboo(p,d,pitch,.83*volume,tongue,gong=gong)
            play('fl',p,d,pitch,.76*volume,pan=-.115,bend=.48 if tongue else .19,mode='sing',late=.017)
        if style=='ridge':
            xun(p,d,n,.86*u)
            play('horn',p,d,n,.8*u,mode='sing')
            play('vc',p,d,n,.59*u,.25,mode='sing')
            if i!=0: bow(p,d,n+12,.52*u,glide,flick,-.15,gong)
        elif style=='boat':
            bow(p,d,n,1.04*u,glide,flick,.055,gong)
            play('vn',p,d,n,.57*u,mode='sing',bend=-glide*.29)
            if d>=.75:play('horn',p,d,n-12,.62*u,mode='sing')
            if i>=8:flute(n,.71*u,start)
        elif style=='mist':
            flute(n if n>=64 else n+12,.91*u,start)
            if full and i not in (20,23):
                play('fl',p-.107,.089,n-(3 if (n-gong)%12 in (0,7) else 2),.5*u,mode='sing')
            if i in (20,21,22,23): xun(p,d,n-12,.79*u)
            if i>=24:
                bow(p,d,n-12,.81*u,glide,flick,.22,gong)
                play('vn',p,d,n,.75*u,mode='sing',bend=.24)
        elif style=='horn':
            play('horn',p,d,n,.87*u,bend=.26,mode='sing')
            play('vc',p,d,n-12,.72*u,pan=.22)
            play('va',p,d,n,.52*u,bend=.21,mode='sing')
            bow(p,d,n,.80*u,glide,flick,.03,gong)
            if i in (1,3,7,9,10,14,16,18,19,25,26,27,45,46):
                flute(n if n>=61 else n+12,.78*u,full)
            if start or d>=.8: finger(p+.012,d,n,.43*u)
        elif style=='riders':
            if d>=.7: tremolo(p,d-.04,n,.77*u)
            else: finger(p,d+.09,n,1.05*u,down=j%2==0,slide=.19 if start else 0.)
            play('va',p,d,n-12,.54*u,pan=.46,mode='sing')
            play('vn',p,d,n,.71*u,mode='sing')
            if i%4<2: flute(n,.64*u,full)
            else: bow(p,d,n,.76*u,glide,flick,.24,gong)
            if full or j%3==0: play('brass',p,d,n-12,.42*u)
        else:
            # The reprise spans three octaves. Keep trumpets off the flute tips.
            lower = n-12 if n>=62 else n
            play('horn',p,d,lower,.96*u,bend=.26,mode='sing')
            play('va',p,d,lower,.57*u,mode='sing',pan=.27)
            play('vc',p,d,lower-12,.46*u,pan=.10)
            play('vn',p,d,n,.96*u,pan=-.32,bend=.23,mode='sing')
            if full or start:
                play('trumpet',p,d,lower+12 if lower<56 else lower,.48*u,.1,mode='sing',late=.017)
                play('brass',p,d,lower,.44*u,pan=.38)
            bow(p,d,n if n<=76 else n-12,.86*u,glide,flick,.04,gong)
            flute(n if n>=62 else n+12,.74*u,full)
        p += d
        last = n


def slow_step(p, level, last=False):
    drum(p,.8*level)
    if last: return
    strike('tenor_f_1',p+1.53,.43*level,-.4,1.3,1.2)
    if int(p/4)%2==0:
        drum(p+2.5,.53*level,depth=1)
        strike('tenor_ff_1',p+3.5,.51*level,.34,-1.6,.72)
    else:
        strike('bdrum_f_1',p+2,.58*level,-.14,0,1.52)


def river():
    for i,text in enumerate(RIDGES):
        p = 4*i
        chord, notes = read_bar(text, 0)
        if i<4:
            walls(i,chord,.58,.61,False)
            sing(i,notes,'ridge',.93,0)
            sheng(p,3.83,chord[2],.44,-.54)
            if i==0:
                drum(p,.91)
                strike('gong_hit_f',p,.77,.27,-2,6.)
                bell(p+.39,72,.43)
            if i==2: sweep(p+2.88,[53,55,57,60,62,65,67],.49,.131)
        elif i<12:
            walls(i,chord,.8,.55,False)
            sing(i,notes,'boat',1.,0)
            sheng(p,3.72,chord[3],.43,.51)
            slow_step(p,.79)
            if i in (5,8,10):finger(p,1.54,chord[1],.54)
            if i==7: sweep(p+2.49,[65,67,69,72,74,77],.56,.126,.55)
        elif i<20:
            walls(i,chord,.9,.83,False)
            sing(i,notes,'horn',1.,0)
            slow_step(p,.91)
            if i%2==0: tremolo(p+.17,1.3,chord[4],.59,.54)
            if i in (13,17): bell(p+2.,77,.32)
            if i==19: strike('gong_roll_medium_f',p+.22,.32,-.47,-3.6,5.35)
        elif i<28:
            level = (.33,.29,.38,.42,.61,.72,.85,.99)[i-20]
            walls(i,chord,level,max(0.,level-.52),False)
            sheng(p+.032,3.76,chord[2],.6,.42)
            sheng(p+.089,3.77,chord[4],.39,-.48)
            sing(i,notes,'mist',.83 if i<24 else .95,0)
            if i in (20,22,24,26): bell(p+.82,77 if i==22 else 72,.43)
            if i==23: sweep(p+2.36,[48,53,55,57,60,62,65,67,69,72],.48,.153)
            if i>=24: slow_step(p,.5+(i-24)*.15)
        elif i<36:
            walls(i,chord,1.02,1.,False)
            sing(i,notes,'unison',1.,0)
            slow_step(p,1.08)
            if i in (28,30,32,34):
                sheng(p,3.73,chord[4],.48,-.34)
                play('vn',p+1.74,1.93,chord[3]+12,.48,mode='rise',pan=.33,take=1)
                strike('tenor_ff_1',p+2,.73,.28,-3.4,1)
        else:
            walls(i,chord,.82 if i!=38 else .59,.62,False)
            sing(i,notes,'boat' if i in (36,37) else 'mist',.88,0)
            if i in (36,39):slow_step(p,.84,True)
            if i==38: sweep(p+2.86,[77,74,72,69,67],.46,.207,.54)
            if i==39:
                bell(p+.152,65,.51)
                strike('gong_hit_f',p,.58,-.4,-2.2,5.67)
                sheng(p,3.85,57,.57,.30)
                sheng(p+.108,3.55,60,.36,-.34)
        if i in (4,12,16,28,32,36):open_sky(p,.69 if i<28 else .91)
        if i in (3,11,15,27,31,35):roll(p+2.5,1.5,.87 if i<24 else 1.04)


def hoofs(i, v, fast=False):
    p = 4*i
    drum(p,v)
    if i==47:return
    accents = [1.5,3.] if i%4!=3 else [1.,2.,3.5]
    for j,t in enumerate(accents):
        drum(p+t,v*(.62+.1*j),1 if j==0 else -1,1 if j==0 else 0)
    for j in (1,2,4,5,7):
        side = (-1 if (i+j)%2 else 1)
        hit = 'tenor_mf_1' if j%2==0 else 'tenor_ff_1'
        if j*.5 not in accents:
            strike(hit,p+j*.5,.43*v,.52*side,2.4*side,.54)
        if fast and j in (2,5,7):
            stroke(p+.5*j-.236,.45*v)
            strike('tenor_f_1',p+j*.5-.251,.34*v,-side*.21,1.8,.53)
    if i%4==1: strike('susp_hit_hardmall_mf',p+3,.31*v,.43,2.,1.63)


def pass_music():
    for i,text in enumerate(MARCH):
        p = 4*i
        c, notes = read_bar(text,-3)
        if i<4:
            walls(i,c,.79,.77,True)
            sing(i,notes,'horn',1.,-3)
            hoofs(i,.91)
            if i in (0,2):
                strike('gong_hit_ff',p,.86,.33,-2.4,5.86)
                sweep(p+.51,[45,50,52,54,57,59,62],.61,.121)
        elif i<12:
            walls(i,c,.94,.8,True)
            sing(i,notes,'horn',1.,-3)
            hoofs(i,.99,i>=8)
            if i in (4,6,8,10): sheng(p,3.76,c[4],.52,-.35)
            if i==7: sweep(p+2.37,[62,64,66,69,71,74,76],.69,.144,.4)
        elif i<20:
            walls(i,c,.95,.73,True)
            sing(i,notes,'riders' if i<16 else 'horn',.98,-3)
            hoofs(i,1.,True)
            if i%2==0: strike('gong_hit_f',p+1.5,.37,.43,.33,1.8)
        elif i<28:
            intensity = (.42,.4,.46,.45,.69,.8,.83,1.02)[i-20]
            walls(i,c,intensity,max(0.,intensity-.33),i>=24)
            sheng(p,3.83,c[3],.47,.4)
            sing(i,notes,'mist' if i<24 else 'horn',.94,-3)
            if i in (20,22): bell(p+.49,69,.41)
            if i==23:
                sweep(p+2.65,[47,50,52,54,57,59,62,64],.58,.146)
                strike('gong_roll_medium_f',p+.7,.58,-.3,-1.,4.94)
            if i>=24: hoofs(i,.7+.103*(i-24))
        elif i<36:
            walls(i,c,1.,.84,True)
            hoofs(i,1.05,True)
            sing(i,notes,'riders' if i<32 else 'unison',1.,-3)
            if i%2==0: tremolo(p+.037,.76,c[2],.52,.39)
        elif i<44:
            walls(i,c,1.,1.,True)
            sing(i,notes,'unison',1.08,-3)
            hoofs(i,1.06)
            if i in (36,40):bell(p+.173,74,.5)
            if i in (39,43):sweep(p+2.46,[50,54,57,59,62,64,66,69,71],.74,.152)
        else:
            walls(i,c,.99,.96,i!=47)
            sing(i,notes,'horn' if i in (44,45) else 'unison',1.,-3)
            hoofs(i,1.02)
            if i==47:
                sheng(p,3.53,54,.49,.42)
                bell(p+.082,74,.53)
                strike('gong_hit_ff',p,.57,-.35,-.23,6.2)
        if i in (4,8,12,16,24,28,32,36,40,44,47):open_sky(p,.73 if i<28 else .86)
        if i in (3,7,11,15,18,27,31,35,39,43,46):
            roll(p+2.5 if i!=27 else p+1.,1.5 if i!=27 else 3.,.97)


if __name__ == '__main__':
    assert len(RIDGES)==len(TEMPO_RIVER) and len(MARCH)==len(TEMPO_PASS)
    for b in RIDGES+MARCH:read_bar(b,0)
    requested = sys.argv[1:] or ['river','pass']
    if 'river' in requested:
        band.render(river, TEMPO_RIVER, 'wx_yunhai', '云海同舟', .59,
                    [(0,-1.7),(3.4,-1.),(4,.7),(12,.4),(16,.55),(19,-.48),(20,-3.4),
                     (22,-3.),(24,-1.65),(27,.13),(28,1.16),(32,1.5),(35,1.14),
                     (36,.41),(38,-1.26),(39,-1.09),(40,-2.46)], -16.7)
    if 'pass' in requested:
        band.render(pass_music, TEMPO_PASS, 'wx_qianqi', '千骑过关', .46,
                    [(0,-1.),(3,-.35),(4,.7),(12,.5),(16,.62),(19,-.45),(20,-3.08),
                     (23,-2.89),(26,-1.17),(27,.3),(28,1.),(35,.52),(36,1.1),(40,1.32),
                     (44,.52),(46,.30),(47,1.19),(48,1.09)], -16.1)
