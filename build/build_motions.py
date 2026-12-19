"""Build V's new motions: his cane combo (the first two hits of Vergil's Yamato Combo A) and his Mirage Edge moves, mirrored from Vergil,
as V's own motion lists and one motion bank.
usage: python3 build_motions.py <folder with the extracted natives/> <out natives/ folder>
Needs pl0200_battle.motlist.85 (V's idle, his cane attack), pl0800_yamato.motlist.85 and pl0800_forceedge.motlist.85 (Vergil).

Both skeletons have the same joint names and the same axes, and their left and right sides are mirror images. So mirroring is: swap L_/R_,
negate x of translations, negate y and z of rotations. Cane combo: Vergil's scabbard hand becomes V's cane hand; the cane keeps V's own grip
from the moment of his own cane attack (frame 17), which points it the way the scabbard points, to 8 degrees. Mirage Edge: Vergil's right hand
becomes V's left. Joint L_WeaponHand always carries the blade and R_WeaponHand the cane; where Vergil takes the blade into the other hand,
V swaps the two.
The sequence tracks (hits, cancel windows, sounds, turning) are those of V's cane attack, with Vergil's timing."""
import os, struct, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from mot import motlist, local, world, clips, slerp, qrot, qmul, qinv, U

BANK, MIRAGE = 190, 191
MOT = 'natives/x64/animation/player/pl0200/motlist/'
VERGIL = 'natives/x64/animation/player/pl0800/motlist/pl0800_%s.motlist.85'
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

# Mirage Edge. ready/go: the next swing; all, jump as above. swap: the frames in which Vergil has the blade in his other hand.
# back: from the frame in which the blade is on the back; only then V's idle may come in, or the arm leaves the blade's way to the back.
SWINGS = [dict(id=10, src=100, start=4, back=(119, 135), name='UBW_Mirage_A_1', ready=29, go=46, jump=(29, 46), all=66, turn=9, voice=1),
          dict(id=11, src=101, start=0, back=(112, 132), name='UBW_Mirage_A_2', ready=43, go=58, jump=(38, 53), all=85, turn=11, voice=2, swap=(14, 63)),
          dict(id=12, src=102, start=0, back=(86, 107), name='UBW_Mirage_A_3', ready=63, go=69, jump=(45, 51), all=76, turn=9, voice=2)]

# Helm Breaker: wind-up, drop, landing. The wind-up takes the place of V's cane attack in the air (6000), whose action moves him as Vergil's does, and the drop that of
# his fall: from frame 0 on he falls freely (free), so the script has his speed. The drop is one frame of Vergil's; hold = so many frames of it. Nothing cancels these two.
# shake: the numbers of Vergil's camera shake and rumble, for three frames.
NEVER = (9999, 10000)
HELM = [dict(id=30, src=300, start=0, back=NEVER, name='UBW_Mirage_Helm_1', base=6000, turn=9, spin=45.0),
        dict(id=31, src=301, start=0, back=NEVER, name='UBW_Mirage_Helm_2', base=6000, hold=60),
        dict(id=32, src=302, start=0, back=(50, 62), name='UBW_Mirage_Helm_3', ready=9, go=20, jump=(4, 15), all=30, shake=3)]

# Putting the blade away with the arm alone, for when V walks out of a swing: the rest of that swing, only the left arm. So the arm goes on
# without a break. Vergil's own motion for it (3010) starts with a flourish, and the way there went through V's body. The base is V's
# own motion for one arm.
AWAY = [dict(id=hit['id'] + 10, of=hit, name=hit['name'].replace('_A_', '_Away_').replace('Helm', 'Away_Helm'), base=21) for hit in SWINGS + HELM[2:]]
# where the blade sits on the chest (src/mirage_edge.lua has the same), and the frames in which the hand takes it there
BACK = np.array([[0.145, 0.229, -0.125]]), np.array([[-0.096, -0.731, 0.67, 0.088]]); LAND = 14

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

def mul(a, b): return a[0] + qrot(a[1], b[0]), qmul(a[1], b[1])        # (translation, rotation) pairs
def inv(a): q = qinv(a[1]); return -qrot(q, a[0]), q
def flip(a): return a[0] * [-1, 1, 1], a[1] * [1, -1, -1, 1]
def mix(a, b, w): return a[0] * (1 - w)[:, None] + b[0] * w[:, None], slerp(a[1], b[1], w)

def calm(q, width=2.0):
    """takes the jerks out of a rotation track"""
    q = q / np.linalg.norm(q, axis=1)[:, None]; q = q * np.where(np.cumprod(np.r_[1.0, np.where((q[1:] * q[:-1]).sum(1) < 0, -1.0, 1.0)]) < 0, -1, 1)[:, None]
    k = np.exp(-np.arange(-6, 7) ** 2 / (2 * width ** 2)); out = np.stack([np.convolve(np.pad(q[:, c], 6, mode='edge'), k / k.sum(), 'valid') for c in range(4)], 1)
    return out / np.linalg.norm(out, axis=1)[:, None]

def swing(hit, ids, gids):
    """a Mirage Edge move: Vergil's whole body mirrored, blade in V's left hand, cane in his right, changing places where Vergil changes hands"""
    src = gids[hit['src']]; n = hit.get('hold', int(src.frames)) + 1; fr = np.arange(n, dtype=float)
    G = local(src, fr * ('hold' not in hit)); idle = local(ids[0], np.zeros(1)); cut = local(ids[5000], np.array([float(GRIP)]))
    into = smooth(fr / hit['start']) if hit['start'] else np.ones(n); w = into * (1 - smooth((fr - hit['back'][0]) / (hit['back'][1] - hit['back'][0])))
    a, b = hit.get('swap', (9999, 9999)); other_hand = smooth((fr - a + 1) / 3) * (1 - smooth((fr - b + 1) / 3))      # 1 = blade right, cane left
    rep = lambda x: tuple(v.repeat(n, 0) for v in x); finger = lambda name: name[:2] in ('L_', 'R_') and any(f in name for f in FINGER)
    out = {}
    for joint in ids[5000].bones:
        name = joint['name']; m = other(name); it, iq = rep(idle.get(name, cut[name]))
        if name == 'root': out[name] = ((G[name][0] - G[name][0][0]) * [-SCALE, 0, SCALE], np.tile([0., 0, 0, 1], (n, 1))); continue
        if name in ('L_WeaponHand', 'R_WeaponHand'): continue
        if finger(name):                                     # the hand with the cane has V's grip, the other one Vergil's hand
            grip = rep(cut[name] if name[0] == 'R' else flip(cut[m])); blade = (it, G[m][1] * [1, -1, -1, 1])
            t, q = mix(grip, blade, other_hand if name[0] == 'R' else 1 - other_hand); t = it
        elif m in G: q = G[m][1] * [1, -1, -1, 1]; t = G[m][0] * [-SCALE, SCALE, SCALE] if name == 'Hip' else it
        else: t, q = it, iq
        out[name] = (it * (1 - w)[:, None] + t * w[:, None], slerp(iq, q, w))
    full = {**out, 'L_WeaponHand': rep(idle['L_WeaponHand']), 'R_WeaponHand': rep(idle['R_WeaponHand'])}; W = world(ids[5000].bones, full)
    grip = rep(cut['R_WeaponHand'])
    blade = mix(mul(W['L_Hand'], flip(G['R_WeaponHand'])), mul(W['R_Hand'], flip(G['L_WeaponHand'])), other_hand)
    blade = mix(blade, mul(W['Chest'], rep(BACK)), smooth((fr - hit['back'][0] + 1 + LAND) / LAND))
    passing = smooth((fr - a + 4) / 8) * (1 - smooth((fr - b + 4) / 8))
    cane = mix(mul(W['R_Hand'], mix(rep(idle['R_WeaponHand']), grip, w)), mul(W['L_Hand'], flip(grip)), passing); cane = cane[0], calm(cane[1])
    out['L_WeaponHand'] = mul(inv(W['L_Hand']), blade); out['R_WeaponHand'] = mul(inv(W['R_Hand']), cane)
    return out

def away(hit, ids, gids):
    P = swing(hit['of'], ids, gids); return {other(b['name']): P[other(b['name'])] for b in ids[hit['base']].bones if other(b['name']) in P}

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
    def lend(H, i, donor, keys):                                                             # a property without keys gets the place of another one's, of the same type
        at, = struct.unpack_from('<Q', buf, H[1] + 112 * donor + 72); struct.pack_into('<QH', buf, H[1] + 112 * i + 72, at, len(keys)); prop(H, i, keys)
    if hit in SWINGS:                                        # his middle grunt, not the cane attack's short one (K): the name is as long
        a, b = (('SND_AUTO_PL0200_V_ATK_%s\0' % x).encode('utf-16le') for x in 'SM'); assert buf.count(a) == 1; at = buf.find(a); buf[at:at + len(a)] = b
    C = clips(m); end = float(frames)
    for no in range(2):
        co, H, nt, td = clip(no); struct.pack_into('<f', buf, co + 8, end)
        for ti, t in enumerate(C[no]['T']):
            q = H[0] + 96 * ti; first = t['pi']; P = C[no]['P']; full = end
            at = {}
            for i in range(first, first + t['pc']): at.setdefault(P[i]['name'], i)
            p = lambda name, keys, kind='i': prop(H, at[name], keys, kind)
            if t['name'].endswith('ColliderReqTracks'):
                if ti == 1: spare = [at['reqId7'], at['reqId8']]
                for r in '1234':
                    if P[at['reqId' + r]]['cm']: p('reqId' + r, [(0, None), (end, None)])
                if 'hit' in hit: a, b = hit['hit']; p('reqId5', [(a, hit['req'][0]), (b, -1)]); p('reqId6', [(a, hit['req'][1]), (b, -1)])
                else: p('reqId5', []); p('reqId6', [])                                          # the script asks for the blade's hits
                p('reqId7', []); p('reqId8', [])
                if ti == 1: struct.pack_into('<iIII', buf, td + 16 * (ti - 1), -1, 0, 0, 0)     # one track for V's normal and powered-up state
                if ti == 2: [p('reqId' + r, []) for r in '123456']
            elif t['name'] == 'app.PlayerGilverTrack':
                for what, a, b in (('Command', hit['ready'], hit['go']), ('Jump', *hit['jump']), ('Provoke', hit['all'] - 10, hit['all'])) if 'all' in hit else ():
                    p(what + 'Reserve', [(a, 1), (b, 0)]); p(what + 'Start', [(b, 1), (end, 1)])
                if 'all' in hit: p('AllStart', [(hit['all'], 1), (end, 1)])
                else: [p(x, []) for x in ('CommandReserve', 'CommandStart', 'JumpReserve', 'JumpStart', 'ProvokeReserve', 'ProvokeStart', 'AllStart', 'JumpTrigger')]
                p('ConstShortWeapon', [(0, None), (end, None)])
                if 'shake' in hit: [lend(H, at[x], d, [(0, hit['shake']), (3, -1)]) for x, d in zip(('CameraShake', 'PadShake'), spare)]
            elif t['name'] == 'app.SequenceTrackObject.AnimationMoveTrack': p('FreeFallStart', [(0, 1)]); p('JumpTrigger', [])
            elif t['name'] == 'app.player.RotationSpeedTrack':
                if 'turn' in hit: p('RotationSpeed', [(0, hit.get('spin', 20.0)), (hit['turn'], 20.0)], 'd'); full = hit['turn']
                else: p('RotationSpeed', []); p('RotationType', []); full = -1
            elif t['name'] in ('app.GameModelEnableTrack', 'app.AfterImageTrack'):               # V vanishes into his stab
                for i in range(first, first + t['pc']): prop(H, i, [])
                full = -1
            elif 'snd' not in hit and t['name'] in ('app.WwiseWeaponTriggerTracks', 'via.wwise.WwiseManualTriggerTracks'):
                for i in range(first, first + t['pc']): prop(H, i, [])
                full = -1
            elif t['name'] == 'app.WwiseWeaponTriggerTracks':
                for i in range(first, first + t['pc']): prop(H, i, [(hit['snd'], None)])         # the cut through the air, not the cane set down
                full = hit['snd']; struct.pack_into('<f', buf, q + 8, full)
            elif t['name'] == 'via.wwise.WwiseManualTriggerTracks': prop(H, first, [(hit['snd'] + 2, None)]); full = hit['snd'] + 2; struct.pack_into('<f', buf, q + 8, full)
            elif t['name'] == 'app.WwiseFacialTriggerTracks' and 'voice' not in hit: prop(H, first, []); full = -1
            elif t['name'] == 'app.WwiseFacialTriggerTracks': prop(H, first, [(hit['voice'], None)]); full = hit['voice']; struct.pack_into('<f', buf, q + 8, full)
            if ti == 0 and no == 1: struct.pack_into('<f', buf, q + 8, 0.0)
            struct.pack_into('<f', buf, q + 12, full)

def motion(hit, ids, P):
    m = ids[hit.get('base', 5000)]; arm = 'of' in hit; size = min(x.o for x in ids.values() if x and x.o > m.o) - m.o
    frames = len(P['root'][0]) - 1
    buf = bytearray(m.d[m.o:m.o + size]); bh, bc = U(buf, 16, '2Q'); nc = U(buf, 0x6A, 'H')[0]
    if not arm: edit_clips(buf, m, hit, frames)
    last = min([x for x in U(buf, 0x30, '4Q') if x > bc] + [size])
    table = bytearray(buf[bc:bc + 24 * nc])
    if arm:                                                  # the other arm's joints
        side = {b['name']: b for b in m.bones}
        for i in range(nc):
            b = side[other(next(x['name'] for x in m.bones if x['hash'] == struct.unpack_from('<I', table, 24 * i + 4)[0]))]
            struct.pack_into('<H', table, 24 * i, b['i']); struct.pack_into('<I', table, 24 * i + 4, b['hash'])
    buf[bc:last] = b'\0' * (last - bc)                  # the old keys
    byhash = {b['hash']: b['name'] for b in m.bones}; heads = []; own = local(m, np.zeros(1)); P = {**own, **P}       # own: two joints of his coat that only 6000 moves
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

def motion_list(name, hits, motions, category):
    order = sorted(range(len(hits)), key=lambda i: hits[i]['id']); hits, motions = [hits[i] for i in order], [motions[i] for i in order]      # the game halves its way to a motion
    name = (name + '\0').encode('utf-16le')
    f = bytearray(struct.pack('<I4sQQQQQI', 85, b'mlst', 0, 0, 0, 0x34, 0, len(motions)) + name); f += b'\0' * (-len(f) % 16)
    pt = len(f); f += b'\0' * (8 * len(motions)); f += b'\0' * (-len(f) % 16); po = []
    for x in motions: po.append(len(f)); f += x
    col = len(f)
    for h in hits: f += struct.pack('<QHHIQ', 0, h['id'], 1, category, 0)
    struct.pack_into('<2Q', f, 16, pt, col); struct.pack_into('<%dQ' % len(po), f, pt, *po)
    return f
def motion_bank(entries):
    b = bytearray(struct.pack('<I4sQQQI', 1, b'mbnk', 0, 0, 0, len(entries))); b += b'\0\0'; b += b'\0' * (-len(b) % 16); e = len(b)
    struct.pack_into('<QQ', b, 16, e, 0x24); b += b'\0' * (24 * len(entries))
    for i, (path, bank) in enumerate(entries): struct.pack_into('<QIIQ', b, e + 24 * i, len(b), bank, 0, 0); b += (path + '\0').encode('utf-16le')
    return b + b'\0' * (-len(b) % 4)

def build(natives, out):
    _, _, ids = motlist(os.path.join(natives, MOT, 'pl0200_battle.motlist.85')); category = ids[5000].col[3]; files = {}
    _, _, gids = motlist(os.path.join(natives, VERGIL % 'yamato'))
    files[MOT + 'pl0200_ubw_cane.motlist.85'] = motion_list('pl0200_UBW_Cane', HITS, [motion(h, ids, pose(h, ids, gids)) for h in HITS], category)
    _, _, gids = motlist(os.path.join(natives, VERGIL % 'forceedge'))
    files[MOT + 'pl0200_ubw_mirage.motlist.85'] = motion_list('pl0200_UBW_Mirage', SWINGS + HELM + AWAY,
        [motion(h, ids, swing(h, ids, gids)) for h in SWINGS + HELM] + [motion(h, ids, away(h, ids, gids)) for h in AWAY], category)
    folder = 'Animation/Player/pl0200/motlist/'
    files['natives/x64/animation/player/pl0200/pl0200_ubw_cane.motbank.1'] = motion_bank([(folder + 'pl0200_UBW_Cane.motlist', BANK), (folder + 'pl0200_UBW_Mirage.motlist', MIRAGE)])
    for rel, data in files.items():
        p = os.path.join(out, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(data); print(len(data), rel)

if __name__ == '__main__': build(*sys.argv[1:3])
