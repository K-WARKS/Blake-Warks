# Making and checking animation

New motions are judged on **V's own model**, not on stick figures. A stick figure can't show an arm inside a trunk; that cost us five versions of one blow (v0.11.1 to v0.11.5). `tools/model` puts V's real body, head, hair and cane into our motion files.

## Setup in a new chat (about a minute; the big research kit is not needed for looking)
The models are Capcom's: they stay on K's PC and never go into this repo.
1. Stage two files from K's PC: `<scratch>/_blake_work/out56.tar` (9 MB: V's meshes) and the installed motions, `<game>/natives/x64/animation/player/pl0200/motlist/pl0200_ubw_mirage.motlist.85` (3 MB; `pl0200_ubw_cane.motlist.85` for the cane combo).
2. `pip install --break-system-packages numpy scipy pillow zstandard matplotlib`, then `python3 tools/model/unpack.py <staged out56.tar>`. It unpacks to `$KIT/sh/out56`; `KIT` is `/home/claude/w` unless set. `gcc` (the rasteriser builds itself) and `ffmpeg` (films) are there.
3. `python3 tools/model/look.py /tmp/a.png <motlist> 17:20,22,24,28,40 clip,right,top`, and look at the picture.

If `out56.tar` is gone, make it again on K's PC, in `_blake_work`: copy `tools/pakx.py` and `tools/model/files.txt` there, `python3 pakx.py "<game>" out56 files.txt && tar cf out56.tar out56`. A line `MISSING` means that a Fluffy mod has blanked the file or that the path is wrong.
To *build* motions (`build/build_motions.py`) the research kit is needed: HANDOFF, "Setup for a chat".

## Tools
| `tools/model/` | |
|---|---|
| `look.py <out.png> <motlist> <id:frames> <views> ...` | frames side by side. Views: front, back, right, left, top, fr, fl, clip (K's usual camera, behind his right). Red arm: the cane's; blue: the blade's |
| `audit.py <motlist> <id[:from:to]> ...` | what goes into V's body, in cm by frame: both arms, cane and blade against trunk, legs, head. 1 to 4 cm is contact: the trunk is measured as a hull, a little fatter than he is, and the coat's skirt is cloth in the game and not measured |
| `inside.py <motlist> <id> <from> <to>` | only the cane's arm and the cane against the trunk, short |
| `jump.py <motlist>` | links between motions, pressed early and late, with several blends: the biggest step in cm per frame. The pairs are in the file |
| `film.py <out.mp4> <motlist> <id:from:to:blend> ...` | motions in a row as the game blends them, three sides, slow and then at full speed. For K, before he restarts the game. Takes 1 to 2 minutes for 100 frames: run it in the background |
| `body.py` | the reader for `.mesh`, skinning, drawing; `Chain` plays motions one after the other. `unpack.py`, `files.txt`: setup |

| `tools/` | |
|---|---|
| `mot.py <motlist> <id>` | a motion's sequence tracks (hits, windows, sounds); reads joints for all the others |
| `follow.py` | degrees per frame of an arm after a blow, to compare with the game's own |
| `rest.py` | how a motion comes to rest, against V's idle (cane, head, chest) |
| `canearm.py`, `stick.py` | quick figures without the model: for a first idea only |
| `spin.py`, `rootz.py`, `kids.py` | how far hips turn, how far a motion goes, how it moves its character |
| `pakx.py`, `zero.py` | on K's PC: files out of the game's archives by path; motion lists that a Fluffy mod has blanked |

`sheet.py`, `trans.py` and the rest that read the game's state machines need extracted files and stay in the research kit.

## How to make a motion
1. **Port first.** Run the kit's `sheet.py` on the original. Keep its body, its timing and its windows.
2. **Find the game's own pose** for what V has to do differently, and take it from a frame (the hilt on his back: frame 118 of 10; the stoic arm: the second cane hit).
3. **Keep a limb on the body part that carries it.** Work in the chest's space. In a heavy blow the chest turns by more than 90 degrees: that swings the arm by itself. An arm steered in world space ends up inside him.
4. **From pose to pose with few keys** and one direction, each joint a little after the one before (collarbone, upper arm, forearm, wrist). Then let it keep the speed that it has when the body stops, and come back once. No springs, no second motion mixed in on top.
5. **Nothing freezes:** V's own arms never go much under 1 degree per frame after a blow.
6. **A weapon lies along z of its hand's joint.** If it has to go round him, give it a path on the outside, and turn it in the fingers (`rounded()`), not by the wrist.
7. **Settle into V's idle, not Vergil's** (`settled()`): neck and cane early, the rest after, the blade's arm last.
8. **Check before K sees it:** `look.py` from at least three sides in every fast frame; `audit.py`; `jump.py` for every link, pressed at the first and at the last possible frame; a film for K.
9. If K rejects the same thing twice, the idea is wrong, not the number: look for the cause on the model or frame by frame in his clip (`ffmpeg -i clip -vsync 0 %03d.png`).

Examples in `build/build_motions.py`: `thrown()` (the stoic arm, Combo A's last blow), `drawn()` (the blade drawn from the back), `rounded()` (the cane carried round him), `settled()`.

**Long motions:** over 255 frames a track's frame numbers take two bytes (4 in the top bits of its flags, as in the game's own long motions); `track()` does that. A loop of the game's is built as one motion with its rounds in it (RUSH, FLURRY) and left by the script, because V's states end with their motion.

## Known contact, not fixed (audit of v0.11.7)
K has seen and accepted these moves; have a look when one of them is worked on anyway. Centimetres are the worst frame.
- 15: cane in the left thigh at 24-33 (7). 16: thigh at 0-1 (6) and 53-56 (6). 17: left hand at the thigh at 24-26 and 61-68 (6).
- 32 (Helm Breaker's landing): left hand at the trunk at 1-32 (9). 33, 36 (High Time): cane at the head at 29-32 and 8-11 (8). 61: blade at the head at 41-42 (6).

## Motions from outside: the viewer

K was given 35 `.fbx` of V and the familiars (90 takes; a 3ds Max Biped in metres, Y up, 60 frames a second, V's size; `<scratch>/DMC5/anims`). `python3 tools/viewer/bake.py <folder with the .fbx> <out>` (needs the kit and V's model, as `tools/model`)
puts every take on V's model (52) or keeps it as a skeleton (38: Griffon, Shadow, Nightmare) and writes `model.js` and `clips.js` for `viewer.html`. K has it in `<scratch>/DMC5/V Animation Viewer`, with `three.js` beside it; game data, never in the repo.
- `fbxanim.py` reads the `.fbx` itself (curves, axes, parents), without Blender. `retarget()` in `bake.py`: each bone turns as the clip's does from its rest pose; the two rests are laid over each other by two directions of the limb. Hands within 5 to 8 cm, feet within 2 to 5 of the clip's (V's arms are shorter).
- The cane and the book have tracks of their own (`WEAPON1_RIGHTHAND`, along its x; `WEAPON2_LEFTHAND`).
- **For a move in the mod** the same result can go into a motion list through `build/build_motions.py` (V's own bones, local turns): the step from one to the other isn't written yet.
