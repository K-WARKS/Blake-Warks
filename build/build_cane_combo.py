"""Build V's cane combo: the first two hits of Vergil's Yamato Combo A, mirrored onto V, as V's own motion list and motion bank.
usage: python3 build_cane_combo.py <folder with the extracted natives/> <out natives/ folder>
Needs pl0200_battle.motlist.85 (V's idle, his cane attack) and pl0800_yamato.motlist.85 (Vergil).

Both skeletons have the same joint names and the same axes, and their left and right sides are mirror images. So mirroring is: swap L_/R_,
negate x of translations, negate y and z of rotations. Vergil's scabbard hand becomes V's cane hand; the cane keeps V's own grip from
the moment of his own cane attack (frame 17), which points it the way the scabbard points, to 8 degrees.
The sequence tracks (hits, cancel windows, sounds, turning) are those of V's cane attack, with Vergil's timing.
Motion 1 = hit one, 2 = hit two; bank BANK."""
import os, struct, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from mot import motlist, local, clips, slerp, qrot, U

BANK = 190
MOT = 'natives/x64/animation/player/pl0200/motlist/'
VERGIL = 'natives/x64/animation/player/pl0800/motlist/pl0800_yamato.motlist.85'
SCALE = 0.971                                        # V's leg length / Vergil's
GRIP = 17                                            # the frame of V's cane attack whose grip is used
# req: V's request sets with spheres along the cane, from his powered-up taunt: 80 and 81 (its first two hits), 85 (around the hand)
# ready, go: next attack pressed, started; all: everything else, walking too. Hit one has Vergil's times. Hit two ends the chain with the downtime
# of V's own cane attack when it meets nothing (motion 5000, strike at 15): attack 40 frames after the strike, the rest 50.
# The jump keeps Vergil's time: DMC lets you jump out of recoveries. Vergil's: 25, 25, 52.
HITS = [dict(id=1, src=100, start=5, back=(44, 82), name='UBW_Cane_A_1', hit=(10, 14), req=(80, 85), ready=8, go=15, all=43, jump=(5, 15),
             turn=9, snd=8, voice=2),
        dict(id=2, src=101, start=0, back=(44, 100), name='UBW_Cane_A_2', hit=(7, 11), req=(81, 85), ready=42, go=47, all=57, jump=(15, 25),
             turn=9, snd=5, voice=1)]

def smooth(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def other(n): return {'L': 'R', 'R': 'L'}[n[0]] + n[1:] if n[:2] in ('L_', 'R_') else n
FINGER = ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky', 'Palm')

def pose(hit, ids, gids):
    """joint name -> (translations, rotations) for every frame"""
    src = gids[hit['src']]; n = int(src.frames) + 1; fr = np.arange(n, dtype=float)
    G = local(src, fr); idle = local(ids[0], np.zeros(1)); cut = local(ids[5000], np.array([float(GRIP)]))
    into = smooth(fr / hit['start']) if hit['start'] else np.ones(n)
    w = into * (1 - smooth((fr - hit['back'][0]) / (hit['back'][1] - hit['back'][0])))      # 0 = V's idle, 1 = Vergil's motion
    out = {}
    for b in ids[5000].bones:
        name = b['name']; m = other(name); ct, cq = (x.repeat(n, 0) for x in cut[name])
        it, iq = (x.repeat(n, 0) for x in idle.get(name, cut[name]))
        if name == 'root':
            t, q = G[name]; out[name] = (t * [-SCALE, 0, SCALE], np.tile([0., 0, 0, 1], (n, 1))); continue
        if name == 'R_WeaponHand' or (name[:2] == 'R_' and any(f in name for f in FINGER)): t, q = ct, cq
        elif name == 'L_WeaponHand' or (name[:2] == 'L_' and any(f in name for f in FINGER)) or m not in G: t, q = it, iq
        else:
            q = G[m][1] * [1, -1, -1, 1]
            t = G[m][0] * [-SCALE, SCALE, SCALE] if name == 'Hip' else it
        out[name] = (it * (1 - w)[:, None] + t * w[:, None], slerp(iq, q, w))
    return out

# --- writing ---
def positive(q):                                     # the format leaves w out and takes it as positive
    return np.where(q[:, 3:4] < 0, -q, q)
def track(buf, kind, v, frames):
    """appends key data; returns the 40-byte track header (offsets from the motion's start)"""
    const = np.abs(v - v[0]).max() < 1e-6
    if const: v = v[:1]
    n = len(v); pad = lambda a: buf.extend(b'\0' * (-len(buf) % a))
    pad(4); fi = len(buf); buf.extend(struct.pack('<%dB' % n, *range(n))); pad(4); fd = len(buf); up = 0
    if kind == 't': flags = 0x2000F2; buf.extend(v.astype('<f4').tobytes())
    elif const: flags = 0x2B0112; buf.extend(positive(v)[:, :3].astype('<f4').tobytes())
    else:
        flags = 0x270112; pad(8); fd = len(buf); q = positive(v)[:, :3]; lo, ext = q.min(0), np.maximum(q.max(0) - q.min(0), 1e-9)
        k = np.round((q - lo) / ext * 0x1FFFFF).astype(np.uint64)
        buf.extend((k[:, 0] | k[:, 1] << np.uint64(21) | k[:, 2] << np.uint64(42)).astype('<u8').tobytes())
        up = len(buf); buf.extend(struct.pack('<8f', *ext, 0, *lo, 0))
    return struct.pack('<IIIfQQQ', flags, n, 60, frames, fi, fd, up)

def edit_clips(buf, m, hit, frames):
    """V's sequence tracks with this hit's timing. In place: the tables keep their size, unused keys stay behind unused."""
    def clip(no):
        p = U(buf, m.clip + 8 * no, 'Q')[0]; co, td = U(buf, p + 8, '2Q'); H = U(buf, co + 40, '3Q'); nt = U(buf, co + 12, 'I')[0]
        return co, H, nt, td
    def prop(H, i, keys, kind='i'):
        q = H[1] + 112 * i; cs, cm = struct.unpack_from('<QH', buf, q + 72)
        if not keys: struct.pack_into('<ff', buf, q + 4, -1, -1); struct.pack_into('<H', buf, q + 80, 0); return
        assert len(keys) <= cm, (i, cm)
        for k, (f, v) in enumerate(keys):
            o = H[2] + 40 * (cs + k); struct.pack_into('<f', buf, o, f)
            if v is not None: struct.pack_into('<d' if kind == 'd' else '<q', buf, o + 16, v)
        struct.pack_into('<ff', buf, q + 4, keys[0][0], keys[-1][0]); struct.pack_into('<H', buf, q + 80, len(keys))
    C = clips(m); end = float(frames)
    for no in range(2):
        co, H, nt, td = clip(no); struct.pack_into('<f', buf, co + 8, end)
        for ti, t in enumerate(C[no]['T']):
            q = H[0] + 96 * ti; first = t['pi']; P = C[no]['P']; full = end
            at = {}
            for i in range(first, first + t['pc']): at.setdefault(P[i]['name'], i)
            p = lambda name, keys, kind='i': prop(H, at[name], keys, kind)
            if t['name'].endswith('ColliderReqTracks'):
                for r in '1234': p('reqId' + r, [(0, None), (end, None)])
                a, b = hit['hit']; p('reqId5', [(a, hit['req'][0]), (b, -1)]); p('reqId6', [(a, hit['req'][1]), (b, -1)])
                p('reqId7', []); p('reqId8', [])
                if ti == 1: struct.pack_into('<iIII', buf, td + 16 * (ti - 1), -1, 0, 0, 0)     # one track for V's normal and powered-up state
                if ti == 2: [p('reqId' + r, []) for r in '123456']
            elif t['name'] == 'app.PlayerGilverTrack':
                for what, a, b in (('Command', hit['ready'], hit['go']), ('Jump', *hit['jump']), ('Provoke', hit['all'] - 10, hit['all'])):
                    p(what + 'Reserve', [(a, 1), (b, 0)]); p(what + 'Start', [(b, 1), (end, 1)])
                p('AllStart', [(hit['all'], 1), (end, 1)]); p('ConstShortWeapon', [(0, None), (end, None)])
            elif t['name'] == 'app.player.RotationSpeedTrack':
                p('RotationSpeed', [(0, 20.0), (hit['turn'], 20.0)], 'd'); full = hit['turn']
            elif t['name'] in ('app.GameModelEnableTrack', 'app.AfterImageTrack'):               # V vanishes into his stab
                for i in range(first, first + t['pc']): prop(H, i, [])
                full = -1
            elif t['name'] == 'app.WwiseWeaponTriggerTracks':
                for i in range(first, first + t['pc']): prop(H, i, [(hit['snd'], None)])         # the cut through the air, not the cane set down
                full = hit['snd']; struct.pack_into('<f', buf, q + 8, full)
            elif t['name'] == 'via.wwise.WwiseManualTriggerTracks': prop(H, first, [(hit['snd'] + 2, None)]); full = hit['snd'] + 2; struct.pack_into('<f', buf, q + 8, full)
            elif t['name'] == 'app.WwiseFacialTriggerTracks': prop(H, first, [(hit['voice'], None)]); full = hit['voice']; struct.pack_into('<f', buf, q + 8, full)
            if ti == 0 and no == 1: struct.pack_into('<f', buf, q + 8, 0.0)
            struct.pack_into('<f', buf, q + 12, full)

def motion(hit, ids, gids):
    m = ids[5000]; size = min(x.o for x in ids.values() if x and x.o > m.o) - m.o
    P = pose(hit, ids, gids); frames = len(P['root'][0]) - 1
    buf = bytearray(m.d[m.o:m.o + size]); bh, bc = U(buf, 16, '2Q'); nc = U(buf, 0x6A, 'H')[0]
    edit_clips(buf, m, hit, frames)
    last = min(U(buf, 0x30, 'Q')[0], U(buf, 0x38, 'Q')[0] or 1 << 60)
    table = bytearray(buf[bc:bc + 24 * nc]); buf[bc:last] = b'\0' * (last - bc)                  # the old keys
    byhash = {b['hash']: b['name'] for b in m.bones}; heads = []
    for i in range(nc):
        name = byhash[struct.unpack_from('<I', table, 24 * i + 4)[0]]; t, q = P[name]; fl = table[24 * i + 2]; hs = []
        if fl & 1: hs.append(track(buf, 't', t, frames))
        if fl & 2: hs.append(track(buf, 'r', q, frames))
        if fl & 4: hs.append(track(buf, 't', np.ones((1, 3)), frames))
        heads.append(hs)
    buf.extend(b'\0' * (-len(buf) % 16)); pos = len(buf) + len(table); pos += -pos % 16; start = pos
    for i, hs in enumerate(heads): struct.pack_into('<Q', table, 24 * i + 16, pos); pos += 40 * len(hs)
    struct.pack_into('<Q', buf, 24, len(buf)); buf.extend(table); buf.extend(b'\0' * (start - len(buf)))
    for hs in heads: buf.extend(b''.join(hs))
    buf.extend(b'\0' * (-len(buf) % 16)); no = len(buf); buf.extend((hit['name'] + '\0').encode('utf-16le')); buf.extend(b'\0' * (-len(buf) % 16))
    struct.pack_into('<Q', buf, 0x50, no); struct.pack_into('<4f', buf, 0x58, frames, -1, 0, frames)
    return bytes(buf)

def build(natives, out):
    _, _, ids = motlist(os.path.join(natives, MOT, 'pl0200_battle.motlist.85'))
    _, _, gids = motlist(os.path.join(natives, VERGIL))
    ms = [motion(h, ids, gids) for h in HITS]; name = ('pl0200_UBW_Cane\0').encode('utf-16le')
    f = bytearray(struct.pack('<I4sQQQQQI', 85, b'mlst', 0, 0, 0, 0x34, 0, len(ms)) + name); f += b'\0' * (-len(f) % 16)
    pt = len(f); f += b'\0' * (8 * len(ms)); f += b'\0' * (-len(f) % 16); po = []
    for x in ms: po.append(len(f)); f += x
    col = len(f)
    for h in HITS: f += struct.pack('<QHHIQ', 0, h['id'], 1, ids[5000].col[3], 0)
    struct.pack_into('<2Q', f, 16, pt, col); struct.pack_into('<%dQ' % len(po), f, pt, *po)
    path = 'Animation/Player/pl0200/motlist/pl0200_UBW_Cane.motlist'
    b = bytearray(struct.pack('<I4sQQQI', 1, b'mbnk', 0, 0, 0, 1)); b += b'\0\0'; b += b'\0' * (-len(b) % 16); e = len(b)
    b += struct.pack('<QIIQ', e + 24, BANK, 0, 0) + (path + '\0').encode('utf-16le'); struct.pack_into('<QQ', b, 16, e, 0x24); b += b'\0' * (-len(b) % 4)
    for rel, data in ((MOT + 'pl0200_ubw_cane.motlist.85', f), ('natives/x64/animation/player/pl0200/pl0200_ubw_cane.motbank.1', b)):
        p = os.path.join(out, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(data); print(len(data), rel)

if __name__ == '__main__': build(*sys.argv[1:3])
