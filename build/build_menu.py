"""The clip of Gambit for the Abilities page of the list of skills. The page has a prefab with the clips and pictures of its skills; the game's own still holds some of the cane's that
nothing shows. Ours is a copy in which the last of those is Gambit's; the script puts it in the place of the game's (src/gambit.lua).
usage: python3 build_menu.py <folder with the extracted natives/> <out natives/ folder>"""
import os, sys, uuid
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_sword_colours import native, write
PAGE, OURS = 'Prefab/Menu/Thumbnail/V/SkillMovieHolder_V_Abilities.pfb', 'Prefab/Menu/Thumbnail/V/UBW_SkillMovieHolder_V_Abilities.pfb'
CHECKMATE, GAMBIT, WRONG = 'f34ecc86-bd9c-4181-806d-7288fef79cc6', '40e597fe-8fd1-47b3-9b37-2ce1df14a0a1', '78c085f2-d603-4927-8475-e6ce84d95693'      # SkillName_V_tagE_0500, _0510; what the unused ones have
if __name__ == '__main__':
    src, out = sys.argv[1:3]; d = bytearray(open(native(src, PAGE, '.16'), 'rb').read()); u = lambda s: s.encode('utf-16le')
    for a, b, n in ((u('Cane/SkillName_V_tagE_0500'), u('Cane/SkillName_V_tagE_0510'), 4), (uuid.UUID(CHECKMATE).bytes_le, uuid.UUID(GAMBIT).bytes_le, 1)):
        assert d.count(a) == n and len(a) == len(b), (a, d.count(a)); d = d.replace(a, b)
    i = d.rindex(u(WRONG)); assert i > d.rindex(u('Cane/SkillName_V_tagE_0510')); d[i:i + 72] = u(GAMBIT); write(out, OURS, '.16', bytes(d))
