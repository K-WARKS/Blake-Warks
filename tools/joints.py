"""Where joints go in a motion, seen from the root's place at its first frame shown (metres: side, up, ahead). Beside the shapes and windows of a hit (kit rc2.py, emtab.py) it shows what one sees but isn't hit by.
usage: python3 tools/joints.py <motlist> <motion id> <from,to,step> <joint> [joint ...]       without joints: their names"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from mot import *
ids = motlist(sys.argv[1])[2]; m = ids[int(sys.argv[2])]
if not m.bones: m.bones = next(x.bones for x in ids.values() if x and x.bones)
if len(sys.argv) < 5: sys.exit('%s, %d frames: %s' % (m.name, m.frames, ' '.join(b['name'] for b in m.bones)))
frames = np.arange(*map(int, sys.argv[3].split(',')), dtype=float); W = world(m.bones, local(m, frames)); at, q = W[next(b['name'] for b in m.bones if b['parent'] < 0)]
back = np.repeat(q[:1] * np.array([-1, -1, -1, 1]), len(frames), 0); names = sys.argv[4:]; P = [qrot(back, W[n][0] - at[:1]) for n in names]
print(m.name, int(m.frames)); print('     ' + ' '.join('%-17s' % n for n in names))
for k, f in enumerate(frames): print('%4d %s' % (f, ' '.join('%-17s' % ('%.1f %.1f %.1f' % tuple(p[k])) for p in P)))
