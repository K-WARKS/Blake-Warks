"""how our motions come to rest, against V's idle: python3 rest.py <our motlist> <V's battle motlist> <id ...>
per frame: the cane's angle to where it lies in his idle and its slope (0 = level, -90 = hanging), the head's angle to his idle's and how far it is ahead of the chest, the chest's angle, the right hand's way to its place (cm)"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from mot import *; import numpy as np
_, _, ids = motlist(sys.argv[1]); _, _, his = motlist(sys.argv[2]); deg = lambda a, b: np.degrees(2 * np.arccos(np.minimum(1, np.abs((a * b).sum(-1)))))
def look(m, fr):
    W = world(m.bones, local(m, fr)); c = qrot(W['R_WeaponHand'][1], np.tile([0., 0, 1], (len(fr), 1))); r = W['root'][0]
    return c, W['Head'][1], W['Head'][0] - W['Chest'][0], W['Chest'][1], W['R_Hand'][0] - W['Hip'][0], W['Hip'][0] - r
I = look(his[0], np.zeros(1)); print('idle: cane slopes %.0f, head %.2f ahead' % (np.degrees(np.arcsin(I[0][0, 1])), I[2][0, 2]))
for i in map(int, sys.argv[3:]):
    m = ids[i]; n = int(m.frames); fr = np.arange(20, n + 1, 6.); c, h, a, ch, r, hip = look(m, fr); print('##', i)
    for k, f in enumerate(fr): print('  %3d cane %3.0f (slope %4.0f) | head %3.0f, %.2f ahead | chest %3.0f | hand %3.0f cm | hip %.2f' % (f, np.degrees(np.arccos(np.clip((c[k] * I[0][0]).sum(), -1, 1))), np.degrees(np.arcsin(np.clip(c[k, 1], -1, 1))), deg(h[k], I[1][0]), a[k, 2], deg(ch[k], I[3][0]), 100 * np.linalg.norm(r[k] - I[4][0]), hip[k, 1]))
