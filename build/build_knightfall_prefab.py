"""Knightfall's horse and knight as one prefab, out of Capcom's own gallery scene: horse, knight, weapon, mantle, reins with their cloth, stirrups, all parents, constraints and helper joints as the game has them, the variables its blend trees steer by, and GalleryAngeloRide (the rider stays upright on the moving horse, the reins' near ends). V's face and hair are two more objects below the knight.
Left out: what only the gallery or the boss needs (character controllers, the correction of their places, colliders, music, menu).
Out of the boss's own prefab: what gives his motions their sounds and effects (they name them in their own tracks), and motion layers without a motion of their own. The gallery's layers have one, and then changeMotion changes the numbers and nothing else (v0.89.0).
His effect containers without the parts that wait for an enemy around them (blood, Devil Trigger, dying); the horse's fire is the gallery's, which burns by itself. The weapon's lightning and the mantle's are not in it any more: the weapon's own container does the one, changing with its shape, the knight's the other.
usage: python3 build/build_knightfall_prefab.py <folder with the extracted natives/> <out folder> <rszdmc5.json>
Needs Scene/Menu/Gallery/Viewer/ModelViewer/Enemy/em5500_viewer.scn, Prefab/Character/Enemy/em5500_geryon.pfb, the containers below. In the game also what build_knightfall_effects.py and build_knightfall_motions.py make."""
import json, re, struct, sys
import rszio
from rszio import Ref
from build_sword_colours import native, write
SCENE, BOSS, OURS = 'Scene/Menu/Gallery/Viewer/ModelViewer/Enemy/em5500_viewer.scn', 'Prefab/Character/Enemy/em5500_geryon.pfb', 'Prefab/Character/Player/UBW_Knightfall'
BANK = 'Animation/Enemy/em5500/UBW_Geryon.motbank'         # his and our own list (build_knightfall_motions.py); knight and weapon likewise
MEN_BANKS = {'em5501_angelo_gabriello': 'Animation/Enemy/em5500/em5501/UBW_Geryon_knight.motbank', 'wpem5501_00': 'Animation/Enemy/em5500/em5501_Weapon/UBW_Geryon_weapon.motbank'}
EPV, AUTO = 'VFX/EffectProvider/EPV_Enemy/', 'VFX/EffectProvider/EPV_UI/EPV_Menu/EPV_Gallary/Viewer/Enemy/epve_em5500_gallery_auto_00.pfb'
SIZE, SEAT = 0.50, (0.0, 0.411, 0.0)                     # as in src/knightfall.lua
OUT = ('via.physics.CharacterController', 'via.physics.RequestSetCollider', 'app.GalleryPositionErrorCorrector')
SPEAKS = ('app.WwiseContainerApp', 'via.wwise.WwiseMotionSequence', 'app.WwiseFacialController', 'app.WwiseFacialMotionSequence')      # the last two: voices
HEAD = 'Character/Player/pl0200_V/'; MORE = (('UBW_V_face', HEAD + 'pl0200_01_head/pl0200_01'), ('UBW_V_hair', HEAD + 'pl0200_03_hair/pl0200_03'))
MEN = 'Sound/Resource/snd_container/snd_container_pl_cmn.wcc'
TARGET = 0x40001                                         # in the references of a prefab: ConstraintJoints' object (as in em5500_geryon.pfb)
vec = lambda *x: struct.pack('<4f', *(x + (0.0,) * (4 - len(x))))

def tree(d, R):                                          # the objects of a scene or a prefab: { thing, parent's number, components, Guid }
    if d[:4] == b'PFB\0': gos, _, _, base = rszio.pfb(d); infos = [(None, o, p, n) for o, p, n in gos]
    else: nobj, = struct.unpack_from('<I', d, 4); base = struct.unpack_from('<Q', d, 0x38)[0]; infos = [(d[0x40 + 32 * i:0x50 + 32 * i], *struct.unpack_from('<2ih', d, 0x50 + 32 * i)) for i in range(nobj)]
    objs, inst, ver, _ = rszio.read(d, base, R); T = rszio.things(objs, inst, R); at = {x[1]: k for k, x in enumerate(infos)}
    return [[T[o], at.get(p, -1), T[o + 1:o + 1 + n], g] for g, o, p, n in infos], ver
called = lambda gos, name: next(g for g in gos if g[0].f['v0'].rstrip('\0') == name)
has = lambda go, t: next(c for c in go[2] if c.name == t)

def pack(gos, ver, R):                                   # as a prefab file
    table, infos, place = [], [], {}
    for g in gos: place[id(g)] = len(table); infos.append((len(table), place[id(gos[g[1]])] if g[1] >= 0 else -1, len(g[2]))); table += [g[0]] + g[2]
    refs = [(k, TARGET, 0, place[id(next(g for g in gos if g[3] == t.f['v2']))]) for k, t in enumerate(table) if t.name == 'via.motion.ConstraintJoints']
    objs, inst = rszio.flat(table, R); files = [v.rstrip('\0') for x in inst[1:] for w in x[2].values() for v in (w if isinstance(w, list) else [w]) if isinstance(v, str)]
    files = [v for v in files if re.fullmatch(r'[\x21-\x7e]+/[\x21-\x7e]+\.[a-z0-9]+', v)]
    return rszio.make(infos, refs, list(dict.fromkeys(files)), objs, inst, R, ver)

def fire(d, R): gos, ver = tree(d, R); e = gos[0][2][-1].f; e['Elements'] = [x for x in e['Elements'] if x.f['RelationChildId'] == b'\xff' * 4]; assert len(e['Elements']) == 2; return pack(gos, ver, R)      # mane, hooves and breath

def container(d, R, keep, lists, more=None):             # a boss's effects: his lists by number, some of them or more out of build_knightfall_effects.py; of the ones that run by themselves only what is named
    gos, ver = tree(d, R); e = gos[0][2][-1].f; path = lambda x: x.f['Data'].f['v1'].rstrip('\0'); first = e['ExpertData'][0]
    for i, name in lists.items():
        x = next((x for x in e['StandardData'] if x.f['ID'] == struct.pack('<i', i)), None)
        if not x: x = e['StandardData'][0].copy(); x.f['ID'] = struct.pack('<i', i); e['StandardData'].append(x)
        x.f['Data'].f['v1'] = OURS + name + '.pfb\0'
    if more: first = first.copy(); first.f['Data'].f['v1'] = more + '\0'
    e['ExpertData'] = [x for x in e['ExpertData'] if keep and keep in path(x)] + ([first] if more else []); assert len(e['ExpertData']) == 1; return pack(gos, ver, R)

def prefab(d, boss, R):
    gos, ver = tree(d, R); his, _ = tree(boss, R); top = next(k for k, g in enumerate(gos) if g[1] == -1)
    def below(k): return k == top or k >= 0 and below(gos[k][1])
    keep = [k for k in range(len(gos)) if below(k) and not gos[k][0].f['v0'].startswith('snd_')]; gos = [[g[0], keep.index(g[1]) if g[1] >= 0 else -1, [c for c in g[2] if c.name not in OUT], g[3]] for g in (gos[k] for k in keep)]      # snd_: the boss's music
    horse, knight, arms = gos[0], called(gos, 'em5501_angelo_gabriello'), called(gos, 'wpem5501_00'); plain = gos[-1]; assert len(plain[2]) == 2, plain      # the stirrups: place and mesh, the pattern for face and hair
    empty = has(called(his, 'em5500_geryon'), 'via.motion.Motion').f['v14'][0]; assert empty.f['v4'] == '' and empty.f['v6'] == b'\xff' * 4, empty.f
    for g in gos:
        g[0].f['v1'] = '\0'                              # no tag: nobody is to take them for demons
        for c in g[2]:
            if c.name == 'via.motion.Motion': c.f['v14'] = [x for l in c.f['v14'] for x in [empty.copy()] if not x.f.update(v7=l.f['v7'])]
    horse[0].f['v0'] = 'UBW_Geryon\0'; has(horse, 'via.motion.Motion').f['v10'] = BANK + '\0'; has(horse, 'via.Transform').f.update(v0=vec(), v1=vec(0.0, 0.0, 0.0, 1.0), v2=vec(SIZE, SIZE, SIZE))
    has(knight, 'via.Transform').f.update(v0=vec(*SEAT), v1=vec(0.0, 0.0, 0.0, 1.0), v3='Stomach\0'); has(knight, 'via.motion.Motion').f['v5'] = struct.pack('<i', 0)      # always in the saddle, whatever height his motion has
    for name, path in MEN_BANKS.items(): m = has(called(gos, name), 'via.motion.Motion').f; assert m['v10'].lower().endswith('.motbank\0'), m['v10']; m['v10'] = path + '\0'
    for g, name, t, path in ((horse, 'em5500_geryon', SPEAKS + ('app.WwiseCastRayDistanceTriggerMaterialController',), OURS + '_horse.pfb'), (knight, 'em5501_angelo_gabriello', SPEAKS, OURS + '_knight.pfb'), (arms, 'wpem5501_00', (), None)):
        g[2] = [c for c in g[2] if c.name != 'via.effect.script.ObjectEffectManager']; m = has(called(his, name), 'via.effect.script.ObjectEffectManager').copy(); g[2] += [has(called(his, name), x).copy() for x in t] + [m]
        if path: m.f['DataContainer'].f['v1'] = path + '\0'
    sounds = has(horse, 'app.WwiseContainerApp').f['v1']; sounds.append(MEN + '\0')      # the gust of the players' sprint
    for what, path in MORE:
        g = [plain[0].copy(), gos.index(knight), [c.copy() for c in plain[2]], None]; gos.append(g); g[0].f['v0'] = what + '\0'
        g[2][0].f.update(v2=vec(1 / SIZE, 1 / SIZE, 1 / SIZE), v4=b'\0'); g[2][1].f.update(v20=path + '.mesh\0', v21=path + '.mdf2\0')
    return pack(gos, ver, R)

if __name__ == '__main__':
    src, out, rsz = sys.argv[1:4]; R = json.load(open(rsz)); game = lambda p, v='.16': open(native(src, p, v), 'rb').read()
    write(out, OURS + '.pfb', '.16', prefab(game(SCENE, '.19'), game(BOSS), R)); write(out, OURS + '_fire.pfb', '.16', fire(game(AUTO), R))
    write(out, OURS + '_horse.pfb', '.16', container(game(EPV + 'EPV_em5500/epv_em5500.pfb'), R, None, {4: '_ground', 300: '_gallop'}, OURS + '_fire.pfb')); write(out, OURS + '_knight.pfb', '.16', container(game(EPV + 'EPV_em5501_00/epv_em5501_00.pfb'), R, 'mantleaura', {0: '_blades', 2: '_rush'}))
