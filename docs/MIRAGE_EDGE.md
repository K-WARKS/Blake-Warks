# Mirage Edge for V: design (in progress)

Design rounds with K, started 2026-12-18. Nothing is built yet. Build only once K says the design is settled.

## Settled by K
- A separate weapon. With it out there are no summoned canes (all the energy goes into the blade). B swings it at once, on the press.
- Violet, with the canes' colour setting. V's neutral pose stays his own, cane arm included: the blade is on his back during everything but attacks, also
  while he reads.
- Draw it with 3 bars of DT or more. Below that: the missing pips flash red and a negative sound plays, no animation. Once out it stays until DT is under one
  bar; then it fizzles out (an existing particle) after the current move.
- First D-pad right = Mirage Edge, left = cane; perhaps one toggle later. K would like native button binding for V's four D-pad directions, and the moves as
  native shop skills with names and prices.
- Supernatural moves need a reason. Moves with an animal: its familiar, or full DT (his current maximum), which then replaces the familiar and costs nothing.
  "Rarer as the bar grows also matches V's human body deteriorating" (K). Other supernatural moves, such as Round Trip, always cost one pip.
- Stinger (lock-on + forward + B): Shadow as the wave under his feet, as in his sprint. High Time (lock-on + back + B): the slash is always there; only the
  rise (hold) needs Griffon, who lifts him as in the double jump. At full DT: white hair and a violet trail.
- Neither familiar nor full DT: the first swing of Combo A, with the red flash and the sound.
- It weakens and never kills. B near a weakened enemy is V's own cane finish.
- First build: draw and put away, Combo A, High Time, Stinger. In the air B stays V's own. The other moves get their own talk.

## Facts
- Vergil holds the blade in the right hand, so mirrored it is V's left. Motions: `pl0800_forceedge.motlist` (ComboA 100-102, ComboB 110-116, High Time 200/201,
  Helm Breaker 300-302, Round Trip 400/410/450/451, Stinger 500-502, Million Stab 550-552, Air Stinger 600-602, Drive 700, Overdrive 701-703, Deep Stinger
  1000-1002, sheathing with the arm only 3010). State machine: `Forceedge` in `pl0800.motfsm2`.
- V takes Griffon with his **left** hand (`JumpAction.IKHandL`, motion 1060). In Vergil's High Time both hands end up over the head.
- HUD: `app.ui1016GUI`, gauge panels `c_DT_gauge0` to `c_DT_gauge9`; no red state. The HUD prefab has `SND_DF_UI_CMN_CANCEL`.
- **Button menu:** `app.ui4000GUI` fills its list from `app.config.KeyAssign.LinkList` (per character: `Link{ID, GameAction, Button, Default}`). V's list has no
  entry for GameActions 8-11 (the D-pad styles of Dante). `GameData.KeyAssignArray` is in the save. Adding links looks possible; untested.
- **Shop:** `app.ui2020GUI` sells `app.SkillPriceParameter{SkillID, NameID, MemoID, CommandID, Price, UnlockID, Mission, ...}` from `SkillPriceData` lists. The
  categories Cane (27) and MirageEdge (30) exist. Owned skills are bits in `app.menu.SkillMemory` (offset 300 for V, 301-342 used). Texts are message ids.
  Adding entries looks possible; untested. No public DMC5 mod found that adds skills to the shop.
