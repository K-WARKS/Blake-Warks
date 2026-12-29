# Handoff: Unlimited Blake Works (repo K-WARKS/Blake-Warks)

_State of 2026-12-29: v0.61.1-alpha (demon capture: three demons finished but for V's lines) on K's PC, nothing in it waits for a test; **open: whether there are more demons at all** (item 1). There: script, `em0601_ubw_scudo.motbank`, `ubw_skillmovieholder_v_abilities.pfb` (clip pages; Capture has Promotion's clip), `pl0200_ubw_cane.motbank` (with bank 192), `pl0200_ubw_ride.motlist`, `em0103_ubw_ride.rcol` and `em0601_ubw_ride.rcol`, no zip of it. `pl0200_ubw_ride.motbank` in his game is left over from v0.42.0 and not used. Before that v0.41.2-alpha, on K's PC and as a full zip (`Unlimited-Blake-Works-0.41.2-alpha.zip`, in the `Unlimited Blake Works` folder beside the scratch folder; built from this repo, all 132 native files the same as in his game). Nothing in it waits for a test: since K's last run only the log lines and the sounds he didn't pick came out.
**In progress: demon capture** (item 1). Read this whole, then only the doc your task needs. History: `docs/STATUS.md` (grep it)._

## What it is
A V overhaul for DMC5 (Steam) by K: REFramework Lua script plus natives, one Fluffy mod.
- **Book:** done. A tap reads a stanza, holding reads on; Auguries of Innocence, Angel under one bar of DT, slots for poems with a direction.
- **Summoned canes** (Vergil's four formations): done. `docs/CANES.md`.
- **Cane combo** (tap = two scabbard hits): done. `docs/CANE_COMBO.md`.
- **Mirage Edge:** all moves done and accepted by K (Over Drive last, v0.15.2). `docs/MIRAGE_EDGE.md` has the design and how it works.
- **Nightmare:** done, all accepted by K (v0.34 to v0.41). `docs/NIGHTMARE.md`: his faults in the game and what was done, press memory, turning, windows, hits, Rook Lift, Combo B's rule, Nightmare Combo C, the flash at his eye.
- **Familiars out of the tattoos, V in the air, riding the Behemoth:** done. `docs/FAMILIARS.md`, `docs/IDEAS.md`.
- **Controls screen, Recall Familiar, Change Weapon:** done. `docs/CONTROLS.md`.
- **Shop and list of skills:** done; new entries are a table row (`src/menu.lua`).

## Next
1. **Demon capture (K, 2026-12-28: "we should probably make it an Ability in the Skill List, probably purchasable too, expensively so").** **The grill is done, everything is decided: IDEAS, *Riding other strong enemies* (rounds 1 to 3, facts, how it is built).** Price 50000, name most likely "Capture", one ability for all, the Behemoth's ride needs it, too (without it the game's own). Order: Queen, Proto Angelo, Nobody, Judecca, Scissors, Lusachia and Baphomet.
   - *Now:* the Queen is done by K's word (2026-12-28) but for V's lines, which come last, for all demons at once. Boxes of both demons are final (K). Waiting for him, v0.50.0: both claws hit straight ahead (the game no longer turns her; `stride`'s CHECK lines go once he is happy), and the ability **Capture** in the shop (id 919, Abilities, 50000; its texts are K's, a line for each demon; it stands before the Gainers; without it all is the game's own, `able()` in `ride.lua`). **Proto Angelo: V doesn't ride him, he goes into him and fights as him** (hanging at his shoulder, v0.51.0, was thrown out: a ragdoll that clipped). Plan, measurements, how it is built: IDEAS, *Proto Angelo, second design*. K: "feeling quite good so far, we really got something on our hands".
     **1. The takeover: done** (K, 2026-12-29). His pick for the shape is in `fx.glow`, the sliders and the log lines are out. The exit without the execution (K, once) is fixed in v0.52.7: V's hidden pose ran out while the demon slumped (Lessons).
     **2. The moveset (`src/ride_angelo.lua`; what was settled, measured and why: IDEAS, *Proto Angelo, moves for the grill* to the end).** K: "Proto is more of a DMC character than a piloted monster like Behemoth and Empusa Queen": what doesn't feel deliberate goes. Known wish: "maximize the proto's moveset".
     *Accepted by K (up to v0.58.1):* the pace, the Scudo's motions, the dodges, the guard on the book's button, the perfect parry (two strikers at once: proven by the log), the fire on his sword, V Attack held, the counters, the threat, the punch out of the dash, Arc of Remembrance and its recovery, the launcher's follow-up by timing; **the combo tree:** slash, sweep, overhead; slash, pause (his glint, "awesome"), taps = the flurry of four, sweep, overhead; one swing, stop, tap = the overhead; back + V Attack in the combo or after a launcher = the quick launcher ("it's fine", though spammable).
     *Accepted in v0.58.2:* the ways home after swings 2 and 3, no side attacks, the trail.
     **Done with K's run of v0.60.0:** the dodge to the sides stays ("I guess he doesn't have any better animation for it"); the leap and thrust are cut; the armour counts as the enemy's does (`armour` in `ride_angelo.lua`, `helps.batter` in `ride.lua`; log: 14 blows, all counted).
     **Damage and DT of all three demons: done, K won't test it, `tools/dps.py` proves it** (IDEAS, *Damage of the captured demons*). Run it after every change of a number, a speed or a window. No slider any more.
     **The shake works (K), names and texts are his:** PROTO ANGELO BROKEN, Arc of Remembrance, High Treason, Death March. His moveset is done.
     **3. A sign that V is inside:** the fire on his sword (K: on). More only if he asks (`fx.glow` shows how to colour a body's material). **4.** Polish. The sign may come before the moveset if K likes.
     *The others* (Nobody, Judecca, Scissors, Lusachia, Baphomet): looked at with their models, V on them (IDEAS, *Are the others worth it?*). Proposed to K: stop at three, only Judecca has a case. **His decision.** If he stops: `src/spawn.lua` and the CHECK lines of `ride.lua` go, then *Finishing touches*.
   - *Known, not chased:* the held demon is moved by 0.6 m at some point by somebody else than us (log, K sees nothing of it; `CHECK let go` now says in which part). Leaving a mission on her back leaves four error lines, harmless.
   - *There already:* book held + V Attack mounts a weakened Behemoth, V Attack alone kills it (K's input for all demons). `src/ride.lua` (its head explains it; `ACTS` is the table of its motions), `src/ride_camera.lua`, `src/ride_hints.lua`, `build/build_ride.py`; the choice between the two is the hook of `Pl0200CheckmateParameter.checkDedicated` in `ride.lua`, who counts as weakened near is `weakenedNear` in `src/cane_combo.lua`.
   - *Settled by K:* an Empusa Queen first, as a bare test. Wishes for later: a line of V's per demon as he mounts it; a Proto Angelo, V on its shoulder in Nightmare's ride pose, 10 % bigger while he rides.
   - *Facts:* IDEAS, *Riding other strong enemies* (what carries over, what doesn't: hits of our own per enemy, a state to stay in, V's pose) and the Queen's motions. Her files: kit `outride.tar`.
     An ability is a row in `SKILLS` of `src/menu.lua` with `page = ABILITIES` (id 919 on; `sold` = one of Vergil's to copy, `price`); `shared.skill(key)` asks for it. A picture or clip needs an entry in `build/build_menu.py` (page 22).
     V's dearest: Royal Fork, Domination, Get More Orbs 50000; Shadow / Griffon Vigor 2, Enemy Step 45000; Skewer 35000; Promotion, the first Vigors 20000.
     The game's own word for riding Nightmare is *Promotion*, a pawn's: *capture* is chess as well (and *en passant* a special one).
   - *Before a captured demon's attacks go to K,* compare what each shows with what it hits (Lessons): the Behemoth and Nightmare both had arms that hit nothing.

## Finishing touches, when K says so
- **Clips of K's own** for the skills: Capture (now Promotion's), Rook Lift and Nightmare Combo C (now with Combo A's), the formations, Mirage Edge, Gambit's page (`build/build_menu.py`; the game's are `.mov` in `streaming/ui/gui/ui2000/movie/shop_v`).
- **All our texts in the menus:** K audits them. His own already: Rook Lift. **Names for Mirage Edge's moves after chess:** K wants two or three suggestions each.
- **The script menu, to be gone over with K:** the switches of the features, colours, shadows, rumble, the ride's hints, the jump's distance, the test buttons that kill Griffon and Shadow, the bookmarks.
- V's Controls screen onto the module shared with Dante (`docs/CONTROLS.md`).
- Lines still PCM (The Tyger, the easter egg, single lines): K converts them in Wwise when he likes (`docs/CONTROLS.md`, end).

## Open
- **Log lines (CHECK) still in:** `src/quick.lua`, two in `src/recall.lua`, for the two faults below; `src/ride.lua` and `src/spawn.lua` until the last demon. *Reading them:* a line "Shadow pressed, not out" with "NOT RUN" is a press in the pause menu, one right after 0.0 s a button held while the scripts were reset.
- **A familiar that can't be summoned for a while after a load into the Void** (K, twice; not since v0.21.0), and **Shadow's button dead now and then** (not caught again since v0.34.0): facts and gates in `docs/FAMILIARS.md`, 1d.
- With the stick tilted only a little V doesn't walk while he reads (K). Not checked whether the game does so without the mod.
- Never tested: High Time under a low ceiling. Seen once: `stones` error, effects 949 / 950 (Million Stab).
- Ideas of K's: Mirage Edge unlocked by beating a boss; flames for full DT Stinger; a line of his own for Roulette; a weapon carousel in V's HUD (only for show, V has no weapon system).

## Lessons
- **Before measuring anything new, grep the docs for how the game does that kind of thing.** The pauses of Yamato, Red Queen and Mirage Edge stood in MIRAGE_EDGE.md ("Pauses in combos") while I asked K how long a pause should be (K: "the game already has plenty of examples").
- **A motion cut out of a combo that runs on ends at full speed:** with nothing after it he freezes at its last frame and jerks into the next pose. Look for the frame where the blade comes to rest by itself, take the pace off towards it (`fades`), and pick the motion that takes the movement up most calmly: kit `ways.py` (searches all motions), `calm.py` (how suddenly tip and joints change their speed). Its numbers agree with K's eye: tip 0.45 / joints 0.21 "a jerk", 0.25 / 0.09 "almost okay", 0.30 / 0.08 "good". Look for the maker's own endings, too (`..._end_L`, `_end_R`).
- **A follow-up that may come at any time must begin where his pose is, not at its first frame** (`fits`): the overhead's wind-up is the sweep's way back, and from frame 0 the sword leapt back by up to 2.2 m (K: "stutter").
- **An attack that follows on itself must count anew** (`set` in `ride.lua`): Arc of Remembrance in Arc of Remembrance's recovery was cut off before its hit. Random presses hardly find such a thing; test every attack after itself.
- **Another character's motion brings its box numbers along, and they mean something else here:** also `AtkDetectReqId`, which is asked for like any hit. On the Proto Angelo the Scudo's "somebody in reach" is a super slam. Off for whoever V is in (hook on `requestSeqCollider`).
- **An effect that is too faint:** a root colour only darkens. Several on top of each other make it stronger, each with its own blur; for more, a file of our own.
- **A new pace moves everything that was timed against a demon in the air:** its fall doesn't get faster with ours. At 1.3 the sweep passed under the launched ones (K). Check launcher, punch and spin again when a speed changes, and leave the timing to K rather than hold a swing back.
- **`ride.lua` is at Lua's limit of 200 locals:** what is new goes into a function of its own, or into `helps`.
- **The game blends out of one motion only:** two `changeMotion` within a few frames, and what was fading goes at once: the sword jumps (K, v0.53.0: lock-on held after a dodge). What the stick starts by itself waits until the blend before it is mostly over (`ride.lerp`, `smooth`), and a motion with a way back to the stand has `walks`. `tools/test_angelo.py` presses at random for minutes and fails on a motion that is only there for a moment; kit `snaps.py` measures every change of motions it came by.
- **What the game switches off in every frame can't be switched on by a call:** look in its update for the flag it asks (the fire on the Proto Angelo's sword).
- **Look among the relatives before saying that a demon can't:** the Scudo Angelo has the Proto Angelo's 153 joints, so all of its motions fit him. Compare the joints of two lists (names, lengths) first. The other's lists go into a small `.motbank` of ours by their paths, under free numbers (`build_ride.py`, `SCUDO`); its sounds aren't loaded (`rings` in the table: his own instead).
- **What we loop by hand needs looping in every phase, also in the ones that last a third of a second:** V is in the demon's finish all the time, and that state lets go of him at the end of whatever motion he plays. In the exit nobody looped his pose (98 frames) any more: pressed at frame 90.8 to 92 of it, some one time in 70, he was thrown out and there was no execution. A test that presses at a few round moments doesn't find that: press at the ends of the loop.
- **The game turns a ridden demon by itself:** `Enemy.updateRotateY` turns each one to its target as fast as `RotateSpeed` in its motion's track says, and that target is V on its back. It took 13 degrees off every attack once our aim was done. Skipped for the ridden one since v0.50.0 (hook in `ride.lua`, holds for all demons).
- **Who is put to whom in a finish differs from demon to demon:** `VTargetConstraintAction.Const` of V's state, 0 = V to the demon (Queen, Behemoth), 1 = the demon to V (Proto Angelo, most others). Ridden, one of the second kind would be pulled after his own rider. `ride.lua` turns it round while V is in one (`lead`). Look it up in `v_fsm.txt` for each new demon.
- **The special camera stays behind V, not behind the demon:** whatever V is fast to turns it, and the stick goes by the camera. On the Proto Angelo's chest V looked 22 degrees off his way in the walk and 63 in the dash: he walked in circles (K, v0.51.0).
- **A picture of two bodies is only as good as their places:** `parts()` in `tools/model/body.py` takes the root's place away. A whole film for K had V 1.2 m too far off. In a finish both stand off their own place by metres (joint `root`), and lie right only with that.
- **Count in time, not in frames:** K's game runs at about 115 frames a second. `ticks(v, x)` in `ride.lua` gives sixtieths.
- **A look K misses: check first that ours is made as the game makes it, then where it stands, then its material.** The shape was wrong in all three, one after the other.
- **In a finish the demon stands where the joint `Null_Offset` of V's motion says** (`VTargetConstraintAction`, `JointName`): a motion of ours without it pulls the demon into V. Bake it (`embrace` in `build/chariot.py`). The demon's own `root` carries nothing there: he is moved himself.
- **An effect without a joint comes out of a character's own place, and in a finish that is metres from his body** (V 1.8 m before it in the embrace): smoke far away (K). Our motions have the way in the root end at 0, and V's place goes along (`TAKE.stands`).
- **The game's finish has a zoom in its motion** (`PlayerSkillCameraTrack.FOV`, -20 from 15 to 115): a motion of ours that takes over needs it, too, else the camera jumps.
- **How high a launcher throws is in the hit:** `BlownTransType` S 2.4 m (down after 58 frames), M 3.8 (76), L 8.4. Compare with when the follow-up hits.
- **Read a demon's state machine before building his combo** (kit `bhvt.py` on his `motfsm2`): names in the motion list mislead, `Attack02` (9005) is never played. Where `IsCancelAttack` stands in one motion, the next fits to the millimetre.
- **An attack that hits 4 frames after its beginning is a follow-up:** it needs the pose it was made for before it, else it is a flick (20 of the Proto Angelo after 0). Kit `links.py` tells how far two motions are apart.
- **An attack made for a distance has its way built in:** both claws carry the Queen 4.3 m on and come down 8 m from where she began; the game's thinking only uses them from there. In V's hands the demon is anywhere: she ran into him and he lay beside her. For each attack of a captured demon: where it comes down from the start, and how far the root goes until then; scale the way in the stride itself (feet stay right), by where the target is.
- **A voice limited to one at a time per object still stacks** with `trigger(id, place)`: the engine makes an object of its own for each (native 0x142bfb6e0). Limits of a sound: kit `nmax.py`.
- **Texts of the ride's boxes: K's pattern** (head of `PAGES` in `src/ride_hints.lua`): "<DEMON> <what became of it>" / "Steer with .., press .. to finish .." / "Hold .. for additional attack options"; ATTACK; SPECIAL ATTACKS as "<input>: <Name>"; a big one by itself with its price. Spaces on both sides of the "+". He writes each demon's final text as it is done.
- **A motion's name is not its look:** "snatch_loop" is a yank of up to a metre a frame and doesn't loop. Before a motion is played over and over: the largest step from frame to frame, and the jump from its end to its start (kit `pop.py`, pictures `poses.py`). Two builds went by on another cause.
- **Nightmare without V's gesture:** `setDevilTrigger(1, false)` and `summonsServant(2, true, -2, false)`, as `doLateUpdateCommon` does it when the motion's track says so; V's way into the gesture is `Player.setCommandAction("SummonNightmare")`.
- **A motion can open the state to the stick:** the finish has a `MoveCancel`, V's jump back (0/1200) a track that opens it at 18. It showed only with the stick pushed (K: out of DT), never with the button. Test an end with the stick pushed, too.
- **An attack that turns to the stick must not do so when its input is "back".**
- **A block for one case outlives it:** Recall was off on the Behemoth because its attacks once were on the familiars' buttons; K found it many builds later. Say in the code what would lift it.
- **Holding a demon:** `startCatch` writes the other one of a hold into the only place a HitController has for it, on the ridden Queen that is V. *It needs `caughtReleaseActionName` set, or it is over at once, and its motion must not come to an end.* State `Damages.DamageCaught` (`Damage.` in Green Empusa and Riot) by `setActionFullName` holds it without; it leaves that only by another order. TempStatus has flags for the rest (`ThinkOff`, `PressOff`, `NoDie`, `Fly`).
- **Who falls over from a hit is the game's to say, by class:** `getReactionDamageType` adds up `DmgReactionValue` and compares with the class's threshold (`CharCommonParam`, kit `dmgtab.py`): over it `DamageTypeBlown`, else `DamageTypeLean`, else -1, nothing at all. A hit with Blown -1 can never do more than stagger. Table: IDEAS.
- **A `Nullable` argument goes in by pointer:** a plain 0 makes the call fail; `Vector4f.new(0,0,0,0)` is 16 empty bytes. **Keys:** `via.hid.Keyboard`, `get_MergedDevice`, `isTrigger`; REFramework's `is_key_down` hears nothing in this game.
- **A layer keeps its speed over a change of motion** (`set_Speed`): set it to 1 with every motion that has none of its own, V's and the demon's (v0.43.0: V's execution ran at 0.4, he was at frame 41, she at 80).
- **A borrowed motion can carry a camera:** `PlayerSkillCameraTrack` of the Behemoth's ride has a field of view that is *added* in any other state: far too wide, with a vignette. Muted in `build/chariot.py`.
- **A stand-in that keeps one callback hides the others:** REFramework calls every `on_frame`.
- **In a hook of `checkButton` don't put the pad back if another of our hooks (the canes) does so, too:** their posts run one after the other, and the later one writes back what the earlier had changed. Asking for button 0 (`args[3]`) needs no putting back.
- **Distance to an enemy is to its skin, not its root:** big ones reach metres behind it (Behemoth: tail tip 4.3 m). Measure to joints (`getJointByName`).
- **Before saying a move hits what it shows:** its joints over time (`tools/joints.py`) beside the shapes and windows of its hits (kit `rc2.py`, `emtab.py`), and check *every* attack of the creature at once. The Behemoth's rampage had the faults of its other attacks and was only looked at when K asked.
- **A hit that never counts:** the game forgets by the hit's *name* for `HitDisableTime`, whatever `SameAttackID` says (`HitController.isExistHitHistory`).
- **Sums before a suggestion:** I told K to try Rook Lift, jump, Desperado; the frames add up to 2 s, the demon is down after 1.3 (K: "wonky"). Add the windows, the wind-up and the enemy's time in the air first.
- **A sequence track's value holds only from its first to its last key, after that it is 0:** Nightmare's turning (`RotationSpeed`) ends at 29 of the second punch, so begun at 26 he had none.
- **A motion borrowed from another place brings its sounds, effects, windows and shapes with it, or lacks them:** list all its tracks (kit `trk.py`) before using it (Combo C: a wall's crash, a roar loud after 77 frames, windows at 210).
- **When does a sound become loud?** Measure it per frame (kit `w_scripts/snd_env.py`): whooshes begin 24 to 28 frames before the blow, cries 17 to 56.
- **A layer of an `.efx` hangs on the joint its `ParentOptions` names, whatever the entry says;** the name can be replaced by one with as many letters.
- **Joining two motions:** compare the poses (kit `mot.py`). The game itself joins at 1.3 to 2.3 m (mean over 17 joints); with 14 to 20 frames of blending 1.0 to 1.8 looked right to K.
- **Whether our script gets a press before the game does:** `PadInput.checkButton`, pre-hook, clear the bit in `padButtonDown`, put it back in the post-hook (`src/nightmare.lua`, `src/recall.lua`).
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
   Looking at motions needs only two files and no kit: `docs/ANIMATION.md`. The Proto Angelo's motions without the big kit: last entry of the kit's README.
3. **Research kit**, only for looking into the game or building natives: `<scratch>/_blake_work/kit` (`README.txt` lists every tool). Stage its files with `../exe.bin` and
   `../funcs.tsv`, run `bash setup.sh`: disassembler, type dump, readers for prefabs, effects, colliders, motions and state machines, all files extracted so far, and the inputs of
   `build/package.py`. Don't extract or write these again; put new ones back with `make.sh`.
4. Build: `python3 build/package.py ../w/build ../w/src13 ../w/pkg ../w/rszdmc5.json`. It puts `src/*.lua` and the poem table into one script and makes the zip. Voice bank:
   `docs/CANES.md`, Item 1. The kit's `ubw_art.tar` goes into `w/build/art`. After restoring the kit, copy into `src13`: out55, 59, 60, 61, `sh/outride`'s `em0400_behemoth.rcol.10` and `em0103_empusa_soldier.rcol.10` and `sh/out14/…/pl0200_override.motfsm2.31`, then `tools/unzst.py ../w/src13`; since v0.52 also `em0601_proto_angelo.rcol.10` (`pb_view.tar`), `em0600_todome.motlist.85` and `pl0300_todome.motlist.85` (`outtodo.tar`); since v0.37 also the kit's `src13_nightmare.tar` (unpack into `w/`). Done in one go on 2026-12-28; `setup.sh <another folder>` puts the kit beside a workspace that is in use.
   For the script alone: kit `w_scripts/mk.py` (needs only `build/poems.lua` of `build.tgz`).
5. Test before K does: `tools/test_book.py <built script>`, `tools/test_combo.py src/cane_combo.lua`, `tools/test_mirage.py src/mirage_edge.lua`, `tools/test_gambit.py src/gambit.lua`, `tools/test_nightmare.py src/nightmare.lua`, `tools/test_menu.py src/menu.lua`, `tools/test_controls.py src/controls.lua`, `tools/test_recall.py src/recall.lua`, `tools/test_quick.py src/quick.lua`, `tools/test_arrive.py src/arrive.lua`, `tools/test_skewer.py src/skewer.lua`, `tools/test_airbook.py src/airbook.lua`, `tools/test_leap.py src/leap.lua`, `tools/test_air.py src/air.lua`, `tools/test_menu_blade.py src/menu_blade.lua`, `tools/test_ride.py src/ride.lua`, `tools/test_capture.py src/ride.lua`, `tools/test_angelo.py src/ride.lua src/ride_angelo.lua`, `tools/test_ride_camera.py src/ride_camera.lua`, `tools/test_ride_hints.py src/ride_hints.lua`, the kit's `mock9.py <built script>`.
6. Deploy: one tar through `device_commit_files` (25 MB at most per file) into the scratch folder, unpacked over the game folder. The bridge can't delete or replace files there: `tar` fails on what exists, so unpack elsewhere in the shell's home and `cat` each file over the old one. Check the version line and
   the md5 there. Script only: K resets scripts. New or changed natives: the game must be restarted; say so.
7. Read `<game>/re2_framework_log.txt` (grep `UBW`) and `<game>/reframework/data/unlimited_blake_works.json` (K's settings) yourself after his run.
8. Before every push: `git add -A`, then scan the index for K's names, drive letters and user folders. Nothing that identifies K or his machine goes in. The kit's `w_scripts/push.sh "message"` does it and stops on a hit. Run the tests first.

Don't touch: `reframework/autorun/dante_power_chord.lua` and its json, `reframework/plugins/sssiyan.dll`, `coop_trainer.dll`. Installed beside this: REFramework nightly, Fluffy.
K's rules for working are in the claude.ai Project's instructions.

## The repo
`src/` Lua modules (the main file has the book; `shared` connects them) · `build/` makes the natives and the zip · `tools/` readers and stand-in tests · `docs/` this, STATUS (history),
NIGHTMARE, MIRAGE_EDGE, CANE_COMBO, CANES, FAMILIARS, CONTROLS, IDEAS (what is still to come, the game's numbers), ANIMATION, STATE_MACHINES · `research/` dumps of V's sounds.
