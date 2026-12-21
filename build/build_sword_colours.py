"""Recoloured copies of Vergil's summoned-sword effects for V's canes (DMC5, efx v1769672, pfb v16).
usage: python3 build_sword_colours.py <folder with the extracted natives/> <out dir>
Reads the sword shell's prefab, follows its effect prefabs down to the .efx files, and writes, per colour, a copy of that chain in which
every blue is turned to V's side of the spectrum. New paths are as long as the old ones, so everything is patched in place and Vergil's own
files stay as they are. The effects' textures are greyscale: all colour is in the .efx. Whites, greys and the orange sparks are left alone.
One more copy is all grey, for the custom colour: the script multiplies it by the player's colour. The files with the orange sparks of a
cane on armour or stone stay as they are there too."""
import colorsys, os, struct, sys
COLOURS = {'4': None, '5': 'VW'}                         # 5: V's, with his white core (K's pick of v0.16.2: 'V' without it stays magenta in Drive's wave)                          # grey (deep violet and custom colours: coloured by the script), V's own. Purple (282) and pink (308) left with v0.16 (K's four)
# V's own energy, from his files: the taunt's lit cane (pl0200_500_00: outer 14054c, inner 4212ff), the finishers' cane glow (002_02: 4212ff, 4a84ff, 66a9ff),
# trails 31165f; sparks blue (Royal Fork, finisher hits: 1341bd > 7478a4, 513fca, 7881ff, cac1f8); light b178ff. A blue of Vergil's keeps its saturation and value,
# and takes his blue-violet (248); only the darkest (value under 0.35) lean towards purple, to 262. Sparks: his spark blue (230).
V_WHITE = 0.55                                           # v0.16.2: saturation of V's bright colours (his 66a9ff 0.6, 7881ff 0.53, 8c88ff 0.47): his cane's brightest is c9a0f5 on screen, Vergil's wave in his hue 9049fa (K's screenshots)
V_DARK, V_BRIGHT, V_SPARK, V_DEEP = 262, 248, 230, 0.35     # v0.16.1: his blue-violet for all but the darkest; a ramp to his purple (281) made Vergil's dark layers, which he draws bright, hot pink (K)
WARPS = ('ディストーション', '歪み', 'ユガミ', '色収差', 'Dis')
SPARKLY = ('火花', 'spark', 'Spark', 'スパーク', '粒', '塵', '破片')
SPARKS = ('efd_03_plcom_001_00.efx', 'efd_03_plcom_002_01.efx')
BLUES, SPREAD = (165, 262), 0.35                         # the hues to move; how much of their differences is kept
SHELL = 'Prefab/Character/Player/Shell/shl08_000_summonedsword.pfb'
EPV, EFD = 'VFX/EffectProvider/EPV_Player/EPV_Weapon/EPV_wp08_000/', 'VFX/EffectEditer/EFD_Player/'
# attribute type id: offsets of its colours, the first two being the base colour and the other end of its random range
TYPES = {15: (4, 8), 17: (8, 12), 20: (4, 8, 64, 68, 72), 21: (4, 8, 104, 108, 112), 29: (4, 8), 33: (4, 8, 60, 64, 68), 34: (4, 8), 105: (8, 12), 107: (16, 20)}

def murmur(s, h=0xFFFFFFFF):
    m = 0xFFFFFFFF; rot = lambda x, r: (x << r | x >> (32 - r)) & m
    mix = lambda k: rot(k * 0xcc9e2d51 & m, 15) * 0x1b873593 & m
    n = len(s); e = n & ~3
    for i in range(0, e, 4): h = (rot(h ^ mix(struct.unpack_from('<I', s, i)[0]), 13) * 5 + 0xe6546b64) & m
    if n & 3: h ^= mix(int.from_bytes(s[e:], 'little'))
    h ^= n; h = (h ^ h >> 16) * 0x85ebca6b & m; h = (h ^ h >> 13) * 0xc2b2ae35 & m
    return h ^ h >> 16

def layers(d):
    """(name, start, end) of every layer, those of nested effects too."""
    out, o = [], d.find(b'efxr')
    while o >= 0:
        _, _, n, size, actions, fields = struct.unpack_from('<6I', d, o); pos = o + 36 + size
        names = bytes(d[o + 36:pos]).split(b'\0')[actions + fields:actions + fields + n]
        for nm in names:
            i = d.index(struct.pack('<I', murmur(nm)), pos); out.append((nm.decode(), i)); pos = i + 4
        o = d.find(b'efxr', o + 4)
    last = len(d) - struct.unpack_from('<I', d, 32)[0]                          # the table of emitter groups comes after the last layer: hashes and counts that can look like colours
    marks = sorted([i for _, i in out] + [last] + [k for k in range(len(d) - 4) if d[k:k + 4] == b'efxr'])
    return [(nm, i, min(x for x in marks if x > i)) for nm, i in out]

def texts(d):
    """bytes that belong to a path: a spoiled one means the layer, or the whole effect, is not there in the game"""
    import re
    return {o for m in re.finditer(rb'(?:[\x20-\x7e]\x00){6,}', d) for o in range(*m.span())}

def colours(d, start, end):
    """Offsets of a layer's colours: attributes are type, unique id, values; recognised by a known type and sensible first values."""
    if struct.unpack_from('<I', d, start + 12)[0] != 1: return                  # no Spawn first: a root without looks
    fine = lambda x: x == 0 or 0.0004 <= x <= 1000                              # the flare of Stinger's dash has 0.0005
    for p in range(start + 150, end - 30):                                      # past Spawn, Transform3D and ParentOptions, which all have
        kind, uid, flags = struct.unpack_from('<3I', d, p)
        if kind not in TYPES or not 0 < uid < 0x10000 or flags >= 0x10000: continue
        offs = TYPES[kind]; rate, strength = struct.unpack_from('<2f', d, p + 8 + offs[1] + 4)
        if kind == 34 and rate < 8 or kind == 17 and fine(rate) or kind not in (17, 34) and fine(rate) and fine(strength): yield kind, [p + 8 + o for o in offs if p + 12 + o <= end]

def turn(rgb, to, nm=''):
    if to is None: return (max(rgb),) * 3                # grey, as bright as it was
    h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in rgb)); h *= 360
    if s < 0.04 or not BLUES[0] <= h < BLUES[1]: return rgb
    if str(to).startswith('V'):
        if any(k in nm for k in WARPS): return rgb       # a distortion's colour is how far it bends the picture, not a colour: paler, it showed a flat corner and blocks (K, v0.16.2)
        spark = any(k in nm for k in SPARKLY)
        if to == 'VW' and not spark: s = min(s, 1.0 - (1.0 - V_WHITE) * min(1.0, max(0.0, (v - 0.4) / 0.35)))
        if to == 'VD' and not spark: s = min(s, V_WHITE)          # the waves: their dark meshes are drawn many times over, and saturated they stayed magenta in the core (K, v0.16.3)      # bright ones paler, so that they turn white as they brighten, as his cane does
        return tuple(round(c * 255) for c in colorsys.hsv_to_rgb((V_SPARK if spark else V_BRIGHT + (V_DARK - V_BRIGHT) * max(0.0, V_DEEP - v) / V_DEEP) / 360, s, v))
    return tuple(round(c * 255) for c in colorsys.hsv_to_rgb(((to + (h - 215) * SPREAD) % 360) / 360, s, v))

def recolour(d, to, log=None, leave=()):
    d, n = bytearray(d), 0; text = texts(bytes(d)); source = bytes(d)
    for nm, a, b in layers(d):
        if nm in leave: continue
        for kind, offs in colours(d, a, b):
            if d[offs[0] + 3] == 0 and d[offs[1] + 3] == 0: continue                # no alpha in either: numbers that look like it, not colours
            if any(o + k in text for o in offs for k in range(4)): offs = offs[:2]   # shorter than its type can be: what follows is the next path
            old = [bytes(d[o:o + 3]) for o in offs]; new = [bytes(turn(c, to, nm)) for c in old]
            for o, c in zip(offs, new): d[o:o + 3] = c
            n += old != new
            if log and old != new: print('    %-14s' % nm, ' '.join(x.hex() + '>' + y.hex() for x, y in zip(old, new) if x != y))
    if str(to).startswith('V'): d, k = v_lights(d); n += k
    assert all(d[o] == source[o] for o in text), 'a path was changed'
    assert groups(d) == groups(source), 'the emitter groups were changed'       # a wrong count there crashes the game
    return bytes(d), n

V_LIGHT = bytes((202, 193, 248))                        # V's set: every light pale lavender (his hit spark cac1f8): on K's screenshots his cane lights the floor near white,
                                                         # glow over floor 1.90 / 1.94 / 1.96; Round Trip's blade light turned violet (8472fd) gave 2.61 / 1.97 / 2.76
def v_lights(d):                                         # the layer's own colour (a light has no colour of its own in its script: EffectLight5000 has intensity, radius, range)
    d, n = bytearray(d), 0
    for nm, a, b in layers(d):
        if b'EffectLight5000' not in d[a:b]: continue
        for kind, offs in colours(d, a, b):
            for o in offs[:2]:
                h, sat, v = colorsys.rgb_to_hsv(*(c / 255 for c in d[o:o + 3]))
                if sat > 0.04 and 165 <= h * 360 < 300 and bytes(d[o:o + 3]) != V_LIGHT: d[o:o + 3] = V_LIGHT; n += 1      # blue or violet; warm and orange lights (Nero's, the hit sparks') stay
    return d, n
def light_cap(d, names, top):
    d = bytearray(d)
    for nm, a, b in layers(d):
        i = d.find(b'Intensity\x00', a, b)
        if nm in names and i > 0 and struct.unpack_from('<f', d, i - 4)[0] > top: struct.pack_into('<f', d, i - 4, top)
    return bytes(d)
def dim(d, most, others=(), theirs=0):
    """no layer's light over this: violet that is far too bright is cut off at the top and comes out pink; a second limit for some layers by name"""
    d = bytearray(d)
    for nm, a, b in layers(d):
        for kind, offs in colours(d, a, b):
            o = offs[1] + 4
            if kind not in (15, 20, 21, 29, 33, 105) or any(d[p + 3] == 0 for p in offs[:2]): continue
            light, spread = struct.unpack_from('<2f', d, o)
            top = theirs if nm in others else most
            if top < light < 10000: struct.pack_into('<2f', d, o, top, spread * top / light if 0 <= spread < 10000 else spread)
    return bytes(d)

def groups(d):
    """an effect's emitter groups: names, and the table at the end of the file as [(hashes, layers)]"""
    h = struct.unpack_from('<9I', d, 0); names = [x.decode() for x in bytes(d[36:36 + h[3]]).split(b'\0')]; first = h[4] + h[5]
    t = struct.unpack('<%dI' % (h[8] // 4), d[len(d) - h[8]:]) if h[8] else (); out, p = [], 0
    for _ in range(h[7]): out.append((t[p:p + 2], list(t[p + 3:p + 3 + t[p + 2]]))); p += 3 + t[p + 2]
    assert p == len(t); return names[first:first + h[2]], names[first + h[2]:first + h[2] + h[7]], out
def regroup(d, table):
    b = b''.join(struct.pack('<%dI' % (3 + len(x)), *k, len(x), *x) for k, x in table); old, = struct.unpack_from('<I', d, 32)
    d = bytearray(d[:len(d) - old] + b); struct.pack_into('<I', d, 32, len(b)); return bytes(d)

def native(root, path, version):
    return os.path.join(root, 'natives', 'x64', *(path.lower() + version).split('/'))
def wide(s): return s.encode('utf-16le')
def paths(d, ext):
    import re
    return sorted({m.group().decode('utf-16le') for m in re.finditer(rb'(?:[\x21-\x7e]\x00){12,}', d) if m.group().endswith(wide(ext))})
def swap(d, old, new): assert len(old) == len(new) and wide(old) in d, (old, new); return d.replace(wide(old), wide(new))
def write(out, path, version, d):
    f = native(out, path, version); os.makedirs(os.path.dirname(f), exist_ok=True); open(f, 'wb').write(d)

if __name__ == '__main__':
    src, out = sys.argv[1:3]; read = lambda p, v: open(native(src, p, v), 'rb').read()
    for key, hue in COLOURS.items():
        print('colour', key, 'hue', hue); done = {}
        def effect(path):                                # the recoloured copy's path, or the same path if nothing in it is blue
            if path not in done:
                d, n = (b'', 0) if hue is None and path.endswith(SPARKS) else recolour(read(path, '.1769672'), hue, key == '5'); folder, name = path.rsplit('/', 1); done[path] = path
                if n:
                    last = folder.rsplit('/', 1)[1]; tag = ('UBW_colour' + '_' * 20)[:len(last) - 1] + key
                    done[path] = folder[:-len(last)] + tag + '/' + name; write(out, done[path], '.1769672', d)
                print('  %-24s %d layers' % (name, n))
            return done[path]
        epv = EPV.replace('EPV_wp08_000', 'EPV_UBW_col' + key); shell = read(SHELL, '.16'); top, = [p for p in paths(shell, '.pfb') if p.startswith(EPV)]
        d = read(top, '.16')
        for sub in paths(d, '.pfb'):
            s = read(sub, '.16')
            for fx in paths(s, '.efx'): s = swap(s, fx, effect(fx))
            write(out, sub.replace(EPV, epv), '.16', s); d = swap(d, sub, sub.replace(EPV, epv))
        write(out, top.replace(EPV, epv), '.16', d)
        write(out, SHELL.replace('shl08_000', 'ubw_cane%s' % key), '.16', swap(shell, top, top.replace(EPV, epv)))
