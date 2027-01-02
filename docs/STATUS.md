# Status — Unlimited Blake Works (repo: Blake-Warks)

_Last updated: 2026-12-18_

## Goal
More Blake lines for V's book taunt, played in sequence. Prove the method with K's six test clips
(Auguries of Innocence, lines 1–24, MP3) before filling in the rest.

## Findings
- **V is `pl0200`**, not `pl0300` (that is Vergil; playable Vergil is `pl0800`).
- V's voice bank: `natives/x64/sound/wwise/pl0200_v.bnk.2.x64.en` (+ `.ja`), Wwise bank version 125
  (Wwise 2017.1). All voice is **embedded** (DIDX/DATA), Vorbis (`0x00040001`), 48 kHz mono.
  No streamed `.pck` for V's voice exists (guessed names all miss); the only V `.pck` is `pl0200_provoke_bgm`.
- HIRC: 102 events, 99 random/sequence containers, 279 sounds. **Every container is Random**
  (mode 0, flags `0x12` = reset playlist each play + global scope).
- `snd_pl0200_v.wel.11` maps 104 game request ids to Wwise event ids (62-byte entries from `0x204`:
  request u32, event u32, bank hash u32, …). Dump: `research/snd_pl0200_v_wel.txt`.
- Candidate reading events (multi-take, 4–8 s clips): 1806248676, 2537735353, 3785754320, 3999034040.
  Unconfirmed until the in-game probe.
- Game side: `app.fsm2.player.pl0200.VBookAction` (phases Start/Page1/Page2/End/Destroy),
  `VPowerUpProvokeAction`, `app.PlayerV.triggerVoice(uint|string)`, and the
  `via.wwise.WwiseContainer.trigger*` overloads.

## In-game probe v0.1 (2026-12-17)
- The book taunt is `VBookAction`: Start(0) → Page1(1) → Page2(2, only while held) → End(3) → end.
  Page1 lasts ~9.2 s, Page2 ~12.2 s. Releasing early goes Page1 → End. Two pages is the hard limit.
- Phase changes come from `trgTrack` (`app.TriggerTrack`, field +0x20) on V's motion, not from code:
  `update` (0x14052a410) switches on that value and sets the book's own motion (Open / Loop /
  Close_Page1 / Close_Page2). `update` makes no sound calls.
- No `via.wwise.WwiseContainer.trigger*` call fired during the book: the voice comes from a motion
  sound track inside native code. Probe v0.2 hooks `via.wwise.WwiseManager.postEvent` / `setPlayingId`
  (static, first param = `args[2]`) to catch it there.

## Probe v0.4 (2026-12-17)
- V's layer-0 motion during the whole book is a 100-frame reading loop (bank 20, motion 0); the closing
  motions are bank 100 (4010 / 4020 / 4050). Pages are **not** motion keys.
- The pages are a timeline in V's action FSM: `TriggerTrack.nextFrame` = 550 in Page1 (9.17 s at
  60 fps = measured) and 250 in End (4.1 s). Looping pages = re-entering the Page2 FSM node.
- Probe v0.4 watched the wrong button: the book is **not** the taunt (Provoke, Select). It is V's
  **DT Recovery** action (`PadInput.DTRecovery`, `app.PlayerV.Actions.DTRecovery` = 18; LB in K's binds).
- Hold delay: `PlayerV.CharacteristicParameter` (`app.GilverParameter`) → `Skill.DTRecovery`
  (`Pl0200DTRecoveryParameter`) → `ActivetionTime` (f32 +0x38), also `MoveThreshold` (+0x3c).
  Press tracking: `PlayerV.dtRecoveryPress` (`app.PressChecker`: timer +0x1c, maxTimer +0x20).
- FSM control: `via.behaviortree.BehaviorTree.getCurrentNodeName(tree_id)` / `setCurrentNode(name, tree_id, info)`.

## Probe v0.5 (2026-12-17)
- `ActivetionTime` = 30 (frames; `PressChecker.timer` counts frames, `maxTimer` = 30): a tap never opens the book.
- Lua can choose V's lines: `WwiseContainer.trigger(System.UInt32)` on V's container with a wel request id
  plays it (K heard "The hours of folly…"). `exists(req)` = true.
- The book is FSM tree 2: `DTRecovery.Start` → `DTRecovery.Loop` (Page1 and Page2) → `DTRecovery.End`;
  tree 0 keeps V's movement (he can walk and strafe while reading). Lock-on + forward/back does not
  stop the book.
- Probes retired; the mod script replaces them.

## Test D / v0.1.0-alpha results (2026-12-17)
- Tap opens the book and reads one stanza; Auguries bookmarks carry over and the book closes after the end.
- BUG: after the first reading V closes the book and opens it again with no input, reads another stanza,
  then behaves (also after lock-on + forward). Cause unknown → logged in v0.1.1.
- BUG: on Page2 the stanza starts before the page has turned and is cut off when it turns.
  Likely cause: the page marker still posts the vanilla book request 1165536672; even with an empty
  event it takes V's voice slot and cuts the script's stanza. v0.1.1 removes that wel entry.
  Phase 2 also starts before the page turn itself; the turn's timing comes from the book motion (logged).
- BUG: holding past Page2 does not keep reading: the book closes (then the re-open bug). Logged in v0.1.1.
- K: the book can already farm DT by restarting; holding to keep reading is fine, no cap wanted.
- K noticed the voice dropping at some camera angles (may be vanilla occlusion; unconfirmed).
- Possible later route that keeps the game's own timing: a switch container on the book event selected
  by a state the script sets (`WwiseManager.setStateWithSave(group, state)`, static, two uints).

## Test E / v0.1.1-alpha log (2026-12-17)
- Page 2 now reads in full: removing request 1165536672 from the wel fixed the cut-off.
- Re-open bug: with `ActivetionTime`/`maxTimer` = 1 the press timer stays at 1 after release (it is not
  reset on release), so when the book closes the FSM sees a full timer and opens it once more.
- `setCurrentNode("DTRecovery.Loop", 2, nil)` returns but the node stays `DTRecovery.End`: the jump does not take.
- Held through End: vanilla closes the book and re-opens it (Start again) while the button is held.
- `DTRecovery.Loop` = one 1280-frame sequence: Page1 at 0, Page2 at 550 (9.17 s), End at 1280 (21.3 s).
  The book's own Loop motion (BookMotion 1) is 1280 frames too; Close_Page1 = 349, Close_Page2 = 350.
  Next: find the matching V motion layer and rewind it (and the book) to 550 while held.

## v0.1.2 log (2026-12-17)
- Double reads fixed (K confirmed).
- `DTRecovery.Loop`'s 1280-frame sequence is **V's motion layer 2: bank 20, motion 902** (frame 0 at Loop
  entry, 550 at Page2, End at 1280). Layer 0 is the 100-frame reading loop, layer 1 is empty.

## v0.1.3 results (2026-12-17)
- Rewind works and looks fine; releasing mid-page finishes the page and closes (as wanted);
  bookmarks carry over between readings.
- BUG: after the last stanza while held the poem restarted (wrapped bookmark, see v0.1.4).
- BUG: one re-open: K pressed again mid-reading; the tap fill set a full timer.
- Stanzas start slightly before the page has turned (page key at 550 starts the turn).

## v0.1.4 results (2026-12-17)
- "Feels pretty perfect." Page-turn delay stays at the 1.5 s default.
- Rarely a stanza starts early / V still talks as the turn starts: stanzas run 10.2–11.4 s, the held page
  cycle was a fixed 12 s with 1.5 s of turn delay (10.5 s of room). Fixed by pacing in v0.1.5.
- Plan (K): finish all of Auguries of Innocence before another poem.

## v0.1.5 results (2026-12-17)
- No talking over page turns; slowing not visible. "Almost perfect."
- Very slight animation jump on the page loop; the page-turn sound plays a little before the book's turn;
  the wait between pages feels long (vanilla has it too). Every logged loop hit the 1260 cap (lines outlast
  the sequence) and landed at 461–525.
- Stanza files renamed to stanza numbers (2–6 = the old blocks, same bytes); 7–12 added.

## v0.1.6 results (2026-12-18)
- Sliders made no audible difference. The page-turn sound is not early: it plays **at the loop jump**
  and again at the real turn. Cause: a backward `set_Frame` plays the skipped range in reverse and fires
  its sequence events (page-turn sound at ~550). `SequenceUpdateMode` = Always 0 / PlayOnly 1 /
  DisableReverseEvent 2 / Disable 3.
- The slight animation jump on the loop is accepted (K).
- K finished Auguries: stanzas 2–33 (`auguries_of_innocence_<n>.mp3`). Transcripts follow the poem.

## v0.1.7 results (2026-12-18)
- "Auguries is basically perfect." (page-turn sound fix works.)
- K: Angel only when the DT gauge is empty (frees the lock-on slots); mod name "Unlimited Blake Works";
  compress the stanzas to vanilla's level (bank size itself is fine).
- Next for K after this: a separate V combat project (Mirage Edge + summoned canes) — not in this repo.

## Design (K, 2026-12-17, supersedes earlier notes)
- Auguries of Innocence opens with V's **own** "To see a World…" take; K's blocks continue the poem.
- Several poems, picked on the book press: neutral = Auguries; lock-on + forward / back = other poems.
  Per-poem bookmark saved to disk (accepted): releasing keeps the place, finishing a poem resets it and
  V closes the book. Neutral always reads Auguries, so other poems continue only when picked again.
- A tap starts the reading (vanilla needs a hold before anything happens). No cutting of animations.

## Test B+C — passed (2026-12-17)
Blocks 1–6 played in order, one per page, two per taunt, wrapping; releasing during Page1 resumes at the
next block. No overlap between pages even though blocks (10.2–11.4 s) outlast Page1 (~9.2 s). "Felt native."

## Design decision (K, 2026-12-17)
- One block per page (replaces the earlier "two blocks per page" idea).
- Keep turning pages past Page2 for as long as the taunt is held.
- Reading should start right away instead of after the long hold.

## Test A — passed (2026-12-17)
PCM WEM accepted by the game: block 1 replaced the "Angel" take, read correctly, level sat right next to
V's own "To see…" take (the alternation partner).

## Probe v0.3 + K's ears (2026-12-17)
- Both pages post the **same** event 3785754320 (random container 331261948: "The Angel that presided…"
  and "To see a World…"). Avoid-repeat 1 with global scope over two takes = strict alternation, which is
  exactly what K heard: Page1 "Angel", Page2 "To see", every time.
- `WwiseManager.setPlayingId` also never fires for it: the motion sound track posts below every
  managed method. Probes are retired (removed from the game and from this repo; history keeps them).

## PCM WEMs: no Wwise Authoring needed
Wwise plays 16-bit PCM natively, so new lines go in as PCM WEMs built here (`tools/pcmwem.py`:
RIFF/WAVE, `fmt ` 0x18, tag 0xFFFE, cbSize 6, valid bits 16, channel mask) with the sound object's
plugin id set to `0x00010001`. vgmstream reads them as "Audiokinetic Wwise RIFF, 16-bit PCM", and
the round trip is bit-exact. Cost: ~94 KB/s (48 kHz mono), fine for a few dozen blocks.
`tools/bankpatch.py` rebuilds DIDX/DATA (16-byte aligned, id order) and patches sound sizes, plugin ids
and container mode bytes in place.

## Transcription
- All 191 WEMs decode (pyvgmstream, needs libogg/libvorbis/libvorbisfile preloaded RTLD_GLOBAL).
- Rough ASR (pocketsphinx, bundled model; Hugging Face is blocked so no Whisper): `research/pl0200_v_asr_rough.tsv`.
- Blake found so far: `1053620301` "To see a World in a Grain of Sand…" (Auguries 1–4) and `438040676`
  "The Angel that presided o'er my birth…", both in event 3785754320 (random container 331261948,
  ~8 s each, fits Page1's ~9 s). `361804618` "The hours of folly are measur'd by the clock…" (event 2315136824).
  Unconfirmed: `261243401` (event 349665328), `992764981` (event 863493572), `431178592` (12.1 s, event 2677129174).

## Target behaviour (K, 2026-12-17)
Reading continues as long as the taunt button is held: at least two blocks (one test file = one block)
per page, then a page flip, repeating while unread blocks remain.

## Sequence plan
- If the taunt is **one event → one random container**: flip that container to Sequence/step in the
  bank (mode byte 0→1, flags `0x12`→`0x10`, same size, no rebuild).
- If the game picks among **several events**: a REFramework script replaces the pick with a counter.

## Blocked / needs K
- Repo access: Blake-Warks is private; the session credential reaches only the public K-WARKS repos.

## TEST H + probe v0.0.2 results (2026-12-18)
- **TEST H passed** ("Stanzas sounded good"): Auguries' 32 recorded stanzas as Wwise Vorbis (Quality High, 72–78 kbps);
  bank 6.9 MB instead of 38 MB, validated with `tools/validate.py`. Script unchanged. Item closed.
- **Kill rule confirmed**: V's attacks can't kill because their attack data carries `AttackFlag.NoDie`; the Checkmate and Royal
  Fork finishers have `OneHitDie` instead. Table and the flash shell's timeline in HANDOFF.
- F7 never reached the script (no log line). **Probe v0.0.3**: spawns the two kinds of flash shell from the D-pad.

## Probe v0.0.3 results (2026-12-18)
- Shells did spawn, but nothing was visible and nothing was hit: the shell draws no effect in flight, and it needs a
  `lockonTarget` to take its hitting branch. K was right that Royal Fork's extra canes are leftovers without a target.
- **Probe v0.0.4**: starts the cane effect itself, flies to the lock-on target, and uses the shell's plain `Attack` node. See HANDOFF.

## Probe v0.0.4 results (2026-12-18)
- First working cane: flies, hits, damages. But it kills healthy enemies outright, and Royal Fork's effect brings its puncture
  along in flight. K wants weaken-then-finish, and Royal Fork's cane on its own.
- **Probe v0.0.5**: cane-only effects built from Royal Fork's (`build/build_cane_efx.py`), summon → wait → fly, hits that weaken,
  and Royal Fork's own stab + finish on a weakened enemy. See HANDOFF.

## Probe v0.0.5 results (2026-12-18)
- Royal Fork's finish on a weakened enemy works. On a healthy one the cane stopped 5 m short (wrong reading of
  `TargetDistance`): no hit, no damage, puncture in the wrong place.
- **Probe v0.0.6**: the cane carries its hit collider in flight and reacts at the real contact point; looks based on Royal Fork's
  hover effect and on Vergil's sword aura, for K to choose from; Royal Fork's sounds. See HANDOFF.

## Probe v0.0.6 results (2026-12-18)
- K's pick: Royal Fork's hover + Vergil's aura. Contact and puncture are right, but hits did no damage (wrong collider ID) and the
  aura left a "shadow" where the cane was created (layers tied to a bone our shell lacks). The long sound is for executions only.
- K dropped the single cane: formations only, Spiral first.
- **Probe v0.1.0**: Spiral on hold B with Vergil's own numbers, at 75 % damage. Deployed, waiting for K's run. See HANDOFF.

## Probe v0.1.0 results (2026-12-18)
- Hold B works. K wants Vergil's behaviour itself, not a recreation: trail, the stop and sound on full charge, his hit effects. The ring
  must not execute and shows no puncture; only fired canes do. Stats: 7 canes at 50 % damage each.
- **Probe v0.2.0**: the canes now are Vergil's own sword shells with the cane's look. Deployed, waiting for K's run. See HANDOFF.

## Probe v0.2.0 results (2026-12-18)
- The canes run on Vergil's sword shell; look, trail, effects, sounds and shadow confirmed by K. They stopped but did not fire (wrong
  trigger variable), and the shadows went on turning in the pause menu.
- **Probe v0.2.1**: both fixed; V's cane attack now comes on release of B and is dropped when the hold was used for the canes (K's
  design). Deployed, waiting for K's run. See HANDOFF.

## Probe v0.2.1 results (2026-12-18)
- **Spiral confirmed by K**: firing, puncture, execution, B on release. Ring damage goes to 1.14× Vergil's, fired canes stay at 0.5×.
- Open: the shadows still turned in the pause menu (wrong pause flag).
- **Probe v0.3.0**: pause by the game's real flag, and the second formation, **Storm**. Deployed, waiting for K's run. See HANDOFF.

- **Probe v0.3.1** (before K's run of v0.3.0): all canes do Vergil's level 2 damage, unscaled (K). Only stabs still execute.
  K's run: pause fixed, Storm confirmed.
- **Probe v0.4.0**: the last two formations, **Blistering** and **Heavy Rain**. K's run: both confirmed; rumble missing.
- **Probe v0.5.0**: Vergil's effects recoloured (violet, purple, pink to choose from) and his rumble. K's run: violet, nothing blue left, rumble felt; **the canes are done**.
- **v0.3.0-alpha**: canes moved into the mod's script, one Fluffy zip for everything (`build/package.py`), custom RGB colour. K's run: canes fine,
  custom colour white, V silent twice, no DT for reading outside battle (vanilla).
- **v0.3.1-alpha** (script only): fixes for the colour and the silent book, option "DT Rhyme Downtime". Deployed, waiting for K's run. See HANDOFF.

## Next
0. **v0.2.0-alpha** (script only, TEST G bank): renamed **Unlimited Blake Works** (script
   `unlimited_blake_works.lua`, settings `unlimited_blake_works.json`, read from the old file once).
   Poem slots: `neutral` Auguries; `dt_empty` Angel (DT gauge < 1, any direction); `forward` free;
   `back` placeholder ("The hours of folly…"). Debug logging removed.
**See `docs/HANDOFF.md` for the current state and next steps (written for a fresh chat).**

1. **Combat (same mod: UBW becomes a full V overhaul; summoned canes first, Mirage Edge later)**.
   K's spec: summoned canes = Vergil's summoned-sword patterns with V's spectral cane; inputs Hold B
   (Spiral), lock-on + back + hold B (Storm), lock-on + forward + hold B (Blistering; tap stays V's move),
   lock-on + back→forward + hold B (Heavy Rain). Vergil's DT cost, 75 % damage, can finish enemies like
   Royal Fork. B = V's cane attack (takedown on weakened enemies); rotate-stick + B is also taken.
   Research so far: `ShellManager.createShell(prefab, pos, [rot,] owner, level, id, delay)` /
   `createShell(ShellCreateParameter)` spawn projectiles. `PlayerV.actionRoyalFork` sets a command
   action, picks a lock-on target and calls `createAfterImage` (`app.Pl0200AfterImageShell`).
   Kill rule: `HitController.checkNoDieAttack(DamageInfo)` → bool; familiar hits carry
   `DamageInfo.Flags.NoDieFromServant` (enemy goes Dying, Checkmate finishes). DamageInfo (via HitInfo)
   has AttackOwnerObject / AttackUserData. Probe `scripts/probe/ubw_combat_probe.lua` (temporary) logs
   V-side shell prefabs and each hit's noDie verdict. First run: Royal Fork = `shl0200_afterimage.pfb` +
   9 × `shl0200_flash.pfb` (likely the spectral cane); only takedown/Checkmate hits are noDie = false.
2. **Vorbis**: the first Wwise conversion came out PCM (project default never changed); `UBW.wproj` now
   defaults to factory "Vorbis Quality High"; `build_mod.py` takes a WEM dir. K converts `DMC5\Unlimited Blake Works\wwise_input\ubw_auguries_NN.wav` (48 kHz mono,
   levelled) in Wwise Authoring (2017.1 to match bank v125; 2017.2 / 2016.2 fallback) at a quality near
   vanilla (V's lines: Vorbis, 48 kHz mono, ~93 kbps, 78–104 on long clips). The build then takes the
   .wem files as-is (plugin 0x00040001) instead of PCM. Check: `fmt ` size 0x42 like vanilla; decodes.
   Previously:
   **v0.1.7-alpha + TEST G**: all of Auguries of Innocence: V's take + K's stanzas 2–33 (33 stanzas,
   372 s, 132 lines). Page-loop sound fix: during `DTRecovery.Loop`, V's layer 2 and the book layer run
   with `via.motion.SequenceUpdateMode.DisableReverseEvent` (2), restored when the book leaves Loop.
   Book sync slider removed (wrong cause). Bank is 38 MB as PCM (vanilla 3.5 MB); the zip is 30 MB.
   Previously:
   **v0.1.6-alpha + TEST F**: Auguries stanzas 1–12 (lines 1–48: V's take + K's stanzas 2–12; build
   picks up `auguries_of_innocence_<n>` in number order and refuses gaps). Two tuning sliders for K:
   **Turn lead** (page key relative to the line's end; default −0.3 = 0.3 s after, + = turn earlier) and
   **Book sync** (frames the book is set ahead of V on a page loop; default 0) for the page-turn sound
   landing before the book's turn and the slight jump on the loop.
   Previously:
   **v0.1.5-alpha** (script only): pacing. Before a key (Page2 at 550, or the close at 1280 when
   released / done) V's layer 2 and the book layer are slowed (≥ 0.25x) so the key lands 0.3 s after
   the line ends; holding past Page2, the rewind happens when the line is about to end (once it has
   started), and a line that outlasts the sequence gets a deeper rewind (to 550 − remaining × 60,
   not below 100). Speeds reset to 1 when the book leaves `DTRecovery.Loop`.
   Previously:
   **v0.1.4-alpha** (script only): a reading tracks its own position (`reading.next`), so a poem ending
   while held is seen as finished (v0.1.3 checked the wrapped bookmark and restarted the poem); the tap
   fill only applies with no book out (a press during a reading re-opened the book after it closed);
   Page2 and rewound pages read after a tunable **Page-turn delay** (default 1.5 s, REFramework menu).
   Previously:
   **v0.1.3-alpha** (script only, TEST E bank/wel): read on while held = when V's layer 2 (bank 20,
   motion 902) reaches frame 1260 with the button held and stanzas left, set it and the book's layer 0
   back to 540; the next stanza is read once the frame passes 550 (the page turn). A poem that ends
   while held keeps the press timer empty until release so the game doesn't re-open the book.
   (v0.1.2 fixed the re-open bug: tap fills `dtRecoveryPress.timer`, cleared on `DTRecovery.Start`.)
1. **Test D / v0.1.0-alpha**: `build/build_mod.py` → bank + wel (Fluffy zip) and `blake_warks.lua`.
   Bank: vanilla book event 3785754320 emptied; one event → Play → sound per stanza under V's voice
   mixer 663303014; wel: one request per stanza. Poems for the test: neutral Auguries (V's own
   "To see a World…" + K's blocks 4–24), forward "The Angel that presided o'er my birth" (V's take),
   back "The hours of folly…" (V's vanilla request). Check: tap opens the book; selection; bookmarks;
   pages keep turning while held (End → `setCurrentNode("DTRecovery.Loop", 2, nil)`); DT gain per loop.
2. Find V's provoke motion and the frame range of Page2 so the page can be looped while held.
2. Test (a) replace one line, (b) sequence, (c) add one line, (d) long-line cut-off.

## v0.4.0-alpha (2026-12-18)
- v0.3.1 confirmed by K (custom colours, no silent readings, DT Rhyme Downtime). New: Angel under one bar of DT; only fully spoken stanzas count as read.
- New: cane combo (Vergil's two scabbard hits, mirrored, on V's cane tap). Confirmed by K. Details: HANDOFF, item 4.

## v0.4.1-alpha (2026-12-18)
- K's balance: the combo needs three bars of DT (below, the cane bounces off), and after hit two V waits as long as after a bounce.

## v0.4.2-alpha (2026-12-18)
- K meant the downtime of the cane attack with no target, not the bounce's: after hit two the next attack comes 40 frames after the strike (was 60). Confirmed by K, except the jump.

## v0.4.3-alpha (2026-12-18)
- Jump out of hit two from frame 25 again (Vergil's time, as in v0.4.0). Mirage Edge: design round with K started.

## v0.4.4-alpha (2026-12-18)
- The cane combo's hits build half the DT that Vergil's do (K). Script only.

## v0.5.0-alpha (2026-12-18)
- Mirage Edge, first part: D-pad right draws it (three bars; else the missing pips flash red with the menu's "no"), D-pad left is the cane; on V's back, in the left hand for Combo A; fades under one bar.
  Placed by hand in the game folder (script and 37 natives, needs a game restart); not yet run by K. Cane combo damage 75 % (30 / 37.5).
- K's run: drawing, refusing, Combo A, switching, fading and the finish work. Wrong: putting the blade away (arm through the body), no trails, two hits per slash,
  slash marks not mirrored, no sound for "no". Wanted: particles and sounds for appearing and going. Violet a little less saturated: K's own value is the default now.

## v0.5.1-alpha (2026-12-18)
- All of the above; what is to be seen and heard when the blade appears and goes can be chosen in the menu. The cane's turns in the second swing are smoothed.
- Reading: Angel or a poem with a direction, held on, is followed by Auguries (K: the book stayed open in silence).
- K's run: standing, hits, marks, trails, sounds and the book work; walking and running out of a swing do not. His list is in `docs/HANDOFF.md`.

## v0.5.2-alpha (2026-12-18)
- Putting the blade away while walking: the cause was the layer. The arm's motion played on layer 1, which adds; a log of 421 frames shows the arm as walk x put-away to 2-3 degrees.
  Now on layer 2, started two frames before V can walk (on the frame of the change the blade's joint jumped by 20-55 degrees). It lets go when he is hit, reads, swings again, or the script is reset.
- What K picked for appearing and going is the default. K's run: good.

## v0.6.0-alpha (2026-12-18)
- Helm Breaker (lock-on + back + B in the air), from Vergil's motions, hits and sounds. Two new natives: the game must be restarted.
- Gambit is off while Mirage Edge is out. Blistering canes without an enemy. The book drops a line that waited for its page when it closes (proven in `tools/test_book.py`).
- Red pips: the inner panel `c_gauge_in` is tinted too; the log says once per refusal which panels are visible (`@@PIPS`, temporary).
- The stand-ins kept one callback per engine event only, so the kit's `mock9.py` had not tested the canes since Mirage Edge came in. Both run all of them now.
- K's run: V froze on landing, and the blade stayed after a swing.

## v0.6.1-alpha (2026-12-19)
- Both bugs: the motion list had 20-22 behind 30-32. A halving search misses 32 (the landing) and 20-22 (the put-aways, so the arm never finished). All lists of the game are sorted;
  `build_motions.py` sorts ours now. The motions themselves are unchanged.
- Red pips: lit instead of tinted. Outline `mesh_DTg_out`: `EmitIntensity` is variable 1; inside `mesh_DTg_in`: `SR_Value` 0 (how full), `FloatParam_1_2` 1 (how bright; 2.5, flares to 10 when a bar fills).
- K's run: everything good but the pips (no flash, no glow) and what Helm Breaker lacks (ground effect, voice).

## v0.6.2-alpha (2026-12-19)
- Red pips anew: `set_VariableFloat0/1` of v0.6.1 can't be called, so nothing had been lit. Now the inside (`c_gauge_in`) is put in its state for a full bar (`EARN_FOCUS`), both panels get a
  red `ColorScale` over 1 before `LateUpdateBehavior`, and all is put back. States of `c_gauge_in`: DEFAULT, STAGE (filling, frame 0-100), EARN_IN (flare), EARN_FOCUS.
- Helm Breaker's gash and dust: `IsLanding` as in Vergil's elements, dust follows him as Vergil's does, a frame after the landing, and no longer cut off after 3 s. Vergil has no other effects there at level 1
  (motion 302 names 4-1 and 1-4 only).
- Helm Breaker's voice: 29 of V's battle events to choose from (`VOICES`; hash of the trigger name, see `research/snd_pl0200_v_wel.txt`). The motion's own short grunt is gone, the script plays the choice.
  Vergil's is `SND_AUTO_PL0800_V_SP_ATK_MR_CUTDOWN`, frame 2. `ATK_M`, `ATK_L`, `ATK_LL` exist for V too.
- Appearing/going: 36 particles, 25 sounds, each played when chosen.
- K's run: ground effects good (`IsLanding` was it, or the later frame). Pips red only where a bar has some DT. The log said why: `c_gauge_in` read back an empty state after `EARN_FOCUS`.

## v0.6.3-alpha (2026-12-19)
- Red pips: `c_gauge_in` does not know `EARN_FOCUS` (correction to v0.6.2). The game fills a bar with its state STAGE, `PlayFrame` = DT in the bar / 10, animation stopped
  (`app.ui1016GUI.updateDevilTrigger`). Missing bars get STAGE 100 while they flash, then their own again.
- K's picks for voice, particles and sounds are fixed, the menu lists are gone (they are in v0.6.2 if wanted again).
- Combo A: `SND_AUTO_PL0200_V_ATK_M` in the motions instead of `_S`. The cane's two hits keep theirs.
- Vergil's `efd_03_pl0800_200_39.efx` as a grey copy in `UBW_colou4`, coloured by the script like the blade. Its distortion layer is left as it is.
- K's run: red flash good, but empty pips end up grey; grunts good; no particles at all when he draws the blade.

## v0.6.4-alpha (2026-12-19)
- Empty pips: left in STAGE 0 instead of DEFAULT, whose clip has no tracks, so the bar stayed at 100.
- Recolouring: `colours()` took bytes of a texture path for colours when an attribute (type 20) is shorter than its type can be, and a few numbers without alpha too. Damaged since they were made:
  `efd_wp08_000_001_01` (layer "ライン2"), `efd_03_pl0800_004_102` (the distortions), `200_39` (whole effect gone); a number in `004_10`. Now nothing inside a path is touched, and the build stops if it is.
- `[UBW mirage]` logging and the test button are out. Fluffy zip sent to K, the first since v0.3.0-alpha.
- K's run: particles there but too pink; pips still go hollow between the flashes instead of showing what is in them; the smoke of the third swing is coloured, Vergil's is white.

## v0.6.5-alpha (2026-12-19)
- Pips: no transparency any more. Colour and fill go from what the bar really holds over to a full red one and back, so between the flashes it is the real bar. V's HUD has only these two
  meshes per bar and none to lay over them.
- Too pink: one layer (blue flames) gives 100 times light. Violet that bright is cut off at blue, and red catches up. `dim()` limits the layers of these files to 12; the tint is the canes' own colour
  now, not stretched to full. Menu: list of 35 particles for appearing (all as grey copies in the blade's colour) and their brightness, until K has picked.
- Smoke: the script's colour goes over a whole effect. In the grey copy of `004_102` the five smoke layers moved to the group of level 2, requested on its own without colour (`apart()`); what was in that
  group went to level 0. `regroup()` writes the table at the end of an `.efx`: per group two hashes of its name, the count, the layers.
- K's run: smoke good. Pips: the fade goes through a full purple bar first. Particles: some still pink; picked "Becoming Vergil: aura" at 0.88 for appearing, wants the list once more for going.

## v0.7.0-alpha (2026-12-19)
- **High Time** (lock-on + back + B on the ground). Slash 33; B still held at 21 -> up. With Griffon in V's own double jump (motions 34 for 1070, 35 for 1060), with full DT alone (36 for 1070).
  Neither: stays, the bars up to full DT flash. Damage 90, no boxes for dodging on the way up, uses the double jump with Griffon only, "Grunt, strong" at 7. How: `docs/MIRAGE_EDGE.md`.
- Vergil's second sound (blade along the ground, frame 14) is in Dante's bank, which V does not load: left out.
- Standing after a swing: the way into V's idle takes 30 frames instead of 12 to 21.
- Pips: an empty bar fades red in and out, a partly filled one turns red first and is filled up then. Nothing purple is ever full.
- The cane bouncing off under three bars (20/5020, 6020) makes the missing bars flash, with the sound.
- Menu: lists for going (35 particles, 25 sounds); the one for appearing is gone.
- The stand-in found a local name used twice (`HIGH`); Lua takes the later one without a word.
- Not yet run by K.
- K's run: white flash, dust and sounds good; Griffon catches him, height and timing work, but the stick lets Griffon carry him away, and out of range; alone looks great, but the white hair goes too soon.
  Empty pips flash between hollow and red. No way to test without Griffon. Picked "Becoming Vergil: aura" and "Familiar called 2" for going.
  His log: 3.19 m with Griffon, 3.49 alone, Vergil 3.9: lost in the blends.

## v0.7.1-alpha (2026-12-19)
- High Time: the stick no longer moves him on the way up; as high as Vergil both ways; white hair until he lands. Logging out.
- Empty pips never transparent. Lists and 33 unused effects out, K's picks fixed.
- Cane combo 70 per hit, 100 powered up, and powered up always the combo.
- Menu: "Kill Griffon", "Kill Shadow", for testing.
- K's run: hair, pips, kill buttons, "neither" and the powered-up cane all work. Height with Griffon a little short, and a jolt when he catches V.

## v0.7.2-alpha (2026-12-19)
- High Time with Griffon goes up as smoothly and as high as alone: he catches V after some 3 frames instead of 12, and the script moves him along Vergil's curve. One log line per lift, to be taken out after K's run.
- Correction to v0.7.1: its longer way up changed nothing, V's motion does not move him there.
- Helm Breaker with full DT: "Slam it down" instead of the grunt (K). The game plays that line in 3 of 10 cases only, so it has an event of its own (`build/add_lines.py`).
- K's run: the lift is awesome (log: 3.90 m every time, at most 0.02 m off the curve). Ceiling not tested. "Slam it down" not heard.

## v0.8.0-alpha (2026-12-19)
- Stinger on the ground (see `MIRAGE_EDGE.md`).
- "Slam it down": its entry in the event list is now a copy of the grunt's, not of the game's own for that line; entries of lines that may be silent have a flag set (byte 31). A guess, until K hears it.
- Mirage Edge at 100 % of Vergil's level 2, cane combo 90 % and 115 % powered up.
- D-pad left or right changes weapons; back to the cane without waiting.
- Not enough DT: red bars and sound also for the canes, Nightmare, the familiars on their own, Royal Fork.
- High Time's logging out.
- K's run: "Slam it down" is heard (so the flag was the cause), weapon change and warnings work. Stinger closes the game once the dash begins.

## v0.8.1-alpha (2026-12-19)
- Stinger's crash: `recolour` took the table of emitter groups after the last layer for colours. In the grey `004_24` a layer count became huge, and the engine read past the end (`DevilMayCry5.exe+26B1691`, twice).
  The wind-up effect `004_102` had the same damage in a group nothing asks for. `layers` stops before the table now, and `recolour` fails if a table changes. All 45 effects of the package checked.
- K's run: no crash, Shadow comes, white hair and the stab on the spot work. Too short against an enemy, the wave late and beside him, dust pink and black streaks violet.

## v0.8.2-alpha (2026-12-19)
- Stinger stopped at the first hit of the dash (reaches 3.5 m); Vergil's stops at set 440 (1.45 m). Now V's does too.
- One wave instead of three, made from the dodge's for going ahead, from the first frame. List out of the menu.
- Only the layers with blue in Vergil's thrust, its wind-up and the dash are coloured; the flare of wind-up and dash was left blue (too faint for the filter) and is coloured now.
- Not yet run by K.
- K's run: no change seen in length, wave or colours.

## v0.8.3-alpha (2026-12-19)
- Stinger's dash: slider, 3 to 8 m, set to Vergil's level 2 (6 m). It was not stopping early: the log has 4.98 m each time, Vergil goes 7.2 before the stab.
- The dodge's own wave no longer plays beside him; ours leaves its smoke behind.
- Logging for both. Not yet run by K.

## v0.8.4-alpha (2026-12-19)
- Gambit: lock-on + forward + jump, on the ground and in the air, also with Mirage Edge. In the list of skills under Abilities, with its new input.
- Lock-on + B with the cane is his ordinary attack and combo.
- v0.8.3 was not run on its own. Not yet run by K.
- K's run: Gambit still on lock-on + B, and now also with the blade out: the new command could not be made. In the list at the right place, right input, white instead of its clip.

## v0.8.5-alpha (2026-12-19)
- Gambit's own command is changed instead of exchanged. If that ever fails it is off with the blade out, as before v0.8.4.
- Gambit's clip in Abilities.
- Stinger back to 4.2 m, slider out (K: level 1; level 2 with 6.9 m is to be bought). Not yet run by K.
- K's run: Gambit right in everything. Stinger's wave without the slime the dodge leaves, much smoke. The list shows a picture of Gambit, clips only play in Customize.

## v0.9.0-alpha (2026-12-19)
- Shop: the four cane formations and Stinger 2, on V's pages Cane and Mirage Edge. The canes are locked until bought.
- List of skills: the new moves, and clips play there as in Customize.
- Stinger 2: 6.9 m, Vergil's level 2 damage.
- Stinger's wave: the black slime stays on the floor, less smoke; three to pick from.
- Logging of Stinger and Gambit out. Not yet run by K.
- **v0.9.1-alpha** (2026-12-19, deployed, waiting for K's run): Stinger's wave is the dodge's own effect with its floor trail (the right file this time); Shadow runs out as after a sprint; clips play in the pause menu's list; "DT Rhyme Downtime"
  goes on when V leaves the enemies while reading. The three waves to pick from are gone.
- **v0.9.2-alpha** (2026-12-19, deployed, waiting for K's run): Shadow leaps again after Stinger, out of a smaller puddle (slider); clips in the pause menu's list stay on; Stinger's sparks and flames are violet instead of hot pink.
- **v0.9.3-alpha** (2026-12-19, deployed, waiting for K's run): the list's rows get their clip texture back; Stinger's smoke black again, flames brighter; puddle fixed at 0.4.
- **v0.9.4-alpha** (2026-12-19, deployed, waiting for K's run): Mirage Edge's effects are those of concentration 0; Stinger with less on top of each other and dust along the way; the blue aura of full DT gone; Gambit between Jump and Kick Jump.
- **v0.9.5-alpha** (2026-12-19, deployed, waiting for K's run): the crash of v0.9.4 at Stinger with Shadow; choice of the flash when the blade appears.
- v0.9.5 confirmed by K: both Stingers and High Time clean, no crash. **v0.9.6-alpha** (2026-12-19, script only, deployed): the blade's flash once instead of three times. Left over: slashes' trail a little lighter, black smoke when the blade appears.
- **v0.9.7-alpha** (2026-12-19, effects, deployed, waiting for K's run): the slashes' trail in three lights to pick from; less red in the effect when the blade appears and goes (slider), so that it is violet. The black smoke is dropped (K).
- **v0.9.8-alpha** (2026-12-19, motions and effects, deployed, waiting for K's run): Stinger in the air, with Stinger 2. v0.9.7 was not run on its own.
- K's run of v0.9.8: Griffon comes in time but without his poof; smoke beside V, who drifts; no inertia after the stab as Vergil has; trail 3 and red 0.48; the blade flickers sometimes when it comes and goes.
- **v0.9.9-alpha** (2026-12-19, deployed, waiting for K's run): Stinger in the air goes on as Vergil's does, without V's drift; Griffon's poof; the blade appears in its own colour. The two looks are fixed at K's picks.
- K's run of v0.9.9: Stinger in the air good, also after High Time; on the spot it lacks a little lift; still a flicker when drawing and putting away quickly.
- **v0.9.10-alpha** (2026-12-19, deployed, waiting for K's run): no flicker (one blur at a time); a small lift in the stab on the spot.
- K's run of v0.9.10: the flicker is still there when done quickly; the stab on the spot is fine, Stinger in the air is done.
- **v0.9.11-alpha** (2026-12-19, deployed, waiting for K's run): the effect of drawing and putting away ends before the next one starts. Proven in K's clip: the old colour shift circle lives from frame 133 to 185, the flicker ends at 184. The copy without blur is gone again
  (a leftover `ubw_colou4/efd_03_pl0200_600_00_b.efx` in K's game folder does nothing).
- K's run of v0.9.11: the flicker is gone.
- **v0.10.0-alpha** (2026-12-19, deployed, waiting for K's run): Nero's Aerial Combo and Roulette Spin for Mirage Edge, for sale; sinking without full DT; three sets of sounds and seven lines to choose from.
- K's run of v0.10.0: both moves good ("you basically oneshot this one"). Wrong: Shadow full size beside V for one frame at Stinger (clip: frame 4); after Roulette the combo's first swing passes under the enemy; none of the lines.
- **v0.10.1-alpha** (2026-12-19, deployed, waiting for K's run): Shadow no longer seen before her wave; a lift out of Roulette; Roulette doubles the combo's DT; clips in the pause menu for everybody; K's sounds; 14 other lines.
- K's run of v0.10.1: Shadow's frame gone when she is out, still there out of the tattoos; none of the 14 lines. **v0.10.2-alpha** (2026-12-19, deployed, waiting for K's run): she is told not to be drawn; attacks sooner after Stinger; lines and sliders gone.
- K's run of v0.10.2: Shadow clean, her attack much better; DT per aerial hit 80, 64, 96. **v0.10.3-alpha** (2026-12-19, script only, deployed): the two logs gone.
- **v0.11.0-alpha** (2026-12-19, deployed, waiting for K's run): with Mirage Edge out B begins with the two cane hits; Combo A goes on with three swings of Nero's Combo A, Combo B (new in the shop) with the old three.
- K's run of v0.11.0: flow, first two swings, sheathing, shop good; the last blow's cane arm "dopey", pause too long, A into A snaps a little. **v0.11.1-alpha** (2026-12-19, deployed, waiting for K's run): new arm there, pause at 34 instead of 40, longer blend.
- K's run of v0.11.1: pose "truly kino", pause and loop great; would like the arm of the second cane hit; recoveries pass through Vergil's rest pose (cane, neck). **v0.11.2-alpha** (2026-12-19, deployed, waiting for K's run): three arms to choose from, all blade moves on the ground settle straight into V's idle.
- K's run of v0.11.2: recoveries good, arm "raised" chosen but stiff at the end; combos go on too long. **v0.11.3-alpha** (2026-12-20, deployed, waiting for K's run): the arm follows through, the other two arms gone, combos end in time.
- K's run of v0.11.3: loop and combo window good; the arm only jiggles around the pose. **v0.11.4-alpha** (2026-12-20, deployed, waiting for K's run): Nero's own arc carries it there, springs gone.
- K's run of v0.11.4: better, but a violent wobble, jelly-like; the blade jumps into the hand before it is drawn (K's frames, both combos); idea: the second cane hit ends with the free hand at the hilt. **v0.11.5-alpha** (2026-12-20, deployed, waiting for K's run): all three.
- K's run of v0.11.5: the draw perfect, the second cane hit okay; the finisher bad (clip): a jump before it, the arm through the trunk. **v0.11.6-alpha** (2026-12-20, deployed, waiting for K's run): both, made on V's own model.
- K's run of v0.11.6: the finisher accepted ("a perfected version of the stoic arm"). **v0.11.7-alpha** (2026-12-20, deployed, waiting for K's run): the cane goes round him after Combo B's second swing. Animation tools and their guide in the repo (`docs/ANIMATION.md`).
- K on v0.11.7: go on with Million Stab; no grunt on the first swing of the blade in Combo A; Combo B's last blow wants the strong one. **v0.12.0-alpha** (2026-12-20, deployed, waiting for K's run): Million Stab, both grunts, the missing shake of Stinger's stab.
- K's run of v0.12.0: Million Stab "quite good", input, rounds, cost and grunts work; the stabs a bit too dark, its light on the floor still blue; Vergil says one of two lines at the last blow, K recorded two for V, and The Tyger. **v0.12.1-alpha** (2026-12-20, deployed, waiting for K's run): all of it; the hold is Vergil's already.
- K's run of v0.12.1: no blue left, brightness 1, the lines' volume good but too late. **v0.12.2-alpha** (2026-12-20, deployed, waiting for K's run): their last word on the hit; easter egg: lock-on, full circle and read with the cane powered up (`CIRCLE` in the main script), five parts, the last with V's own "So it is written" at its end: the dialogue of cutscene `cut_m04_200` (24.98 to 26.20 s of WEM 162846777, centre channel, in the streamed `.pck`; the voices there are clean, without music or noises).
- K's run of v0.12.2: lines perfect, tapping fine, easter egg left as it is; the hold out of Combo B starts too late in the second swing. **v0.12.3-alpha** (2026-12-20, script only, deployed, waiting for K's run): an early press there that is still held counts.
- K's run of v0.12.3: Million Stab out of Combo B "works well now". **v0.13.0-alpha:** Round Trip, on the ground and in the air: hold B from neutral until the blade glows, let go; B calls it back. `src/round_trip.lua`. From now on, once it is bought, a first B from neutral strikes when let go.
- K's run of v0.13.0: Round Trip accepted; what he wants besides is in **v0.13.1-alpha**: hold B in (nearly) any swing to load Round Trip, as Vergil; Million Stab out of Combo B by five quick taps instead of holding; three new lines (Round Trip two, Helm Breaker's second); Vergil's arm motion when the blade is back.
- K's run of v0.13.1: accepted but for two things, changed in **v0.13.2-alpha**: Million Stab out of Combo B takes six presses (with five, 5 a second was enough and 4 too slow; with six, 6 is enough and 5 too slow; Vergil's seven need 6.2 to 7.2 a second in the same window of 0.97 s), and the two Round Trip lines are 3.9 and 2.6 dB softer, about 1 dB over Vergil's average (`tools/levels.py`).
  Log of v0.13.1: one exception in `app.Shell.setAction`, none of our own log lines beside it; of our calls only the "Delete" in `trip.reset` (the blade out while V goes, leaving a level) fails without one. Caught, does no harm; not seen directly.
- **v0.14.0-alpha:** Drive (K's answers to the round of questions: all yes; the clash with Stinger as Vergil solves it; his line "To hell with you"). `src/drive.lua`, swing 38. With less than a bar there is no blade, so no red flash of its own.
- **v0.14.1-alpha:** the impact of Drive's wave in V's colour; the wave in four versions to find out why it is cut off.
- K's run of v0.14.1: impact good; one piece of the wave chosen; light under it still blue. **v0.14.2-alpha:** that light violet, the test versions gone.
- K's run of v0.14.2: light fixed; the sparks violet all through. **v0.14.3-alpha:** impact grey in the file for the custom colour, as the tint colours it.
- K's run of v0.14.3: sparks good. Over Drive answers all yes (Vergil's B rule, bars flash red and Drive finishes, paid at release, tap weak/hold strong, never kills, "This is the end" where he speaks, one piece tinted). **v0.15.0-alpha:** Over Drive; Drive's waves from the weapon hand, not the chest; charge swings put the blade away when cancelled.
- K's run of v0.15.0: OD starts, charges, costs, cancels and sells right. A swing after the wave cuts the line; the wave pink; aimed at the target; no charge sounds. **v0.15.1-alpha:** wave file dimmed to light 12; level; Vergil's charge sounds from the exe; first OD's prefab loaded beforehand (the first had none, and the bar was paid); the press is OD's alone (trip.drop); a temporary log of what follows OD.
- K's run of v0.15.1: the swing still followed (log: the game asks for 20/5000 at 62 of the release, no input), a blue floor glow under the wave, no charge sound, and Drive should aim as Vergil's. **v0.15.2-alpha:** the game's kept attack is refused without a new press; the light's layer colour violet; Drive aimed from LShoulder to the lock-on point (his `get_targetAngleV`); a temporary log of the charge sound's trigger.
- K's run of v0.15.2: Over Drive accepted, the last Mirage Edge move. **v0.15.3-alpha:** the charge sound's temporary log removed.
- K: Combo B's cane round him looks fine; the kill buttons work. K asked for V's own effect colours. **v0.16.0-alpha:** colour set 5 from V's files (his ramp, his spark blue, his light), the default; menu V's violet, Vergil's blue, Deep violet, Custom; purple and pink gone.
- K's run of v0.16.0: blade, sparks, Million Stab right; Round Trip, Drive, slashes, canes hot pink (overexposed layers clip V's red first). **v0.16.1-alpha:** blue-violet for all but the darkest; test sets 244 and 240 for K's pick.
- K's run of v0.16.1 (248): Round Trip's wave and the canes right; Drive's wave too dark, saturated, hot; Round Trip's floor glow too violet. **v0.16.2-alpha:** test set 6 with V's pale bright colours (white core); sets 6/7 of 244/240 gone; `tools/bands.py` measures screenshots.
- K's run of v0.16.2: white core picked; slash corner/blocks; floor glow violet. **v0.16.3-alpha:** white core is V's set; distortion layers untouched; V's lights cac1f8; test set gone.
- K's run of v0.16.3: slashes right; floor glows purple (RT) / white (OD); waves' core a touch magenta. **v0.16.4-alpha:** all blue lights of V's set lavender, wave lights 5e4, waves' dark meshes paler.
- K's run of v0.16.4: Round Trip's floor white, the waves' floor not lavender enough. **v0.16.5-alpha:** lights c9a0f5 (V's cane's brightest on screen), the waves' lights at full strength again.
- K's run of v0.16.5: the waves' floor glow nearly perfect; Round Trip's a little white. **v0.16.6-alpha:** Round Trip's lights bd8cfa. K: the blade looks good, no variants; next the Controls screen.
- K's run of v0.16.6: Round Trip's floor still a little white, better; K lets it lie. The colours are done. Next: V's Controls screen (design settled with K, HANDOFF Next 1).
- **v0.17.0-alpha:** V's Controls screen, step 1: K's order on pad and keyboard, Auto Attack D-pad Up / mouse 5, Recall Familiar D-pad Down / mouse 4 (no move yet), Change Weapon LT / Q (replaces the D-pad); old saves put in order once; Restore V's vanilla controls; a check of the screen's rows (temporary).
- K's run of v0.17.0: Auto Attack on D-pad Up and Change Weapon on LT work, migration kept K's own buttons; the screen names rows by position (names stayed in the old order), the pause screen shows only 10 of 12 rows. **v0.17.1-alpha:** names by action; logs which list the screen counts from (temporary).
- K's run of v0.17.1: names unchanged, pause 10 rows, keyboard 19. The screen counts from its own default copies; the names hook saw nothing. **v0.17.2-alpha:** those copies put in order; both forms of setMessageId taken; logs (temporary).
- K's run of v0.17.2: 12 rows (pause and title), 21 on the keyboard; names still by position (Guid.ToString gives nil for the argument). **v0.17.3-alpha:** the id compared by its fields; only the inner form of setMessageId hooked.
- K's run of v0.17.3: names right everywhere. **v0.17.4-alpha:** Finishing Blow's row renamed MELEE / FINISHER (K); the CHECK logging removed. Step 1 of V's Controls screen done.
- **v0.18.0-alpha:** Recall Familiar (step 2): Recall + tap warps Shadow / Griffon to V after its attack, out of the tattoos without one; Recall + hold (20 frames) sends it in with V's Come Back or Order (menu). Temporary log catches the Auto Attack end line.
- K's run of v0.18.0: tap, hold, Come Back, downed and Auto Attack all right; line logged (`SND_AUTO_PL0200_V_AUTOMODE_OUT`). **v0.18.1-alpha:** tap warps at once; from the tattoos the game's own summon; Come Back only; tattoos form as the familiar starts to dissolve.
- K's run of v0.18.1: all right; asked for a quicker tap (dissolve cut short), tattoos in step with the dissolve, Come Back over his summoning (and later over walking, upper body only), his four hold lines.
  **v0.19.0-alpha:** all of that but the upper body; the four lines in V's bank (PCM), and every unconverted line levelled again into K's `wwise_input`.
- K's run of v0.19.0: accepted (dissolve cut at 10 frames, tattoos in step, lines). Come Back over walking: K wants the game's way (an upper-layer state), documented for reuse.
- **v0.19.1-alpha:** Recall's clean-up: the dissolve is cut at 10 frames for good, slider and CHECK log lines gone, the test versions' `recall` settings removed from K's file.
- State machines can be written: `tools/motfsm.py`, method in `docs/STATE_MACHINES.md`. Come Back over walking: film of arm only / arm and back shown to K, choices asked.
- K's answers to the grill round (HANDOFF, Next 1); K: his hold lines were never heard, only the stock ones. **v0.20.0-alpha:** Come Back over walking with the left arm (a state of ours on V's upper layer), walking out of the standing one at once, no gesture or line while he reads; the two stock lines that cut the hold lines off left out. Needs a Fluffy install.
- K's run of v0.20.0: all right (arm over walking, hand-over at frame 21, his hold lines). **v0.20.1-alpha:** the CHECK lines out. A survey of what could still be better about V, measured in the game's files: `docs/IDEAS.md`, for K to pick from.
- K's answers to the shortlist (`docs/IDEAS.md`). **v0.21.0-alpha** (script only): Griffon's back dodge, air summons and Shadow's Combo B, second part, let go sooner, set in the motions' tracks while they play; CHECK lines for a familiar that doesn't come after a load and for low air summons. The crash on starting Genesis read from its minidump: the game's fixed resource pool full; raised by `configs/runtime.args`.
- K's run of v0.21.0: Genesis starts; air summons all played out; Shadow came each time. **v0.22.0-alpha** (script only): Shadow's and Griffon's lock-on moves out of the tattoos (`src/arrive.lua`), the game's own order code used by bringing the familiar out just before it looks; better CHECK lines, and the conditions of Shadow's ways to appear logged once.
- K's run of v0.22.0: the lock-on moves did nothing (orders never given), and Shadow's attack out of the ground was gone. **v0.22.1-alpha:** the order given by the script itself, the hook on `summonsServant` out; Shadow's air attack on arrival from 0.5 m instead of 2.5 m (K: consistent near the ground).
- K's run of v0.22.1: her attack out of the ground still missing though its state runs; her button dead for a while after it. **v0.22.2-alpha:** only more logging, and a switch to compare.
- K's run of v0.22.2: her attack out of the ground is there; a lock-on move left her out but unseen, because the order was never taken up in `Empty`. **v0.22.3-alpha:** the action begun by the script, a waiting order there never left lying, and her air attack led over an enemy within 6 m (K: she overshot).
- K's run of v0.22.3: all lock-on moves out of the tattoos work, her air attack comes down on a near enemy; but Griffon isn't seen, Shadow sometimes not, and neither has effect or sound; with V in the air she did her air moves. **v0.22.4-alpha:** both switched on, with the arrival's effect and sound; her ground moves with V in the air.
- K's run of v0.22.4: both seen and heard; Shadow drops out of thin air before her Stinger, High Time and Skewer often miss. **v0.22.5-alpha:** she comes as a puddle, goes under the floor to where the move reaches and comes up into it.
- K's run of v0.22.5: the reach feels good; one frame above the ground before Stinger and High Time; Skewer unseen during the morph and no hit; High Time not always (he was 10 to 17 m off, she stopped at 8); Griffon's back attack now here, now there. **v0.22.6-alpha:** Shadow by way of her Wait, under the floor from the first frame, Skewer at V's side and rising as she morphs, the game's `OrderArea` + 2 m as the range, Griffon's back attack from V's side.
- K's run of v0.22.6: all right (Skewer, no frame above the ground, High Time, Griffon's back attack but for one odd place). **v0.23.0-alpha:** Skewer stays out for as long as V stands on it, and he is led onto it (K's wish, so that he can taunt and read there).
- K's run of v0.23.0: Skewer holds him, landing on it is fine. Stinger from it fails; Shadow's button was dead again for a while. **v0.24.0-alpha:** reading in a jump (settled with K); a log of how far a lost press of Shadow's button gets.
- K's run of v0.24.0: reading in a jump works; no landing motion at a run, an enemy step cuts the line, Shadow's dodges should leave the book, too. **v0.24.1-alpha:** all three. Stinger from the Skewer settled with K (HANDOFF).
- K's run of v0.24.1: Shadow's dodges right; the enemy step still cuts the line, still no landing at a run. **v0.24.2-alpha:** both anew, from the causes (the event fires before a script sees the state; the added landing has no hips). The launch: V's own leap out of Shadow's sprint, Dante's timing (K).
- K's run of v0.24.2: the line goes on over an enemy step; the running landing laid over the walk is wrong (he should land as when walking), and he sometimes lost control after a landing. **v0.24.3-alpha:** that hack is gone; with the book the game's walking landing, which lets him go at its frame 5.
- K's run of v0.24.3: landing with the book right, control kept; reading in a jump is done. Once the cane bounced off with enough DT. **v0.24.4-alpha:** the logging of the book is gone, a bounce is logged with its reason.
- **v0.25.0-alpha** (2026-12-22, script only): Stinger on the Skewer runs to its end and leaps off, or off its side; the leap at ledges, as Dante's.
- K's run of v0.25.0: the leap off the Skewer works and looks fine; no ledge found (the log: it could not work); Shadow's button dead once (12:39). Wishes: a glide without an end, a wall kick that costs no double jump, the Behemoth ride. **v0.26.0-alpha** (script only, deployed, waiting for his run): the first two, the ledge anew, and a press that the game missed counts.
- K's run of v0.26.0: wall kick and ledge leap accepted. The glide put V on top of Griffon; the puddle stayed at V's feet in the leap; Shadow only fell. Decided: three bars carry the cane through in the air, too; the Behemoth ride is built by us. **v0.27.0-alpha** (script only, deployed, waiting for his run): all of that but the ride, and a test button that spawns a Behemoth nearly weakened.
- K's run of v0.27.0: the glide feels great, but V's hand is open; Shadow's leap works great, but her puddle comes along as a disc; the cane in the air fine; the test Behemoth came in chains. The ride's design settled but for the buttons. **v0.27.1-alpha** (script only, deployed, waiting for his run): those three, and logging of what is there during the game's ride.
- K's run of v0.27.1: V's motion still changes after two seconds in the glide (it shall stay the same); Shadow's puddle quicker, accepted; the test Behemoth fine. His log of the game's ride: all of the Behemoth's own motions are at hand, the clock of its weakness stands still. The ride's buttons settled. **v0.28.0-alpha** (script only, deployed, waiting for his run): the glide in one motion, the ride's first build.
- K's run of v0.28.0: the ride didn't answer, V shook, then an error (a misspelt class in the wall ray; the stand-in didn't check names, now it does), and plain finishers from then on. **v0.28.1-alpha** (script only, deployed, waiting for his run).
- K's run of v0.28.1: he rides every time, and is thrown off. The log: by the Behemoth's own hits. **v0.28.2-alpha** (script only, deployed, waiting for his run).
- K's run of v0.28.2: the Behemoth slid all over the place, lock-on took it, V fell off at the take-off of the pounce, and it could not be ridden again. All found in the game's code (HANDOFF). **v0.28.3-alpha** (script only, deployed, waiting for his run).
- K's run of v0.28.3: the ride holds together: steering, all attacks, pounce, rampage, lock-on, payment. Wishes: a camera that shows what he fights, no restarting tongues; later Nightmare, which feels less responsive than the Behemoth. **v0.28.4-alpha** (script only, deployed).
- K on v0.28.4 and the camera: the game's lock is right, but too quick and too low; the Behemoth hurts the familiars. The log: the same attack waits now (197 of 210). **v0.29.0-alpha** (script only, deployed, waiting for his run): our camera for the ride, no hits on the familiars.
- K's run of v0.29.0: camera, familiars, everything accepted ("quite hard to control, but this seems like a good thing"). **v0.29.1-alpha** (script only, deployed): his camera numbers fixed, sliders and logging out. New idea: riding other strong enemies (IDEAS).
- K: Nightmare before other rides; the input for mounting settled. **v0.30.0-alpha** (script only, deployed, waiting for his run): the ride's controls in the game's own two tutorial boxes.
- K's run of v0.30.0: the boxes come, but with the game's own texts and under his pad overlay; with the DT run out the Behemoth isn't killed and stays as a thing nobody can touch; its hits seem weak and few. **v0.30.1-alpha** (script only, deployed, waiting for his run): texts, place, the finish, the new input, and a log of its hits.
- K's run of v0.30.1: finish, capture input, hints accepted. Damage weak, no shock at the pounce, and the pause menu's buttons reach the Behemoth. **v0.31.0-alpha** (script only, deployed, waiting for his run): all three; the sliders for the hints are out; spaces before "+" in two descriptions.
- K's run of v0.31.0: pause menu fine; the second lash still doesn't count, side attacks miss what they seem to hit, the backwards charge is too narrow, the pounce's shock should be as wide as the cracks. **v0.32.0-alpha** (script and a new collider file, deployed, needs a restart, waiting for his run): all four, measured.
- K's run of v0.32.0: everything works. His question about the rampage: it had the same faults. **v0.32.1-alpha** (script and collider file, deployed, needs a restart, not run yet): the rampage hits all the way, tongues and body as they look. `tools/joints.py` is new. Handoff for Nightmare in a new chat.
- K's run of v0.32.1: the rampage is fine. **v0.32.2-alpha** (script): ride and finish from behind the Behemoth (its root was out of the 4 m, so V did the combo); the book counts as of the press; hit log and test button out.
- K's answers to round 1 on Nightmare (settled: end of `docs/NIGHTMARE.md`) and a bug: canes and Mirage Edge took Nightmare's B while V rides him. **v0.32.3-alpha** (script, deployed, Reset Scripts, not run yet): none of our inputs take part aboard or while he mounts.
- K confirmed round 2 for Nightmare (open: the Shoulder Bash's DT cost). **v0.33.0-alpha** (script, deployed, Reset Scripts, not run yet): step 1, `src/nightmare.lua`: remembered presses, no hit slow-down aboard, turning, walking, special arrivals first.
- K's run of v0.33.0: presses, slow-down, walk, inputs aboard, mount from behind: all work. Turning on the spot too slow, arrival camera now and then not on him, unsummoning waits for his move; Shadow deaf once more (22:35). **v0.34.0-alpha** (script, deployed, Reset Scripts, not run yet): the turn, unsummoning breaks off, a fifth less DT, better log for Shadow.
- 2026-12-23, K's run of v0.34.0: turning is right, DT running out too; unsummoning still waited (the script looked for the wrong status). **v0.34.1-alpha** (script, deployed, Reset Scripts, not run yet): that, and the arrival camera within 90 degrees and from 8 m.
- K's run of v0.34.1: unsummoning still waits (OrderInfo.Enable is never set by the game). K: he may go right after the punch lands or the beam ends. **v0.34.2-alpha** (script, deployed, Reset Scripts, not run yet): that, with every step of the press in the log.
- K's run of v0.34.2: he goes when he should, but the melt is a baked model that starts from idle. **v0.35.0-alpha** (script, deployed, Reset Scripts, not run yet): three ways to go, to be picked: into his eye, fading, quick recovery with the melt.
- K picked the quick recovery with the melt. **v0.36.0-alpha** (script, deployed, Reset Scripts, not run yet): the other two ways and the settled options are gone; Nightmare's step 2: attacks after the stick, jump 7.5 m, orders as soon as he stands.
- 2026-12-26, K's wish: Mirage Edge on V in the main menu. **v0.36.1-alpha** (script, deployed, Reset Scripts, not run yet): title and main menu are one scene (`titlemenu.scn`: `TitleMenuManager`; V is `pl0200_ev`, as in every cutscene), the blade a bare object with the game's mesh and astral material, in the place and colour it has in play. On the model it touches nothing in his menu motion (`m63_100c_pl0200_ev01`, 1). Without the aura: that needs the weapon's prefab, whose HitController, colliders and network parts belong into a mission.
  V also stands in the mission menus (`MenuEnv_pl0200`) and in character select under the same name; left out, K asked for the main menu.
- 2026-12-27, K: the title screen with the blade is what he meant, nowhere else in the menus; but the art of the character select, too. **v0.36.2-alpha** (five pictures, a full restart, not looked at yet): V's pictures are cut-outs (`natives/x64/ui/gui/ui2100/tex/ui2100_30` to `34_iam.tex.11`: standing, his EX costume, both with Griffon and Shadow, all gold; 1024 x 1024, BC7, one size), so a sword on his back only has to be drawn behind them. `tools/art/blade_art.py` draws the game's own mesh as each picture sees him, `tools/art/pack_art.py` writes it back and leaves every untouched block as it was, `tools/tex.py` reads the game's textures. Three strengths of glow for K, the middle one is in.
  10 to 14 are Nero, 20 to 24 Dante, 40 to 43 Vergil, 50 Nico, 60 Lady, 70 Trish.
- 2026-12-27, K's run of v0.36.2: no blade on the title screen, none in the character select; glow B it is, but is the sword as big as in play? **v0.36.3-alpha:** (1) Three objects are called `pl0200_ev`; `findGameObject` gave the menus' V (`MenuEnv_pl0200`, in the scenes' files) instead of the title's (`m63_100c_Root` > `Character`). In the runs that worked the log has two blades, 0.3 s apart: the wrong one first, then the right one; this time one. Now it goes down from the title's root by name. (2) The pictures lay in the game folder as loose files: the archives win for the game's own paths, as with V's motion lists. They go in as a small Fluffy mod. (3) Size: the pictures were drawn at 447 pixels to the metre, for a V of 1.83 m; he is 1.92 m on the title screen (joint `Head` at 1.72, his hair 0.2 over it), so 426: the sword was 5% too big. It is 1.6 m long, in play too.
- 2026-12-27, K: the pictures in the character select are right, but they belong in the mod itself. Installing them as a mod of their own had made Fluffy put back its UBW, v0.20.0 (all 124 files of that zip were in the game folder, the log has no line of the title's blade): the title screen wasn't tested. Full zip of **v0.36.3-alpha**, the first since 0.20.0: 130 files; its natives are byte for byte those in the game folder, only the script there was old and is new again.
- 2026-12-27, K's run of v0.36.3-alpha: title screen and character select are right. The value in the log line of `menu_blade.lua` is out again (with the next build).
- 2026-12-27, K: no blade on the title screen again, with v0.36.3-alpha, the version that had shown it in the morning. The log has it made ("on V's back", 10 s after the start) and no error; made once, so never lost with its V. **v0.36.4-alpha:** `menu_blade.lua` writes a line for each change on the title screen (marked TEST: who is drawn, the blade's state, how far it is from his chest); out again once the cause is found.
- 2026-12-27, the log of v0.36.4-alpha: the blade hangs on V's back, 0.3 m from the chest joint, switched on, but its mesh has 0 materials and isn't ready to draw, and that stays so. `setMesh` got its file 10 s after a cold start, most likely before the game had loaded it, and a mesh never gets it later. Fits all runs before: seen whenever a second one was made (the "wrong" V first, scripts reset), never when there was only one. **v0.36.5-alpha:** as long as it has no materials it is made anew every 20 frames; the log says at which try it was there.
- 2026-12-27, K's run of v0.36.5-alpha: the blade is back on the title screen. Log: made once, with its material at the first try; so the making anew itself hasn't been needed yet.
- 2026-12-27, two more cold starts in the logs (21:02 and 21:21): both times the title's blade had no materials at the first try and was there at the second. So the cause (a mesh set before its file is loaded) and the cure of v0.36.5-alpha are proven; the log lines of `menu_blade.lua` can go with the next build.
- 2026-12-27, K's run of Nightmare's step 2 (v0.36.5-alpha): right but for the lock-on ("didn't feel like it"). Wishes: his body knocks over demons in a leap, but not those in DT; Shadow and Griffon can't be sent back from his back. **v0.37.0-alpha** (script and a new collider file, deployed, needs a restart, not run yet): all three; the first was the game's own fault, facts in `docs/NIGHTMARE.md`. The log line of the title's blade is out.
- 2026-12-27, K's run of v0.37.0-alpha: Recall aboard and demons in DT right; the leap throws demons too far; the glide sometimes has V's hand off Griffon's foot. Lock-on "seems to" work, but the log has three of four punches out of a turn 67 to 95 degrees off: the correction never took hold. **v0.37.1-alpha** (script, deployed, Reset Scripts, not run yet): that (a track's value ends with its last key), three throws to pick from, and V's hand kept on the foot. Facts: `docs/NIGHTMARE.md`, `docs/IDEAS.md`.
- 2026-12-27, K's run of v0.37.1-alpha: all three better; the log confirms the lock-on (1 to 4 degrees off). In the glide his hand was up to 0.23 m off the foot for a moment, not looked into yet. K's idea: lock-on + back + B on Nightmare as a launcher, with the uppercut of Combo A at once (being settled with him).
- 2026-12-27, settled with K: Rook Lift, a launcher for Nightmare (`docs/NIGHTMARE.md`, *Built*). **v0.38.0-alpha** (script, deployed, Reset Scripts, not run yet): that; the short throw of the leap is fixed. He would also like names for the Mirage Edge moves (chess, as V's own), a topic of its own.
- 2026-12-27, K's run of v0.38.0-alpha: Rook Lift works; too quick, a little jerky, cancels into itself, the left punch after it "way too slow" (it was the first punch: a fault of the script's), its burst a bit much. The glide: the 0.2 m were in the very last frame, as he lets go. **v0.38.1-alpha** (script, deployed, Reset Scripts, not run yet): all of that, and the choice of the punch out of a turn.
- 2026-12-27, K's run of v0.38.1-alpha: Rook Lift's speed, start, left punch and look are right; once per combo is wrong. **v0.38.2-alpha** (script, deployed, Reset Scripts, not run yet): it only can't follow on itself.
- 2026-12-27, K's run of v0.38.2-alpha: Rook Lift accepted. The log: it missed targets more than 90 degrees round, the left punch after it hardly turned. **v0.39.0-alpha** (script and three new effects, deployed, full restart, not run yet): both turn all the way, Combo B's start turns as well; Combo B from 90 to 150 after the second punch, with a flash at his eye, three to pick from. Next: K's pick, then Rook Lift and Combo B's new rule in the list of skills (for sale or not: K).
- 2026-12-28, K's run of v0.39.0-alpha: all right (log: targets 157 and -159 degrees off struck dead on). K's pick for the flash: his own, but with its sound; Rook Lift is not for sale, the Shoulder Bash can be. **v0.39.1-alpha** (script, one menu page, deployed, full restart, not run yet): that sound, Rook Lift in the list of skills, Combo B's right input there. Next: step 4 (hits for Desperado's fists and under his arms in Combo B).
- 2026-12-28, K's run of v0.39.1-alpha: all right; Rook Lift's text is K's now. (The log's "Shadow pressed, not out" lines there are presses in the pause menu.) **v0.40.0-alpha** (script and one collider file, deployed, full restart, not run yet): step 4, hits under Combo B's arms and at Desperado's fists. Next: Nightmare Combo C (`docs/NIGHTMARE.md`, step 5), script only as far as one can tell.
- 2026-12-28, K's run of v0.40.0-alpha: Combo B's lower hit right; Desperado's slam hardly ever comes to pass (the sums: `docs/NIGHTMARE.md`). **v0.41.0-alpha** (script, one menu page, deployed, Reset Scripts, not run yet): Nightmare Combo C, for sale. With it the five steps for Nightmare are built.
- 2026-12-28, K's run of v0.41.0-alpha: Combo C flows; silent. **v0.41.1-alpha** (script, deployed, Reset Scripts, not run yet): three sounds for it to pick from, and it follows on Rook Lift after a pause (K's idea).
- 2026-12-28, K's run of v0.41.1-alpha: "Nightmare is done". Sound: "Punch, heavier"; Rook Lift into Combo C "is kino". His log: no errors, 17 charges, 13 of them hit somebody, all with 250 damage. **v0.41.2-alpha** (deployed; full zip, the first since 0.36.3): only that sound, no log lines in `src/nightmare.lua`. Handoff rewritten; `docs/FAMILIARS.md` and `docs/CONTROLS.md` are its finished parts. Next, in a new chat: demon capture.
- 2026-12-28: the grill for the demon capture, three rounds (IDEAS). **v0.42.0-alpha** (script and one new motbank, deployed, full restart, not run yet): an Empusa Queen as the first test: getting on, standing, walking, running, turning, claws, both side attacks, a step back, the end; a bar up front, for the Behemoth, too; a button that puts a nearly weakened Queen before V.
- 2026-12-28, K's run of v0.42.0-alpha: the capture works, she obeys, steering and claws fine, the bow "is kino", the counter is the better side attack. Faults: idle as if healthy, the Behemoth's sounds and shaking, she vanishes after the stab; he wants V on her abdomen as on a chariot, near her waist, and the regular execution at the end. **v0.43.0-alpha** (script, one motion list, one motbank, deployed, full restart, not run yet): all of that.
- 2026-12-28, K's run of v0.43.0-alpha: getting on, her weakened pose and the end work. Faults: the execution out of step between the two, the camera far too wide with a vignette, no button to weaken a demon, she doesn't turn to the target, every hit throws demons away, stick back is a hop without an attack, no list of her attacks to pick from. **v0.44.0-alpha** (script, one motion list, one collider file, deployed, full restart, not run yet): all of that; a film and a table of her nine attacks for K.
- 2026-12-28, K's run of v0.44.0-alpha: she turns to the target and hits, combos hold, the execution is in step ("yes, finally"), the Behemoth fine. Faults: F6 dead, weakening by button only by way of the next hit (log: `setForceDying` failed each time), the camera wants to look down more, the counter is a poor finisher, the slam better but it neither flattens nor throws. **v0.45.0-alpha** (script only, deployed, Reset Scripts, not run yet): all of that.
- 2026-12-28, K's run of v0.45.0-alpha: weakening by button and F6 works, camera set by him (14 m, 18 degrees), the slam flattens Cainas and staggers Proto Angelo (log). His choice of the rest: both claws on stick back, walking backwards, jump and press, rush, the bite on held V Attack; Recall didn't work on the ride. **v0.46.0-alpha** (script and one collider file, deployed, full restart, not run yet): all of that.
- 2026-12-28, K's run of v0.46.0-alpha: rush, both claws, walking backwards and Recall fine. Faults: the demon in her claws twitches (it fell out of `DamageCaught` after 3 frames), no bite to be heard, the jump too high and too short, both claws spin her round and then turn into the rush, out of DT he jumped off without the execution. **v0.47.0-alpha** (script only, deployed, Reset Scripts, not run yet): all of that; her run 40 % faster; her inputs the same with and without lock-on (K).
- 2026-12-28, K's run of v0.47.0-alpha: jump, both claws, the end without DT, inputs and run fine. Faults: the demon still twitches (it stays in the state now; it is the motion), the bite too strong, its three new sounds bad, calling Nightmare threw V off. **v0.48.0-alpha** (script only, deployed, Reset Scripts, not run yet): all of that; the bite feeds V, and ends when the demon has nothing left.
- 2026-12-28, K's run of v0.48.0-alpha: the demon hangs "much better", damage and DT right, Nightmare can be called. "I think she's done except her tutorials and voice lines"; lines come last, for all demons. **v0.49.0-alpha** (script only, deployed, Reset Scripts, not run yet): her tutorial boxes, her chewing louder (four steps to pick from).
- 2026-12-28, K's run of v0.49.0-alpha: the boxes show, fit and turn; he wrote her final texts, the pattern for all others. Chewing: four times still a little soft, six or eight. Fault: both claws leave the demon beside her, not beneath. **v0.49.1-alpha** (script only, deployed, Reset Scripts, not run yet): all of that; the Behemoth's boxes after his pattern.
- 2026-12-28, K's run of v0.49.1-alpha: both claws "more or less" (log: distance right, but he lies 0.7 to 1.0 m to her left each time: the game turned her), the slam is fine, chewing eight times, the boxes fit; the Behemoth's title is BEHEMOTH BONDAGE, no full stops in hints. **v0.50.0-alpha** (script and one clip page, deployed, full restart, not run yet): the game's turning off for the ridden demon, his picks fixed, the ability Capture; the two switches in the script menu went with it.
- 2026-12-28, **v0.50.1-alpha** (script only, deployed, Reset Scripts): Capture with K's texts and before the Gainers.
- 2026-12-28, K says yes to all of the Proto Angelo's two rounds. **v0.51.0-alpha** (script, `pl0200_ubw_ride.motlist`, new `em0601_ubw_ride.rcol`; deployed, full restart, not run yet): V rides a Proto Angelo, hanging at his shoulder. Tested with a stand-in only (`tools/test_angelo.py`, 61 checks).
- 2026-12-28, K's run of v0.51.0-alpha: V hanging on the Proto Angelo is no good (thrown about, clips; camera, too). Log: launcher, slam, sweep, combo hit, both ways off ran as built. Restarted as a takeover from inside.
- 2026-12-28, K takes the embrace, with the demon on his knees; against v0.51.0: the camera turned all the time, one attack of the combo was a glitchy flick. **v0.52.0-alpha** (script, `pl0200_ubw_ride.motlist`; deployed, full restart, not run yet): V goes into the Proto Angelo; free camera, lock-on walks round the target, the combo's real second attack. Stand-in only (`tools/test_angelo.py`, 71 checks).
- 2026-12-28, K's run of v0.52.0-alpha: V hidden whole, the demon gets up on the spot, camera and walking fine, the pose of the way out right. Faults: in the embrace both stand in one place; the second attack of the combo is bad (K: the third follows the first, and the launcher); no sound and no shader as V comes out. **v0.52.1-alpha** (script, `pl0200_ubw_ride.motlist`; deployed, full restart, not run yet): all of that; directions need lock-on. `tools/test_angelo.py` 76 checks.
- 2026-12-28, K's run of v0.52.1-alpha: embrace right, but the camera jumps back as it begins; two plumes of smoke in odd places; combo "hell yeah"; the launched demon lands before the sweep; directions with lock-on feel like a DMC character; the salute starts late and is cut off after its flash. "We really got something on our hands with this one." **v0.52.2-alpha** (script, `pl0200_ubw_ride.motlist`; deployed, full restart, not run yet): all of that. `tools/test_angelo.py` 78 checks.
- 2026-12-28, K's run of v0.52.2-alpha: still a camera jump; a thin plume off sideways at the knight; the lights a little too bright; the launcher into the sweep connects on small demons; the salute good, its way back without impact. **v0.52.3-alpha** (script only; deployed, Reset Scripts, not run yet): all of that. `tools/test_angelo.py` 79 checks, `tools/test_ride_camera.py` 25.
- 2026-12-28, K's run of v0.52.3-alpha: the camera is still, now the pair teleports at the embrace; the way out acceptable, could be smoother; the plume is still there, the ink hidden by the lights, which should go; no lavender glow as on Cavaliere Angelo; the salute right; the dash stutters where it loops. Log: no leap of the camera in the embrace. **v0.52.4-alpha** (script, `pl0200_ubw_ride.motlist`; deployed, full restart, not run yet): all of that. `tools/test_angelo.py` 82 checks, `tools/test_ride_camera.py` 26.
- 2026-12-28, K's run of v0.52.4-alpha: the pair stays put, the camera is smooth both ways, no plume, the dash loops. The shape isn't seen as V goes in; on the way out it stands there stiff and goes at once, better before; the ink too brief. Log: way out, the shape had no motion; way in, the right one. K's game runs at about 115 frames a second: count in `ticks`, not in frames. **v0.52.5-alpha** (script; deployed, Reset Scripts, not run yet): the shape made as the game makes it, the way out as in v0.52.3, five inks. `tools/test_angelo.py` 83 checks.
- 2026-12-28, K's run of v0.52.5-alpha: the shape is seen, in place and in pose both ways, but a ghost V, not lavender; the ink a touch too much, he meant slower, not more. **v0.52.6-alpha** (script; deployed, Reset Scripts, not run yet): the shape's rim in violet, two sliders for it, one ink at 0.4 of its speed. `tools/test_angelo.py` 83 checks. Next chat: the grill for his moveset.
- 2026-12-29, K's run of v0.52.6-alpha: glow picked (6.0, 1.0: as bright as the slider went, lavender), the ink is fine, once no execution on the way out. **v0.52.7-alpha** (script, deployed, Reset Scripts, not run yet): that is fixed (`abide` in `ride.lua`), his pick is fixed in, sliders out, and the log lines of the shape, the camera's leaps, `arrive`, `leap`, `skewer`, `air` and `cane_combo`.
- 2026-12-29, the moveset of the Proto Angelo, rounds 1 and 2 of the grill (IDEAS). **v0.53.0-alpha** (script and `em0601_ubw_scudo.motbank`): his desperate mode with V in him (1.3, the glow), the first slash from 16 on, the fire on his sword as V's sign, the dodge on lock-on + direction + jump (the Scudo's runs, his slide), V Attack out of the slide = the spin into the sweep, the guard on the book's button. `tools/test_angelo.py` 107 checks.
- 2026-12-29, K's run of v0.53.0-alpha: pace, dodges, guard, leaving are fine. Faults: the sword never burned; it snaps from place to place where there is no motion between (back dodge into walking with lock-on, the stick held back after it); the sound of the dodge to the sides "dumb"; back dodge and V Attack gave the launcher nearly always, for the stick is still back. Round 3 of the grill settled. **v0.54.0-alpha** (script): the aura's flag set in every frame; the sword is lowered by a motion of its own after the slide, the stick waits for a blend that is going on, longer blends into guard and dodge; three sounds for the dodge to pick from; out of the slide always the spin; V Attack held = the overhead; counters to the side and behind; V Attack in the guard; the threat on lock-on + taunt; the salute at 1.3. Found by the new test with random buttons: with the guard still held he broke off his own counter to guard again; only a new press does that now.
- 2026-12-29, K's run of v0.54.0-alpha: the sword burns, nothing snaps any more, spin out of the slide, held overhead, counters, threat fine. Faults: the hiss of the burning sword; the guard comes again by itself after a counter or an attack while its button is held; walking back cuts the sweep short; the threat should say "Exterminate..." alone. **v0.55.0-alpha** (script): those four; the Scudo's punch out of the dash, Vanguard on lock-on + forward alone; the switch for the fire is out.
- 2026-12-29, K's run of v0.55.0-alpha: the punch "is cool, I'd keep it"; guard, sweep, hiss, "Exterminate" right; V's trick is the dodge's sound. Faults: Vanguard out of the dash "inconsistent, pressing and not getting it" (forward went by where he runs, not by where the enemy is; and from afar he only ran on, up to two seconds, without a sign); he snaps into his stand after the counter (cut off 1.3 m from it); the launcher's follow-up misses since he is faster (55 ticks after it, they are 3 m up). **v0.56.0-alpha** (script): those three, and the perfect parry.
- 2026-12-29, K's run of v0.56.0-alpha: the perfect parry bounces Cainas and gives its bar (log; his gauge was full, 9997 > 10000), Baphomet's ice shells turned back seven times out of seven; Vanguard comes every time. Faults: the wait after the launcher is "sluggish", he wants timing rewarded; Vanguard "a little spammable". **v0.57.0-alpha** (script): no wait, the combo stays open instead; Vanguard's recovery (one every two seconds at best, was 1.3); it hits whoever gets in its way; demons to fight in the test menu.
- 2026-12-29, K's run of v0.57.0-alpha: the launcher's timing is good, Vanguard's recovery right ("could even be longer"), the charge stops at whoever is in the way, the spawner works. Two strikers at once: not sure (the log only names one). **v0.57.1-alpha** (script, on his PC, Reset Scripts, not run yet): he is free as he pulls the blade out of the ground (170, 0.26 s later); a log line for each one a parry bounces, numbered. The combo tree: tracks read, film made (kit `tree.py`), questions of round 4 put to K; nothing built.
- 2026-12-29, round 4 of the Proto Angelo's moveset (K): the pause as it is in the slash, yes; a sign, yes; stopping early with the overhead "if it looks good, if it looks crap, then no"; the quick launcher after the slash, too, yes; after a launcher: "I don't like the idea of spamming, but let's test it first". **v0.58.0-alpha** (script, on his PC, Reset Scripts, not run yet): the combo tree. Found on the way, a fault of the builds before (v0.57.1 has it, since when wasn't looked up): an attack that followed on itself didn't count anew (`set` in `ride.lua`), so Vanguard pressed in Vanguard's recovery was cut off after 20 frames, before its hit; fixed.
- 2026-12-29, K's run of v0.58.0: combo and flurry work, the glint "awesome" (stays, the choice is gone); trail "barely there", orange doesn't suit him; the overhead after the first swing "almost perfect", with a stutter, after the later ones it snaps back: out; quick launcher good, out of itself "a little meh", but "it's fine", stays; Vanguard fine. Log: two Cainas bounced in one parry (16:09:31), so that is proven, its log lines are out. His taps for the flurry: 0.34 to 0.85 s after the hit, mostly 0.5 to 0.6; for the sweep up to 0.31. **v0.58.1-alpha** (script, on his PC, Reset Scripts, not run yet): the overhead begins at the frame that is the pose he has; none after swings 2 and 3; trails of all his sword attacks are ours, four colours and a strength to pick from in the menu.
- 2026-12-29, K's run of v0.58.1: the overhead after the first swing and after a late tap in the plain combo "good now"; trail: violet, six layers (his settings file); stopping after swing 2 "he pulls the sword to the opposite side of his body in a jerk with no sound", after swing 3 "almost okay"; the side attacks "don't look that good and don't feel very deliberate", out. **v0.58.2-alpha** (script, on his PC, Reset Scripts, not run yet): new ways home after swings 2 and 3 (they lose their pace, then slash 0 from 76, sweep 10 from 42, with a sound and a step), side attacks out (turns 9090, 9091), the trail's menu gone.
- 2026-12-29, K's run of v0.58.2: the ways home after swings 2 and 3 and the trail are good, side attacks gone as he wanted. The dodge to the sides "looks dumb" at its pace; and he doesn't react to being hit: K wants the enemy's super armour for him, full when V takes him, a perfect parry free, the held guard at half. **v0.59.0-alpha** (script, on his PC, Reset Scripts, not run yet): the dodge at the motion's own speed; the armour by the game's own count, the shake, four staggers. Leap and thrust: sums done, cutting it proposed to K. Damage of all three demons counted (IDEAS), nothing changed.
- 2026-12-29, K without a run of v0.59.0: leap and thrust cut, "so we can be done with proto"; the captured demons' damage by Nightmare's measure, slightly under it. **v0.60.0-alpha** (script, on his PC, Reset Scripts, not run yet, holds all of v0.59.0): damage of Proto Angelo, Queen and Behemoth; a bar of DT lasts six seconds instead of three, with a slider; log lines of what hits really take, Nightmare's too.
- 2026-12-29, K's run of v0.60.0: the dodge to the sides stays as it is; the shake he saw once and not again; damage he won't test, it is to be proven from the numbers, slightly under Nightmare for each input, never under Shadow or V, DT in proportion; High Treason and Death March stay, the title should have to do with memories or chess, Vanguard becomes "Arc of" something. His log: 14 blows on the armour all counted; every hit takes half its number, Nightmare's as well. **v0.61.0-alpha** (script, on his PC, Reset Scripts, not run yet): the shake from Chest to Hip; numbers by a quarter of what each demon does to a player, with floor and ceiling; a bar lasts 5.5, 7 and 6.5 s; `tools/dps.py`; slider and log lines of the damage out; proposals for the two names in the boxes.
- 2026-12-29, K's run of v0.61.0: the shake works. Names: PROTO ANGELO BROKEN, Arc of Remembrance; the ATTACK box "Press .. to attack and perform combos"; the rest of the texts is fine. **v0.61.1-alpha** (script, on his PC, Reset Scripts): these, "CHECK armour" out. Before Nobody he asks whether any of the others is worth doing: looked at with models and numbers (IDEAS, *Are the others worth it?*).
- 2026-12-29, K: it stays at three demons; Capture shall be cheaper or free and built in; finishing touches from tomorrow. Before that the lessons of the Proto Angelo held against the other two. **v0.62.0-alpha** (script, on his PC, Reset Scripts, not run yet): IDEAS, *What the Proto Angelo taught*. New tests for all of it, and pressing at random for both demons.
- 2026-12-30, K: the Queen's damage stays as balanced; a kill with her bite shall make her 20 % faster; the bite onto the book's button. **v0.63.0-alpha** (script, on his PC, Reset Scripts, not run yet; nor is v0.62.0). HANDOFF turned from demon capture to the finishing touches; the old text of its item 1 is in git (e26f232).
- 2026-12-30, K's run of v0.62.0 and v0.63.0 in one (log): the Queen's bite on the book's button, the rush of both claws twice, claw into slam and the power-up after a kill work; "powered up: true" comes 9 ms after the kill. Her pace: her frames are the table's in every attack and her rate is 1.00, so the game's own pace does **not** come on top of ours. Five both claws, five hits. The Behemoth's attacks write nothing into the log, so his two doubts were followed up in the files. Faults: "doubled lash inputs", demons pushed out of the lashes, writhing too loud, it turns round with the stick back though locked on, Backblast missing in its box; the Queen's attacks with a direction should need lock-on (on 28 Dec, v0.47.0, he had it the other way). **v0.64.0-alpha** (script, on his PC, Reset Scripts, not run yet): all of these, and Capture free and built in. Clips of V's lines and the file of all texts are with him.
- 2026-12-30, K's run of v0.64.0: the lashes, the drawing in, the Behemoth's way backwards and lock-on for the Queen's directions work; the writhing's choices changed nothing. Decided: free cameras for the two big ones (same distance, same angle), the Queen strafes at 1.5 and dodges if she has a hop, no dodge for the Behemoth; back without lock-on turns her round; the Proto Angelo's strafe is too slow; two lines of V's for her meal, and cries for the victim; the Cane's texts done, Mirage Edge perhaps renamed. **v0.65.0-alpha** (script and natives, full restart, not run yet): all of it but the name; four filters for V's voice inside the Proto Angelo are with him.
- 2026-12-30, K's run of v0.65.0: cameras good; the writhing "sounds empty" in any way but the game's, so it stays; the Queen's back dodge is her walk back again, out with it; her walk to the sides looks bad, her side step amazing: both as clean loops; the Proto Angelo's strafe right in speed, wrong in sound; cries rarer than the bites; Riots too low for her mouth; "snatching a pyrobat out of the air to eat is super kino"; the leap should go on out of claws that are in the ground; the Behemoth's directions with lock-on, too. Filter B for V in the Angelo, also for the lines of the tattoos. Mirage Edge is now Vorpal Blade. **v0.66.0-alpha** (script and natives, full restart, not run yet): all of it. The log's errors at 17:32 to 17:35 are missions left while riding (known, harmless).
- 2026-12-30, K's run of v0.66.0: leap out of the claws, strafe sounds, lock-on on the Behemoth, the page's name and Capture on/off right; "running on" is his pick, but the way back "restarts itself"; Riots a little too close to her head; no cries; of V's lines in the Angelo only the tattoos', and "some echo-y mids were missing". Causes: the loop went through her stand; each cry was stopped and called in one frame, which cancels it; most of V's lines are in the tracks of gestures he doesn't make in there; the Angelo's recordings have a ring of half a second and more at 1.2 to 2.5 kHz. **v0.67.0-alpha** (script, Queen's motion list, V's bank; full restart, not run yet).
- 2026-12-30, K's run of v0.67.0: way back, voice and filter in the Proto Angelo right; of the cries "a new noise, I think, not sure": they lay 10 to 12 dB under her chewing. His texts for all skills came (names: Pawn Splitter, En Passant, Blitz, Load, Over Load, Windmill, Swallow's Tail); High Time's name is open. **v0.68.0-alpha** (script, the Queen's voice bank and motion list; full restart, not run yet): the texts, the cries as events of ours with a gain of their own, the other way back and the CHECK lines of the voice out.
- 2026-12-30, K on the Scudo's swings: worth doing, in Combo A's place (he never cared for it), four swings ("fourth one is more kino"), timed after the other characters' combos, damage measured against them and against V's own cane, flashes where a pause is over; the shield's bash not. High Time is High Strung. **v0.69.0-alpha** (script, blade's motion list, hits; full restart, not run yet): all of it.
- 2026-12-30, K's run of v0.69.0: the blows land where they look; but the flurry is "loose and underbaked", V floats, the timing isn't a DMC character's, the ender "like the combo just stopped"; the flash far stronger than on the Proto Angelo, whose own sound would fit better; the texts all fit. Measured: V stood 25 to 35 cm over the ground (scaled as Vergil, the Scudo's legs are 1.25 m to his 0.89), the blade never stopped and was half as fast as the others'. The last blow's values were Nero's finisher's already. **v0.70.0-alpha** (script, blade's motion list, hits, flash, Nightmare's bank; full restart, not run yet): all of that.
- 2026-12-30, K's run of v0.70.0: better, "not quite there yet"; pauses and motion taken as right. Hilt through his head at the first strike, arm twisted from the third to the fourth, jerks; sword at weak angles and off his hand; the cane "sticks out from between his fingers" and should be flipped "between grip positions (icepick, upwards) in a cool and twirly way"; no sound of the flash; the ender could have Nero's distortion wave. **v0.71.0-alpha** (script, blade's motion list, three banks, the wave; full restart, not run yet): the four swings are one take now, with arms, grip and cane of V's own (`build/flurry.py`, `build/arms.py`).
- 2026-12-30, K's run of v0.71.0: "much better"; the sword sits in his hand and the poses are strong; the bent air of the last blow is "perfect"; "way too many" spins, he had meant only the one that keeps the cane from clipping; V bounces in the end pose when the next swing is delayed, and readies a swing that never comes instead of holding it; the flash is still silent. **v0.72.0-alpha** (script, blade's motion list, the sword's sounds; full restart, not run yet): poses held until no next swing can come, one spin, the flash from the sword.
- 2026-12-31, K's run of v0.72.0: the bounce is gone, but "all the motion is gone from the end, so V now feels like an anime character instead of a DMC5 character", "too dead and static"; the one spin "seems fine". His idea: study how Nero's swings time out and are pressed late, "the next most human DMC5 character", and bring that over. **v0.73.0-alpha** (script, blade's motion list; full restart, not run yet): Nero's settling in V's poses, a slower way home.
- 2026-12-31, K's run of v0.73.0: "he feels good now", the bounce is gone, the way home not too slow; weak poses suit V. One bad pose: after the finisher, before neutral, the cane hangs upright "like the older Mirage Edge end poses"; the flash still silent (log: it came six times). Found: the game never read our `wp08_001_bst`, `em0103_v` and `em0601_sfx`, as its archives still have them. **v0.74.0-alpha** (script, blade's motion list; full zip for Fluffy, not run yet): the finisher's way home; `tools/live.py`.
- 2026-12-31, K's run of v0.74.0 (installed with Fluffy): the finisher's way home is right, "Combo A is indeed finished"; the flash is heard, stays for now, with a tick box; cries and steps next round. Over Load: "flat ends of the wave texture", and no sound at the second stage. Found: the ends are Capcom's, the missing sound is, too. **v0.75.0-alpha** (script, waves; copied, full restart, not run yet): both; the pace slider and the flash's log line out.
- 2026-12-31, K's run of v0.75.0: the waves are clean, the stages' sound "great, keep it", Load right. The Queen is mute, chewing and all; the Proto Angelo's side steps right in time, too high; V's filter in there "still has no mids". Asked: Over Load's range (Vergil's, outside Sin Devil Trigger), V's gestures on the Proto Angelo (not cheap: no). **v0.76.0-alpha** (script, three sound banks; copied, full restart, not run yet): the Queen's bank whole, the steps' metal five semitones down over his own thud, filter F, the stages' tick box out.
- 2026-12-31, K's run of v0.76.0: chewing back, the prey heard at last, "though they cut each other off"; side steps "great"; the voice in the Proto Angelo "good finally". Next the script menu, his rule for it in HANDOFF. **v0.77.0-alpha** (script, the Queen's bank and list; copied, full restart, not run yet): each cry to its end.
- 2026-12-31, the script's menu settled with K (his: options nested under their feature, shown only while it is on; Cane Combo a feature of its own; Gambit's input goes with canes or blade). **v0.78.0-alpha** (script only; copied, not run yet): *Features* with seven tick boxes; each switched off is the game as it was, its skills off the lists but still bought; the jump slider (7.5 m), cane shadows and rumble boxes out. Now given back to the game when switched off or reset: Nightmare's arrivals and camera, the height for Shadow's air summon.
- 2026-12-31, K's run of v0.78.0: menu and all features off and on right; prey cries seem to play to their end; the shop with features off not tried. The jam for V's lines begins.
- 2026-12-31, **v0.79.0-alpha** (script only; copied, not run yet): V speaks to the captured demons' moves with lines of his the game has (K: "Crush them", "Skewer them" and the like instead of new ones for Pounce and both claws), the others with stand-ins; the 12 s between the devour lines, our invention, are gone.
- 2026-12-31, **v0.80.0-alpha** (script only; copied, not run yet): the HUD off by F8 for K's recordings, from Power Chord's history, with the game's own keyboard instead of `is_key_down`.
- 2026-12-31, **v0.81.0-alpha** (script only; copied, not run yet): *For testing*, "Geryon (test)": the horse as an object of our own, shrunk, on seven motions round V. Decides whether Geryon Rider is built before the release.
- 2027-01-01, K's run of v0.81.0: Geryon is there, stands, moves; fire missing, hooves slide (most in the walk), moves cut off. **v0.82.0-alpha** (script only; copied, not run yet): gaits with start and stop, bend by the turn, the engine's own way, his fire, size 0.46, and a rider to choose: nobody, the knight, the knight with V's head.
- 2027-01-01, K's run of v0.82.0: Knightfall has what it takes; wrong: size, V's head in the collar, the weapon, no reins. Log: no errors, the hooves drift 7 % of the way in a straight walk, 16 to 20 % in a tight turn. **v0.83.0-alpha** (script only; copied, not run yet): size 0.65, the head deeper, the knight's lance with its own motions, the reins. The design (first round of questions) is with K.
- 2027-01-01, K's run of v0.83.0: too big; the weapon's effect lay under the horse; reins through his neck; attacks quick and floaty. K's design for Knightfall settled (`KNIGHTFALL.md`). **v0.84.0-alpha** (script only; copied, not run yet): size 0.50, effects on weapon and mantle, the game's own rein cloth, pace 1.25.
- 2027-01-01, K's run of v0.84.0: size, V's head, lightning, mantle good ("looks sick"); the reins flop wildly and look too large. Cause: they hung on the horse instead of the knight, so their cloth had no shapes and its ends were tied to themselves. **v0.84.1-alpha** (script only; copied, not run yet): hung as the gallery has them.
- 2027-01-01, **v0.85.0-alpha** (script and one new native, so a full restart; copied, not run yet; K hadn't tried v0.84.1): Knightfall to play. `geryon.lua` became `knightfall.lua`.
- 2027-01-01, K's run of v0.85.0: playable; faults and causes in `KNIGHTFALL.md`. **v0.86.0-alpha** (script only; copied, not run yet): hits and turns in their time, the button ends it, weapon in the hand, reins as a curve of ours, slashes outward, a bigger leap.
- 2027-01-01, K's run of v0.86.0: hits, slashes outward and button right; the leap ended the ride, reins through the shoulders, fire in the pause menu (`KNIGHTFALL.md`). **v0.87.0-alpha** (script only; copied, not run yet): these three, and the attacks as settled with him: launcher, charge, dive, riding past.
- 2027-01-01, K's run of v0.87.0: leap, riding past and reins good; launcher, dive, turning, fire and the gallop's loop not (`KNIGHTFALL.md`). **v0.88.0-alpha** (script and `pl0200_UBW_Knightfall.rcol`: full restart; copied, not run yet): the boss's own launcher, the combo on the spot with the horse's stamp, wheel at speed, dive at any time in the leap, charge as long as it is held, steady speed, all of the fire stopped in the pause menu.
- 2027-01-01, K's run of v0.88.0: launcher, combo on the spot, dive and charge work, and look "horrible"; flickering at a gallop, a slide on the spot, the fire still burns in the pause menu. Measured why as far as it goes (`KNIGHTFALL.md`, *Now*). Work goes on in a new chat.
- 2027-01-01, **v0.88.1-alpha** (script only: Reset Scripts): the stick may pass through its centre without him braking; a recorder for the flicker, the slide and the fire, which goes again after K's run. The boss's thinking read: launcher and crash were ours, not his; K wants his own launcher and his stamp (`KNIGHTFALL.md`).
- 2027-01-01, K's run of v0.88.1: slides when called at a walk, flickers at every loop, the wheel at a gallop comes now and looks poor. **v0.88.2-alpha** (script only): flicker, slide and the fire in the pause fixed, all three proven by the recording (`KNIGHTFALL.md`, *Now*).
- 2027-01-01, K's run of v0.88.2: no slide, no flicker, the fire stops in the pause. **v0.89.0-alpha** (script and `ubw_knightfall.pfb`: full restart): horse and knight out of Capcom's own gallery setup; the recorder is out.
- 2027-01-01, K's run of v0.89.0: complete, reins and pause good, but neither legs nor blows move. Cause: the gallery's motion layers have a motion of their own. **v0.89.1-alpha** (script and four prefabs: full restart): the boss's layers, and his effects, sounds and voices on horse, knight and weapon; the bow wave and the kick of the hooves at the gallop.
- 2027-01-01, K's run of v0.89.1: moves, sounds, effects are there. Poor: wind and dust at a gallop, the red in them, no way to hold the canter, trails beside the blade, a rider like a statue a bit above the saddle. **v0.90.0-alpha** (script and natives: full restart): all of that; the players' sprint and his skid's dust to choose, seat as in the boss's prefab, the rider gives with the horse, the sword arm swung out once and not twice, bent gaits without their own sounds.
- 2027-01-01, K's run of v0.90.0: rider, seat, slashes, trails, sounds good; wind at a gallop great. **v0.90.1-alpha** (script and natives: full restart): dust and stones one can see (his fade near the camera), a burst and the sprint's gust when he breaks into the gallop, that after one second, no red anywhere, the reins' own motion so that they stay on both sides.
- 2027-01-01, K's run of v0.90.1: Stinger's dust it is, but not with such stones, and nothing of the boss's at a gallop; no gust, no burst; the reins beat about. **v0.90.2-alpha** (script and natives: full restart): that dust alone, gravel for stones, a smaller one at the canter; the beginning of the gallop anew, with his kick-off, snort and the gust; the reins limp again, begun from the hanging pose.
- 2027-01-01, K's run of v0.90.2: dust good, stones too small, sounds of the gallop's beginning good, no effect seen, sparks missed, reins worse than ever. **v0.90.3-alpha** (script and natives: full restart): reins as in v0.89.0, middling stones, blue sparks back in leap, stamp and skid, four effects to choose from for the gallop's beginning, the boss's own dust as a tick box.
- 2027-01-01, K's run of v0.90.3: dust, stones, sparks good; warp smoke and the sprint's beginning picked, the Behemoth's out; reins to be left alone; wants a slight hit stop at the leap's landing, and misses a motion that marks the burst into the gallop. **v0.90.4-alpha** (script and natives: full restart): the picks fixed, the choices gone; hit stop at the landing (0.1 for 5 ticks, slider). Read: the ground picks the dust's layers as it does for the game's footsteps; the boss has three motions for setting off (`docs/KNIGHTFALL.md`).
- 2027-01-01, K's run of v0.90.4: hit stop at the landing good as it was, the gallop's beginning fine, dust on water not tested. "If you leap from a gallop, you should be galloping already at the landing out of the hitstop without the sounds and effects that start the gallop"; white hair while riding.
- v0.90.5: the hit stop fixed at 5 ticks, slider out. A leap out of the gallop (or the charge) goes on in the gallop's loop two frames after his time runs again, at frame 7, where both front hooves stand as they do in the landing (kit `leapgallop.py`); bow wave and sprint go on through the leap, the dust stops in the air; let go in the air he brakes, and the next jump waits for that blend (14 ticks). White hair. The stand-in's hit stop now really slows his time.
- 2027-01-01, K's run of v0.90.5: all three work. His answers on the launcher and the burst (KNIGHTFALL, *Now*). **v0.91.0-alpha** (script and natives: full restart): the launcher as a finished motion with the boss's thrust up, his sounds and effects; on the spot with the horse stepping round or rearing, to choose; riding, lance drawn back, up beside the target, braking. The old launcher out of `9` and `90`, and its wheel, are gone.
- 2027-01-01, K's run of v0.91.0: rearing is right, its timing isn't; turning good; he misses the skid before it; slash good, "jump out of the rearing is kino"; hit stop fine; ground effects "too much", a gash would be enough; each combo moved him back until he was out of reach; the weapon loses its particles, most of all after the dive. **v0.92.0-alpha** (script and natives: full restart): full crouch, and the horse rises with the lance; out of canter and gallop a skid on his haunches into it; launcher and crash close in on the target; cracks and clouds out, High Time's gash and small dust in; the weapon back to rest in the seat. The boss's steps round, the choice and the slider are out. Close by out of the gallop the launcher hits now, too (missed in v0.91.0 at 6 m and 8 m to the side).
- 2027-01-01, K's run of v0.92.0: timing right, closing in, gash, weapon's glow and the jump out of it good; into the crouch and down from the top "stiff and robotic"; no skid seen, "more like a sudden halt"; the horse makes no noise while his head goes wild; Torrent of Elden Ring as a reference for how he handles. **v0.93.0-alpha** (script and natives: full restart): crouch, rear and fall out of whole motions, neck and head behind the body; the part of the boss's skid in which he really slides, also out of a canter just begun or ending; the launcher keeps its target when lock-on is let go; whinny, snorts and breath. Read: no neigh in his bank; Torrent and Red Dead 2 (`docs/KNIGHTFALL.md`).
- 2027-01-02, K's run of v0.93.0: crouch and top pose "look good", skid "feels good", ready pose on the way in "kino jousting", jump fine, circle at a walk fine; down from the top "abrupt and hollow", no hooves heard, wants a little hit stop and shake; too many snorts, for the gallop starts anew at every turn. His ideas: Torrent and Rise of the Ronin as references; **the unified Knightfall** (Shadow's button = the boss's melee, Griffon's = his lightning, cane = his time bubbles). Looked up, nothing built: `docs/KNIGHTFALL.md`.
- 2027-01-02, **v0.94.0-alpha** (script and the horse's list of motions: full restart): down from the launcher by the boss's own fall and stomp (`20/94`) and his own end into the stand (`20/92`), with the stomp's sound on the hooves, his small shake and a tiny hit stop (slider); the same sound, shake and stop after turning round on the hind legs. Crimson Desert as a reference: yes (`docs/KNIGHTFALL.md`).
- 2027-01-02, K's run of v0.94.0: landing, out of the gallop and on the hind legs right, hit stop 3 "nailed it"; he could ride off earlier, there is a moment in which the horse stands and settles. No filming of other games for him. **v0.95.0-alpha** (script and the horse's list of motions: full restart): the gallop goes on: two starts to choose from, rearing start of the charge, rearing wheel, skid as he lets go, no start at a change of direction; off right out of the launcher's landing. Torrent's rules read out of Elden Ring's scripts (`docs/KNIGHTFALL.md`).
- 2027-01-02, K's run of v0.95.0: start C, the charge's rearing start "sicko kino", the wheel good; out of the stand "horrible" (the boss's start creeps), some wheels as he let go (the stick springs back), the skid lacks impact, landings without hit stop, no collision. **v0.96.0-alpha** (script, the horse's list of motions, the hits: full restart): off at once out of the stand; the boss's whole skid with its recoil; the same stomp, shake and hit stop at every landing; whoever he rides into is bumped, in a skid thrown over; no wheel as the stick springs back; start B out.
- 2027-01-02, K's run of v0.96.0: everything right; missing: collision at a walk, marks on the ground; too much: a second pop of dust, shake and hit stop after the skid. **v0.97.0-alpha** (script, the horse's list of motions, the hits, the gallop's effects: full restart): the second pop out; the horse has a body that pushes and is pushed; skid marks (two to pick from) and burning hoofprints out of Cavaliere's decal.
- 2027-01-02, K's run of v0.97.0: soft steps, pushing and marks right (one line for each hoof), but slower and slower, and a crash in a skid: our prints and marks never ended. **v0.98.0-alpha** (script, the hits, the gallop's effects: full restart): that mended, and the same in the sprint's beginning; whoever he jumps through flinches, whoever he lands on is thrown, not with V Attack; counts effects and pictures a second in the log for one run.
- 2027-01-02, K's run of v0.98.0: works; log: 1339 marks and prints asked for, none left, 118 to 120 pictures a second throughout. **v0.98.1-alpha** (script only: Reset Scripts): the counting and the tick box for the prints out. Next: the boss's stamp, in a new chat; what the files say about it is in `KNIGHTFALL.md`, and the workspace for Knightfall is one archive in the kit (`kfws.txz`).
- 2027-01-02, **v0.98.2-alpha** (script only: Reset Scripts): a test in *For testing*, the boss's electric floor with V as its owner, his size and half. The stamp read anew: he drives the lance into the ground with the hooves, the harm comes 33 frames later, the floor ends by a flag of its own (`KNIGHTFALL.md`).
- 2027-01-02, K's run of v0.98.2: the boss's floor hits nobody, neither demons nor V, half size looks as big as the whole, "quite ugly and poor"; it goes out when told. K doubts lightning as the end of the basic combo. The test is out again (script of the repo = v0.98.1 but for the version line).
- 2027-01-02, **v0.99.0-alpha** (script, Knightfall's three lists of motions, its hits, the gallop's effects: full restart): the combo on the spot ends in a thrust with the lance shooting out, the horse springing with it (two films, then five questions settled with K); the crash and its second rearing are gone; the boss's throwing out of the lance is back at the start of the charge, out of the gallop, too. Found on the way: weight classes don't decide how far a demon is thrown (`KNIGHTFALL.md`, *Now*).
- 2027-01-02, K's run of v0.99.0: thrust, medium throw and launcher into it accepted, the crash not missed; the bow "a little robotic", the ride out of it "like skipping an animation", the charge's start "a tiny touch too fast"; of three sounds the pierce alone. **v0.99.1-alpha** (script, Knightfall's three lists of motions, the gallop's effects: full restart): two bows to choose from, sinking until he springs, with the boss's own speed; out of a stand he leaves with the smoke and gust of his start; the charge's start as one motion that runs on into the gallop.
- 2027-01-02, K's run of v0.99.1: bow of 0.4 s, all accepted, the charge's start "kino now". **v0.99.2-alpha** (script, Knightfall's three lists of motions): the other bow and its choice out; the horse's right front hoof right again in the start of the gallop, the charge, the wheels and the left skid (bent by up to 15 degrees since v0.99.0, my mistake). Next: the questions on the unified Knightfall.
