"""Knightfall's effects where the boss's own don't fit as they are, all out of the game's files:
- no red petals, anywhere (K: "they just add to the sparkly feel instead of the speedy dangerous snappy knight feel"): one layer in eight of his effects;
- his dust is made for a camera far off: it is gone within 3 metres of it and whole from 6 on, and ours is about 5 behind the horse. So K saw "tiny little puffs". Near limits of NEAR in all of his ground effects;
- a list of ours for the gallop (the horse's number 300): 0 the plume behind him (from his skid), 1 the burst when he breaks into it (the kick of his hind hooves, his landing, the players' stab into the ground), 2 and 3 the players' sprint (wind, and the blur of the picture), at once instead of after a third of a second, its orange glow blue, 10 to 13 each hoof as it comes down (his own kick-up, and Stinger's dust and stones): right and left in front, right and left behind;
- the trails of the two slashes, tilted with the sword arm, which the script swings outward (OUT): the list places them where the boss's own slash goes (ger_trail.py: 18 and 7 degrees off his blade's plane).
usage: python3 build/build_knightfall_effects.py <folder with the extracted natives/> <out folder> <rszdmc5.json>      (after it build_knightfall_prefab.py, whose containers name these lists)"""
import json, math, struct, sys
import numpy as np
from build_sword_colours import native, write, layers
from build_knightfall_prefab import tree, pack, EPV, OURS
EFD, VERSION, MADE = 'VFX/EffectEditer/EFD_', '.1769672', 'VFX/EffectEditer/EFD_Player/UBW_Knightfall/efd_03_ubw_knightfall_'
HORSE, KNIGHT, MAN = EPV + 'EPV_em5500/epvs_em5500_', EPV + 'EPV_em5501_00/epvs_em5501_00_', 'VFX/EffectProvider/EPV_Player/EPV_plcommon/epvs_plcommon_dash_00.pfb'
PETALS, SPAWN, PLACE = 'はなびらGPU', 20, 64          # Spawn: most, number x2, interval x2, times x2, delay x2; place, angles, size
OUT, SPAN = 30.0, 2.0                                    # OUT as in src/knightfall.lua; the horse is half the boss's size, so at 2 an effect of his is as big as in his fight
SLASHES = {0: (1095, (-0.65, 1.26, -0.05)), 1: (41, (-0.52, 1.14, -0.24))}      # element of his list: motion, his right shoulder at the blow (ger_trail.py)

KIND = {'place': 7, 'sprite': 15, 'stone': 17, 'growth': 42, 'life': 44, 'shade': 58, 'near': 69}      # an attribute is its kind, its own number, its values; the numbers of a layer lie close together
NEAR = 1.5, 3.5                                          # metres from the camera: from where on, and from where wholly

class Effect:
    def __init__(s, d): s.d = bytearray(d); s.at = {nm: (a, e) for nm, a, e in layers(d) if nm != 'Root'}
    def find(s, nm, kind):
        a, e = s.at[nm]; own, = struct.unpack_from('<I', s.d, a + 16); hits = [p + 8 for p in range(a + 48, e - 12) if struct.unpack_from('<I', s.d, p)[0] == KIND[kind] and abs(struct.unpack_from('<I', s.d, p + 4)[0] - own) <= (999 if kind == 'near' else 14)]
        if kind == 'near': hits = [p for p in hits if struct.unpack_from('<2f', s.d, p + 8) == (100.0, 120.0)]
        assert len(hits) == 1 or kind == 'near' and not hits, (nm, kind, hits); return hits[0] if hits else None
    def put(s, nm, kind, i, old, new):                   # old: what has to be there
        o = s.find(nm, kind) + 4 * i; f = '<%d%s' % (len(old), 'f' if isinstance(old[0], float) else 'i'); now = struct.unpack_from(f, s.d, o); assert all(abs(x - y) < 1e-3 for x, y in zip(now, old)), (nm, kind, now); struct.pack_into(f, s.d, o, *new)
    def spawn(s, nm, *v): o = s.at[nm][0] + SPAWN; assert struct.unpack_from('<i', s.d, o)[0] > 0 and v[0] > 0; struct.pack_into('<%di' % len(v), s.d, o, *v)
    def off(s, *names):
        for nm in names: o = s.at[nm][0] + SPAWN; assert struct.unpack_from('<i', s.d, o)[0] > 0; struct.pack_into('<2i', s.d, o + 4, 0, 0)      # a number of 0; at most 0 crashes the game
        return s
    def close(s):
        for nm in s.at:
            o = s.find(nm, 'near')
            if o and struct.unpack_from('<f', s.d, o)[0] > NEAR[0]: struct.pack_into('<2f', s.d, o, *NEAR)
        return s
def bare(d): e = Effect(d); return bytes(e.off(*(nm for nm in e.at if nm == PETALS)).d)
def clean(d): return bytes(Effect(bare(d)).close().d)
def plume(d):                                            # his skid's, twice as thick, without its flames, its sparks and the shaking picture, from under his hind legs
    e = Effect(clean(d)).off('カメラシェイク小', '炎', 'GPU'); SMOKE, STONES = 'けむり', '小石'
    for nm in (SMOKE, STONES): e.put(nm, 'place', 2, (2.0,), (-0.5,))
    e.spawn(SMOKE, 90, 3, 3, 2, 3, 0, 0, 0, 0); e.put(SMOKE, 'sprite', 8, (1.4, 0.3), (2.0, 0.6)); e.put(SMOKE, 'growth', 0, (0.1,), (0.13,)); e.put(SMOKE, 'life', 2, (0, 5, 35, 50), (4, 8, 40, 60)); e.put(SMOKE, 'shade', 0, (0.65,), (0.9,))
    e.spawn(STONES, 60, 4, 5, 2, 2, 0, 0, 0, 0); e.put(STONES, 'stone', 25, (0.25, 0.06), (0.30, 0.14)); return bytes(e.d)
def hoof(d):
    e = Effect(clean(d)); e.spawn('けむり', 2, 2, 2); e.put('けむり', 'sprite', 8, (1.2, 0.3), (1.7, 0.5)); e.put('けむり', 'life', 4, (20, 25), (30, 42)); e.spawn('小石', 7, 5, 7); e.put('小石', 'stone', 25, (0.17, 0.003), (0.26, 0.12)); return bytes(e.d)
def land(d): e = Effect(clean(d)); e.spawn('けむり', 9, 9, 9); e.put('けむり', 'sprite', 8, (2.0, 0.3), (2.6, 0.6)); e.spawn('小石', 18, 6, 6); e.put('小石', 'stone', 25, (0.25, 0.1), (0.32, 0.16)); return bytes(e.d)
def sprint(d):
    d = bytearray(d); first = 20
    for nm, a, _ in layers(d): t = struct.unpack_from('<2i', d, a + SPAWN + 28); assert min(t) >= first, (nm, t); struct.pack_into('<2i', d, a + SPAWN + 28, *(x - first for x in t))
    o = d.find(bytes.fromhex('ff8731b3')); return d if o < 0 else d[:o] + bytes.fromhex('3187ffb3') + d[o + 4:]
def turn(axis, deg): c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); i, j = ((1, 2), (2, 0), (0, 1))[axis]; m = np.eye(3); m[i, i] = m[j, j] = c; m[i, j], m[j, i] = -s, s; return m
def tilted(f, at):                                       # angles are turned about z first, then x, then y (RotationOrder 2; the other five orders miss his blade by 25 to 84 degrees)
    x, y, z, _ = struct.unpack('<4f', f['Rotation']); o = np.array(struct.unpack('<4f', f['Offset'])[:3]); assert f['RotationOrder'] == struct.pack('<i', 2); t = turn(2, -OUT); m = t @ turn(1, y) @ turn(0, x) @ turn(2, z); s = np.array(at)
    a = [math.degrees(v) for v in (math.asin(-m[1, 2]), math.atan2(m[0, 2], m[2, 2]), math.atan2(m[1, 0], m[1, 1]))]; f['Rotation'] = struct.pack('<4f', *a, 0.0); f['Offset'] = struct.pack('<4f', *(s + t @ (o - s)), 0.0)
    assert np.allclose(turn(1, a[1]) @ turn(0, a[0]) @ turn(2, a[2]), m, atol=1e-6)
def size(x): return struct.pack('<4f', x, x, x, 0.0)

def build(src, out, R):
    game = lambda p, v='.16': open(native(src, p, v), 'rb').read(); E0, E1, MOVE = 'Enemy/EFD_em5500/efd_03_em5500_', 'Enemy/EFD_em5501_00/efd_03_em5501_00_', 'Common/EFD_Move/efd_03_move_'
    def efx(name, path, change): write(out, MADE + name + '.efx', VERSION, change(game(EFD + path + '.efx', VERSION))); return MADE + name + '.efx'
    wave, ends = efx('wave', E1 + '202_00', bare), efx('wave_end', E1 + '202_01', bare); wind, blur = (efx(n, 'Player/EFD_plcommon/efd_03_plcom_000_0%d' % k, sprint) for n, k in (('wind', 4), ('blur', 5)))
    trail, each, down, stones, stab = efx('plume', E0 + '102_03', plume), efx('hoof', E0 + '102_02', hoof), efx('land', E0 + '102_00', land), efx('stones', MOVE + '003_01', clean), efx('stab', MOVE + '004_01', clean)
    def listed(path): gos, ver = tree(game(path), R); e = gos[0][2][-1].f; return gos, ver, e, {struct.unpack('<i', x.f['ID'])[0]: x for x in e['Elements']}
    def put(x, path, **more): x = x.copy(); x.f['v0'] = [path + '\0']; x.f.update(more); return x
    def save(name, gos, ver): write(out, OURS + name + '.pfb', '.16', pack(gos, ver, R))
    gos, ver, e, ground = listed(HORSE + 'basic_mot_00.pfb'); N, file = lambda i: struct.pack('<i', i), lambda x: x.f['v0'][0].rstrip('\0')
    own = {p: efx('ground_' + p[-6:-4], p[len(EFD):-4], clean) for p in dict.fromkeys(file(x) for x in e['Elements'])}; e['Elements'] = [put(x, own[file(x)]) for x in e['Elements']]; save('_ground', gos, ver)
    _, _, _, man = listed(MAN); feet = [(10, 2, 'R_MiddleF2'), (11, 1, 'L_MiddleF2'), (12, 2, 'R_Toe'), (13, 1, 'L_Toe')]; kick = own[file(ground[7])]
    e['Elements'] = ([put(ground[5], trail, ID=N(0), Scale=size(SPAN))] + [put(x, p, ID=N(1), Scale=size(k)) for x, p, k in ((ground[7], kick, SPAN), (ground[4], down, SPAN), (ground[4], stab, 3.2))]
        + [put(man[0], wind, ID=N(2), Scale=size(3.2)), put(man[1], blur, ID=N(3), Scale=size(SPAN))] + [put(ground[k], p, ID=N(i), Scale=size(z), JointName=j + '\0') for i, k, j in feet for p, z in ((each, SPAN), (stones, 2.6))]); save('_gallop', gos, ver)
    gos, ver, e, rush = listed(KNIGHT + 'attack_prg_00.pfb'); e['Elements'] = [put(x, {0: wave, 1: ends}[i]) if i < 2 else x for i, x in rush.items()]; save('_rush', gos, ver)
    gos, ver, e, blades = listed(KNIGHT + 'attack_mot_00.pfb'); [tilted(blades[i].f, at) for i, (_, at) in SLASHES.items()]; save('_blades', gos, ver)

if __name__ == '__main__': build(sys.argv[1], sys.argv[2], json.load(open(sys.argv[3])))
