"""what an arm does after a blow: python3 follow.py <motlist> <id>:<L or R> ... ; per 3 frames, degrees per frame that the upper arm, the forearm and the weapon turn in space, and the chest"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from mot import *; import numpy as np
_, _, ids = motlist(sys.argv[1])
for a in sys.argv[2:]:
    i, s = a.split(':'); m = ids[int(i)]; n = int(m.frames) + 1; W = world(m.bones, local(m, np.arange(n, dtype=float))); p = lambda j: W[s + '_' + j][0]
    v = dict(upper=p('Forearm') - p('UpperArm'), fore=p('Hand') - p('Forearm'), weapon=qrot(W[s + '_WeaponHand'][1], np.tile([0., 0, 1], (n, 1))), chest=qrot(W['Chest'][1], np.tile([0., 1, 0], (n, 1))))
    print('##', a, 'frames', ' '.join('%4d' % f for f in range(6, min(n - 3, 69), 3)))
    for k, x in v.items(): x = x / np.linalg.norm(x, axis=1)[:, None]; print('  %-7s     ' % k, ' '.join('%4.1f' % (np.degrees(np.arccos(np.clip((x[f] * x[f + 3]).sum(), -1, 1))) / 3) for f in range(6, min(n - 3, 69), 3)))
