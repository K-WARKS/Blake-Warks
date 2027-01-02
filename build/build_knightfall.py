"""Knightfall's hits: what the knight's weapon and his horse hit, as V's own attacks. A copy of Vergil's collider file under a name of our own, one more group beside V's (src/knightfall.lua). The game's file stays as it is.
usage: python3 build/build_knightfall.py <folder with the extracted natives/> <out folder> <rszdmc5.json>
Needs Collision/CharacterCollider/Player/pl0800.rcol.
The places are those of the boss's own hits (em5501_geryon_angelo_gabriello.rcol, 43, 41, 48, 36 to 38, 56, 59; em5500_geryon.rcol, 16: balls along the weapon, from the joint R_WeaponHand) at his size here. Thicker than they are: at half his size a swing goes over what it went through
(as for the Proto Angelo's sword). They hang on V's own joints: he isn't seen, and the script puts R_WeaponHand into the knight's hand and L_WeaponHand onto the horse's neck.
The sets are ten of Vergil's whose shapes nobody else uses. What they do is that of his Force Edge's last blow (407), and never kills (as V's other attacks); the numbers are the script's."""
import json, struct, sys
from build_sword_colours import native, write
from build_mirage_edge import NODIE_DYING, RCOL, fields
OURS, SIZE, BLOW = 'Collision/CharacterCollider/Player/pl0200_UBW_Knightfall.rcol', 0.50, 407
SWORD, LANCE = [(0.8, 1.5), (2.2, 1.5), (3.6, 1.4)], [(1.0, 1.8), (2.79, 1.7), (4.22, 1.55), (5.45, 1.3), (6.45, 1.1)]      # full size: how far along the weapon, how thick
RIDER, HORSE = 'R_WeaponHand', 'L_WeaponHand'; HOOVES = [(HORSE, 0.4, 1.9), (HORSE, 1.6, 1.7)]
SETS = {407: ('R_WeaponHand', SWORD), 413: ('R_WeaponHand', [(1.0, 1.6), (2.6, 1.7), (4.2, 1.6)]), 132: ('R_WeaponHand', LANCE), 139: ('R_WeaponHand', [(1.0, 1.4), (2.79, 1.3), (4.22, 1.2), (5.19, 1.0), (2.8, 3.2)]),      # slash, back slash, thrust, the stab out of the leap (the last ball: the ground around it)
        125: ('R_WeaponHand', [(1.0, 1.5), (2.793, 1.3), (4.224, 0.95), (5.193, 0.85), (6.0, 0.8)]), 118: (None, [(RIDER, 2.79, 1.5), (RIDER, 4.22, 1.4), (RIDER, 5.6, 3.2), *HOOVES]),      # the launcher: his own four balls (48) and one at the point (kit aim.py: who is in reach); the crash: lance and horse
        483: ('L_WeaponHand', [(-0.4, 1.6), (0.8, 1.4)]),
        487: (HORSE, [(-1.0, 1.6), (0.8, 1.6)]), 333: (HORSE, [(-2.6, 1.8), (-1.0, 1.7), (0.8, 1.6)]), 87: (None, [('root', 0.9, 1.2, 1.6), ('root', 0.9, -1.0, 1.6)])}                                                                     # the horse in the charge; whoever he rides into (chest and neck); in a skid all of him from neck to haunches, for he comes sideways. Not as wide as he passes a target (1.6 m). 87: whoever he jumps through, legs and belly
# And what pushes: the boss's own shape for it (em5500_geryon.rcol, 1: a capsule between his legs from 1.5 before his root to 2 behind it, 0.9 thick, and one along his trunk) as balls on V's root, which stands where the horse's does: height, how far ahead, how thick. In the place of Vergil's for Stinger (22, 13 balls, used by nothing of ours)
PUSH = 22, [(0.9, z, 0.9) for z in (1.5, 0.9, 0.3, -0.3, -0.9, -1.5, -2.0)] + [(2.3, z, 0.9) for z in (1.9, 1.1, 0.3, -0.5, -1.3, -2.0)]
KEEP = ('AttackID',)

def knightfall(d, R):
    d = bytearray(d); groups, _, _, sets = struct.unpack_from('<4i', d, 4); go, do, ro = struct.unpack_from('<3Q', d, 32); objects, inst = fields(R, d, do)
    G = [(struct.unpack_from('<i', d, go + 0x50 * g + 32)[0], struct.unpack_from('<Q', d, go + 0x50 * g + 40)[0]) for g in range(groups)]; at, used = {}, {}
    for i in range(sets): sid, g = struct.unpack_from('<2i', d, ro + 0x30 * i); at[sid] = (G[g], inst[objects[i]], g); used.setdefault(g, []).append(sid)
    name = lambda o: bytes(d[struct.unpack_from('<Q', d, o)[0]:][:64]).decode('utf-16le', 'replace').split('\0')[0]; joints = {}
    for n, so in G:
        for k in range(n): o = so + 0xA0 * k; joints.setdefault(name(o + 48), (bytes(d[o + 48:o + 56]), bytes(d[o + 64:o + 68])))
    _, model = at[BLOW][1]
    for sid, (joint, balls) in SETS.items():
        (n, so), (kind, f), g = at[sid]; assert used[g] == [sid] and n == len(balls) and kind == 'app.AttackUserData', (sid, used[g], n, kind)
        for k, (*own, z, r) in enumerate(balls):
            hangs = joints[own[0] if own else joint]; o = so + 0xA0 * k; assert struct.unpack_from('<i', d, o + 72)[0] == 2, sid; d[o + 48:o + 56], d[o + 64:o + 68] = hangs; struct.pack_into('<4f', d, o + 80, 0.0, (own[1] if len(own) > 1 else 0.0) * SIZE, z * SIZE, r * SIZE)
        for key, (o, t) in f.items():
            if sid != BLOW and key not in KEEP and t in ('F32', 'S32', 'U32', 'U8', 'Bool', 'S64', 'U64') and model[key][1] == t: w = {'U8': 1, 'Bool': 1, 'S64': 8, 'U64': 8}.get(t, 4); d[o:o + w] = d[model[key][0]:model[key][0] + w]
        struct.pack_into('<f', d, f['DevilTriggerAdd'][0], 0.0); o = f['AttackFlag'][0]; struct.pack_into('<Q', d, o, struct.unpack_from('<Q', d, o)[0] | NODIE_DYING)
    sid, balls = PUSH; (n, so), (kind, _), g = at[sid]; assert used[g] == [sid] and n == len(balls) and kind == 'app.PressUserData', (sid, used[g], n, kind)
    for k, (y, z, r) in enumerate(balls): o = so + 0xA0 * k; assert struct.unpack_from('<i', d, o + 72)[0] == 1, k; d[o + 48:o + 56], d[o + 64:o + 68] = joints['root']; struct.pack_into('<4f', d, o + 80, 0.0, y * SIZE, z * SIZE, r * SIZE)
    return bytes(d)

if __name__ == '__main__':
    src, out, rsz = sys.argv[1:4]; write(out, OURS, '.10', knightfall(open(native(src, RCOL, '.10'), 'rb').read(), json.load(open(rsz))))
