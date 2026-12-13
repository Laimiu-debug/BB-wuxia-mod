"""Greenwood encounters and the four outcomes of the same march.

Original score for 山海武侠. Shares the VSCO 2 CE single-note cache and the
physically modelled instruments in wx_overture and wx_ridges. Run without
arguments to render all five pieces, or give one or more keys from SCORES.
"""
import sys
import wx_overture as orchestra
from wx_ridges import read_bar, sing, walls, sheng, xun
from wx_overture import play, open_sky, strike, bow, bell, finger, sweep, drum, roll, stroke

# Fast duple time above a 3+3+2 figure in the low strings. Every line here is
# four bars. Halfway through, the tune passes across the river and answers
# from afar. Its last three notes change to fit each possible way home.
FERRY = [
    "D d4 -2 d2 14 24", "D 36 22 14 d4", "G 22 22 32 12 22 d2 c4", "S c6 -2 d2 12 22 32",
    "F 14 52 52 32 22 34", "S 24 32 52 54 32 22", "D d4 12 22 34 52 32", "B 16 22 12 d2 14",
    "D 32 32 52 62 32 22 12 d2", "G 22 d2 22 32 56 62", "S A4 62 52 22 32 52 32", "C 24 22 12 d4 c4",
    "F 14 54 62 52 34", "B 14 32 22 12 d2 14", "G 26 32 52 62 52 32", "S 58 -2 52 62 A2",
    "F A4 64 52 32 14", "D 32 52 62 52 36 12", "S 24 12 d2 c4 24", "D d10 -2 c2 d2",
    "B 18 34 24", "D 36 52 32 22 14", "G 22 32 54 34 22 12", "S c8 -4 d2 12",
    "D d4 -2 12 34 54", "G 26 32 22 d2 14", "S 52 52 62 A2 54 24", "C 28 -2 32 52 62",
    "F A6 62 56 32", "D 62 A2 B2 A2 64 54", "B 16 22 32 52 64", "G 56 32 22 32 52 62",
    "F A4 C4 B2 A2 64", "B A6 62 54 32 12", "S 24 32 52 62 52 32 22", "F 18 32 52 64",
    "B A4 62 52 32 22 14", "G 26 32 52 62 52 32", "S 54 -2 32 24 d2 c2", "F 116",
]
CRANE = [
    "F 12 32 56 62 A4", "B A6 62 54 34", "G 24 32 52 64 52 32", "S 58 -2 52 62 A2",
    "F C6 B2 A4 52 62", "B A4 62 52 32 12 34", "S 24 32 52 32 22 d2 c2", "F 116",
]
HOME = [
    "F 16 32 54 34", "G 28 -2 d2 12 22", "D 36 22 16 d2", "S c6 12 24 32 52",
    "F 56 32 62 52 34", "B 14 d4 18", "P 22 32 52 32 26 12", "F 112 -4",
]
LIGHT = [
    "D -4 d6 12 24", "B 16 d2 18", "S c8 -2 d2 12 c2", "D d10 -6",
    "B 12 32 56 32 14", "D 36 22 16 d2", "P c10 -2 12 d2", "D d12 -4",
]
RAIN = [
    "D d6 c2 a4 f4", "S g4 c4 g8", "B f6 g2 a8", "G g6 -2 c4 d4",
    "D 14 d4 c4 a4", "S c6 g2 a4 g4", "D d6 c2 a4 f4", "D d12 -4",
]
SCORES = {
    "ferry": ("风起渡头", FERRY, [112,116,118,121,124,125,125,124,128,128,128,125,127,128,128,122,
                              113,113,111,102,91,92,96,106,115,119,123,123,128,129,129,129,
                              128,128,129,126,121,118,104,80], -3, -16.7),
    "crane": ("长风得意", CRANE, [106,108,112,109,111,108,97,75], 0, -16.7),
    "home": ("灯火照归人", HOME, [88,90,86,89,92,86,76,62], 0, -17.6),
    "light": ("空一盏", LIGHT, [63,68,66,61,72,69,60,53], 0, -20.1),
    "rain": ("雨渡关山", RAIN, [75,77,72,73,68,64,62,55], -3, -18.9),
}


def pulse(i, intensity):
    p = 4*i
    drum(p, intensity)
    if i < 39:
        for n, off in enumerate((.75, 1.5, 2.25, 3., 3.5)):
            if n in (1,3):
                drum(p+off, intensity*(.67 if n == 1 else .89), depth=1)
            else:
                stroke(p+off,.57*intensity)
        if i in (3,7,11,15,23,27,31,35,38):
            roll(p+2,2.,.96*intensity)
    if i in (4,12,28,32,39):
        open_sky(p,.76*intensity)


def fight(i,p,c,notes,shift):
    if i < 4:
        # A distantly answered horn and a very close drum.
        walls(i,c,.65,.68,True)
        sing(i,notes,'ridge',1.,shift)
        if i == 0: strike('gong_hit_f',p,.78,-.39,-2,5.2)
        pulse(i,.87)
    elif i < 16 or 24 <= i < 36:
        full = i>=28
        walls(i,c,.96 if full else .80,.84 if full else .51,True)
        sing(i,notes,'unison' if full else ('riders' if i%8<4 else 'horn'),1.03,shift)
        pulse(i,1.02 if full else .87)
        if i in (6,10,14,26,30,34):
            sheng(p+.12,3.64,c[3],.56,.43)
            sheng(p+.09,3.61,c[4],.38,-.24)
        if i in (11,27,31):
            sweep(p+2.58,[47,50,52,54,57,59,62,64,66],.57,.137)
    elif i < 24:
        swell = [.78,.66,.53,.45,.32,.45,.58,.78][i-16]
        walls(i,c,swell,0.,False)
        sing(i,notes,'boat' if i<20 else 'mist',.9,shift)
        if i in (16,19,20,22): bell(p+.32,69 if i%4==0 else 62,.42)
        if i<19 or i>=22:drum(p,swell)
        if i==23:
            roll(p+1.,3.,.88)
            strike('gong_roll_medium_f',p,.48,.36,-2.,4.5)
    else:
        walls(i,c,.9,.87,i<39)
        sing(i,notes,'unison' if i!=38 else 'horn',1.,shift)
        pulse(i,1.)
        if i==39:
            sheng(p,3.95,57,.5,.37)
            bell(p+.12,74,.58)


def ending(key,i,p,c,notes,shift):
    if key=='crane':
        walls(i,c,.88 if i<4 else 1.,.9,i in (1,2,5,6))
        sing(i,notes,'unison',1.02,shift)
        drum(p,1.)
        if i in (0,4,7):open_sky(p,.83)
        if i in (0,2,5):drum(p+2.5,.7,depth=1)
        if i in (3,6):roll(p+2.,2.,1.)
        if i in (3,5):sweep(p+2.51,[53,55,57,60,62,65,67,69,72,74],.64,.128)
        if i==7:
            sheng(p+.05,3.88,65,.61,.38)
            bell(p+.22,77,.66)
    elif key=='home':
        walls(i,c,.57 if i<4 or i==7 else .78,.43 if 3<=i<=5 else .0,False)
        sing(i,notes,'boat' if i in (0,1,2,6,7) else 'horn',.98,shift)
        sheng(p+.03,3.65,c[3],.51,-.49)
        finger(p+.055,1.56,c[2],.62,.38)
        if i in (0,3,4,5,7):drum(p,.58)
        if i in (0,6): bell(p+.63,72,.37)
        if i==3: sweep(p+2.73,[53,55,57,60,62,65,67],.39,.153)
    elif key=='light':
        play('vc',p,3.94,c[0],.42,-.14,mode='rise')
        play('va',p+.08,3.84,c[2],.24,.35,mode='fall')
        if i in (0,3,7): bell(p+.077,62,.41,.42)
        if i in (2,4,5,6): sheng(p+.071,3.78,c[1],.41,-.39)
        if i in (4,5): play('vn',p+.166,3.51,c[3]+12,.22,-.45,mode='rise')
        for n,d in notes:
            if n is not None:
                if i<4 or i>=6:
                    xun(p,d,n,.91)
                    if d>=1.4: play('vc',p,d,n,.47,.14,mode='sing')
                else:
                    bow(p,d,n,.78,-.5,d>=1.4,.12,5)
                    play('fl',p+.041,d,n,.42,-.19,mode='sing',bend=.22)
                if d>=1.1:finger(p+.036,d,n-12,.34,-.34)
            p+=d
    else:
        play('vc',p,3.93,c[0],.73,-.25,mode='fall')
        play('vc',p,3.97,c[1],.46,.27,take=1)
        play('va',p,3.78,c[3],.36,.32,mode='fall')
        if i<4:
            play('brass',p,3.73,c[1],.40,.15)
            play('tuba',p,3.95,c[0],.47,-.23)
        if i in (0,1,3,6):
            drum(p,.83 if i==0 else .50)
        if i==0: strike('gong_hit_f',p,.62,-.45,-3.8,7.)
        if i==4: sheng(p,3.85,c[2],.47,-.39)
        for n,d in notes:
            if n is not None:
                play('horn',p,d,n,.66 if i<5 else .34,.07,mode='sing')
                if i>2: xun(p,d,n,.76)
                if i<6: bow(p,d,n+12,.55,-.24,False,.16,2)
            p+=d


def render(key):
    title, bars, tempos, shift, level = SCORES[key]
    assert len(tempos)==len(bars)
    lines = [read_bar(t,shift) for t in bars]
    def lay():
        for i, (c, notes) in enumerate(lines):
            if key=='ferry':
                fight(i,i*4,c,notes,shift)
            else:
                ending(key,i,i*4,c,notes,shift)
    shape = ([(0,-1.),(4,.1),(12,.5),(16,-.75),(20,-3.25),(23,-1.),(26,.7),(32,1.1),(37,.57),(40,.28)]
             if key=='ferry' else [(0,-.49),(2,.16),(3.8,-.45),(5,.48),(6,.25),(8,-1.4)])
    name = 'wx_river_pass' if key == 'ferry' else 'wx_return_'+key
    orchestra.render(lay,tempos,name,title,.63 if key=='light' else .53,shape,level)


if __name__=='__main__':
    for title, bars, tempos, shift, level in SCORES.values():
        assert len(tempos)==len(bars)
        for bar in bars:
            read_bar(bar,shift)
    for key in sys.argv[1:] or list(SCORES):
        render(key)
