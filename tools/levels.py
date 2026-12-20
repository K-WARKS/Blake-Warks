"""how loud the voice lines of a bank are: python3 levels.py <bank.bnk> <event list.wel> <trigger name or request id> ...   per WEM: length, loudness of the loudest 0.4 s (ITU K-weighting, LUFS), of all that is spoken, peak; and the volume
(dB) set on the way from the sound up to the bus, as far as it is in the bank"""
import sys, os, struct; import numpy as np; from scipy.signal import bilinear, lfilter, resample_poly
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'build'))
from hirc import *; from build_sword_colours import murmur; import validate as V
def k(x):      # at 48 kHz, BS.1770
    x = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585], x); return lfilter([1, -2, 1], [1, -1.99004745483398, 0.99007225036621], x)
def level(rate, ch, x):
    x = x.reshape(-1, ch).mean(1); x = resample_poly(x, 48000, rate) if rate != 48000 else x; y = k(x); n = 480; p = (y[:len(y) // n * n].reshape(-1, n) ** 2).mean(1); w = 40
    m = np.convolve(p, np.ones(w) / w, 'valid') if len(p) >= w else np.array([p.mean()]); on = p[p > p.max() * 10 ** -2.5]; db = lambda a: -0.691 + 10 * np.log10(a + 1e-12)
    return len(x) / 48000, db(m.max()), db(on.mean()), 20 * np.log10(abs(x).max() + 1e-9)
def gains(d, o, i):      # volume and make-up gain of the sound and of everything above it
    t = []
    while i in o and 'nbp_end' in o[i]:
        b = d[o[i]['off'] + 9:o[i]['off'] + 5 + o[i]['size']]; p = o[i]['nbp_end'] + 1; c = b[p]; ids = b[p + 1:p + 1 + c]; v = struct.unpack_from('<%df' % c, b, p + 1 + c); t += [round(x, 1) for q, x in zip(ids, v) if q in (0, 6)]; i = o[i]['parent']
    return t
def leaves(o, i): return [i] if o.get(i, {}).get('type') == 2 else [x for k_ in o.get(i, {}).get('kids', []) for x in leaves(o, k_)]
if __name__ == '__main__':
    d, sec, dx, o = V.load_bank(sys.argv[1]); w = V.wel_entries(sys.argv[2])
    for name in sys.argv[3:] or map(str, w):
        r = int(name) if name.isdigit() else murmur(name.encode('utf-16le'))
        if r not in w: print(name, 'is not in the list'); continue
        e = next((x for x in struct.unpack('<15I', w[r][:60]) + struct.unpack('<14I', w[r][2:58]) if x in o and o[x]['type'] == 4), None); print(name, r, 'event', e)
        for a in o[e]['actions'] if e else []:
            for s in leaves(o, o[a].get('target')):
                src = o[s]['src']
                if src not in dx: print('     silence'); continue
                off, n = dx[src]; print('     %10d  %.2f s  loudest %.1f  spoken %.1f LUFS  peak %.1f  set %s' % ((src,) + level(*V.decode(d[off:off + n])) + (gains(d, o, s),)))
