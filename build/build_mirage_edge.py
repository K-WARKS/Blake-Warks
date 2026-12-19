"""Build the blade of V's Mirage Edge: colliders, prefab and effects, from Vergil's.
usage: python3 build_mirage_edge.py <folder with the extracted natives/> <out natives/ folder> <rszdmc5.json>

Colliders: pl0800.rcol with the blade's hits moved from R_WeaponHand to L_WeaponHand (where V has the blade), the slash marks and knock directions
mirrored, 75 % of the damage, half the DT, and the flags NoDie | DyingEnable: they weaken but never kill. The script gives it to V as a second set beside his own file.
Prefab: Vergil's weapon without its WeaponForceEdge component, which needs Vergil; one per colour, with recoloured copies of its effects,
made like those of the canes (build_sword_colours.py). Colour 0 keeps Vergil's blue. The blade's own material is coloured by the script."""
import json, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_sword_colours import COLOURS, dim, groups, murmur, native, paths, recolour, regroup, swap, write
RCOL = 'Collision/CharacterCollider/Player/pl0800.rcol'
PREFAB = 'Prefab/Character/Player/Weapon/wp08_001_forceedge.pfb'
EPV = 'VFX/EffectProvider/EPV_Player/EPV_Weapon/EPV_wp08_001/'
SLASH = ['VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_004_%s.efx' % n for n in ('10', '20', '102')]     # trail, thrust, thrust's wind-up
# what may be seen when the blade appears, in grey for the script to colour. All of them until K has picked.
COME = ['EFD_%s/efd_03_%s' % (a, n) for a, n in [('pl0200', 'pl0200_' + x) for x in (
    '1000_00 000_01 002_04 600_06 000_00 000_03 020_00 020_01 010_00 010_01 500_10 030_00 200_00 002_00 002_02 002_05 002_12 002_11 002_08 002_06 '
    '001_00 001_02 001_03 400_00 400_01 400_02 500_00 600_00 600_05 600_01 600_03').split()] + [('pl0800', x) for x in ('pl0800_000_02', 'pl0800_200_40', 'pl0800_200_39', 'pl800_2000_06')]]
LIGHT = 12.0                                             # as bright as a layer of those may be; some have 100 and more
# the thrust's wind-up: its smoke is white for Vergil, so it must not be coloured. It goes into the group of level 2, which the script asks for
# on its own, uncoloured; what was in there goes to level 0, which nothing asks for (a layer in no group would always play).
WIND, NONE, OURS, DUST = '004_102', '人_集中0', '人_集中1', '人_集中2'
SMOKE = ('集中0,1 放射状 煙', '集中0,1 足煙', '集中0,1 黒 煙 後ろへ', '集中１用 足煙', '集中0,1  煙 後ろへ')
def apart(d):
    names, which, table = groups(d); t = dict(zip(which, table)); smoke = [names.index(x) for x in SMOKE]; assert all(i in t[OURS][1] for i in smoke)
    new = {NONE: t[NONE][1] + [i for i in t[DUST][1] if i not in t[NONE][1]], OURS: [i for i in t[OURS][1] if i not in smoke], DUST: smoke}
    return regroup(d, [(t[g][0], new[g]) for g in which])
BLADE = [range(400, 480), range(800, 870), range(12000, 12100), range(13000, 13100)]     # Force Edge; the 12000s and 13000s are boxes before him that help near hits
# Combo A uses the sets of Vergil's level 1: one hit per slash. At level 2 every slash hits twice, which makes the enemy twitch; a slash
# gets the damage and DT of those two hits together.
COMBO = {402: 18, 403: 20, 404: 14, 405: 16, 406: 18, 12001: 18, 12002: 20, 12003: 14, 12004: 16, 12005: 18}; COMBO_DAMAGE = 20
# Helm Breaker: the sets of level 1 with damage and DT of level 2: wind-up, drop, landing, the boxes of the first two; 853: the landing after more than 6 m
HELM = {454: (25, 105), 455: (25, 40), 456: (50, 56), 12061: (25, 105), 12062: (25, 40), 853: (75, 56)}
MARK = {3: 8, 8: 3, 4: 7, 7: 4, 5: 6, 6: 5}                                # HitMarkAngle, left and right exchanged
DIRECTION = {a: b for x in ((2, 8), (3, 7), (4, 6), (10, 16), (11, 15), (12, 14), (19, 25), (20, 24), (21, 23)) for a, b in (x, x[::-1])}      # AttackDir
DAMAGE, DT, NODIE_DYING = 0.75, 0.5, 0x4000001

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

def without_last_component(d):
    """a prefab with one GameObject: its last component dropped from the tables"""
    d = bytearray(d); b, = struct.unpack_from('<Q', d, 0x20); n, = struct.unpack_from('<I', d, b + 8); c, = struct.unpack_from('<I', d, 0x30)
    assert d[b:b + 4] == b'RSZ\0' and n == c + 1; struct.pack_into('<I', d, b + 8, n - 1); struct.pack_into('<I', d, 0x30, c - 1); return bytes(d)

if __name__ == '__main__':
    src, out = sys.argv[1:3]; R = json.load(open(sys.argv[3])); read = lambda p, v: open(native(src, p, v), 'rb').read()
    write(out, RCOL.replace('pl0800', 'pl0200_UBW_Mirage'), '.10', colliders(read(RCOL, '.10'), R))
    blade = read(PREFAB, '.16'); b, = struct.unpack_from('<Q', blade, 0x20); objects, inst = fields(R, blade, b); assert inst[objects[-1]][0] == 'app.WeaponForceEdge'
    blade = without_last_component(blade); top, = [p for p in paths(blade, '.pfb') if p.startswith(EPV)]
    write(out, PREFAB.replace('wp08_001', 'ubw_mir0'), '.16', blade)
    for name in COME:
        path = 'VFX/EffectEditer/EFD_Player/' + name + '.efx'; d = recolour(read(path, '.1769672'), None, leave=('上昇dis',))[0]         # its distortion has no colour to change
        write(out, path.replace(name.split('/')[0], 'UBW_colou4', 1), '.1769672', dim(d, LIGHT))
    for key, hue in COLOURS.items():
        def effect(path):
            grey = hue is None and WIND in path; d, n = recolour(read(path, '.1769672'), hue, leave=SMOKE); d = apart(d) if grey else d; folder, name = path.rsplit('/', 1); last = folder.rsplit('/', 1)[1]
            if not n: return path
            new = folder[:-len(last)] + ('UBW_colour' + '_' * 20)[:len(last) - 1] + key + '/' + name; write(out, new, '.1769672', d); return new
        epv = EPV.replace('EPV_wp08_001', 'EPV_UBW_mir' + key); d = read(top, '.16')
        for sub in paths(d, '.pfb'):
            if not sub.startswith(EPV): continue             # the hits of Dante's scabbard effects stay as they are
            s = read(sub, '.16')
            for fx in paths(s, '.efx'): s = swap(s, fx, effect(fx))
            write(out, sub.replace(EPV, epv), '.16', s); d = swap(d, sub, sub.replace(EPV, epv))
        write(out, top.replace(EPV, epv), '.16', d); print('  colour', key, *(effect(p).rsplit('/', 2)[1:] for p in SLASH))
        write(out, PREFAB.replace('wp08_001', 'ubw_mir' + key), '.16', swap(blade, top, top.replace(EPV, epv)))
