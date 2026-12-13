"""天风过九州 · Original overworld music in D gong, with a G gong river interlude.

A low 5-1-3-5 call climbs to the next octave in the open country. The river
interrupts the pulse. Its answer returns under the last statement of the call.
Uses local VSCO 2 CE single notes plus the mod's modeled Chinese instruments.
No full phrases, stems or recorded music are inputs. Run with wx_overture's bank.
"""
from pathlib import Path
import shutil

import numpy as np

import wx_overture as band
from wx_overture import play, bow, finger, bamboo, sweep, bell, drum, strike, roll, open_sky
from wx_ridges import sheng, read_bar, xun

ROOT = Path(__file__).resolve().parents[1]
# wx_ridges notation: low fgacd / middle 12356 / high ABCE, 16 ticks per bar.
# Retune the center of the response up a fourth, pivot on an open D.
GATE = [
    'P c6 12 34 54',   'B A8 64 52 32',  'S 28 -2 d2 c4',  'F 112 -2 c2',
]
RIDES = [
    'F c4 14 32 52 A4', 'B A6 62 54 32 12', 'G 26 12 d2 12 34',   'S 58 22 32 54',
    'P 36 52 A6 52',    'B 62 A2 B4 A6 62', 'S 52 32 24 c4 32 22','F 110 -2 c2 12',
]
WIND = [
    'D 34 54 62 52 32 12', 'G d6 12 26 32','B 54 14 32 52 64',   'S 58 -2 32 52 62',
    'B A4 B4 A2 62 A4', 'F 56 32 14 d4',  'G 22 32 52 62 A4 64','S 212 -2 c2',
]
REEDS = [
    'F f6 g2 a4 c4', 'B d6 c2 a2 g2 f4', 'P g4 a2 c2 16 d2',    'F c10 -2 a2 c2',
    'B 18 32 22 12 d2','G g2 d2 12 d2 c2 a2 g4','S c6 d2 14 24','P 110 -2 d2 c2',
]
FLIGHT = [
    'B 68 52 32 14',    'F 36 22 14 c4',    'D d4 12 22 36 52',    'G 24 14 d2 12 24',
    'B 14 54 62 A2 B4', 'F A6 52 32 12 32 52','G 62 52 62 A2 B6 A2','S 58 32 22 52 62',
]
SUMMIT = [
    'F 54 A4 C2 B2 A4', 'B 66 A2 54 32 12', 'G 26 32 52 A2 64', 'S 56 22 32 52 62 A2',
    'P C6 A2 54 62 A2', 'B B4 C2 B2 A4 64', 'S 52 32 22 32 54 22 12','F 110 -2 c2 12',
    'B 54 A4 B4 A2 62', 'F 34 52 62 A8',    'G B6 A2 62 52 32 12','S 210 32 52 62',
]
HOME = [
    'F A6 52 34 14', 'B 66 52 32 22 14', 'S c6 12 24 32 22', 'F 116',
]
BARS = GATE + RIDES + WIND + REEDS + FLIGHT + SUMMIT + HOME
TEMPO = [
    69,72,72,67, 83,86,86,83,86,89,86,78, 91,92,94,91,94,94,92,80,
    71,74,76,71,74,77,79,73, 83,87,90,86,92,94,98,96,
    97,101,99,96,103,103,101,93,98,98,95,87, 82,79,71,58,
]
LEVELS = [
    (0,-1.4),(2,-1.1),(3.55,-.12),(4,.22),(7,.47),(10,.81),(12,-.26),
    (15,-.33),(18,.39),(19.6,-.96),(20,-1.4),(22,-1.68),(26,-1.22),(28,-.62),
    (31,.08),(34,.53),(36,1.14),(39,.94),(41,1.36),(43,1.),(44,1.24),
    (46,1.1),(48,.62),(49,-.01),(51,-1.),(52,-1.54),
]


def zheng(p, n, strength, side=-.46, length=2.6, press=0.):
    """Long bridge-string decay, with a small left-hand press and release."""
    sr = band.SR
    dur = band.clock(p+length)-band.clock(p)
    t = np.arange(round((dur+.27)*sr),dtype=float)/sr
    freq = 440*2**((n-69)/12)
    # Press after the attack. Let the next pluck ring over this one.
    bend = .091*np.exp(-t*42) + press*np.sin(np.clip((t-.14)/.49,0,1)*np.pi)**2
    phase = np.cumsum(2*np.pi*freq/sr*np.exp2(bend/12))
    wave = np.zeros_like(t)
    for k in range(1,min(15,int(11400/freq))):
        w = np.sin(k*np.pi*.197) / k**1.055
        x = phase*k*(1+.000025*k*k)
        y = .78*np.sin(x) + .32*np.sin(x*1.0018+.19)
        body = 1+.38*np.exp(-((freq*k-770)/215)**2)+.32*np.exp(-((freq*k-1540)/310)**2)
        wave += w*body*y*np.exp(-t*(.82+.37*k+.027*k*k))
    wave = .354*wave + .064*band.tone_filter(band.noise.normal(size=len(t)),1510,11500)*np.exp(-t*82)
    env = np.minimum(1.,t*740)*np.clip((dur+.27-t)/.41,0.,1.)
    band.mono('zheng',p,length,n,strength,wave*env,side)
    play('harp',p+.013,min(1.9,length),n,.44*strength,side)


def ripples(p, pitches, width=.113, gain=.8):
    for j,n in enumerate(pitches):
        zheng(p+j*width,n,gain*(1-.17*(j%3)),.51-.95*j/len(pitches),1.7)


def sky(p, chord, strings, brass):
    """Held open fifths below moving inner strings. Stagger each desk's breath."""
    bass, fifth, center, third, top = chord
    play('vc', p, 3.97, bass, .88*strings, .16)
    play('vc', p+.037, 3.92, fifth, .47*strings, .42, take=1)
    play('va', p+.031, 3.95, center, .54*strings, -.18, mode='rise')
    play('vn', p+.006, 3.9, top, .48*strings, -.56, mode='rise')
    play('vn', p+.02, 3.86, third+12, .33*strings, .32, take=1)
    if brass:
        play('tuba', p+.013, 3.85, bass, .52*brass, .02)
        play('horn', p+.024, 3.77, center, .58*brass, -.4)
        play('brass', p+.03, 3.72, fifth, .51*brass, .25, mode='rise')
    if strings >= .59:
        for j,n in enumerate((bass,fifth,center,third,top)):
            play('harp',p+.047*j,1.74,n,strings*.42,pan=.52)


def crossings(i, chord, strength):
    """Alternating 3+3+2 and 2+2+4 strokes. The low string only moves on accents."""
    p = i*4
    bass, fifth, middle, third, top = chord
    parts = (0,2,4,7) if i%2 else (0,3,6)
    for j,n in enumerate([fifth,middle,third,top,third,middle,top,third]):
        hard = j in parts
        t = p+j*.5
        play('vns',t+.019,.38,n+12 if n<60 else n,(.68 if hard else .32)*strength,-.51)
        if hard:
            play('vcs',t,.47,bass if j==0 else fifth,.96*strength,.27)
            finger(t+.022,.73,n,.62*strength,side=.51,down=j%3==0)
        elif i in (12,14,16,17,32,33,38,42,44,46):
            finger(t+.024,.57,n,.46*strength,side=-.56,down=False)


def beat(i, level):
    p = i*4
    drum(p,level)
    if i%2==0:
        drum(p+1.54,.57*level,side=1,depth=1)
        drum(p+3.01,.71*level,side=-1)
        strike('tenor_ff_1',p+3.48,.34*level,.32,1.,.46)
    else:
        strike('tenor_f_1',p+.98,.41*level,-.32,2.,.91)
        drum(p+2,.73*level,depth=1)
        if i in (7,13,17,29,33,37,41,45):
            strike('tenor_ff_1',p+3.03,.55*level,.25,-1.7,.63)
            strike('tenor_f_1',p+3.56,.37*level,-.28,1.1,.45)


def tall(i, notes, level, full=False):
    # The high notes belong to the fiddles. In the reprise the horn line
    # stays a true octave below them, avoiding shrill brass at the crest.
    p, last = 4*i, None
    for n,d in notes:
        if n is not None:
            held = d >= .96
            gain = level * (1. if held or last is None else .84)
            approach = -1.63 if last is not None and n-last >= 4 and held else (-.94 if last is None else -.16)
            under = n-12 if n>=67 else n
            bow(p,d,n if n<78 else n-12,gain*.86,approach,held and i in (5,9,29,38,45,49),.04,2)
            play('vn',p,d,n,.96*gain,-.29,bend=-approach*.26,mode='sing')
            play('horn',p+.014,d,under,.95*gain,.25,bend=.19,mode='sing')
            play('vc',p+.011,d,under-12,gain*.63,.16,mode='sing')
            if full:
                play('va',p+.027,d,under,gain*.67,-.09,mode='sing')
                if held or last is None:
                    play('trumpet',p+.03,d,under,.48*gain,.04,mode='sing')
                    play('brass',p+.018,d,under-12,.48*gain,.39)
            if full or i in (4,5,6,9,10,30,33,35,49):
                tint = n if n>=62 else n+12
                bamboo(p+.043,d-.04,tint,(.72 if full else .96)*gain,held and i%2==1,gong=2)
                play('fl',p+.049,d-.04,tint,.58*gain,.48,mode='sing')
            if held and i in (8,10,28,29,40,44,47,49):
                finger(p+.025,d,n-12,.64*gain)
            last = n
        p += d


def sky_call(i, notes, strength, river):
    p = i*4
    for j,(n,d) in enumerate(notes):
        if n is not None:
            u = strength * (.83 if d<1 else 1.)
            low = n if n<=61 else n-12
            xun(p,d,low,.83*u)
            if river:
                pitch = n if n>=64 else n+12
                zheng(p,n,1.02*u,.41,max(1.7,d),.49 if j==0 else 0.)
                if i>=24: bow(p+.014,d,n,.73*u,-.96 if j==0 else -.22,d>=1.45,.1,7)
                if i in (20,21,22,23,26,27):
                    bamboo(p+.046,d-.04,pitch,.98*u,j==0,gong=7)
                    play('fl',p+.035,d,pitch,.57*u,-.3,mode='sing')
                play('vn',p+.023,d,pitch,(.39 if i>=24 else .17)*u,-.42,mode='sing')
            else:
                play('horn',p,d,n if n<=67 else low,.88*u,-.23,mode='sing')
                play('vc',p+.01,d,n-12,.74*u,.34,mode='sing')
                bow(p+.036,d,n,.8*u,-1.26 if j==0 else -.28,False,.19,2)
                if i!=0: play('vn',p+.019,d,n,.75*u,-.38,mode='sing')
                if j==0 or d>=1.5: finger(p+.065,d,n,.75*u,.47)
        p += d


def soar(i, notes):
    p = 4*i
    for j,(n,d) in enumerate(notes):
        if n is not None:
            u = .88 if d<1 else 1.
            finger(p,d+.22,n,.96*u,side=-.41,down=j%2==0)
            bow(p+.016,d,n,.87*u,-1.04 if j==0 else -.28,d>1.23,.16,2)
            play('vn',p+.02,d,n,.81*u,-.17,mode='sing')
            if d>=.9 or i in (14,15,18):
                play('horn',p+.023,d,n-12,.76*u,.24,mode='sing')
                bamboo(p+.04,d-.034,n if n>=62 else n+12,.68*u,False,gong=2)
            if d>1.25:
                band.tremolo(p+.36,d-.38,n,.47*u,side=-.55)
        p += d


def perform():
    for i,text in enumerate(BARS):
        river = 20<=i<28
        shift = 2 if river else -3
        chord, line = read_bar(text,shift)
        p = 4*i
        scale = [n+shift for n in (41,43,45,48,50,53,55,57,60,62,65,67,69,72,74,77,79,81)]
        if i < 4:
            sky(p,chord,.58+.067*i,.35+i*.073)
            sky_call(i,line,.99,False)
            sheng(p+.088,3.62,chord[3],.61,-.39)
            if i==0:
                drum(0,.85)
                strike('gong_hit_ff',.02,.49,.17,-2.,6.4)
                ripples(.026,scale[1:14],.112,.94)
            if i==1:
                bell(p+.15,81,.41)
                zheng(p+.74,69,.93,.41,2.85,1.36)
                zheng(p+2.8,64,.85,-.46,1.8,.46)
            if i==2: drum(p+2.5,.5,depth=1)
        elif i<12:
            sky(p,chord,.86,.68)
            tall(i,line,1.03)
            if i in (4,6,8,10): sheng(p+.08,3.8,chord[2],.54,.36)
            if i>5: crossings(i,chord,.53)
            if i<8:
                drum(p,.94)
                if i%2==0: drum(p+2.53,.72,depth=1)
            else: beat(i,.82)
        elif i<20:
            sky(p,chord,.73,.39)
            crossings(i,chord,.83)
            soar(i,line)
            beat(i,.73 if i!=19 else .5)
            if i in (12,16): bell(p+.24,74,.38)
            if i in (13,15,17): ripples(p+2.76,scale[8:16],.136,.67)
            if i==19: ripples(p+.58,scale[15:3:-1],.16,.87)
        elif river:
            sky(p,chord,.27 if i<24 else .5,.0 if i<25 else .19)
            sheng(p+.08,3.86,chord[2],.68,-.29)
            sky_call(i,line,1.,True)
            if i in (20,24):
                bell(p+.065,67,.53,.47)
                ripples(p+.15,scale[3:10],.154,.78)
            if i>=25:
                drum(p,.44+.13*(i-25))
                if i==26: drum(p+2.54,.43,depth=1)
        elif i<36:
            sky(p,chord,.71+(i-28)*.035,.41+(i-28)*.068)
            tall(i,line,1.)
            crossings(i,chord,.59+.046*(i-28))
            beat(i,.73+.041*(i-28))
            if i in (28,30,31,33): sheng(p+.1,3.6,chord[3],.65,.35)
        elif i<48:
            sky(p,chord,1.01,.96)
            tall(i,line,1.03,True)
            crossings(i,chord,.93)
            beat(i,1.07 if i%2==0 else .98)
            if i in (36,38,40,44,45): sheng(p+.063,3.68,chord[3],.71,-.28)
            if i in (36,40,44):
                # The low response follows one beat behind the main theme.
                for dt,n in enumerate((50,54,57)):
                    play('vc',p+1+dt,.97,n,.68,.39,mode='sing')
                    play('horn',p+1+dt,.94,n,.47,.26,mode='sing')
        else:
            sky(p,chord,.89-(i-48)*.10,.78-(i-48)*.16)
            if i<50: tall(i,line,.98,True)
            else: sky_call(i,line,.93,False)
            if i!=50: drum(p,.86 if i!=51 else .72)
            if i==50: ripples(p+1.9,scale[2:13],.138,.86)
            if i==51:
                sheng(p+.135,3.8,62,.73,-.32)
                bell(p+.14,74,.52)
                finger(p+.17,2.7,50,.81,side=-.47)
                bamboo(p+.47,1.06,69,.57,False,gong=2)
                bamboo(p+1.55,2.13,74,.51,False,gong=2)
        if i in (3,11,27,31,35,39,43,47):
            duration = 1.94 if i in (3,27,35) else 1.21
            roll(p+4-duration,duration,.86 if i!=35 else 1.08)
            if i in (3,11,27,35,43): ripples(p+2.5,scale[3:16],.118,.74)
        if i in (4,8,16,28,32,36,40,44,48,51):
            open_sky(p,1. if i==36 else (.53 if i==51 else .75))


def render():
    assert len(TEMPO)==len(BARS)==52
    for i,bar in enumerate(BARS): read_bar(bar,2 if 20<=i<28 else -3)
    band.render(perform,TEMPO,'wx_tianfeng','天风过九州',.62,LEVELS,-16.6)
    out = ROOT/'dist/wx_fengchen'
    out.mkdir(exist_ok=True,parents=True)
    shutil.copyfile(band.OUT/'wx_tianfeng.mp3',out/'wx_天风过九州.mp3')
    shutil.copyfile(band.OUT/'wx_tianfeng.ogg',ROOT/'mod_wuxia/music/wx_tianfeng.ogg')


if __name__=='__main__':
    render()
