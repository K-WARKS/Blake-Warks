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
FORE = {a + j: k for a in ('L_', 'R_') for k, j in enumerate(('UpperArm', 'Forearm', 'Hand', 'MiddleF1', 'MiddleF2'), 1)}      # the forelegs hang on a trunk that goes up; on the way down they have to be on time
MOUTH = {j: [(0, 13), (7, 21), (40, 42)] for j in ('Jaw', 'tongu1', 'tongu2', 'tongu3', 'tongu4')}      # wide open where he whinnies in that motion (at 15): with our whinny, too
RISE = lambda first, **k: ('attack', 90, None, None, None, dict(path=first, drag=LATE, late={**LATE, **FORE}, own=MOUTH, **k))      # up with the lance, both hind hooves planted: his rearing before the shock wave, until 82
# Down as the boss comes down on his shock wave (94), and not that rise played back, which had no impact at its end (K, v0.93.0: "abrupt and hollow"): he hangs, falls, strikes the ground with both front hooves at 24, his forehand gives way under him until 28 and comes up again; and into the stand by the boss's own end of it (92), which ends in the stand's first pose
FALL = lambda **k: [('attack', 94, 8, 50, [(0, 0.6), (12, 0.95), (24, 0.9), (36, 1.0)], dict(blend=12, **k)), ('attack', 92, 2, 58, 1.2, dict(blend=12, **k))]
REAR = [('attack', 21, 4, 50, [(0, 1.5), (30, 1.4)], dict(mirror=True)), RISE([(0, 46), (4, 49.5), (8, 56), (13, 64), (20, 75), (29, 82)], blend=8)] + FALL()      # he sinks all the time until he springs (K, v0.92.0: a pose held still was "stiff and robotic")
SKID = [('attack', 55, 27, 57, [(0, 1.5), (39, 0.8)], dict(turns=0.0, goes=0.0)), RISE([(0, 50.5), (4, 55), (8, 61), (13, 68), (20, 77), (28, 82)], blend=8, mirror=True)] + FALL(mirror=True)      # as the boss ends his charge: a last bound, down onto his haunches and sliding (from 39), bent to the right; out of that up
REEL = lambda i: [('move', i, 6, 105, [(0, 1.3), (44, 1.0), (60, 1.3)], dict(turns=0.0, goes=0.0))]
# The gallop that goes on (K, v0.93.0), all of it the boss's: into it out of a canter by the toss of the head before his charge, and its spring (K's pick of two: "way better"); out of the stand, for the charge, his start into the gallop, rearing.
# The wheel: a body half as big moves 1.4 times as fast by itself. His skid after a charge, round on his hind legs (102, 103: hooves 5 cm off in the cut), and down into that spring. Let go in it: down and to a stand (SETTLE)
# Both begin at 32, as his hooves come down: 16 to 20 degrees from the gallop, in its bound before that 20 to 31. Let go: the same skid with all that follows, the forehand swings up, round and comes down as he stops (until 88; cut at 54 into the end of his canter it was "clipped", K), and the last steps of it into the stand (152 to 187)
SWING, SPRING = (lambda i, a, b, **k: ('attack', i, a, b, [(0, 1.5), (39, 0.9)], dict(turns=0.0, goes=0.0, **k))), (lambda a, **k: ('attack', 50, a, 93, 1.3, dict(k)))
START, CHARGE = [SPRING(54)], [('attack', 0, 8, 72, [(0, 1.3), (29, 0.9), (48, 1.3)], {})]      # the charge: he hangs at the top a little longer
WHEEL = lambda skid, i, **k: [SWING(skid, 32, 46), ('move', i, 16, 64, [(16, 1.4), (30, 1.6), (56, 1.4)], dict(blend=12, late=LATE, turns=0.0, goes=0.0)), SPRING(72, blend=10, late=LATE, **k)]
HALT = lambda **k: [('attack', 57, 32, 88, [(0, 1.5), (39, 1.2)], dict(turns=0.0, goes=0.0, **k)), ('attack', 57, 152, 187, 1.3, dict(blend=14, late=LATE, turns=0.0, goes=0.0, **k))]
# The end of the combo (K's pick of two films, 2027-01-02, in the place of the crash, whose second rearing "never felt good as part of a combo"): the knight's pierce (21 to 23: for a target ahead, 45 and 84 degrees to his right), the lance shooting out in the blow as it does there by itself, only in 5 ticks for 12; the horse bows as before a rush and springs with it, which is where the boss's gallop begins (0.9 degrees): on he goes into it, or down into the skid of HALT, straight ahead. Bent to the right, where the lance and the demon are
# off: the tick at which he springs (at 60 of that motion; from 48 on it stands still, so that is passed over: he sinks all the time until then, neck, head and tail a little behind the trunk. K, v0.99.0: "a little robotic in the kneeling stage", and with the gallop after it "clips the kneeling"; there he lay still for four ticks, and was off before his hooves were)
OFF, ASIDE = (23, 29), (0.0, 22.5, 45.0)      # two to choose from, for K: how long he bows
def pierce(a, off): k = min(int(a // 45), 1); return [('rideattack', 21 + k, 33 - off, 139, [(0, 1.16), (36, 1.4), (43, 0.6), (70, 1.1)], dict(mix=(22 + k, a / 45 - k)))]
def shoots(off): return [('rideattack', 21, None, None, None, dict(path=[(0, 33 - off), (off - 6, 30), (off - 1, 34), (off + 4, 46), (off + 31, 58), (off + 49, 70), (off + 112, 139)]))]
def lunge(off):
    way = lambda late: [(0, 20 - 0.6 * (off - 20)), (off - 11 + late, 34), (off - 3.5 + late, 46), (off - 1.5 + late, 47.8), (off - 1.4 + late, 59.9), (off + late, 60), (off + 3 + 0.7 * late, 63.4), (off + 6 + 0.3 * late, 66.8), (off + 9, 70)]
    return [('attack', 21, None, None, None, dict(path=way(0.0), goes=0.0, own={j: way(0.5 * k) for j, k in LATE.items()})), ('attack', 57, 32, 88, [(0, 1.5), (39, 1.2)], dict(blend=8, turns=0.0, goes=0.0, mirror=True)), HALT(mirror=True)[1]]
# The start of the charge (K missed it: "badass"): the boss gathers the lance, throws it out to its full length, to his right, holds it there and brings it round to the front (50, 6 to 133), all of it, as one (v0.99.0 had two cuts in it; K: "clipped near the end", "could stand to be a little more dramatic"). It goes on for 27 ticks into the gallop
THROW = [('rideattack', 50, None, None, None, dict(path=[(0, 6), (18, 30), (23, 36), (35, 62), (46, 75), (60, 99), (82, 133)]))]
SETTLE = lambda i: [('move', i, 60, 105, 1.25, dict(turns=0.0, goes=0.0))]
HIND, FOUR = ('L_Toe', 'R_Toe'), ('L_Toe', 'R_Toe', 'L_MiddleF2', 'R_MiddleF2')      # hooves that hold him to the ground; as he comes down on the front ones the hind ones leave it
HORSE = {130: ('rear', REAR, 90), 131: ('reel_R', REEL(102), 102), 132: ('reel_L', REEL(103), 103), 140: ('skid', SKID, 90),
         151: ('start', START, 90), 152: ('charge', CHARGE, 90), 153: ('wheel_R', WHEEL(57, 102), 90), 154: ('wheel_L', WHEEL(55, 103, mirror=True), 90), 155: ('halt_L', HALT(), 90), 156: ('halt_R', HALT(mirror=True), 90), 157: ('settle_R', SETTLE(102), 102), 158: ('settle_L', SETTLE(103), 103), **{160 + i: ('lunge_%d' % off, lunge(off), 90) for i, off in enumerate(OFF)}}
PINNED = {130: [(HIND, 0, 82, True), (FOUR, 82, 999, True)], 131: [(HIND, 0, 52)], 132: [(HIND, 0, 52)], 140: [(HIND, 31, 78, True), (FOUR, 78, 999, True)], 153: [(HIND, 14, 48)], 154: [(HIND, 14, 48)], 155: [(FOUR, 30, 999, True)], 156: [(FOUR, 30, 999, True)], 157: [(FOUR, 0, 999, True)], 158: [(FOUR, 0, 999, True)], **{160 + i: [(FOUR, 0, off - 1, True), (FOUR, off + 28, 999, True)] for i, off in enumerate(OFF)}}
RUN = 0.45      # metres a tick at a gallop, full size, at our pace (1.25)
SPEED = {151: [(0, 0.54), (8, 0.35), (12, 0.45), (18, 1.2), (30, 1.1)]}      # out of a running canter: how fast he goes by tick, against the gallop: he gathers himself, and bursts past the gallop's own speed for a moment (then no hoof is down)
STEADY = {130: (0.5, (38, 78)), 140: (0.5, (33, 73))}      # he steps a metre ahead (ours: half) while he is up: half of that is enough, he is to stay beside the one he throws up
def knights(): return {**{130 + i: ('launch_%g' % a, thrust(a)) for i, a in enumerate(ANGLES)}, **{140 + i: ('thrust_%g' % a, thrust(a, True)) for i, a in enumerate(ANGLES)}, **{150 + 3 * n + i: ('pierce_%d_%g' % (off, a), pierce(a, off)) for n, off in enumerate(OFF) for i, a in enumerate(ASIDE)}, 160: ('throw', THROW)}
WEAPON = {130: ('launch', thrust(0.0)), 140: ('thrust', thrust(0.0, True)), **{150 + 3 * n: ('shoots_%d' % off, shoots(off)) for n, off in enumerate(OFF)}, 160: ('throws', THROW)}
# Ours: so many degrees his wrist is held higher, by tick: at his pierce's own slant the long lance ends 0.6 to 0.9 m under the ground, and the horse goes on with it in there
LIFTS = {150 + 3 * n + i: (x, [(0, 0), (off - 13, 0), (off - 1, 1), (off + 53, 1), (off + 73, 0), (999, 0)]) for n, off in enumerate(OFF) for i, x in enumerate((9.0, 13.0, 13.0))}

VO = 'SND_MOT_EM5500_VO_'
STOMP, SHAKE, LANDS = 'SND_MOT_EM5500_MT_FT_INANAKI', '4-8', {'rear': 81, 'skid': 77, 'reel_R': 54, 'reel_L': 54, 'charge': 47, 'wheel_R': 48, 'wheel_L': 48, 'settle_R': 7, 'settle_L': 7}      # every time he comes down out of a rearing (K: "the same behavior in all cases"; not the last steps after the skid, "as soft as its footsteps"): his stomp, and "landing, ground shakes", a small shake of the camera and nothing else; the tick at which the first front hoof is down
CRIES = {n: [('attack', 94, 24, STOMP, max(1, t - 7)), ('attack', 94, 24, SHAKE, t)] for n, t in LANDS.items()}      # { motion, at which of its frames, which sound or effect, at which of our ticks; what lasts: its last frame, and until when }. The stomp is heard 7 ticks after it is asked for and loudest after 13: with the first hoof and as his forehand gives way
DIGS = 'SND_MOT_EM5500_MT_FT_RUSHEND'
for n in ('wheel_R', 'wheel_L', 'halt_L', 'halt_R'): CRIES[n] = CRIES.get(n, []) + [('attack', 57, 35, DIGS, 3)] + [('attack', 94, 24, SHAKE, 5)] * (n[0] == 'h')      # his hooves dig in: at 35 of the boss's, which an entry further in would miss; let go, the ground shakes with it (K: "lacks a little impact")
CRIES['charge'] += [('attack', 90, 15, VO + 'INANAKI', 3)]; CRIES['rear'] += [('attack', 1, 2, VO + 'INANAKI_PRE', 4), ('attack', 90, 15, VO + 'INANAKI', 31)]; CRIES['skid'] += [('attack', 1, 2, VO + 'INANAKI_PRE', 8), ('attack', 90, 15, VO + 'INANAKI', 26)]      # he gathers himself and whinnies as he rises. VO_NEIGH of 20/0 isn't in his bank: silent (v0.91.0, v0.92.0)
STEP = 'SND_MOT_EM5500_MT_STEP_'
for n in ('halt_L', 'halt_R'): CRIES[n] += [('move', 102, 23, STEP + 'RF', 39), ('move', 102, 16, STEP + 'LF', 42)]      # his two front hooves after the skid are steps, with no cloud (K: "a second pop")
# The thrust that ends the combo: his skid sounds as that of HALT, from where it begins; the knight's louder cry (54 is his thrust at the end of the charge) for the soft one of the pierce
for off in OFF: CRIES['lunge_%d' % off] = [('attack', 57, 35, DIGS, off + 12), ('attack', 94, 24, SHAKE, off + 14), ('move', 102, 23, STEP + 'RF', off + 48), ('move', 102, 16, STEP + 'LF', off + 51)]; CRIES.update({'pierce_%d_%g' % (off, a): [('rideattack', 54, 14, 'SND_MOT_EM5501_VO_ATK_L', off - 14), ('rideattack', 21, 17, 'SND_MOT_EM5501_WHOOSH_BASIC', off - 15)] for a in ASIDE})
LEFT = ('0-111', '4-2', '4-3', '4-4', '4-7', VO + 'RUSH_TURN', STOMP, SHAKE)      # out of the boss's own tracks: the lightning from lance to ground, which leaves cracks wider than V's whole move, and the clouds as the horse goes up and comes down (K: "too much", "from the boss version's massive size"; ours: build_knightfall_effects.py); a second cry ten ticks before he neighs; what comes at a tick of ours (CRIES)
HUSHED = {n: (VO + 'JUMP', VO + 'INANAKI_BACK') for n in ('rear', 'skid')}; HUSHED.update({n: (VO + 'IDLE_02', VO + 'JUMP', DIGS) for n in ('wheel_R', 'wheel_L')}); HUSHED.update({n: (VO + 'IDLE_02', VO + 'JUMP', DIGS, '4-5') for n in ('halt_L', 'halt_R', *('lunge_%d' % off for off in OFF))}); HUSHED.update({'pierce_%d_%g' % (off, a): ('SND_MOT_EM5501_VO_ATK_S', 'SND_MOT_EM5501_WHOOSH_BASIC') for off in OFF for a in ASIDE})      # his cry as he falls and the one after it: the whinny of the rise still sounds then (2.2 s), and K has "a little too much" of his voice already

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
    T = score.play(parts(line, get))
    for p in pin or []: T = score.planted(T, bones, *p)
    return T
def when(T, i, p):                                       # the tick at which a part comes to a frame of its own motion; None if it doesn't
    at = np.flatnonzero(T['which'] == i); f = T['frames'][at]
    if p.get('path'): at = at[:int(f.argmax()) + 1]; f = f[:len(at)]; p = dict(p, a=f[0], b=max(x for _, x in p['path']))      # on the way back nothing is asked for
    def tick(x):
        if x < p['a'] - 4.0 or x > p['b']: return None
        k = int(np.searchsorted(f, x - 1e-6)); return max(1.0, float(at[min(k, len(at) - 1)]))      # at 0 nothing would hear it
    return tick
def finished(name, line, get, ids, base, pin=None, no=None):      # the motion's bytes: base: one that moves every joint
    bones = ids[base].bones; ps = parts(line, get); T = played(line, get, bones, pin); P = dict(T['P']); n = T['n']; P['root'] = score.walked(T, RUN * np.interp(np.arange(n), *np.array(SPEED[no]).T) if no in SPEED else None)
    if no in LIFTS and 'R_Hand' in P: P = score.raised(P, bones, 'R_Hand', LIFTS[no][0] * np.interp(np.arange(n), *np.array(LIFTS[no][1], float).T))
    if pin and no in STEADY: P = score.steady(T, P, ids[base].bones, *STEADY[no])
    def quiet(buf, m): struct.pack_into('<Q', buf, 0x48, 0)      # the motion it is written over had his feet's IK for its own frames
    buf = motion(dict(base=base, name='UBW_Knightfall_' + name, quiet=quiet), ids, P)
    return tracks.put(buf, tracks.joined([(p['m'], when(T, i, p), (p['a'] - 4.0, p['b']) if p['a'] is not None else (T['frames'][T['start'][i]] - 4.0, max(x for _, x in p['path']))) for i, p in enumerate(ps)] + [(get(l, i), lambda f, at={k: t, **dict([more] if more else [])}: float(at[f]) if f in at else None, (0.0, 999.0), (said,)) for l, i, k, said, t, *more in CRIES.get(name, [])], LEFT + HUSHED.get(name, ()))), n
