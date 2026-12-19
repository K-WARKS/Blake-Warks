# Handoff: Unlimited Blake Works (repo K-WARKS/Blake-Warks)

_State of 2026-12-19, v0.6.4-alpha. Read this whole, then only the doc your task needs. History: `docs/STATUS.md` (grep it)._

## What it is
A V overhaul for DMC5 (Steam) by K: REFramework Lua script plus natives, one Fluffy mod.
- **Book:** done. A tap reads a stanza, holding reads on; Auguries of Innocence, Angel under one bar of DT, slots for poems with a direction.
- **Summoned canes** (Vergil's four formations): done. `docs/CANES.md`.
- **Cane combo** (tap = two scabbard hits): done. `docs/CANE_COMBO.md`.
- **Mirage Edge:** in progress. `docs/MIRAGE_EDGE.md` has the design K settled and how it works.

## K's last run (v0.6.3-alpha, 2026-12-19)
Good: the missing pips flash red (empty ones too) and a partly filled one shows its charge afterwards; the grunts in Combo A. Wrong, and fixed in v0.6.4, **not yet run by K**:
- Empty pips stayed full and grey after the flash. They are left in STAGE 0 now; the state DEFAULT sets nothing. This is read from the HUD file, so only his run proves it.
- The particles on drawing the blade were not there: the recolouring had written into a texture path of the effect. The same fault had cost the violet and custom canes the glow of a
  hit, and the thrust (third swing of Combo A) the waves in its wind-up, since they were made. K may notice those coming back.

K has the Fluffy zip of v0.6.4 (the first since v0.3.0); the same files are placed by hand. The logging and the test button are out; errors still go to the log (`grep UBW`).

## Next
1. **K's answer on v0.6.4** (full restart): empty DT gauge + D-pad right, then drawing the blade, then the third swing.
2. **High Time** (lock-on + back + B on the ground). Settled: "Settled by K" in `docs/MIRAGE_EDGE.md` (the slash always works; the rise by holding B needs Griffon or full DT; he lifts V by
   the cane in his right hand). First look, then use the grill-me skill on what is open, then build after K's yes.
   - Vergil: motions 200/201 in `pl0800_forceedge.motlist` (`vfxids.py`), state machine `Forceedge` in `pl0800.motfsm2` (`bhvt.py`, `curve.py`): hits, rise, how holding is read, sounds, effects.
   - V: Griffon's double jump (`JumpAction`, `IKHandL`, motion 1060) and back dodge: how the game calls Griffon, when he is free, what it costs, how V hangs on him.
   - Conflict to solve: V takes Griffon with his **left** hand, which has the blade. K wants the cane hand.
   - Also open: what K sees and hears when Griffon is busy; whether the enemy goes up with him as with Vergil; what V may do at the top (Helm Breaker follows naturally).
   - Build on what Helm Breaker proved: own motion in the place of V's, `speedY` per frame, one request per frame of a hit window, ground effects with `IsLanding`.
3. With it, since the motions are built anew: **standing, he snaps a little fast into V's idle** after the blade is on the back. A longer tail would fix it.
4. **Stinger** (Shadow as the wave under his feet). Then perhaps Nero's aerial moves on plain B in the air, then small tests for the native button menu and the shop.
5. Idea of K's, not looked into: a weapon carousel in V's HUD. V has no weapon system, so it could only be for show.

## Lessons
- **Vergil's numbers come in three concentration levels, and V has no concentration.** Levels 2 and 3 are built for Vergil's afterimages: the same slash hits two or three
  times. Take timing, hit count and effects from level 1; level 2 only says how much damage a whole slash should do. Check this for every move.
- Look at what Vergil's motion does around the frames you cut (hand-over of the blade, cancel windows) before blending anything in.
- An effect that "starts" and shows nothing: its emitter group (`GroupNameParameters`) is wrong, or it stands in the wrong place. Copy *all* fields of the game's own element: those on
  the ground have `IsLanding` (a ray finds the floor, `SearchTerrainDistance` up and down). In the first frame of a landing he may not be down yet.
- **The dump lists properties the script can't call.** `via.gui.Mesh` `VariableFloat0/1` exist for reflection only; REFramework ignores such a call without an error. A setter counts
  only if it has an address in the method list, and reading the value back proves it.
- A GUI panel takes an unknown state name without an error and reads back an empty one. Check names against the code that sets them (`updateDevilTrigger` for the DT bars).
- HUD colours: set `ColorScale` before `LateUpdateBehavior`, or the game sets its own again; over 1 it glows.
- A missing layer or a whole missing effect after editing an `.efx`: compare its strings with the original's. One spoiled path and the game drops it without an error. `recolour` checks that now.
- Mirroring a move also means mirroring its slash marks, knock directions and effect offsets.
- **Motions in a motion list must be in the order of their ids.** Out of order, some are found and some aren't: bare skeleton, no frames, his state never ends.
- The stand-ins must behave like the engine where it counts: all callbacks of an event run, and a motion that can't be found must fail the test.
- In Lua, `tostring(try(...))` fails when the call returns nothing; write `tostring((try(...)))`.
- `pakx.py` says MISSING for files that a Fluffy mod has replaced (K has Vergil motion mods). Take those from the patch archive by entry.

## Setup for a chat
1. Clone this repo (push access; GitHub's "moved" notice is harmless). Work goes straight to `main`.
2. K's PC through the device bridge: the game folder and the scratch folder. If one isn't connected, ask K to add it; don't work blind.
3. **Research kit**, only for looking into the game or building natives: `<scratch>/_blake_work/kit` (`README.txt` lists every tool). Stage its files with `../exe.bin` and
   `../funcs.tsv`, run `bash setup.sh`: disassembler, type dump, readers for prefabs, effects, colliders, motions and state machines, all files extracted so far, and the inputs of
   `build/package.py`. Don't extract or write these again; put new ones back with `make.sh`.
4. Build: `python3 build/package.py ../w/build ../w/src13 ../w/pkg ../w/rszdmc5.json`. It puts `src/*.lua` and the poem table into one script and makes the zip. Voice bank:
   `docs/CANES.md`, Item 1.
5. Test before K does: `tools/test_book.py <built script>`, `tools/test_combo.py src/cane_combo.lua`, `tools/test_mirage.py src/mirage_edge.lua`, the kit's `mock9.py <built script>`.
6. Deploy: one tar through `device_commit_files` (25 MB at most per file) into the scratch folder, unpacked over the game folder with `tar xf … --overwrite`. Check the version line and
   the md5 there. Script only: K resets scripts. New or changed natives: the game must be restarted; say so.
7. Read `<game>/re2_framework_log.txt` (grep `UBW`) and `<game>/reframework/data/unlimited_blake_works.json` (K's settings) yourself after his run.
8. Before every push: `git add -A`, then scan the index for K's names, drive letters and user folders. Nothing that identifies K or his machine goes in.

Don't touch: `reframework/autorun/dante_power_chord.lua` and its json, `reframework/plugins/sssiyan.dll`, `coop_trainer.dll`. Installed beside this: REFramework nightly, Fluffy.
K's rules for working are in the claude.ai Project's instructions.

## The repo
`src/` four Lua modules (the main file has the book; `shared` connects them) · `build/` makes the natives and the zip · `tools/` readers and stand-in tests · `docs/` this, STATUS (history),
MIRAGE_EDGE, CANE_COMBO, CANES · `research/` dumps of V's sounds.
