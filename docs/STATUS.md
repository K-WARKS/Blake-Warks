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

## Sequence plan
- If the taunt is **one event → one random container**: flip that container to Sequence/step in the
  bank (mode byte 0→1, flags `0x12`→`0x10`, same size, no rebuild).
- If the game picks among **several events**: a REFramework script replaces the pick with a counter.

## Blocked / needs K
- Container decoding for transcription: auto mode blocked installing a third-party decoder
  (vgmstream binary and the `pyvgmstream` wheel). Identification goes through the in-game probe instead.

## Next
1. In-game probe (`scripts/probe/blake_probe.lua`, temporary): taunt with V several times, read
   `[BLAKE]` lines from the REFramework log.
2. Test (a) replace one line, (b) sequence, (c) add one line, (d) long-line cut-off.
