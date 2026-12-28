"""Clips for the skills that the game shows on other pages than we do: Gambit on Abilities, Vergil's four formations (until there are clips of V's) on Cane, Rook Lift and Nightmare Combo C on Nightmare's (the clip of his Combo A, until there are K's own), Capture on Abilities (Promotion's, the same). Each page of the list of
skills has a prefab with the clips and pictures of its skills; ours are copies with more of them, and the script puts them in the place of the game's (src/menu.lua).
usage: python3 build_menu.py <folder with the extracted natives/> <out natives/ folder>"""
import os, struct, sys, uuid
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_sword_colours import native, write
PAGE = 'Prefab/Menu/Thumbnail/%s/SkillMovieHolder_%s.pfb'
EDGE, NERO = PAGE % ('Vergil', 'Vergil_MirageEdge'), PAGE % ('Nero', 'N_RedQueen')
AERIAL = ['b689f80d-7414-4562-ac08-234123d41e81', 'bed6513b-54cc-4072-a72b-b6732b7d9d98']      # Aerial Combo, Roulette Spin: until there are clips of V's
CANE, ABILITIES, BLADES, NIGHTMARE = PAGE % ('V', 'V_Cane'), PAGE % ('V', 'V_Abilities'), PAGE % ('Vergil', 'Vergil_MirageBlade'), PAGE % ('V', 'V_Nightmare')
OURS = 'Prefab/Menu/Thumbnail/V/UBW_SkillMovieHolder_V_%s.pfb'
GAMBIT = ['40e597fe-8fd1-47b3-9b37-2ce1df14a0a1']         # SkillName_V_tagE_0510; then Spiral, Storm, Blistering, Heavy Rain: SkillName_G_tagE_1480 to 1510
FORMATIONS = ['afb86ae9-cb50-48e8-94fa-d91ee15e563e', 'f072e01c-6cb0-43ff-b172-38d2db4e467a', '094b8fb5-fec3-4d84-bcbc-0ce69da87479', 'de4dcc77-73a7-4974-82ae-b4781b8811e2']
NIGHT_A, NIGHTS = '494e265c-0ef8-4b28-869b-b5ab09265ee3', ('fc18d64f-db77-42ab-8a1e-6a9cce139500', '6eb341eb-5ec8-4ada-8724-4b4ad98af2df')      # names: Nightmare Combo A; Vergil's Beast Uppercut and Beowulf Combo B, whose entries become Rook Lift's and Combo C's (src/menu.lua)
PROMOTION, CAPTURE = '756d5d5a-7d06-4e3f-af1d-e11c7496b2f1', '71bda40f-0b26-47ac-aefc-517fd72256d4'      # the second: Vergil's, whose entry becomes Capture's
al = lambda p, a: (p + a - 1) // a * a
def text(d, p): p = al(p, 4); n, = struct.unpack_from('<I', d, p); return d[p + 4:p + 4 + 2 * n].decode('utf-16le').rstrip('\0'), p + 4 + 2 * n
def put(d, s): d += b'\0' * (al(len(d), 4) - len(d)); d += struct.pack('<I', len(s) + 1) + (s + '\0').encode('utf-16le')
class Page:
    """a prefab with one GameObject, its Transform and the SkillMovieDataHolder: instances 1, 2, then one ResourceList per skill, then the holder"""
    def __init__(s, d):
        s.d = d; _, s.ro, b = struct.unpack_from('<3Q', d, 16)          # where the paths begin, and the RSZ block
        assert d[b:b + 4] == b'RSZ\0'; s.ver, s.nobj, s.ninst, s.nud, _ = struct.unpack_from('<5I', d, b + 4); io, do, uo = struct.unpack_from('<3Q', d, b + 24); assert s.nud == 0
        s.objects = struct.unpack_from('<%di' % s.nobj, d, b + 48); s.infos = [d[b + io + 8 * i:b + io + 8 * i + 8] for i in range(s.ninst)]; s.entries = []
        n = s.ninst - 4; target = (s.infos[3]); assert all(x == target for x in s.infos[3:3 + n]); first = b + do
        # the first entry begins with the length of its movie's path, right behind the Transform
        path = '@UI/GUI/'.encode('utf-16le'); p = d.index(path, first) - 4; s.head = d[first:p]; s.start = first
        for _ in range(n):
            movie, p = text(d, p); picture, p = text(d, p); p = al(p, 8); g = d[p:p + 16]; name, p = text(d, p + 16); s.entries.append((movie, picture, g, name))
        s.v0 = d[p]; q = al(p + 1, 4); assert struct.unpack_from('<I', d, q)[0] == n; s.tail = d[q + 4 + 4 * n:]
    def build(s, entries):                               # only the data of the RSZ block is aligned, by its place in the file
        out = bytearray(s.d[:s.ro])
        for m, t, _, _ in entries:
            for x in (m, t): out += (x + '\0').encode('utf-16le')
        struct.pack_into('<I', out, 8, 2 * len(entries)); b = len(out); n = len(entries); struct.pack_into('<Q', out, 32, b)
        r = bytearray(b'RSZ\0' + struct.pack('<5I', s.ver, s.nobj, n + 4, 0, 0)) + b'\0' * 24 + struct.pack('<%di' % s.nobj, *(x if x < 3 else n + 3 for x in s.objects))
        io = len(r); r += b''.join(s.infos[:3] + [s.infos[3]] * n + [s.infos[-1]]); r += b'\0' * (al(b + len(r), 16) - b - len(r)); do = len(r); struct.pack_into('<3Q', r, 24, io, do, do); out += r; out += s.head
        for m, t, g, name in entries: put(out, m); put(out, t); out += b'\0' * (al(len(out), 8) - len(out)); out += g; put(out, name)
        out.append(s.v0); out += b'\0' * (al(len(out), 4) - len(out)); out += struct.pack('<I%di' % n, n, *range(3, n + 3)); return bytes(out) + s.tail
skill = lambda e: str(uuid.UUID(bytes_le=e[2]))            # the id of its name; the same as text (e[3]) is often that of another one and not used
if __name__ == '__main__':
    src, out = sys.argv[1:3]; page = lambda p: Page(open(native(src, p, '.16'), 'rb').read()); cane, abilities, blades, edge, red, night = (page(p) for p in (CANE, ABILITIES, BLADES, EDGE, NERO, NIGHTMARE))
    for p in (cane, blades, edge, red, night): assert p.build(p.entries) == p.d, 'not as the game writes it'
    gambit = [e for e in cane.entries if skill(e) in GAMBIT]; four = [e for e in blades.entries if skill(e) in FORMATIONS]; assert len(gambit) == 1 and len(four) == 4
    m, = [e for e in abilities.entries if skill(e) == PROMOTION]; write(out, OURS % 'Abilities', '.16', abilities.build(abilities.entries + gambit + [(m[0], m[1], uuid.UUID(CAPTURE).bytes_le, CAPTURE)])); write(out, OURS % 'Cane', '.16', cane.build(cane.entries + four))
    two = [e for e in red.entries if skill(e) in AERIAL]; assert len(two) == 2; write(out, OURS % 'Edge', '.16', edge.build(edge.entries + two))
    a, = [e for e in night.entries if skill(e) == NIGHT_A]; write(out, OURS % 'Nightmare', '.16', night.build(night.entries + [(a[0], a[1], uuid.UUID(x).bytes_le, x) for x in NIGHTS]))
