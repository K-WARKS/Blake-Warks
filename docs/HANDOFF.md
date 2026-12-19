# Handoff: Unlimited Blake Works (repo K-WARKS/Blake-Warks)

_State of 2026-12-19, v0.6.2-alpha. Read this whole, then only the doc your task needs. History: `docs/STATUS.md` (grep it)._

## What it is
A V overhaul for DMC5 (Steam) by K: REFramework Lua script plus natives, one Fluffy mod.
- **Book:** done. A tap reads a stanza, holding reads on; Auguries of Innocence, Angel under one bar of DT, slots for poems with a direction.
- **Summoned canes** (Vergil's four formations): done. `docs/CANES.md`.
- **Cane combo** (tap = two scabbard hits): done. `docs/CANE_COMBO.md`.
- **Mirage Edge:** in progress. `docs/MIRAGE_EDGE.md` has the design K settled and how it works.

## K's last run (v0.6.1-alpha, 2026-12-19)
Good: Helm Breaker and its landing, on enemies and beside a weakened one; blade away after a swing; Gambit off/on; Blistering with nobody there and all formations. Missing: the red
pips showed nothing, Helm Breaker left no mark on the ground, V says nothing in it, and K wants a longer list of particles.

To do, in this order:
1. **K's run of v0.6.2** (restart needed, the motion list changed). Read the log after it: `bar N: was ...` and `bars, a frame later` (pips), `dust: <place>` (where the ground effect is).
   - **Red pips**, written anew. K picks a brightness (menu, "Show"); make it the default, drop slider and button.
   - **Gash and dust** on landing. Not proven yet: see "An effect that starts and shows nothing" below.
   - **Voice, particles, sounds:** K picks in the menu (choosing plays it). Make the picks the defaults and drop the losers. One line out of a chance group can be pinned in our voice bank.
4. **Standing: he snaps a little fast into V's idle** after the blade is on the back. Acceptable; a longer tail in the motions would fix it.
5. Take the `[UBW mirage]` logging out once Helm Breaker is settled, then send K a Fluffy zip: everything since v0.3.0-alpha was placed by hand.

Then **High Time**, **Stinger** (`docs/MIRAGE_EDGE.md`), perhaps aerial moves of Nero's on plain B in the air, then small tests for the native button menu and the shop.

## Lessons
- **Vergil's numbers come in three concentration levels, and V has no concentration.** Levels 2 and 3 are built for Vergil's afterimages: the same slash hits two or three
  times. Take timing, hit count and effects from level 1; level 2 only says how much damage a whole slash should do. Check this for every move.
- Look at what Vergil's motion does around the frames you cut (hand-over of the blade, cancel windows) before blending anything in.
- An effect that "starts" and shows nothing: its emitter group (`GroupNameParameters`) is wrong, or it stands in the wrong place. Copy *all* fields of the game's own element: those on
  the ground have `IsLanding` (a ray finds the floor, `SearchTerrainDistance` up and down). In the first frame of a landing he may not be down yet.
- **The dump lists properties the script can't call.** `via.gui.Mesh` `VariableFloat0/1` exist for reflection only; REFramework ignores such a call without an error. A setter counts
  only if it has an address in the method list, and reading the value back proves it.
- HUD colours: set `ColorScale` before `LateUpdateBehavior`, or the game sets its own again; over 1 it glows.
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
