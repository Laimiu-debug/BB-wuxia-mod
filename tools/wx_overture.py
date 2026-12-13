"""万仞云开 • original orchestral study for the open road, separate from the game's music.

The VSCO 2 CE performers supply single instrumental notes (CC0), never phrases or loops.
https://versilian-studios.com/vsco-community/
Rebuild with wx_orchestra_cache.py, then this file. Needs numpy, scipy and ffmpeg.
"""
from pathlib import Path
from functools import lru_cache
import json
import math
import random
import subprocess
import warnings
import numpy as np
from scipy.io import wavfile
from scipy import signal

ROOT = Path(__file__).resolve().parents[1]
BANK = ROOT / 'dist/wx_qa/wx_orchestra'
OUT = ROOT / 'art/wx_huajuan/wx_drafts'
OUT.mkdir(exist_ok=True, parents=True)
SR = 44100
rng = random.Random(19780502)
noise = np.random.default_rng(38761)
ROAD_TEMPOS = [84,85,86,89] + [95,96,97,96,96,98,98,92] + [84,85,86,85,88,90,92,97] + [101,100,101,99,99,100,99,94] + [93,90,82,70]
def clock(p):
    i = max(0, min(len(tempos)-1, math.floor(p/4)))
    return .28 + starts[i] + (p-i*4)*60/tempos[i]

def prepare(grid):
    global tempos, starts, N, mix, score, noise
    rng.seed(19780502)
    noise = np.random.default_rng(38761)
    tempos = grid
    starts = np.r_[0, np.cumsum(240/np.array(tempos))]
    N = int((clock(len(tempos)*4)+4)*SR)
    mix = np.zeros((N,2), np.float32)
    score = []

def note_id(p):
    return 12*(int(p[-1])+1) + 'C D EF G A B'.index(p[0]) + int('#' in p)
pitchset = {}
for folder in BANK.iterdir():
    if folder.is_dir() and folder.name!='perc':
        pitchset[folder.name] = {note_id(f.stem)+(0 if folder.name=='harp' else 12):f for f in folder.glob('*.wav')}

def tone_filter(y, lo, hi):
    return signal.sosfilt(signal.butter(2, [lo, hi], btype='band', fs=SR, output='sos'), y, axis=0).astype(np.float32)

@lru_cache(maxsize=88)
def sample(path):
    with warnings.catch_warnings():
        warnings.simplefilter('ignore', wavfile.WavFileWarning)
        sr, x=wavfile.read(path)
    assert sr==SR
    if x.ndim==1: x=np.column_stack((x,x))
    x=x[:10*SR].astype(np.float32)
    kind=path.parent.name
    x /= max(1e-8, np.max(abs(x)))
    bass = kind in ('vc','vcs','brass','tuba','perc')
    x=tone_filter(x, 27 if bass else 85, 15000 if kind=='perc' else 14200)
    a=np.max(abs(x),axis=1)
    # Align attacks rather than the file boundary. Keep bow noise and wind onset.
    t=int(np.argmax(a>0.085*np.max(a)))
    cut=max(0,t - int(.019*SR))
    x=x[cut:].copy()
    b=x[:min(len(x)//441,240)*441]
    frames=np.sqrt(np.mean(b.reshape((-1,441,2))**2,axis=(1,2)))
    peak=np.percentile(frames,94) if kind!='perc' else np.max(frames)
    gain=min(0.17/max(peak,1e-4), .95/np.max(abs(x)))
    x *= gain
    return x, (t-cut)/SR

def pan_add(at,z,pan,vol,spread=.63):
    offset=int(at*SR)
    if offset>=N:return
    if offset<0:
        z=z[-offset:];offset=0
    z=z[:N-offset]
    if not len(z):return
    # Preserve the stereo section and place the desk in the hall.
    middle=(z[:,0]+z[:,1])*.5
    side=(z[:,0]-z[:,1])*(.5*spread)
    a=math.pi*(1+max(-.98,min(.98,pan)))/4
    mix[offset:offset+len(z),0]+=(middle+side)*(vol*math.cos(a))
    mix[offset:offset+len(z),1]+=(middle-side)*(vol*math.sin(a))

desk={'horn':-.30,'brass':.31,'trumpet':.13,'tuba':.20,'vn':-.41,'va':.13,'vc':.38,
      'vns':-.49,'vcs':.46,'fl':-.11,'reed':.10,'harp':-.66}
shorts=('vcs','vns','harp')
def play(inst,p,d,n,v,pan=None,bend=0.,mode='norm',late=0.,take=0):
    if n is None or v<=0 or d<=0:return
    start=clock(p)
    dur=clock(p+d)-start
    if pan is None:pan=desk[inst]
    candidates=sorted(pitchset[inst],key=lambda k:abs(k-n))
    key=candidates[take] if take and abs(candidates[take]-n)<5.5 else candidates[0]
    src,lead=sample(pitchset[inst][key])
    onset=rng.uniform(-.014,.015) + late
    vol=v*rng.uniform(.956,1.046)*{'vn':.85,'va':.86,'vc':.92,'vns':1.16,'vcs':1.17,'fl':1.15,'horn':.82,'tuba':1.05,'reed':.54,'brass':.86}.get(inst,1.)
    # Leave the high line to the Chinese leads between tuttis. Keep the
    # low strings present so the change in perspective never thins the bass.
    bar = p/4
    road = len(tempos)==32
    if road:
        space = np.interp(bar, [0,2,4,11,12,15.5,19.9,32], [.9,.52,0,0,1,1,0,0])
    else:
        space = np.interp(bar, [0,3.9,11,12,18,20,23.5,28,32,52], [.38,0,0,.63,.55,1,1,.32,0,0])
    if inst in ('horn','brass','trumpet'):
        vol *= .96 - .41*space
    elif inst in ('vn','va','vns','reed'):
        vol *= .98 - .30*space
    elif inst in ('fl','harp'):
        vol *= 1.03 + .06*space
    cents=rng.uniform(-4.8,4.8)
    release=min(.35,max(.09,dur*.30)) if inst not in shorts else .095
    if inst=='harp':release=.58
    if mode=='sing':release=min(.26,max(.069,dur*.4))
    npts=int(SR*(dur+release+lead))
    t=np.arange(npts,dtype=np.float32)/SR
    rate=2**((n-key+cents*.01)/12)
    if bend or mode=='sing':
        # Connected bamboo/huqin-like phrasing. The scoop belongs to this note.
        initial=-bend*np.exp(-18*t)
        vibr=np.sin((2*np.pi*rng.uniform(4.6,5.5))*t+rng.uniform(-.3,.3))*.072*np.clip((t-.17)*3,0,1)
        glide=np.where(t>dur-.075,-.085*np.clip((t-dur+.075)*8,0,1),0.)
        pos=np.cumsum(np.exp2((initial+vibr+glide)/12)*rate,dtype=np.float64)
    else:
        pos=np.arange(npts)*rate
    size=np.searchsorted(pos,len(src)-2)
    if not size:return
    pos=pos[:size];t=t[:size]
    f=pos.astype(np.int32)
    frac=(pos-f).astype(np.float32)[:,None]
    z=(src[f]*(1-frac)+src[f+1]*frac)
    attack=.004 if inst in shorts else min(.047,.09*dur)
    amp=np.sin(np.minimum(1,t/attack)*np.pi*.5)
    release_at=min(dur+lead, max(.04, t[-1]-.035))
    # In float32 the cosine of the last release sample may be slightly negative.
    fade = np.cos(np.clip((t-release_at)/max(.001,t[-1]-release_at),0,1)*np.pi*.5)
    amp *= np.maximum(0.,fade)**1.6
    if inst not in shorts:
        x=np.clip((t-lead)/dur,0,1)
        amp*=.79+.23*np.sin(np.pi*x)+.075*x
        if mode=='rise':amp*=.31+.79*x
        if mode=='fall':amp*=1.1-.77*x
        if mode=='sing':amp*=1.055-.17*x
    z*=amp[:,None]
    pan_add(start+onset-lead-(.020 if inst not in shorts else .001),z,pan,vol)
    score.append((inst,round(p,4),round(d,4),n,round(v,3)))

def strike(name,p,v,pan=0.,semitones=0.,ring=2.,reverse=False,delay=0.):
    src,lead=sample(BANK/'perc'/(name+'.wav'))
    speed=2**((semitones+rng.uniform(-.12,.12))/12)
    pos=np.arange(0,min(len(src)-2,int(ring*SR*speed)),speed)
    i=pos.astype(np.int32); frac=(pos-i).astype(np.float32)[:,None]
    z=src[i]*(1-frac)+src[i+1]*frac
    tail=min(len(z),int(SR*min(.52,ring*.43)))
    z[-tail:]*=np.cos(np.linspace(0,np.pi/2,tail,dtype=np.float32))[:,None]**2
    z[:125]*=np.linspace(0,1,125,dtype=np.float32)[:,None]
    when=clock(p)+delay+rng.uniform(-.007,.007)
    if reverse:pan_add(when-len(z)/SR,z[::-1],pan,v,.94)
    else:pan_add(when-lead/speed,z,pan,v*(1.40 if 'drum' in name or 'tenor' in name else 1.18),.84)
    score.append((name,round(p,4),0.,0,round(v,3)))

def drum_skin(p,v,root=68):
    # A pair of asymmetric membrane modes, low body and short stick noise.
    t=np.arange(int(SR*.99))/SR
    rate=rng.uniform(.968,1.03)
    body=np.zeros(len(t))
    for r,amp,d in [(1,.55,.228),(1.54,.38,.129),(2.18,.18,.14),(3.46,.12,.095),(5.4,.05,.054)]:
        phase=(t+.021*(1-np.exp(-t*44)))*root*rate*r
        body+=np.sin(phase*2*np.pi)*np.exp(-t/d)*amp
    click=tone_filter(noise.normal(0,1,len(t)),240,3670)
    y=(body+click*np.exp(-t*54)*.38)*np.minimum(1,t*560)
    pan_add(clock(p)-.004,np.column_stack([y,y]),.02,.73*v,.05)

def bamboo(p,d,n,v,leader=False,gong=2):
    # Short neighbouring-note turns, finger transitions, and a bright membrane
    # colour over a recorded flute. No isolated plucked lead.
    dur=clock(p+d)-clock(p)
    t=np.arange(int(SR*(dur+.077)))/SR
    bend=-.64*np.exp(-t*39)
    if leader:
        bend-=1.15*np.exp(-t*22)
    upper=3 if (n-gong)%12 in (4,9) else 2
    lower=3 if (n-gong)%12 in (0,7) else 2
    if d>.85 and n>=69:
        bend+=upper*np.exp(-((t-.091)/.022)**4)
    if d>1.28:
        bend-=lower*np.exp(-((t-dur*.665)/.021)**4)
    vib=np.sin(2*np.pi*(t*5.2+.19*t*t))*np.clip((t-.14)*3.6,0.,1.)
    freq=440*np.exp2((n-69+bend+vib*.131+.019)/12)
    phase=(2*np.pi/SR)*np.cumsum(freq)
    air=noise.normal(0,1,len(t))
    breath=tone_filter(air,3300,10100)
    env=np.sin(np.clip(t*33,0,1)*np.pi/2)
    env*=np.cos(np.clip((t-dur+.067)/.143,0,1)*np.pi/2)**2
    env*=1-.23*t/max(.04,dur)+.08*vib+.118*np.exp(-((t-.06)/.057)**2)
    # Alternate the finger attack and occasional re-articulation within a long note.
    shape=.5*np.sin(phase)+.21*np.sin(phase*2+.15)+.115*np.sin(phase*3+.21)+.067*np.sin(phase*4+.48)
    shape+=.052*np.sin(phase*5+.65)+.034*np.sin(phase*6+.18)+.015*np.sin(phase*7)
    z=shape*(.41+.013*breath)+breath*(.012+.053*np.exp(-t/.061))
    z=z*env
    pan_add(clock(p)+.009,np.column_stack((z,z)),-.04,.86*v,.08)

def mono(tag, p, d, n, v, wave, side, jitter=.007):
    t = clock(p) + rng.uniform(-jitter, jitter)
    weight={'huqin':1.28, 'pipa':1.18, 'bell':1.12}.get(tag,1.)
    pan_add(t, np.column_stack((wave, wave)), side, v*weight)
    score.append((tag, round(p, 4), round(d, 4), n, round(v, 3)))


def finger(p, d, n, v, side=-.55, down=True, slide=0):
    """A close bridge pluck. Different standing-wave nodes for pick and return.
    Two beating polarizations, with independent damping of each partial.
    """
    f = 440 * 2 ** ((n-69+rng.uniform(-.048,.048))/12)
    duration = clock(p+d)-clock(p)
    t = np.arange(int((duration+.067)*SR))/SR
    phase = np.cumsum(2*np.pi*f/SR * np.exp2(
        (.225*np.exp(-t*52) + slide*np.clip((t-.094)/.135,0,1)**1.5) / 12))
    attack = rng.uniform(.146,.196) if down else rng.uniform(.105,.135)
    y = np.zeros_like(t)
    for i in range(1, min(19, int(13600/f))):
        hz = i*f
        gain = np.sin(np.pi*i*attack) * (.74 + .32*np.exp(-((hz-690)/280)**2) +
            .47*np.exp(-((hz-1580)/620)**2)) / i**1.15
        x = phase*i*(1+.000034*i*i)
        y += gain*np.exp(-t*(3.03+1.16*i+.048*i*i))*(np.sin(x)+.24*np.sin(1.0023*x+.56))
    scrape = tone_filter(noise.normal(size=len(t)), 1260, 11400)
    # The first 25 ms are carried by a real string transient. The
    # resonant lower partials stay audible after the nail noise is gone.
    y = .193*y + .085*scrape*np.exp(-t*154)
    if d>.35:
        play('harp',p,min(1.1,d),n,.30*v,pan=side,take=int(not down))
    env = np.minimum(1,t*910)*np.cos(np.clip((t-duration)/.067,0,1)*np.pi/2)**2
    mono('pipa',p,d,n,v*rng.uniform(.93,1.04),y*env,side,jitter=.010)


def tremolo(p, length, n, v, side=-.50):
    k = max(2, round((clock(p+length)-clock(p))*13.25))
    for i in range(k):
        vol = [.94,.71,.67,.60,.75][i%5]*(1.0-.32*i/k)
        finger(p+length*i/k, min(.63,length*(k-i)/k+.08), n,
               1.12*v*vol, side, down=(i%5!=4))


def sweep(p, notes, v, width=.125, side=-.6):
    for i, n in enumerate(notes):
        finger(p+i*width, .62 if i<len(notes)-1 else 1.3, n, v*(.81+.19*(i%3==0)), side, i%2==0)


def bow(p, d, n, v, approach=0, turn=False, side=.12, gong=7):
    """Sliding bowed solo tone with a changing nasal formant and a little bow noise.
    Keep grace notes between the five scale degrees at phrase boundaries.
    """
    dur = clock(p+d)-clock(p)
    t = np.arange(int((dur+.085)*SR))/SR
    rate = rng.uniform(4.55,5.83)
    vib = np.sin(2*np.pi*t*(rate+.36*np.sin(t*2.2)))*np.clip((t-.077)*5.12,0,1)
    glide = min(.16,.32*dur)
    bend = approach*.5*(1+np.cos(np.pi*np.minimum(1,t/glide)))
    bend += .194*vib - .17*np.exp(-24*t)
    if turn and dur > .32:
        bend += (3 if (n-gong)%12 in (4,9) else 2)*.965*np.exp(-((t-dur*.65)/.036)**4)
    f = 440*2**((n-69)/12)
    pitch = f * np.exp2((bend+.03*np.sin(17*t))/12)
    phase = (2*np.pi/SR)*np.cumsum(pitch)
    y = np.zeros_like(t)
    for i in range(1, min(16,int(8900/f))):
        hz = f*i
        g = 1.0 + 1.62*np.exp(-((hz-1125)/375)**2) + 1.48*np.exp(-((hz-2480)/652)**2)
        a = (1 if i%2 else .85) * g / i**1.16
        y += a*np.sin(phase*i+.11*i)*(.96+.074*np.sin(t*19+i))
    hair = tone_filter(noise.normal(size=len(t)),3250,10300)
    y = .109*y + (.016+.040*np.exp(-t*48))*hair
    # Two gently staggered bow attacks soften the start of sustained notes.
    if dur>.32: play('va',p,d,n,.33*v,pan=side+.06,bend=-approach*.47,mode='sing',take=1,late=.009)
    env = np.sin(np.minimum(t/.032,1)*np.pi*.5)
    env *= np.cos(np.clip((t-dur+.051)/.135,0,1)*np.pi/2)**2
    env *= .82+.16*np.sin(np.pi*t/dur)+.065*vib+.11*np.exp(-t*14)
    mono('huqin', p, d, n, v, y*env, side)


def bell(p, n, v, side=.48):
    t = np.arange(int(SR*2.3))/SR
    f = 440*2**((n-69)/12)
    z = sum(amp*np.sin(t*2*np.pi*f*x)*np.exp(-damp*t)
            for x,amp,damp in ((.5,.11,3.7),(1.,.35,2.9),(1.002,.16,2.35),
                               (2.008,.16,3.2),(2.746,.1,6.1),(4.2,.045,8.4)))
    mono('bell',p,1.,n,v,z*np.minimum(1,t*470)*np.minimum(1,(2.3-t)*9),side)


def stroke(p,intensity):
    # Short, damped wooden strokes in the spaces left by the low drums.
    t=np.arange(int(SR*.30))/SR
    attack=signal.sosfilt(signal.butter(1,[650,7200],btype='band',fs=SR,output='sos'),noise.normal(size=len(t)))
    note=(.21*np.sin(2*np.pi*t*630)+.31*np.sin(2*np.pi*t*840)+.19*attack)*np.exp(-t*40)*np.clip(t*770,0,1)
    pan_add(clock(p)+rng.uniform(-.009,.009),np.column_stack((note,note)),.39,.57*intensity)

def drum(p,v=1.,side=0,depth=0):
    drum_skin(p,v,65 if depth==0 else 84)
    strike('bdrum_ff_1' if depth==0 else 'bdrum3_fff_1',p,1.35*v,.03, -1 if depth==0 else 1.6,2.23)
    strike('tenor_fff_2' if depth==0 else 'tenor_ff_1',p,.93*v,-.30+.15*side,-2,1.22,delay=.012)
    strike('tenor_f_1',p,.73*v,.32,-4.1,.88,delay=.023)
def roll(p,beats=1.,v=1.):
    for k in range(round(beats*4)):
        x=(k+1)/(beats*4)
        strike('tenor_ff_1' if k%2 else 'tenor_f_1',p+k*.25,v*(.20+x*.74),.41*(-1)**k,3.2-x*5.5,.79)
        if k%2==0:strike('bdrum_muted_ff_1',p+k*.25,.64*x*v,-.13,-.8,.84)
def open_sky(p,v=1.):
    strike('crash_hit_ff_loose',p,.96*v,.31,-1.8,5.25)
    strike('gong_hit_ff',p,.56*v,-.35,-.8,7.7)
    if p>1:strike('susp_hit_hardmall_mf',p,.72*v,.18,-1.6,1.6,True)

# D gong. Each bar is written out to keep the answers and the return distinct.
# bass, cello, viola, upper bowed line, horn
harmony={
  'D':(38,45,54,62,57),'D9':(38,45,52,66,57),'B':(35,42,54,62,57),
  'G':(31,43,50,59,57),'Gs':(31,43,52,62,59),
  'A':(33,45,52,62,57),'E':(40,47,55,62,59),
  'F':(30,42,57,64,54),'Db':(33,45,54,62,57),
  'Bm':(35,47,54,62,59),'As':(33,45,55,64,59)
}
route=['D','G','B','A','D','B','G','Db','B','Gs','E','A',
       'D9','F','G','A','Bm','G','E','A',
       'D','B','Gs','Db','B','G','As','A','G','Bm','A','D']
def bed(i,level,brilliance,motion):
    p=i*4
    bass,low,mid,top,fifth=harmony[route[i]]
    shape='rise' if i in (3,7,11,15,18,19,27,29,30) else ('fall' if i in (1,12,14,31) else 'norm')
    play('vc',p,3.89,low,.54*level,mode=shape)
    play('vc',p,3.86,bass,.56*level,pan=.22,mode=shape)
    play('va',p,3.92,mid,.36*level,mode=shape)
    play('vn',p,3.89,top,.31*level,mode=shape)
    play('vn',p,3.80,fifth+12,.25*level,pan=-.06,mode=shape,take=1)
    if brilliance>0:
        play('horn',p,3.75,fifth,.35*brilliance,mode=shape)
        play('brass',p,3.67,low,.42*brilliance,mode=shape)
        play('tuba',p,3.65,bass,.44*brilliance,mode=shape)
    if i in (0,4,6,8,11,16,20,22,24,26,28,30,31):
        # Add the acoustic weight of a contrabass an octave below the cello.
        play('vc',p,3.3,max(bass-12,22),.48*level,pan=.04,mode='fall')
    if motion>0:
        values=[[.86,.45,.72,.43,.85,.48,.60,.39],
                [.92,.45,.50,.84,.41,.55,.88,.37]][i%2]
        for j in range(8):
            lo=[low,low,mid,low,low,mid,low,mid][j]
            if j in (1,5) and motion<.71:continue
            play('vcs',p+j*.5,.42,lo,values[j]*motion*.83)
            if j in (0,3,4,6) or motion>.9:
                play('vns',p+j*.5+.023,.38,[top,fifth,mid+12,fifth][j%4],values[j]*motion*.55)
            if j in (0,4):
                play('vcs',p+j*.5-.018,.59,bass,.54*motion,pan=-.09,take=1)
    if i in (0,2,4,6,8,10,12,13,14,15,16,17,18,19,20,22,24,26,27,28,30,31):
        # Open, lightly staggered river-like chords, never a constant plucked ostinato.
        for j,n in enumerate([bass,low,mid,fifth,top,mid+12,fifth+12]):
            play('harp',p+j*.058,2.35,n,.39*level*(1 if j<4 else .72))

def run_up(p,v,octaves=0):
    notes=[50,52,54,57,59,62,64,66,69,71,74,76,78,81,83,86,88,90]
    for j,n in enumerate(notes):
        play('harp',p-1.6+j*.087,1.37,n+octaves*12,v*(.35+.44*j/18),pan=-.55+.49*j/18)

# Upper question and answer. Pauses are as important as the unison.
theme=[
[(74,1.65),(76,.35),(78,1.0),(76,.5),(74,.5)],
[(71,1.46),(69,.54),(66,1.47),(64,.53)],
[(62,.94),(66,.50),(69,.56),(71,1.34),(74,.41),(71,.25)],
[(69,2.55),(None,.45),(64,.5),(66,.5)],
[(71,1.0),(74,.75),(76,.25),(78,1.53),(81,.47)],
[(83,1.40),(81,.60),(78,1.0),(76,.5),(74,.5)],
[(71,.84),(69,.42),(66,.74),(64,1.11),(66,.39),(69,.50)],
[(69,2.25),(None,.25),(71,.50),(69,.5),(66,.5)]]
intro=[
[(62,1.52),(69,.48),(71,1.0),(69,.5),(66,.5)],
[(62,2.4),(None,.60),(57,.50),(59,.50)],
[(62,1.4),(66,.60),(69,1.5),(71,.5)],
[(76,1.72),(74,.50),(71,.28),(69,.64),(64,.36),(69,.50)]]
mist=[
[(74,2.4),(76,.42),(78,.68),(81,.50)],
[(78,.74),(76,.26),(74,.72),(71,.28),(69,1.7),(None,.30)],
[(71,.64),(74,.36),(76,1.38),(74,.40),(71,.22),(69,.5),(66,.50)],
[(64,2.15),(66,.45),(69,.40),(66,.65),(64,.35)],
[(62,.83),(66,.47),(71,.70),(74,1.67),(76,.33)],
[(78,1.4),(81,.60),(83,1.02),(81,.45),(78,.53)],
[(76,1.40),(74,.38),(71,.22),(69,.87),(71,.63),(74,.50)],
[(76,1.98),(None,.37),(64,.65),(66,.50),(69,.50)]]
last=[
[(83,1.42),(81,.58),(78,.9),(76,.6),(74,.50)],
[(71,1.5),(69,.5),(66,.60),(69,.40),(74,1.)],
[(76,1.85),(74,.35),(71,.31),(69,.49),(64,.36),(69,.64)],
[(74,3.75),(None,.25)]]
reprise=theme[:5]+[
[(83,1.49),(81,.51),(78,.75),(76,.25),(74,1.0)],
[(76,.75),(78,.25),(81,1.5),(78,.45),(76,.55),(74,.5)],
[(69,1.38),(71,.62),(74,.80),(76,.45),(78,.75)]]
def melody(i,bar,strength,kind):
    assert abs(sum(d for _,d in bar)-4)<.0001,(i,bar)
    p=i*4
    for j,(n,d) in enumerate(bar):
        if n is None:
            p+=d
            continue
        amount=strength*(1.05 if d>1.2 else (.81 if d<.51 else .92))
        curve=.84 if (j==0 or d>1.35) else .22
        if kind=='summon':
            play('horn',p,d,n,.57*amount,bend=curve*.32)
            bow(p,d,n,.91*amount,-curve*1.54,j==0,gong=2)
            if i in (0,2) and j==0:
                bell(p,n+12,.43)
                finger(p,1.48,n,.62,side=-.46)
            play('va',p+.012,d,n,.58*amount,bend=curve*.5,mode='sing')
            play('vc',p,d,n-12,.5*amount,pan=.24,late=-.027)
            if i>1:play('vn',p,d,n,.43*amount,pan=-.14,late=-.018)
        elif kind=='cloud':
            bamboo(p,d,n,amount,j==0)
            play('fl',p,d,n,1.06*amount,bend=curve*1.68,mode='sing')
            play('reed',p,d,n,.19*amount,pan=.17,bend=curve*1.6,mode='sing',late=-.006)
            play('va',p+.045,d,n-12,.47*amount,pan=.23,bend=curve*.8,mode='sing')
            if i>=15:
                bow(p,d,n-12,.63*amount,-curve*1.14,d>1.33,side=.28,gong=2)
            if i>=16:play('vn',p,d,n,.54*amount,bend=curve*.62,mode='sing')
            if d>1.2 and i in (12,14,15,16,18,19):
                # Upper-neighbour flick. A bright attack over a long sung note.
                play('fl',p-.116,.103,n+(3 if n%12 in (6,11) else 2),.435*amount,mode='sing')
        else:
            peak=kind=='crest'
            play('vn',p,d,n,.91*amount,bend=curve*.69,mode='sing')
            play('va',p+.015,d,n-12,.63*amount,pan=.23,bend=curve*.76,mode='sing')
            play('vc',p,d,n-12,.36*amount,pan=.37,late=.008)
            play('horn',p,d,n-12,.56*amount,pan=-.18,bend=curve*.29)
            bow(p,d,n-12,.77*amount,-curve*2.1,d>1.5 and i%2==0,gong=2)
            if i in (4,6,8,9,10,20,21,22,24,26,28,31):
                bamboo(p,d,n,.74*amount,j==0)
            if d>=.40:
                play('fl',p+.036,d*.98,n,.53*amount,bend=curve*1.36,mode='sing')
            if peak:
                play('trumpet',p,d,n-12,.26*amount,bend=curve*.28)
                play('vn',p,d,n,.51*amount,pan=.17,late=.020,take=1)
                if d>=.9:play('horn',p,d,n-12,.37*amount,pan=.23,late=.034,take=1)
        p+=d

def compose():
    for i,line in enumerate(intro+theme+mist+reprise+last):
        p=i*4
        if i<4:
            bed(i,.66+i*.084,.73+i*.045,.0 if i<2 else .55)
            melody(i,line,.84+.047*i,'summon')
            if i in (0,2):
                drum(p,1.16)
                drum(p+1.5,.66,1,1)
                drum(p+3,.81)
            if i==0:
                open_sky(0,.67)
                for j,n in enumerate([74,76,78,81,83]):
                    play('fl',p+1.64+.277*j,.27 if j<4 else .8,n,.56,bend=.19,mode='sing')
                    bamboo(p+1.64+.277*j,.27 if j<4 else .8,n,.61)
            if i==2:
                sweep(p-.93,[50,52,54,57,59,62,64,66,69],.67,.097)
                finger(p+.35,1.29,69,.68,side=-.38,slide=2.)
            if i==1:
                strike('gong_hit_f',p,.38,.50,2.0,4.0)
                for j,n in enumerate([81,78,76,74,71]):
                    play('fl',p+1.6+j*.29,.30,n,.48,mode='sing')
            if i==3:
                drum(p,.86); roll(p+2,2,.97); run_up(p+4,.66)
        elif i<12 or 20<=i<28:
            k=(i-4)%8
            peak=i>=20
            a=[1.0,.85,.96,.78,.90,1.,.86,.75][k]*(1.17 if peak else .96)
            bed(i,a,.93*a,a*.98)
            melody(i,line,a*1.02,'crest' if peak else 'wind')
            if k in (0,4):
                open_sky(p,1.06 if peak else .75)
                if k==4:run_up(p,.57)
            if k in (0,4,6):
                bell(p,74 if k==0 else 81,.39)
            if k in (1,5):
                sweep(p+1.69,[74,71,69,66,64,62,59,57],.49,.188)
            if k==3:
                tremolo(p,1.9,69,.63)
            if k in (1,3,6):
                # Short contrary responses in the lower register.
                for j,n in enumerate([50,54,57,59] if k!=6 else [55,54,52,50]):
                    play('vc',p+2+.5*j,.45,n,.50*a,pan=.27,bend=.22)
            if k%2==0:
                for loc in [1.,2.5,3.75]:
                    stroke(p+loc,a*.82)
            if k in (3,7) and peak:
                for j,n in enumerate([74,76,78,81,83,86,83,81]):
                    play('fl',p+j*.25,.245,n,.52,mode='sing')
            hits=[(0,1.),(1.5,.56),(2.5,.58),(3,.63)] if k%2==0 else [(0,.88),(2,.64)]
            if k in (3,7): hits=[(0,.86),(1,.68)]
            for loc,g in hits:drum(p+loc,g*a,depth=int(loc%1>0))
            if peak or k in (0,4,5):
                for j in (1,2,4,7) if k%2==0 else (1,3,5):
                    strike('tenor_mf_1',p+j*.50,.59*a,(-1)**j*.43,1.4 if j%2 else -.75,.73)
            if k in (3,7):
                if i!=11:roll(p+2,2,.87*a)
                else:strike('gong_hit_f',p+2,.31,.28,-.9,7)
            if peak and k in (0,2,4,6):
                strike('Timpani2_Hit_v4_rr1_Sum',p,1.1,-.17,3.6 if k in (0,6) else .5,1.6)
        elif i<20:
            u=i-12
            level=[.59,.55,.54,.62,.70,.77,.85,.91][u]
            bed(i,level,0 if u<4 else level*.55,0 if u<5 else .55)
            melody(i,line,.82+u*.038,'cloud')
            if u==0: strike('susp_hit_hardmall_mf',p,.40,.3,4.0,4.8)
            if u in (0,2,4,6): run_up(p,.49)
            if u in (0,2,5):
                finger(p+1.11,1.45,62,.63,.54,slide=2.)
                bell(p,78 if u==5 else 74,.32)
            if u in (0,1,2,3):
                for j,n in enumerate([62,69,71,76,78] if u%2==0 else [76,74,69,66,64]):
                    play('harp',p+1.65+j*.37,1.36,n,.33,pan=.5)
            if u>=4:
                drum(p,.57+(u-4)*.13)
                if u>4:drum(p+1.5,.52,1,1)
            if u==7:
                roll(p+1.5,2.5,1.26); run_up(p+4,.76)
                strike('gong_hit_f',p+4,.53,-.27,-3.,2.48,True)
        else:
            weight=[1.17,1.06,1.,1.14][i-28]
            bed(i,weight,weight,.91 if i<30 else 0.)
            melody(i,line,weight,'crest')
            if i in (28,31):open_sky(p,1.17)
            drum(p,1.23)
            if i!=31:drum(p+1.5,.78,1,1)
            if i==29:drum(p+3,.81)
            if i==30:
                roll(p+2.,2.,1.29);run_up(p+4,.92)
            if i==31:
                play('horn',p,3.94,50,.83)
                play('brass',p,3.84,38,.48)
                play('fl',p,3.72,86,.39,bend=.63,mode='fall')
                strike('gong_hit_ff',p,.98,.18,-2.4,7.)

def hall(x):
    # Short reflecting walls followed by a longer diffuse dark tail.
    length=int(3.8*SR)
    t=np.arange(length)/SR
    y=np.zeros_like(x)
    for ch in range(2):
        early=np.zeros(length)
        for ms,vol in [(21,.33),(37,.23),(59,.18),(78,.20),(134,.095)]:
            early[int(SR*(ms+rng.uniform(-5.,5.))/1000.)]=vol
        late=noise.normal(0,1,length)*np.exp(-2.13*t)*np.clip((t-.042)/.035,0.,1.)
        late=tone_filter(late,100,6600)
        late*=.73/np.linalg.norm(late)
        z=.74*x[:,ch]+.26*x[:,1-ch]
        y[:,ch]=signal.oaconvolve(z,(late+early).astype(np.float32))[:N]
    return y
def render(write_score=compose, grid=ROAD_TEMPOS, name='wx_wanren', title='万仞云开', room=.53, dynamics=None, loudness=None):
    prepare(grid)
    write_score()
    print('Original score, events',len(score),'duration',round(N/SR,2),flush=True)
    (OUT/(name+'_notes.json')).write_text(json.dumps({'tempo':tempos,'events':score},ensure_ascii=False),encoding='utf8')
    wet=hall(mix)
    out=tone_filter(mix+room*wet,29,17300)
    out=tone_filter(out,25,17800)
    def shelf(lo,hi):
        b,a=signal.butter(1,[lo,hi],btype='band',fs=SR)
        return signal.filtfilt(b,a,out,axis=0).astype(np.float32)
    out += .58*shelf(42,113) - .23*shelf(260,650) + .57*shelf(1850,13100)
    # Gently compress only the strongest tutti, with common left/right gain.
    env=np.mean(out**2,axis=1)
    rms=np.sqrt(np.maximum(0,signal.fftconvolve(env,np.ones(8820,dtype=np.float32)/8820,'same')))
    gain=np.maximum(1.,rms/.215)**(-.48)
    out *= gain[:,None]
    out=np.tanh(out*.93)
    # Shape the full phrase rather than normalizing each passage separately.
    if dynamics is not None:
        points = dynamics
    elif name=='wx_wanren':
        points = [(0,-3.2),(2.5,-2.0),(4,0),(8,-.75),(11,.1),(12.3,-4.0),
                  (14.5,-5.0),(16,-3.4),(18,-2.3),(19.9,1.0),(23.9,.4),
                  (25,-.4),(27.95,1.35),(30,.6),(31,1.15),(32,1.15)]
    else:
        points = [(0,-1.85),(3.7,-.3),(4,.8),(9,0),(11,.6),(12.3,-1.6),
                  (18,-.7),(19,-.5),(20,-4.6),(22,-4.2),(24.7,-2.65),(27,-1.5),
                  (28,.1),(31.5,-.9),(32,1.1),(36,.42),(39.9,.27),(40,1.4),
                  (44,.57),(47.9,1.34),(49.7,-.43),(51,1.28),(52,1.28)]
    from scipy.interpolate import PchipInterpolator
    phrase = PchipInterpolator([clock(x*4) for x,_ in points],[y for _,y in points])
    env = phrase(np.clip(np.arange(N)/SR,clock(0),clock(4*len(grid))))
    out *= np.power(10.,env/20.).astype(np.float32)[:,None]
    peak=float(np.max(np.abs(out)))
    if not (0. < peak < np.inf):
        raise ValueError(f'{name}: invalid mix before encoding')
    out*=.933/peak
    out[-SR*2:]*=np.linspace(1,0,SR*2)[:,None]
    path=OUT/(name+'.wav')
    wavfile.write(path,SR,np.rint(out*32766).astype('<i2'))
    # Constant gain keeps the quiet response intact. Meter the unencoded
    # stereo master before deciding the final gain for both game and preview.
    scan = subprocess.run(['ffmpeg','-nostdin','-hide_banner','-nostats','-i',str(path),
                           '-af','loudnorm=I=-16:TP=-1.8:LRA=12:print_format=json','-f','null','-'],
                          check=True, capture_output=True, text=True, encoding='utf8', errors='replace')
    meters = json.loads(scan.stderr[scan.stderr.rindex('{'):scan.stderr.rindex('}')+1])
    level = loudness if loudness is not None else (-16.8 if name=='wx_wanren' else -16.)
    gain_db = min(level-float(meters['input_i']), -1.8-float(meters['input_tp']))
    print('LUFS',meters['input_i'],'range',meters['input_lra'],'dB gain',round(gain_db,2),flush=True)
    for fmt,enc in [('mp3',['-c:a','libmp3lame','-b:a','256k']),('ogg',['-c:a','libvorbis','-q:a','6'])]:
        subprocess.run(['ffmpeg','-loglevel','error','-nostdin','-y','-i',str(path),'-metadata','title='+title,
                        '-metadata','album=山海武侠 · 四海同行' if dynamics is not None else 'album=山海武侠 · 行旅主题试作','-af',f'volume={gain_db:.3f}dB','-ar','44100',
                        *enc,str(path.with_suffix('.'+fmt))],check=True)
    print('Rendered',path)
if __name__=='__main__':
    render()
