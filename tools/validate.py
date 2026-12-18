"""Check a built bank + wel against the vanilla pair and decode every added stanza.
usage: python3 validate.py <vanilla bank> <vanilla wel> <built bank> <built wel> [source wav dir]
Needs numpy, pyvgmstream and the system libogg/libvorbis/libvorbisfile (3rd-party; everything else here is stdlib).
With the wav dir (ubw_auguries_NN.wav) each stanza's decode is also compared with its source."""
import ctypes, os, struct, sys, wave
sys.path.insert(0, os.path.dirname(__file__))
from hirc import sections, didx, hirc
from hircedit import fnv1_32
from wems import wem_info
import numpy as np
for lib in ('libogg.so.0', 'libvorbis.so.0', 'libvorbisfile.so.3'): ctypes.CDLL(lib, mode=ctypes.RTLD_GLOBAL)
import pyvgmstream

BOOK_EVENT, BOOK_REQ = 3785754320, 1165536672      # silenced on purpose by the build

def decode(wem):
    """(rate, channels, float samples) of a WEM."""
    w = pyvgmstream.decode_buffer_to_wav_bytes(wem, filename_hint='x.wem'); o = 12
    while True:
        cid, sz = struct.unpack_from('<4sI', w, o)
        if cid == b'fmt ': _, ch, rate, _, _, bps = struct.unpack_from('<HHIIHH', w, o + 8)
        if cid == b'data': break
        o += 8 + sz + (sz & 1)
    x = np.frombuffer(w[o + 8: o + 8 + sz], '<f4' if bps == 32 else '<i2').astype(float)
    return rate, ch, x if bps == 32 else x / 32768

def load_bank(path):
    d = open(path, 'rb').read(); sec = sections(d); return d, sec, didx(d, sec), hirc(d, sec)

def wel_entries(path):
    w = open(path, 'rb').read(); n = struct.unpack_from('<I', w, 0x200)[0]
    assert len(w) == 0x204 + 62 * n, 'wel size does not match its count'
    return {struct.unpack_from('<I', w, 0x204 + 62 * i)[0]: w[0x204 + 62 * i: 0x204 + 62 * (i + 1)] for i in range(n)}

def main(vb, vw, bb, bw, wavs=None):
    d0, _, dx0, h0 = load_bank(vb); d1, s1, dx1, h1 = load_bank(bb); w0, w1 = wel_entries(vw), wel_entries(bw)
    # vanilla media, objects and requests are byte-identical, apart from the two intended edits
    for wid, (a, n) in dx0.items():
        b, m = dx1[wid]; assert d0[a:a + n] == d1[b:b + m], 'vanilla wem %d changed' % wid
    raw = lambda d, o: d[o['off'] + 9: o['off'] + 5 + o['size']]
    changed = [i for i in h0 if raw(d0, h0[i]) != raw(d1, h1[i])]
    assert set(changed) <= {BOOK_EVENT} | {i for i in h0 if h0[i]['type'] == 7}, 'unexpected object edits: %s' % changed
    assert set(w0) - set(w1) == {BOOK_REQ} and all(w1[r] == w0[r] for r in w0 if r != BOOK_REQ), 'vanilla requests changed'
    print('vanilla: %d wems, %d objects, %d requests intact (edited: %s)' % (len(dx0), len(h0), len(w0) - 1, changed))
    end = s1['DATA'][0] + s1['DATA'][1]
    assert all(a + n <= end for a, n in dx1.values()), 'media past the end of DATA'
    # every request -> event -> play action -> sound -> media, with the media size and codec the sound claims
    new = [r for r in w1 if r not in w0]; used = set()
    for r in w1:
        ev = struct.unpack_from('<I', w1[r], 4)[0]
        if ev not in h1:
            assert r in w0 and ev not in h0, 'request %d -> missing event %d' % (r, ev); continue
        if r in new:
            (act,) = h1[ev]['actions']; snd = h1[h1[act]['target']]; a, n = dx1[snd['src']]; used.add(snd['src'])
            assert snd['type'] == 2 and snd['msize'] == n, 'request %d: sound size mismatch' % r
            tag = wem_info(d1[a:a + n])['fmt']; assert tag == {0x40001: 0xFFFF, 0x10001: 0xFFFE}[snd['plugin']], 'codec mismatch'
    assert set(dx1) - set(dx0) <= used, 'unused media added'
    print('requests: %d added, all resolve' % len(new))
    total = 0
    for k in range(1, 100):
        wid = fnv1_32('blake_warks_auguries_%02d_wem' % k)
        if wid not in dx1: continue
        a, n = dx1[wid]; rate, ch, x = decode(d1[a:a + n]); secs = len(x) / rate; total += 1
        assert (rate, ch) == (48000, 1) and np.abs(x).max() < 1 and np.sqrt(np.mean(x ** 2)) > 0.01, 'stanza %d sounds wrong' % k
        line = 'stanza %02d: %5.2f s %5.1f kbps' % (k, secs, n * 8 / secs / 1000)
        src = wavs and os.path.join(wavs, 'ubw_auguries_%02d.wav' % k)
        if src:
            with wave.open(src) as w: s = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768
            assert len(s) == len(x), 'stanza %d: length differs from its source' % k
            line += '  SNR %4.1f dB' % (10 * np.log10(np.sum(s ** 2) / np.sum((x - s) ** 2)))
            assert np.corrcoef(x, s)[0, 1] > 0.9, 'stanza %d is not its source' % k
        print(line)
    print('%d stanzas decode; bank %d bytes (vanilla %d)' % (total, len(d1), len(d0)))

if __name__ == '__main__':
    main(*sys.argv[1:6])
