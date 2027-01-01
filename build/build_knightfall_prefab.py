"""Knightfall's horse and knight as one prefab, out of Capcom's own gallery scene: horse, knight, weapon, mantle, reins with their cloth, stirrups, all parents, constraints and helper joints as the game has them, the variables its blend trees steer by, and GalleryAngeloRide (the rider stays upright on the moving horse, the reins' near ends). V's face and hair are two more objects below the knight.
Left out: what only the gallery or the boss needs (character controllers, the correction of their places, colliders, music, menu).
usage: python3 build/build_knightfall_prefab.py <folder with the extracted natives/> <out folder> <rszdmc5.json>
Needs Scene/Menu/Gallery/Viewer/ModelViewer/Enemy/em5500_viewer.scn."""
import json, struct, sys
import rszio
from rszio import Ref
from build_sword_colours import native, write
SCENE, OURS = 'Scene/Menu/Gallery/Viewer/ModelViewer/Enemy/em5500_viewer.scn', 'Prefab/Character/Player/UBW_Knightfall.pfb'
SIZE, SEAT = 0.50, (0.0, 0.6055, 0.0)                    # as in src/knightfall.lua
OUT = ('via.physics.CharacterController', 'via.physics.RequestSetCollider', 'app.GalleryPositionErrorCorrector'); WITH = ('via.physics.RequestSetCollider.RequestSetGroup',)
LISTS = {('via.motion.Motion', 'v14'), ('via.motion.ConstraintJoints', 'v4')}      # lists of instance numbers that the layouts only know as data
HEAD = 'Character/Player/pl0200_V/'; MORE = (('UBW_V_face', HEAD + 'pl0200_01_head/pl0200_01'), ('UBW_V_hair', HEAD + 'pl0200_03_hair/pl0200_03'))
TARGET = 0x40001                                         # in the references of a prefab: ConstraintJoints' object (as in em5500_geryon.pfb)
vec = lambda *x: struct.pack('<4f', *(x + (0.0,) * (4 - len(x))))

def prefab(d, R):
    nobj, = struct.unpack_from('<I', d, 4); base = struct.unpack_from('<Q', d, 0x38)[0]
    infos = [(d[0x40 + 32 * i:0x50 + 32 * i], *struct.unpack_from('<2ih', d, 0x50 + 32 * i)) for i in range(nobj)]      # Guid, object, parent, components
    objs, inst, ver, _ = rszio.read(d, base, R); name = lambda i: R['%x' % inst[i][0]]['name']
    kept, gos, guid = [], [], {}; root = infos[0][1]
    def below(i):                                        # does it hang on the horse?
        while i >= 0:
            if i == root: return True
            i = next(x[2] for x in infos if x[1] == i)
        return False
    new = {-1: -1}
    for g, o, parent, n in infos:
        if not below(o) or inst[objs[o]][2]['v0'].startswith('snd_'): continue      # snd_: the boss's music
        parts = [objs[o + 1 + k] for k in range(n)]; parts = [p for p in parts if name(p) not in OUT]; new[o] = len(kept); guid[g] = (new[o], objs[o]); gos.append((new[o], new[parent], len(parts))); kept += [objs[o]] + parts
    last = max(kept); keep = [i for i in range(1, last + 1) if name(i) not in OUT + WITH]
    plain = gos[-1]; assert plain[2] == 2, plain                 # the stirrups: place and mesh, the pattern for face and hair
    made = []; I = [inst[0]] + [inst[i] for i in keep]; number = {i: k + 1 for k, i in enumerate(keep)}; knight, = [o for g, o, p, n in infos if p == root and inst[objs[o]][2]['v0'].startswith('em5501_angelo')]
    def copy(x): return [x[0], x[1], {k: list(v) if isinstance(v, list) else v for k, v in x[2].items()}, x[3]]
    I = [copy(x) for x in I]
    for x in I[1:]:
        t = R['%x' % x[0]]['name']
        for k, v in x[2].items():
            if (t, k) in LISTS: x[2][k] = [struct.pack('<i', number[struct.unpack('<i', y)[0]]) for y in v]
            elif isinstance(v, Ref): x[2][k] = Ref(number[v] if v else 0)
            elif isinstance(v, list): x[2][k] = [Ref(number[y] if y else 0) if isinstance(y, Ref) else y for y in v]
    table = [number[i] for i in kept]; at = lambda go, t: next(I[table[go[0] + 1 + k]][2] for k in range(go[2]) if R['%x' % I[table[go[0] + 1 + k]][0]]['name'] == t)
    horse, rider = gos[0], next(g for g in gos if g[0] == new[knight])
    for g in gos: I[table[g[0]]][2]['v1'] = '\0'          # no tag: nobody is to take them for demons
    I[table[horse[0]]][2]['v0'] = 'UBW_Geryon\0'; at(horse, 'via.Transform').update(v0=vec(), v1=vec(0.0, 0.0, 0.0, 1.0), v2=vec(SIZE, SIZE, SIZE))
    at(rider, 'via.Transform').update(v0=vec(*SEAT), v1=vec(0.0, 0.0, 0.0, 1.0), v3='Stomach\0'); at(rider, 'via.motion.Motion')['v5'] = struct.pack('<i', 0)      # always in the saddle, whatever height his motion has
    for what, path in MORE:
        o = len(table); gos.append((o, rider[0], 2))
        for k in range(3): I.append(copy(I[table[plain[0] + k]])); table.append(len(I) - 1)
        I[table[o]][2]['v0'] = what + '\0'; I[table[o + 1]][2].update(v2=vec(1 / SIZE, 1 / SIZE, 1 / SIZE), v4=b'\0'); I[table[o + 2]][2].update(v20=path + '.mesh\0', v21=path + '.mdf2\0')
    refs = [(k, TARGET, 0, guid[I[i][2]['v2']][0]) for k, i in enumerate(table) if R['%x' % I[i][0]]['name'] == 'via.motion.ConstraintJoints']; assert len(refs) == 1
    files = []; [files.append(v.rstrip('\0')) for x in I[1:] for v in x[2].values() if isinstance(v, str) and '/' in v and v.rstrip('\0') not in files]
    return rszio.make(gos, refs, files, table, I, R, ver)

if __name__ == '__main__':
    src, out, rsz = sys.argv[1:4]; write(out, OURS, '.16', prefab(open(native(src, SCENE, '.19'), 'rb').read(), json.load(open(rsz))))
