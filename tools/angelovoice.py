"""V's lines as if they came out of the Proto Angelo, for build/add_lines.py.   usage: python3 tools/angelovoice.py <in.wav> <out.wav> <A|B|C|D|E|F|G>
A deeper (median pitch 93 Hz, the Angelo's own; V has 117), B the same with a second voice an octave down: K's pick (2026-12-30), and since v0.67.0 E, B with what it lacked of the Angelo's own sound; C as B out of a suit of armour, D as C with his own voice left in it. ffmpeg's rubberband does the pitch, the rest is here."""
import subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, lfilter, resample_poly, firwin2, fftconvolve
R=48000
def rd(f,af='anull'): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-af',af,'-ac','1','-ar',str(R),'-f','f32le','-'],check=True,capture_output=True).stdout,'<f4').astype(float)
def shift(f,st,formant='shifted'): return rd(f,'apad=pad_dur=0.35,rubberband=pitch=%.5f:formant=%s:transients=smooth:pitchq=quality'%(2**(st/12),formant))
def fit(xs):
    n=max(map(len,xs)); return [np.pad(x,(0,n-len(x))) for x in xs]
def late(x,ms): return np.concatenate([np.zeros(int(R*ms/1000)),x])
def band(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'band',fs=R,output='sos'),x)
def low(x,f,o=2): return sosfilt(butter(o,f,'low',fs=R,output='sos'),x)
def high(x,f,o=2): return sosfilt(butter(o,f,'high',fs=R,output='sos'),x)
def rms(x): e=x[:len(x)//480*480].reshape(-1,480); e=(e**2).mean(1); return np.sqrt(e[e>e.max()*10**-2.5].mean()+1e-12)
def comb(x,ms,g): d=int(R*ms/1000); a=np.zeros(d+1); a[0]=1; a[d]=-g; return lfilter([1],a,x)
def armour(x):                        # what a helmet does: short reflections, two resonances, the breath of a small room after it
    y=x+.35*comb(x,3.1,.55)+.30*comb(x,7.3,.6); y=y+.6*band(y,210,330)+.45*band(y,820,1150); y=y/np.abs(y).max(); y=np.tanh(2.2*y)/np.tanh(2.2)
    rng=np.random.default_rng(3); n=int(.32*R); h=rng.standard_normal(n)*np.exp(-np.arange(n)/(.06*R)); h=low(high(h,180),2600); wet=np.convolve(y,h)[:len(y)]; return y/rms(y)+.16*wet/rms(wet)
# What B still lacked of the Angelo's own voice (K: "some echo-y mids were missing"), measured on his 78 recordings against V's 69 (kit vfit.py, vtail.py): less under 120 Hz and from 250 to 800, more at 160, at 1250 and from 2000 to 2500;
# and a ring. His lines die away evenly in all bands, 60 dB in half a second, a small room of metal; V's were still after a quarter. E has both as measured, F more of the ring, G more of the mids
HZ = [63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000]
OFF = [-5.2, -4.5, -2.7, -0.2, 3.8, 0.6, -2.8, -3.6, -1.7, -0.4, -1.8, -0.8, 0.9, 2.4, -0.6, 2.0, 5.1, -0.4, -2.4, -3.2, -1.5, 0.0]
ECHOES = [(11, .55), (17, -.45), (26, .42), (38, -.34), (53, .30), (71, -.24)]      # ms and how loud: the first walls
MORE = {'E': (1.0, .30), 'F': (1.0, .60), 'G': (1.8, .42)}      # how much of the correction in the mids, of the ring
def tuned(x, mids):
    g = [v * (mids if h >= 800 and v > 0 else 1.0) for h, v in zip(HZ, OFF)]; f = np.r_[0, HZ, 12000, R / 2]; h = firwin2(4097, f / (R / 2), 10 ** (np.r_[g[0], g, 0, 0] / 20)); return fftconvolve(x, h)[2048:2048 + len(x)]
def ring(x, much, last=.55):
    n = int(R * .7); t = np.arange(n) / R; h = np.random.default_rng(5).standard_normal(n) * 10 ** (-3 * t / last); h[:int(.009 * R)] = 0; h = high(low(h, 6000), 140); h = h / np.sqrt((h ** 2).sum())
    for ms, k in ECHOES: h[int(R * ms / 1000)] += k
    x = np.r_[x, np.zeros(n)]; wet = fftconvolve(x, h)[:len(x)]; return x / rms(x) + much * wet / rms(wet)
def make(f,kind):
    if kind=='O': return rd(f)
    a=shift(f,-5); a=a/rms(a)
    if kind=='A': y=a
    else:
        b=shift(f,-12); b=late(b/rms(b),14); c=shift(f,-7); c=late(c/rms(c),6); a,b,c=fit([a,b,c]); y=a+.6*b+.35*c
        if kind in 'CD': y=armour(y)
        if kind=='D': o=high(rd(f,'apad=pad_dur=0.35'),250); y,o=fit([y/rms(y),o/rms(o)]); y=y+.55*late(o,0)[:len(y)]
    y=y/rms(y); k={'A':.5,'C':1.3,'D':1.5}.get(kind,.9); y=low(y+k*low(y,190),7500)
    return ring(tuned(y,MORE[kind][0]),MORE[kind][1]) if kind in MORE else y
def voiced(f, kind='E', rate=48000):                     # as loud as it was, without a tail of nothing; samples from -1 to 1
    o = rd(f); y = make(f, kind); y = y / rms(y) * rms(o); y = y * min(1, .97 / np.abs(y).max()); e = np.where(np.abs(y) > (4e-4 if kind in MORE else 1e-3))[0]; y = y[:e[-1] + 1].copy(); y[-960:] *= np.linspace(1, 0, 960); return resample_poly(y, rate, R) if rate != R else y
if __name__ == '__main__':
    with wave.open(sys.argv[2], 'wb') as w: w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes((voiced(sys.argv[1], sys.argv[3]) * 32767).astype('<i2').tobytes())
