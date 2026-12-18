# Handoff — Unlimited Blake Works (repo K-WARKS/Blake-Warks)

_Written 2026-12-18 at the end of the first chat. Read this, then `docs/STATUS.md` (full history)._

## What UBW is
A full V overhaul for DMC5 (Steam, current), by K. Part 1, **the book**, is done and tested: a tap on DT Recovery
reads; holding keeps V reading, page after page; per-poem bookmarks; Auguries of Innocence in full (33 stanzas:
V's own opening take + K's recordings); "The Angel that presided o'er my birth" when DT is under one bar;
lock-on + forward / back are slots for later poems (back = placeholder "The hours of folly…").
Part 2, **combat**: the **summoned canes** (Vergil's four sword formations) are done and confirmed by K; Mirage Edge as a second weapon is next.

## K's rules
- Direct, no flattery. In repos and anything public, K is "K". Never commit anything from K's machine that
  identifies it (user names, drive letters, user-folder paths); scan the tree before every push.
- Only send files K can test. Don't iterate blindly: when something fails, instrument it and read the logs over
  the device bridge yourself; remove temporary logging once it has done its job.
- Syntax-check every Lua script (lupa, Lua 5.4) and verify the deployed file's version line on the device.
- Commit every change with a message that says why; keep `docs/STATUS.md` current.
- Don't spiral on subjective visual tuning: give K a knob or variants and let him pick.

## Environment
- Cloud container + K's PC through the device bridge, with two connected folders: the game folder and K's
  scratch/hand-off folder for this mod's work (`DMC5`). REFramework nightly, Fluffy Mod Manager.
- Do not touch: `reframework/autorun/dante_power_chord.lua` (+ its data json), `reframework/plugins/sssiyan.dll`,
  `coop_trainer.dll`.
- Logs: `<game>/re2_framework_log.txt`. il2cpp dump: `<game>/il2cpp_dump.json` (+ `Enums_Internal.hpp`).
- Extraction: `tools/pak/pakx.py` in K-WARKS/DMC5-Power-Chord, run on the device (base pak is 33 GB), path list
  from Ekey/REE.PAK.Tool `Projects/DMC5_STM_Release.list`. Disassembly: `tools/disasm.py` there (capstone),
  with the exe and a `funcs.tsv` (address → method, built from the dump) staged into the container.
- Files over 25 MB can't go through device_commit_files: split, commit the parts, `cat` them on the device.
- Package: `build/package.py` makes the one Fluffy zip (script, bank, effects): v0.3.0-alpha, in `<scratch>/Blake-Warks tests/` (installed; its script replaced by hand with v0.5.1-alpha, and the motions, colliders, prefabs and effects of the combo and Mirage Edge placed beside it). K installs
  it in place of "TEST H". The hand-placed script, probe and effect files were moved to `<game>/_to_delete` for K to delete.
- Rebuild: `python3 build/build_mod.py …` (below) for the bank and `poems.lua`, then
  `python3 build/package.py <its out dir> <extracted natives> <out> <rszdmc5.json>`. Extracted natives needed: the sword shell's prefab, its five
  effect prefabs, the seven `.efx` they name, Royal Fork's `efd_03_pl0200_400_00` and `efd_03_shl0200_000_00`,
  V's `pl0200_battle.motlist.85` and Vergil's `pl0800_yamato.motlist.85` (the original is in patch_005; with a Yamato mod installed Fluffy blanks its
  entry there, so `pakx.py` says MISSING and the loose file is the mod's: take it by entry instead).

## Item 1 — Vorbis stanzas: done (TEST H, K: "Stanzas sounded good", 2026-12-18)
- K reconverted with Vorbis Quality High: 32 WEMs, same format as V's lines (tag 0xFFFF, `fmt ` 0x42, 48 kHz mono).
  72–78 kbps, below V's 84–101 on lines over 6 s: re-encoding V's own takes with libvorbis matches them at
  about q6, K's at between q4 and q5. Against the source WAVs the stanzas keep their exact length, lose ~0.1 dB of
  level and stay within 0.5 dB in every band up to 16 kHz (the recordings are MP3s with nothing above that).
- Bank: 6.9 MB (38 MB as PCM, vanilla 3.5 MB). `tools/validate.py` passes; the poem table, and so the script, is
  unchanged from v0.2.0-alpha. Test zip: `<scratch>/Blake-Warks tests/UBW_TEST_H.zip` (replaces TEST G).
- Rebuild: `python3 build/build_mod.py <vanilla bank> <vanilla wel> <stanza mp3 dir> <out> <wem dir>`, then
  `python3 tools/validate.py <vanilla bank> <vanilla wel> <built bank> <built wel> [wav dir]`.

## Item 2 — summoned canes: done (K, 2026-12-18: "I think the canes are done")
Source: `src/summoned_canes.lua`, put into the mod's script by the build. K's spec:
- Vergil's summoned-sword patterns, with V's spectral cane as the projectile, on inputs nothing else uses:
  - Hold B → Spiral Canes
  - lock-on + back + hold B → Storm Canes
  - lock-on + forward + hold B → Blistering Canes (a *tap* stays V's lock-on + forward + B move)
  - lock-on + back→forward + hold B → Heavy Rain Canes
  - no plain-press summoned sword (B press is V's cane attack, which starts a takedown on weakened enemies);
    rotate stick + B is also taken.
- Vergil's DT cost. **7 canes; every summoned-cane attack does 100 % of Vergil's level 2 damage** (V has no concentration). The shell
  variable `SkillLevel` = 1 picks that attack data: ring 8.5 a cut, fired Spiral 100, Storm 200, Blistering 58.3, Heavy Rain 55. Range stays 32 m.
- Behaviour is Vergil's exactly, above all the firing; in effect a reskin of his formations with other stats. Keep the sword trail, the
  swords' own hit effect, and the stop + sound when the fire charge is complete. Shadows if they are cheap.
- **Only stabs execute** a weakened enemy, and only stabs show the puncture: a fired cane does, the circling ring never.
- Kills (K, 2026-12-18): a cane must **not** kill a healthy enemy outright. It weakens first (the enemy goes into the
  "candle" state, as with the familiars); the next cane on a weakened enemy does Royal Fork's finish on it.
- Look, chosen by K: **Royal Fork's hovering cane + Vergil's persistent sword aura**. Not the Air Trick cane.
- No single summoned cane at all: no input for it, and it would take away from Griffon. B's extra inputs are the formations.
- Sounds: Royal Fork's. The long one (PRE_FX) only when a weakened enemy is executed; launch and hit sounds are fine.
- Later: D-pad left/right switches between the cane setup and Mirage Edge + cane (Vergil's animations mirrored,
  V's cane arm for the Yamato-side actions). D-pad is unused by V.

### Findings so far
- Spawning: `app.ShellManager.createShell(prefab, pos, [rot,] owner(GameModel), level, id, delay)` or
  `createShell(ShellCreateParameter{ShellPrefab, Position, Rotation, Owner, Level, Id, Delay})`, instance method.
- Royal Fork: `PlayerV.actionRoyalFork` = setCommandAction + lock-on target list + `createAfterImage`.
  Probe run (K: plain cane hit; weaken with familiars → cane hit → Checkmate; again → finish with Royal Fork):
  - `Prefab/Character/Player/Shell/shl0200_afterimage.pfb` (afterimage), then **9 × `shl0200_flash.pfb`**
    at once — the likely spectral-cane shell — then a second afterimage.
  - Plain cane hits: dmg 70, `checkNoDieAttack` = true (can't kill). Checkmate kill: dmg 1000, noDie = false.
    Royal Fork: flash hit dmg 150, noDie = true; then a 0-damage hit with noDie = false that kills.
    DamageInfo.Flag was 0x30001 on all of them; the attack data printed only as `app.AttackUserData`.
  - So "can finish" is not about V owning the hit: the killing hits are the takedown/Checkmate ones.
- Kill rule entry points: `app.HitController.checkNoDieAttack(DamageInfo) → bool` (instance; DamageInfo via
  HitInfo: `get_AttackOwnerObject`, `get_AttackUserData`), `setDying`, `DamageInfo.Flags.NoDieFromServant`,
  `AttackUserData.AttackFlagEnum.NoDie / DyingEnable`, `HitController.TempStatus.EnableVCheckMate`.
- Vergil's controllers (`app.PlayerVergilPL.SpiralSwordsController`, `StormSwordsController`, …) are nested in
  his player class; plan is to rebuild the patterns in Lua around `shl0200_flash.pfb`, copying Vergil's
  numbers (counts, timings, speeds, damage) from his parameter user files (`app.player.VergilPLParameter…
  SummonedSwordParameter`), extracted with pakx.

### Kill rule, read from the exe and confirmed in game (probe v0.0.2)
- `HitController.checkNoDieAttack` (0x1423842c0) returns true when the AttackUserData has `AttackFlag.NoDie` (bit 0),
  or the attacking HitController has `isAttackNoDie` (familiars; their hits also get `NoDieFromServant`), or the data
  has `EnableHitCatchOthers` (bit 43) and the target was caught. `calcDamageValue` turns it into `DamageInfo.Flag`
  bit 6 (NoDie). `DamageInfo.Flag` is a bit mask: 1 << `DamageInfo.Flags`.
- So V's own attacks can't kill because their attack data says NoDie, and the finishing hits can because theirs
  doesn't. V's identity, `EnableVCheckMate` and the takedown state play no part in that check;
  `EnableVCheckMate` / `isStateDying` decide whether a catch becomes a Checkmate (`PlayerV.isCheckmate`).
- An enemy enters Dying (`updateRegionDamage` → `setDying`) when a NoDie hit leaves it at the floor and the attack data
  has `DyingEnable` (bit 26) or the attacker is a familiar.
- Plan for the canes: keep the flash shell's attack data as it is and answer `checkNoDieAttack` with false for hits
  whose attacking HitController belongs to a shell we spawned. Royal Fork and V's cane stay vanilla.
- Royal Fork = FSM action `app.fsm2.player.pl0200.FlashFinish`; numbers in `PlayerV.CharacteristicParameter.Skill.Flash`
  (`FlashInfo`: Shell prefab, DTCost, LockOnRange, MaxDummyNum…). One real flash + dummies; `finish()` sends the
  shells on with `Shell.setAction` if the target is Dying.
- `shl0200_flash.pfb` has **no mesh**: the cane is an effect (`epv_shl0200_000`). FSM nodes: Wait, Dummy, Move, Attack,
  Stab, Finish, Release, Delete. `shl0200_airtrick.pfb` does carry the cane mesh (`wp02_000`, with an AlphaValue) —
  the fallback if the effect can't be steered.
- Vergil's shell: `shl08_000_summonedsword.pfb`, class `app.player.SummonedSwordPLShell`, FSM variables IsSpiral / IsStorm /
  IsBlistering / IsHeavyRain / IsFire / Speed* / Frame*.

### Probe v0.0.2 run (2026-12-18)
| Hit | Attack id | AttackFlag | noDie |
|---|---|---|---|
| plain cane | V_Finish_Check (1315) | NoDie, Catch, CaughtNoReaction | yes |
| Checkmate kill | V_Finish_PullOut (1317), 1000 | OneHitDie, NoGuard, … | **no** |
| Royal Fork, flash shell | V_Finish_Stab (1316), 150 | NoDie, Catch, DyingEnable | yes |
| Royal Fork, kill (same flash shell, second collider) | V_Finish_PullOut (1317), 0 | OneHitDie | **no** |
| familiars | Shadow_* / Griffon_* | none, but `isAttackNoDie` on their HitController | yes |
- The Royal Fork kill comes from the flash shell itself, in its Finish node (not from an afterimage).
- A weakened enemy sits at hp 1, dying, with `EnableVCheckMate`. V's hits do real damage before that (70 → 52 hp here).
- Flash shell (class `app.Shell`, no subclass) timeline in Royal Fork: created → Wait → **Hit** branch (a shell with a
  target) or **Dummy** branch (no target: flies straight, sticks in the ground). 0.9 s in, the game calls `Shell.setAction`.

### How Royal Fork uses the shell (exe + FSM, after probe v0.0.3)
- `PlayerV.createShell` (0x142406d30) takes every enemy within `LockOnRange` (15) and spawns one flash shell per enemy at
  target − direction × `TargetDistance`, with `shell.lockonTarget.target` = that enemy's `LockOnTargetWork`. Then it fills up to
  `MaxDummyNum` (10) with shells that have no target. (K's point: they are leftovers, not a different kind of cane.)
- The branch is the FSM's `LostTargetCondition`: no valid `lockonTarget` → Dummy. Setting the "Hit" variable does nothing.
- `FlashFinish.finish`: no target → `DummyEnd`; target Dying → `Finish` (OneHitDie collider); other characters → `Release`;
  targets that aren't characters → `Attack`.
- Colliders (all `IsLockonTargetOnly`): 0 Stab (150, NoDie + Catch + DyingEnable), 1 Finish, 2 Finish for V mode, 3 Release,
  **4th in file order, Attack: id 1318, 150 damage, 100 reaction, no flags** → a plain hit that can kill, no grab. Best fit for the canes.
  Its request set **ID is 3**: IDs and file order differ (file order 0–4 = IDs 0, 1, 4, 2, 3), and `colIndexList` /
  `registRequestCollider` take the ID.
  ID 0 uses a capsule along the cane (radius 0.15); all others a sphere of radius 1 m, 0.5 m ahead of the shell.
- Flight is `MoveStraight` 1 m/frame for 60 frames. **The FSM draws nothing in flight**: the effect starts on Stab (container 0,
  element 0) or on an end / attack node (element 1). Both efx carry the cane mesh (`mesh_03_pl0200_000_00`, `wp02_000.mdf2`).
  Request it by hand: `ObjectEffectManager.requestEffectFromFsm(0, element, -1)` on the shell's GameObject.
- Air Trick shell: real cane mesh (`wp02_000.mesh` + AlphaValue), MoveStraight 2.25 m/frame; the fallback for the visual.

### Probe v0.0.3 run
- D-pad and menu buttons both spawned shells (K saw nothing: invisible in flight, and no target so no hit). F7 is just dead.

### Probe v0.0.4 run (2026-12-18)
- A cane flies, hits and damages (150 nominal, ~112 on a basic enemy) with the shell's `Attack` node, and kills outright.
- Effect element 0 = Royal Fork's whole stab (cane, then puncture after ~3–5 frames), element 1 = the cane being pulled out.

### Probe v0.0.5 run (2026-12-18)
- Finish on a weakened enemy works (Royal Fork's own steps). The cane alone looks right and points forward.
- No damage, and the puncture short of the enemy: `FlashInfo.TargetDistance` is **5.0**, not the cane's gap to the enemy, and the
  script held the shell there, out of its collider's reach.
- K wants: puncture at the point of contact, Royal Fork's sounds, and a persistent glow so the canes read like Vergil's swords
  (ideally Royal Fork's hover effect).

### Effects and sounds
- Royal Fork's hovering canes are V's effect container 0, element 20 ("canes placed around V", 16 copies):
  `efd_03_pl0200_400_00.efx`. Layers: cane model 0 (20 frames), particle swirl (GPU1), flashes, smoke, glow, launch trail, glass.
- The stab is the shell's element 0, `efd_03_shl0200_000_00.efx` (22 layers); element 1 is the cane being pulled out.
- Vergil's persistent sword effect: `EFD_weapon/EFD_wp08_000/efd_wp08_000_000_01.efx` (vanilla, sword along +Z from 0).
- `build/build_cane_efx.py` builds ours in place: `ubw_cane_body` (hovering cane, held, steady swirl, where Vergil's sword mesh sits) and
  `ubw_cane_cut` (the puncture without a cane).
- Most layers of Vergil's aura, the spinning sword trail among them, are parented to the bone `_000` of his sword mesh. On a shell
  without that mesh they stay where it was created. With Vergil's own shell (mesh hidden, not removed) they work.
- Mesh `mesh_03_pl0200_000_00`: handle at z 0, tip at z +1.017.
- Loaded from Lua: `sdk.create_resource("via.effect.EffectResource", path)` → holder → a copied `EPVStandardData.Element` with a
  new ID in the shell's own effect data → `requestEffectFromFsm(0, id, -1)`. No vanilla file is replaced.
- Sound trigger names are request ids: murmur3 (UTF-16, seed 0xFFFFFFFF) of the name. Royal Fork: `SND_MOT_PL0200_ALL_FINISH_PRE_FX`
  3528059392, `…_START` 3788301407, `…_LAUNCH` 641466944, `…_SHELL_LAUNCH` 2364553944, `…_SHELL_LAUNCH_AROUND` 3344017981,
  `SND_DF_PL0200_ALL_FINISH_SHELL_HIT` 2788081891, `…_SHELL_GNDHIT` 3649376939; all in `snd_pl0200_sfx.wel`.

### Weaken, then finish
- In flight the script calls `Shell.registRequestCollider(3)` every frame (what the FSM's `SetRequestCollider` does), so the cane
  hits whatever it touches, lock-on or not; `DamageInfo.Position` is the contact point. The enemy's `HitHistory` lets the same shell
  hit again once the attack data's `HitDisableTime` (15 frames) is over.
- While `damageProc` handles that hit, the attack data's flag is NoDie + DyingEnable (0x4000001). `DyingEnable` is what lets a
  non-familiar hit put an enemy into the Dying state.
- Dying target: a second flash shell with the enemy's `LockOnTargetWork` as `lockonTarget` (its FSM then stabs by itself),
  `setAction("Finish")` after 0.9 s: the same steps as Royal Fork.

### Probe v0.0.6 run (2026-12-18)
- Contact, puncture and look are right. A shell can be kept alive past its 60 frames with `setAction("Move")` (3 s seen).
- No damage to healthy enemies: the script registered set ID 4 (a finish set with 0 damage) instead of 3.

### Vergil's summoned swords (from `pl0800.scn`, `shl08_000_summonedsword.rcol`; levels 1 / 2 / 3)
| | Spiral | Storm | Blistering | Heavy Rain |
|---|---|---|---|---|
| swords | 4 / 6 / 8 | 4 / 6 / 8 | 2 / 3 / 4 per line | 6 / 12 / 24 |
| DT cost | 1000 | 1000 | 1000 | 1000 |
| hold to create | 0.6 s | 0.3 s | 0.3 s | – |
| damage | circling 7.5 / 8.5 / 8.15, fired 50 / 100 / 150 | 100 / 200 / 300 | 50 / 58.3 / 62.5 | 40 / 55 / 65 |
| sword size | 0.7 | 0.7 | 0.75 | 0.7 |
- Damage matched by attack ID: Spiral 1469 (fired swords share 1475), Storm 1472, Blistering 1475, Heavy Rain 1478.
- Spiral: radius 1.0 m, 1.2 m up, 360°/s, circle tilted 2.5° (tilt axis turns 180°/s), 30 s, starts hitting after 1 s, each sword lasts
  7 hits. Hold again for 1.2 s and release: after 0.2 s they fly outwards (200 m/s).
- Storm: radius 1.5 m, 540°/s for 0.5 s, 0.15 s to stop, 0.1 s before firing.
- Blistering: 0.2 m between swords, waits up to 4 s, 0.05 s between shots. Heavy Rain: 5 m up, 0.5 s wait, 0.02 s between swords,
  radius 1 / 3 / 5 m, 5° slope.
- DT: `Player.addDevilTriggerGauge(-cost, 1, false)`, the call Vergil's controller makes. Button held: `PadInput.buttonOnFlags`.

### Probe v0.1.0 run (2026-12-18)
- Hold B works. V's cane attack at the start of the press only gets in the way when he is moving.
- The hand-made ring is not what K wants (see the spec above). Circling hits did 112 instead of ~6: `DamageInfo.Damage` is filled when the
  hit is made, so changing `AttackUserData.DamageValue` inside `damageProc` is too late. Scale `DamageInfo.Damage` there instead;
  `AttackFlag` is still read later, so that override works.

### Vergil's sword shell under V (probe v0.2.0)
- `shl08_000_summonedsword.pfb` is self-contained: aura and trail (automatic effect), hit and shatter effects, colliders, and a sound
  container with the weapon's event list (`snd_wp08_000_bst.wel`), which has the controller's sounds too: summon 0x5ead205f,
  fire charge complete 0x2f059875, fire 0x789f88d, over 0x1e37e31. Loaded with a `via.Prefab` set to standby.
- It needs Vergil in one place: `SummonSwordsRangeCondition.awake` reads his parameters and throws without him, which would leave a
  range of 0. The script skips `awake` / `evaluate` while V is the player and checks the 32 m itself. `setup()` and `fire()` also
  read his parameters, so the script sets their variables directly. Sticking and Air Trick are only for his plain swords.
- State machine (variables by `SummonedSwordPLShell.VariableHash`, set through `VariableHubAccessor` on `cachedFSM2.findUserVariable(0)`):
  Spiral (cuts) → `IsSpiralRotate` false → SpiralAttack (no collider) → `IsPrepareFire` → Back (5 m/s for 0.1 s) → Forward (200 m/s)
  → hit, terrain or range → shatter, delete. `IsCancel` (what `finish(true)` sets) deletes it.
- Controller (`SpiralSwordsController.doUpdate`): hold 0.6 s creates; after letting go, hold 1.2 s → `IsSpiralRotate` false + sound, and
  the angle stops advancing; 0.2 s after letting go all swords fire in the same frame, each along its own direction. The ring keeps
  following the player until then. Worn-out swords (7 hits) and the end after 30 s use `finish(true)`.
- Look: sword mesh not drawn, `ubw_cane_body` on the shell at its own scale, and V's real cane mesh (`wp02_000`) as a child that is only
  drawn into shadows.

### Probe v0.2.0 run (2026-12-18)
- Vergil's shell runs under V: canes, hidden sword, trail, cutting effect, sounds, size and shadow are right. K will want Vergil's
  colours in all of these changed to V's purple / pink aura later.
- Canes stopped but never flew: the script set `IsFire`. With a pull-back time above 0, `SummonedSwordPLShell.fire` sets `IsPrepareFire`.
- "The ring does not weaken": it hits, for about 3 HP. The enemy's hit history lets only one sword of the whole ring cut every 16
  frames, so a full ring (7 canes × 7 hits) can take about 150 HP off a 1000 HP Hell Caina. That is Vergil's design at 50 %.
- Shadows turned on the pause screen: V's `deltaSec` keeps its last value there. The script now stops while `GameManager.IsPause`.

### B button (probe v0.2.1, K's design)
- V's cane attack comes when B is let go; a hold that brought out or stopped the canes suppresses it. Without enough DT the button stays
  his attack.
- Done at `PadInput.checkButton(button, flag)`, which `PadInput.update` calls once per action: for V's pad and the cane action (0x1000) that
  one call sees the button as up while it is held and as a 3-frame press after it is let go. Other actions and the raw pad are unchanged.
- Consequence: Royal Fork (rotate the stick + B) and lock-on + direction + B also come on release.

### Probe v0.2.1 run (2026-12-18)
- Spiral is done: firing, puncture, execution by fired canes only, B on release with every direction, all confirmed by K.
- The pause menu still turned the shadows: `GameManager.IsPause` is not the pause state. `GameManager.get_isPause()` (`CurrentPause` ≠ 0)
  is; `PauseManager` then switches off the objects' `UpdateSelf`. The script checks both.

### Storm (probe v0.3.0)
- Input: lock-on + stick away from the enemy + hold B 0.3 s (Vergil's time). "Away" = within 45° of straight back, from the stick, the
  camera and the enemy's direction. `Player.commandType` is no use here: it read 0
  every time a formation came out (v0.3.1 log).
- Vergil's steps (`StormSwordsController.doUpdate` / `lateUpdate`): circle around the lock-on point, radius 1.5 m, 540°/s, pointing in
  (target − sword); 0.5 s turning, 0.15 s braking (the tilt goes with it), then still for as long as the button is held; 0.1 s after
  letting go all fire. If the target is no longer valid by then, they are dropped.
- Shell: `IsStorm`, `swordType` 2, `homingType` 6 with `FirstLockOnObject`. Sounds: summon 0x615eb4ce at the enemy, fire 0x212a617f.
- Storm's attack data lets an enemy be hit again only after 60 frames, so one volley is one damaging hit, as with Vergil.
- A ring that is out stays out.

### Probe v0.3.1 run (2026-12-18)
- K: the pause is fixed, Storm works and executes. Log: level 2 attack data active, Vergil's 200 a hit, no script errors.

### Blistering and Heavy Rain (probe v0.4.0)
- Input, decided once when B has been held 0.3 s, by the stick then (or, if it is back in the middle, as it was at the press): towards the
  enemy = Blistering; towards, with "away" at most 0.5 s before the press or any time after it = Heavy Rain. Away still gives Storm, also
  later than 0.3 s. A shorter press is V's own attack, on release.
- Counts are Vergil's level 2, not the 7 of Spiral and Storm: 2 × 3 for Blistering, 12 for Heavy Rain. Both have a slider in the probe's menu.
- `BlisteringSwordsController`: lines from (±0.5, 2.1, 0) towards (±0.75, 1.25, 0.25) (`pl0800_summonedswordcommon.user`), 0.2 m apart, in
  V's axes turned towards the enemy; they follow him and aim at the lock-on point, else at the last enemy, else straight ahead. After letting
  go: left, right, left, … every 0.05 s, the first at once, or after 0.5 s if B was held 0.5 s or less.
  Shell: `IsBlistering`, `IsPenetrate`, `swordType` 1, `homingType` 2 (UntilForward, uses the owner's lock-on). Sounds 0xc3b874c6 at V, 0x4381f5c1.
- `HeavyRainSwordsController`: around the lock-on point within 3 m (at least 0.3 m apart, five tries), 5 m up or less under a ceiling, pointing
  down with up to 5° of slope. They stay there; 0.5 s after letting go they fall, 0.02 s apart.
  Shell: `IsHeavyRain`, `IsPenetrate`, `swordType` 4, range 64 m, `FrameAfterStick` 300. Sounds 0xd9d16828, 0x2032f779, each at its cane.
  Ceiling: his `castRay` with `Filter.TerrainCheckEnemy`; its hit point is an out parameter, so the script bisects with the yes/no version.
- Both go through enemies (`IsPenetrate`), so a cane that executes one is not removed and can hit the next.
- `setupHeavyRain` reads Vergil and must not be called; `setupBlistering` only sets the two variables.

### Probe v0.4.0 run (2026-12-18)
- K: both formations confirmed (input, follow, timing, sticking, execution, V's own tap attack, cane counts 6 and 12). Missing: rumble.
- 30 exceptions in `finish`, all when the scene was already gone (restart from the pause menu). Harmless; the script now checks first.

### Colour and rumble (probe v0.5.0)
- Vergil's effect chain: shell prefab → `epv_shl03_000_summonedsword_pl` → auto (aura, trail, light), CharacterHit and prg (shatter, sparks)
  prefabs → 7 `.efx`. The textures are greyscale (`*_ALPG`), so all the colour is in the `.efx`.
- `build/build_sword_colours.py` writes copies of the whole chain with every blue turned to violet (262°), purple (282°) or pink (308°), in
  place, with paths of the same length; Vergil's own files are not replaced. Whites, greys, the orange sparks and `efd_03_plcom_001_00`
  (orange only) stay. The script picks the shell prefab: `ubw_cane1/2/3_summonedsword.pfb`, or Vergil's own for blue.
- V's own palette for comparison: cane glow 4212ff, light b178ff, trail 31165f, flash 513fca, accent 9b1ea6.
- Rumble: `PlayerVergilPL.RequestPadShake(PadShakeIndex)` once per fired sword = entry 0 (Spiral, Storm) or 3 (Blistering, Heavy Rain) of
  `PlayerCommonParameter.PadShakePreset.PadShakeDataList`, then `PadShake.requestShake()`. V has the same list.

### In the mod (v0.3.0-alpha)
- K's run of probe v0.5.0: violet, nothing blue left, rumble felt. Violet is the default; the menu stays, as K wanted, with the other colours
  and a free RGB colour. The probe, its logging and the D-pad test buttons are gone. Settings are saved with the mod's (`canes`).
- Custom colour: a fourth set of files with every colour turned grey, multiplied in game by the root colour of the effect
  (`CreatedEffectContainer.setRootColor`, `via.effect.EffectPlayer.Color`). A root colour also multiplies whites and the sparks, so
  those turn to the chosen colour too, which is why violet is a file of its own and not a tint. `efd_03_plcom_001_00` / `002_01`
  (sparks on armour and stone) keep their own file and are not tinted. The colour is set in a hook on the container's constructor, for
  containers whose object is one of our shells, except the two effects we start ourselves (V's cane, puncture).

### v0.3.0-alpha run (2026-12-18) and v0.3.1-alpha
- K: canes fine in violet; custom colours came out white; twice V opened the book and did not speak; no DT for reading.
- **White:** the grey files showed untinted, and the log has no tint line, so the script turned every effect down before the tint. Likely cause:
  it looked for our folder in `EffectPlayer.ResourcePath`, a property of its own (+0x140), not the path of the resource. Now: the
  resource holder's path, in lower case, and the colour set on the effect players at once besides the root colour. K's last saved colour was white itself.
- **Silent book (cause found in the code, not yet confirmed in game):** `VBookAction` sits on the DTRecovery node (motfsm
  `pl0200_override`), so its `end` comes once, when V leaves the book. The script kept the reading if that happened in the loop (jump, hit, attack), a
  leftover of v0.1.0. The next book took the old reading; with Angel or a poem's last stanza already spoken there was nothing left to say. Now `end` always
  ends it. Also new: a line still running from the old reading is stopped when the book opens again; our clock stands still in the pause menu;
  and a line that V's voice request was refused for is asked for again (`WwiseManager.getTriggerIdByRequestId` +
  `WwiseDriver.getPlayingIdfromRequestId` tell whether it started). That last check only acts once it has found a line.
- **DT for reading is vanilla:** `PlayerDevilTriggerRecoveryAction` on the same node adds `DevilTriggerRecoveryTrack.AddValue` (2 to 6, growing over
  a page) only if `isBattle` and a living enemy is within 20 m (EnemyCheck 6). K's option **"DT Rhyme Downtime"**, default off: `checkAddCondition`
  answers yes outside battle while the book is open and the gauge is under 3000.
- `python3 tools/test_book.py <built script>` runs the book's script against a stand-in game (needs lupa).
- Temporary logging: `[UBW] …` (book opened / closed, line started or not) and `[UBW canes] effect … / colour …` (first 40).

### v0.3.1-alpha run (2026-12-18)
- K: custom colours work, no more silent V (also after jump cancels), DT Rhyme Downtime fills to three bars, vanilla DT near enemies fine.
- K's two wishes, in v0.4.0: Angel when DT is under one bar (gauge < 1000), and a stanza only counts as read once its line has played to the end
  (the page need not turn). A line the game cut off before its end is asked for once more. `tools/test_book.py` covers these.

## Item 4 — Cane combo (groundwork for Mirage Edge), confirmed by K in v0.4.0-alpha, balanced in v0.4.3-alpha
K's idea: V's cane tap becomes the first two hits of Yamato Combo A (they use the scabbard), mirrored; with less than three bars of DT the cane still bounces off
(first version: only with none; K found that too easy).
- **Skeletons:** V and Vergil share joint names, hierarchy and axes, and left and right are exact mirror images. Mirroring a motion = swap `L_`/`R_`,
  negate x of translations, negate y and z of rotations. Only the hip's height differs (V's legs are 0.971 of Vergil's). The engine has a mirror switch
  (`TreeLayer.MirrorSymmetry`, `Fsm2ActionPlayMotion.Mirror`), unused in both state machines and untested. We bake instead, because
  Vergil's sequence tracks name his colliders and sounds. The baked cane points 8 degrees off the mirrored scabbard; hands land within 8 cm.
- **Tools:** `tools/mot.py` reads motlist.85 / mot.65: joints, key tracks, sampling, forward kinematics, sequence tracks
  (`python3 tools/mot.py <motlist> <id …>`). `build/build_motions.py` writes our motion list and bank (bank 190, motions 1 and 2): V's cane
  attack (bank 20, motion 5000) with the joints' keys replaced and Vergil's timing in the sequence tracks. Start and end blend with V's battle idle.
- **Timing (frames):** hit 1 strikes 10-14, next attack from 15, all cancels from 43; hit 2 strikes 7-11. Vergil's 25 and 52
  after it let the two hits chain without end, so hit 2 has the downtime of V's own attack
  when it meets nothing (motion 5000: strike at 15; attack 40, the rest 50 frames after it): attack 47, the rest 57;
  the jump keeps Vergil's 25 (K: DMC jump-cancels liberally). K wants this one, not
  the bounce's (60, v0.4.1). Hit 2 carries V 1.9 m forward, hit 1 0.4 m.
- **Hits:** V's own request sets 80, 81, 85 (his powered-up taunt, `BP挑発`) have the same three spheres on `R_WeaponHand` as Vergil's 30 / 32 on
  `L_WeaponHand`. The script writes Vergil's numbers (40 / 50 damage, reaction 50, blunt; half of his DT) into their `AttackUserData` for the swing and puts the old ones back.
  AttackFlag NoDie | DyingEnable: weakens, never kills.
- **V's cane attack in his state machine:** `Checkmate > FinishAttack > Ground > Swing` (motion 5000) → `Success` if sets 50-58 (flag Catch) caught a weakened
  enemy (frame 18), → `Repelled` (5020) if they hit a healthy one (frame 13). Our motions don't have those sets, so there is neither bounce nor finish.
- **Script (`src/cane_combo.lua`):** before UpdateMotion it looks at layer 0; when the game has started 20/5000 it changes to 190/1, or 190/2 if the attack came
  out of 190/1. It leaves V's own attack alone under 3000 DT (bounce) and with a weakened enemy within 4 m in front (finish). In the air nothing changes yet.
  The bank goes into a dynamic bank slot behind slot 0, which the game uses for shared throws. `python3 tools/test_combo.py src/cane_combo.lua` tests the logic.
- v0.4.0 run: K likes the look and the blend; flinch, bounce, finish, summoned canes, cancelled stanzas and Angel all work. Log: every hit landed with 40 / 50,
  no errors. Logging removed.

### Next steps
1. K confirmed v0.4.2's bars and attack delay; v0.4.3 gives the jump back. Open: a trail on the swing, the air tap. Hit 1 can still be walked out of at
   frame 43 (V's own attack: 65) and started again.
2. Mirage Edge: `docs/MIRAGE_EDGE.md` has the settled design and how it works. v0.5.1-alpha (blade, switching, Combo A) waits for K's second run; read its log, then Helm Breaker.
   Extracted natives it needs besides the above: `pl0800_forceedge.motlist.85`, `pl0800.rcol.10`, `wp08_001_forceedge.pfb.16` with its effect prefabs and `.efx`, `efd_03_pl0800_004_10`, `_20` and `_102.efx`.
