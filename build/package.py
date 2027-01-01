"""Package Unlimited Blake Works as one Fluffy Mod Manager zip (script, voice bank, effects).
usage: python3 build/package.py <build_mod.py's out dir> <folder with the extracted natives/> <out dir> <rszdmc5.json>
The first folder has the bank, the event list and poems.lua; the second Vergil's sword prefabs and effects and Royal Fork's two effects,
V's battle motion list, the state machine of V's upper layer, Vergil's Yamato and Force Edge motion lists, his collider file, the Behemoth's and Nightmare's (servant) collider files, and the Force Edge prefab with its effects (from the game's own archives, not from a mod's loose file).
The script is src/unlimited_blake_works.lua with the poem table and the other files of src/ put in."""
import os, re, shutil, subprocess, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(HERE, '..', 'src')
FORK = 'natives/x64/vfx/effectediter/efd_player/efd_pl0200/'
SOUND = {'pl0200_v.bnk.2.x64.en': 'natives/x64/sound/wwise/', 'snd_pl0200_v.wel.11': 'natives/x64/sound/resource/snd_eventlist/el_player/'}
NAME = 'Unlimited Blake Works'
ABOUT = 'V reads Auguries of Innocence from his book, and holding his cane attack summons canes in Vergil\'s sword formations; a tap is Vergil\'s scabbard combo. With three bars of DT he draws Vorpal Blade, his Mirage Edge (Change Weapon, LT by default). Needs REFramework.'

def script(poems):
    text = lambda p: open(p, encoding='utf8').read()
    main, canes, combo, mirage, drive, trip, gambit, menu, controls, recall, quick, arrive, skewer, airbook, leap, air, angelo, ride, ridecam, ridevoice, ridehints, nightmare, menublade, spawn, knightfall = (text(os.path.join(SRC, f + '.lua')) for f in ('unlimited_blake_works', 'summoned_canes', 'cane_combo', 'mirage_edge', 'drive', 'round_trip', 'gambit', 'menu', 'controls', 'recall', 'quick', 'arrive', 'skewer', 'airbook', 'leap', 'air', 'ride_angelo', 'ride', 'ride_camera', 'ride_voice', 'ride_hints', 'nightmare', 'menu_blade', 'spawn', 'knightfall'))
    asFunction = lambda code: '(function()\n' + code.rstrip() + '\nend)()'
    table = text(poems); table = table[table.index('return ') + len('return '):].rstrip()
    for mark, body in (('--@@POEMS@@', table), ('--@@CANES@@', asFunction(canes)), ('--@@COMBO@@', asFunction(combo)), ('--@@ANGELO@@', ';' + asFunction(angelo)), ('--@@RIDE@@', asFunction(ride)), ('--@@RIDECAM@@', ';' + asFunction(ridecam)), ('--@@RIDEVOICE@@', ';' + asFunction(ridevoice)), ('--@@RIDEHINTS@@', ';' + asFunction(ridehints)), ('--@@NIGHTMARE@@', asFunction(nightmare)), ('--@@MIRAGE@@', asFunction(mirage)), ('--@@DRIVE@@', ';' + asFunction(drive)), ('--@@TRIP@@', ';' + asFunction(trip)), ('--@@GAMBIT@@', ';' + asFunction(gambit)), ('--@@MENU@@', ';' + asFunction(menu)), ('--@@CONTROLS@@', asFunction(controls)), ('--@@RECALL@@', ';' + asFunction(recall)), ('--@@QUICK@@', ';' + asFunction(quick)), ('--@@ARRIVE@@', ';' + asFunction(arrive)), ('--@@SKEWER@@', ';' + asFunction(skewer)), ('--@@AIRBOOK@@', ';' + asFunction(airbook)), ('--@@LEAP@@', ';' + asFunction(leap)), ('--@@AIR@@', ';' + asFunction(air)), ('--@@MENUBLADE@@', ';' + asFunction(menublade)), ('--@@KNIGHTFALL@@', asFunction(knightfall)), ('--@@SPAWN@@', asFunction(spawn))):
        assert main.count(mark) == 1, mark; main = main.replace(mark, body)
    return main

if __name__ == '__main__':
    built, game, out, rsz = sys.argv[1:5]; code = script(os.path.join(built, 'poems.lua'))
    version = re.search(r'^-- v(\S+)$', code, re.M).group(1); mod = os.path.join(out, NAME)
    shutil.rmtree(mod, ignore_errors=True); os.makedirs(os.path.join(mod, 'reframework', 'autorun'))
    open(os.path.join(mod, 'reframework', 'autorun', 'unlimited_blake_works.lua'), 'w', encoding='utf8', newline='\n').write(code)
    run = lambda tool, *a: subprocess.run([sys.executable, os.path.join(HERE, tool), *a], check=True, stdout=subprocess.DEVNULL)
    for folder in SOUND.values(): os.makedirs(os.path.join(mod, folder), exist_ok=True)
    run('add_lines.py', *(os.path.join(built, f) for f in SOUND), *(os.path.join(mod, folder, f) for f, folder in SOUND.items()))
    run('build_sword_colours.py', game, mod)
    run('build_cane_efx.py', *(os.path.join(game, FORK, 'efd_03_%s.efx.1769672' % n) for n in ('pl0200_400_00', 'shl0200_000_00')), os.path.join(mod, FORK))
    run('build_motions.py', game, mod); run('build_mirage_edge.py', game, mod, rsz); run('build_menu.py', game, mod); run('build_come_back.py', game, mod, rsz); run('build_ride.py', game, mod); run('build_leap.py', game, mod); run('build_eye.py', game, mod); run('build_gleam.py', game, mod); run('build_knightfall.py', game, mod, rsz); run('build_knightfall_motions.py', game, mod); run('build_knightfall_effects.py', game, mod, rsz); run('build_knightfall_prefab.py', game, mod, rsz)
    art = os.path.join(built, 'art')                     # V's pictures in the character select (tools/art; ubw_art.tar in the kit)
    if os.path.isdir(art): shutil.copytree(art, mod, dirs_exist_ok=True)
    else: print('without the pictures: no', art)
    open(os.path.join(mod, 'modinfo.ini'), 'w', newline='\n').write('name=%s\ndescription=%s\nauthor=K\nversion=%s\n' % (NAME, ABOUT, version))
    path = os.path.join(out, 'Unlimited-Blake-Works-%s.zip' % version)
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
        for root, _, files in sorted(os.walk(mod)):
            for f in sorted(files): z.write(os.path.join(root, f), os.path.relpath(os.path.join(root, f), out))
    print(path, os.path.getsize(path), 'bytes')
