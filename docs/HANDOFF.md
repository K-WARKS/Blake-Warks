# Handoff — Unlimited Blake Works (repo K-WARKS/Blake-Warks)

_Written 2026-12-18 at the end of the first chat. Read this, then `docs/STATUS.md` (full history)._

## What UBW is
A full V overhaul for DMC5 (Steam, current), by K. Part 1, **the book**, is done and tested: a tap on DT Recovery
reads; holding keeps V reading, page after page; per-poem bookmarks; Auguries of Innocence in full (33 stanzas:
V's own opening take + K's recordings); "The Angel that presided o'er my birth" when the DT gauge is empty;
lock-on + forward / back are slots for later poems (back = placeholder "The hours of folly…").
Part 2, **combat**: summoned canes first, then Mirage Edge as a second weapon. Not started beyond research.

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
- Installed now: Fluffy mod "Blake-Warks TEST G" (bank + wel; TEST H is to replace it),
  `reframework/autorun/unlimited_blake_works.lua` v0.2.0-alpha, and the temporary
  `reframework/autorun/ubw_combat_probe.lua` v0.0.2-probe.

## Open item 1 — compress the stanzas (Vorbis): built, waiting for K's listening test
- K reconverted with Vorbis Quality High: 32 WEMs, same format as V's lines (tag 0xFFFF, `fmt ` 0x42, 48 kHz mono).
  72–78 kbps, below V's 84–101 on lines over 6 s: re-encoding V's own takes with libvorbis matches them at
  about q6, K's at between q4 and q5. Against the source WAVs the stanzas keep their exact length, lose ~0.1 dB of
  level and stay within 0.5 dB in every band up to 16 kHz (the recordings are MP3s with nothing above that).
- Bank: 6.9 MB (38 MB as PCM, vanilla 3.5 MB). `tools/validate.py` passes; the poem table, and so the script, is
  unchanged from v0.2.0-alpha. Test zip: `<scratch>/Blake-Warks tests/UBW_TEST_H.zip` (replaces TEST G).
- If K hears a difference: a custom Vorbis conversion with QualityFactor 6 in the Wwise project, then reconvert.
- Rebuild: `python3 build/build_mod.py <vanilla bank> <vanilla wel> <stanza mp3 dir> <out> <wem dir>`, then
  `python3 tools/validate.py <vanilla bank> <vanilla wel> <built bank> <built wel> [wav dir]`.

## Open item 2 — summoned canes (K's spec)
- Vergil's summoned-sword patterns, with V's spectral cane as the projectile, on inputs nothing else uses:
  - Hold B → Spiral Canes
  - lock-on + back + hold B → Storm Canes
  - lock-on + forward + hold B → Blistering Canes (a *tap* stays V's lock-on + forward + B move)
  - lock-on + back→forward + hold B → Heavy Rain Canes
  - no plain-press summoned sword (B press is V's cane attack, which starts a takedown on weakened enemies);
    rotate stick + B is also taken.
- Vergil's DT cost, 75 % of Vergil's damage, and the canes can finish enemies the way Royal Fork does.
- Later: D-pad left/right switches between the cane setup and Mirage Edge + cane (Vergil's animations mirrored,
  V's cane arm for the Yamato-side actions). D-pad is unused by V.

### Findings so far
- Spawning: `app.ShellManager.createShell(prefab, pos, [rot,] owner(GameModel), level, id, delay)` or
  `createShell(ShellCreateParameter{ShellPrefab, Position, Rotation, Owner, Level, Id, Delay})`, instance method.
- Royal Fork: `PlayerV.actionRoyalFork` = setCommandAction + lock-on target list + `createAfterImage`.
  Probe run (K: plain cane hit; weaken with familiars → cane hit → Checkmate; again → finish with Royal Fork):
  - `Prefab/Character/Player/Shell/shl0200_afterimage.pfb` (afterimage), then **9 × `shl0200_flash.pfb`**
    at once — the likely spectral-cane shell — then a second afterimage that lands the kill.
  - Plain cane hits: dmg 70, `checkNoDieAttack` = true (can't kill). Checkmate kill: dmg 1000, noDie = false.
    Royal Fork: flash hit dmg 150, noDie = true; then a 0-damage afterimage hit with noDie = false that kills.
    DamageInfo.Flag was 0x30001 on all of them; the attack data printed only as `app.AttackUserData`.
  - So "can finish" is not about V owning the hit: the killing hits are the takedown/Checkmate ones.
- Kill rule entry points: `app.HitController.checkNoDieAttack(DamageInfo) → bool` (instance; DamageInfo via
  HitInfo: `get_AttackOwnerObject`, `get_AttackUserData`), `setDying`, `DamageInfo.Flags.NoDieFromServant`,
  `AttackUserData.AttackFlagEnum.NoDie / DyingEnable`, `HitController.TempStatus.EnableVCheckMate`.
- Vergil's controllers (`app.PlayerVergilPL.SpiralSwordsController`, `StormSwordsController`, …) are nested in
  his player class; plan is to rebuild the patterns in Lua around `shl0200_flash.pfb`, copying Vergil's
  numbers (counts, timings, speeds, damage) from his parameter user files (`app.player.VergilPLParameter…
  SummonedSwordParameter`), extracted with pakx.

### Kill rule, read from the exe (probe v0.0.2 is to confirm it in game)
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

### Next steps
1. K's run of probe v0.0.2: plain cane hit, weaken → Checkmate, weaken → Royal Fork; then F7 (one flash shell from
   Lua), without and with lock-on. Read the `[UBWP]` lines: hit lines (kill-rule inputs, verdict, hp after), shell
   node timeline.
2. From the F7 run: does the shell show, move, hit and damage on its own, or does it need `setAction` / velocity?
3. Read Vergil's summoned-sword parameters; build Spiral first; then the other three; then inputs + DT cost.
4. Remove the combat probe when it has done its job.
