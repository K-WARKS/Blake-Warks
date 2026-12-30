"""The Empusa Queen's quick steps as gaits (K, 2026-12-30: "the side dodge looks amazing as a strafe, so if we can loop that one nicely"): em0103_step_right, _left and _back (move 201, 202, 203), each closed into a loop. Used by build_ride.py.
The game's motion as it is up to `b` - `n`; from there on every joint, and the way of the root, bends off so that at `b` she is as at `a`, in pose and in speed (a cubic that adds nothing at its beginning). src/ride.lua goes from `b` to `a`.
They run on without a pause: from the frame in which she has come round to where she took off. `a` must not be near frame 0: that is her stand, and a loop that passes through it starts anew every time (K of the way back in v0.66.0, 1 to 46: "it restarts itself").
4 is her run (61, a loop of the game's) from its end to its beginning. Its sounds and its dust stay where they are: backwards her hind feet come down at 20 and 54, and they are at 21 and 59."""
import numpy as np
from build_motions import *
STEPS = [dict(id=1, base=201, name='UBW_Step_Right', a=18, b=51, n=15), dict(id=2, base=202, name='UBW_Step_Left', a=18, b=51, n=15), dict(id=3, base=203, name='UBW_Step_Back', a=8, b=38, n=14), dict(id=4, base=61, name='UBW_Run_Back', backwards=True)]
def turn(q):                                             # a rotation as axis times angle, and back
    q = np.where(q[..., 3:] < 0, -q, q); s = np.linalg.norm(q[..., :3], axis=-1, keepdims=True); return np.where(s > 1e-9, q[..., :3] / np.maximum(s, 1e-12) * 2 * np.arctan2(s, q[..., 3:]), q[..., :3] * 2)
def back(v): h = np.linalg.norm(v, axis=-1, keepdims=True); return np.concatenate([np.where(h > 1e-9, v / np.maximum(h, 1e-12) * np.sin(h / 2), v / 2), np.cos(h / 2)], -1)
def closed(ids, s):
    m = ids[s['base']]; f = np.arange(int(m.frames) + 1, dtype=float); P = {k: (t.copy(), q.copy()) for k, (t, q) in local(m, f).items()}
    if s.get('backwards'):                               # her way begins at nought; and the first 14 frames once more after the end, so that the last frame isn't where it has to be caught
        P = {k: (t[::-1] - (t[-1] if k == 'root' else 0), q[::-1]) for k, (t, q) in P.items()}
        return {k: (np.concatenate([t, t[1:15] + (t[-1] if k == 'root' else 0)]), np.concatenate([q, q[1:15]])) for k, (t, q) in P.items()}
    a, b, n = s['a'], s['b'], s['n']
    x = np.arange(n + 1)[:, None] / n; gap, pace = 3 * x ** 2 - 2 * x ** 3, (x ** 3 - x ** 2) * n; end = slice(b - n, b + 1)      # how much of the gap, how much of the difference in speed
    for k, (t, q) in P.items():
        speed = (t[a + 1] - t[a]) - (t[b + 1] - t[b]); t[end] += (0 if k == 'root' else gap * (t[a] - t[b])) + pace * speed      # the root's place may be another, its pace not
        d = lambda i, j: turn(qmul(qinv(q[i:i + 1]), q[j:j + 1])); w0, w1 = d(b, b + 1), d(a, a + 1); q[end] = qmul(q[end], back(gap * d(b, a) + pace * (w1 - w0)))
        t[b + 1:], q[b + 1:] = t[b], q[b]
    return P
def gaits(ids): return motion_list('em0103_UBW_Ride', STEPS, [motion(dict(s, quiet=lambda buf, m: None), ids, closed(ids, s)) for s in STEPS], ids[201].col[3])      # their tracks (sounds, dust) are the game's, all of them lie between `a` and `b`
