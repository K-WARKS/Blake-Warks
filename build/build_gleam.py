"""The flash on V's blade that says "the pause is over": the Proto Angelo's glint for his command to the Scudos, and its sound.
usage: python3 build/build_gleam.py <folder with the extracted natives/> <out folder>
His fills the screen (K: a lot stronger on V): it has a blur of the whole picture, a light that reaches 30 m and a glow 10 m wide, for a boss far away. Ours is the glint alone, smaller.
Its sound is in his own bank, which is there only with him. So it goes into the bank of the sword (Vergil's Mirage Edge, whose sounds V's blade has), under a number of its own. In Nightmare's, where the sound of his eye is, it stayed silent (K)."""
import os, struct, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from build_sword_colours import native, write
from build_cane_efx import Efx, TRANSFORM3D
from hircedit import Bank, fnv1_32, wel_add
STAYS, SIZE = ('グロー', 'フレア０', 'グロー　外', 'グロー　ライン'), 0.6
FROM, OURS, VERSION = 'VFX/EffectEditer/EFD_Enemy/EFD_em0601/efd_03_em0601_001_00.efx', 'VFX/EffectEditer/EFD_Player/UBW_Gleam/efd_03_ubw_gleam.efx', '.1769672'
BANK, LIST, SIGNAL, BACK = 'Sound/Wwise/%s.bnk', 'Sound/Resource/snd_eventlist/%s.wel', 2439359924, 3569142403      # SND_MOT_EM0601_FX_SIGNAL_SEND; the blade put on the back, whose entry ours is made after
TAG = 'blake_warks_gleam'; REQUEST = fnv1_32(TAG)            # src/mirage_edge.lua asks for this

if __name__ == '__main__':
    src, out = sys.argv[1:3]; e = Efx(native(src, FROM, VERSION)); e.keep(STAYS)
    for nm in STAYS:
        assert [e.get(nm, TRANSFORM3D, i, 'f') for i in (6, 7, 8)] == [1, 1, 1], nm
        e.put(nm, TRANSFORM3D, 6, SIZE, SIZE, SIZE)
    write(out, OURS, VERSION, bytes(e.d)); print('gleam', len(e.d), 'bytes; its sound', REQUEST)
    read = lambda p, v: open(native(src, p, v), 'rb').read(); his, sword = Bank(read(BANK % 'em0601_sfx', '.2.x64')), Bank(read(BANK % 'wp08_001_bst', '.2.x64')); d = read(LIST % 'el_enemy/snd_em0601_sfx', '.11'); own = LIST % 'el_weapon/snd_wp08_001_bst'
    event, = [ev for r, ev in (struct.unpack_from('<2I', d, 0x204 + 62 * i) for i in range(struct.unpack_from('<I', d, 0x200)[0])) if r == SIGNAL]
    new = sword.graft(his, [event], TAG); write(out, BANK % 'wp08_001_bst', '.2.x64', sword.build()); write(out, own, '.11', wel_add(read(own, '.11'), [(REQUEST, new[event])], BACK))
