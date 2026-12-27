# Handoff: Unlimited Blake Works (repo K-WARKS/Blake-Warks)

_State of 2026-12-27, v0.36.4-alpha, on K's PC (0.36.3 with a test log). **Open: the blade on the title screen was gone in one of K's runs** (STATUS, last entry); read `[UBW menu] test` in the log of the next one. K has the full zip (`Unlimited-Blake-Works-0.36.3-alpha.zip`), the first since 0.20.0; it has V's five pictures of the character select with Mirage Edge on his back (accepted by K; `tools/art/`). Mirage Edge on V's back on the title screen (`src/menu_blade.lua`; there and nowhere else in the menus): accepted by K, too. K has accepted step 1 for Nightmare and picked how he goes. **Not run yet:** v0.36.0: step 2 (stick, jump, orders on arriving), and settled options are out of the menu (page turning, blends, Mirage Edge's place on his back, size and number of the canes, Nightmare's walk). Left in it, to be gone over with K: the switches of the features, colours, shadows, rumble, the ride's hints, the jump's distance, the test buttons that kill Griffon and Shadow, the bookmarks.
**Next: Nightmare** (item 0a). Read this whole, then only the doc your task needs. History: `docs/STATUS.md` (grep it)._

## What it is
A V overhaul for DMC5 (Steam) by K: REFramework Lua script plus natives, one Fluffy mod.
- **Book:** done. A tap reads a stanza, holding reads on; Auguries of Innocence, Angel under one bar of DT, slots for poems with a direction.
- **Summoned canes** (Vergil's four formations): done. `docs/CANES.md`.
- **Cane combo** (tap = two scabbard hits): done. `docs/CANE_COMBO.md`.
- **Mirage Edge:** all moves done and accepted by K (Over Drive last, v0.15.2). `docs/MIRAGE_EDGE.md` has the design and how it works.

## Next
0a. **Now: Nightmare.** K: "it sucks that this thing [the Behemoth] feels more responsive to control than Nightmare". He wants, in this order: what Enhanced V does with Nightmare; what is wrong with Nightmare in the game itself; what of it we fix, with or without Enhanced V's ways. Then a grill-me talk, then small steps.
   **Steps 1 and 2 are done: `docs/NIGHTMARE.md`** (all moves measured in the files, Enhanced V compared). The design is settled in two rounds and confirmed by K (end of that file, with the order of steps). **Step 1 of 5 is done, step 2 is built (v0.36.0), to be judged by K;** then step 3.
0a2. **V's Controls screen on the shared module (K, 2026-12-23: one way for all his characters).** `src/controls.lua` of DMC5-Power-Chord, accepted by K for Dante, takes the place of ours; only a spec for V is needed (its head says what
   goes in; Dante's is in `src/dante_power_chord.lua`). It brings: descriptions that follow the rows (ours still show the old order's; V's start at `Options_txt_6000`), icons in them, the pause menu's overview, and a switch between
   our layout and the player's own vanilla one instead of "Restore V's vanilla controls". To solve there: V's list gets two *new* links (8, 9), the module only moves old ones; and our changed `Default`s have to go back (that overview goes by them).
   Facts: DMC5-Power-Chord, `docs/NATIVE_NOTES.md`, 4c.
0b. **The mount from behind (v0.32.2), to be judged by K.** He got neither ride nor finish now and then at its rear. `weakenedNear` (`src/cane_combo.lua`) measured 4 m to its root, but its hip is 1.5 m and its tail up to 4.3 m behind that, and V's catch reaches 2.25 m: he did the combo, which catches nothing. Now also to its joints.
   And the book counts as held when V Attack goes down, not only at the catch 13 to 18 frames later. The hit log and the test button are out.
0c. After Nightmare: an Empusa Queen as a bare test, then the wishes (IDEAS, *Riding other enemies*). V's glide in one motion (v0.28.0) is not judged yet.
0. **Familiars' moves out of the tattoos, V in the air, the Behemoth: built, what is left is in 0b, 0c and the CHECK lines below** (`src/arrive.lua`, `tools/test_arrive.py`; design settled with K, 2026-12-22: `docs/IDEAS.md`). Steps:
   1. **Done, accepted by K (v0.22.6).** Shadow's and Griffon's lock-on + direction moves out of the tattoos, also with V in the air. In the tattoos (state `Empty`) their thinking takes up an arrival but never an attack, so the script gives the order and begins the action;
      Shadow by way of one frame of `Wait` (a move's first frame is lost straight from `Empty`; Skewer's cannon hangs on it; log: the drill now hits at 147 every time). Whatever leaves an order waiting there for 20 frames is begun, too (`wake`, "was stuck").
      Shadow is a puddle, goes under the floor to where the move can hit and comes up there (`MOVES`, `plunge`, `diving`, `sink`), as far as the game's `OrderArea` (9 m) + 2 m; Skewer at V's side. Griffon's back attack begins at V's side (K: seems to work; once he ended up high and to the side).
   1b. **V on the Skewer: accepted by K (v0.23.0)** (`src/skewer.lua`, `tools/test_skewer.py`): out for as long as he stands on it, led onto it. He can't walk off its sides (the game's walls; K: good).
       **The leap out of Stinger off the drill: accepted by K (v0.25.0)** (`src/leap.lua`, `tools/test_leap.py`): (1) with or without full DT the drill is the wave, he runs to its end and leaps off; (2) an enemy before that: the stab as ever (hard to test, she pushes them away); (3) target more than 30 degrees off its line: off its side;
       (4) Dante's timing: remembered from 27, free from 37. The motion is V's own (1/2150, his leap out of Shadow's sprint) in the state of his jump forward; over its own state stands a transition to the sprint's end (`ShadowDashEnd`), which most likely asks for her as his sprint.
       Log: the floor ends some 2 m before `whip13` (at 10 of 12.4 m), so the leap comes by "no ground"; her loop begins anew every 30 frames and with it `WeaponEm5801_12_02.start`.
       **At a ledge: accepted by K (v0.26.0).** New in v0.27.0: her wave under V ends when he leaps (K: the puddle stayed at his feet), and Shadow leaps ahead of him along the same track (K: "works great", landing good). Her own puddle came along as a floating disc: v0.27.1 sends her straight into `AvoidanceSupport.End`, past `Melt` (not run yet): `her` in `src/leap.lua`, facts in MIRAGE_EDGE, *Shadow's leap ahead of V*.
   1f. **In the air** (`src/air.lua`, `tools/test_air.py`): a wall kick leaves the double jump: accepted by K (v0.26.0). The glide has no end but the ground: K saw V on top of Griffon from the third second on. **Cause:** V hangs on Griffon's joint `Null_Offset`, 2.75 m under his root in his
       start (0/1100), at the root in his loop (0/1110), which the game never gets to. v0.27.0 keeps the joint where it was, and the sink doubles every two seconds: "feels great" (K). V's loop (0/1330) has an open hand and another pose: K wants him the same all the way.
       v0.28.0: he stays in his start (0/1311), which goes to and fro between 104 and 120. Not run yet.
       **Riding the Behemoth: works, accepted by K** (design, moves, facts: IDEAS). `src/ride.lua` (steering, attacks, DT, V's place on its jaw, what may hit whom, damage), `src/ride_camera.lua` (K's numbers), `src/ride_hints.lua` (its controls in the game's tutorial boxes); a stand-in test for each.
       Book held + V Attack mounts it, V Attack alone is the plain finisher. DT empty or Jump: the game's finish, which kills it.
       **Damage and hits (v0.32.0, accepted by K; the log has both lashes, at 58 and 99):** tongues 250 a lash, side attacks 300, backwards 450, pounce 500 and 300 around where it lands; rush 500 and rampage 350 are the game's. `WORTH`, `REST`, `STRIKES` in the script, only while V rides; the shapes are in `em0400_UBW_Ride.rcol` (`build/build_ride.py`), a group of our own beside the game's.
       **The rampage (v0.32.1, accepted by K):** the same faults were there. Its hits stopped four times (160 to 239, 270 to 291, 335 to 355, after 379) while the tongues sweep the floor until about 420; tongues as thin as elsewhere; of the body only the head. Now 57 to 420 without a gap, a demon every 45 frames as before, tongues 0.9 m, the body from hip to head 2 m.
       The Proto Angelo often takes half: its armour, most likely. The rush (41) has only a 1.35 m ball at the head and the tongues; K never missed with it, so it stays.
   1c. **Reading in a jump: done, accepted by K (v0.24.3)** (`src/airbook.lua`, `tools/test_airbook.py`): opened in the air, kept over a jump and a landing, falls as ever; closed by the double jump, the glide, Griffon's dodge, attacks, hits. Shadow's dodges to the side leave it open, too (K, v0.24.1: "looks sick").
       The line goes on over an enemy step (K, v0.24.2: works): its motion stops all of V's voices at frame 1; the events are off from the order on, `Player.enemyStep`.
       **Landing while he walks (K, v0.24.3: "the same as his walk and jump and walk").** The game's rule after a jump (`LandingCondition`, 0x141144480): long fall, no stick or stick <= 0.65 = the landing (`FallEnd`, 0/1020), else he runs on. With the book it is always the landing (he walks, but the stick is all the way over).
       `FallEnd` lets him walk from frame 5 by its own `AllStart` (`MoveCancel`); with the book the flags come from layer 2 (`ChangeSequenceLayer`), whose motions have no `AllStart`, so he stood for all 80 frames: most likely K's "lost control for a second or two" after an enemy step (higher fall). Now frame 5 with the book, too; the log agrees (left at 6), and K hasn't lost control since.
       Open, small: with the stick tilted only a little he doesn't walk at all while he reads (K). Nothing of ours reads the stick there; not checked yet whether the game does the same without the mod.
   1e. **The cane in the air** goes through with three bars, too (accepted by K, v0.27.0, `src/cane_combo.lua`). The state bounces off when `VFinishAttackCondition` finds `JudgmentType.Repaired` (FinishCheck 16): that one answer is no. Its hits keep the game's damage (70, 100 powered up) and get the reaction of the combo's.
   1d. **Shadow's button dead now and then (K, again in v0.22.6).** The log caught it twice (10:51, 10:58): plain press, familiars in the tattoos, no target, V in `BaseMove.Wait.Battle._Wait` and free, no gesture, no summon; the next press 1.2 s later worked. Not ours by the look of it: the moves need a direction. The game's way: `updateCancel` →
       (Griffon's commands first; any that says yes ends it) → `updateShadowCancelOrder` → `updateShadowAttack` (status 0: needs the trigger flag in that very frame) → gesture. v0.24.0 logs how far a lost press gets ("press lost").
       **Log of v0.25.0 (12:39:21, 3 s after a load): the trigger flag was missing in the very frame of the press,** so nothing of the game's could answer. `PadInput.checkButton` sets it from `padButtonDown` alone; or puts it into `maskedTriggerFlags` if `isInteractionKeyMask` is on and it is the button for interacting. v0.26.0 counts a button that is held but never began as pressed (`src/recall.lua`), and logs which of the two it was ("Shadow's button: held").
       **v0.34.0: she is out and deaf (K, 2026-12-22, about 22:35:10, no enemies; and in the log 22:34:03: press seen, she in `Wait.Battle.Loop`, free, 38.4 m from V).** With status 1 `updateShadowAttack` (0x1424316e0) says no if her state has the tag 0xfca25e62 or `uvAutoModeStartAction` is on (set by `setAutoMode`, put back by `resetAutoMode`). The old check also dropped presses whenever she walked on meanwhile. Now the log says which gate it was ("no answer", "press lost (she is out)").
      Her attack out of the ground and her air attack led over a near enemy are accepted.
   2. The button without a direction: in battle (`Player.isBattle`) the attack it gives when they are out; else the plain summon with his gesture. Where the game itself picks one of Shadow's attacks on arrival (`AppearNo` 3 or 4) that stays (K: nothing of the game's is to be removed). Recall held + tap stays the plain summon.
   3. The look of Griffon, if K wants more than effect and sound: cut out of his hole (`Em5800WarpHoleShaderAction`: `warpRadiusMatCtrl`, `warpPositionMatCtrl`); two or three speeds for K to pick from.
   - **CHECK lines, to be taken out afterwards:** in `src/arrive.lua`, `src/skewer.lua`, `src/leap.lua`, `src/air.lua`, `src/cane_combo.lua`, `src/quick.lua`, two in `src/recall.lua`. Two open faults:
     *A familiar that can't be summoned for a while after a load into the Void* (K, twice; not in his run of v0.21.0). `PlayerV.updateShadowAttack` summons at status 0 or 5 only, gives orders at 1 and 2, does nothing at 3 (Retreat) and 4 (dead).
     *Air summons near the ground* (K): **cause found.** Shadow called in the air comes as an attack (`AppearNo` 4, `Dart`), but only with 2.5 m under V (`GilverParameter.ServantAppear.Shadow.ConditionsList`, `MyHeight`); a jump's top is about that. `src/arrive.lua` sets it to 0.5 m; the log of v0.22.1 shows `Dart` from 0.65, 1.73 and 2.40 m. K: she came down past an enemy close to V. The blade turns where she is put and only drifts with V's jump, so with a target within 6 m she is now led over him while she takes shape (30 frames) and stays there (`guide`).
   - The crash on starting Genesis is gone with `configs/runtime.args` (K, 2026-12-22); see Lessons.
   - Seen once in the log, not looked into: `stones` / `stones2 error: effect 949 / 950 did not start` (Million Stab; they look for ground within 0.5 m, perhaps there was none).
1. **V's Controls screen and Recall Familiar (K, 2026-12-21; design settled and confirmed by K).** **Step 1 done** (v0.17.4, `src/controls.lua`, `tools/test_controls.py`; K's run of v0.17.3: rows, names, count right in pause,
   title and keyboard menus). **Steps 2 and 3 done**, K accepted v0.19.0 (`src/recall.lua`, `tools/test_recall.py`). His run's log: every tap jumped at frame 10 (Griffon `WarpReturn.Start` → `End`, Shadow `Start` →
   `MeltIn` → `End`); every hold's tattoos 2 frames after the order, on the frame the dissolve state began (`Retreat.Return` / `Retreat.Start`); the game's late `homeServant` left out each time; no errors.
   The clean-up after it is in (v0.19.1).
   **Come Back over walking: done, v0.20.0, accepted by K.** The arm only, a state of ours on his upper layer: `build/build_come_back.py` (`ComeBackU`), motion 190/90, `src/recall.lua`, method in `docs/STATE_MACHINES.md`. While he reads neither gesture nor line, the poem has priority.
   _His four hold lines were never heard_ (K, 2026-12-21; "accepted" in v0.19.0 didn't cover them): Come Back's motion says `SND_AUTO_PL0200_V_ORDER_BACK` at frame 6 through `WwiseFacialController.trigger`, and cut ours off; the end of Auto Attack
   (`resetAutoMode` at the Retreat's end) says another. Both are left out for 105 frames.
   Hold = 20 frames. Facts: MIRAGE_EDGE, *Sending a familiar back*, *Held buttons*, *V's upper layer*. The mouse icons: Auto Attack (key 6, XButton2) shows "4", Recall (5) "5": which thumb button is which, not yet checked. How the game builds the list and saves it:
   `docs/MIRAGE_EDGE.md` Facts, *Button menu*, *Sending a familiar back*.
   - Rows, pad and keyboard: Shadow; Griffon; Jump; V Attack / Finisher; Nightmare; Read Book (Charge DT); Lock-On; Change Target; Reset Camera; Auto Attack; Recall Familiar;
     Change Weapon (keyboard then Taunt, movement, camera as the game has them). Auto Attack stays GameAction 14; Change Weapon and Recall take GameActions 8 and 9 (flags 0x100, 0x200).
   - Defaults: pad Auto D-pad Up, Recall D-pad Down, Change Weapon LT (D-pad Left / Right free); keyboard Change Weapon Q, Auto mouse 5, Recall mouse 4. Built by a hook on
     `KeyAssign.init` / `KeyboardAssign.init` for V, so the menu's default button gives them too.
   - In the save, the game's way. Old saves once: K's own buttons stay; Auto moves only if still on its old default; new actions take their buttons only if free, else unbound.
     Our menu: "Restore V's vanilla controls" (for uninstalling). Two actions on one button: the game's own warning.
   - Change Weapon toggles cane / Mirage Edge as the D-pad does now; the raw D-pad code goes; the setting becomes "Mirage Edge on".
   - Recall (free, not Nightmare), as built: held + tap Griffon / Shadow out of the tattoos: `WarpReturn` beside V at once, with the Auto Attack end line. Held + hold (20 frames):
     `Retreat` (the game's effect and sound), V's tattoos at once, V's Come Back (only when he is free). A familiar in the tattoos: the game's own summon. Downed: nothing.
     No motion plays when Auto Attack runs out (K), only the line. The hold says K's lines.
   - Steps: (1) both lists and Change Weapon, with a short check of the row cap and where row names come from (script only); (2) Recall, tap and hold; (3) lines for the hold, K's recordings.
   After that: the text audit and the videos. Never tested: High Time under a low ceiling (K tests later).
   The ten single lines are PCM for now; levelled .wav files for K's Wwise are in his `wwise_input` (all current, 2026-12-21).
   The Tyger, the easter egg and the two lines are PCM; when K likes he converts `wwise_input/ubw_tyger_NN.wav`, `ubw_trish_pasta_NN.wav` and `ubw_get_thee_*.wav` in Wwise as he did Auguries: the poems' `.wem` go to `build_mod.py`'s wem folder, the two single lines to `build/lines`.
   All texts in the menus are placeholders: K audits them once the moves are in.
- Mirage Edge is complete.
   Design: `docs/MIRAGE_EDGE.md`, "What is still to come"; Vergil's numbers under Facts there. **Read `docs/ANIMATION.md` first:** setup in a minute, tools, and how a motion is made and checked on V's own model.
   Combo A (two cane hits, three of Nero's swings) and Combo B (two cane hits, a pause, Vergil's three; 6000) are done and accepted by K, v0.11.6, with the "stoic arm" in A's last blow. New in v0.11.7, not commented on by K yet: after Combo B's second swing the cane goes round him instead of through him.
   Confirmed by K and the log: Shadow not seen any more; she attacks sooner (leave it: before 28 her paws aren't down); all of Nero's DT with Roulette (80, 64, 96). Pencilled in: a line of K's own for Roulette.
2. The shop is done. (The native button menu: see item 1.)
3. Never tested: High Time under a low ceiling. The canes are bought but switched off in K's file (told).
4. Ideas of K's: Mirage Edge unlocked by beating a boss (K is thinking about it; until then it is there); clips of V's own; something extra, perhaps flames, for full DT Stinger, now that it is clean.
5. Idea of K's, not looked into: a weapon carousel in V's HUD. V has no weapon system, so it could only be for show.

## Lessons
- **Distance to an enemy is to its skin, not its root:** big ones reach metres behind it (Behemoth: tail tip 4.3 m). Measure to joints (`getJointByName`).
- **Before saying a move hits what it shows:** its joints over time (`tools/joints.py`) beside the shapes and windows of its hits (kit `rc2.py`, `emtab.py`), and check *every* attack of the creature at once. The Behemoth's rampage had the faults of its other attacks and was only looked at when K asked.
- **A hit that never counts:** the game forgets by the hit's *name* for `HitDisableTime`, whatever `SameAttackID` says (`HitController.isExistHitHistory`).
- **Texts: a space before a "+" that follows a word** ("back +<ICON ...>", as the game writes it), none between two icons (K: "the same error is everywhere"). Look for `[a-z]\+<ICON` before a build with new texts.
- **A crash at `+2B71C91` (write to 0, loading a material) is the game's own resource memory being full,** not a broken file: a fixed pool of 820 MB, which big textures and models of other mods fill (our share is about 1 %). The game reads
  `configs/runtime.args` in its folder (UTF-16 with BOM, one switch per line) and its launch options; `/ResourceMemorySize:1610612736` makes it 1.5 GB. Needs a full restart. Read a minidump with the kit's `dmp.py`.
- **Replacing a file of the game's own path only works through Fluffy** (the archives win until it blanks the entry); new paths load loose. V's bank and event list were put in by Fluffy long ago, so copying them over works.
- **Fluffy puts its own copy of the mod back whenever K installs anything with it:** on 27 Dec his script went from v0.36.2 back to v0.20.0, and he tested that. So whenever he has to do something in Fluffy he gets a full, new zip first, and before reading a log look at the version line in the game folder.
- **A borrowed motion speaks for itself:** look at *all* clips of `mot.py`, also the facial trigger in clip 1, before playing a line over it. V has one voice at a time: the later line cuts the earlier.
- **Calling a familiar after `UpdateMotion` shows it for one frame in its default pose:** its state, which hides it, begins with the next motions, and the frame is drawn before. Call it in the pre-entry of `UpdateBehavior`; for the states the order stays the same.
- **How an air attack sinks:** `JumpSpeedController.init` takes the count *before* it adds the attack: the first two of a jump are free. It moves him directly, so it also works while the script has `speedY`.
- A camera shake's number is an entry of the character's own list: compare the lists' names before taking a number over from another character.
- Motion lists that a Fluffy mod has blanked: kit `zero.py`, which finds them in the archives by name.
- **Coloured circles:** of two colour shift circles (`カラーシフト円`, a layer of "Becoming Vergil: aura") at the same place the game shows one per frame, now this, now that: flicker. End the first effect (`killAll`) before the second starts.
  v0.9.10 blamed the blur in the same file and was wrong, though its life (38 frames) was already over in the clip. Measure the brightness of a patch frame by frame, then compare the frames with the `Life` of each layer before blaming one.
- `mirage_edge.lua` is near Lua's limit of 200 locals in a function: new constants go into a table (`GOES`, `TOW`).
- **Before porting a move: kit `sheet.py <state>`** (e.g. `FE_StingerAerial vg`). It prints all that the move has: states with their actions, jump data (inertia, steering, what it counts), tracks, effects down to file, group and offset. Go through it line by line; what isn't taken over is
  written down with the reason. K had to find the missing inertia by eye, because only motion, hits and effects had been looked at.
- **What V's own state does goes on under our motion.** His air attack carries 75 % of the inertia he had before (jump data 1000): that was the drift to the side. Look at the borrowed state's data too, not only at Vergil's.
- Don't write a zero into something the game measures itself (`inertiaVector` is how fast he really moves, every frame): what comes after builds on it.
- **In the air a motion does not move him** (`NullTransOff`): how far a root goes there (kit `rootz.py`) says nothing. Read the state's actions.
- **A move in the air is not the ground move in the air.** Vergil's air Stinger has its own dash effect, its own offsets, rises, and no dust. Read the motion's effect track (`vfxids.py`) down to element, file, emitter group and offset before building anything.
- **The game just closes:** no guessing needed. K's Collab Trainer writes `Collab Trainer/Log/crash_report.txt` in the game folder: address (`DevilMayCry5.exe+x` is 0x140000000 + x for the kit's `dn.py`), registers, stack.
  `+26B1691` / `+26B1695` is the effect player going through an effect's emitter groups: a damaged group table at the end of an `.efx`.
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
- V's moves with Griffon can be had from his own states: give the order and the action, and put our motions in the place of theirs. Height, fall and the moment he is caught are in the motion's tracks.
- Before changing a motion's way, check that the motion is what moves him: held to something (`ConstraintParent`), only the other one's motion counts.
- A blend into a motion eats the way its first frames make (High Time lost 0.4 to 0.7 m of height). See how the game blends there: kit `trans.py <motfsm2> <state>`.
- Mirroring a move also means mirroring its slash marks, knock directions and effect offsets.
- **Motions in a motion list must be in the order of their ids.** Out of order, some are found and some aren't: bare skeleton, no frames, his state never ends.
- An effect's own space is that of the move it was made for: V's dodge faces +Z and goes to -X, so its wave has things *before* him that end up *beside* him once it is turned. Read the layers (kit `efxa.py`) before turning one.
- **One frame of a motion is enough to start its effects.** When a state of V's is borrowed and our motion takes the place of its own, the first frame of his still fires its effect track. Set his effect manager's
  field `disableVFXTriggerTrack` for that time (the setter also kills what is playing).
- In an `.efx`, the tenth number of a layer's `ParentOptions` says whether its particles go along with the one who has the effect (1: lights, glows, bodies) or stay where they were made (0: dust, sparks, trails). No trail with a 1.
- "Too short" needs the other side measured too: which level of the skill K compares with.
- **A player's inputs are data:** `CommandManger` with a `CommandHolder` per command (type = a bit, conditions in a row: `ButtonCommand`, `LeverCommand`), built in `PlayerV.initCommand`. Change those instead of catching buttons;
  timing, buffering and cancel windows stay the game's. Commands are asked before jumps (`Player.updateCancel`; kit `vt.py` names virtual calls).
- **`sdk.create_instance` gives nil for a class without an empty constructor** (commands, holders). A `List<...>` can't be made either (v0.25.0). Look at the `.ctor`s in `t.py` first; better, change what is there with the game's own methods.
- A replaced input needs the old one blocked as long as the new one isn't in place.
- A particle layer with no frames to vanish in (last two numbers of `Life` 0) is gone the moment its effect is ended. Don't end an effect whose remains should stay.
- **Check that it is the right file at all.** Three rounds went into the wave with `200_02`, which is only a turn of the sprint: an effect id is container-element, and the container's number is in the top file (`epv_pl0200.pfb`: 1 = basic, 3 =
  moves), not guessed from a file name. When K says "you didn't check that one", list the whole chain from the motion's track to the file. Then, for something seen, list every layer that could be it, with how long it lives.
- **Switching a layer of an `.efx` off:** number 0 in `Spawn`, never the limit before it. With a limit of 0 the game builds no layer and crashes at `+26232AB` (Rbp in the crash report = the layer's place in the file).
- Vergil's effects have groups 集中0, 集中1, 集中2. The lowest concentration is **0**; action level 1, 2, 4 in the motions' tracks are 0, 1, 2. What a motion's range track names begins anew with each round of a looping motion.
- **Coloured light over a picture that has a colour itself** comes out wrong: violet over an orange picture of fire is hot pink. Look at the picture an effect's layer uses (kit: `texture2ddecoder`, `tex_*_alpg`) before choosing its colour.
- A menu's `updateCore` may set something again in every frame; what a script sets once is gone in the next. Find the callers (`callers.py`) first.
- A layout can hide or change parts of a layout it includes (`ui3110.gui` hides the row's `t_movie`). Where the same row works in one menu and not in the other, compare those overrides.
- The stand-ins must behave like the engine where it counts: all callbacks of an event run, and a motion that can't be found must fail the test.
- In Lua, `tostring(try(...))` fails when the call returns nothing; write `tostring((try(...)))`.
- **`src/mirage_edge.lua` has 199 of the 200 local variables Lua allows.** New values go into a table of their move (`MILLION`), not into new locals.
- **A layer of an `.efx` can have a second colour, over time (`PtColor`),** which wins over the first and isn't reached by the script's tint; a mesh has its colour in its material's values. `efxa.py` shows both: look for blue there too when something stays blue.
- `pakx.py` says MISSING for files that a Fluffy mod has replaced (K has Vergil motion mods). Take those from the patch archive by entry.

## Setup for a chat
1. Clone this repo (push access; GitHub's "moved" notice is harmless). Work goes straight to `main`.
2. K's PC through the device bridge: the game folder and the scratch folder. If one isn't connected, ask K to add it; don't work blind.
   Looking at motions needs only two files and no kit: `docs/ANIMATION.md`.
3. **Research kit**, only for looking into the game or building natives: `<scratch>/_blake_work/kit` (`README.txt` lists every tool). Stage its files with `../exe.bin` and
   `../funcs.tsv`, run `bash setup.sh`: disassembler, type dump, readers for prefabs, effects, colliders, motions and state machines, all files extracted so far, and the inputs of
   `build/package.py`. Don't extract or write these again; put new ones back with `make.sh`.
4. Build: `python3 build/package.py ../w/build ../w/src13 ../w/pkg ../w/rszdmc5.json`. It puts `src/*.lua` and the poem table into one script and makes the zip. Voice bank:
   `docs/CANES.md`, Item 1. The kit's `ubw_art.tar` goes into `w/build/art`. After restoring the kit, copy into `src13`: out55, 59, 60, 61, `sh/outride`'s `em0400_behemoth.rcol.10` and `sh/out14/…/pl0200_override.motfsm2.31`, then `tools/unzst.py ../w/src13`.
5. Test before K does: `tools/test_book.py <built script>`, `tools/test_combo.py src/cane_combo.lua`, `tools/test_mirage.py src/mirage_edge.lua`, `tools/test_gambit.py src/gambit.lua`, `tools/test_nightmare.py src/nightmare.lua`, `tools/test_menu.py src/menu.lua`, `tools/test_controls.py src/controls.lua`, `tools/test_recall.py src/recall.lua`, `tools/test_quick.py src/quick.lua`, `tools/test_arrive.py src/arrive.lua`, `tools/test_skewer.py src/skewer.lua`, `tools/test_airbook.py src/airbook.lua`, `tools/test_leap.py src/leap.lua`, `tools/test_air.py src/air.lua`, `tools/test_menu_blade.py src/menu_blade.lua`, the kit's `mock9.py <built script>`.
6. Deploy: one tar through `device_commit_files` (25 MB at most per file) into the scratch folder, unpacked over the game folder with `tar xf … --overwrite`. Check the version line and
   the md5 there. Script only: K resets scripts. New or changed natives: the game must be restarted; say so.
7. Read `<game>/re2_framework_log.txt` (grep `UBW`) and `<game>/reframework/data/unlimited_blake_works.json` (K's settings) yourself after his run.
8. Before every push: `git add -A`, then scan the index for K's names, drive letters and user folders. Nothing that identifies K or his machine goes in.

Don't touch: `reframework/autorun/dante_power_chord.lua` and its json, `reframework/plugins/sssiyan.dll`, `coop_trainer.dll`. Installed beside this: REFramework nightly, Fluffy.
K's rules for working are in the claude.ai Project's instructions.

## The repo
`src/` Lua modules (the main file has the book; `shared` connects them) · `build/` makes the natives and the zip · `tools/` readers and stand-in tests · `docs/` this, STATUS (history),
MIRAGE_EDGE, CANE_COMBO, CANES · `research/` dumps of V's sounds.
