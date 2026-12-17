import sys, struct; sys.path.insert(0, __import__('os').path.dirname(__file__))
from hirc import *
def wem_info(w):
    # RIFF/RIFX: fmt chunk; Wwise vorbis fmt has channels, rate, and sample count at +0x18 of extra
    o = 12; info = {}
    while o + 8 <= len(w):
        cid = w[o:o+4]; sz = struct.unpack_from('<I', w, o+4)[0]
        if cid == b'fmt ':
            fmt, ch, rate = struct.unpack_from('<HHI', w, o+8)
            info.update(fmt=fmt, ch=ch, rate=rate)
            if sz >= 0x18 + 4: info['samples'] = struct.unpack_from('<I', w, o+8+0x18)[0]
        o += 8 + sz + (sz & 1)
    return info
if __name__ == '__main__':
    d = open(sys.argv[1], 'rb').read(); sec = sections(d); dx = didx(d, sec)
    for k, (off, sz) in list(dx.items())[:3]: print(k, wem_info(d[off:off+sz]))
