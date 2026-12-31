"""What still moves in a pose that is held. A fighter of the game never stands still after a blow (K, 2026-12-31: V "feels like an anime character", "too dead and static"). Measured on Nero's Red Queen (kit nerohold.py):
from 6 to 12 frames after the blow his hips still go 13 to 20 cm and his trunk turns by 18 to 29 degrees; then, until he gets up at about 36, he sinks and sways on at 20 to 60 cm/s, trunk, head and the free arm with him; he is at rest after 85 to 110.
Two layers over the pose, then: V's own momentum, which runs out (so it goes the way of his blow and never back), and from there how Nero settles after the blow of his that ends most like it (kit neromatch.py), as turns of the same joints. The feet stay where they are."""
import numpy as np
import arms
from mot import qmul, qinv, qrot, slerp, world, local
from arms import unit

OWN = {'Waist': .8, 'Chest': .8, 'Neck': .5, 'Head': .5, 'L_Shoulder': .6, 'L_UpperArm': .8, 'L_Forearm': .5, 'R_Shoulder': .6, 'R_UpperArm': .7, 'R_Forearm': .5}       # how much of a joint's own turn goes on
MOST = {'Waist': 7, 'Chest': 8, 'Neck': 5, 'Head': 6, 'L_Shoulder': 5, 'L_UpperArm': 14, 'L_Forearm': 8, 'R_Shoulder': 5, 'R_UpperArm': 14, 'R_Forearm': 12}               # degrees, at most
HIS = {'Hip': .8, 'Waist': .8, 'Chest': .8, 'Neck': .7, 'Head': .7, 'L_Shoulder': .6, 'L_UpperArm': .5, 'L_Forearm': .4, 'L_Hand': .4, 'R_Shoulder': .7, 'R_UpperArm': .5, 'R_Forearm': .5, 'R_Hand': .3}      # how much of Nero's
RUN = 5.0                                                # frames in which the momentum runs out
def vec(q): q = q * np.where(q[..., 3:4] < 0, -1, 1); s = np.linalg.norm(q[..., :3], axis=-1, keepdims=True); return q[..., :3] / np.maximum(s, 1e-9) * 2 * np.arctan2(s, q[..., 3:4])
def quat(v): a = np.linalg.norm(v, axis=-1, keepdims=True); return np.concatenate([v / np.maximum(a, 1e-9) * np.sin(a / 2), np.cos(a / 2)], -1)
def ease(x): x = np.clip(x, 0, 1); return x * x * x * (x * (6 * x - 15) + 10)

def layers(P, bones, hit, nids):
    """turns of the joints and the way of the hips by t frames after the pose is reached: function of t. hit['settle']: the frame in which the pose is reached, Nero's motion, its frame after the blow from which he settles, for how many frames, before he gets up; degrees by which the sword pulls his trunk on"""
    e, src, k0, SWAY, pull = hit['settle']; N = local(nids[src], np.arange(k0, k0 + SWAY + 13.)); W = world(nids[src].bones, N); hip = W['Hip'][0] - W['root'][0] * [1, 0, 1]; hq = W['Hip'][1]
    a, b = e - 5, e - 2; V = {j: vec(qmul(qinv(P[j][1][a:a + 1]), P[j][1][b:b + 1]))[0] / 3 for j in OWN}; U = world(bones, {k: (t[a:b + 1], q[a:b + 1]) for k, (t, q) in P.items()}); vh = (U['Hip'][0][3] - U['Hip'][0][0]) / 3 - (U['root'][0][3] - U['root'][0][0]) / 3 * [1, 0, 1]      # as fast as he was in the blow
    z = qrot(world(bones, P)['L_WeaponHand'][1][e - 6:e], np.tile([0, 0, 1.], (6, 1))); axis = unit(np.cross(z[:-1], z[1:]).sum(0)); here = world(bones, {k: (t[e:e + 1], q[e:e + 1]) for k, (t, q) in P.items()})      # the sword pulls his trunk along, round the axis it swings about
    DRAG = {j: qrot(qinv(here[j][1]), axis[None])[0] * np.radians(pull) * k for j, k in (('Waist', .4), ('Chest', .4), ('Neck', .1), ('Head', .1))}
    def at(t):
        t = np.asarray(t, float); run = (RUN * (1 - np.exp(-np.maximum(t, 0) / RUN)))[:, None]; u = np.clip(t, 0, None); u = np.where(u < SWAY, u, SWAY + 8 * (1 - np.exp((SWAY - u) / 8))); i = np.minimum(u.astype(int), len(hip) - 2); w = (u - i)[:, None]; soft = ease(t / 8)[:, None]; T = {}
        for j in set(OWN) | set(HIS):
            v = np.zeros((len(t), 3))
            if j in OWN: m = V[j] * RUN * OWN[j]; a = np.degrees(np.linalg.norm(m)); v = v + run / RUN * (m * min(1, MOST[j] / max(a, 1e-6)) + DRAG.get(j, 0))
            if j in HIS and j != 'Hip': d = vec(qmul(qinv(np.repeat(N[j][1][:1], len(N[j][1]), 0)), N[j][1])); v = v + soft * HIS[j] * (d[i] * (1 - w) + d[i + 1] * w)
            T[j] = v
        d = vec(qmul(hq, qinv(np.repeat(hq[:1], len(hq), 0)))); T['Hip'] = soft * HIS['Hip'] * (d[i] * (1 - w) + d[i + 1] * w); far = hip - hip[:1]; m = vh * RUN; m = m * min(1, .07 / max(np.linalg.norm(m), 1e-6)); T['way'] = soft * HIS['Hip'] * (far[i] * (1 - w) + far[i + 1] * w) + run / RUN * m
        return T
    return at

def legs(P, bones, feet):
    """thigh and shin so that the feet are where they were; the knee stays on its side"""
    W = world(bones, P)
    for s in 'LR':
        T, K = W[s + '_Thigh'], W[s + '_Shin']; F = W[s + '_Foot'][0]; goal, gq = feet[s]; a = np.linalg.norm(K[0] - T[0], axis=1); b = np.linalg.norm(F - K[0], axis=1); u = goal - T[0]; d = np.linalg.norm(u, axis=1); d2 = np.minimum(d, (a + b) * .9985); u = unit(u); goal = T[0] + u * d2[:, None]
        x = (a * a - b * b + d2 * d2) / (2 * d2); r = np.sqrt(np.maximum(a * a - x * x, 0)); k = K[0] - T[0]; k = unit(k - u * (k * u).sum(1)[:, None]); knee = T[0] + u * x[:, None] + k * r[:, None]
        def onto(p, q): c = np.cross(p, q); w = 1 + (p * q).sum(1); q4 = np.concatenate([c, w[:, None]], 1); return q4 / np.linalg.norm(q4, axis=1)[:, None]
        th = qmul(onto(unit(K[0] - T[0]), unit(knee - T[0])), T[1]); sh = qmul(onto(unit(F - K[0]), unit(goal - knee)), K[1]); up = W[bones[next(z['parent'] for z in bones if z['name'] == s + '_Thigh')]['name']][1]
        P[s + '_Thigh'] = P[s + '_Thigh'][0], qmul(qinv(up), th); P[s + '_Shin'] = P[s + '_Shin'][0], qmul(qinv(th), sh); P[s + '_Foot'] = P[s + '_Foot'][0], qmul(qinv(sh), gq)
    return P
def lean(P, bones, T, much):
    """lays the turns T (per frame) over P, as much as `much` says"""
    W = world(bones, P); feet = {s: (W[s + '_Foot'][0].copy(), W[s + '_Foot'][1].copy()) for s in 'LR'}; m = much[:, None]; on = np.flatnonzero(much > 1e-4)
    if not len(on): return P
    was = {s: np.linalg.norm(feet[s][0] - W[s + '_Thigh'][0], axis=1) for s in 'LR'}
    for j, v in T.items():
        if j == 'way': continue
        t, q = P[j]
        if j == 'Hip': par = W[bones[next(z['parent'] for z in bones if z['name'] == 'Hip')]['name']]; t = t + qrot(qinv(par[1]), T['way'] * m); q = qmul(qinv(par[1]), qmul(quat(v * m), W['Hip'][1])); P[j] = t, q
        else: P[j] = t, qmul(q, quat(v * m))
    for _ in range(3):                                   # up only as far as his legs reach: V ends his second blow standing tall, and Nero's rise took him off the ground
        U = world(bones, P); low = np.zeros(len(much))
        for s in 'LR': a = np.linalg.norm(U[s + '_Shin'][0] - U[s + '_Thigh'][0], axis=1) + np.linalg.norm(U[s + '_Foot'][0] - U[s + '_Shin'][0], axis=1); far = np.maximum(a * .985, np.minimum(was[s], a * .9985)); v = U[s + '_Thigh'][0] - feet[s][0]; flat = np.hypot(v[:, 0], v[:, 2]); low = np.maximum(low, v[:, 1] - np.sqrt(np.maximum(far ** 2 - flat ** 2, 0)))
        if low.max() < .001: break
        k = np.exp(-.5 * (np.arange(-6, 7) / 2.0) ** 2); soft = np.convolve(np.pad(low, 6, 'edge'), k / k.sum(), 'valid'); par = W[bones[next(z['parent'] for z in bones if z['name'] == 'Hip')]['name']]; t, q = P['Hip']; P['Hip'] = t - qrot(qinv(par[1]), np.outer(np.maximum(soft, low) * np.minimum(much / .05, 1), [0, 1, 0])), q
    L = {k: (t.copy(), q.copy()) for k, (t, q) in P.items()}; legs(L, bones, feet)
    for s in 'LR':
        for k in ('_Thigh', '_Shin', '_Foot'): q = P[s + k][1].copy(); q[on] = L[s + k][1][on]; P[s + k] = P[s + k][0], q
    return P
