"""Build V's English voice bank with the book pool (event 3785754320, container 331261948) replaced by
K's blocks, played in sequence (step mode: each page plays the next block, wrapping at the end).
usage: python3 build_pool.py <vanilla pl0200_v.bnk.2.x64.en> <out bank> <block audio>...
Blocks: any format ffmpeg reads (converted to 48 kHz mono 16-bit), levelled to -28.2 dBFS RMS
(V's own reading takes), stored as PCM WEMs. WEM ids = crc32 of the block's file name, so rebuilds
are stable."""
import os, subprocess, sys, zlib
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'tools'))
from bankpatch import set_pool
from pcmwem import pcm_wem

BOOK_POOL = 331261948
TARGET_RMS_DB = -28.2
SEQUENCE, FLAGS_STEP_GLOBAL = 1, 0x10   # mode byte; flags: global scope, no reset per play, step

def load(path):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', '48000', '-f', 's16le', '-'],
                         check=True, capture_output=True).stdout
    a = np.frombuffer(raw, '<i2').astype(np.float64) / 32768
    g = 10 ** ((TARGET_RMS_DB - 20 * np.log10(np.sqrt(np.mean(a ** 2)))) / 20)
    return (np.clip(a * g, -1, 1) * 32767).astype('<i2').tobytes()

def wem_id(path):
    name = os.path.splitext(os.path.basename(path))[0]
    return (zlib.crc32(('blake-warks/' + name).encode()) & 0x7FFFFFFF) | 0x01000000

bank, out, blocks = sys.argv[1], sys.argv[2], sys.argv[3:]
wems = [(wem_id(b), pcm_wem(load(b))) for b in blocks]
assert len({w for w, _ in wems}) == len(wems), 'WEM id collision'
open(out, 'wb').write(set_pool(open(bank, 'rb').read(), BOOK_POOL, wems, mode=SEQUENCE, bits=FLAGS_STEP_GLOBAL))
