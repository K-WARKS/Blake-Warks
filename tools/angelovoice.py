"""V's lines as if they came out of the Proto Angelo, for build/add_lines.py.   usage: python3 tools/angelovoice.py <in.wav> <out.wav> <A|B|C|D>
A deeper (median pitch 93 Hz, the Angelo's own; V has 117), B the same with a second voice an octave down: K's pick (2026-12-30); C as B out of a suit of armour, D as C with his own voice left in it. ffmpeg's rubberband does the pitch, the rest is here."""
import subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, lfilter, resample_poly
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
def make(f,kind):
    if kind=='O': return rd(f)
    a=shift(f,-5); a=a/rms(a)
    if kind=='A': y=a
    else:
        b=shift(f,-12); b=late(b/rms(b),14); c=shift(f,-7); c=late(c/rms(c),6); a,b,c=fit([a,b,c]); y=a+.6*b+.35*c
        if kind in 'CD': y=armour(y)
        if kind=='D': o=high(rd(f,'apad=pad_dur=0.35'),250); y,o=fit([y/rms(y),o/rms(o)]); y=y+.55*late(o,0)[:len(y)]
    y=y/rms(y); k={'A':.5,'B':.9,'C':1.3,'D':1.5}[kind]; return low(y+k*low(y,190),7500)
def voiced(f, kind='B', rate=48000):                     # as loud as it was, without a tail of nothing; samples from -1 to 1
    o = rd(f); y = make(f, kind); y = y / rms(y) * rms(o); y = y * min(1, .97 / np.abs(y).max()); e = np.where(np.abs(y) > 1e-3)[0]; y = y[:e[-1] + 1].copy(); y[-960:] *= np.linspace(1, 0, 960); return resample_poly(y, rate, R) if rate != R else y
if __name__ == '__main__':
    with wave.open(sys.argv[2], 'wb') as w: w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes((voiced(sys.argv[1], sys.argv[3]) * 32767).astype('<i2').tobytes())
