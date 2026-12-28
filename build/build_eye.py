"""The flash at Nightmare's eye that says "now": from here on a B is Combo B (K's pick out of three; the other two were Vergil's "ready" of the Just Judgement Cut and the Red Queen's "now").
usage: python3 build/build_eye.py <folder with the extracted natives/> <out folder>
A copy of efd_03_em5802_000_00, what lights up in his eye when he awakes: only the flash of it, without the glow that stays. Its layers hang on his joint Eye by themselves."""
import os, sys
from build_sword_colours import native
from build_cane_efx import Efx
STAYS = ('左目', '発光0', '発光4', '発光5', '発光6', 'ヒダリメグロー', '左目中心')
FROM, OURS, VERSION = 'VFX/EffectEditer/EFD_Enemy/EFD_em5802/efd_03_em5802_000_00.efx', 'VFX/EffectEditer/EFD_Enemy/UBW_Eye/efd_03_ubw_eye_own.efx', '.1769672'

if __name__ == '__main__':
    src, out = sys.argv[1:3]; e = Efx(native(src, FROM, VERSION)); assert set(STAYS) <= set(e.layers); e.keep([nm for nm in e.layers if nm not in STAYS])
    f = native(out, OURS, VERSION); os.makedirs(os.path.dirname(f), exist_ok=True); open(f, 'wb').write(bytes(e.d)); print('eye', len(e.d), 'bytes')
