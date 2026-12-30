"""V's lines as if they came out of the Proto Angelo, for build/add_lines.py.   usage: python3 tools/angelovoice.py <in.wav> <out.wav>
Five semitones down (median pitch 93 Hz, the Angelo's own; V has 117), a second voice an octave down under it (K's pick of four, 2026-12-30), and what that still lacked of the Angelo's own sound (K: "some echo-y mids were missing"; his pick of three).
That is measured on the Angelo's 78 recordings against V's 69 (kit vfit.py, vtail.py): less under 120 Hz and from 250 to 800, more at 160, at 1250 and from 2000 to 2500; and a ring. His lines die away evenly in all bands, 60 dB in half a second, a small room of metal.
ffmpeg's rubberband does the pitch, the rest is here. The other filters K heard: kit angelovoice_all.py."""
import subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly, firwin2, fftconvolve
R = 48000
HZ = [63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000]
OFF = [-5.2, -4.5, -2.7, -0.2, 3.8, 0.6, -2.8, -3.6, -1.7, -0.4, -1.8, -0.8, 0.9, 2.4, -0.6, 2.0, 5.1, -0.4, -2.4, -3.2, -1.5, 0.0]
ECHOES = [(11, .55), (17, -.45), (26, .42), (38, -.34), (53, .30), (71, -.24)]      # ms and how loud: the first walls
RING = .30                                               # how much of it
def rd(f, af='anull'): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-af', af, '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], check=True, capture_output=True).stdout, '<f4').astype(float)
def shift(f, st): return rd(f, 'apad=pad_dur=0.35,rubberband=pitch=%.5f:formant=shifted:transients=smooth:pitchq=quality' % (2 ** (st / 12)))
def late(x, ms): return np.concatenate([np.zeros(int(R * ms / 1000)), x])
def low(x, f): return sosfilt(butter(2, f, 'low', fs=R, output='sos'), x)
def high(x, f): return sosfilt(butter(2, f, 'high', fs=R, output='sos'), x)
def rms(x): e = (x[:len(x) // 480 * 480].reshape(-1, 480) ** 2).mean(1); return np.sqrt(e[e > e.max() * 10 ** -2.5].mean() + 1e-12)
def tuned(x):
    f = np.r_[0, HZ, 12000, R / 2]; h = firwin2(4097, f / (R / 2), 10 ** (np.r_[OFF[0], OFF, 0, 0] / 20)); return fftconvolve(x, h)[2048:2048 + len(x)]
def ring(x, last=.55):
    n = int(R * .7); t = np.arange(n) / R; h = np.random.default_rng(5).standard_normal(n) * 10 ** (-3 * t / last); h[:int(.009 * R)] = 0; h = high(low(h, 6000), 140); h = h / np.sqrt((h ** 2).sum())
    for ms, k in ECHOES: h[int(R * ms / 1000)] += k
    x = np.r_[x, np.zeros(n)]; wet = fftconvolve(x, h)[:len(x)]; return x / rms(x) + RING * wet / rms(wet)
def make(f):
    a, b, c = shift(f, -5), shift(f, -12), shift(f, -7); a, b, c = a / rms(a), late(b / rms(b), 14), late(c / rms(c), 6); n = max(map(len, (a, b, c))); a, b, c = (np.pad(x, (0, n - len(x))) for x in (a, b, c))
    y = a + .6 * b + .35 * c; y = y / rms(y); return ring(tuned(low(y + .9 * low(y, 190), 7500)))
def voiced(f, rate=R):                                   # as loud as it was, without a tail of nothing; samples from -1 to 1
    o = rd(f); y = make(f); y = y / rms(y) * rms(o); y = y * min(1, .97 / np.abs(y).max()); e = np.where(np.abs(y) > 4e-4)[0]; y = y[:e[-1] + 1].copy(); y[-960:] *= np.linspace(1, 0, 960); return resample_poly(y, rate, R) if rate != R else y
if __name__ == '__main__':
    with wave.open(sys.argv[2], 'wb') as w: w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes((voiced(sys.argv[1]) * 32767).astype('<i2').tobytes())
