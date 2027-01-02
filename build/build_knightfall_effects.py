"""Knightfall's effects where the boss's own don't fit as they are, all out of the game's files:
- the red petals, one layer in eight of his effects (K: "pointless", "just add to the sparkly feel"): out of everything at a gallop, blue in the rest (without them he missed the sparks);
- his dust is made for a camera far off: it is gone within 3 metres of it and whole from 6 on, and ours is about 5 behind the horse. So K saw "tiny little puffs". Near limits of NEAR in all of his ground effects;
- a list of ours (the horse's number 300): 2 and 3 the players' sprint as long as he gallops (wind, and the blur of the picture); 5 the boss's own dust with it; 10 to 13 Stinger's dust at each hoof as it comes down (right and left in front, right and left behind), 20 to 23 the same at a canter, smaller (K: it "has a sense of direction and force"; its stones were "huge and distracting" at their size and not to be seen at a fifth of it). Which of its 13 kinds (stone, water, blood, ice ..) is played the game decides by the ground, some have no stones;
- 60 to 63 the mark of a hoof that slides, 70 to 73 a burning hoofprint: the burnt ground under Cavaliere's wheels (K's idea);
- how he breaks into the gallop (K's picks): 30 his own smoke, out of which he comes when he warps, 32 the sprint's beginning by itself, three times a man's size;
- the trails of the two slashes, tilted with the sword arm, which the script swings outward (OUT): the list places them where the boss's own slash goes (ger_trail.py: 18 and 7 degrees off his blade's plane).
usage: python3 build/build_knightfall_effects.py <folder with the extracted natives/> <out folder> <rszdmc5.json>      (after it build_knightfall_prefab.py, whose containers name these lists)"""
import json, math, struct, sys
import numpy as np
from build_sword_colours import native, write, layers, murmur
from build_knightfall_prefab import tree, pack, EPV, OURS
EFD, VERSION, MADE = 'VFX/EffectEditer/EFD_', '.1769672', 'VFX/EffectEditer/EFD_Player/UBW_Knightfall/efd_03_ubw_knightfall_'
HORSE, KNIGHT, MAN = EPV + 'EPV_em5500/epvs_em5500_', EPV + 'EPV_em5501_00/epvs_em5501_00_', 'VFX/EffectProvider/EPV_Player/EPV_plcommon/epvs_plcommon_dash_00.pfb'
PETALS, SPAWN, PLACE = 'はなびらGPU', 20, 64          # Spawn: most, number x2, interval x2, times x2, delay x2; place, angles, size
OUT, SPAN = 30.0, 2.0                                    # OUT as in src/knightfall.lua; the horse is half the boss's size, so at 2 an effect of his is as big as in his fight
SLASHES = {0: (1095, (-0.65, 1.26, -0.05)), 1: (41, (-0.52, 1.14, -0.24))}      # element of his list: motion, his right shoulder at the blow (ger_trail.py)

# The launcher's trail (his own, list 2, 3 to 5: for a target ahead, 45 and 90 degrees to his right): for each of our five thrusts (20 to 24) the nearest of his three, turned onto the plane our blade goes through as the horse rises with it (kit aim2.py: that plane and his shoulder, seen from the saddle; on the spot, round on his hind legs and out of the skid they are 10 degrees apart at most)
UPWARD = {20: (3, (-0.94, 0.33, 0.07), (-0.45, 1.20, 0.39)), 21: (3, (-0.87, 0.39, -0.32), (-0.48, 1.38, 0.08)), 22: (4, (-0.62, 0.43, -0.66), (-0.22, 1.54, -0.07)), 23: (4, (-0.39, 0.45, -0.80), (-0.15, 1.54, -0.11)), 24: (5, (-0.12, 0.37, -0.92), (-0.04, 1.53, -0.13))}
# And the gash of Vergil's High Time where the lance grinds through the ground (K: "the ground gash would probably be enough"), at a man's size, in the horse's list 300: from the horse's root, in his own units, to the left and ahead, and the way it goes, degrees to the left (kit aim2.py, the last six ticks before the blow). From 40 on: on the spot; from 45 on: out of the skid; 50, 51: round to the left with the first thrust, to the right with the last
GASH = {40: ((-2.17, 2.32, 18), (-2.57, 2.37, 1), (-2.99, 2.00, -54), (-4.32, 1.52, -64), (-4.63, 0.33, -64)), 45: ((-2.61, 1.31, 2), (-3.00, 1.22, -15), (-3.31, 0.72, -50), (-4.06, -0.17, -55), (-4.23, -1.17, -56)), 50: ((-2.50, 1.78, -5), (-4.98, 0.77, -60))}

# The combo's end (55 to 57): the stones of the boss's own thrust, where the point meets the ground in each of our three (kit lunge_see.py, four ticks after he springs): to the left and ahead of the horse's root, in his own units, and the way the lance goes, degrees to the left
STONES_AT = {55: (-1.00, 9.37, -2), 56: (-4.02, 8.54, -23), 57: (-6.72, 6.55, -46)}

KIND = {'place': 7, 'sprite': 15, 'stone': 17, 'spark': 105, 'growth': 42, 'life': 44, 'shade': 58, 'near': 69}      # an attribute is its kind, its own number, its values; the numbers of a layer lie close together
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
def alone(d, *keep):                                     # only these layers, the others taken out of the file. Silenced ones of an endless effect (times 0) never end, and with them the whole effect: thousands piled up in a few minutes (v0.97.0: the picture slower and slower, then the game gone)
    magic, ver, n, size, *none, groups, tail = struct.unpack_from('<9I', d); L = layers(d); names = [nm for nm, _, _ in L]; said = bytes(d[36:36 + size]).split(b'\0')[n:]; assert none == [0, 0, 0] and d.count(b'efxr') == 1 and len(L) == n, none
    ends = [a - 4 for _, a, _ in L[1:]] + [len(d) - tail]; stay = [i for i, nm in enumerate(names) if nm == 'Root' or nm in keep]; assert set(keep) <= set(names); o = len(d) - tail; G = []
    for _ in range(groups):                              # which layers each kind of ground has (hash of its name in two codes, how many, which); in the game's files none is without
        code, other, k = struct.unpack_from('<3I', d, o); G.append((code, other, [stay.index(i) for i in struct.unpack_from('<%dI' % k, d, o + 12) if i in stay])); o += 12 + 4 * k
    assert o == len(d); G = [g for g in G if g[2]]; have = {x for g in G for x in g[:2]}; said = [x for x in said if x and murmur(x) in have]; assert len(said) == len(G), (said, len(G))
    text = b'\0'.join([names[i].encode() for i in stay] + said) + b'\0'; end = b''.join(struct.pack('<%dI' % (3 + len(x)), a, b, len(x), *x) for a, b, x in G)
    return struct.pack('<9I', magic, ver, len(stay), len(text), 0, 0, 0, len(G), len(end)) + text + b''.join(bytes(d[L[i][1] - 4:ends[i]]) for i in stay) + end
def bare(d): e = Effect(d); return bytes(e.off(*(nm for nm in e.at if nm == PETALS)).d)
def clean(d): return bytes(Effect(bare(d)).close().d)
BLUE = bytes.fromhex('0a1e78ff14106aff')
def blue(d):
    e = Effect(d).close()
    if PETALS in e.at: o = e.find(PETALS, 'spark') + 8; assert e.d[o] == 0x5a and e.d[o + 4] == 0x2c, e.d[o:o + 8].hex(); e.d[o:o + 8] = BLUE
    return bytes(e.d)
def run(d): return bytes(Effect(clean(d)).off('けむり', '小石').d)      # his flames and sparks stay
STONES = (('小石メッシュ_グループ', (0.25, 0.05), (0.12, 0.05)), ('小石メッシュ', (0.45, 0.15), (0.17, 0.07)))
def gravel(d):
    e = Effect(clean(d)); [e.put(nm, 'stone', 25, old, new) for nm, old, new in STONES]; e.spawn(STONES[0][0], 3, 3, 3); e.spawn(STONES[1][0], 4, 2, 2); return bytes(e.d)
def dust(d): return bytes(Effect(clean(d)).off('炎', 'GPU').d)
def smoke(d): return bytes(Effect(d).close().d)
START, ON = {'glow': (1.0, 0.0), '開始煙0': (1.0, 0.6), '開始煙1': (0.5, 0.4), '開始ブラー': (0.8, 0.5)}, ('ループ煙2', 'ループ煙3', 'ループ煙4')      # the sprint's layers: how it begins (up, ahead), and how it goes on
def sooner(e, by):                                       # the game asks for it while he still gathers speed
    for nm in e.at:
        o = e.at[nm][0] + SPAWN + 28; t = struct.unpack_from('<2i', e.d, o); struct.pack_into('<2i', e.d, o, *(max(0, x - by) for x in t))
    return e
def wind(d): return bytes(sooner(Effect(d).off(*START), 30).d)
def blur(d): return bytes(sooner(Effect(d), 20).d)
def start(d):
    e = sooner(Effect(alone(d, *START)), 20); A, B = '開始煙0', '開始煙1'
    for nm, (y, z) in START.items(): e.put(nm, 'place', 1, (y, z), (0.37, z * 0.45))      # at three times the size of a man's: round his chest, not over his head
    e.put('glow', 'sprite', 1, (struct.unpack('<i', bytes.fromhex('ff8731b3'))[0],), (struct.unpack('<i', bytes.fromhex('3187ffb3'))[0],)); e.put('glow', 'life', 2, (0, 0, 8, 8), (4, 4, 14, 14))
    e.spawn(A, 14, 14, 14); e.put(A, 'sprite', 1, (struct.unpack('<i', bytes.fromhex('ffffff80'))[0],), (struct.unpack('<i', bytes.fromhex('ffffffd0'))[0],)); e.put(A, 'sprite', 8, (0.5, 0.1), (0.65, 0.25)); e.put(A, 'life', 2, (0, 0, 11, 13), (2, 4, 18, 26))
    e.spawn(B, 12, 12, 12); e.put(B, 'life', 2, (0, 0, 10, 10), (2, 4, 16, 20)); return bytes(e.d)
SCORCH = 'デカール2'                                       # the burnt ground under Cavaliere's wheels as they scrape over it (Dante's 006_63; 006_62, 64 and 66 are his drifts, on joints of the motorcycle): one decal where the hoof is, black with embers in it, painted again and again by the script
def scorch(d, along, across, keep, gone, roll=0.0):       # half its length and width in metres, whatever the scale; ticks that it stays, and that it takes to go
    e = Effect(alone(d, SCORCH)); e.spawn(SCORCH, 1, 1, 1, 0, 0, 1, 1, 0, 0); e.put(SCORCH, 'life', 0, (2, 2, 15, 15, 20, 20), (2, 2, keep, keep, gone, gone + 20)); a, z = e.at[SCORCH]
    for field, form, old, new in (('Extent', '<3f', (0.7, 0.3, 0.7), (along, 0.3, across)), ('RandomRollRange', '<f', (180.0,), (roll,)), ('ScaleXY', '<2f', (0.7, 0.0), (0.9, 0.1))):
        o = e.d.index(field.encode() + b'\0', a, z) - struct.calcsize(form); assert np.allclose(struct.unpack_from(form, e.d, o), old), field; struct.pack_into(form, e.d, o, *new)
    return bytes(e.d)
def turn(axis, deg): c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); i, j = ((1, 2), (2, 0), (0, 1))[axis]; m = np.eye(3); m[i, i] = m[j, j] = c; m[i, j], m[j, i] = -s, s; return m
def onto(a, b):                                          # the shortest turn from one way to another (or to its opposite: a disc has two sides)
    a, b = np.array(a) / np.linalg.norm(a), np.array(b) / np.linalg.norm(b); b = b if a @ b >= 0 else -b; v = np.cross(a, b); k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + k + k @ k / (1 + a @ b)
def tilted(f, at, plane=None):                                       # angles are turned about z first, then x, then y (RotationOrder 2; the other five orders miss his blade by 25 to 84 degrees)
    x, y, z, _ = struct.unpack('<4f', f['Rotation']); o = np.array(struct.unpack('<4f', f['Offset'])[:3]); assert f['RotationOrder'] == struct.pack('<i', 2); his = turn(1, y) @ turn(0, x) @ turn(2, z); t = turn(2, -OUT) if plane is None else onto(his[:, 1], plane); m = t @ his; s = np.array(at)
    a = [math.degrees(v) for v in (math.asin(-m[1, 2]), math.atan2(m[0, 2], m[2, 2]), math.atan2(m[1, 0], m[1, 1]))]; f['Rotation'] = struct.pack('<4f', *a, 0.0); f['Offset'] = struct.pack('<4f', *(s + t @ (o - s)), 0.0)
    assert np.allclose(turn(1, a[1]) @ turn(0, a[0]) @ turn(2, a[2]), m, atol=1e-6)
def size(x): return struct.pack('<4f', x, x, x, 0.0)

def build(src, out, R):
    game = lambda p, v='.16': open(native(src, p, v), 'rb').read(); E0, E1, MOVE = 'Enemy/EFD_em5500/efd_03_em5500_', 'Enemy/EFD_em5501_00/efd_03_em5501_00_', 'Common/EFD_Move/efd_03_move_'
    def efx(name, path, change):
        d = change(game(EFD + path + '.efx', VERSION)); t = [struct.unpack_from('<7i', d, a + SPAWN)[1:] for nm, a, _ in layers(d) if nm != 'Root']; on, off = (sum(x[4:] == (0, 0) and (x[:2] == (0, 0)) == still for x in t) for still in (False, True)); assert on or not off, (name, 'would never end: alone()')
        write(out, MADE + name + '.efx', VERSION, d); return MADE + name + '.efx'
    wave, ends = efx('wave', E1 + '202_00', bare), efx('wave_end', E1 + '202_01', bare); SPRINT = 'Player/EFD_plcommon/efd_03_plcom_000_0'
    on, off, begins = efx('wind', SPRINT + '4', wind), efx('blur', SPRINT + '5', blur), efx('start', SPRINT + '4', start); grit, his = efx('dust', MOVE + '003_01', gravel), efx('run_dust', E0 + '102_04', dust); warp = efx('warp', E0 + '103_00', smoke)
    def listed(path): gos, ver = tree(game(path), R); e = gos[0][2][-1].f; return gos, ver, e, {struct.unpack('<i', x.f['ID'])[0]: x for x in e['Elements']}
    def put(x, path, **more): x = x.copy(); x.f['v0'] = [path + '\0']; x.f.update(more); return x
    def save(name, gos, ver): write(out, OURS + name + '.pfb', '.16', pack(gos, ver, R))
    gos, ver, e, ground = listed(HORSE + 'basic_mot_00.pfb'); N, file = lambda i: struct.pack('<i', i), lambda x: x.f['v0'][0].rstrip('\0')
    own = {p: efx('ground_' + p[-6:-4], p[len(EFD):-4], run if p.endswith('102_04.efx') else blue) for p in dict.fromkeys(file(x) for x in e['Elements'])}; e['Elements'] = [put(x, own[file(x)]) for x in e['Elements']]; save('_ground', gos, ver)
    _, _, _, man = listed(MAN); feet = [(0, 2, 'R_MiddleF2'), (1, 1, 'L_MiddleF2'), (2, 2, 'R_Toe'), (3, 1, 'L_Toe')]; at = lambda i, k, j, z: put(ground[k], grit, ID=N(i), Scale=size(z), JointName=j + '\0')
    own300 = [put(man[0], on, ID=N(2), Scale=size(3.2)), put(man[1], off, ID=N(3), Scale=size(SPAN)), put(ground[5], his, ID=N(5), Scale=size(1.4))] + [at(n + i, k, j, z) for n, z in ((10, 2.6), (20, 1.7)) for i, k, j in feet]
    burnt = [(n, efx(name, 'Player/EFD_pl0100/efd_03_pl0100_006_63', lambda d, x=x: scorch(d, *x))) for n, name, *x in ((60, 'skidmark', 0.32, 0.13, 120, 60), (70, 'hoofprint', 0.16, 0.16, 60, 40, 180.0))]
    own300 += [put(ground[k], file_, ID=N(n + i), Scale=size(SPAN), JointName=j + '\0', Offset=size(0.0), Rotation=struct.pack('<4f', 0.0, 90.0, 0.0, 0.0), Comment='UBW burnt\0') for n, file_ in burnt for i, k, j in feet]
    _, _, _, body = listed(HORSE + 'basic_prg_00.pfb')
    e['Elements'] = own300 + [put(body[3], warp, ID=N(30), JointName='Stomach\0', Scale=size(1.3)), put(man[0], begins, ID=N(32), Scale=size(6.0))]
    cut = 'VFX/EffectEditer/' + 'EFD_Player/EFD_pl0800/efd_03_pl0800_003_04.efx'      # as it is: no blue in it
    e['Elements'] += [put(ground[5], cut, ID=N(n + k), Comment='UBW gash\0', RelationType=N(1), Offset=struct.pack('<4f', x, 0.0, z, 0.0), Rotation=struct.pack('<4f', 0.0, a, 0.0, 0.0), Scale=size(SPAN)) for n, five in GASH.items() for k, (x, z, a) in enumerate(five)]
    _, _, _, grounds = listed(KNIGHT + 'ground_mot_00.pfb'); pierced = efx('pierced', file(grounds[3])[len(EFD):-4], lambda d: bytes(Effect(d).off('カメラシェイク小').d))      # the boss's own, where his lance goes into the ground at the end of the charge, without its small shake: the blow has a bigger one four ticks before
    e['Elements'] += [put(ground[5], pierced, ID=N(n), Comment='UBW stones\0', RelationType=N(1), Offset=struct.pack('<4f', x, 0.0, z, 0.0), Rotation=struct.pack('<4f', 0.0, a, 0.0, 0.0), Scale=size(1.0)) for n, (x, z, a) in STONES_AT.items()]
    save('_gallop', gos, ver)
    gos, ver, e, rush = listed(KNIGHT + 'attack_prg_00.pfb'); e['Elements'] = [put(x, {0: wave, 1: ends}[i]) if i < 2 else x for i, x in rush.items()]
    for n, (i, plane, at) in UPWARD.items(): x = rush[i].copy(); x.f['ID'] = N(n); tilted(x.f, at, plane); e['Elements'].append(x)
    save('_rush', gos, ver)
    gos, ver, e, blades = listed(KNIGHT + 'attack_mot_00.pfb'); [tilted(blades[i].f, at) for i, (_, at) in SLASHES.items()]; save('_blades', gos, ver)

if __name__ == '__main__': build(sys.argv[1], sys.argv[2], json.load(open(sys.argv[3])))
