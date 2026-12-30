"""An arm that has to hold a hand where it is, and still be an arm: used for the swings V has from the Scudo Angelo (build_motions.py, flurry). Under armour an upper arm may turn by 260 degrees about its own length; on bare arms K saw it at once.
The players' own (kit armrange.py; every move of Vergil, Nero and Dante with a sword): upper arm -147 to 53 degrees about its length, most of it -110 to 40; wrist -165 to 90, most -100 to 45, bent up to 65.
So the elbow goes round the line from shoulder to hand, which leaves the hand and what it holds as they are, to where both joints are best within that."""
import numpy as np
from mot import qmul, qinv, qrot, slerp, world

def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def frame(x, z):                                         # rotation whose x and z are these (unit, at right angles)
    y = np.cross(z, x); m = np.stack([x, y, z], -1); t = m[..., 0, 0] + m[..., 1, 1] + m[..., 2, 2]
    q = np.stack([m[..., 2, 1] - m[..., 1, 2], m[..., 0, 2] - m[..., 2, 0], m[..., 1, 0] - m[..., 0, 1], 1 + t], -1); bad = 1 + t < 1e-3
    if bad.any():                                        # a half turn: from the longest column
        for i in np.argwhere(bad):
            i = tuple(i); r = m[i]; k = int(np.argmax(np.diag(r))); a, b = (k + 1) % 3, (k + 2) % 3; w = np.zeros(4); w[k] = 1 + r[k, k] - r[a, a] - r[b, b]; w[a] = r[a, k] + r[k, a]; w[b] = r[b, k] + r[k, b]; w[3] = r[b, a] - r[a, b]; q[i] = w
    return q / np.linalg.norm(q, axis=-1, keepdims=True)
def turn(axis, a): return np.concatenate([unit(axis) * np.sin(a / 2)[..., None], np.cos(a / 2)[..., None]], -1)
def twist(q):
    """(turn about the bone's length, bend), degrees"""
    s = np.where(q[..., 3] < 0, -1.0, 1.0); t = 2 * np.degrees(np.arctan2(q[..., 0] * s, q[..., 3] * s)); return (t + 180) % 360 - 180, 2 * np.degrees(np.arccos(np.clip(np.hypot(q[..., 3], q[..., 0]), 0, 1)))
def over(x, lo, hi): return np.maximum(x - hi, 0) ** 2 + np.maximum(lo - x, 0) ** 2

STEP = 5
def solve(P, bones, side, hand, wrist=None, still=0.6, keep=False):
    """puts hand (place, rotation in the world, per frame) at the end of the arm; wrist: weight of a comfortable wrist; still: how much the elbow minds moving; keep: it stays on the side where it is. Changes P"""
    W = world(bones, P); S = W[side + '_UpperArm'][0]; H, Hq = hand; n = len(S); sign = 1.0 if side == 'L' else -1.0
    a, b = (np.linalg.norm(P[side + k][0][0]) for k in ('_Forearm', '_Hand')); way = H - S; d = np.linalg.norm(way, axis=1); d = np.clip(d, abs(a - b) + .02, a + b - .004); u = unit(way); H = S + u * d[:, None]
    x = (a * a - b * b + d * d) / (2 * d); r = np.sqrt(np.maximum(a * a - x * x, 1e-8)); c = S + u * x[:, None]
    was = W[side + '_Forearm'][0] - c; was = was - u * (was * u).sum(1)[:, None]; short = np.linalg.norm(was, axis=1) < .01; e1 = unit(np.where(short[:, None], np.cross(u, [0, 1, 0]), was)); e2 = np.cross(u, e1)
    phi = np.radians(np.arange(-180, 180, STEP)); m = len(phi); E = c[:, None] + r[:, None, None] * (np.cos(phi)[None, :, None] * e1[:, None] + np.sin(phi)[None, :, None] * e2[:, None])
    up = unit(E - S[:, None]); fore = unit(H[:, None] - E); z = fore - up * (fore * up).sum(-1, keepdims=True); flat = np.linalg.norm(z, axis=-1) < 1e-4; z = unit(np.where(flat[..., None], np.cross(up, u[:, None]), z))
    Uq = frame(up * sign, z); beta = np.arccos(np.clip((up * fore).sum(-1), -1, 1)); Fl = np.stack([0 * beta, -sign * np.sin(beta / 2), 0 * beta, np.cos(beta / 2)], -1)
    flat = lambda q: q.reshape(-1, 4); par = np.repeat(W[side + '_Shoulder'][1][:, None], m, 1); Ul = qmul(qinv(flat(par)), flat(Uq)).reshape(n, m, 4); Fq = qmul(flat(Uq), flat(Fl)); Hl = qmul(qinv(Fq), flat(np.repeat(Hq[:, None], m, 1))).reshape(n, m, 4)
    tu, bu = twist(Ul); th, bh = twist(Hl); wrist = 1.0 if wrist is None else wrist
    cost = over(tu, -105, 38) / 40 + ((tu + 35) / 60) ** 2 * .35 + wrist * (over(th, -85, 50) / 40 + ((th + 12) / 50) ** 2 * .5 + over(bh, 0, 60) / 60)
    axis = W['Neck'][0] - W['Hip'][0]; L = np.linalg.norm(axis, axis=1)[:, None]; axis = axis / L                             # neither elbow nor forearm in the trunk or the head
    for p, w in ((E, 1.0), ((E + H[:, None]) / 2, 1.0), ((E + S[:, None]) / 2, .3)):
        v = p - W['Hip'][0][:, None]; k = np.clip((v * axis[:, None]).sum(-1), 0, L); far = np.linalg.norm(v - axis[:, None] * k[..., None], axis=-1); cost += w * (np.maximum(.21 - far, 0) / .03) ** 2
        far = np.linalg.norm(p - W['Head'][0][:, None] - np.array([0, .07, 0]), axis=-1); cost += w * (np.maximum(.17 - far, 0) / .03) ** 2
    if keep: E = c + e1 * r[:, None]
    else:
        back = np.zeros((n, m), int); best = cost[0].copy(); gap = np.abs(np.subtract.outer(np.arange(m), np.arange(m))); gap = np.minimum(gap, m - gap) * STEP; e = [e1, e2]
        for f in range(1, n):                                    # the circle turns with the hand: neighbours by where the elbow really is
            far = np.linalg.norm(E[f][:, None] - E[f - 1][None], axis=-1) * 100; dt = np.abs((tu[f][:, None] - tu[f - 1][None] + 180) % 360 - 180); step = still * (far / 6) ** 2 + still * (dt / 18) ** 2; tot = step + best[None]; back[f] = tot.argmin(1); best = tot.min(1) + cost[f]
        i = int(best.argmin()); way = np.zeros(n, int)
        for f in range(n - 1, -1, -1): way[f] = i; i = back[f, i] if f else i
        E = E[np.arange(n), way]; k = np.exp(-.5 * (np.arange(-6, 7) / 2.0) ** 2); k /= k.sum(); E = np.stack([np.convolve(np.pad(E[:, j], 6, 'edge'), k, 'valid') for j in range(3)], 1)      # steps of 5 degrees smoothed out, back onto the circle
    v = E - c; v = unit(v - u * (v * u).sum(1)[:, None]); E = c + v * r[:, None]; up = unit(E - S); fore = unit(H - E); z = fore - up * (fore * up).sum(-1, keepdims=True); z = unit(np.where(np.linalg.norm(z, axis=-1, keepdims=True) < 1e-4, np.cross(up, u), z))
    Uq = frame(up * sign, z); beta = np.arccos(np.clip((up * fore).sum(-1), -1, 1)); Fl = np.stack([0 * beta, -sign * np.sin(beta / 2), 0 * beta, np.cos(beta / 2)], -1); Fq = qmul(Uq, Fl)
    for name, q in (('_UpperArm', qmul(qinv(W[side + '_Shoulder'][1]), Uq)), ('_Forearm', Fl), ('_Hand', qmul(qinv(Fq), Hq))): P[side + name] = P[side + name][0], q
    return P
def told(P, side):
    """what the arm does, for a look at it: turn and bend of upper arm and wrist"""
    return tuple(np.round(v).astype(int) for k in ('_UpperArm', '_Hand') for v in twist(P[side + k][1]))
