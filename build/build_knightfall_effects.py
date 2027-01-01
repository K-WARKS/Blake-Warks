"""Knightfall's effects where the boss's own don't fit as they are, all out of the game's files:
- without the red petals (K, v0.89.1: "pointless in this animation") whatever goes on at a gallop: dust, bow wave and its end, the kick of the hooves;
- a list of ours for the gallop (the horse's number 300): the dust of his skid, which is far thicker, at the boss's own size; the players' sprint (wind, and the blur of the picture), at once instead of after half a second, its orange glow blue;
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

def without(d, *names):
    d = bytearray(d); at = {nm: a for nm, a, _ in layers(d)}
    for nm in names: assert struct.unpack_from('<i', d, at[nm] + SPAWN)[0] > 0; struct.pack_into('<2i', d, at[nm] + SPAWN + 4, 0, 0)      # a number of 0; at most 0 crashes the game
    return d
def skid(d):                                             # under him, not two metres ahead, and the picture doesn't shake
    d = without(d, PETALS, 'カメラシェイク小'); at = {nm: a for nm, a, _ in layers(d)}
    for nm, z in (('けむり', 2.0), ('炎', 1.2), ('GPU', 2.0), ('小石', 2.0)): assert abs(struct.unpack_from('<3f', d, at[nm] + PLACE)[2] - z) < 1e-3; struct.pack_into('<f', d, at[nm] + PLACE + 8, 0.0)
    return d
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
    game = lambda p, v='.16': open(native(src, p, v), 'rb').read(); made = {}
    def efx(name, path, change, *a): write(out, MADE + name + '.efx', VERSION, change(game(EFD + path + '.efx', VERSION), *a)); return MADE + name + '.efx'
    run, kick = efx('run', 'Enemy/EFD_em5500/efd_03_em5500_102_04', without, PETALS), efx('kick', 'Enemy/EFD_em5500/efd_03_em5500_102_05', without, PETALS)
    wave, ends = (efx(n, 'Enemy/EFD_em5501_00/efd_03_em5501_00_202_0%d' % k, without, PETALS) for k, n in enumerate(('wave', 'wave_end')))
    dust, wind, blur = efx('dust', 'Enemy/EFD_em5500/efd_03_em5500_102_03', skid), efx('wind', 'Player/EFD_plcommon/efd_03_plcom_000_04', sprint), efx('blur', 'Player/EFD_plcommon/efd_03_plcom_000_05', sprint)
    def listed(path): gos, ver = tree(game(path), R); e = gos[0][2][-1].f; return gos, ver, e, {struct.unpack('<i', x.f['ID'])[0]: x for x in e['Elements']}
    def put(x, path, **more): x = x.copy(); x.f['v0'] = [path + '\0']; x.f.update(more); return x
    def save(name, gos, ver): write(out, OURS + name + '.pfb', '.16', pack(gos, ver, R))
    gos, ver, e, ground = listed(HORSE + 'basic_mot_00.pfb'); e['Elements'] = [put(x, run) if x is ground[5] else x for x in e['Elements']]; save('_ground', gos, ver)
    _, _, _, man = listed(MAN); N = lambda i: struct.pack('<i', i)
    e['Elements'] = [put(ground[5], dust, ID=N(0), Scale=size(SPAN)), put(ground[7], kick, ID=N(1), Scale=size(SPAN)), put(man[0], wind, ID=N(2), Scale=size(3.2)), put(man[1], blur, ID=N(3), Scale=size(SPAN))]; save('_gallop', gos, ver)
    gos, ver, e, rush = listed(KNIGHT + 'attack_prg_00.pfb'); e['Elements'] = [put(x, {0: wave, 1: ends}[i]) if i < 2 else x for i, x in rush.items()]; save('_rush', gos, ver)
    gos, ver, e, blades = listed(KNIGHT + 'attack_mot_00.pfb'); [tilted(blades[i].f, at) for i, (_, at) in SLASHES.items()]; save('_blades', gos, ver)

if __name__ == '__main__': build(sys.argv[1], sys.argv[2], json.load(open(sys.argv[3])))
