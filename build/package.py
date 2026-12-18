"""Package Unlimited Blake Works as one Fluffy Mod Manager zip (script, voice bank, effects).
usage: python3 build/package.py <build_mod.py's out dir> <folder with the extracted natives/> <out dir>
The first folder has the bank, the event list and poems.lua; the second Vergil's sword prefabs and effects and Royal Fork's two effects.
The script is src/unlimited_blake_works.lua with the poem table and src/summoned_canes.lua put in."""
import os, re, shutil, subprocess, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(HERE, '..', 'src')
FORK = 'natives/x64/vfx/effectediter/efd_player/efd_pl0200/'
SOUND = {'pl0200_v.bnk.2.x64.en': 'natives/x64/sound/wwise/', 'snd_pl0200_v.wel.11': 'natives/x64/sound/resource/snd_eventlist/el_player/'}
NAME = 'Unlimited Blake Works'
ABOUT = 'V reads Auguries of Innocence from his book, and holding his cane attack summons canes in Vergil\'s sword formations. Needs REFramework.'

def script(poems):
    text = lambda p: open(p, encoding='utf8').read()
    main, canes = text(os.path.join(SRC, 'unlimited_blake_works.lua')), text(os.path.join(SRC, 'summoned_canes.lua'))
    table = text(poems); table = table[table.index('return ') + len('return '):].rstrip()
    for mark, body in (('--@@POEMS@@', table), ('--@@CANES@@', '(function()\n' + canes.rstrip() + '\nend)()')):
        assert main.count(mark) == 1, mark; main = main.replace(mark, body)
    return main

if __name__ == '__main__':
    built, game, out = sys.argv[1:4]; code = script(os.path.join(built, 'poems.lua'))
    version = re.search(r'^-- v(\S+)$', code, re.M).group(1); mod = os.path.join(out, NAME)
    shutil.rmtree(mod, ignore_errors=True); os.makedirs(os.path.join(mod, 'reframework', 'autorun'))
    open(os.path.join(mod, 'reframework', 'autorun', 'unlimited_blake_works.lua'), 'w', encoding='utf8', newline='\n').write(code)
    for f, folder in SOUND.items(): os.makedirs(os.path.join(mod, folder), exist_ok=True); shutil.copy(os.path.join(built, f), os.path.join(mod, folder))
    run = lambda tool, *a: subprocess.run([sys.executable, os.path.join(HERE, tool), *a], check=True, stdout=subprocess.DEVNULL)
    run('build_sword_colours.py', game, mod)
    run('build_cane_efx.py', *(os.path.join(game, FORK, 'efd_03_%s.efx.1769672' % n) for n in ('pl0200_400_00', 'shl0200_000_00')), os.path.join(mod, FORK))
    open(os.path.join(mod, 'modinfo.ini'), 'w', newline='\n').write('name=%s\ndescription=%s\nauthor=K\nversion=%s\n' % (NAME, ABOUT, version))
    path = os.path.join(out, 'Unlimited-Blake-Works-%s.zip' % version)
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
        for root, _, files in sorted(os.walk(mod)):
            for f in sorted(files): z.write(os.path.join(root, f), os.path.relpath(os.path.join(root, f), out))
    print(path, os.path.getsize(path), 'bytes')
