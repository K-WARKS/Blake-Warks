# How to keep a DMC5 mod healthy

What is known about it outside this repo (read 2027-01-01 by three research agents; sources with every point), and what it means for Unlimited Blake Works:
- `modding/reframework.md`: Lua in REFramework: lifetime of objects, hooks, threads, order of a frame, speed, builds.
- `modding/practice.md`: how larger mods are made, what breaks them on other machines, what a mod page and a bug report need.
- `modding/assets.md`: tools for the files of DMC5, what they can do, prefabs, cloth, motions, trees, effects, packaging.

What we found out ourselves is in `HANDOFF.md`, *Lessons*; where the two disagree, ours has been seen in the game.

## Checked by us
- **The last stable REFramework is from 2025-03-04 (v1.5.9.1); K's nightly is 731 commits further.** What lies between and concerns us (read in the repository): numbers are encoded by the type of the parameter (`37c843e`, 2026-11-17; before, a whole number given for a Single arrived as rubbish), elements of the game's arrays can be written in DMC5 (`0a4cfb7`, 2026-11-23), callbacks run in a managed frame of the engine (`b4299b5`, 2026-12-09), settings are saved in one piece (`37ec82d`, 2026-10-31). UBW has only ever run on builds with all of these.
- **Our hooks hand every return value on** (all with a second function looked at) and keep what they carry in `thread.get_hook_storage()`. No `add_ref_permanent`. Settings are merged over defaults, changes to the game's objects undone in `re.on_script_reset`.
- **We replace few of the game's files:** some 330 files have names of our own. Eleven are the game's: `pl0200_override.motfsm2`, and five sound banks with their event lists (V's voice, the Empusa Queen's, the Proto Angelo's and Nightmare's sounds, the Force Edge's). Any mod with one of these clashes with us. V's voice bank is the English one only (`.en`): who plays with Japanese voices hasn't our lines (not tried).

## More in assets, less in script: where it helps (K's question, 2027-01-01)
New files of our own are the healthy kind: nobody else touches them, and a patch of the game doesn't either. Changed files of the *game* are the other kind: they clash with every mod that has the same file (Enhanced V: V's state machine and `pl0200.rcol`), and after an update the old one may not load. So:

| What | Now | Better |
| --- | --- | --- |
| Knightfall's horse, knight, cloth, reins | made piece by piece in script | prefab of our own (next step) |
| Knightfall's clean gallop loop, arm outward, weapon's leftovers | corrected every frame | motlist of our own |
| Numbers of hits in files of ours (Mirage Edge, Knightfall, the captured demons' own) | written in at run time | in the file when it is built; the script keeps only what changes in play |
| V's moves as states | script puts him into states of `pl0200_override.motfsm2` | leave it: more states in there means more of a file that others change too |
| Input, camera, rules, what depends on the moment | script | script |

- **The prefab out of the gallery's scene:** REE-Lib (.NET, MIT, kept up) does just this: `ScnFile.ExtractGameObjectToPfb`; RszTool can copy an object from a scene into a prefab. Either, or our own writer checked against one of them. Spawning as EMV Engine does it: path, `set_Standby(true)`, `instantiate` in a later frame, into a folder that exists.
- **Whirling or trembling cloth: nobody has written down a cause.** Ours to find (`KNIGHTFALL.md`, *The prefab*: the boss pins both ends of the reins by script).

## To do
1. **Ask for the build at the start:** `reframework:get_commit_count()` below that of `b4299b5` (2457) gets a line in our menu and the log, "made for a newer REFramework", instead of faults nobody can explain. Log UBW's version, the build, DX11 or 12.
2. Mod page: the build needed (nightly, by date), the tested game version, known clashes, what to send with a bug (`re2_framework_log.txt`, the crash dump, other mods, mission, move).
3. Hit numbers into the files (table above), with the next change of each.
4. One run at 30, 60 and 120 frames a second, and through cutscene, death, retry and a change of character while he rides.
