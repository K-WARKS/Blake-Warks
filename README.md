# Unlimited Blake Works

DMC5 mod: V reads William Blake from his book (DT Recovery). A tap opens the book; holding keeps him
reading, page after page; each poem keeps a bookmark. Auguries of Innocence in full (V's own opening line,
then K's stanzas); "The Angel that presided o'er my birth" when DT is under one bar; lock-on + forward /
back are slots for more poems.

The game gives DT for reading in battle only. The option "DT Rhyme Downtime" (off by default) gives it away from enemies too, up to three bars.

Holding V's cane attack (B) summons canes in Vergil's sword formations; a tap is V's cane combo. They cost DT, weaken enemies
without killing them, and a thrown cane finishes a weakened enemy.

| Hold B with | Formation |
|---|---|
| nothing | Spiral Canes; hold again and let go to fire |
| lock-on + back | Storm Canes |
| lock-on + forward | Blistering Canes |
| lock-on + back, then forward | Heavy Rain Canes |

Tapping it on the ground does Vergil's two scabbard hits (Yamato Combo A) with the cane. It needs three bars of DT (none while his Bloody Palace taunt powers the cane up); with less
the cane bounces off as before, and a weakened
enemy in front still gets V's own finish.

Vorpal Blade (V's Mirage Edge, and called that in the code): D-pad left or right draws Vergil's spectral blade with three bars of DT, and puts it away again. It stays on V's back
and goes to his left hand for Combo A; it fades below one bar.

Colour (violet by default, or any RGB), shadows and rumble are in the REFramework menu.

Files: `reframework/autorun/unlimited_blake_works.lua` (from `src/`, poem table and canes put in by the build), V's voice bank + event
list (`natives/x64/sound/...`, `build/build_mod.py`) and the canes' effects (`build/build_cane_efx.py`, `build/build_sword_colours.py`)
and the combo's motions (`build/build_motions.py`), and Mirage Edge's blade, hits and effects (`build/build_mirage_edge.py`).
`build/package.py` makes the Fluffy Mod Manager zip.

State and next steps: [docs/HANDOFF.md](docs/HANDOFF.md); history: [docs/STATUS.md](docs/STATUS.md).

## Tools (`tools/`, Python 3, stdlib only unless noted)
| Script | Purpose |
|---|---|
| `hirc.py <bank>` | Wwise bank (v125 / Wwise 2017.1) reader: sections, DIDX, HIRC events, actions, random/sequence containers, sounds, parent links. |
| `events.py <bank>` | One line per event: target container, its mode, and every clip (WEM id and length). |
| `tree.py <bank>` | Event → action → container → sound tree. |
| `validate.py <vanilla bank> <vanilla wel> <bank> <wel> [wavs]` | Checks a build: vanilla content untouched, every request resolves, every stanza decodes (needs numpy and pyvgmstream). |
| `rsz.py <rszdmc5.json> <file>` | Fields of every component and FSM action in a prefab, FSM or collider file. |
| `mot.py <motlist> <id …>` | Motion lists: joints, keys, forward kinematics; prints a motion's sequence tracks (needs numpy). |
| `test_book.py`, `test_combo.py` `<script>` | The script against a stand-in game (needs lupa). |
| `wems.py` | WEM header info (channels, rate, sample count) without decoding. |

Extraction uses `tools/pak/pakx.py` from DMC5-Power-Chord.

Credits: K.
