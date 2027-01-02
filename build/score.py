"""A move as one finished motion out of parts of others: each part runs at a pace of its own from one of its frames to another, and the blends are inside. One sample a tick (1/60 s), so that the finished motion plays at speed 1.
A part: { m: motion, a, b: from and to which of its frames, pace: number or [(from frame, pace), ..] (eased from one to the next over `soft` of its frames), blend: ticks into it, loop: length of its round, hold: ticks it stays at b, turns, goes: how much of the root's turn and way is kept, mirror: left for right, mix: (another motion, how much of it), fix: what is done to its pose first, late: { joint: ticks its blend comes after the body's } (neck and head, tail: what hangs on a body follows it; all at once is a robot), path: [(tick, frame), ..] instead of a, b and pace: which frame when, back as well as on, without a corner anywhere; drag: as late, but all along the path, own: { joint: a path of its own } }.
play(parts) gives { frames (the source's frame by tick), which (the part by tick), start (tick at which each begins), P (the pose by joint: places, rotations; `root` is left out), way (the root's own step a tick: aside, ahead; seen from where it looks), turn (radians a tick), up }"""
import numpy as np
from mot import local, slerp, qrot, qmul, qinv

def ease(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def paced(pace, soft=6.0):
    if not isinstance(pace, (list, tuple)): return lambda f: float(pace)
    def at(f):
        x = pace[0][1]
        for (k, p), (_, was) in zip(pace[1:], pace): x = was + (p - was) * float(ease((f - k + soft / 2) / soft)) if f > k - soft / 2 else x
        return x
    return at
def yaw(q): return 2 * np.arctan2(q[:, 1], q[:, 3])
def wrap(a): return (a + np.pi) % (2 * np.pi) - np.pi
def eased(keys, x):                                      # a curve through keys that never goes past one (Fritsch and Carlson's slopes), and on past the last at the speed it has there
    t, y = np.array(keys, float).T; h, d = np.diff(t), np.diff(y) / np.diff(t); m = np.r_[d[0], [0.0 if a * b <= 0 else (u + v) * 3 / ((2 * v + u) / a + (v + 2 * u) / b) for a, b, u, v in zip(d, d[1:], h, h[1:])], d[-1]]
    x = np.asarray(x, float); i = np.clip(np.searchsorted(t, x, 'right') - 1, 0, len(h) - 1); u = (x - t[i]) / h[i]; z = y[i] * (1 + 2 * u) * (1 - u) ** 2 + h[i] * m[i] * u * (1 - u) ** 2 + y[i + 1] * u * u * (3 - 2 * u) + h[i] * m[i + 1] * u * u * (u - 1); return np.where(x > t[-1], y[-1] + m[-1] * (x - t[-1]), np.where(x < t[0], y[0], z))
def run(p, more=0):                                      # its frames tick by tick until b, and `more` ticks beyond it
    if p.get('path'): n = int(round(p['path'][-1][0])); return np.clip(eased(p['path'], np.arange(n + more)), 0, p['m'].frames), n
    at, n, f, out = paced(p.get('pace', 1.0)), p['m'].frames, float(p['a']), []
    while f < p['b'] - 1e-6: out.append(f); f += at(f)
    k = len(out) + int(p.get('hold', 0)); out += [float(p['b'])] * int(p.get('hold', 0)); f = max(f, p['b']) if not p.get('hold') else float(p['b'])
    for _ in range(more): out.append(f); f += at(f) if not p.get('hold') else 0.0
    return np.array(out), k
def other(n): return {'L': 'R', 'R': 'L'}[n[0]] + n[1:] if n[:2] in ('L_', 'R_') else n
def mirrored(P): return {n: ((P[other(n)][0] * [-1, 1, 1], P[other(n)][1] * [1, -1, -1, 1]) if other(n) in P and 'Lid' not in n and 'eye' not in n else P[n]) for n in P}      # as 102 is to 103, to a hundredth of a degree
def sampled(p, f):                                       # pose, and the root's steps
    m, L = p['m'], p.get('loop'); g = np.mod(f, L) if L else np.minimum(f, m.frames); P = dict(local(m, g))
    for lag in set(p.get('drag', {}).values()): D = local(m, np.clip(eased(p['path'], np.arange(len(f)) - lag), 0, m.frames)); P.update({j: D[j] for j, k in p['drag'].items() if k == lag and j in D})
    for j, path in p.get('own', {}).items(): D = local(m, np.clip(eased(path, np.arange(len(f))), 0, m.frames)); P[j] = D[j]
    P = p['fix'](P) if 'fix' in p else P; t, q = P.pop('root'); pace = paced(p.get('pace', 1.0))
    on = np.array([pace(x) for x in f]) if not p.get('path') else np.gradient(f) if len(f) > 1 else np.ones(1); on[np.r_[False, np.diff(f) == 0]] = 0.0; h = 0.5; lo, hi = np.maximum(g - h, 0), np.minimum(g + h, m.frames); A, B = local(m, lo)['root'], local(m, hi)['root']; w = np.maximum(hi - lo, 1e-6)
    d = (B[0] - A[0]) / w[:, None] * on[:, None]; d = qrot(np.stack([0 * on, -np.sin(yaw(q) / 2), 0 * on, np.cos(yaw(q) / 2)], 1), d)
    way, turn = np.stack([d[:, 0], d[:, 2]], 1) * p.get('goes', 1.0), wrap(yaw(B[1]) - yaw(A[1])) / w * on * p.get('turns', 1.0)
    if p.get('mix'): o, w = p['mix']; Q = local(o, g); P = {j: (t * (1 - w) + Q[j][0] * w, slerp(q, Q[j][1], np.full(len(g), w))) if j in Q else (t, q) for j, (t, q) in P.items()}      # as a blend tree does it
    if p.get('mirror'): P, way, turn = mirrored(P), way * [-1, 1], -turn
    return P, way, turn, t[:, 1]
def play(parts):
    R = None; start = []; out_f, out_w = [], []
    for i, p in enumerate(parts):
        nxt = parts[i + 1].get('blend', 0) if i + 1 < len(parts) else 0; nxt += max(parts[i + 1].get('late', {}).values(), default=0) if i + 1 < len(parts) else 0; f, n = run(p, int(nxt)); P, way, turn, up = sampled(p, f); begin = len(out_f); start.append(begin); b = int(p.get('blend', 0)) if R else 0
        if R:
            Q, wy, tn, u, have = R; k = min(b, have - begin, len(f)); x = ease((np.arange(k) + 1.0) / (b + 1.0)); late = p.get('late', {}); body = x
            for j in P:
                if j not in Q: continue
                n_ = min(b + late.get(j, 0), have - begin, len(f)); k, x = (n_, ease((np.arange(n_) + 1.0 - late[j]) / (b + 1.0))) if late.get(j) else (len(body), body)
                a, c = Q[j][0][begin:begin + k], Q[j][1][begin:begin + k]; P[j][0][:k] = a * (1 - x)[:, None] + P[j][0][:k] * x[:, None]; P[j][1][:k] = slerp(c, P[j][1][:k], x)
            k, x = len(body), body; way[:k] = wy[begin:begin + k] * (1 - x)[:, None] + way[:k] * x[:, None]; turn[:k] = tn[begin:begin + k] * (1 - x) + turn[:k] * x; up[:k] = u[begin:begin + k] * (1 - x) + up[:k] * x
            J = {j: (np.concatenate([Q[j][0][:begin], P[j][0]]), np.concatenate([Q[j][1][:begin], P[j][1]])) for j in P if j in Q}
            R = (J, np.concatenate([wy[:begin], way]), np.concatenate([tn[:begin], turn]), np.concatenate([u[:begin], up]), begin + len(f))
        else: R = (P, way, turn, up, len(f))
        out_f += list(f[:n]); out_w += [i] * n
    n = len(out_f); J, way, turn, up, _ = R
    return dict(n=n, frames=np.array(out_f), which=np.array(out_w), start=start, P={j: (t[:n], q[:n]) for j, (t, q) in J.items()}, way=way[:n], turn=turn[:n], up=up[:n])
def walked(T, speed=None, turned=None):                  # the root in the world: out of its own steps, or `speed`: metres a tick by tick, straight ahead; turned: radians added by tick
    n = T['n']; a = np.cumsum(np.r_[0.0, T['turn'][:-1]]) + (0.0 if turned is None else turned); d = T['way'] if speed is None else np.stack([0 * speed, speed], 1)
    dx = d[:, 0] * np.cos(a) + d[:, 1] * np.sin(a); dz = -d[:, 0] * np.sin(a) + d[:, 1] * np.cos(a); t = np.stack([np.cumsum(np.r_[0.0, dx[:-1]]), T['up'], np.cumsum(np.r_[0.0, dz[:-1]])], 1)
    return t, np.stack([0 * a, np.sin(a / 2), 0 * a, np.cos(a / 2)], 1)
def planted(T, bones, feet, a=0, b=None, steps=False):   # its way anew, so that the middle of these feet stands still on the ground from tick a to b (for a motion that doesn't turn); in and out of it within 4 ticks. steps: the one of them that is down; held by the middle a horse that steps sways by half of each step, and the hoof that stands slides as far
    from mot import world
    n = T['n']; b = n if b is None else min(b, n); rest = lambda x: (np.tile(x['t'], (n, 1)), np.tile(x['q'], (n, 1))); P = {x['name']: T['P'].get(x['name'], rest(x)) for x in bones}; P['root'] = (np.stack([0 * T['up'], T['up'], 0 * T['up']], 1), np.tile([0, 0, 0, 1.], (n, 1)))
    W = world(bones, P); at = np.stack([W[f][0] for f in feet]); g = np.ones(at.shape[:2])
    if steps: h = at[:, :, 1] - np.percentile(at[:, :, 1], 10, axis=1)[:, None]; g = np.clip(1.0 - np.maximum(h - np.minimum(h.min(0), 0.1), 0) / 0.08, 0.0, 1.0) + 1e-3; g = np.stack([np.convolve(np.pad(x, 2, 'edge'), np.ones(5) / 5, 'valid') for x in g])      # in the game's units, twice ours: it is down within 4 cm of its lowest
    d = np.r_[-((at[:, 1:, [0, 2]] - at[:, :-1, [0, 2]]) * g[:, 1:, None]).sum(0) / g[:, 1:].sum(0)[:, None], [[0, 0]]]; k = np.arange(n); w = np.clip(np.minimum(k - a + 1, b - k) / 4.0, 0, 1)[:, None]; T['way'] = T['way'] * (1 - w) + d * w; return T
def steady(T, P, bones, back=0.0, over=(0, 1), wide=6.0):        # P with its root on an even way: where he goes (the game's camera goes with the root) without what his body does above it, which the hip is given instead. back: metres taken off the whole way between two ticks, for the hooves too little to see
    n = T['n']; t, q = (x.copy() for x in P['root']); k = np.arange(n); x = np.clip((k - over[0]) / (over[1] - over[0]), 0, 1); t[:, 2] -= back * x * x * (3 - 2 * x); r = int(3 * wide); g = np.exp(-0.5 * (np.arange(-r, r + 1) / wide) ** 2); g /= g.sum()
    w = np.clip(np.minimum(k, n - 1 - k) / 10.0, 0, 1)[:, None]; even = np.stack([np.convolve(np.pad(t[:, i], r, 'edge'), g, 'valid') for i in (0, 2)], 1) * w + t[:, [0, 2]] * (1 - w); d = np.stack([t[:, 0] - even[:, 0], 0 * k, t[:, 2] - even[:, 1]], 1)
    hip = next(b for b in bones if b['name'] == 'Hip'); ht, hq = P.get('Hip', (np.tile(hip['t'], (n, 1)), np.tile(hip['q'], (n, 1)))); assert bones[hip['parent']]['name'] == 'root'; t[:, [0, 2]] = even
    return {**P, 'root': (t, q), 'Hip': (ht + qrot(q * [-1, -1, -1, 1], d), hq)}
def raised(P, bones, joint, angle):                       # P with what hangs on this joint and points along its Z (a weapon) tipped up by so many degrees, by tick; as seen from the root, which sits upright
    from mot import world
    n = len(angle); rest = lambda x: (np.tile(x['t'], (n, 1)), np.tile(x['q'], (n, 1))); Q = {x['name']: P.get(x['name'], rest(x)) for x in bones}; Q['root'] = (np.zeros((n, 3)), np.tile([0, 0, 0, 1.], (n, 1))); W = world(bones, Q); up = bones[next(x for x in bones if x['name'] == joint)['parent']]['name']
    d = qrot(W[joint][1], np.tile([0, 0, 1.], (n, 1))); ax = np.cross(d, [0, 1.0, 0]); ax /= np.linalg.norm(ax, axis=1)[:, None]; h = np.radians(angle) / 2; turn = np.concatenate([ax * np.sin(h)[:, None], np.cos(h)[:, None]], 1)
    return {**P, joint: (Q[joint][0], qmul(qinv(W[up][1]), qmul(turn, W[joint][1])))}
