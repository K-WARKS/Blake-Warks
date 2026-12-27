"""The flash at Nightmare's eye that says "now": from here on a B is Combo B (K). Three to choose from, all the game's own, each a copy under a name of our own.
usage: python3 build/build_eye.py <folder with the extracted natives/> <out folder>
  own     efd_03_em5802_000_00, what lights up in his eye when he awakes: only the flash of it, without the glow that stays
  vergil  efd_03_pl0800_003_20, Vergil's "ready" of the Just Judgement Cut, in V's colours as the rest of Vergil's effects here
  nero    efd_wp00_001_007_00, the Red Queen's "now" of the Exceed
A layer hangs on the joint that it names: Eye in the first; root and _001 in the others, and he has a root, at his feet. So those get his Neck, which has as many letters and holds his eye without any play
(motion 20/10), and the way from there to the eye and 0.3 m on along its gaze, where his own flash is."""
import os, struct, sys
from build_sword_colours import native, wide, recolour
from build_cane_efx import Efx, TRANSFORM3D
EYE, GAZE, OUT = (-0.001, 0.289, 0.141), (0.105, 0.864, 0.493), 0.3      # from Neck, metres
AT = tuple(e + OUT * g for e, g in zip(EYE, GAZE))
STAYS = ('左目', '発光0', '発光4', '発光5', '発光6', 'ヒダリメグロー', '左目中心')
FROM = {'own': ('VFX/EffectEditer/EFD_Enemy/EFD_em5802/efd_03_em5802_000_00.efx', None),
        'vergil': ('VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_003_20.efx', 'root'),
        'nero': ('VFX/EffectEditer/EFD_Player/EFD_Weapon/EFD_wp00_001/efd_wp00_001_007_00.efx', '_001')}
OURS, VERSION = 'VFX/EffectEditer/EFD_Enemy/UBW_Eye/efd_03_ubw_eye_%s.efx', '.1769672'

def eye(path, name, joint):
    e = Efx(path)
    if joint is None:
        assert set(STAYS) <= set(e.layers); e.keep([nm for nm in e.layers if nm not in STAYS]); return bytes(e.d)
    old, new = wide(joint + '\0'), wide('Neck\0'); assert len(old) == len(new)
    for nm, (o, end) in e.layers.items():
        assert e.d[o:end].count(old) == 1, (name, nm); i = e.d.index(old, o); e.d[i:i + len(new)] = new
        x = [e.get(nm, TRANSFORM3D, k, 'f') for k in range(3)]; assert max(map(abs, x)) < 0.1, (nm, x); e.put(nm, TRANSFORM3D, 0, *AT)
    d = bytes(e.d); return recolour(d, 'VW')[0] if name == 'vergil' else d

if __name__ == '__main__':
    src, out = sys.argv[1:3]
    for name, (path, joint) in FROM.items():
        d = eye(native(src, path, VERSION), name, joint); f = native(out, OURS % name, VERSION); os.makedirs(os.path.dirname(f), exist_ok=True); open(f, 'wb').write(d); print(name, len(d), 'bytes')
