"""Mirage Edge behind V in the pictures of the character select (ui2100_30 to 34): the game's own mesh, on his back as in play, as seen in each picture.
usage: python3 blade_art.py <kit folder> <folder with the pictures as .png> <out folder> [strength ...]      needs outcs.tar and outmm.tar in the kit (sh/), out56.tar for the shoulders
A picture: where his shoulders are (pixels), which way his chest looks (degrees, + to the right of the picture), pixels to the metre: he is 818 pixels tall in 30, and 1.92 m on the title screen (his head's joint at 1.72, his hair 0.2 over it)"""
import os, struct, sys, numpy as np
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'), os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'model')]
from mot import *; from PIL import Image, ImageFilter
import cv2
ART = {30: ((444, 242), (605, 284), -18, 426), 31: ((452, 270), (585, 305), 25, 426), 32: ((468, 319), (580, 334), -15, 410), 33: ((468, 319), (580, 334), -15, 410), 34: ((413, 242), (616, 284), -12, 448)}
BACK = np.array([.145, .229, -.125]), np.array([-.096, -.731, .67, .088])      # its place on the joint Chest (src/mirage_edge.lua), x y z w
LOW, HIGH = np.array([.133, .036, .514]), np.array([.42, .3, 1.])              # the glow in V's violet (LOOKS)
GOLD = np.array([.30, .17, .03]), np.array([1., .78, .34])                     # 34, the EX colour, is all gold
S = 3                                                                          # drawn so many times larger

def blade(path):
    """the mesh with normals and texture coordinates (body.py's reader leaves them out)"""
    d = open(path, 'rb').read(); q = struct.unpack_from('<14Q', d, 24); lt = struct.unpack_from('<Q', d, q[0] + 64)[0]; lo = struct.unpack_from('<Q', d, lt)[0]; ng = struct.unpack_from('<I', d, lo)[0]; gt = struct.unpack_from('<Q', d, lo + 8)[0]
    b = q[7]; eo, vo, io = struct.unpack_from('<3Q', d, b); ne = struct.unpack_from('<H', d, b + 32)[0]; el = {}
    for k in range(ne): t, s, o = struct.unpack_from('<HHI', d, eo + 8 * k); el.setdefault(t, (s, o))
    nv = (el[1][1] - el[0][1]) // 12; pos = np.frombuffer(d, '<f4', nv * 3, vo + el[0][1]).reshape(-1, 3); nrm = np.frombuffer(d, 'i1', nv * 8, vo + el[1][1]).reshape(-1, 8)[:, :3] / 127.; uv = np.frombuffer(d, '<f2', nv * 2, vo + el[2][1]).reshape(-1, 2).astype(float); tris = []
    for g in range(ng):
        go = struct.unpack_from('<Q', d, gt + 8 * g)[0]
        for k in range(d[go + 1]): _m, c, i, v = struct.unpack_from('<4I', d, go + 16 + 16 * k); tris.append(np.frombuffer(d, '<u2', c, io + 2 * i).astype(int).reshape(-1, 3) + v)
    return pos, nrm, uv, np.concatenate(tris)
def turn(q): x, y, z, w = q; return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
def place(kit, P, N, R_, L_, yaw, scale):
    """his chest from the pose of the main menu, turned to look the picture's way and tilted until the shoulders lie as they do there -> pixels, depth, normals as seen"""
    ids = motlist(kit + '/sh/outmm/natives/x64/event/mission63/m63_100c/motionlist/m63_100c_pl0200_ev01.motlist.85')[2]; W = world(ids[1].bones, local(ids[1], np.zeros(1))); at = lambda n: W[n][0][0]
    C = turn(W['Chest'][1][0]); A = C @ turn(BACK[1]); v = P @ A.T + C @ BACK[0] + at('Chest'); n = N @ A.T; l, r = at('L_UpperArm'), at('R_UpperArm'); mid = (l + r) / 2; ahead = np.cross(l - r, [0, 1, 0]); a = np.radians(yaw) - np.arctan2(ahead[0], ahead[2])
    Y = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); s = Y @ (l - r); t = np.arctan2(-(L_[1] - R_[1]), L_[0] - R_[0]) - np.arctan2(s[1], s[0]); Z = np.array([[np.cos(t), -np.sin(t), 0], [np.sin(t), np.cos(t), 0], [0, 0, 1]]) @ Y
    v = (v - mid) @ Z.T; n = n @ Z.T; c = (np.array(R_) + L_) / 2; return np.c_[c[0] + v[:, 0] * scale, c[1] - v[:, 1] * scale, v[:, 2]], n
def raster(p, n, uv, tri, size):
    """nearest surface: normal, texture coordinate, covered"""
    H = size * S; z = np.full((H, H), -1e9, np.float32); out = np.zeros((H, H, 5), np.float32); hit = np.zeros((H, H), bool); at = np.c_[n, uv].astype(np.float32); q = p.copy(); q[:, :2] *= S
    for t in tri:
        a, b, c = q[t]; x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)[:2]).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)[:2]).astype(int) + 1; x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, H), min(y1, H)
        if x1 <= x0 or y1 <= y0: continue
        e = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(e) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5); v = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / e; w = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / e; u = 1 - v - w
        d = u * a[2] + v * b[2] + w * c[2]; sub = z[y0:y1, x0:x1]; m = (u >= 0) & (v >= 0) & (w >= 0) & (d > sub); sub[m] = d[m]; hit[y0:y1, x0:x1][m] = True; out[y0:y1, x0:x1][m] = (u[..., None] * at[t[0]] + v[..., None] * at[t[1]] + w[..., None] * at[t[2]])[m]
    return out, hit
def tap(tex, uv): h, w = tex.shape[:2]; return cv2.remap(tex, (np.mod(uv[..., 0], 1) * (w - 1)).astype(np.float32), (np.mod(uv[..., 1], 1) * (h - 1)).astype(np.float32), cv2.INTER_LINEAR)
def lit(o, hit, lines, noise, colours, strength):
    """glass that glows: brighter at the edges, along the engraving and where the smoke in it is -> light (added), cover"""
    n = o[..., :3] / np.maximum(np.linalg.norm(o[..., :3], axis=2, keepdims=True), 1e-6); rim = (1 - np.abs(n[..., 2])) ** 1.6; uv = o[..., 3:].copy(); g = np.clip(tap(lines, uv) * 2.2, 0, 1); k = tap(noise, uv * .6)
    t = np.clip(.16 + .75 * rim + .8 * g + .5 * (k - .4), 0, 1) * hit; low, high = colours; col = low * (1 - t[..., None]) + high * t[..., None] + np.maximum(t - .8, 0)[..., None] * 1.6
    small = lambda a: cv2.resize(a.astype(np.float32), None, fx=1 / S, fy=1 / S, interpolation=cv2.INTER_AREA); light = small(col * (.35 + 1.1 * t[..., None]) * hit[..., None]) * strength; cover = small(hit * (.45 + .5 * t)); return light, cover
def glow(light): return .55 * cv2.GaussianBlur(light, (0, 0), 5) + .5 * cv2.GaussianBlur(light, (0, 0), 16) + .35 * cv2.GaussianBlur(light, (0, 0), 38)
def layer(light, cover):
    """the blade alone as a picture with an alpha, its halo too"""
    c = np.clip(light + glow(light), 0, None); c = 1 - np.exp(-1.5 * c); a = np.clip(np.maximum(cover, c.max(2)), 0, 1); return np.dstack([np.clip(c / np.maximum(a, 1e-4)[..., None], 0, 1), a])
def behind(back, front): a, b = back[..., 3:], front[..., 3:]; o = b + a * (1 - b); return np.dstack([(front[..., :3] * b + back[..., :3] * a * (1 - b)) / np.maximum(o, 1e-6), o])

if __name__ == '__main__':
    import texture2ddecoder as td
    kit, src, out = sys.argv[1:4]; T = kit + '/sh/outcs/natives/x64/character/weapon/wp08_001/'; mesh_ = blade(T + 'wp08_001_00.mesh.1808282334')
    def tex(f): d = open(T + f, 'rb').read(); w, h = struct.unpack_from('<HH', d, 8); o, _, n = struct.unpack_from('<QII', d, 32); return np.frombuffer(td.decode_bc7(d[o:o + n], w, h), np.uint8).reshape(h, w, 4)[..., [2, 1, 0, 3]].astype(np.float32) / 255
    lines, noise = tex('wp08_001_astral_atos.tex.11')[..., 0].copy(), tex('wp08_001_astral_a_msk4.tex.11')[..., 3].copy(); P, N, U_, I = mesh_
    for k, (R_, L_, yaw, scale) in ART.items():
        p, n = place(kit, P, N, R_, L_, yaw, scale); o, hit = raster(p, n, U_, I, 1024); art = np.array(Image.open(f'{src}/ui2100_{k}_iam.png')).astype(np.float32) / 255
        for q, s in enumerate([float(x) for x in sys.argv[4:]] or [1.]):
            b = layer(*lit(o, hit, lines, noise, GOLD if k == 34 else (LOW, HIGH), s * (.6 if k == 34 else 1))); save = lambda a, f: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{out}/{f}.png')
            save(b, f'blade_{k}_{q}'); save(behind(b, art), f'ui2100_{k}_{q}')
        print(k, 'hilt', p[P[:, 2].argmin()].round()[:2], 'tip', p[P[:, 2].argmax()].round()[:2])
