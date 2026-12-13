"""一剑渡江 · Original, 52 bars for a company crossing the river.

This is a listening draft. The Chinese leads are synthesized here. The sectional
strings, winds, brass, harp and drum hits come from the same local CC0 one-note
bank as wx_overture. Rebuild after running wx_orchestra_cache.py.
"""
import wx_overture as band
from wx_overture import play, drum, stroke, strike, roll, open_sky, finger, tremolo, sweep, bow, bell

# G gong, centred on zhi (D). Pitches and rests use quarter-note beat units.
GONG = 7
LADDER = [n for n in range(31, 101) if (n-GONG) % 12 in (0,2,4,7,9)]
TIME = ([106,116,121,119] + [124,123,124,122,125,126,125,118] +
        [128,129,128,131,132,132,129,115] +
        [99,98,99,102,104,109,112,119] + [123,127,131,126] +
        [132,133,133,132,132,130,129,123] + [126,124,123,121,124,126,125,117] +
        [112,110,101,88])


def neighbour(n, step):
    return LADDER[LADDER.index(n) + step]


def flute(p, d, n, v, accent=False):
    band.bamboo(p,d,n,.94*v,accent,gong=GONG)
    play('fl',p,d,n,.81*v,bend=.75 if accent else .16,mode='sing',late=.011)
    if accent and d>.46 and p>.125:
        play('fl',p-.119,.10,neighbour(n,-1),.453*v,bend=.13,mode='sing')


# Durations are written in sixteenths. Rests give the drummer and the
# answering desk a place in the phrase. A second stave enters in the reprise.
NAMES = dict(zip('xyzwl degabDEGABuv'.replace(' ', ''),
                 [50,52,55,57,59,62,64,67,69,71,74,76,79,81,83,86,88]))
def parse(text):
    out = []
    for token in text.split():
        k, length = token[0], int(token[1:])
        out.append((None if k=='-' else NAMES[k], length/4))
    assert sum(d for n,d in out)==4, text
    return out


FERRY = [
    'd6 -2 a4 d2 e2', 'g3 a1 b6 -2 a2 g2',
    'e3 d1 w4 d3 e1 g2 a2', 'b4 a4 -4 a2 b2',
]
HOOK = [
    'D6 a2 g3 e1 d2 e2', 'g4 a3 b1 a4 -2 a2',
    'b3 D1 E4 G3 E1 D2 b2', 'D10 -2 a2 b2',
    'E6 G2 A4 G2 E2', 'D3 E1 D2 b2 a4 g2 a2',
    'b3 a1 g2 e2 d4 g2 e2', 'd10 -2 d2 e2',
]
GALLOP = [
    'g2 a1 b1 D3 b1 a2 g2 a4', 'e2 g2 a2 b2 a3 g1 e2 d2',
    'g2 a1 b1 D3 b1 D2 E2 G4', 'E3 D1 b2 a2 D4 -2 a2',
    'b1 D1 E2 D2 a2 b1 D1 E2 G2 E2', 'D3 b1 a2 g2 a3 b1 D2 E2',
    'G3 E1 D2 b2 a3 g1 e2 g2', 'a7 -1 a3 b1 D2 E2',
]
CLOUD = [
    'G7 E1 D3 b1 a4', 'b5 D1 b2 a2 g2 e2 g2',
    'a3 b1 D6 E2 D2 b2', 'a10 -2 d2 e2',
    'g5 a1 b2 E3 D1 b2 a2', 'D7 E1 G2 A2 G2 E2',
    'D3 b1 a2 g2 e4 g2 a2', 'b4 D4 E4 -2 a2',
]
TIDE = [
    'd2 d2 -2 g2 a2 a2 -2 b2', 'D4 b2 a2 g4 e2 g2',
    'a3 b1 D3 E1 G3 E1 D2 b2', 'a5 -1 a2 d4 -4',
]
ANSWER = [
    'g2 a2 b2 D2 E6 D2', 'G7 E1 D3 E1 D2 b2',
    'a2 g2 a2 b2 D4 E2 G2', 'A6 G2 E4 -2 D2',
    'G2 A2 B6 A2 G2 E2', 'G4 E3 D1 b6 a2',
    'b2 D2 E2 G2 E3 D1 b2 g2', 'a10 -2 a2 b2',
]
RETURN = HOOK[:4]+[
    'E6 G2 A3 B1 A2 G2', 'E3 D1 b2 D2 E4 G2 A2',
    'B4 A2 G2 E3 D1 b2 D2', 'E6 D2 a4 -2 b2',
]
CODA = [
    'D3 E1 G4 A5 G1 E2', 'D3 b1 a4 g3 a1 b4',
    'a3 g1 e2 d2 w3 l1 d2 e2', 'd14 -2',
]
MELODY = FERRY+HOOK+GALLOP+CLOUD+TIDE+ANSWER+RETURN+CODA
CHORD = {
    'D':(38,45,50,57,62,69), 'G':(31,43,50,59,62,67),
    'E':(40,47,52,59,64,67), 'A':(33,45,52,57,62,69),
    'B':(35,47,50,59,62,69), 'J':(38,43,50,55,62,71),
    'S':(33,45,52,59,62,67), 'Q':(40,47,52,57,64,71),
}
ROOTS = ('DGES' + 'DGEBGSED' + 'GAGEDGSA' + 'GEJAEGQS' + 'DGEA'
         + 'EGJAGEQS' + 'DGEBGQSA' + 'GJAD')
assert len(ROOTS)==len(TIME)==len(MELODY)==52

def backing(i, k, pulse, weight):
    p = i*4
    low, fifth, bass, middle, top, sky = CHORD[ROOTS[i]]
    rise = 'rise' if i in (3,10,15,26,27,30,35,39,46,50) else 'norm'
    length = 2.80 if i==31 else (3.1 if i in (11,19) else 3.96)
    # Open fifths and moving inner voices, leaving the central register
    # clear for the more nasal solo instrument.
    play('vc',p,length,low,.63*k,pan=.22,mode=rise)
    play('vc',p,length,fifth,.40*k,pan=.44,mode=rise)
    play('va',p,length,middle,.44*k,mode=rise)
    play('vn',p+.02,length,top,.36*k,mode=rise)
    play('vn',p+.035,length,sky,.24*k,take=1,pan=-.10,mode=rise)
    if weight:
        play('tuba',p,length,low,.36*weight,mode=rise)
        play('brass',p,length,bass,.29*weight,mode=rise)
        play('horn',p,length,middle,.40*weight,mode=rise)
        if i%2==0 or i==51:
            play('vc',p,min(3.1,length),max(22,low-12),.54*k,pan=.01,mode='fall')
    if not pulse:
        return
    for j,x in enumerate([1,.4,.56,.88,.6,.56,.78,.48] if i%2==0 else [.84,.43,.58,.42,.85,.47,.63,.66]):
        if j*.5>=length or (pulse < .7 and j in (1,4,7)):continue
        play('vcs',p+j/2,.425,[low,bass,fifth,bass,low,bass,fifth,bass][j],x*pulse*.84,pan=.29,take=j%2)
        if x>.71 or pulse>1:
            play('vns',p+j/2+.014,.37,[top,sky,middle][j%3],.53*pulse*x,pan=-.49,take=j%2)
        if x>.71:
            play('vcs',p+j/2-.014,.36,fifth,.53*pulse,pan=-.16)
    if i%2==0:
        for j,n in enumerate([bass,middle,top,sky,top+12]):
            play('harp',p+.055*j,1.76,n,.25*k)


def pulse_drum(i, v, ride=False):
    p = i*4
    if i in (3,11,19,27,39,47,50):
        drum(p,.9*v)
        drum(p+1,.71*v,side=1,depth=1)
        if i!=19:
            roll(p+2,2,1.16*v)
        else:
            strike('gong_hit_f',p+1.7,.53,-.2,.35,5.7)
        return
    if i==31:
        for delta, amp in [(0,.88),(1.5,1.1),(2,1.28)]:
            drum(p+delta,v*amp)
        return
    lead=[(0,1.12),(1.5,.72),(3,.89)] if i%2==0 else [(0,.83),(2,.84),(2.75,.54)]
    for d,amp in lead:
        drum(p+d,amp*v,side=1,depth=int(d%1>0))
    answer=[(.75,.45),(1,.63),(2.5,.61),(3.5,.61),(3.75,.51)] if i%2==0 else [(.5,.5),(1.5,.75),(3,.77),(3.375,.41),(3.75,.72)]
    if ride: answer.extend([(1.25,.40),(2.25,.51)])
    for j,(d,amp) in enumerate(answer):
        strike(['tenor_ff_1','tenor_f_1','tenor_fff_2'][j%3],p+d,v*amp,.38*(-1)**j,(-1,2.8,-2.9)[j%3],.67)
        if j%2==1 or ride:stroke(p+d,v*amp*.73)


def lead(i, mode, strength):
    p = 4*i
    last = None
    for j,(n,d) in enumerate(parse(MELODY[i])):
        if n is None:
            p += d
            continue
        heavy = d>=1.12 or j==0
        a = strength*(1.08 if heavy else (.95 if d>=.5 else .72))
        turn = d>=1.5 and i in (1,4,5,12,19,20,23,27,36,41,48,51)
        up = -min(2.6,n-last) if last and n>last and d>=.75 else (-1.57 if heavy else -.17)
        if mode=='call':
            play('horn',p,d,n,.66*a,bend=.23,mode='sing')
            play('va',p,d,n,.52*a,bend=.58,mode='sing')
            play('vc',p,d,n-12,.45*a,pan=.30)
            bow(p,d,n,.73*a,up,turn)
            if j==0 or d>=.74:
                finger(p,d,n,.76*a)
        elif mode=='horse':
            finger(p,d+.045,n,1.04*a,down=(j%2==0))
            if j==0 or d>=1.:
                finger(p+.022,d+.08,n-12,.78*a,.35,True)
            if d>=.75 and i in (12,14,16,19):
                tremolo(p+.064,d-.08,n,.79*a)
            if d>=.5:play('va',p,d,n-12,.71*a,mode='sing')
            if i<16 or i in (17,18,19):
                flute(p,d,n,.81*a,heavy)
            if i>=14:
                play('vn',p,d,n,.72*a,mode='sing')
                bow(p,d,n-12,.66*a,.43*up)
        elif mode=='cloud':
            flute(p,d,n,.97*a,heavy)
            if i>=23:
                bow(p,d,n-12,.87*a,up,turn,side=.23)
                play('va',p,d,n-12,.44*a,mode='sing',bend=-.52*up)
            if i>=25:play('vn',p,d,n,.50*a,mode='sing',bend=.6)
        else:
            peak = mode=='company'
            # Ornament above a singing bowed unison. The horn answers low.
            bow(p,d,n-12,.92*a,up,turn)
            play('va',p,d,n-12,.68*a,bend=.5,mode='sing')
            play('vn',p+.018,d,n,.71*a,bend=.41,mode='sing')
            if i%2==0 or peak or i==7:
                flute(p,d,n,.89*a,heavy)
            if d>=.42:
                play('horn',p,d,n-12,.46*a,bend=.26)
                if peak:
                    play('trumpet',p,d,n-12,.22*a,bend=.29)
                    play('vn',p+.013,d,n,.44*a,pan=.30,take=1,mode='sing')
                if turn:
                    tremolo(p,d*.95,n,.65*a)
                elif d>.75 or j==0:
                    finger(p,d,n,.62*a)
        p+=d
        last=n


def spray(p,v):
    for j,n in enumerate([47,50,52,55,57,59,62,64,67,69,71,74,76,79,81,83,86]):
        play('harp',p-1.37+j*.082,1.57,n,v*(.40+.48*j/17),pan=-.64+.74*j/17)
    sweep(p-.81,[62,67,69,71,74,76,79,81],v*.81,.10,-.29)


def compose():
    for i in range(len(MELODY)):
        p=4*i
        if i<4:
            backing(i,.77,.66 if i>1 else 0,.74)
            pulse_drum(i,1.08)
            lead(i,'call',1.05)
            if i in (0,2):
                open_sky(p,.76)
                # High, brief reed answer above the low drum calls.
                for j,n in enumerate([74,76,79,76] if i==0 else [79,76,74,71]):
                    flute(p+.28+j*.34,.34 if j<3 else .93,n,.48 if j<3 else .61,not j)
            if i==0:
                strike('tenor_ff_1',-.35,.78,.23,2.4,.79)
                strike('tenor_fff_2',-.16,.71,-.23,0,.79)
            if i in (1,3):
                sweep(p+1.86,[74,76,79,81,79,76,74,71],.93,.18)
        elif i<12 or 32<=i<48:
            k=(i-4)%8 if i<12 else (i-32)%8
            peak=i>=32
            level=[1.,.91,.93,.79,1.01,.95,.88,.83][k]*(1.10 if peak else 1.)
            backing(i,level,.95*level,level*(.99 if peak else .70))
            lead(i,'company' if peak else 'hook',level*1.07)
            pulse_drum(i,level*(.98 if peak else .91))
            if k in (0,4):
                open_sky(p,1.02 if peak else .83)
                spray(p,.78)
            if k in (0,2,4,6):
                # Inside response, low and fast.
                accents=[50,57,59,62] if k in (0,4) else [59,57,55,52]
                for j,n in enumerate(accents):
                    play('vc',p+2+.5*j,.48,n,.5*level,pan=.30,bend=.21)
            if i in (7,11,35,39,43):
                pickup = [67,69,71,74] if i not in (35,43) else [79,76,74,71]
                for j,n in enumerate(pickup):
                    flute(p+1.83+.29*j,.28,n,.52,False)
            if k in (1,3,5,7):
                notes=[62,64,67,69,71,74,76,74] if k!=5 else [76,74,71,69,67,64,62,57]
                sweep(p+1.94,notes,.84*level,.238,.58)
            if peak and k in (0,2,5):
                bell(p,74 if k==0 else 76,.55)
        elif i<20:
            lead(i,'horse',1.15)
            backing(i,.84,1.15,.71 if i>=16 else .21)
            pulse_drum(i,.87,True)
            if i in (12,16):open_sky(p,.93)
            if i in (13,15,17):
                strike('crash_hit_ff_tight',p+3,.47,.17,3.1,.59)
        elif i<28:
            a=(i-20)/8
            backing(i,.57+.35*a,.62 if i>25 else 0,.0 if i<24 else .51)
            lead(i,'cloud',.90+.12*a)
            if i==20:
                bell(p,79,.58)
                strike('susp_hit_hardmall_mf',p,.36,.41,3.,4.36)
            if i in (20,22,25):spray(p,.54)
            if i%2==0:
                sweep(p+1.57,[50,55,59,62,67,69,71,74],.52,.22)
                finger(p+3.39,.89,67,.51,.37,slide=2.)
            else:
                tremolo(p+.23,1.3,62 if i!=25 else 67,.44,.48)
                for j,n in enumerate([52,59,62,64,67]):
                    play('harp',p+1.76+.35*j,1.36,n,.39)
            if i>=24: drum(p,.56+.11*(i-24))
            if i==27:roll(p+1.5,2.5,1.16)
        elif i<32:
            lead(i,'call',.95)
            backing(i,.74,.94,.65)
            pulse_drum(i,.96,True)
            if i in (28,30):strike('gong_hit_f',p,.61,.27,.17,4.5)
            if i==31:
                sweep(p+3.1,[50,55,57,59,62,64,67,69],.96,.112)
        else:
            backing(i,1.02,.78 if i<50 else 0,1.1)
            lead(i,'company' if i<50 else 'call',1.13)
            if i in (48,51):open_sky(p,1.15)
            if i==51:
                drum(p,1.38)
                strike('gong_hit_ff',p,.76,.14,-3.,7.9)
                play('vn',p,3.68,74,.77,bend=.45,mode='fall')
                play('brass',p,3.86,38,.56)
                bell(p+.15,86,.46)
            else:pulse_drum(i,1.03)
            if i==50:spray(p+4,.86)


if __name__=='__main__':
    band.render(compose,TIME,'wx_dujiang','一剑渡江',room=.48)
