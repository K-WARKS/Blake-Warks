# V's Controls screen and Recall Familiar

Built and accepted by K (v0.17.4 to v0.20.0). Taken out of the handoff on 2026-12-28.

## Still to do: onto the shared module
**V's Controls screen on the shared module (K, 2026-12-23: one way for all his characters).** `src/controls.lua` of DMC5-Power-Chord, accepted by K for Dante, takes the place of ours; only a spec for V is needed (its head says what
   goes in; Dante's is in `src/dante_power_chord.lua`). It brings: descriptions that follow the rows (ours still show the old order's; V's start at `Options_txt_6000`), icons in them, the pause menu's overview, and a switch between
   our layout and the player's own vanilla one instead of "Restore V's vanilla controls". To solve there: V's list gets two *new* links (8, 9), the module only moves old ones; and our changed `Default`s have to go back (that overview goes by them).
   Facts: DMC5-Power-Chord, `docs/NATIVE_NOTES.md`, 4c.

## As built
**V's Controls screen and Recall Familiar (K, 2026-12-21; design settled and confirmed by K).** **Step 1 done** (v0.17.4, `src/controls.lua`, `tools/test_controls.py`; K's run of v0.17.3: rows, names, count right in pause,
   title and keyboard menus). **Steps 2 and 3 done**, K accepted v0.19.0 (`src/recall.lua`, `tools/test_recall.py`). His run's log: every tap jumped at frame 10 (Griffon `WarpReturn.Start` → `End`, Shadow `Start` →
   `MeltIn` → `End`); every hold's tattoos 2 frames after the order, on the frame the dissolve state began (`Retreat.Return` / `Retreat.Start`); the game's late `homeServant` left out each time; no errors.
   The clean-up after it is in (v0.19.1).
   **Come Back over walking: done, v0.20.0, accepted by K.** The arm only, a state of ours on his upper layer: `build/build_come_back.py` (`ComeBackU`), motion 190/90, `src/recall.lua`, method in `docs/STATE_MACHINES.md`. While he reads neither gesture nor line, the poem has priority.
   _His four hold lines were never heard_ (K, 2026-12-21; "accepted" in v0.19.0 didn't cover them): Come Back's motion says `SND_AUTO_PL0200_V_ORDER_BACK` at frame 6 through `WwiseFacialController.trigger`, and cut ours off; the end of Auto Attack
   (`resetAutoMode` at the Retreat's end) says another. Both are left out for 105 frames.
   Hold = 20 frames. Facts: MIRAGE_EDGE, *Sending a familiar back*, *Held buttons*, *V's upper layer*. The mouse icons: Auto Attack (key 6, XButton2) shows "4", Recall (5) "5": which thumb button is which, not yet checked. How the game builds the list and saves it:
   `docs/MIRAGE_EDGE.md` Facts, *Button menu*, *Sending a familiar back*.
   - Rows, pad and keyboard: Shadow; Griffon; Jump; V Attack / Finisher; Nightmare; Read Book (Charge DT); Lock-On; Change Target; Reset Camera; Auto Attack; Recall Familiar;
     Change Weapon (keyboard then Taunt, movement, camera as the game has them). Auto Attack stays GameAction 14; Change Weapon and Recall take GameActions 8 and 9 (flags 0x100, 0x200).
   - Defaults: pad Auto D-pad Up, Recall D-pad Down, Change Weapon LT (D-pad Left / Right free); keyboard Change Weapon Q, Auto mouse 5, Recall mouse 4. Built by a hook on
     `KeyAssign.init` / `KeyboardAssign.init` for V, so the menu's default button gives them too.
   - In the save, the game's way. Old saves once: K's own buttons stay; Auto moves only if still on its old default; new actions take their buttons only if free, else unbound.
     Our menu: "Restore V's vanilla controls" (for uninstalling). Two actions on one button: the game's own warning.
   - Change Weapon toggles cane / Mirage Edge as the D-pad does now; the raw D-pad code goes; the setting becomes "Mirage Edge on".
   - Recall (free, not Nightmare), as built: held + tap Griffon / Shadow out of the tattoos: `WarpReturn` beside V at once, with the Auto Attack end line. Held + hold (20 frames):
     `Retreat` (the game's effect and sound), V's tattoos at once, V's Come Back (only when he is free). A familiar in the tattoos: the game's own summon. Downed: nothing.
     No motion plays when Auto Attack runs out (K), only the line. The hold says K's lines.
   - Steps: (1) both lists and Change Weapon, with a short check of the row cap and where row names come from (script only); (2) Recall, tap and hold; (3) lines for the hold, K's recordings.
   After that: the text audit and the videos. Never tested: High Time under a low ceiling (K tests later).
   The ten single lines are PCM for now; levelled .wav files for K's Wwise are in his `wwise_input` (all current, 2026-12-21).
   The Tyger, the easter egg and the two lines are PCM; when K likes he converts `wwise_input/ubw_tyger_NN.wav`, `ubw_trish_pasta_NN.wav` and `ubw_get_thee_*.wav` in Wwise as he did Auguries: the poems' `.wem` go to `build_mod.py`'s wem folder, the two single lines to `build/lines`.
   All texts in the menus are placeholders: K audits them once the moves are in.
