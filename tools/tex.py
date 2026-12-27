"""DMC5's textures (.tex.11, BC7): python3 tex.py <out folder> <in.tex.11> ...   read(path) -> RGBA array, header"""
import os, struct, sys, numpy as np, texture2ddecoder as td
def head(d):
    _, ver, w, h, depth, mips, imgs, fmt = struct.unpack_from('<4sIHHHBBI', d, 0); return dict(w=w, h=h, mips=mips, imgs=imgs, fmt=fmt, mip=[struct.unpack_from('<QII', d, 32 + 16 * i) for i in range(mips)])
def read(p, level=0):
    d = open(p, 'rb').read(); x = head(d); assert x['fmt'] in (98, 99), x['fmt']; o, _pitch, n = x['mip'][level]; w, h = max(1, x['w'] >> level), max(1, x['h'] >> level)
    return np.frombuffer(td.decode_bc7(d[o:o + n], (w + 3) // 4 * 4, (h + 3) // 4 * 4), np.uint8).reshape((h + 3) // 4 * 4, (w + 3) // 4 * 4, 4)[:h, :w, [2, 1, 0, 3]].copy(), x
if __name__ == '__main__':
    from PIL import Image
    for p in sys.argv[2:]: a, x = read(p); Image.fromarray(a).save(os.path.join(sys.argv[1], os.path.basename(p).split('.')[0] + '.png')); print(os.path.basename(p), x['w'], x['h'], x['mips'], 'alpha', a[..., 3].min(), a[..., 3].max())
