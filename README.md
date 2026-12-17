# Blake-Warks

DMC5 mod: more William Blake lines for V's book-reading taunt, read in order instead of at random.

Status, findings and next steps: [docs/STATUS.md](docs/STATUS.md).

## Tools (`tools/`, Python 3, stdlib only)
| Script | Purpose |
|---|---|
| `hirc.py <bank>` | Wwise bank (v125 / Wwise 2017.1) reader: sections, DIDX, HIRC events, actions, random/sequence containers, sounds, parent links. |
| `events.py <bank>` | One line per event: target container, its mode, and every clip (WEM id and length). |
| `tree.py <bank>` | Event → action → container → sound tree. |
| `wems.py` | WEM header info (channels, rate, sample count) without decoding. |

Extraction uses `tools/pak/pakx.py` from DMC5-Power-Chord.

Credits: K.
