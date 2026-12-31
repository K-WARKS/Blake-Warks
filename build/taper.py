"""The waves of Drive and Over Drive without their flat ends (K, 2026-12-31: "the flat ends of the wave texture"). Used by build_mirage_edge.py.
They are Vergil's own: six layers of his crescent stretch its alpha map (UVScale_U_AlphaMap 0.5 and 0.6), so that at the far end the map is at its brightest, and the crescent is cut off there; the two at the sides (.18 shifted) are cut through the map's streaks, behind him, over the floor.
His Drive is gone in 10 frames, and with concentration there is smoke over it, which V never has; Over Drive stays for two to four seconds. So each kind of layer gets an alpha map of its own: what it shows of his (scale and shift worked in, so 0 and 1 now), and its hind end runs out in streaks, as his map begins.
Which end is which: rolled by -90 the crescent's U = 1 is on V's left, where K saw the cut, so the map is read at U * scale + shift. Kit wavesim.py draws it."""
import os, struct, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from build_sword_colours import layers, murmur, native, wide, write
MAP, OURS, VERSION = 'VFX/Mesh/Mesh_Common/mesh_03_common_0000_00_02_ALBA.tex', 'VFX/Mesh/UBW_Waves_%s/mesh_03_common_0000_00_02_ALBA.tex', '.11'
KEYS = [murmur(x.encode()) for x in ('UVOfs_U_AlphaMap', 'UVOfs_V_AlphaMap', 'UVScale_U_AlphaMap', 'UVScale_V_AlphaMap')]
# shift and scale as they are; which map; from where to where it runs out (of its length), how ragged; how U goes through ours (-1: the one on the left is the right one turned round)
KINDS = {(1, 1, .5, .5): ('A', 1), (1, 1, .6, 1): ('B', 1), (.18, 0, 1, .4): ('C', 1), (.18, 0, -1, .4): ('C', -1)}
MAPS = {'A': ((1, 1, .5, .5), .62, .90, .10), 'B': ((1, 1, .6, 1), .66, .90, .10), 'C': ((.18, 0, 1, .4), .60, .93, .10)}
def smooth(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def look(a, u, v):
    """the map at these places, between its pixels, going on over its edges"""
    h, w, _ = a.shape; x, y = u * w - .5, v * h - .5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); p, q = (x - i)[..., None], (y - j)[..., None]
    return (a[j % h, i % w] * (1 - p) + a[j % h, (i + 1) % w] * p) * (1 - q) + (a[(j + 1) % h, i % w] * (1 - p) + a[(j + 1) % h, (i + 1) % w] * p) * q
def baked(a, kind):
    (ou, ov, su, sv), a0, a1, rough = MAPS[kind]; h, w, _ = a.shape; U, V = np.meshgrid((np.arange(w) + .5) / w, (np.arange(h) + .5) / h); out = look(a.astype(float), U * su + ou, V * sv + ov)
    n = np.random.default_rng(7).normal(size=h); n = sum(np.convolve(np.r_[n, n, n], np.hanning(k + 2)[1:-1] / np.hanning(k + 2)[1:-1].sum(), 'same')[h:2 * h] * k ** .5 for k in (3, 9, 27)); n = np.clip(n / n.std(), -1.5, 1.5) / 1.5      # streaks: each line ends somewhere else
    return np.clip(np.rint(out * (1 - smooth((U - a0 - rough * n[:, None]) / (a1 - a0)))[..., None] * (1 - smooth((U - .93) / .06))[..., None]), 0, 255).astype(np.uint8)
def packed(d, a):
    """picture a in the place of all sizes of the texture d (BC7)"""
    import etcpak
    d = bytearray(d); w, h, mips, fmt = *struct.unpack_from('<HH', d, 8), d[14], struct.unpack_from('<I', d, 16)[0]; assert fmt in (98, 99) and a.shape == (h, w, 4), (fmt, a.shape); p = etcpak.BC7CompressBlockParams(); p.init_linear_weights(); p.m_perceptual = False; x = a.astype(float)
    for k in range(mips):
        o, _, n = struct.unpack_from('<QII', d, 32 + 16 * k); y = np.rint(x).astype(np.uint8); b = etcpak.compress_bc7(y.tobytes(), y.shape[1], y.shape[0], p); assert len(b) == n, (k, len(b), n); d[o:o + n] = b; x = (x[::2, ::2] + x[1::2, ::2] + x[::2, 1::2] + x[1::2, 1::2]) / 4
    return bytes(d)
def maps(src, out):
    import tex
    f = native(src, MAP, VERSION); a, _ = tex.read(f)
    for k in MAPS: write(out, OURS % k, VERSION, packed(open(f, 'rb').read(), baked(a, k)))
def tapered(d):
    d = bytearray(d); n = 0
    for nm, a, b in layers(d):
        at = [d.find(struct.pack('<I', k), a, b) for k in KEYS]
        if min(at) < 0: continue
        now = tuple(round(struct.unpack_from('<f', d, o + 12)[0], 2) for o in at)
        if now[2:] == (1, 1): continue                       # shown whole: it runs out by itself
        kind, way = KINDS[now]; o = d.rfind(wide(MAP), a, b); assert o > 0, nm; new = wide(OURS % kind); assert len(new) == len(wide(MAP)); d[o:o + len(new)] = new; n += 1      # the last one named is the alpha map, the one before it (where it is the same) the colours
        for o, x in zip(at, (0., 0., way, 1.)): struct.pack_into('<2f', d, o + 12, x, x)
    assert n == 6, n; return bytes(d)
