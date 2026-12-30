"""V on a demon's back as on a chariot (K, 2026-12-28): his pose from the Behemoth's ride with both feet flat on it, and without its shaking; and the way up into it. Used by build_ride.py.
1 (120 frames): his leap onto the Behemoth (4000/1000), from 84 on into the pose; 2 (98): the pose, his upper body swaying by a fifth of what it does on the Behemoth, legs still; the script plays it slowly. Feet: `deck`, a point between them, 0 high.
Their sequence tracks are the game's of those motions (his own body's colliders are in there), without the sounds of the cane grinding in the Behemoth and his line about it."""
import numpy as np
from build_motions import *
UP, LEAP, RIDE = 0.76, dict(id=1, base=1000, name='UBW_Ride_Up', frames=120, quiet=lambda b, m: quiet(b, m, MUTE[1000])), dict(id=2, base=1010, name='UBW_Ride_Stand', frames=98, quiet=lambda b, m: quiet(b, m, MUTE[1010]))
SWAY, OVER, ON = 0.2, 6, (84, 114)                       # how much of the shaking stays; frames at the end that are the first ones again; from where to where the leap goes over into the pose
FEET = {'L': (0.27, 0.26), 'R': (-0.27, -0.24)}          # his feet from the deck: to his left, ahead
MUTE = {1000: ('app.WwiseFacialTriggerTracks', 'app.PlayerSkillCameraTrack'), 1010: ('via.wwise.WwiseManualTriggerTracks', 'app.PlayerSkillCameraTrack')}      # the camera's says FOV 60, and other finishes than the Behemoth's add that to what there is (K: far too far away, dark corners)
q1 = lambda q: q / np.linalg.norm(q)
def between(a, b): a, b = q1(a), q1(b); return q1(np.array([*np.cross(a, b), 1 + a @ b]))
def one(P, k=0): return {n: (t[k:k + 1], q[k:k + 1]) for n, (t, q) in P.items()}
def rot(q, p): return qrot(np.array([q]), np.array([p], float))[0]
def m1(a, b): return qmul(np.array([a]), np.array([b]))[0]
def step(bones, P, side, foot, sole):
    """his leg so that the ankle is at foot, the knee bending as before; the foot turned to sole (in the world)"""
    P = dict(P); par = {b['name']: bones[b['parent']]['name'] if b['parent'] >= 0 else None for b in bones}; A, B, C = (side + x for x in ('_Thigh', '_Shin', '_Foot'))
    W = world(bones, P); a, b, c = (W[n][0][0] for n in (A, B, C)); l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b); d = foot - a; far = min(np.linalg.norm(d), (l1 + l2) * .995); d = q1(d)
    bend = b - a; bend = q1(bend - d * (bend @ d)); x = (l1 * l1 - l2 * l2 + far * far) / (2 * far); knee = a + d * x + bend * np.sqrt(max(l1 * l1 - x * x, 0)); goal = a + d * far
    for n, old, new in ((A, b - a, knee - a), (B, None, goal - knee)):
        W = world(bones, P); old = old if old is not None else W[C][0][0] - W[B][0][0]; w = m1(between(old, new), W[n][1][0]); P[n] = P[n][0], q1(m1(qinv(W[par[n]][1])[0], w))[None]
    W = world(bones, P); P[C] = P[C][0], q1(m1(qinv(W[par[C]][1])[0], sole))[None]; return P
def stance(ids, basic):
    """the pose, his root over the deck, and how high his root is over it"""
    m = ids[1010]; B = m.bones; P = one(local(m, np.zeros(1))); idle = next(basic[i] for i in sorted(basic) if basic[i]); I = world(B, {**P, **one(local(idle, np.zeros(1)))}); yaw = lambda q: np.arctan2(*rot(q, [0, 0, 1])[[0, 2]])
    P['root'] = P['root'][0] * 0, np.array([[0, 0, 0, 1.]]); W = world(B, P); hip = W['Hip'][0][0]
    for s in 'LR':
        i = I[s + '_Foot']; want = 0.45 if s == 'L' else -0.45; t = I[s + '_Toe'][0][0] - i[0][0]; r = want - np.arctan2(t[0], t[2]); high = i[0][0][1]; ground = min(I[x + '_Toe'][0][0][1] for x in 'LR') * 0
        P = step(B, P, s, np.array([FEET[s][0], hip[1] - UP, FEET[s][1]]), m1(np.array([0, np.sin(r / 2), 0, np.cos(r / 2)]), i[1][0])); P[s + '_Toe'] = one(local(idle, np.zeros(1)))[s + '_Toe']
    return P, high - (hip[1] - UP)
def ride(ids, basic):
    P, high = stance(ids, basic); m = ids[1010]; n = 99; f = np.arange(n, dtype=float); L = local(m, f); S = {}; end = 98 - OVER
    for k, (t, q) in L.items():
        legs = k in ('root', 'Hip') or any(x in k for x in ('Thigh', 'Shin', 'Foot', 'Toe')); a = 0.0 if legs else SWAY; t0, q0 = P[k]
        g = f / end * 98.0; g = np.where(g > 98.0, g - 98.0, g); T_, Q = local(m, g)[k]; S[k] = t0 + (T_ - T_[:1]) * a, slerp(np.repeat(q0, n, 0), qmul(np.repeat(q0, n, 0), qmul(np.repeat(qinv(Q[:1]), n, 0), Q)), np.full(n, a))
    U_ = local(ids[1000], np.arange(121.)); w = smooth((np.arange(121.) - ON[0]) / (ON[1] - ON[0])); R = {}
    for k, (t, q) in U_.items():
        i = np.maximum(np.arange(121) - 120 + 0, 0); t0, q0 = P[k]
        if k == 'root': R[k] = np.where(np.arange(121)[:, None] > 80, t[80:81], t), np.where(np.arange(121)[:, None] > 80, q[80:81], q); continue
        R[k] = t * (1 - w)[:, None] + t0 * w[:, None], slerp(q, np.repeat(q0, 121, 0), w)
    return R, S, high
def toes(bones, P):
    """the middle of his feet seen from his root, each frame"""
    Q = dict(P); n = len(P['Hip'][0]); Q['root'] = np.zeros((n, 3)), np.tile([0, 0, 0, 1.], (n, 1)); W = world(bones, Q); return np.mean([W[s + '_Foot'][0] for s in 'LR'], 0)
def quiet(buf, m, mute):
    C = clips(m)
    for no in range(m.nclip):
        p = U(buf, m.clip + 8 * no, 'Q')[0]; co = U(buf, p + 8, 'Q')[0]; H = U(buf, co + 40, '3Q')
        for ti, t in enumerate(C[no]['T']):
            if t['name'] not in mute: continue
            for i in range(t['pi'], t['pi'] + t['pc']): q = H[1] + 112 * i; struct.pack_into('<ff', buf, q + 4, -1, -1); struct.pack_into('<H', buf, q + 80, 0)
            struct.pack_into('<f', buf, H[0] + 96 * ti + 12, -1.0)
# Into a Proto Angelo (K, 2026-12-28): his finish on Vergil in the Bloody Palace (pl0300_todome 1000), in which he takes him in his arms and drives the cane through them both. The two finishes begin with the same lunge and turn: frame 42 of the one on the Angelos fits 36 of this one within 15 cm,
# and there the Angelo is on his knees. So the game's own begins, and this takes over. 3: from 36 to 212 on 98 frames, the middle, where little happens, faster; played at EMBRACE["speed"]. His root goes where the Angelo kneels: he stands 2.2 m off, Vergil stood 1.4 m off, so V goes on by STEP while he steps anyway
EMBRACE = dict(id=3, base=1010, name='UBW_Embrace', frames=98, speed=98 / 152, quiet=lambda b, m: (quiet(b, m, MUTE[1010][:1]), zoom(b, m, -20.0, 0.0)))
KNEELS = 0.75                                            # how fast the demon goes on meanwhile (TAKE.slow in src/ride.lua)
PACE, STEP, STEPS = ((0, 36), (64, 100), (105, 165), (152, 212)), 0.42, (40, 95)      # frames of time, frames of his; metres; from which to which of his
# The game's own ride on the Behemoth without its grinding and slapping (K, 2026-12-30: "a little loud and annoying"): both loops as they are, key by key, but for those tracks. Nothing cuts such a sound off once the motion has set it going: it sounds at a joint, on an object of its own, and stopTriggered only reaches the demon's or V's (v0.64.0)
SOUNDS = ('via.wwise.WwiseManualTriggerTracks', 'via.wwise.WwiseAutoTriggerDistanceTracks')
HELD, WRITHES = dict(id=4, base=1010, name='UBW_Ride_Behemoth'), dict(id=1, base=10, name='UBW_Writhe')      # V's 4000/1010; the Behemoth's 4000/10
def still(hit, ids):
    m = ids[hit['base']]; buf = bytearray(m.d[m.o:min(x.o for x in ids.values() if x and x.o > m.o)]); assert any(t['name'] in SOUNDS and t['pc'] for c in clips(m) for t in c['T']); quiet(buf, m, SOUNDS)
    buf.extend(b'\0' * (-len(buf) % 16)); struct.pack_into('<Q', buf, 0x50, len(buf)); buf.extend((hit['name'] + '\0').encode('utf-16le')); buf.extend(b'\0' * (-len(buf) % 16)); return bytes(buf)
def writhing(ids): return motion_list('em0400_UBW_Ride', [WRITHES], [still(WRITHES, ids)], ids[10].col[3])
def zoom(buf, m, a, z):                                   # the field of view that is added, from its beginning to its end. The game's finish has gone in by 20 degrees when ours takes over: at 0 there the camera jumped back (K); now it goes back slowly until V is gone
    for no, C in enumerate(clips(m)):
        p = U(buf, m.clip + 8 * no, 'Q')[0]; co = U(buf, p + 8, 'Q')[0]; H = U(buf, co + 40, '3Q')
        for t in C['T']:
            for i in range(t['pi'], t['pi'] + t['pc']):
                if t['name'] == 'app.PlayerSkillCameraTrack' and C['P'][i]['name'] == 'FOV': k = C['P'][i]['cs']; assert C['P'][i]['cm'] == 2; [struct.pack_into('<d', buf, H[2] + 40 * (k + n) + 16, x) for n, x in enumerate((a, z))]
def embrace(ids, angelo, vergil):
    a, v = angelo[1000], vergil[1000]; hip = lambda m, f: world(m.bones, local(m, np.array([float(f)])))['Hip'][0][0]; f = np.interp(np.arange(99.) / EMBRACE['speed'], *zip(*PACE)); G = local(v, f); O = local(ids[1010], np.zeros(1)); n = len(f); rep = lambda x: tuple(y.repeat(n, 0) for y in x); P = {}
    on = hip(a, 42) - hip(v, 36); w = smooth((f - STEPS[0]) / (STEPS[1] - STEPS[0]))
    for b in ids[1010].bones: k = b['name']; P[k] = tuple(np.array(y) for y in G[k]) if k in G else rep(O[k]) if k in O else rep(rest_of(b))
    P['root'] = P['root'][0] + np.array([[on[0], 0, 1.0]]) * [1, 0, 0] + np.c_[w * 0, w * 0, on[2] + STEP * w], P['root'][1]
    d = angelo[0]; g = np.minimum(42 + KNEELS * np.arange(99.) / EMBRACE['speed'], 150); him = local(d, g)['root']; back = qinv(P['root'][1]); P['Null_Offset'] = qrot(back, him[0] - P['root'][0]), qmul(back, him[1]); return P      # this joint of V's says where the demon stands: the game puts him there (VTargetConstraintAction). Without it he stood in V's own place (K, v0.52.0). V's own place stays the finish's, 1.8 m behind him: moved to him as ours began (v0.52.2), the pair jumped (K)
def rest_of(b): return np.array([b['t'][:3]]), np.array([b['q']])
def boned(ids):                                          # a list's motions without bones of their own go by the first one's
    bones = next(m.bones for m in ids.values() if m and m.bones)
    for m in ids.values():
        if m and not m.bones: m.bones = bones
    return ids
def chariot(ids, basic, angelo, vergil):
    R, S, high = ride(ids, basic); E = embrace(ids, boned(angelo), boned(vergil))
    return motion_list('pl0200_UBW_Ride', [LEAP, RIDE, EMBRACE, HELD], [motion(LEAP, ids, R), motion(RIDE, ids, S), motion(EMBRACE, ids, E), still(HELD, ids)], ids[1010].col[3]), R, S, high, E
