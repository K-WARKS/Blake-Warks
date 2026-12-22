# Ideas for V, with the game's own numbers

K's answers of 2026-12-21. The numbers are vanilla V's and his familiars', read from their motions' tracks and state machines.

## Built (v0.21.0, `src/quick.lua`)
| | the game: command / jump / everything | ours |
|---|---|---|
| Griffon's back dodge (0/2510, 82 long) | 65 / 65 / 65 | 45: the fast pull ends at 44; his dodge on foot lets go at 50 |
| Shadow's Combo B, second part (20/11, 172) | 140 / - / 172 | 116: last bite at 92, and Combo A's finisher lets go 24 frames after its last hit; the effect ends at 120 |
| Summons in the air: Shadow (20/1100, 78), Griffon (20/2100, 83) | 40 / 30 / 45 | 24 and 30: when the tattoo has left him (they are out at 15 and 20) |

## Next: a familiar's directional moves out of the tattoos (K)
Lock-on + direction + Shadow while she is in the tattoos should bring her straight into that move.
- The game knows the command already: `PlayerV.updateShadowCommandCancel` / `updateGriffonCommandCancel` read `ServantController.commandType` (Shadow 1, 2, 0x10) and whether the skill is bought, and at status 0 only summon (V's action `SummonShadow`, or `summonsServant` straight away when he runs).
- `summonsServant` sets status 1 at once and orders `Appear`. `ServantAppearAction` holds nothing up: it is only a time limit (300 frames).
- Today: V's gesture brings Shadow at frame 15 (Griffon 20); near an enemy her appearing (10/100, 38 long) listens from 20, his (10/100) from 19; otherwise hers from 28 to 65, his from 60. So 35 to 80 frames until a move.
- **The game does this itself for V's support moves:** `summonsServant(servant, false, type, false)` with type 11, 12, 13 (Griffon) and 6, 7 (Shadow) sets status 1 and orders `JumpSupport`, `GlideSupport`, `AvoidanceSupport`, `DashSupport` in place of `Appear`. Griffon's list also names
  his five attacks (6 to 10: `ElectricBall`, `ThunderPillar`, `Rush`, `ElectricScissors`, `AmbientElectric`), but the code knows none of them: they end in a plain `Appear`. So Capcom meant it, and ours is: summon, then the attack's order in the place of `Appear`.
- V's summons, frame the familiar comes / he is free for commands, jump, everything: ground Shadow 30 / 40, 30, 45, Griffon 20 / 30, 20, 40; air Shadow 15, Griffon 20 / 40, 30, 45. The air ones hold him up until 60.
- **Settled with K (2026-12-22):** the familiar comes on the press and goes straight into the move, V with his order gesture; every bought lock-on + direction move of both, ground and air, Nightmare not; next to V; Shadow out of her melted form, Griffon out of his hole with its sound, the game's effects, two or three
  speeds for K to pick from; free. The button without a direction: in battle it attacks as it does when they are out, outside it stays the plain summon with his gesture; Recall held + tap is always the plain summon; in the air V keeps his summoning pose.
- **How the order is given (`src/arrive.lua`):** at status 1 `updateShadowCommandCancel` asks `ServantController.checkCancelBit` (lock-on held, `commandType` set, the familiar's track says `CommandStart`, neither `isCancel` nor `cancelBlock`) and then orders: command 1 `Stinger` (air `DartRush`), 2 `HighTime` (air `DartFall`),
  0x10 `Skewer`; Griffon 4 `Rush`, 8 `AmbientElectric`, 0x20 `ElectricScissors`; V's order gesture through `setInstructionAction`. So: summon, the same order with the same numbers, then the action itself (`setAction`, as `SetOrderAction` of her behaviour tree does), and the order reset: from `Empty` her tree takes up an arrival, never an attack. `summonsServant` leaves a familiar alone that is out; it sets `isInstruction`, which V's gesture must not find set.
- **What makes a familiar seen and heard is the arrival's state:** `Empty` has `GameModelEnableAction` with `DrawSelf` and `MeshEnable` off (Griffon's isn't undone at its end). `summonsServant`'s last argument switches both on at once. Shadow's arrival next to an enemy (10/100): effect 2-1 at 0, `SND_MOT_EM5801_SHADOW_APPEAR` at 8, V's
  line `SND_AUTO_EM5801_V_SHADOW_BARK` at 15. Griffon's: effects 0-1 at 0 and 2-0 at 9, `SND_MOT_EM5800_SUMMON`, his voice `SND_AUTO_EM5800_V_APPEAR`, and the hole he is cut out of (`Em5800WarpHoleShaderAction`). We take effects and sound, not the voices, which would cut the attack's.
- **How far Shadow's moves reach, and their starts** (motions of her, 20/x, and of her parts, `em5801_05`, `_06`, `_12`): Stinger 50 sinks her (faded out at 26), 51 dashes some 2.5 m (log), 52 carries her 5 m more. High Time 60 crouches until 18, slowed (0.5 to 0.25), blade strikes at 28 close to her, or she leaps at once (61). Skewer 200: she morphs in plain sight until 53, where her own mesh
  goes off (`GameModelEnableTrack`) and the cannon, a part of its own, is in her place; the parts are called for on frame 0 alone (`Em5801BlendPartsTrack`) and again on frame 0 of 201. The drill goes out at 146, some 12 m, aimed at the locked target (`Em5801SkewerAction`: 25 degrees down to 50 up). Her appearing next to an enemy (10/100): the hip from 1.4 m under the floor, above it at 20.
- **How far a familiar may be from V:** `ServantParameter.OrderActionParameter.OrderArea` (level distance to V; `ServantController.updateBattleMode`): farther off it leaves the fight and is fetched back. `ServantController.CharacteristicParameter.get_orderAction()` gives the boss or the normal set.
- **Griffon's lock-on + back** (`AmbientElectric`) has two forms (variable `AmbientElectricWarp` of his state machine): `Defence`, around V, if at least one enemy is within 4 m of V, or the target is dying, or Griffon is more than 5 m from V; else `Attack`, at the target. K's log of v0.22.5: 9 of 9 fit the 5 m.
- **V on Skewer:** the drill (part `wp5801_12_02`, `WeaponEm5801CannonShell`) has a floor 1 m wide between its joints `Head` and `whip13` (`WeaponEm5801_12_02`: `FloorSize`, walls), only in the loop (20/201, `NodeTimer` 60) and only solid while V is in a sensor, a tube of 1 m radius some 2 m above it. While he stands there
  the timer runs at `RideTimeSpeedRate` (0.5); it is back at 1 when he leaves the sensor. The drill hits once, at 146-153 of 20/200, never in the loop.
- **The book in the air:** it plays on V's layer 2, his legs go on below. `DTRecoveryEnd` (`pl0200_override.motfsm2`) closes it when layer 0 has the tag 0x375E62CA (`BaseMove.Jump`, the double jump with it: `DoubleJumpUp`), 0xE8AF7175 (`Avoid`), 0xC628D652 (Shadow's dash) or the layer below ends; `BaseMove.Fall` has none of them.
  `updateDTRecoveryCancel` opens it on the ground only. A landing while running puts `JumpLandingUpper` on the same layer (`SetActionEvent` on a transition of layer 0). The jump itself is a plain `setAction` on layer 0 and leaves layer 2 alone. Shadow's dodges to the side (actions 20, 21) likewise. The landing exists twice: 0/1021 on layer 2, 0/1022 added on layer 1. What one sees of it is the drop of the hips (0.4 m), and only 1021 has it. `TreeLayer.SequenceUpdateMode` (3 = no events) outlives a change of motion.
- **How Shadow comes, first that fits** (`ServantAppear.Shadow.ConditionsList`, read in the game; `via.Range` = from, how much): in the air from 2.5 m up `Dart` (attack); on the ground, target within 6 m and 90 degrees, `AppearGroundAttack` (attack); in battle `Quick`; jogging or running `Run`; walking or standing `Walk`; else `Jump`.
- She has a melted appearing, too (10/20, 10/30), and an attack out of the ground (10/10, 90 long).

## Built (v0.25.0, `src/leap.lua`): the leap out of Mirage Edge's Stinger at a ledge (K: as Dante's)
Dante's three swords and Vergil's Force Edge all have a state `ToLongJump` (action `LongJump`, motions 0/1320 to 1322, 72 frames of flight) in their Stinger, but no transition of the state machine leads to it. It is used, with the condition `StingerJump`, by Dante's
Coyote-A Gun Stinger and Cavaliere and by Vergil's Rapid Slash. V's own `LongJump` state is empty and he has no motions for it. Dante's: he may attack, command or jump from frame 37 of 1320 on (remembered from 27), falls freely from 53, moved by `PositionControllerAction` over 72 frames; 1321 is the fall after it (all open), 1322 the landing. `StingerJump` (0x14144d4d0) does not look down: a ray 0.3 m up and 1.5 m ahead
(`CollisionSystem.Filter.TerrainCheckPlayerFallStop`) must hit the wall that stops who walks or attacks at an edge (`MaskBits.Terrain.TbIgnoreFallStop` in what it hit, without `Attribute.TaDisableStingerJump`), and a ray back (`TerrainCheckPlayer`) must hit nothing. No such wall, no leap.
- **The drill's floor:** three boxes, the floor and the two walls (`cachedTerrainColliders`), all switched together each frame (`setTerrainCollidersEnabled`), solid while V is in the sensor and hasn't the status `IgnoreSpecialTerrain`; only his finishers and Royal Fork's start set that, no ordinary attack.
  Skewer's end (20/202, 52 long): she hears from 30, attacks from 35.
- **Where a jump goes:** `SequenceTrackMove.setTargetAngle` (yaw); `JumpFront` sets it from the stick at its start, by `UsePadRotation`.

## Riding the Behemoth (K, 2026-12-22; from Enhanced V by The_Irezumi)
- **The game has the ride already:** V's finisher on it (`Checkmate.FinishDedicated.Em0400.Normal.Loop`: `Normal`, `LeftAttack`, `RightAttack`; motions 4000/1010 to 1030, the Behemoth's 4000/10 to 30 in `em0400_todome.motlist`). But it stands where it is, and swings left or right (set 39: 300 damage).
- **Enhanced V** puts the Behemoth's own fighting motions in their place: standing becomes its charge (7.3 m in 80 frames), the swings its turning attacks (each turns it by some 90 degrees), and there are two new ones, a jump back and a long struggle, after which the ride ends. Its enemy hits (41, 43, 44) are changed in its collider file so that they count for V.
  No steering: in the charge it only goes straight on.
- **Not to be taken as it is:** it is somebody else's work, and it comes as whole files, V's state machine and all of his motion lists with the rest of that overhaul in them. The way is right, though: the Behemoth's own motions, V held to it. Ours could do it by script and steer with the stick. Not looked at yet: whether its fighting motions are loaded then under a bank of their own, and what turning it does to V's hold (`VTargetConstraintAction`).
- **The game's ride, read (v_fsm):** V holds on by `VTargetConstraintAction` (the Behemoth leads, V hangs on it) while `SetCaughtTargetMotion` plays 4000/0, 10, 20, 30 on it. Start (120 frames), then `Loop`: left or right asked for = the swing (130 frames, from one into the other), after 300 frames (a `SetBool` with a timer) or at once with
  Jump, from 30 on, it ends in `Finish`, which kills it. V's motions name the charge the "ride loop" (`pl0200_behemoth_Ride_loop`, 80 frames). Its own fighting motions are in the lists of its own bank (`em0400_behemoth.motbank`), so most likely loaded during the ride; to be checked with `hasMotion` when building.
- **Spawning one:** `app.EnemyManager.PrefabManager`: `requestLoad(EnemyID, false)`, wait for `getPrefab(id):get_Ready()`, `instantiate(via.vec3)`; the Behemoth is `EnemyID.Em0400` = 12, the `EmID` of the state machine. `HitController.addHp(1 - hp, true)` leaves one point; the weakened state (`setDying`) comes from the hit itself.
- K (2026-12-22): our own, native and right, not Enhanced V's. Design questions put to him, not answered yet.

## In the air: facts
- **Glide:** `GlideAction.MoveCurve` is where he has got to by the timer (120 frames: 10 m on, 1.46 m down); past its last key, or with the jump button let go, it is over. `Glide.Loop`, `SwingL`, `SwingR` ask for motions 0/1336 to 1338, which aren't in the list; 0/1330 (loop), 1333, 1334 are there, unused.
- **Jumps:** `Player.jumpCount` (double jump with less than 2) and `wallJumpCount` (wall kick with less than 1). `wallJump` adds one to both, `checkJumpCancel` then lifts a `jumpCount` of 1 to 2; the double jump adds one to `wallJumpCount`.

## Open or dropped
- **Down trick** (out of the air to the ground, taken down by Shadow): K: only with a good animation. She has none made for it: her fall (0/2000 to 2020), melting and appearing. V: his fall and landing (1010, 1020).
- **Somersault after Gambit** (his air finisher, 20/6200 to 6220): only looks so far.
- **The bounce, answered** (20/5020; air 6020): K not convinced; it would need a good animation and do something other than damage.
- **Griffon's commands sooner** (Double Check 75, Blockade 45, Round Robin 70, Flank Attack 40): left out, no endless chains (K).
- **Three familiars at once** (`Trinity`, 20/7000, 811 frames): a whole scene of its own in V's files, used when Vergil calls V. No way found yet by which V himself starts it.

## Not for him
No tiredness when he runs without Shadow, healing on summoning, faster and bigger attacks all round, Nightmare rebuilt: they take his weaknesses away, or are only numbers.
