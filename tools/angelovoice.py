"""V's lines as if they came out of the Proto Angelo, for build/add_lines.py.   usage: python3 tools/angelovoice.py <in.wav> <out.wav> [F, G or H]
Three semitones down with V's resonances left where they are, the octave under that, a little of the filter before this one (everything five semitones down), some grit; then the equaliser and a ring.
K, v0.75.0: the filter before "still has no mids and doesn't sound the same as the Angelo's own lines V can trigger". It had been fitted to all 78 recordings of the Angelo, mostly grunts, and lowered V's resonances with the pitch, which dulls what makes words clear; the Angelo is deep, but his resonances are a normal voice's. Now fitted to his eight spoken lines
(kit words.py, voicefit.py): thirds of an octave within 0.4 dB; and 4 dB louder, as loud as his are heard (his -16.8 dB in the file, -4.5 by his mixers, a dB for the distance).
ffmpeg's rubberband does the pitch, the rest is here. The filters before: kit angelovoice_all.py."""
import subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt, resample_poly, firwin2, fftconvolve
R = 48000
HZ = [63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000]
KINDS = {      # semitones; how much of the octave under it, of the old filter, of the grit; the equaliser at HZ
    'F': (-3, 0.45, 0.35, 0.18, [4.7, 6.5, 6.6, 8.4, 6.8, 2.8, -3.0, -4.7, -2.6, -2.3, -1.3, -6.4, -4.7, -0.8, -1.5, 0.3, -1.9, -0.3, -1.0, 0.6, -2.8, -3.1]),
    'G': (-5, 0.45, 0.35, 0.18, [2.3, 10.5, 5.9, 8.4, 2.9, 3.1, -0.1, -9.5, 0.5, -2.4, -4.7, -6.9, -2.0, -0.3, 0.2, 0.3, -0.4, -0.9, -0.2, -1.0, -3.7, -1.8]),
    'H': (-3, 0.6, 0.35, 0.42, [4.7, 7.0, 7.4, 10.4, 7.6, 3.7, -0.6, -3.3, -1.3, -1.4, -1.8, -5.9, -4.9, -1.3, -2.8, -0.4, -2.9, -2.0, -2.7, -1.1, -4.3, -4.2]),
}
KIND, LOUDER = 'F', 4.0
ECHOES = [(11, .55), (17, -.45), (26, .42), (38, -.34), (53, .30), (71, -.24)]      # ms and how loud: the first walls
RING = .30                                               # how much of it
def rd(f, af='anull'): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-af', af, '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], check=True, capture_output=True).stdout, '<f4').astype(float)
def shift(f, st, formant): return rd(f, 'apad=pad_dur=0.35,rubberband=pitch=%.5f:formant=%s:transients=smooth:pitchq=quality' % (2 ** (st / 12), formant))
def late(x, ms): return np.concatenate([np.zeros(int(R * ms / 1000)), x])
def low(x, f): return sosfilt(butter(2, f, 'low', fs=R, output='sos'), x)
def high(x, f): return sosfilt(butter(2, f, 'high', fs=R, output='sos'), x)
def rms(x): e = (x[:len(x) // 480 * 480].reshape(-1, 480) ** 2).mean(1); return np.sqrt(e[e > e.max() * 10 ** -2.5].mean() + 1e-12)
def tuned(x, off):
    f = np.r_[0, HZ, 12000, R / 2]; h = firwin2(4097, f / (R / 2), 10 ** (np.r_[off[0] - 6, off, off[-1] - 2, -20] / 20)); return fftconvolve(x, h)[2048:2048 + len(x)]
def ring(x, last=.55):
    n = int(R * .7); t = np.arange(n) / R; h = np.random.default_rng(5).standard_normal(n) * 10 ** (-3 * t / last); h[:int(.009 * R)] = 0; h = high(low(h, 6000), 140); h = h / np.sqrt((h ** 2).sum())
    for ms, k in ECHOES: h[int(R * ms / 1000)] += k
    x = np.r_[x, np.zeros(n)]; wet = fftconvolve(x, h)[:len(x)]; return x / rms(x) + RING * wet / rms(wet)
def make(f, kind=KIND):
    down, under, old, grit, off = KINDS[kind]; L = [(shift(f, down, 'preserved'), 1, 0), (shift(f, down - 12, 'preserved'), under, 14), (shift(f, -5, 'shifted'), old, 6)]
    L = [late(x / rms(x), ms) * k for x, k, ms in L]; n = max(map(len, L)); y = sum(np.pad(x, (0, n - len(x))) for x in L); y = y / rms(y)
    g = sosfiltfilt(butter(2, [30, 70], 'band', fs=R, output='sos'), np.random.default_rng(3).standard_normal(len(y))); d = high(np.tanh(2.2 * y), 500); y = y + grit * d / rms(d) * (1 + .35 * g / g.std())      # rough, as his: driven, and shaken 30 to 70 times a second
    return ring(tuned(y / rms(y), np.array(off)))
def soft(y, knee=.6, top=.97): a = np.abs(y); return np.where(a > knee, np.sign(y) * (knee + (top - knee) * np.tanh((a - knee) / (top - knee))), y)      # louder without a crackle
def voiced(f, rate=R, kind=KIND):                        # samples from -1 to 1, without a tail of nothing
    o = rd(f); y = make(f, kind); y = soft(y / rms(y) * rms(o) * 10 ** (LOUDER / 20)); e = np.where(np.abs(y) > 4e-4)[0]; y = y[:e[-1] + 1].copy(); y[-960:] *= np.linspace(1, 0, 960); return soft(resample_poly(y, rate, R)) if rate != R else y
if __name__ == '__main__':
    with wave.open(sys.argv[2], 'wb') as w: w.setparams((1, 2, R, 0, 'NONE', '')); w.writeframes((voiced(sys.argv[1], kind=(sys.argv[3:] or [KIND])[0]) * 32767).astype('<i2').tobytes())
