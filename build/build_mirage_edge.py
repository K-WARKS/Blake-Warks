"""Build the blade of V's Mirage Edge: colliders, prefab and effects, from Vergil's.
usage: python3 build_mirage_edge.py <folder with the extracted natives/> <out natives/ folder> <rszdmc5.json>

Colliders: pl0800.rcol with the blade's hits moved from R_WeaponHand to L_WeaponHand (where V has the blade), the slash marks and knock directions
mirrored, the damage of his level 2 (K: never more than that), half the DT, and the flags NoDie | DyingEnable: they weaken but never kill. The script gives it to V as a second set beside his own file.
Prefab: Vergil's weapon without its WeaponForceEdge component, which needs Vergil; one per colour, with recoloured copies of its effects,
made like those of the canes (build_sword_colours.py). Colour 0 keeps Vergil's blue. The blade's own material is coloured by the script."""
import colorsys, json, math, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taper
from build_sword_colours import BLUES, COLOURS, colours, dim, groups, layers, murmur, native, paths, recolour, regroup, swap, write
# Nero's Aerial Combo and Roulette Spin (K): his own collider file beside Vergil's, his hits at 69 % of the damage, also without killing. The sets of his Combo A on the ground (30 to 37) are the Scudo's four swings now (SWUNG). He has the sword in the left hand already, so nothing is mirrored. His two
# effects there, the arc of a slash and the whirl, only in V's colours; and for the last blow of Combo A the distorted sweep of his High Roller, Streak and short swings (K).
NERO, NERO_SETS, NERO_DAMAGE = 'Collision/CharacterCollider/Player/pl0000.rcol', {30: 80, 31: 80, 32: 60, 33: 60, 34: 40, 35: 40, 36: 100, 37: 100, 64: 100, 65: 100, 66: 80, 68: 80, 67: 120, 72: 96, 69: 90, 70: 90, 71: 90}, 0.69
# Combo A's blade (K, 2026-12-30): weapon and the boxes before him, for each swing: damage, HitMarkAngle, AttackDir of the boxes (the weapon's comes of its way). Swing 1 comes down to his left, 2 goes up to his right, 3 up to his left, 4 down to his right and throws away (DamageTypeBlown 4, as Nero's last).
# How much (kit combodps.py; one enemy, everything as early as it goes, no hit stop; a second): with the two hits of the cane 90, as Combo B. V's own cane bouncing off 56, his cane combo 78; Vergil's Mirage Edge 66, 87, 104 by concentration, Dante's Rebellion B 111, Vergil's Yamato B 115, Nero's combo with the pause 121,
# his Combo A 133, Dante's Rebellion A 171, Yamato A 191. DT as before, 0.58 for each point.
SWUNG, GIVES = {(32, 33): (30.0, 3, 6), (34, 35): (30.0, 6, 2), (30, 31): (34.0, 5, 8), (36, 37): (81.0, 8, 4)}, 0.58
NERO_FULL, SPHERE = {65: 112, 66: 113, 67: 114}, 0x50      # normal: Exceed; where a shape's place and radius are
NERO_FX = ['VFX/EffectEditer/EFD_Player/EFD_pl0000/efd_03_pl0000_000_00.efx', 'VFX/EffectEditer/EFD_Player/EFD_Weapon/EFD_wp00_001/efd_wp00_001_004_00.efx', 'VFX/EffectEditer/EFD_Player/EFD_Weapon/EFD_wp00_001/efd_wp00_001_100_00.efx']
RCOL = 'Collision/CharacterCollider/Player/pl0800.rcol'
PREFAB = 'Prefab/Character/Player/Weapon/wp08_001_forceedge.pfb'
EPV = 'VFX/EffectProvider/EPV_Player/EPV_Weapon/EPV_wp08_001/'
SLASH = ['VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_004_%s.efx' % n for n in ('10', '20', '102', '24', '101', '40', '62', '63')]     # trail, thrust, thrust's wind-up, Stinger's dash, that in the air, Million Stab's flurry, Drive's arcs, Over Drive's
# what is seen when the blade appears and goes; in grey for the script to colour
COME = ['EFD_pl0200/efd_03_pl0200_600_00']
LIGHT = 12.0                                             # as bright as a layer of those may be; some have 100 and more
# Vergil's effects have an emitter group for each level of his concentration: 0, 1, 2. V has none, so it is always group 0 (K): 1 adds trails, sparks and smoke, 2 far more. Only what is blue for Vergil gets
# V's colour (K), and Shadow's wave goes without the rest (black smoke, white blurs), which would hide in hers. So group 0 is taken apart: the blue layers stay group 0, its others become group 2, and the script
# asks for both. What is in neither goes to group 1, which nothing asks for (a layer in no group would always play).
OURS, NONE, REST = '人_集中0', '人_集中1', '人_集中2'
AIR = '_空中'                                           # in the file of the dash in the air the three have this behind their names; the script asks for them so
def plain(d):
    """names of the layers without any blue"""
    out = []
    for nm, a, b in layers(d):
        seen = [colorsys.rgb_to_hsv(*(c / 255 for c in d[o:o + 3])) for _, offs in colours(d, a, b) for o in offs[:2] if d[o + 3]]
        if not any(s >= 0.2 and BLUES[0] <= h * 360 < BLUES[1] for h, s, v in seen): out.append(nm)
    return out
# Sparks and flames are drawn with pictures of fire, which are orange (191, 93, 55 on average). Vergil's blue has hardly any red, so it comes out blue; violet has, and it came out hot pink.
# So our colours get less red and green there. How the game reads these bytes (as light or as picture values) isn't known: the factors lie between the two. Only for what glows: the same pictures are
# also used for dark smoke, which is black as it is and would turn dark blue. Less red is less light, so a flame may be brighter than other layers (FLAME), or it looks like dark blue smoke, too.
FIRE, SPARKS, FLAME = ('VFX/Texture/TEX_Fire/', (0.14, 0.45, 1.0)), 107, 60.0        # 107: TypeGpuRibbonFollow
def unfire(was, d):
    """the colours, and the names of the flames"""
    d = bytearray(d); flames = []
    for (nm, a, b), (_, x, y) in zip(layers(was), layers(d)):
        assert a == x and b == y
        if FIRE[0].lower().encode('utf-16le') not in was[a:b].lower(): continue
        found = list(colours(was, a, b)); flame = any(LIGHT < struct.unpack_from('<f', was, offs[1] + 4)[0] < 10000 for _, offs in found)
        if not flame and not any(kind == SPARKS for kind, _ in found): continue
        if flame: flames.append(nm)
        for o in {o for _, offs in found for o in offs}:
            if was[o:o + 3] != d[o:o + 3]: d[o:o + 3] = bytes(round(c * f) for c, f in zip(d[o:o + 3], FIRE[1]))
    return bytes(d), flames
# The slashes' trail is darker in violet than Vergil's is in blue at the same light (K: "a little bit too dark"): its glow and its aura are this much brighter, nothing else.
TRAIL = 2.5
def lighter(d, k=TRAIL):
    d = bytearray(d); done = 0
    for nm, a, b in layers(d):
        if nm not in ('剣軌跡_グロー', '剣軌跡_オーラ集中0.1'): continue
        for kind, offs in colours(d, a, b): o = offs[1] + 4; assert kind == 33; struct.pack_into('<f', d, o, struct.unpack_from('<f', d, o)[0] * k); done += 1
    assert done == 2, done; return bytes(d)
# Million Stab's flurry stands a little to the side where the blade is: there for Vergil's right hand, here for V's left
FLURRY = SLASH[5]
def mirrored(d):
    d = bytearray(d); PLACE = 64
    for nm, a, b in layers(d):
        x, y, z, u, v, w, *size = struct.unpack_from('<9f', d, a + PLACE); assert size == [1, 1, 1] and v == w == 0, nm
        struct.pack_into('<f', d, a + PLACE, 0.0 - x)
    return swap(bytes(d), 'R_WeaponHand', 'L_WeaponHand')
# In it are copies of the blade as ghosts: a mesh whose colour is not in the layer but in two values of its material (EmissiveColor_Low and _High, named by their hash; four numbers each), which the script's tint does not reach.
# 4: violet, and a colour of the player's own. (0.2, 0.06, 1.0), as dark as the blade, was too dark; this is K's pick of three, with the streaks' light
GHOSTS = {'2': (0.659, 0.196, 0.988), '3': (0.988, 0.196, 0.976), '4': (0.32, 0.14, 1.0), '5': (0.5, 0.42, 1.0)}      # 5: V's 4212ff, a step brighter
STREAKS = 1.4
# Its light on the floor has a colour of the layer and one over time (PtColor), which the script's tint doesn't reach: both as all of V's own lights have it
LAMP, OF_V = 'ライト', bytes((177, 120, 255))
LIGHTS = {'5': bytes((201, 160, 245))}      # v0.16.5: as V_LIGHT
TRIP_LIGHT = bytes((189, 140, 250))                      # v0.16.6, V's set: Round Trip's two lights (its blade's, 004_100; its swing's, 004_40) a step deeper: with c9a0f5 its floor stayed a little white where the waves' is right (K)
def relight(d, key):
    if key not in LIGHTS: return d
    d = bytearray(d)
    for nm, a, b in layers(d):
        if b'EffectLight5000' not in d[a:b]: continue
        for o in range(a, b - 2):
            if bytes(d[o:o + 3]) == LIGHTS[key]: d[o:o + 3] = TRIP_LIGHT
    return bytes(d)                   # V's set: on screen his lit cane lights the floor near white (glow / floor 1.90, 1.94, 1.96; ours with b178ff 1.87, 1.56, 1.97: K's screenshots), so his pale lavender cac1f8 (a hit spark of his)
def lamp(d, to=OF_V):
    d = bytearray(d); a, b = next((a, b) for nm, a, b in layers(d) if nm == LAMP)
    for blue in (bytes((0, 165, 255, 255)), bytes((0, 121, 255, 255))): assert d.count(blue, a, b) == 1, blue; o = d.find(blue, a, b); d[o:o + 3] = to
    return bytes(d)
# Over Drive's (003_11) has one, its light colour pale blue (163, 201, 214).
# Drive's wave has two lights under it, each with three blues: its own colour as a light (51, 183, 255), the layer's and one over time. The script's tint reaches none of them (K saw the first stay blue)
WAVE_LAMPS = 'ライト', 'ライト0'
def lamps(d, to=OF_V):                                             # a light's own colour (170) and its layer colour (447): Vergil's blue, whatever blue it is (003_11's layer colour is 10,78,134: missed in v0.15.1)
    d = bytearray(d); n = 0
    for nm, a, b in layers(d):
        if nm not in WAVE_LAMPS: continue
        for o in (a + 170, a + 447):
            q = d[o:o + 4]; assert q[3] == 255 and q[2] > q[1] and q[2] - q[0] >= 40, (nm, o - a, bytes(q).hex()); d[o:o + 3] = to; n += 1
        left = [o - a for o in range(a, b - 3) if not any(-4 < o - p < 4 for p in (a + 170, a + 447)) and d[o + 3] == 255 and d[o + 2] > d[o + 1] and d[o + 2] - d[o] >= 40 and d[o + 2] >= 120]
        assert not left, (nm, left)                       # no blue left in a light
    print('  lamps of the wave:', n); assert n; return bytes(d)
INNER = 'VFX/EffectEditer/EFD_Player/EFD_Weapon/EFD_wp08_001/efd_wp08_001_003_02.efx'      # the impact of Drive's wave, called by the wave's own effect
def brighter(d, key):
    d = bytearray(ghosts(d, GHOSTS[key]))
    for nm, a, b in layers(d):
        if nm != '指向性 放射': continue
        for _, offs in colours(d, a, b):
            for o in offs[:2]: top = max(d[o:o + 3]); d[o:o + 3] = bytes(round(c * min(STREAKS, 255 / top)) for c in d[o:o + 3])
    return bytes(d)
def ghosts(d, rgb):
    d = bytearray(d)
    for name in ('EmissiveColor_Low', 'EmissiveColor_High'):
        key = struct.pack('<I', murmur(name.encode())); assert d.count(key) == 1, name; o = d.find(key)
        assert struct.unpack_from('<I', d, o + 4)[0] == 0x10004 and struct.unpack_from('<f', d, o + 24)[0] == 1.0, name; struct.pack_into('<3f', d, o + 12, *rgb)
    return bytes(d)
def apart(d, rest):
    names, which, table = groups(d); t = dict(zip(which, table)); OURS_, NONE_, REST_ = (x + (AIR if OURS + AIR in t else '') for x in (OURS, NONE, REST)); rest = [names.index(x) for x in rest]; assert len(set(names)) == len(names); low = t[OURS_][1]
    new = {OURS_: [i for i in low if i not in rest], REST_: [i for i in low if i in rest], NONE_: sorted({*t[NONE_][1], *t[REST_][1]} - {*low})}
    return regroup(d, [(t[g][0], new.get(g, t[g][1])) for g in which])
# Shadow as the wave under Stinger: the effect of V's dodge with her to the right (container 1, "Shadow + V dodge, right"; 200_01 and 200_02 are only the turns of her sprint). He faces +Z in it
# and slides to -X; everything in it is turned by 90 degrees here so that he goes ahead. The dark trail on the floor is its layer of decals: painted one after the other where he was, 4 in 10 frames.
# He is more than twice as fast as in the dodge, so there is one per frame, and more flakes on the floor. One file per level of the move: the frame at which the dash ends.
DODGE, WAVE, ENDS = 'EFD_pl0200/efd_03_pl0200_100_01', 'UBW_colou4/efd_03_pl0200_100_01_%d', (19, 22)
def wave(d, end):
    d = bytearray(d); at = {nm: a for nm, a, _ in layers(d)}
    SPAWN, PLACE, OFF = 20, 64, 6                         # most particles, number x2, interval x2 (0: every frame), times x2, delay x2; x, y, z, angles, size; he sets off at this frame
    def put(nm, o, old, new):
        f = '<%d%s' % (len(old), 'f' if isinstance(old[0], float) else 'i'); now = struct.unpack_from(f, d, at[nm] + o)
        assert all(abs(x - y) < 1e-3 for x, y in zip(now, old)), (nm, o, now); struct.pack_into(f, d, at[nm] + o, *new)
    def change(nm, f, old, new):                          # where in a layer these values are
        x = struct.pack(f, *old); i = d.find(x, at[nm]); assert 0 <= i - at[nm] < 1200, nm; put(nm, i - at[nm], old, new)
    put('デカール', SPAWN, (4, 1, 1, 3, 3, 4, 4, 10, 10), (end - OFF, 1, 1, 0, 0, end - OFF, end - OFF, OFF + 1, OFF + 1))
    for nm, interval, times, delay, number in (('体　GPU', 1, 15, 5, 100), ('足　GPU', 1, 20, 5, 200), ('地面　GPU0', 0, 20, 0, 200)):
        put(nm, SPAWN, (1, 100, 100, interval, interval, times, times, delay, delay), (1, number, number, 0, 0, end - delay, end - delay, delay, delay))
        change(nm, '<2i', (100 * times, 1), (number * (end - delay), 1))             # TypeGpuBillboard: how many there may be
    put('摺り足煙', SPAWN, (10, 1, 1), (10, 0, 0))                                       # off: its dust is a cloud in one place; Vergil's goes along with the dash (the script)
    for nm in at:
        assert struct.unpack_from('<i', d, at[nm] + SPAWN)[0] > 0, nm                    # at most 0: the game builds no layer and then crashes on it. Off is a number of 0
        x, y, z, a, b, c, *size = struct.unpack_from('<9f', d, at[nm] + PLACE); assert size == [1, 1, 1] and a == c == 0, (nm, a, c, size)
        struct.pack_into('<6f', d, at[nm] + PLACE, z + 0.0, y, 0.0 - x, a, round((b + math.pi / 2 + math.pi) % (2 * math.pi) - math.pi, 4) + 0.0, c)
    return bytes(d)
BLADE = [range(400, 490), range(800, 870), range(12000, 12100), range(13000, 13100)]     # Force Edge; the 12000s and 13000s are boxes before him that help near hits
# Combo A uses the sets of Vergil's level 1: one hit per slash. At level 2 every slash hits twice, which makes the enemy twitch; a slash
# gets the damage and DT of those two hits together.
COMBO = {402: 18, 403: 20, 404: 14, 405: 16, 406: 18, 12001: 18, 12002: 20, 12003: 14, 12004: 16, 12005: 18}; COMBO_DAMAGE = 20
# Helm Breaker: the sets of level 1 with damage and DT of level 2: wind-up, drop, landing, the boxes of the first two; 853: the landing after more than 6 m
HELM = {454: (25, 105), 455: (25, 40), 456: (50, 56), 12061: (25, 105), 12062: (25, 40), 853: (75, 56)}
MARK = {3: 8, 8: 3, 4: 7, 7: 4, 5: 6, 6: 5}                                # HitMarkAngle, left and right exchanged
DIRECTION = {a: b for x in ((2, 8), (3, 7), (4, 6), (10, 16), (11, 15), (12, 14), (19, 25), (20, 24), (21, 23)) for a, b in (x, x[::-1])}      # AttackDir
DAMAGE, DT, NODIE_DYING = 1.0, 0.5, 0x4000001

def fields(R, d, b):
    """of an RSZ block: the object table, and per instance (type name, {field: (offset, type)})"""
    _, _, nobj, ninst, nud, _ = struct.unpack_from('<6I', d, b); io, do, uo = struct.unpack_from('<3Q', d, b + 24)
    objects = struct.unpack_from('<%di' % nobj, d, b + 48); user = {struct.unpack_from('<i', d, b + uo + 24 * k)[0] for k in range(nud)}
    pos, out = b + do, []; al = lambda p, a: (p + a - 1) // a * a
    for i in range(ninst):
        if i == 0: out.append(('', {})); continue
        t = R['%x' % struct.unpack_from('<I', d, b + io + 8 * i)[0]]; f = {}
        for e in ([] if i in user else t['fields']):
            n = 1
            if e['array']: pos = al(pos, 4); n, = struct.unpack_from('<I', d, pos); pos += 4
            for _ in range(n):
                pos = al(pos, e['align'])
                if e['type'] in ('String', 'Resource'): pos += 4 + 2 * struct.unpack_from('<I', d, pos)[0]
                else: f[e['name']] = (pos, e['type']); pos += e['size']
        out.append((t['name'], f))
    return objects, out

def colliders(d, R):
    d = bytearray(d); groups, _, _, sets = struct.unpack_from('<4i', d, 4); go, do, ro = struct.unpack_from('<3Q', d, 32)
    objects, inst = fields(R, d, do); text = lambda o: d[o:d.index(b'\0\0\0', o) + 1].decode('utf-16le')
    left = None; moved = hits = 0; G = [(struct.unpack_from('<i', d, go + 0x50 * g + 32)[0], struct.unpack_from('<Q', d, go + 0x50 * g + 40)[0]) for g in range(groups)]
    for n, so in G:                                          # where the name L_WeaponHand is
        for k in range(n):
            name, = struct.unpack_from('<Q', d, so + 0xA0 * k + 48)
            if d[name:name + 26] == 'L_WeaponHand\0'.encode('utf-16le'): left = name, struct.unpack_from('<I', d, so + 0xA0 * k + 64)[0]
    for i in range(sets):
        sid, g = struct.unpack_from('<2i', d, ro + 0x30 * i)
        if not any(sid in r for r in BLADE): continue
        n, so = G[g]
        for k in range(n):
            o = so + 0xA0 * k; name, = struct.unpack_from('<Q', d, o + 48)
            if d[name:name + 26] == 'R_WeaponHand\0'.encode('utf-16le'): struct.pack_into('<Q', d, o + 48, left[0]); struct.pack_into('<I', d, o + 64, left[1]); moved += 1
        kind, f = inst[objects[i]]
        if kind != 'app.AttackUserData': continue                # only checks for a target, as Stinger's
        for key, k in (('DamageValue', DAMAGE), ('DevilTriggerAdd', DT)):
            o = f[key][0]; struct.pack_into('<f', d, o, struct.unpack_from('<f', d, o)[0] * k)
        if sid in COMBO:
            struct.pack_into('<f', d, f['DamageValue'][0], COMBO_DAMAGE * DAMAGE); struct.pack_into('<f', d, f['DevilTriggerAdd'][0], COMBO[sid] * 2 * DT)
        if sid in HELM: [struct.pack_into('<f', d, f[key][0], x * k) for key, x, k in zip(('DamageValue', 'DevilTriggerAdd'), HELM[sid], (DAMAGE, DT))]
        for key, swap_ in (('HitMarkAngle', MARK), ('AttackDir', DIRECTION)):
            o = f[key][0]; v, = struct.unpack_from('<i', d, o); struct.pack_into('<i', d, o, swap_.get(v, v))
        o = f['AttackFlag'][0]; struct.pack_into('<Q', d, o, struct.unpack_from('<Q', d, o)[0] | NODIE_DYING); hits += 1
    print('  %d hits, %d shapes moved to the left hand' % (hits, moved)); return bytes(d)

def nero(d, R):
    d = bytearray(d); sets, = struct.unpack_from('<i', d, 16); do, ro = struct.unpack_from('<2Q', d, 40); objects, inst = fields(R, d, do); done = set()
    for i in range(sets):
        sid, = struct.unpack_from('<i', d, ro + 0x30 * i)
        if sid not in NERO_SETS: continue
        kind, f = inst[objects[i]]; assert kind == 'app.AttackUserData'; now, = struct.unpack_from('<f', d, f['DamageValue'][0]); assert now == NERO_SETS[sid], (sid, now)
        struct.pack_into('<f', d, f['DamageValue'][0], now * NERO_DAMAGE); o = f['DevilTriggerAdd'][0]; struct.pack_into('<f', d, o, struct.unpack_from('<f', d, o)[0] * DT)
        o = f['AttackFlag'][0]; struct.pack_into('<Q', d, o, struct.unpack_from('<Q', d, o)[0] | NODIE_DYING); done.add(sid)
    assert done == set(NERO_SETS), done
    where = {struct.unpack_from('<i', d, ro + 0x30 * i)[0]: i for i in range(sets)}
    for pair, (much, mark, way) in SWUNG.items():
        for sid in pair:
            f = inst[objects[where[sid]]][1]; struct.pack_into('<f', d, f['DamageValue'][0], much); struct.pack_into('<f', d, f['DevilTriggerAdd'][0], much * GIVES); struct.pack_into('<i', d, f['HitMarkAngle'][0], mark)
            if sid == pair[1]: struct.pack_into('<i', d, f['AttackDir'][0], way)
    # With Roulette Spin bought the Aerial Combo builds all of Nero's DT (K). For that his Exceed sets, which V has no use for, get the numbers of the normal ones; their blade as wide as the normal one's
    sid = [struct.unpack_from('<2i', d, ro + 0x30 * i) for i in range(sets)]; at = {s: (i, g) for i, (s, g) in enumerate(sid)}; go, = struct.unpack_from('<Q', d, 32)
    for a, b in NERO_FULL.items():
        (i, g), (k, h) = at[a], at[b]; f, t = inst[objects[i]][1], inst[objects[k]][1]
        for key, (o, kind) in f.items():
            if kind in ('F32', 'S32', 'U32', 'U64', 'Bool'): size = {'U64': 8, 'Bool': 1}.get(kind, 4); d[t[key][0]:t[key][0] + size] = d[o:o + size]
        o = t['DevilTriggerAdd'][0]; struct.pack_into('<f', d, o, struct.unpack_from('<f', d, o)[0] / DT)
        x, y = (struct.unpack_from('<Q', d, go + 0x50 * n + 40)[0] for n in (g, h))
        for n in range(3):
            p, q = x + 0xA0 * n, y + 0xA0 * n; assert struct.unpack_from('<I', d, p + 64) == struct.unpack_from('<I', d, q + 64); d[q + SPHERE:q + SPHERE + 16] = d[p + SPHERE:p + SPHERE + 16]
    return bytes(d)

# The thrown blade of Round Trip is a thing of its own (a shell) with its own prefab, state machine, hits and effects. Ours is a copy, one per colour: half of his DT and no killing, as everywhere; RoundTripDeleteEffect switched off
# in the state machine, as it asks for Vergil (the script shows the end); his hits by concentration (SetRequestColliderConcentRateSwitch) do nothing without Vergil, so the script asks for those of level 0.
TRIP = 'shl08_002_roundtrip'; OWN = 'ubw_trip%s_roundtrip'
DRIVE, WAVES_ = 'shl08_003_drive', 'ubw_trip%s_drive'
OVER, BIG, BANG = 'shl08_004_overdrive', 'ubw_trip%s_overdrive', 'shl08_004_overdrive_explosion'      # Over Drive's wave, and the explosion it makes at its end: one copy, it has no effects      # Drive's wave the same way; nothing in its state machine has to be switched off, so that stays the game's own file
SHELLS = dict(prefab='Prefab/Character/Player/Shell/%s.pfb', rcol='Collision/CharacterCollider/Shell/%s.rcol', fsm='Animation/Shell/%s.fsmv2')
def shell_hits(d, R):
    d = bytearray(d); do, = struct.unpack_from('<Q', d, 40); n = 0
    for kind, f in fields(R, d, do)[1]:
        if kind != 'app.AttackUserData': continue
        o = f['DevilTriggerAdd'][0]; struct.pack_into('<f', d, o, struct.unpack_from('<f', d, o)[0] * DT); o = f['DamageValue'][0]; struct.pack_into('<f', d, o, struct.unpack_from('<f', d, o)[0] * DAMAGE)
        o = f['AttackFlag'][0]; struct.pack_into('<Q', d, o, struct.unpack_from('<Q', d, o)[0] | NODIE_DYING); n += 1
    assert n; return bytes(d)
def switched_off(d, R, action):
    d = bytearray(d); o = d.find(b'RSZ\0'); n = 0
    while o >= 0:
        for kind, f in fields(R, d, o)[1]:
            if kind == action: assert d[f['v0_Enabled'][0]] == 1; d[f['v0_Enabled'][0]] = 0; n += 1
        o = d.find(b'RSZ\0', o + 4)
    assert n == 1, (action, n); return bytes(d)
# The throw's dust and wave (4-2200): one layer of it is blue and the rest is dust, in no groups; so the blue one gets V's violet in the file and nothing of it is coloured by the script
GUST, VIOLET = 'VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl800_300_00.efx', 259
# what gathers along the blade before the throw (4-50001), all of it blue; on the hand that has the blade
GATHER = 'VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_004_100.efx'

def without_last_component(d):
    """a prefab with one GameObject: its last component dropped from the tables"""
    d = bytearray(d); b, = struct.unpack_from('<Q', d, 0x20); n, = struct.unpack_from('<I', d, b + 8); c, = struct.unpack_from('<I', d, 0x30)
    assert d[b:b + 4] == b'RSZ\0' and n == c + 1; struct.pack_into('<I', d, b + 8, n - 1); struct.pack_into('<I', d, 0x30, c - 1); return bytes(d)

if __name__ == '__main__':
    src, out = sys.argv[1:3]; R = json.load(open(sys.argv[3])); read = lambda p, v: open(native(src, p, v), 'rb').read()
    write(out, RCOL.replace('pl0800', 'pl0200_UBW_Mirage'), '.10', colliders(read(RCOL, '.10'), R))
    write(out, NERO.replace('pl0000', 'pl0200_UBW_Nero'), '.10', nero(read(NERO, '.10'), R))
    write(out, SHELLS['fsm'] % OWN % 0, '.30', switched_off(read(SHELLS['fsm'] % TRIP, '.30'), R, 'app.fsm2.shell.RoundTripDeleteEffect')); thrown = []
    bang = BANG.replace('shl08_004', 'ubw_trip0'); write(out, SHELLS['rcol'] % bang, '.10', shell_hits(read(SHELLS['rcol'] % BANG, '.10'), R))
    write(out, SHELLS['prefab'] % bang, '.16', swap(read(SHELLS['prefab'] % BANG, '.16'), SHELLS['rcol'] % BANG, SHELLS['rcol'] % bang))
    for his, own, kinds in ((TRIP, OWN, ('rcol', 'fsm')), (DRIVE, WAVES_, ('rcol',)), (OVER, BIG, ('rcol',))):
        write(out, SHELLS['rcol'] % own % 0, '.10', shell_hits(read(SHELLS['rcol'] % his, '.10'), R)); d = read(SHELLS['prefab'] % his, '.16')
        for kind in kinds: d = swap(d, SHELLS[kind] % his, SHELLS[kind] % own % 0)
        if his == OVER: d = swap(d, SHELLS['prefab'] % BANG, SHELLS['prefab'] % bang)
        around, = [p for p in paths(d, '.pfb') if p.startswith(EPV)]; write(out, SHELLS['prefab'] % own % 0, '.16', d); thrown.append((own, d, around))
    blade = read(PREFAB, '.16'); b, = struct.unpack_from('<Q', blade, 0x20); objects, inst = fields(R, blade, b); assert inst[objects[-1]][0] == 'app.WeaponForceEdge'
    blade = without_last_component(blade); top, = [p for p in paths(blade, '.pfb') if p.startswith(EPV)]
    write(out, PREFAB.replace('wp08_001', 'ubw_mir0'), '.16', blade)
    for name in COME:
        path = 'VFX/EffectEditer/EFD_Player/' + name + '.efx'; d = recolour(read(path, '.1769672'), None, leave=('上昇dis',))[0]         # its distortion has no colour to change
        write(out, path.replace(name.split('/')[0], 'UBW_colou4', 1), '.1769672', dim(d, LIGHT))
    folder = 'VFX/EffectEditer/EFD_Player/%s.efx'; 
    taper.maps(src, out)                                     # and in Vergil's own blue, whose effects are his files otherwise: the two waves with their ends run out (build/taper.py)
    for own, prefab, around in thrown[1:]:
        d = read(around, '.16')
        for sub in paths(d, '.pfb'):
            s = read(sub, '.16') if sub.startswith(EPV) else ''; mine = [fx for fx in (paths(s, '.efx') if s else ()) if fx.endswith(('_003_10.efx', '_003_11.efx'))]
            if not mine: continue
            for fx in mine: new = fx.replace('EFD_wp08_001', 'UBW_colour_0'); write(out, new, '.1769672', taper.tapered(read(fx, '.1769672'))); s = swap(s, fx, new)
            write(out, sub.replace(EPV, EPV.replace('EPV_wp08_001', 'EPV_UBW_mir0')), '.16', s); d = swap(d, sub, sub.replace(EPV, EPV.replace('EPV_wp08_001', 'EPV_UBW_mir0')))
        to = around.replace(EPV, EPV.replace('EPV_wp08_001', 'EPV_UBW_mir0')); write(out, to, '.16', d); write(out, SHELLS['prefab'] % own % 0, '.16', swap(prefab, around, to))
    for i, end in enumerate(ENDS): write(out, folder % WAVE % (i + 1), '.1769672', wave(read(folder % DODGE, '.1769672'), end))
    for path in SLASH:                                       # Vergil's own blue
        d = read(path, '.1769672'); d = mirrored(d) if path == FLURRY else d; d = apart(d, plain(d)); write(out, path.replace('EFD_pl0800', 'UBW_colou0'), '.1769672', lighter(d) if path == SLASH[0] else d)
    ours = lambda path, key: 'VFX/EffectEditer/EFD_Player/UBW_colou%s/%s' % (key, path.rsplit('/', 1)[1])
    for path in (*NERO_FX, GUST, GATHER): write(out, ours(path, '0'), '.1769672', read(path, '.1769672'))
    for key, hue in COLOURS.items():
        for path in NERO_FX: write(out, ours(path, key), '.1769672', recolour(read(path, '.1769672'), hue)[0])
        write(out, ours(GATHER, key), '.1769672', relight(recolour(read(GATHER, '.1769672'), hue)[0], key)); d = read(GUST, '.1769672'); write(out, ours(GUST, key), '.1769672', recolour(d, hue or VIOLET, leave=plain(d))[0])
        def effect(path):
            d = read(path, '.1769672'); d = mirrored(d) if path == FLURRY else d; rest = plain(d) if path in SLASH else (); d, rest = (lamp(d, LIGHTS.get(key, OF_V)), [*rest, LAMP]) if path == FLURRY else (d, rest); was = d; d, n = recolour(d, hue, leave=rest)
            if path in SLASH[1:]: d, flames = unfire(was, d); d = dim(d, LIGHT, flames, FLAME)
            if path == FLURRY: d = relight(brighter(d, key), key)
            d = apart(d, rest) if path in SLASH else d; folder, name = path.rsplit('/', 1); last = folder.rsplit('/', 1)[1]
            if not n: return path
            new = folder[:-len(last)] + ('UBW_colour' + '_' * 20)[:len(last) - 1] + key + '/' + name; write(out, new, '.1769672', lighter(d) if path == SLASH[0] else d); return new
        epv = EPV.replace('EPV_wp08_001', 'EPV_UBW_mir' + key); d = read(top, '.16')
        for sub in paths(d, '.pfb'):
            if not sub.startswith(EPV): continue             # the hits of Dante's scabbard effects stay as they are
            s = read(sub, '.16')
            for fx in paths(s, '.efx'): s = swap(s, fx, effect(fx))
            write(out, sub.replace(EPV, epv), '.16', s); d = swap(d, sub, sub.replace(EPV, epv))
        write(out, top.replace(EPV, epv), '.16', d); print('  colour', key, *(effect(p).rsplit('/', 2)[1:] for p in SLASH))
        write(out, PREFAB.replace('wp08_001', 'ubw_mir' + key), '.16', swap(blade, top, top.replace(EPV, epv)))
        for own, prefab, around in thrown:
            d = read(around, '.16')                                  # the thrown one's effects: what isn't blue goes to group 2 there, too, which the script asks for uncoloured
            for sub in paths(d, '.pfb'):
                if not sub.startswith(EPV) or 'CharacterHit' in sub: continue      # the common hits, Nero's: as they are
                s = read(sub, '.16')
                for fx in paths(s, '.efx'):
                    was = read(fx, '.1769672'); rest = plain(was) if fx.endswith('_004_02.efx') else ()
                    if fx.endswith(('_003_10.efx', '_003_11.efx')): was, rest = lamps(taper.tapered(was), LIGHTS.get(key, OF_V)), list(WAVE_LAMPS)    # in one piece, tinted whole (K's pick of v0.14.1: taken apart, its back was cut off)
                    inner, x = INNER in paths(was, '.efx'), None
                    if inner:                                         # what it plays at the hit is a file of its own: sparks, flash, light. The tint reaches it (K, v0.14.1), so for the custom colour it is grey, as the rest: violet in the file and the tint on it made the sparks' white core violet (K)
                        mine = INNER.replace('EFD_wp08_001', 'UBW_colour_' + key); write(out, mine, '.1769672', recolour(read(INNER, '.1769672'), hue)[0]); was = swap(was, INNER, mine)
                    if rest:
                        x = recolour(was, 'VD' if hue == 'VW' and fx.endswith(('_003_10.efx', '_003_11.efx')) else hue, leave=rest)[0]
                        if fx.endswith('_003_11.efx'): x, flames = unfire(was, x); x = dim(x, LIGHT, flames, FLAME)      # its smoke and dust have light 50-100: violet that bright loses its blue at the top and is pink (K, v0.15.0)
                        elif not fx.endswith('_003_10.efx'): x = apart(x, rest)
                        folder, name = fx.rsplit('/', 1); last = folder.rsplit('/', 1)[1]; new = folder[:-len(last)] + ('UBW_colour' + '_' * 20)[:len(last) - 1] + key + '/' + name; write(out, new, '.1769672', x)
                    elif any(b for b in plain(was)) and len(plain(was)) == len(layers(was)): new = fx      # dust
                    else: new = effect(fx)
                    s = swap(s, fx, new)
                write(out, sub.replace(EPV, epv), '.16', s); d = swap(d, sub, sub.replace(EPV, epv))
            write(out, around.replace(EPV, epv), '.16', d); write(out, SHELLS['prefab'] % own % key, '.16', swap(prefab, around, around.replace(EPV, epv)))
