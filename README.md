# Unlimited Blake Works

DMC5 mod: V reads William Blake from his book (DT Recovery). A tap opens the book; holding keeps him
reading, page after page; each poem keeps a bookmark. Auguries of Innocence in full (V's own opening line,
then K's stanzas); "The Angel that presided o'er my birth" when the DT gauge is empty; lock-on + forward /
back are slots for more poems.

Files: `reframework/autorun/unlimited_blake_works.lua` (from `src/`, poem table filled in by the build) and
V's voice bank + event list (`natives/x64/sound/...`), built by `build/build_mod.py`.

Status, findings and next steps: [docs/STATUS.md](docs/STATUS.md).

## Tools (`tools/`, Python 3, stdlib only unless noted)
| Script | Purpose |
|---|---|
| `hirc.py <bank>` | Wwise bank (v125 / Wwise 2017.1) reader: sections, DIDX, HIRC events, actions, random/sequence containers, sounds, parent links. |
| `events.py <bank>` | One line per event: target container, its mode, and every clip (WEM id and length). |
| `tree.py <bank>` | Event → action → container → sound tree. |
| `validate.py <vanilla bank> <vanilla wel> <bank> <wel> [wavs]` | Checks a build: vanilla content untouched, every request resolves, every stanza decodes (needs numpy and pyvgmstream). |
| `rsz.py <rszdmc5.json> <file>` | Fields of every component and FSM action in a prefab, FSM or collider file. |
| `wems.py` | WEM header info (channels, rate, sample count) without decoding. |

Extraction uses `tools/pak/pakx.py` from DMC5-Power-Chord.

Credits: K.
