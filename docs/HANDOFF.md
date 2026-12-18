# Handoff: Unlimited Blake Works (repo K-WARKS/Blake-Warks)

_State of 2026-12-18, v0.5.1-alpha. Read this whole, then only the doc your task needs. History: `docs/STATUS.md` (grep it)._

## What it is
A V overhaul for DMC5 (Steam) by K: REFramework Lua script plus natives, one Fluffy mod.
- **Book:** done. A tap reads a stanza, holding reads on; Auguries of Innocence, Angel under one bar of DT, slots for poems with a direction.
- **Summoned canes** (Vergil's four formations): done. `docs/CANES.md`.
- **Cane combo** (tap = two scabbard hits): done. `docs/CANE_COMBO.md`.
- **Mirage Edge:** in progress. `docs/MIRAGE_EDGE.md` has the design K settled and how it works.

## K's last run (v0.5.1-alpha, 2026-12-18)
Good now: putting the blade away while standing, one hit per slash, flinch timing, slash marks, trails, the "no" sound, particles and sounds,
Auguries after Angel. The log has no errors; every slash hits once for 15, the third swing for 112.5.

To do, in this order:
1. **Putting the blade away while walking or running is still broken.** Standing is right, so the arm's path in the file is right. On paper the arm-only
   motions (191/20-22) land on the back to the centimetre over V's idle, so the difference is in the game: they play on motion layer 1 (the layer of
   `pl0200_override.motfsm2`) over a walk. Don't guess a third time. Ask K for one short video of a walk and a run out of each swing, and log per frame
   for that run: layer 1's bank, motion, frame, speed and blend rate, and `L_UpperArm`, `L_Hand`, `L_WeaponHand` and the blade relative to `Chest`; compare
   with `chk.py` in the kit. Suspects: the start frame not taken by `changeMotion` on that layer (the whole swing would play again), `L_WeaponHand` not driven by
   that layer, the engine blending from nothing. "the arm motion was replaced" came once in the whole log, so V's own layer logic is not it.
   If it can't be made to look right: no arm motion at all, the blade leaves the hand as particles and forms on the back. K takes a small snap over a broken motion.
2. **Gambit must be off while Mirage Edge is out**; it is a cane move. In the game it is AirTrick (`AirTrickThrow` / `AirTrickCatch` in V's state machine);
   lead: let `app.PlayerV.get_airTrickEnable` answer no while `shared.mirage`. Untested.
3. **The red pips need an inner glow** besides the red outline, not an outer one. Now `ColorScale` / `ColorOffset` on the panels `c_DT_gauge[i]`; `c_gauge_in` and
   `c_gauge_flash` of `app.ui1016GUI` look like the inside and are not tried.
4. **Defaults K picked in the menu:** appears: particles "Familiar returning", sound "Familiar called", flash on; goes: particles "Familiar returning", sound
   "Familiar returning". In `tune` of `src/mirage_edge.lua`: come 2, comeSound 2, go 2, goSound 3. He asks whether these lists are all that fits from V and Vergil: they are
   not, `epvl.py` and the event lists show more. Offer a few more once, then drop the losers from the menu.
5. **Standing: he snaps a little fast into V's idle** after the blade is on the back. Acceptable. There are only 17-22 frames left in the motions; a longer tail would fix it.
6. **Book:** once, a stanza began while the book was closing and was cut off. Likely: the button let go in the ten frames between the rewind (540) and the page key (550): the
   game closes the book, but the script still queues the next line. Drop the queue when tree 2 goes to `DTRecovery.End`, and add the case to `tools/test_book.py`.
7. Take the `[UBW mirage]` logging out once 1 is settled, then send K a Fluffy zip: everything since v0.3.0-alpha was placed by hand.

Then **Helm Breaker** (B in the air), **High Time**, **Stinger** (`docs/MIRAGE_EDGE.md`), then small tests for the native button menu and the shop.

## Lessons
- **Vergil's numbers come in three concentration levels, and V has no concentration.** Levels 2 and 3 are built for Vergil's afterimages: the same slash hits two or three
  times. Take timing, hit count and effects from level 1; level 2 only says how much damage a whole slash should do. Check this for every move.
- Look at what Vergil's motion does around the frames you cut (hand-over of the blade, cancel windows) before blending anything in.
- An effect that "starts" and shows nothing: its emitter group (`GroupNameParameters`) is wrong.
- Mirroring a move also means mirroring its slash marks, knock directions and effect offsets.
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
