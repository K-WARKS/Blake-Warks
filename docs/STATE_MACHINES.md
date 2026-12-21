# State machines: adding an upper-body state to a character

How DMC5 plays something over walking, and how to add such a state with `tools/motfsm.py`. Read from the game's files and code (2026-12-21). Proven in the game with V's Come Back over walking (v0.20.0).

## The four layers of a player
`app.Player.MotionLayer*`: 0 Base (the whole body), 1 Add (added to it), 2 **Overwrite**, 3 OverwriteEx. Each has a state machine of its own: `plNNNN.motfsm2`, `_add`, `_override`, `_overwrite_ex`. Layer 2 lies over layer 0:
V's book, his torso on landing, his wince in the wind.

- **There is no body mask.** A motion on layer 2 takes over exactly the joints that it has tracks for. The game cuts its upper-layer motions down: book 20/901-903 = 21 joints of the left arm (from `L_Shoulder`), idle change 20/11 and 21 = the right arm,
  landing 0/1021 = Hip, Waist, Stomach, Chest, Neck (its whole-body twin is 0/1020). A whole-body motion there (65 joints) freezes the legs: **make a cut version of it first.**
- A motion whose hips turn has a spine that turns against them. Over walking the hips are the walk's, so that spine alone wrenches him sideways (Come Back, 20/4010: hips 90 degrees at frames 14-24). Look at it on the model first.

## What a state consists of
`JumpLandingUpper` and `DamageWindU` (V, layer 2) have two actions:
1. `Fsm2ActionPlayMotion`: bank, motion, speed.
2. `UpperBlendSetting` (`app.fsm2.player`, `start` 0x14107b0d0, `update` 0x14107b270). Each frame, at time t = frame / length of the motion:
   - `BlendCurve`(t) → `Player.motionBlendRateOW[TargetLayer]` = how much of the layer is seen. `callbackMotionBeginExpression` gives it to the layer; once no action sets it any more, the layer goes back to 1 by itself.
     With `IsLookMoveBlendRate` it is multiplied by `MoveBlendCurve`(how fast he moves at the start): landing shows less when he hardly moves.
   - `UpperBlendCurve`(t) → `Player.upperBlendRate`, which `updateUpperBodyBlend` uses to hold his pace between `MinMoveBlendRate` and `MaxMoveBlendRate` (his `moveBlendRate`: run 0.667, dash 1). Landing 0.56, wind 0.27: he slows down. 1.0: he doesn't.
   - `UseHipInterplation`, `HipOffsetY`, `UseLowerHipRotY`: only for motions that turn the hip too; off in both.

| | JumpLandingUpper | DamageWindU |
|---|---|---|
| motion | 0/1021 (41 frames) | 50/301 at 0.33 |
| BlendCurve | 1 falling to 0 | 0, 1 at 17 %, 0.84 at 59 %, 0 |
| leaves when | a user variable (`JumpLanding_End`) | the motion ends (`Fsm2ConditionMotionEnd`) |
| to | `None`, blend 20 | `None`, blend 20 |

`None` plays motion 0xFFFFFFFF: the layer is empty.

**Who empties it:** `Player.setCommandAction` (attacks, hits, dodges: orders with `initOverwrite`) puts layers 1 and 2 on `None`. Plain `setAction` on layer 0 does **not** touch layer 2: a script that starts something there must end it itself.

## The file (`.motfsm2.31`)
Header (32 bits: version 31, `mfs2`; then offsets of the tree, transition map, transition data, tree info; numbers of map and data entries; the entry for the start) → `BHVT` with 17 offsets, all counted from it → nodes, blocks of objects (RSZ), names, resources,
user variables → map → data.
- **Node:** id (two halves: the second counts copies that kept the first, 86 in Nero's), name, parent, children (ids, second halves, conditions), actions (by id), hashes of its name and full name (`murmur3`, UTF-16, seed 0xFFFFFFFF), tags, transitions.
- **Transition:** target, condition, transition id, target's second half, attribute. A condition's index with 0x40000000 counts in the static conditions. The game's motion conditions (`Fsm2ConditionMotionEnd`) carry their transition's id as their own.
- **Map:** (transition id, entry), **sorted by id.** An entry has 24 bytes: the fifth number is the blend in frames. Entries are shared: to change one, give the transition its own.
- After the last node stand the second halves of all action ids, so that list grows with the actions.
- Values in an RSZ block begin at 16; its list of instances follows the object list at once, without filling.
- Behind the names all offsets count from `BHVT` as well (user variables and their expressions): they move when the file grows.

`motfsm.py` knows all of that. Proof, on 13 state machines of V, Nero, Dante, Vergil, Griffon and Shadow: `motfsm.py <rszdmc5.json> check <files>` writes each back byte for byte; `test_motfsm.py` clones up to 12 states in each and finds everything old unchanged. `rszdmc5.json` is in the kit.
"unexplained" offsets in Shadow's file (4) are pairs of small numbers, looked at by hand.

## Adding a state
1. **The motion:** cut to the joints that shall move, in a motion list of our own (`build/build_motions.py`, bank 190 / 191).
2. **The state:** clone the nearest one of the game's and change it:
   ```python
   f = Fsm(open(path, 'rb').read(), json.load(open('rszdmc5.json')))
   s = f.clone('Damage.DamageWindU', 'NameU', parent='root')
   f.action(s, 'Fsm2ActionPlayMotion').set(v3_BankID=190, v4_MotionID=90, v5_Speed=1.0)
   f.action(s, 'UpperBlendSetting').set(MaxMoveBlendRate=1.0); f.curve(s, 'UpperBlendSetting', 'BlendCurve', [(0, 1), (0.7, 1), (1, 0)])
   f.blend(s, 0, 10.0); open(out, 'wb').write(f.save())
   ```
   The blend into the state is the curve's job (it starts at 0), so start it without interpolation. `build/build_come_back.py` is the whole thing for V's Come Back.
   `DamageWindU` if it ends with its motion, `JumpLandingUpper` if something outside ends it. States with children can't be cloned yet.
3. **Check** the result with `motfsm.py show` and `check`.
4. **Start it:** `GameModel.setActionFullName("NameU", 2, 0, blend, mode, curve, ...)`; end it with `"None"`. The game has to be restarted.
   **It must go in through Fluffy:** the file is also in the game's archives (`patch_005`), and those win over a loose file until Fluffy has blanked the entry. Copied over by hand it is ignored. (Files with paths of our own load loose.)
   Check afterwards: `pakx.py` says MISSING for its path.
   A motion's sequence tracks speak and sound for it; a cut motion has none, so the script does what is wanted of them (Come Back: the coat's rustle at 14).
   _Not yet proven in the game: that it loads a file with a state more._
5. Another mod that brings the same `_override.motfsm2` can't be used beside ours: a file is replaced as a whole.
