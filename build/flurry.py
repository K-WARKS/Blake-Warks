"""The Scudo Angelo's four swings as V's, in one piece (K, 2026-12-30: transitions, the arm in its socket, the blade out of his hand and at weak angles, the cane between his fingers). Used by build_motions.py, which cuts it into Combo A's four motions.
One take: em0600_attack 105 to 46, 106 to 34, 107 to 31, 108; the game blends over the seams (the sword's wrist jumps by up to 75 degrees there), and so do we. Its frames are numbered through: AT says where each begins.
The body is his, brought down to V's size. The arms are V's: the hand is where his is, the elbow where arms.py wants it, the grip Vergil's (6 cm from the wrist; the Scudo's 12 left the blade floating beside V's hand)."""
import numpy as np
import arms
from mot import qmul, qinv, qrot, slerp, world, local

PARTS = ((105, 46), (106, 34), (107, 31), (108, 96)); AT = (0, 46, 80, 111); SEAM = 4
AFTER = {107: 10}                                        # there the blade rolls by 130 degrees about its own length: all the way into the wind-up, not in three frames
def ease(x): x = np.clip(x, 0, 1); return x * x * x * (x * (6 * x - 15) + 10)

def take(BM, ids, gids, sids):
    P = None; bones = ids[5000].bones
    for (src, last), at in zip(PARTS, AT):
        n = last + SEAM + 1; Q = BM.swing(dict(src=src, start=0, back=BM.NEVER, last=n - 1, slow=64 if src == 108 else last), ids, sids, BM.SCUDO_SCALE); Q = BM.planted(Q, ids, np.minimum(np.arange(float(n)), sids[src].frames), sids[src])
        if P is None: P = Q; continue
        end = len(P['Hip'][0]) - 1; new = {}                 # P goes on for SEAM frames after `at`; Q stands still for as long before its own first one
        g = np.arange(at + n); a = np.minimum(g, end); b = np.clip(g - at, 0, n - 1); w = ease((g - (at - SEAM)) / (SEAM + AFTER.get(src, SEAM)))
        for k in P: new[k] = BM.mix((P[k][0][a], P[k][1][a]), (Q[k][0][b], Q[k][1][b]), w)
        step = lambda z: np.diff(z, axis=0, prepend=z[:1]); new['root'] = np.cumsum(step(P['root'][0][a]) * (1 - w)[:, None] + step(Q['root'][0][b]) * w[:, None], axis=0), np.tile([0., 0, 0, 1], (len(g), 1)); P = new
    n = len(P['Hip'][0]); W = world(bones, P); rep = lambda x: tuple(v.repeat(n, 0) for v in x)
    grip = rep(BM.flip(tuple(v[14:15] for v in local(gids[100], np.arange(15.))['R_WeaponHand'])))      # Vergil's, as he strikes
    arms.solve(P, bones, 'L', (W['L_Hand'][0], W['L_Hand'][1])); P['L_WeaponHand'] = grip; through(P, bones)
    calm = ids[0]; rest = rep(local(calm, np.zeros(1))['R_Hand']); W = world(bones, P); own = slerp(rest[1], P['R_Hand'][1], np.full(n, .35)); Hq = qmul(W['R_Forearm'][1], own); arms.solve(P, bones, 'R', (W['R_Hand'][0], Hq), wrist=.6)      # the shield turned his wrist; the cane doesn't
    cane(P, bones, np.full(n, float(ICE)))
    return P

# Through to the end: where a blow is over, the Scudo's blade still stands 40 to 50 degrees off his forearm; Vergil's, Nero's and Dante's 5 to 25 (kit grips.py). To close that angle goes on with the blow, each time (along). from, there, until, gone (frames of the take), degrees left; the wrist does 0.6 of it, the grip the rest
THROUGH = ((25, 33, 38, 53, 14), (66, 73, 78, 88, 10), (94, 100, 104, 112, 10), (156, 163, 166, 176, 12))
def through(P, bones, still=0.6):
    W = world(bones, P); n = len(P['Hip'][0]); g = np.arange(float(n)); f = arms.unit(W['L_Hand'][0] - W['L_Forearm'][0]); b = qrot(W['L_WeaponHand'][1], np.tile([0, 0, 1.], (n, 1))); ax = arms.unit(np.cross(b, f)); now = np.arccos(np.clip((b * f).sum(1), -1, 1)); more = np.zeros(n)
    for a, c, d, e, left in THROUGH: w = ease((g - a) / (c - a)) * (1 - ease((g - d) / (e - d))); more = np.maximum(more, w * np.maximum(now - np.radians(left), 0))
    hand = qmul(arms.turn(ax, more * .6), W['L_Hand'][1]); blade = qmul(arms.turn(ax, more), W['L_WeaponHand'][1]); place = P['L_WeaponHand'][0]
    arms.solve(P, bones, 'L', (W['L_Hand'][0], hand), still=still); P['L_WeaponHand'] = place, qmul(qinv(hand), blade)

def along(P, bones):
    """angle between forearm and blade; how fast the blade goes through; whether turning it into the forearm's line would go on with the blow (+) or back (-)"""
    W = world(bones, P); z = lambda j: qrot(W[j][1], np.tile([0, 0, 1.], (len(W[j][1]), 1))); f = arms.unit(W['L_Hand'][0] - W['L_Forearm'][0]); b = z('L_WeaponHand'); c = np.cross(b, f); v = np.gradient(b, axis=0); going = np.cross(b, v)
    return np.degrees(np.arccos(np.clip((b * f).sum(1), -1, 1))), np.degrees(np.linalg.norm(v, axis=1)), (arms.unit(c) * arms.unit(going)).sum(1)

# The cane. In V's own grip (cut) the shaft comes out under his little finger, the head over his thumb: held like an icepick. In his idle it leans back along the forearm. The other way round it is a sword's grip. Between them it spins round the finger it hangs on: in the plane of
# the fist and the forearm, forward over the knuckles. psi: 0 straight out under the little finger, 90 forward over the knuckles, 180 straight up over the thumb, 270 back along the arm.
ICE = -28
HOLD = np.array([-.088, -.015, .025]); HEAD = .19         # where the fist is, from the wrist; the cane's place in it, from its head
def cane(P, bones, psi):
    """puts the cane into his right hand at these angles (degrees, per frame)"""
    a = np.radians(psi); d = np.stack([-np.sin(a), 0 * a - .12, -np.cos(a)], 1); d = arms.unit(d); side = np.tile([0., 1, 0], (len(a), 1)); y = arms.unit(side - d * (side * d).sum(1)[:, None]); q = arms.frame(np.cross(y, d), d)
    past = np.clip(-np.sin(a), 0, 1)[:, None]; P['R_WeaponHand'] = HOLD - np.array([0, .035, 0]) * past - d * HEAD, q      # over the forearm it passes on the palm's side

def keyed(keys, f):
    """from key to key, setting out and arriving softly"""
    t, v = zip(*keys); i = np.clip(np.searchsorted(t, f, 'right') - 1, 0, len(t) - 2); t, v = np.array(t, float), np.array(v, float); u = np.clip((f - t[i]) / (t[i + 1] - t[i]), 0, 1); return v[i] + (v[i + 1] - v[i]) * u * u * (3 - 2 * u)

UP = np.array([-.10, .42, -.20])                         # in the chest's space, for the hand's way over the head
def clear(P, ids, BM, near=.135):
    """the blade gives way to his head: where it comes closer than this to the middle of the skull, the hand goes that much farther off, softly. Not once it lies on his back"""
    bones = ids[5000].bones; n = len(P['Hip'][0]); z = np.linspace(-.1, 1.25, 60)
    for _ in range(4):
        W = world(bones, P); at, q = W['L_WeaponHand']; on = BM.mul(W['Chest'], tuple(x.repeat(n, 0) for x in BM.BACK)); off = np.clip((np.linalg.norm(on[0] - at, axis=1) - .02) / .1, 0, 1); line = at[:, None] + qrot(q, np.tile([0, 0, 1.], (n, 1)))[:, None] * z[None, :, None]; d = line - (W['Head'][0] + [0, .09, 0])[:, None]; far = np.linalg.norm(d, axis=-1); i = far.argmin(1); v = d[np.arange(n), i]; short = np.maximum(near - far.min(1), 0) * off
        if short.max() < .004: break
        push = arms.unit(v) * short[:, None]; k = np.exp(-.5 * (np.arange(-9, 10) / 2.5) ** 2); push = np.stack([np.convolve(np.pad(push[:, j], 9), k / k.sum(), 'valid') for j in range(3)], 1) * 1.6
        moved = np.linalg.norm(push, axis=1) > 1e-4; runs = np.flatnonzero(moved); a, b = runs[0], runs[-1] + 1; part = {x: (t[a:b], r[a:b]) for x, (t, r) in P.items()}; arms.solve(part, bones, 'L', (W['L_Hand'][0][a:b] + push[a:b], W['L_Hand'][1][a:b]), keep=True)
        for x in ('L_UpperArm', 'L_Forearm', 'L_Hand'): r = P[x][1].copy(); r[a:b] = np.where(moved[a:b, None], part[x][1], r[a:b]); P[x] = P[x][0], r
    return P
LEAVES = 25                                              # the frame of the cane's second hit in which the first swing begins (the script's `go`)
def finished(P, ids, hit, before, BM):
    """our frames now: the first swing comes out of the cane's second hit, and the cane goes round in his hand"""
    bones = ids[5000].bones; n = len(P['Hip'][0]); f = np.arange(float(n)); start = None
    if 'out' in hit:
        to = hit['out']; B = before(); i = np.minimum(LEAVES + f, len(B['Hip'][0]) - 1).astype(int); B = {k: (t[i], q[i]) for k, (t, q) in B.items()}; s = ease(f / to)
        inside = lambda Q: (lambda W: BM.mul(BM.inv(W['Chest']), W['L_Hand']))(world(bones, Q)); a, b = inside(B), inside(P); sword = {k: P[k] for k in P if k[:2] == 'L_' and any(x in k for x in BM.ARM)}; step = lambda z: np.diff(z, axis=0, prepend=z[:1])
        way = np.cumsum(step(P['root'][0]) * s[:, None] + step(B['root'][0]) * (1 - s)[:, None], axis=0); P = {k: BM.mix(B[k], P[k], s) for k in P}; P['root'] = way, P['root'][1]
        W = world(bones, P); low = np.minimum(W['L_Toe'][0][:, 1], W['R_Toe'][0][:, 1]); P['Hip'] = P['Hip'][0] - np.outer(np.maximum(low - .03, 0) + np.minimum(low - .02, 0), [0, 1, 0]), P['Hip'][1]
        # the blade comes off his back upwards, along itself, and over his head: Vergil's way (Combo B). By the shortest way the hilt went through V's head (K)
        up = (a[0] + b[0]) / 2 + UP; u = s[:, None]; place = (1 - u) ** 2 * a[0] + 2 * u * (1 - u) * up + u * u * b[0]; hand = BM.mul(world(bones, P)['Chest'], (place, slerp(a[1], b[1], s))); m = to + 1
        short = {k: (t[:m], q[:m]) for k, (t, q) in P.items()}; arms.solve(short, bones, 'L', (hand[0][:m], hand[1][:m]), still=.3); e = np.minimum(ease(f[:m] / 3), 1 - ease((f[:m] - to + 3) / 3)); first = ease(f[:m] / 3); last = ease((f[:m] - to + 3) / 3)
        for k in ('L_UpperArm', 'L_Forearm', 'L_Hand', 'L_Shoulder'): x = BM.mix((B[k][0][:m], B[k][1][:m]), short[k], first); P[k] = P[k][0], np.concatenate([slerp(x[1], sword[k][1][:m], last), sword[k][1][m:]])
        g = ease((f - 1) / 4); P['L_WeaponHand'] = BM.mix(B['L_WeaponHand'], sword['L_WeaponHand'], g); start = B['R_WeaponHand']
    clear(P, ids, BM); rest = P['R_WeaponHand']; psi = keyed(hit['cane'], f) if 'cane' in hit else np.full(n, float(ICE))
    cane(P, bones, psi); a, b = hit['home']; P['R_WeaponHand'] = BM.mix(P['R_WeaponHand'], rest, ease((f - a) / (b - a)))
    if start is not None: P['R_WeaponHand'] = BM.mix(start, P['R_WeaponHand'], ease(f / 8))
    loose = np.clip(np.abs(np.gradient(psi)) / 30, 0, 1) * .5                                # while it spins it hangs on one finger, the others let it through
    for k in P:
        if k[:2] == 'R_' and any(x in k for x in ('Middle', 'Ring', 'Pinky', 'Thumb')): P[k] = P[k][0], slerp(P[k][1], np.tile([0., 0, 0, 1], (n, 1)), loose)
    return P
