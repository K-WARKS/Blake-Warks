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
- Installed now: Fluffy mod "Blake-Warks TEST G" (bank + wel), `reframework/autorun/unlimited_blake_works.lua`
  v0.2.0-alpha, and the temporary `reframework/autorun/ubw_combat_probe.lua` v0.0.1-probe.

## Open item 1 — compress the stanzas (Vorbis)
- K's 32 stanzas are levelled 48 kHz mono WAVs in `<scratch>/Unlimited Blake Works/wwise_input/ubw_auguries_NN.wav`.
- K's Wwise 2017 project is `<scratch>/Unlimited Blake Works/UBW/`. Its first conversion came out as PCM (the
  project's default conversion was never changed). Claude set `UBW.wproj`'s DefaultConversion to the factory
  **Vorbis Quality High** `{53A9DE0F-3F4F-4B59-8614-3F9E3C7358FC}` (backup: `UBW.wproj.before_vorbis`).
  K reconverts (select the 32 sounds → right-click → Convert… → Windows).
- Output: `UBW/.cache/Windows/SFX/ubw_auguries_NN_<hash>.wem`. Check: `fmt ` tag 0xFFFF, size 0x42 like V's
  lines, 48 kHz mono, ~80–100 kbps (V's lines average 93). Too far off → another factory preset
  (Vorbis Quality Medium / Auto Detect High) or a custom quality in the ShareSet.
- Build: `python3 build/build_mod.py <vanilla bank> <vanilla wel> <stanza mp3 dir> <out> <wem dir>`; it uses the
  newest Vorbis WEM per stanza and refuses non-Vorbis ones. Validate as in STATUS (all requests resolve,
  vanilla untouched, every stanza decodes with pyvgmstream: preload libogg/libvorbis/libvorbisfile with
  RTLD_GLOBAL). Package a Fluffy zip (bank + wel), split if > 25 MB.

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

### Next steps
1. Probe v0.0.2: identify each attack's data (resource path / AttackId of the AttackUserData), the flash shell's
   own attack data, and what makes the Royal Fork / Checkmate hits noDie = false (EnableVCheckMate? the takedown
   state?). Then decide how the canes finish (their own attack data with DyingEnable, or hand off to V's takedown).
2. Spawn one `shl0200_flash.pfb` from Lua next to V on a key press; check it hits and damages.
3. Read Vergil's summoned-sword parameters; build Spiral first; then the other three; then inputs + DT cost.
4. Remove the combat probe when it has done its job.
