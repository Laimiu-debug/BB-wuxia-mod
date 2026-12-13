"""Original Foley-inspired one-shots for Shan Hai Wuxia.
Run python -B tools/wx_soundstage.py --effects. No source samples, numpy only.
Pass --listen or --mix to audition the seven everyday outcomes independently.
"""
from __future__ import annotations

import argparse
from pathlib import Path
import subprocess
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / 'mod_wuxia/sounds/wx_combat'
SR = 44100
TAU = 2 * np.pi
rng = np.random.default_rng(1809)


def times(seconds):
    return np.arange(round(seconds * SR)) / SR


def peak(x):
    return x / max(1e-8, np.max(np.abs(x)))


def line(t, pairs):
    return np.interp(t, *zip(*pairs))


def osc(f, phase=0.0):
    return np.sin(phase + TAU * np.cumsum(f, dtype=np.float64) / SR)


def band(x, lo, hi):
    # Smooth Butterworth-shaped zero phase window, padded to avoid wrapping
    # a transient from the start of a sample into its release.
    n = 1 << (len(x) + SR // 10 - 1).bit_length()
    spectrum = np.fft.rfft(x, n)
    freq = np.maximum(.01, np.fft.rfftfreq(n, 1/SR))
    spectrum *= 1 / np.sqrt((1+(lo/freq)**4)*(1+(freq/hi)**4))
    return np.fft.irfft(spectrum, n)[:len(x)]


def air(t, lo, hi):
    a = band(rng.standard_normal(t.shape), lo, hi)
    return a / (3.4 * np.std(a) + 1e-9)


def strike(t, start, decay, attack=.001, power=1.):
    u = np.maximum(t - start, 0)
    return ((1 - np.exp(-u / attack)) * np.exp(-u / decay)) ** power


def ring(t, start, hz, decay, modes=(1,1.48,2.51,3.9), attack=.001):
    # Each struck material has a dense, detuned set of modes. Asymmetrical
    # damping, scrape and chatter soften the synthetic organ-like harmonics.
    u = np.maximum(0, t-start)
    y = np.zeros_like(t)
    for i, ratio in enumerate(modes):
        if hz * ratio > 15600:
            continue
        r = hz*ratio
        env = strike(t, start, decay/(1 + .15*i), attack)
        for shift, strength in ((1.,1.),(1.017,.63),(.976,.45),(1.124,.34)):
            phase = rng.uniform(-np.pi,np.pi)
            y += (env*strength/(1+.36*i) *
                  np.sin(TAU*r*shift*(u + .00010 * (1-np.exp(-u/.006))) + phase))
    noise = air(t, max(120,hz*.55), min(14800,hz*4.6))
    return peak(.52*peak(y)+2.4*noise*strike(t,start,decay*.38,attack))


def thump(t, start, hz, decay, bite=1.8):
    dt = np.maximum(0, t - start)
    drum = osc(hz * (1 + bite * np.exp(-dt / .009)))
    fabric = .71*air(t,110,800) + .32*air(t,930,5100)
    return peak((.47*drum + 1.1*air(t,hz*.64,hz*2.65))*strike(t,start,decay,.001)
                + 1.8*fabric*strike(t,start,decay*.57)
                + 1.7*air(t,690,6600)*strike(t,start,.006))


def grit(t, start, length, n, hz, damping=.014):
    # A spray of discrete contacts, e.g. moving rivets and falling pottery.
    result = np.zeros_like(t)
    for _ in range(n):
        u = rng.uniform()
        pos = start + u**2 * length
        high = min(14500,hz*rng.uniform(2.8,6.3))
        low = hz*rng.uniform(.65,1.6)
        result += (air(t,low,high) * strike(t,pos,damping*rng.uniform(.24,1.5),.0003)
                   * (1-u*.8) * rng.uniform(.4,1))
    return peak(result)


def wind(t, start, length, hz=900, end=320, grain=1.0):
    u = np.clip((t-start)/length,0,1)
    env = np.sin(u*np.pi)**(2.8*grain)
    high = air(t,1800,9700)*(.48-.40*u)
    low = air(t,120,1400)*(.15+.72*u)
    gust = air(t,48,175) * np.exp(-((u-.6)**2)*44)
    breath = osc(hz*(1-u)+end*u+3*np.sin(t*50)) * air(t,8,56)
    return peak(env * (high+low+.53*gust+.21*breath) * (1+.45*air(t,4,56)))


def echo(x, times_and_levels):
    y = x.copy()
    for sec, gain in times_and_levels:
        n = round(SR * sec)
        if 0 < n < len(y):
            y[n:] += x[:-n] * gain
    return y


def export_effect(name, x, target=-5.5, folder=AUDIO):
    path = folder / ('wx_' + name + '.wav')
    y = band(x, 55, 16400)
    # Short in-room reflections, centred. The game handles positional panning.
    y = echo(y, [(.009,.16),(.024,-.11),(.032,.10),(.046,.08),(.057,-.061),(.079,.04),(.114,.03)])
    y = np.tanh(peak(y) * 1.27)
    y[:25] *= np.linspace(0,1,25)
    y[-650:] *= np.linspace(1,0,650)
    y = peak(y)*10**(target/20)
    assert np.isfinite(y).all() and np.max(np.abs(y)) < .86
    with wave.open(str(path),'wb') as f:
        f.setparams((1, 2, SR, 0, 'NONE', ''))
        f.writeframes(np.rint(y*32767).astype('<i2').tobytes())
    print(f'{path.stem:<28} {len(x)/SR:.3f}s    RMS {10*np.log10(np.mean(y*y)):5.1f} dBFS')


def resonance(t, at, root, release, modes, attack=.0018, drift=.00023):
    """Short contact in a resonator. Use no random state from other effects."""
    age = np.maximum(t-at,0)
    y = np.zeros_like(t)
    for weight,ratio in modes:
        phase = TAU*root*ratio*(age+drift*(1-np.exp(-age*125)))
        y += weight*(np.sin(phase)+.14*np.sin(1.0083*phase))*strike(t,at,release/ratio**.37,attack)
    return y


def effects():
    global rng
    rng = np.random.default_rng(271866)
    AUDIO.mkdir(parents=True, exist_ok=True)
    put = export_effect
    for i in (1,2):
        # Draw, cut and return are deliberately different lengths. The first
        # sound is quiet; the actual contact is started by a hit callback.
        q = .96 if i == 1 else 1.042
        t = times(.285)
        put(f'jian_flick_{i}', .65*wind(t,0,.165,1530*q,420) +
            .15*ring(t,.012,1547*q,.043,(1,1.82,2.57)) + .20*wind(t,.127,.122,460,1190), -8)
        t = times(.31)
        put(f'jian_return_{i}', .61*ring(t,.002,1340*q,.069,(1,1.1,1.95,2.5)) +
            1.3*air(t,1100,7300)*strike(t,0,.028) + .7*thump(t,.003,182*q,.034) +
            .26*wind(t,.018,.175,415,1620), -6)
        t = times(.37)
        put(f'dao_arc_{i}', .30*wind(t,0,.16,490,735,.68)+wind(t,.074,.266,610*q,128,1.53)
            +.15*ring(t,.137,508*q,.052,(1,2.16,2.65)), -7)
        t = times(.445)
        put(f'dao_weight_{i}', 1.1*thump(t,.004,85*q,.079) + .65*thump(t,.022,148,.046)
            +.52*ring(t,.006,372*q,.093,(1,1.03,2.01,3.95)) + 1.9*air(t,450,5700)*strike(t,0,.042), -5.2)
        t = times(.188)
        put(f'quan_sleeve_{i}',wind(t,0,.15,540*q,184,1.42)+.53*air(t,510,2950)*strike(t,.064,.026), -8)
        t = times(.275)
        put(f'quan_pulse_{i}',thump(t,.002,138*q,.031,1.4)+.62*thump(t,.034,83*q,.058,1.85)
            +.85*air(t,450,5400)*strike(t,0,.016)+.27*air(t,85,340)*strike(t,.045,.058), -5.8)
    t = times(.345)
    put('pole_knock', .86*thump(t,.005,143,.062)+1.06*air(t,760,5450)*strike(t,.003,.03)
        +.52*ring(t,.008,690,.046,(1,1.6,3.47))+.26*ring(t,.048,502,.058,(1,2.82)), -6)
    t = times(.32)
    put('feather_stop', .67*wind(t,0,.092,2300,780)+thump(t,.047,232,.033)+.80*air(t,2000,6000)*strike(t,.048,.015)
        +.20*ring(t,.066,521,.049,(1,2.66)), -6)
    t = times(.225)
    put('step_rise', .49*thump(t,.005,158,.036)+.77*air(t,750,4100)*strike(t,.013,.034)
        +.65*wind(t,.01,.192,370,1290,.84), -8)
    t = times(.34)
    put('step_glide', .70*wind(t,0,.32,1160,302,.64)+.24*wind(t,.061,.182,665,1820,1.5), -11)
    t = times(.29)
    put('step_land', thump(t,.004,112,.056)+1.15*air(t,400,3800)*strike(t,.014,.041)
        +.34*thump(t,.081,205,.036)+.43*air(t,1500,7500)*strike(t,.088,.039), -7)
    t = times(.47)
    metal = [(1.,1),(.62,1.56),(.49,2.67),(.3,3.22),(.12,5.38)]
    contact = (.87*thump(t,0,131,.048)+.64*ring(t,.001,638,.115,(1,1.52,2.37,4.07,6.44))
        +.33*ring(t,.016,1535,.117)+.54*grit(t,.027,.171,13,1810)+1.17*air(t,700,6500)*strike(t,.001,.035))
    # A hard contact and a second, lower recoil. No result shares this rhythm.
    rebound = np.zeros_like(contact)
    offset = round(.073*SR)
    rebound[offset:] = contact[:-offset]
    put('block', contact + .37*resonance(t,.004,821,.097,metal)
        +.48*rebound+.17*resonance(t,.081,465,.066,metal)
        +.17*resonance(t,.079,1047,.056,metal))
    t = times(.33)
    put('evade', wind(t,.002,.175,1480,280,.72)+.5*grit(t,.102,.11,18,720)
        +.13*thump(t,.17,189,.03), -9)
    t = times(.53)
    shards = sum(.61**(i/4)*ring(t,x,rng.uniform(1550,3750),.084,(1,1.21,2.43)) for i,x in enumerate([.012,.016,.027,.033,.053,.105,.171,.247]))
    put('mail_split', 1.4*air(t,950,7800)*strike(t,.003,.032)+.81*thump(t,.002,165,.058)
        +.46*shards+.8*grit(t,.01,.33,17,2200,.035), -5.5)
    t = times(.66)
    ward=(.58*ring(t,.006,295,.198,(1,1.5,2,3.02,5.01),.008)+.12*ring(t,.064,442,.143)
        +1.13*air(t,370,3610)*strike(t,.02,.099,.02)+.58*thump(t,.006,98,.081)
        +.46*wind(t,.009,.304,210,495,.73))
    # An outward swell after the dry hit is audible over low strings.
    put('ward', .70*ward+.42*resonance(t,.074,293.66,.184,[(1,1),(.66,2.01),(.61,3.007),(.29,4)],.035)
        +.29*resonance(t,.125,442.7,.149,[(1,1),(.74,2),(.43,3.009)],.041),-6.6)
    t = times(.39)
    # Give the status a different contour from contact. A wire snaps and a
    # short harmonic answers above it, in the gap after the attack transient.
    opening=(.28*ring(t,.011,1280,.05,(1,2.51,3.13))+.21*ring(t,.068,778,.053,(1,2.12,4.4))
        +.71*grit(t,.002,.081,24,1140,.021)+.42*thump(t,.003,208,.021)+.31*wind(t,.03,.193,1380,305))
    y = np.zeros(round(SR*.58))
    start = round(SR*.064)
    y[start:start+len(t)] += .42*peak(opening)
    u=times(.58)
    wire=[(1,1.),(.45,2.011),(.23,2.93),(.15,4.811)]
    y+=.31*resonance(u,.065,878,.065,wire)+.27*resonance(u,.135,1318,.082,wire)
    put('open',y,-7.4)
    # Different ally consumes the opening. A short falling answer resolves it.
    z=.29*resonance(u,.055,1109,.075,wire)+.36*resonance(u,.132,739,.102,wire)
    z[start:start+len(t)]+=.40*peak(opening)
    put('follow',z,-7.3)
    t = times(.68)
    put('answer', .43*ring(t,0,587.33,.067,(1,2.24,3.53))+.63*ring(t,.076,880,.165,(1,1.51,2,3.98))
        +.43*ring(t,.121,1174.66,.172,(1,1.502,2.1))+.83*thump(t,.062,111,.092)
        +.52*wind(t,0,.213,285,1196)+.32*grit(t,.091,.22,12,1550), -5.5)
    # Three lantern cues share a brittle ceramic texture. Sacrifice has a low tail.
    t = times(.70)
    put('fox_crack',sum(.63*.87**i*ring(t,x,hz,.056,(1,1.39,2.57)) for i,(x,hz) in
        enumerate(zip([.003,.019,.024,.052,.077,.115,.145,.219,.352],[1850,2612,1070,2211,1970,1240,2485,1378,1412])))+
        .81*grit(t,.003,.253,22,1350,.016)+.31*grit(t,.118,.352,10,890,.013)
        +1.42*air(t,1400,6700)*strike(t,.003,.021)+.78*thump(t,.014,167,.042))
    t = times(.57)
    put('fox_swap', wind(t,.001,.28,413,1320)+.48*wind(t,.133,.327,1470,180)
        +.38*ring(t,.095,1174,.088,(1,1.513,2.72))+.28*ring(t,.18,1567,.091),-7)
    t = times(1.06)
    put('fox_life',.91*ring(t,.019,196,.252,(1,1.03,1.52,2.01,3.55,4.57))
        +.42*ring(t,.004,1175,.102)+.59*thump(t,.062,77,.142)+.57*wind(t,.08,.73,211,1072,.73),-5.3)
    # Six brief signatures: these belong to actual boss transitions, not hover.
    t = times(.87)
    put('fox_veil', .62*wind(t,.001,.49,1780,247)+.34*wind(t,.114,.625,209,1180)
        +.48*ring(t,.019,988,.165,(1,1.507,2.027))+.45*ring(t,.12,880,.139),-7)
    put('sunrise', .83*ring(t,0,392,.185,(1,2.04,3,4.4)) + .74*ring(t,.096,588,.16)
        +.66*wind(t,.003,.6,290,1550)+.4*thump(t,.075,89,.111),-7)
    put('nightfall', .61*ring(t,0,1175,.142)+.7*ring(t,.096,784,.156)
        +.89*air(t,420,4150)*strike(t,.055,.21,.09)+.16*osc(235-80*t)*strike(t,.02,.181,.06),-7.5)
    put('serpent', .81*air(t,1940,8400)*strike(t,0,.137,.052)+.67*air(t,1400,5800)*strike(t,.17,.154,.03)
        +sum(.26*ring(t,p,451+i*86,.046) for i,p in enumerate([.02,.056,.142,.268,.31])), -8)
    put('shield_roll',thump(t,.008,93,.091)+.63*ring(t,.01,238,.145)
        +.7*thump(t,.213,86,.132)+.56*ring(t,.214,351,.156),-6.8)
    put('empty_page',.7*wind(t,.0,.167,1433,455)+.54*wind(t,.083,.19,1100,232)+
        .74*ring(t,.114,660,.161,(1,2.01,3.98))+.54*ring(t,.156,991,.127),-7)
    put('river',.92*air(t,75,755)*strike(t,0,.21,.06)+.81*air(t,720,4800)*strike(t,.087,.173,.076)
        +.32*thump(t,.162,68,.122)+.17*thump(t,.338,111,.109),-6.8)


def listening_strip(scored=False):
    """Seven outcomes alone, plus the ally reply in the scored comparison.
    A controlled audition, independent of the engine mixer and user volume.
    """
    cues = [
        (0.2, 'jian_flick_1', .83), (.49, 'evade', 1.0),
        (1.6, 'jian_flick_1', .83), (1.89, 'block', .93),
        (3.0, 'jian_flick_1', .83), (3.29, 'jian_return_2', .94),
        (4.4, 'jian_flick_1', .83), (4.69, 'jian_return_2', .94), (4.69, 'mail_split', .68),
        (5.8, 'jian_flick_1', .83), (6.09, 'jian_return_2', .94), (6.09, 'open', .52),
        (7.2, 'quan_sleeve_1', .75), (7.47, 'quan_pulse_1', .87), (7.47, 'ward', .47),
        (8.6, 'step_rise', .78), (8.79, 'step_glide', .74), (9.23, 'step_land', .83)
    ]
    if scored:
        cues.extend([(10.0, 'jian_flick_1', .83), (10.29, 'jian_return_2', .94), (10.29, 'follow', .52)])
    strip = np.zeros(SR * (12 if scored else 10))
    for onset, key, gain in cues:
        with wave.open(str(AUDIO / ('wx_' + key + '.wav')), 'rb') as f:
            if (f.getframerate(), f.getsampwidth(), f.getnchannels()) != (SR, 2, 1):
                raise ValueError('Unexpected audio format for ' + key)
            y = np.frombuffer(f.readframes(f.getnframes()), '<i2').astype(float) / 32768.
            if not .01 < np.max(np.abs(y)) < .9999:
                raise ValueError('Silent or clipped recording ' + key)
            i = round(onset * SR)
            strip[i:i+len(y)] += y * gain
    folder = ROOT / 'art/wx_huajuan/wx_drafts'
    folder.mkdir(parents=True, exist_ok=True)
    if not scored:
        file = folder / 'wx_daily_sounds.mp3'
        subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-f','f32le','-ar',str(SR),
                        '-ac','1','-i','pipe:0','-c:a','libmp3lame','-b:a','192k',
                        '-metadata','title=山海武侠 · 日常战斗声音对照',str(file)],
                       input=(.84 * peak(strip)).astype('<f4').tobytes(), check=True)
        print(file)
    if scored:
        music = folder / 'wx_dujiang.ogg'
        # Exercise the Ogg decode path. Preserve stereo during the second pass.
        # Seek by decoded sample count, avoiding packet-boundary rounding in Vorbis.
        start = round(79.827 * SR)
        trim = f'aresample={SR},atrim=start_sample={start}:end_sample={start + len(strip)},asetpts=PTS-STARTPTS'
        data = subprocess.check_output([
            'ffmpeg','-nostdin','-loglevel','error','-xerror','-i',str(music),
            '-af',trim,'-ar',str(SR),'-ac','2','-f','f32le','pipe:1'])
        bed = np.frombuffer(data, '<f4').reshape(-1, 2).copy()
        if len(bed) != len(strip) or not np.isfinite(bed).all():
            raise ValueError('Expected 12 seconds of stereo combat music')
        fade = np.linspace(0,1,round(SR*.13))
        bed[:len(fade)] *= fade[:,None]
        bed[-len(fade):] *= fade[::-1,None]
        fx = .84 * peak(strip)[:,None] * np.ones((1,2))
        bed *= 10**(-5/20)
        together = np.r_[fx, fx + bed]
        together *= min(1., .87/np.max(np.abs(together)))
        file = folder/'wx_daily_mix.mp3'
        subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-f','f32le','-ar',str(SR),
                        '-ac','2','-i','pipe:0','-c:a','libmp3lame','-b:a','256k',
                        '-metadata','title=山海武侠 · 八种战斗结果（清听与合奏对照）',str(file)],
                       input=together.astype('<f4').tobytes(),check=True)
        print(file)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--effects', action='store_true')
    parser.add_argument('--listen', action='store_true')
    parser.add_argument('--mix', action='store_true', help='Include the separate wx_crossing draft')
    args = parser.parse_args()
    if args.effects:
        effects()
    if args.listen:
        listening_strip()
    if args.mix:
        listening_strip(True)
    if not args.effects and not (args.listen or args.mix):
        parser.print_help()
