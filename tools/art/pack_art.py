"""A changed picture back into the game's texture (.tex.11, BC7, one size): blocks that didn't change keep the original's bytes.
usage: python3 pack_art.py <original .tex.11> <picture .png> <out .tex.11>      (pip install etcpak texture2ddecoder)"""
import struct, sys, numpy as np, etcpak, texture2ddecoder as td
from PIL import Image
d = bytearray(open(sys.argv[1], 'rb').read()); w, h = struct.unpack_from('<HH', d, 8); mips = d[14]; fmt = struct.unpack_from('<I', d, 16)[0]; o, _, n = struct.unpack_from('<QII', d, 32); assert mips == 1 and fmt in (98, 99) and n == w * h, (mips, fmt, n, w, h)
new = np.array(Image.open(sys.argv[2]).convert('RGBA')); assert new.shape == (h, w, 4), new.shape
rgba = lambda b: np.frombuffer(td.decode_bc7(bytes(b), w, h), np.uint8).reshape(h, w, 4)[..., [2, 1, 0, 3]]
old = rgba(d[o:o + n]); blocks = lambda a: a.reshape(h // 4, 4, w // 4, 4, -1).swapaxes(1, 2).reshape(h // 4 * (w // 4), -1)
seen = lambda a: a.astype(float) * np.dstack([a[..., 3:] / 255.] * 3 + [np.ones((h, w, 1))]); same = np.abs(blocks(seen(old)) - blocks(seen(new))).max(1) <= 1.01
best = etcpak.BC7CompressBlockParams(); best.init_linear_weights(); best.m_perceptual = False; best.m_uber_level = 4; best.m_mode17_partition_estimation_filterbank = False
b = np.frombuffer(etcpak.compress_bc7(new.tobytes(), w, h, best), np.uint8).reshape(-1, 16).copy(); b[same] = np.frombuffer(bytes(d[o:o + n]), np.uint8).reshape(-1, 16)[same]; d[o:o + n] = b.tobytes(); open(sys.argv[3], 'wb').write(d)
e = np.abs(seen(rgba(d[o:o + n])) - seen(new)); k = np.unravel_index(e.argmax(), e.shape); print(sys.argv[3].split('/')[-1], '%.0f%% of the blocks are the original\'s; error of the new ones: %.2f on average, %.0f at most' % (100 * same.mean(), blocks(e)[~same].mean(), e.max()), 'at', k, 'in %d pixels more than 24' % (e.max(2) > 24).sum())
