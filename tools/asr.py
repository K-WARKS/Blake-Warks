import sys, numpy as np, soundfile as sf
from pocketsphinx import Decoder
dec = Decoder(samprate=16000, logfn='/dev/null')
for f in sys.argv[1:]:
    a, sr = sf.read(f, dtype='float32')
    if a.ndim > 1: a = a.mean(1)
    n = int(len(a) * 16000 / sr); a = np.interp(np.linspace(0, len(a) - 1, n), np.arange(len(a)), a)
    pcm = (np.clip(a, -1, 1) * 32767).astype('<i2').tobytes()
    dec.start_utt(); dec.process_raw(pcm, full_utt=True); dec.end_utt()
    h = dec.hyp(); print('%s\t%.1f\t%s' % (f.split('/')[-1][:-4], len(a) / 16000, h.hypstr if h else ''), flush=True)
