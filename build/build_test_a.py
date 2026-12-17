"""Test A: replace V's "The Angel that presided..." take (WEM 438040676) with block 1 as 16-bit PCM.
usage: python3 build_test_a.py <vanilla pl0200_v.bnk.2.x64.en> <block.s16 (48 kHz mono s16le)> <out bank>
Blocks are levelled to -28.2 dBFS RMS, the level of V's own reading takes."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'tools'))
from bankpatch import rebuild, PLUGIN_PCM
from pcmwem import pcm_wem

TARGET_RMS_DB = -28.2
ANGEL = 438040676

def level(path):
    a = np.fromfile(path, '<i2').astype(np.float64) / 32768
    g = 10 ** ((TARGET_RMS_DB - 20 * np.log10(np.sqrt(np.mean(a ** 2)))) / 20)
    return (np.clip(a * g, -1, 1) * 32767).astype('<i2').tobytes()

bank, block, out = sys.argv[1:4]
wem = pcm_wem(level(block))
open(out, 'wb').write(rebuild(open(bank, 'rb').read(), replace={ANGEL: wem}, plugin={ANGEL: PLUGIN_PCM}))
