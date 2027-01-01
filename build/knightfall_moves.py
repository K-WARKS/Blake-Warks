"""Knightfall's moves as finished motions: what each is put together from (parts for score.py), and the writer. One frame is a tick, they play at speed 1; paces and blends are inside. In banks of number 40 beside the boss's (build_knightfall_motions.py); their numbers and times for the script: times().
A part: (list, number, from, to, pace, more). Pace at most 1.3 times the boss's, only the thrust itself a little more.

The launcher (K, 2027-01-01): the boss's own thrust up, 130 > 132 (80 to 88: for a target ahead, 45 and 90 degrees to his right, mixed as his blend tree does it), the slow middle shortened inside (K: "B, as long as we follow the playbook and make sure it feels good for a DMC character"): the blow at tick 36, out of his whole wind-up at 58.
ANGLES: five of each, the script takes the nearest. 130+: on the spot. 140+: 132 by itself, out of the lance held back (131) as he rides up: the boss's way.
The horse (K, v0.91.0: "the horse should rise with the thrust, not before it"): on the spot he crouches as he does before a rush and rears out of it with the lance (130); further round on his hind legs (102, 103); out of canter and gallop on his haunches as the boss ends his charge, and up with the lance (140). None of them turns by itself, the script turns him by what it takes."""
import struct
import numpy as np
import score, tracks
from build_motions import motion
from mot import qmul
ANGLES = (0.0, 22.5, 45.0, 67.5, 90.0)
UP = [(0, 1.3), (38, 1.5), (54, 1.0), (76, 1.2)]         # of 132: the thrust is from 40 to 54, held until 76
def thrust(a, whole=False):
    k = min(int(a // 45), 1); w = a / 45 - k; last = ('rideattack', 82 + 3 * k, 0 if whole else 15, 100, UP, dict(mix=(85 + 3 * k, w)))
    return [last] if whole else [('rideattack', 80 + 3 * k, 4, 24, 1.3, dict(mix=(83 + 3 * k, w))), last[:5] + (dict(blend=8, **last[5]),)]
LATE = {**{'Neck%d' % k: k - 1 for k in range(2, 6)}, 'Head': 5, **{'Tail%d' % k: k for k in range(1, 6)}}      # neck and head come after the body, and the tail
DOWN = [(37, 78), (43, 68), (48, 57.5), (53, 47), (58, 36.5), (67, 21), (77, 12), (88, 5)]
FORE = {a + j: k for a in ('L_', 'R_') for k, j in enumerate(('UpperArm', 'Forearm', 'Hand', 'MiddleF1', 'MiddleF2'), 1)}      # the forelegs hang on a trunk that goes up; on the way down they have to be on time
MOUTH = {j: [(0, 13), (7, 21), (50, 42), (88, 46)] for j in ('Jaw', 'tongu1', 'tongu2', 'tongu3', 'tongu4')}      # wide open where he whinnies in that motion (at 15): with our whinny, too
RISE = lambda first, **k: ('attack', 90, None, None, None, dict(path=first + DOWN, drag=LATE, late={**LATE, **FORE}, own=MOUTH, **k))      # up with the lance and down again, both hind hooves planted all the way: his rearing before the shock wave, until 82, and back to its beginning. Backwards it is a fall: he hangs, goes down faster and faster (front hooves down at 47), sinks in and stands up, for that is how it begins
REAR = [('attack', 21, 4, 50, [(0, 1.5), (30, 1.4)], dict(mirror=True)), RISE([(0, 46), (4, 49.5), (8, 56), (13, 64), (20, 75), (29, 82)], blend=8)]      # he sinks all the time until he springs (K, v0.92.0: a pose held still was "stiff and robotic")
SKID = [('attack', 55, 27, 57, [(0, 1.5), (39, 0.8)], dict(turns=0.0, goes=0.0)), RISE([(0, 50.5), (4, 55), (8, 61), (13, 68), (20, 77), (28, 82)], blend=8, mirror=True)]      # as the boss ends his charge: a last bound, down onto his haunches and sliding (from 39), bent to the right; out of that up
REEL = lambda i: [('move', i, 6, 105, [(0, 1.3), (44, 1.0), (60, 1.3)], dict(turns=0.0, goes=0.0))]
HIND = ('L_Toe', 'R_Toe')
HORSE = {130: ('rear', REAR, 90), 131: ('reel_R', REEL(102), 102), 132: ('reel_L', REEL(103), 103), 140: ('skid', SKID, 90)}
PINNED = {130: (HIND, 0, 999, True), 131: (HIND, 0, 52), 132: (HIND, 0, 52), 140: (HIND, 31, 999, True)}
STEADY = {130: (1.0, (38, 78)), 140: (1.0, (33, 73))}      # he steps a metre ahead (ours: half) while he is up: half of that is enough, he is to stay beside the one he throws up
def knights(): return {**{130 + i: ('launch_%g' % a, thrust(a)) for i, a in enumerate(ANGLES)}, **{140 + i: ('thrust_%g' % a, thrust(a, True)) for i, a in enumerate(ANGLES)}}
WEAPON = {130: ('launch', thrust(0.0)), 140: ('thrust', thrust(0.0, True))}

VO = 'SND_MOT_EM5500_VO_'
CRIES = {'rear': [('attack', 1, 2, VO + 'INANAKI_PRE', 4), ('attack', 90, 15, VO + 'INANAKI', 31)], 'skid': [('attack', 1, 2, VO + 'INANAKI_PRE', 8), ('attack', 90, 15, VO + 'INANAKI', 26)]}      # { motion, at which of its frames, which sound, at which of our ticks }: he gathers himself and whinnies as he rises. VO_NEIGH of 20/0 isn't in his bank: silent (v0.91.0, v0.92.0)
LEFT = ('0-111', '4-3', '4-4', 'SND_MOT_EM5500_VO_RUSH_TURN')      # out of the boss's own tracks: the lightning from lance to ground, which leaves cracks wider than V's whole move, and the clouds as the horse goes up and comes down (K: "too much", "from the boss version's massive size"; ours: build_knightfall_effects.py); a second cry ten ticks before he neighs

def old(P):                                              # 20/0 was made on an older skeleton: its tail bones point the other way and two of the eyelids have each other's names. As the others have it
    P = dict(P); x = np.array([1.0, 0, 0, 0])
    for k in range(1, 6): t, q = P['Tail%d' % k]; r = qmul(q, np.tile(x, (len(q), 1))); P['Tail%d' % k] = (t if k == 1 else t * [1, -1, -1], r if k == 1 else qmul(np.tile(-x, (len(q), 1)), r))
    P['L_LidL'], P['R_LidU'] = P['R_LidU'], P['L_LidL']; return P
def parts(line, get):                                    # get(list, number): the motion
    out = []
    for name, i, a, b, pace, more in line:
        p = dict(m=get(name, i), a=a, b=b, pace=pace, **more, **(dict(fix=old) if (name, i) == ('attack', 0) else {})); mix = more.get('mix')
        if mix: p.update(mix=(get(name, mix[0]), mix[1])) if mix[1] > 0 else p.pop('mix')
        out.append(p)
    return out
def played(line, get, bones, pin=None):
    T = score.play(parts(line, get)); return score.planted(T, bones, *pin) if pin else T
def when(T, i, p):                                       # the tick at which a part comes to a frame of its own motion; None if it doesn't
    at = np.flatnonzero(T['which'] == i); f = T['frames'][at]
    if p.get('path'): at = at[:int(f.argmax()) + 1]; f = f[:len(at)]; p = dict(p, a=f[0], b=f[-1])      # on the way back nothing is asked for
    def tick(x):
        if x < p['a'] - 4.0 or x > p['b']: return None
        k = int(np.searchsorted(f, x - 1e-6)); return max(1.0, float(at[min(k, len(at) - 1)]))      # at 0 nothing would hear it
    return tick
def finished(name, line, get, ids, base, pin=None, no=None):      # the motion's bytes: base: one that moves every joint
    bones = ids[base].bones; ps = parts(line, get); T = played(line, get, bones, pin); P = dict(T['P']); P['root'] = score.walked(T); n = T['n']
    if pin and no in STEADY: P = score.steady(T, P, ids[base].bones, *STEADY[no])
    def quiet(buf, m): struct.pack_into('<Q', buf, 0x48, 0)      # the motion it is written over had his feet's IK for its own frames
    buf = motion(dict(base=base, name='UBW_Knightfall_' + name, quiet=quiet), ids, P)
    return tracks.put(buf, tracks.joined([(p['m'], when(T, i, p), (p['a'] - 4.0, p['b']) if p['a'] is not None else (T['frames'][T['start'][i]] - 4.0, max(x for _, x in p['path']))) for i, p in enumerate(ps)] + [(get(l, i), lambda f, k=k, t=t: float(t) if f == k else None, (0.0, 999.0), (said,)) for l, i, k, said, t in CRIES.get(name, [])], LEFT)), n
