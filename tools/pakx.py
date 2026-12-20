"""Extract files by path from RE Engine v4 PAK archives (DMC5). Newest patch wins.
usage: python3 pakx.py <game_dir> <out_dir> <listfile_of_paths>"""
import os, sys, struct, zlib, glob

def murmur3(data, seed=0xFFFFFFFF):
    c1, c2 = 0xcc9e2d51, 0x1b873593
    h = seed; n = len(data); r = n & ~3
    for i in range(0, r, 4):
        k = struct.unpack_from('<I', data, i)[0]
        k = (k * c1) & 0xFFFFFFFF; k = ((k << 15) | (k >> 17)) & 0xFFFFFFFF; k = (k * c2) & 0xFFFFFFFF
        h ^= k; h = ((h << 13) | (h >> 19)) & 0xFFFFFFFF; h = (h * 5 + 0xe6546b64) & 0xFFFFFFFF
    k = 0; t = n & 3
    if t >= 3: k ^= data[r + 2] << 16
    if t >= 2: k ^= data[r + 1] << 8
    if t >= 1:
        k ^= data[r]; k = (k * c1) & 0xFFFFFFFF; k = ((k << 15) | (k >> 17)) & 0xFFFFFFFF; k = (k * c2) & 0xFFFFFFFF; h ^= k
    h ^= n
    h ^= h >> 16; h = (h * 0x85ebca6b) & 0xFFFFFFFF; h ^= h >> 13; h = (h * 0xc2b2ae35) & 0xFFFFFFFF; h ^= h >> 16
    return h

def key(path):
    return (murmur3(path.lower().encode('utf-16le')), murmur3(path.upper().encode('utf-16le')))

def read_index(pak):
    f = open(pak, 'rb')
    magic, maj, mnr, feat, n, _ = struct.unpack('<4sBBHII', f.read(16))
    assert magic == b'KPKA' and maj == 4 and feat == 0, (pak, magic, maj, mnr, feat)
    raw = f.read(48 * n); idx = {}
    for i in range(n):
        lo, up, off, cs, ds, attr, _ = struct.unpack_from('<IIQQQQQ', raw, 48 * i)
        idx[(lo, up)] = (off, cs, ds, attr)
    return f, idx

game, out, lst = sys.argv[1:4]
paks = sorted(glob.glob(os.path.join(game, 're_chunk_000.pak.patch_*.pak')), reverse=True) + [os.path.join(game, 're_chunk_000.pak')]
opened = [(p,) + read_index(p) for p in paks]
for path in [l.strip() for l in open(lst) if l.strip()]:
    k = key(path)
    for p, f, idx in opened:
        if k in idx:
            off, cs, ds, attr = idx[k]
            f.seek(off); d = f.read(cs)
            comp = attr & 0xF
            if comp == 1: d = zlib.decompress(d, -15)
            dst = os.path.join(out, path) + ('.zst' if comp == 2 else ''); os.makedirs(os.path.dirname(dst), exist_ok=True)
            open(dst, 'wb').write(d)
            print('ok', os.path.basename(p), len(d), path); break
    else:
        print('MISSING', path)
