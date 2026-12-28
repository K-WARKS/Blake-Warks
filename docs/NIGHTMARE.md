# Nightmare

_Measured in the game's files and code, 2026-12-22. Nothing here was measured in the running game. Frames are 1/60 s. "EV" = Enhanced V. Tools (kit): `nmtab.py` (windows, turns, hits of all motions), `swing.py` (what swings against what hits), `rcdiff.py`, `scndiff.py`, `lit.py`, `cond.py`._

## How he takes orders
- **Only ridden.** `updateCommand` (his part), `updateNightmareCombo`, `updateNightmareDelayCombo` begin with `isRide`. On foot he is all AI (`em5802_nightmare_auto_servant.bhvt`, not read yet: `bhvt.py` can't parse a `.bhvt.30`).
- `ServantController.checkCancelBit` (0x140437090) decides on every press: in the motion's **Start** window it is done, in its **Reserve** window it is remembered (`cancelReserveBit` 0xa0, a bit per kind) and done when Start opens; **in neither it is thrown away.**
- The windows are fields of `Em5802ServantTrack` (from the motion's track): NormalAttack 0x50/51, DelayAttack 0x52/53, ComboAttack 0x54/55, CommandAttack 0x56/57 (Strongpoint, Illegal Move), Jump 0x5a/5b, AllReserve 0x5f, AllStart 0x60, BanRide 0x61, RotationSpeed 0x64.
  All functions but the two combo ones also read AllReserve and AllStart. No motion of his uses AllReserve. AllStart is also where the stick may walk him out.
- V may order Shadow and Griffon while he rides (their functions don't ask for `isRide`; not tried); reading (`updateDTRecoveryCancel`) is refused.

| Move (motion) | first hit | press remembered from | done from | walks out from |
|---|---|---|---|---|
| Combo A 1 (20/0) | 69 | 95 | 126 | 178 |
| the same out of a turn, target over 75 degrees off (20/1, 20/2) | 93, 95 | 130, 135 | 160, 165 | 232, 280 |
| Combo A 2 (20/10) | 56 | 80 | 90 | 205 |
| Combo A 3 (20/20) | 89 | 160 | 165 | 250 |
| Combo B: start, loop, end (20/50 to 52) | 95 | end: 155 | 165 | 200 |
| Desperado landing (20/120) | 7 | **187 (5 frames)** | 192 | 245 |
| Strongpoint (20/1000, 1010) | beam 25 to 50, burst 30 later | 70 | 100 | 145 |
| Critical Position (20/1050) | beam 35 to 65 | 75 | 105 | 150 |
| Domination: start, hold, end (20/2000 to 2020) | beam 292 | end: 224 | 234 | 280 |
| Jump (0/1000, 1100) / landing (0/1020, 1120) | landing 0 | 55 / **80 (5 frames)** | 60 / 85 | landing 100, 120 |
| Illegal Move: start 62, then forward / back (0/9060, 9150) | 30 / 40 | 75 / 70 | 80 / 75 | 110 / 140 |
| Turn on the spot (1/9000, 9100, made of 8000 to 8110) | | never | punch (the turning one) and jump at once, the rest from 50 to 60 | 50 to 60 |
| Arrival out of the ground (10/0), mounting from 129 | 7 | **451** | 461 | 461 |
| Arrival by portal (10/200 to 202), mounting from 189 | 6 of the landing | landing: 167 | 177 | 177 |
| Arrival through a wall (10/10, 20, 100 to 102) | | 557, 200, landing 336 | 10 later | 567, 210, 346 |

- **Which command does what** (`PlayerV.initCommand`; `<updateCommand>b__13`, 0x1406c3db0): with lock-on, stick forward + B Strongpoint (`LeverFrontP`, action 158208), stick 45 degrees to either side + B its two other beams (`LeverFree00` / `01`, 158210 / 158211), forward twice or forward-back Illegal Move (`LeverFF` / `FB`, 158217). **There is no command for back + B:** V's list has none, so it is the plain first punch.
- **The uppercut is Combo A 3 (20/20):** strikes from 89 to 98, the fist from 0.5 m up at 85 to 5.9 at 95, 3.7 m ahead; 550 damage, 350 points, thrown Upper, size L (Hell Caina 8.3 m up at 44 frames; M 3.7 at 40; S 2.3 at 30). Its own wind-up is made to follow the second punch (fist drawn back high until 60); nearest to his idle pose at 80.

## Turning and walking
- Walk 1.46 m/s (4.0 m in 164), start 46 frames, stop 100. Behemoth: run 3.4 m/s, rush 5.5 (times 1.2).
- Stick up to 80 degrees off his nose: he only creeps round, `RotationSpeed` 0.45 degrees a frame (0.25 in the start). From 80 (90 out of the stop): a turn on the spot, 90 and 180 alike done at frame 72. So 79 degrees take 176 frames, 180 take 72. Behemoth: 1.6 to 2.0 a frame.
- `RotationSpeed` is degrees per frame (`ServantCommonAction.updateHoming`: times pi/180 times deltaTime). HomingType Always (walk, jump, Combo B's loop) follows the stick; **Target (all attacks) follows the target, never the stick.**
- `Em5802Track.RotateSpeed` belongs to the boss; the familiar doesn't read it.
- `WorkRateSpeed` (track) multiplies his whole time (`Character.doCommonCharacterLateUpdate`).

## Being hit
- `ServantController.onDamageCalcEnd`: each unguarded hit sets his time to **0.3 for 25 frames** (`ServantParameter.Damage.HitSlow`), a new hit begins it anew. It stretches all of the above.
- A stagger (`Damage.DamageStandS`, throws away the waiting order) only under a quarter of his health (100000), at most every 120 frames.

## Hits against what one sees
- Combo A 1 to 3, turning punches: 1.9 to 2.0 m around the fist while it strikes. Fine.
- **Combo B's loop: the arms' shapes stay 3.1 m and more above the ground;** they go over the head of anything of V's size. Below there is only a pillar of 1.3 m around him with 30 damage (arms: 55). Its start (from 1.2 m) and end reach down.
- **Desperado: both fists come down at up to 72 m/s with no hit of their own.** Falling: 1.7 m around the chest, in the loop only; then nothing for 6 frames; the shock 7 to 11.
- Laser: the beam itself has 0 damage; bursts of 3 m follow 30 frames after it. The game's design.

## DT
- He drains 2.0 a frame (Trigger Heart 1.2), ridden times 0.4; attacks ridden times 0.9 (0.75). Prices: A 250, 250, 450; B 550; Desperado 500; Strongpoint 850, Critical 300, Domination 3000; jump and Illegal Move free.

## Enhanced V
- Speeds: walk x2.8, turn on the spot x2.6, turning punches x1.85, A1 and A2 x1.57 (1.1 x WorkRateSpeed 1.43), Desperado x1.54 and x1.43, rest x1.1 to 1.2. Creeping round stays 0.45, so his circle grows from 3 to 9 m.
- Windows hardly touched (A1 remembered from 80 instead of 95; landings 70; Desperado still 5 frames, 3.5 at its speed). HitSlow untouched. Attacks still ignore the stick.
- Not in its list: ridden he drains 2.77 a frame instead of 0.8; jump and Illegal Move cost 250; the camera no longer swings to his arrival; mounting out of the ground from 50 instead of 129.

## Combo B's timing
- Second punch (20/10): strikes 56 to 80. A press remembered from 80 or made in 90 to 104 is Combo A 3 (at 90). **Combo B only from a press in 105 to 135** (`DelayAttackStart`, nothing remembered; `updateNightmareDelayCombo` is asked before `updateNightmareCombo`). From 135 a press begins Combo A 1 anew (`NormalAttackStart`).
  So it is B, B, pause, B, not "tap repeatedly" as the skill's text says: who mashes gets Combo A. Tapping only keeps the loop going (`ServantBarrageComboAction`: one press per 36 frames).
- **A cue at his eye:** the game has one, container 1, element 12, `efd_03_em5802_000_00.efx` ("eye light, loop"), on joint `Eye`. Its +Z is the gaze (not `EyeSocket`'s). In 20/10 the eye is 3.5 to 4.1 m up, about 1 m to his right, and looks 66 degrees to his right at 90, 57 at 125: from straight behind him it is turned away, and the effect fades by angle (`FadeByAngle`, gone at 60 degrees). A flash has to be one without that fade.

## Jump
- Forward (0/1100): 4.4 m in 109 frames, off the ground from about 44; landing 0.6 m more. All of it is the motion's own way (no speed of the script's). Upward (0/1000): none. The size of the landing's cracks is not measured.

## Special arrivals
- `PlayerV.summonsServant` asks `NightmareSpecialAppearManager.getAppearInfo` (0x1421de6f0) each time; `getAppearSetting` (0x1421e3eb0) goes through `appearCalcDataList` and **passes over a kind while its `IntervalCount` is above 0 (one less per summoning) or its `IntervalTimer` is** (`updateAppearCalcData` counts it down by game time; unit most likely seconds). `resetInterval` sets both after use, from `NightmareAppear.user`, unless the place has `AppearFix`. Kinds of the same priority are drawn among each other.

| kind (`AppearType`) | priority | timer | summonings skipped |
|---|---|---|---|
| Portal, Ground (the plain ones), Jump | 3 | 30 | 1 |
| Walls 01, 02, Air | 10 | 0 | 0 |
| Meteorite, Attack | 8 | 60 | 1 |
| Ceiling, Ornament | 6 | 30 | 2 |
| Narrow | 3 | 0 | 0 |

- So the walls always come; the others only every second or third time. To have them always: both counters to 0 before `getAppearInfo`, and Jump above the plain ones. V still has to stand in the place's area, and what breaks (`BreakTarget`) must be whole.
- Places are set in M03, 04, 05, 07, 09, 13, 14 and in the Bloody Palace (the class is in 23 level files; `nmappear.py` can't read them yet).

## Enhanced V's new moves
- **Shoulder Bash** (delay after the first punch, 131 to 163): 600 damage, straight blow. The motion is the game's own arrival through a wall (10/20 `appear_Wall_02`, same poses): 5 m forward by frame 40, 6.3 by 80.
- Double Fianchetto (hold on the forward Illegal Move): 300 damage every 2.5 frames in 30 m. Domination out of Critical Position (hold). Desperado launches (blow type 5). The second punch knocks towards him.

## Settled with K (2026-12-22, round 1)
- A press counts from the moment his attack lands until he can act; the newest wins; earlier ones are ignored. Hit slow-down gone while V rides, stays on foot. Walking turn 1.0 degree a frame (slider 0.45 to 1.6). Walk slightly faster.
- No lock-on: he strikes where the stick points; lock-on: at the target. Orders from 350 out of the ground, one remembered before that; same rule for the other arrivals. A special arrival always goes before a plain one.
- Desperado's fists hit on the way down; Combo B's loop catches what stands under the arms; total damage not raised. Nothing of Enhanced V's unless a new move is worth it.
- **Round 2:** Combo B: the second punch is split at 90, a press before it is Combo A 3, from 90 to about 150 Combo B, no mashing to start it. A short round flash at his eye at 90, seen from behind; use an effect of the game's. Shoulder Bash as B, pause, B by the same rule after the first punch (from 126), from the game's motion, damage of the second punch, straight back; its DT cost is still open.
  Jump 7.5 m (slider 4.4 to 10), same height and time; lock-on: he lands at the target if it is nearer; upward stays. Walking 1.25 times his speed (slider 1.0 to 1.6).
- **Order:** (1) remembered presses, no hit slow-down aboard, turning, walking, special arrivals; (2) attacks follow the stick, jump, orders on arriving; (3) Combo B's rule and the flash; (4) hits of Desperado and Combo B (restart); (5) Shoulder Bash.

## Built
- **Step 1 (v0.33.0, `src/nightmare.lua`, `tools/test_nightmare.py`): presses, no slow-down aboard and the walk are accepted by K.** His log: a jump pressed at 60 of the second punch came, a jump at 88 took the place of a punch pressed at 76. The track's Reserve fields are set from the hit on, before `UpdateBehavior`; the bits kept so far are put aside for V's update, so that a new press replaces them. `HitSlow.Rate` is 1.0 aboard, else 0.3. `RotationSpeed` is set around `ServantCommonAction.updateHoming` (bank 1 only), the walk by the layer's speed.
  Arrivals: timers and counts of all but Portal and Ground to 0 before `getAppearInfo`; Jump gets priority 4 in the table (read when a level registers its places: after Reset Scripts only from the next load). The list is sorted by priority, highest first; the first valid kind wins.
- **v0.34.0 (K's run of v0.33.0).** Turning on the spot: its motion lasts 234 frames, the turn is over at 72, the steps after it go at 0.9 m/s (walk 1.46). Now 1.6 times until 72 (slider), then 1.5 times his walk (accepted by K).
  Unsummoned by hand he breaks off his move: `PlayerV.setDevilTrigger` gives him the order Retreat (type 5), which waits for `AllStart`; the script begins it sooner. `setOrder` puts the status to 3 and writes Mode, Type and Action; **`OrderInfo.Enable` is never set by anything**, an order is there if `Action` isn't empty (`isAction`). v0.34.0 waited for status 1, v0.34.1 for Enable, so both did nothing.
  v0.34.2 (K): he goes as soon as the blow has landed or the beam is over, without the recovery (`LANDED` in the script: frames per motion); walking and idle at once, jump and Illegal Move once he is down. By hand or DT used up is told by the gauge in the first frame, it fills again at once. The game refuses the button only while he arrives (tag 0xda2a7a5f). Not while he arrives or is hit, and not when the DT ran out (then he still finishes). His prices are a fifth lower (200, 200, 360; B 440, Desperado 400, Critical 240, Strongpoint 680), Domination stays at 3000. Riding takes another tenth off, as ever.
  CHECK line "he comes, special place: <AppearNo>" (nil = a plain arrival). In v0.33.0 both logged arrivals came from a special place.
- **How he vanishes.** The melt (`Retreat.Melt`, 10/300, 94 frames) hides his body and puts a model of its own there (`MeltPrefab`, `em5802_10`, shader `Character_bakeVTX8bit`, `AnimationRate` 0 to 1): baked vertices, first pose = idle. Out of another pose it jumps (K's run of v0.34.2, which otherwise works). How far his hands, feet and hip are from idle: 5.4 m after a punch, under 1 m in the lasers.
  His own body (`em5802_00`, `Character_em5802*`) has the warp hole (`Warp_SphereMask_Position/Radius`, `Warp_TwistAxisTargetPosition`; controllers `warpPositionMatCtrl`, `warpRadiusMatCtrl`, `warpTwistTargetPositionMatCtrl` on Em5802), an `InvisibleArea` (portal) and `AlphaValue` (`TransparentMeshController.setAlpha(type, alpha, priority)`, asked anew each frame). Illegal Move's start (0/9050) takes him into his `Eye`: radius 0 at 38, 10 at 62 (`Em5802AirtrickTrack`), effect 1-18 at 35, sound at 9.
  `Retreat.End` (`ServantRetreatAction` type 0) takes him off at once.
  **K's pick (v0.35.0 had three): the recovery at 2.5 times, 20 frames into idle, then the melt.** From idle the game melts him as ever. The other two (into his eye; fading) worked, too, but would want more work on look and sound.
- **The camera at his arrival:** every arrival asks for it (`RequestNightmareAppearCamera`); `isNightMareAppearCameraEnable` (0x140c57850) lets it go only if he is within 45 degrees of the view, sideways and up, and 12.5 m or more from the camera (18 for the arrivals from the air and jumps), `CameraNightmareAppearParameterList.user`. Otherwise it stays as it is. The option "auto look at" has to be on. Since v0.34.1 (K): 90 degrees sideways, 8 m; up and down as before. Not run yet.
- **Step 2 (v0.36.0), K's run of 2026-12-27:** stick, jump ("felt good"), jump at a target, orders on arriving and the camera are right; lock-on didn't feel as if he struck at the target: see v0.37.0.
  - *Stick:* `ServantCommonAction.updateHoming` turns him aboard after the stick if `TargetHoming` is Always (2: `inputAngle`, from 0.1 of the stick on), else after the target. The script puts 2 there for the attacks (bank 20) while the lock-on isn't held and the stick was used in this move. How far a move can turn (corrected in v0.37.1): first punch 61 degrees, second and third 14 and 24, beams 15; after the stick the last two turn quicker (1.5 and 3.0 a frame, `AIMS`), only where the motion turns at all.
    The turning first punch (20/1, 20/2) is chosen by two `ServantCheckStateBaseCondition` (angle 75 to 180 left, right), the only ones he has: answered after the stick meanwhile.
  - *Jump:* 0/1100 leaves the ground at 47, 0.061 m a frame until 109. The rest up to the wanted distance (menu: 7.5 m) by `Character.setFreeAddPos`: metres for this frame, added to the motion's own way in `rootApply`, cleared at the start of each frame (`doCommonUpdate`). With lock-on he comes down a metre before the target if it is nearer (and within 30 degrees ahead).
  - *Arrivals:* `AllStart` from 350 out of the ground, 330 and 210 through the walls, 200 out of the air, 75 out of a portal, 80 as a meteorite; one press remembered from mounting on.
  - CHECK lines: "aimed: ..." (how far off the stick a blow began and struck), "jumped ... m, meant ...", "goes from".
- **v0.37.0, K's run of 2026-12-27:** Recall aboard works, demons in DT stay up, the leap throws too far for a follow-up; lock-on "seems to" work, but the log says no (see v0.37.1).
  - *Whom he aims at with lock-on:* V's target, `ServantController.updateBeforeLockOn` hands it on while the button is held (`updateOwnerSameLockOn`). So the target was right, the turning wasn't. Two faults:
    (1) *The game's own:* the punches out of a turn (20/1, 20/2; target 75 degrees off and more) swing him round by 180 degrees in the motion itself (from 40 to 93, from 15 to 95), and before that their state's homing turns him, too, up to 61 degrees by frame 35. Together he strikes 60 to 170 degrees past the target (K's log had -79 at 164 left and 92 at 134 right).
    The script measures out the motion's swing so that it ends at the goal: 0 to 4 degrees off by the motion's true curve, whatever the angle. For the stick, the lock-on and neither. **In v0.37.0 this did nothing** (log: 77, 95, 67 degrees off, always the full 180): see the next line.
    **A track's value holds only from its first to its last key (`sf`, `ef` of the property); after that it is 0, not the last value.** `RotationSpeed` ends at 35 in the first punches, 29 in the second, 49 in the third, 20 and 25 in the beams. The script only turned him where the speed was over 0, so not during the swing. Now (v0.37.1) the swing has a speed of its own.
    So the second punch can turn 29 frames long, not until it strikes: 14 degrees in the game, 44 with our 1.5; the third 24 and 74; the first (straight) one 61.
    (2) *Ours:* the quicker turning of the second and third punch and the beams (`AIMS`) only ran after the stick. Now with lock-on, too. And with the stick let go in the middle of a move he stopped turning; now he goes on to where it pointed.
    How: in `updateHoming` the action gets "Always", V's `inputAngle` and `moveInputMagnitude` the goal for that one call, then they are put back. CHECK line "strikes: ..." (lock-on, stick or neither).
  - *His body in a leap (K):* knocks over whom it touches from 47 until he lands, jump forward and up. The game has a hit for it in his file (63, chest, 1.7 m), used by no motion; at the top of the leap (78) his chest is at 5.8 m and his soles at 1.9, so it would go over every small demon. `build/build_leap.py` makes `em5802_UBW_Leap.rcol`: along both legs from foot to chest, 1.3 m thick (down to 1.0 m at the top), and the ball at the chest.
    300 points (`BODY` in the script), 60 damage (his landing: 120), blown away from him, once in a leap. Who falls: small demons, middle and strong ones, Proto Angelo; not Nobody (400), Red Empusa (550, she staggers), bosses. Demons in Devil Trigger stay on their feet: the game takes 0.3 of the points for them, 90, and small ones fall at 50, so for them the hit counts none (`calcDamageReaction`, `DamageRateReaction`). CHECK line "leap ...: his body hits ...".
  - *Recall on his back (K):* was off since v0.32.3, when all of our inputs were taken out aboard because of B. It never was in the way: both work now, with the line, without the gesture.
- **v0.37.1, K's run of 2026-12-27: "looking better", all three.** The log: lock-on out of a turn 1, 3 and 4 degrees off (110, 175, 135 degrees). Only the short throw was tried. The swing out of a turn (above), and three throws for the leap, for K to pick (menu, `THROWS`). What a throw does, from the shared flights (`commondamages`, `commondamagem`; kit `outdt.tar`) and K's log for Hell Caina in Power Chord: size M down at 6 m, at rest at 10; S 4.5 and 8.6, of which 4 are the slide of the demon's own landing, which no scale reaches; S with `CustomTransScaleParamID` 102 (0.4 of the way, an entry of the game's table) about 2 and 6; Slam stays on the spot (M bounces 1.8 m up, S 0.1).
  His fists strike up to 4.1 m ahead of him with a ball of 2 m, and after the leap he comes down 2 to 4 m past where he hit them.
- **Rook Lift (v0.38.0; K's run of 2026-12-27: comes out everywhere, height, jump, beams, demons beside him and on the ground right; too quick, slightly jerky, an infinite, the left punch never came, the burst out of the ground too much).** Lock-on + back + B, aboard: the uppercut of Combo A at once.
  - *Settled with K (2026-12-27, two rounds):* strikes after 0.8 s (begun at 40 of 20/20, strikes at 89; since v0.38.1 1.1 s, from 22); size M instead of L, 250 damage for 250 DT (less our fifth: 200), as the first punch; the combo's own third punch stays as it is. Turns to the target, 90 degrees at the most. Also out of the first and second punch. Free 15 frames after the blow for anything but walking; without a press the game's recovery. B after it is the left punch (20/10 from 10), so that it meets the demon coming down (over 1.5 m until 69 frames after the launch). No jump on holding B. Free from the start. Name: Rook Lift; the entry in the skill list comes once he has accepted the move.
  - *How:* the press goes the game's way (it begins a combo, or remembers the press), and the state it begins is swapped at once (`setActionFullName`, "Combo.A-03" from 40), so the thinking behind him (`em5802_sub_attack_combo_servant.bhvt`) is where it is in any combo. What the swapped state cost has been paid by the one before it.
  - *Windows:* the actions of that thinking (`ServantSetActionBaseAction.checkCancel`, 0x141f05170) read the same fields of `Em5802ServantTrack` as the commands: their `Cancel` is made of 1 `AllStart`, 2 `NormalAttackStart`, 4 `ComboAttackStart`, 8 `DelayAttackStart`, 16 `CommandAttackStart`, 32 `JumpStart`. So setting those opens him for both.
  - The numbers are written into hit 32 while it runs and put back after it.
- **The leap's throw is settled (K):** short; the other two and the choice in the menu are out.
- **v0.38.1 (K's run of 2026-12-27: speed and start right, the left punch connects (log: 3.6, 2.4 and 3.2 m up when pressed early), enough without the burst; but "once per combo feels super inconsistent").** Rook Lift from 22 with a blend of 20 (his fist had 5.4 m to go in 12 frames, now 3.9 in 20); once in a combo, back + B is B until he is out of it; without effect 1-11.
  - *The left punch never came:* node and motion are the new ones in the same frame, before `UpdateBehavior`; the script took the uppercut for over (motion) before it looked at what had begun (node). Now the other way round. It begins at 26, where his left hand is as the uppercut leaves it: strikes 30 frames after.
  - *His effects* (kit `out95.tar`; container 1 = `epvs_em5802_basic_mot_00`): 1-7 and 1-10 the trail of the right fist (the same file), 1-8 the left's, 1-9 the slam, **1-11 "launch, ground"** (`efd_03_em5802_000_07`), 1-2 and 1-3 dust at the feet. `requestEffectFromFsmOrSequence` is what a motion's track calls in the end (container, element); its caller copes with none.
  - *A punch out of a turn with the target ahead* (K's log: 28 degrees off, 46 at the strike; five more under 40): aboard the script answers the game's choice between 20/0, 20/1 and 20/2 now, after stick or target; and see v0.38.2.
- **v0.38.2 (K's run of 2026-12-27: "much more consistent", the wait fine, Rook Lift, left punch, Rook Lift not too strong: Rook Lift is accepted).** Rook Lift can't follow on itself, but on everything else (K). Back + B in its own recovery is hidden from the game (`PadInput.checkButton`) and waits until 165, where the game itself lets him go on after this punch, 1.3 s after the blow; another B, a jump or a beam pressed meanwhile counts instead. Then it is given back as a press the game remembers: `cancelReserveBit` 1.
  - *Bits of `cancelReserveBit`* (the callers of `ServantController.checkCancelBit`): 1 normal attack (`updateSpecial0`, for Nightmare: a B that begins a combo), 2 delay, 4 combo, 8 commands, 0x10 jump, 0x40 and 0x8000 Griffon's and Shadow's long range and charge.
  - *The punch out of a turn with the target ahead:* it came whenever lock-on and B were pressed in the same frame with the stick held back: the script still went by the stick of the frame before. Now the lock-on is read at the moment the game asks. K's log: still chosen in 10 of 22 Rook Lifts with the target under 75 degrees off; not seen there, the swap comes in the same frame. In the next log (v0.39.0) only 4, each with the target 82 to 160 degrees off and right.
- **v0.39.0 (K's run of 2026-12-28: turning, Combo B's rule and its turning right; the flash: his own, with its sound).**
  - *Turning (K: "maybe some issue with turning to hit a locked target"; his log: 63 strikes, with lock-on all within 20 degrees but for these):* Rook Lift struck 16, 87, 95 and 58 degrees off with the target 134, 145, 141 and 126 off: it was held to 90 degrees in all. Now as fast as it takes to be there at 85, at least 1.45 and at most 3.0 degrees a frame (his beams' speed), so nothing changes up to 90. The left punch after it had next to no turning, since it begins at 26 and the motion's own ends at 29 (62 off: struck 33 off): now to the target until 50, never after the stick, which is still held back.
    Combo B's start (20/50, strikes at 95) aims at the target by its state (`TargetHoming` 1), but its motion has no `RotationSpeed` at all: now 1.5 a frame until 90, by the rule of the other attacks (lock-on: the target, else the stick). Its loop follows the stick, as the game has it; its end doesn't turn.
  - *Step 3, Combo B from 90 on:* in 20/10 `DelayAttackStart` is held on from 90 to 150 and `NormalAttackStart` / `Reserve` off (the game: on from 135), before `UpdateBehavior`. `updateCancel` asks `updateNightmareDelayCombo` before `updateNightmareCombo`, so a new press is Combo B and one remembered from before 90 is still the third punch. The left punch after Rook Lift is the same motion, so the same there.
  - *The flash:* at 90, not when a remembered press is about to take him on. Three for K to pick, all the game's own (`build/build_eye.py`; since v0.39.1 only K's pick is left, the first): **his own**, the flash part of "his eye lights up" (1-12; light, flash, colour shift, about 0.5 s); **Vergil's** "Just Judgement Cut, ready" (`pl0800_003_20`, in V's colours; 0.25 s); **Nero's** "Exceed, now" of the Red Queen (`wp00_001_007_00`, 0.2 s). Put into his container 1 as 91 to 93, copies of 12.
    *Where a layer hangs:* on the joint that its `ParentOptions` names, whatever the entry says. Vergil's says `root`, Nero's `_001`; both have the four letters of `Neck`, which holds Nightmare's eye without play at (-0.001, 0.289, 0.141), gaze (0.105, 0.864, 0.493). The eye goes down 0.4 m from 90 to 110, and 0.3 m to his right.
  - Log lines out: arrivals, going, jump, hits of the leap, Rook Lift, the glide (V moved by 0.14 m at the most; 0.24 m off only in the last frame, as he lets go).
- **v0.39.1 (K's run of 2026-12-28: sound right, menu right; Rook Lift's text now in K's words, its clip will be K's own).**
  - *The flash's sound:* `SND_AUTO_EM5802_NIGHTMERE_NIGHT_EYELIGHT` (0xE2E66129, `em5802_sfx`; 1.1 s, swells for 11 to 13 frames, peak -20 dB). In every one of the game's nine motions with the eye flash (1-12) it begins sooner than the flash, mostly by 7 to 10 frames. So here at 82, the flash at 90. Pressed meanwhile (the third punch follows): it is ended.
  - Without Combo B (skill 339, asked by `isCheckSkillMemory`) the second punch is as the game has it: no flash, its own windows.
  - *List of skills* (`src/menu.lua`, id 917): Rook Lift behind Nightmare Combo B, there from the start (K). The entry is Vergil's Beast Uppercut (lock-on, back + button, too), so his page of clips has one more: `build/build_menu.py`, page 25 of `_MoviePrefabList`, with the clip of Combo A, which ends in this uppercut. Combo B's input now says "press B B, then B once his eye flashes".
- **v0.40.0, step 4 (script and `em5802_UBW_Leap.rcol`, deployed, full restart, not run yet).** Two more hits in our own file, asked for by the script (`OURS`), aboard and on foot. A hit is known by its name (`isExistHitHistory`), and both have the name of the game's own, so nobody gets both.
  - *Combo B, 33:* the arms' two capsules once more, 1.1 m thick at 1.3 m, from 2 m out to under the fists (4.1 and 4.6 m). They hang on `Chest`, which turns with the arms: in the loop 0.2 to 0.4 m beside the fist above on average, 1.0 at most. From 105 of 20/50 (the arms are out) to 25 of 20/52. Damage of the arms (55, once in 30 frames).
  - *Desperado, 71:* a ball of 1.9 m around both fists in the first three frames of the landing (6.2 to 4.6 m up), with the shock's 350, but thrown to the ground (`DamageTypeBlown` 6, as his fall does it). Whoever stands is the shock's from 7 on, as ever.
- **Step 5, settled with K (2026-12-28): NIGHTMARE COMBO C,** B, pause, B after the first punch, 200 DT, 9000 red orbs. Measured so far:
  - Motion 10/20 (`appear_Wall_02`), hit 87 (a ball of 2.5 m at his waist, frames 20 to 39; 600 damage, 350 points, blown, size L; wanted: 250 as the second punch). His root goes from -1.4 to 4.9 m by frame 76, most of it from 8 to 44. His pose in the first punch at 145 to 160 fits its frames 0 to 8 (0.5 to 0.6 m rms over 15 joints), at 126 it is 1.5 m off.
  - What it brings along and must be dealt with: the crash of the wall at 1, his roar at 6 (fits), eye sound at 80 and flash at 90 (would say "now" at the wrong time), `BanRide` until 74, `ActionTrigger` at 22 (the wall's), hurt and push shapes only from 25, all its windows only from 210.
