"""万家灯火 • A market and the people at the ferry, in G gong.

Original melody and arrangement. The bowed, bamboo, reed and plucked parts
use wx_overture and wx_ridges. Orchestral desks use the local VSCO 2 CE
single-note cache. Running this file writes a listening copy and the game Ogg.
"""
from pathlib import Path
import shutil
import wx_overture as band
from wx_ridges import walls, read_bar, sheng, sing, xun
from wx_overture import drum, bell, play, finger, sweep, stroke, open_sky, roll, strike, bow, bamboo

ROOT = Path(__file__).resolve().parents[1]
KEY = 2   # shift F to G
BARS = [
    # A single boat emerges. The held sixth degree in the first call returns at the gates.
    "F c2 12 32 52 66 52",  "B 36 22 14 d2 c2",     "G d2 12 24 32 52 32 22", "S 28 -4 c2 d2",
    # From the bridge into the open market.
    "F 16 32 56 32",        "B 64 52 32 22 12 d4",   "F c2 12 32 52 66 52",    "S 36 22 26 -2",
    "D 12 22 34 52 62 A4", "B A6 62 54 32 12",      "S 24 32 52 62 52 32 22", "F 110 -2 52 62",
    # The storyteller's clapper. Melody and the return call are offset.
    "F A3 61 52 32 52 32 14","G d4 12 22 32 22 d4",   "B 14 32 52 64 52 32",   "S 24 c2 12 24 -4",
    "P 52 32 12 32 54 32 52","D 64 A2 62 52 32 14",  "G 22 12 d2 12 32 22 d4","S c6 d2 14 24",
    # The village lanterns answer from across the river.
    "B 38 -2 22 12 d2",    "F c8 12 22 34",         "G 24 d2 12 24 32 52",   "S 58 -4 12 32",
    "D 62 52 32 22 34 12 32","B 54 A4 62 52 34",     "G 24 32 52 66 32",      "S 52 62 A4 B6 62",
    # The whole crowd takes up the first call. A high answer opens the sky.
    "F 52 A2 C2 A2 66 52", "B 36 22 14 52 62",      "G A6 B2 A2 62 52 32",    "S 54 22 32 58",
    "B 64 A2 B2 C6 B2",   "D A6 62 52 32 14",      "G 22 32 52 62 A4 62 52","S 38 26 -2",
    # Cups meet once. The last two notes belong to a small boat.
    "F 12 32 56 62 A4",   "B A6 62 54 32 12",       "S 24 52 62 56 32",      "F 116",
]
TEMPO = [80,84,88,90, 97,99,100,96,100,102,101,94,
         107,108,109,106,110,110,106,98, 87,86,89,91, 96,99,102,107,
         109,110,110,108,112,110,109,99, 97,94,87,72]
SCALE = [43,45,47,50,52,55,57,59,62,64,67,69,71,74,76,79]


def market(p, i, v):
    """Three broad steps and a double tap, never a continuous march."""
    drum(p, .63*v)
    for j, (beat, gain) in enumerate(((.72,.38),(1,.57),(1.51,.77),(2.51,.49),(3,.73),(3.26,.37))):
        if i % 2 and j in (0,3): continue
        strike('tenor_f_1',p+beat,gain*v*.71, -.33 if j%2 else .23,1.2+j*.22,.35)
    if i % 2 == 0:
        drum(p+1.53, .45*v, depth=1)
    else:
        drum(p+2.01, .52*v)


def ferryman(p, notes, level):
    # A quieter bow leaves space for the answering bamboo and open strings.
    t, last = p, None
    for n, d in notes:
        if n is not None:
            lean = -.89 if last is None else (-1.33 if n>last and d>=1 else -.18)
            bow(t,d,n,.59*level,lean,False,.14,7)
            play('vn',t,d,n,.84*level,mode='sing',pan=-.15,bend=-lean*.31)
            play('vc',t+.018,d,n-12,.57*level,mode='sing',pan=.18)
            if d>=1:
                bamboo(t+.055,d-.06,n,.43*level,False,gong=7)
                play('fl',t+.041,d-.05,n,.41*level,pan=-.36,mode='sing')
            last=n
        t+=d


def play_bar(i, chord, notes):
    p = 4*i
    if i < 4:
        walls(i,chord,.52, .26,False)
        sheng(p+.08,3.62,chord[2],.56,.35)
        if i == 0:
            drum(p,.64)
            sweep(p+.02,SCALE[3:12],.59,.085)
            bell(p+.21,79,.38)
        if i == 2:
            roll(p+3,.82,.41)
        ferryman(p,notes,.94)
        if i in (0,1): finger(p+2.25,1.3,(59,55)[i],.65,side=.47)
        if i == 3: sweep(p+2.47,SCALE[2:11],.53,.14)
    elif i < 12:
        walls(i,chord,.89,.57,False)
        sing(i,notes,'horn' if i < 8 else 'unison',1.,KEY)
        sheng(p+.145,2.90,chord[3],.42,-.34)
        if i in (4,8): open_sky(p,.68)
        drum(p,.76)
        if i%2 == 0: drum(p+2.52,.54,depth=1)
        if i==7: roll(p+2.75,1.25,.75)
        if i==11: bell(p+.16,74,.36)
    elif i < 20:
        walls(i,chord,.71,.12,False)
        market(p,i,.72)
        sing(i,notes,'riders' if i%4 < 2 else 'mist',1.07,KEY)
        if i in (12,16): sheng(p+.09,2.9,chord[3],.61,.22)
        if i in (15,19):
            sweep(p+2.24,SCALE[8:1:-1],.43,.17,.49)
            roll(p+3,1.,.47)
    elif i < 24:
        play('vc',p,3.95,chord[0],.52,-.31,mode='rise')
        play('va',p+.027,3.92,chord[2],.28,.4)
        sheng(p+.056,3.8,chord[3],.55,-.24)
        q = p
        for n, d in notes:
            if n is not None:
                xun(q,d,n-12,.76)
                bow(q,d,n,.49,-.34,d>=1.5,.27,7)
                play('vn',q+.02,d,n,.51,mode='sing',pan=.15)
                if d>=1.: finger(q+.06,d,n-12,.68,side=-.46)
            q+=d
        if i in (20,22):bell(p+.58,67,.52)
    elif i < 28:
        walls(i,chord,.64+(i-24)*.088,.36+(i-24)*.1,False)
        sing(i,notes,'boat',.82,KEY)
        market(p,i,.58+(i-24)*.15)
        if i==27:
            sweep(p+2.32,SCALE[3:15],.58,.133)
            roll(p+2.,2.,.91)
    elif i < 36:
        walls(i,chord,.98,.94,True)
        sing(i,notes,'unison',.98,KEY)
        drum(p,1.03)
        if i in (28,32): open_sky(p,.87)
        if i%2==0:
            drum(p+1.53,.61,depth=1)
            drum(p+3,.74)
        else:
            drum(p+2.47,.72)
            if i in (31,35): roll(p+2.74,1.25,.85)
            else: stroke(p+3.47,.63)
        if i in (29,33): sheng(p+.11,3.72,chord[3],.49,.28)
    else:
        walls(i,chord,.84 if i!=39 else .65,.58,False)
        if i==39: ferryman(p,notes,.88)
        else: sing(i,notes,'unison',.95,KEY)
        if i != 37: drum(p,.86)
        if i==36:
            open_sky(p,.67)
            sheng(p+.11,3.41,67,.68,.26)
        if i==38:
            sweep(p+2.67,SCALE[2:11],.57,.118)
        if i==39:
            open_sky(p,.47)
            finger(p+.095,1.57,55,.59)
            bell(p+.21,79,.48)
            bamboo(p+.77,1.89,74,.43,False,gong=7)
            bamboo(p+2.53,1.53,67,.43,False,gong=7)


def render():
    assert len(BARS) == len(TEMPO)
    lines = [read_bar(t, KEY) for t in BARS]
    def perform():
        for i,(chord,notes) in enumerate(lines):
            play_bar(i,chord,notes)
    levels = [(0,-1.9),(3.3,-.92),(4,.18),(9,.51),(11,.23),(12,-.84),(18,-.42),(20,-3.2),
              (23,-2.1),(26,.33),(28,1.26),(32,1.34),(35,.79),(36,.45),(38,-.18),(40,-1.3)]
    band.render(perform,TEMPO,'wx_wanjia','万家灯火',.57,levels,-16.8)
    dest = ROOT/'dist/wx_shanlu'
    dest.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(band.OUT/'wx_wanjia.mp3',dest/'wx_万家灯火.mp3')
    shutil.copyfile(band.OUT/'wx_wanjia.ogg',ROOT/'mod_wuxia/music/wx_wanjia.ogg')


if __name__=='__main__':
    render()
