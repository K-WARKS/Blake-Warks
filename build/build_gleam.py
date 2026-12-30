"""The flash on V's blade that says "the pause is over": the Proto Angelo's glint for his command to the Scudos, and its sound.
usage: python3 build/build_gleam.py <folder with the extracted natives/> <out folder>
His fills the screen (K: a lot stronger on V): it has a blur of the whole picture, a light that reaches 30 m and a glow 10 m wide, for a boss far away. Ours is the glint alone, smaller.
Its sound is in his own bank, which is there only with him. Nightmare's is there with every V, so it goes in there, under a number of its own; as loud as Nightmare's eye (kit levels.py: -21.4 and -21.3 dB)."""
import os, struct, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from build_sword_colours import native, write
from build_cane_efx import Efx, TRANSFORM3D
from hircedit import Bank, fnv1_32, wel_add
STAYS, SIZE = ('グロー', 'フレア０', 'グロー　外', 'グロー　ライン'), 0.6
FROM, OURS, VERSION = 'VFX/EffectEditer/EFD_Enemy/EFD_em0601/efd_03_em0601_001_00.efx', 'VFX/EffectEditer/EFD_Player/UBW_Gleam/efd_03_ubw_gleam.efx', '.1769672'
BANK, LIST, SIGNAL, EYE = 'Sound/Wwise/%s_sfx.bnk', 'Sound/Resource/snd_eventlist/el_enemy/snd_%s_sfx.wel', 2439359924, 0xE2E66129      # SND_MOT_EM0601_FX_SIGNAL_SEND; Nightmare's eye, whose entry ours is made after
TAG = 'blake_warks_gleam'; REQUEST = fnv1_32(TAG)            # src/mirage_edge.lua asks for this

if __name__ == '__main__':
    src, out = sys.argv[1:3]; e = Efx(native(src, FROM, VERSION)); e.keep(STAYS)
    for nm in STAYS:
        assert [e.get(nm, TRANSFORM3D, i, 'f') for i in (6, 7, 8)] == [1, 1, 1], nm
        e.put(nm, TRANSFORM3D, 6, SIZE, SIZE, SIZE)
    write(out, OURS, VERSION, bytes(e.d)); print('gleam', len(e.d), 'bytes; its sound', REQUEST)
    read = lambda p, who, v: open(native(src, p % who, v), 'rb').read(); his, hers = Bank(read(BANK, 'em0601', '.2.x64')), Bank(read(BANK, 'em5802', '.2.x64')); d = read(LIST, 'em0601', '.11')
    event, = [ev for r, ev in (struct.unpack_from('<2I', d, 0x204 + 62 * i) for i in range(struct.unpack_from('<I', d, 0x200)[0])) if r == SIGNAL]
    new = hers.graft(his, [event], TAG); write(out, BANK % 'em5802', '.2.x64', hers.build()); write(out, LIST % 'em5802', '.11', wel_add(read(LIST, 'em5802', '.11'), [(REQUEST, new[event])], EYE))
