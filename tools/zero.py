"""Archive entries a Fluffy mod has blanked (key 0): python3 zero.py <game> <out> [name in UTF-16 the file must hold]"""
import os, sys, struct, zlib, glob, zstandard
game, out = sys.argv[1:3]; want = [w.encode('utf-16le') for w in sys.argv[3:]]; os.makedirs(out, exist_ok=True)
for pak in sorted(glob.glob(os.path.join(game, 're_chunk_000.pak*'))):
    f = open(pak, 'rb'); h = struct.unpack('<4sBBHII', f.read(16))
    if h[0] != b'KPKA': continue
    raw = f.read(48 * h[4])
    for i in range(h[4]):
        lo, up, off, cs, ds, attr, _ = struct.unpack_from('<IIQQQQQ', raw, 48 * i)
        if lo or up or cs > 40000000: continue
        f.seek(off); d = f.read(cs); c = attr & 15
        try: d = zlib.decompress(d, -15) if c == 1 else zstandard.ZstdDecompressor().decompressobj().decompress(d) if c == 2 else d
        except Exception as e: print('bad', i, e); continue
        if d[4:8] != b'mlst' : continue
        n = struct.unpack_from('<Q', d, 32)[0] if len(d) > 40 else 0
        name = d[n:n+80].decode('utf-16le', 'ignore').split('\0')[0]
        print(os.path.basename(pak), i, len(d), name)
        if any(w in d for w in want): open(os.path.join(out, 'z%s_%d.motlist' % (os.path.basename(pak)[-3:], i)), 'wb').write(d)
