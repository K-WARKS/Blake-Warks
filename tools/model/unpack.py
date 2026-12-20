"""V's model out of the tar from K's PC: python3 unpack.py <out56.tar> [kit folder, default $KIT or /home/claude/w]"""
import os, sys, tarfile
import zstandard
kit = sys.argv[2] if len(sys.argv) > 2 else os.environ.get('KIT', '/home/claude/w'); n = 0; os.makedirs(os.path.join(kit, 'sh'), exist_ok=True)
for m in tarfile.open(sys.argv[1]):
    if not m.isfile() or '..' in m.name or m.name.startswith('/'): continue
    data = tarfile.open(sys.argv[1]).extractfile(m).read(); to = os.path.join(kit, 'sh', m.name)
    if to.endswith('.zst'): data = zstandard.ZstdDecompressor().decompressobj().decompress(data); to = to[:-4]
    os.makedirs(os.path.dirname(to), exist_ok=True); open(to, 'wb').write(data); n += 1; print(len(data), m.name)
print('ready' if n == 4 else 'expected 4 files, got %d' % n)
