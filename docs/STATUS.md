# Status

_Last updated: 2026-12-17_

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

## Next
1. In-game probe v0.3: confirm which event/request each page plays.
   (v0.2 crashed the game at startup: it hooked `WwiseManager.postEvent` at load and read its
   `RequestInfo` pointer as a managed object. v0.3 hooks only `setPlayingId`, reads integers only,
   installs the hook on the frame after the book first opens, and resolves the event via
   `getEventIdByPlayingId` outside the hook.)
2. Find V's provoke motion and the frame range of Page2 so the page can be looped while held.
2. Test (a) replace one line, (b) sequence, (c) add one line, (d) long-line cut-off.
