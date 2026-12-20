"""Build Unlimited Blake Works: V's English voice bank + event list with one event per stanza, and the poem
table for the REFramework script (poems.lua). build/package.py puts everything together.
usage: python3 build_mod.py <vanilla pl0200_v.bnk.2.x64.en> <vanilla snd_pl0200_v.wel.11> <blocks dir> <out dir> [wem dir]
With [wem dir], K's stanza N is taken from Wwise's own output there (ubw_auguries_NN_<hash>.wem, Vorbis,
converted from wwise_input/ubw_auguries_NN.wav) instead of being stored as 16-bit PCM.
Stanza sources: ("v", wem_id, template_sound) reuses one of V's own takes; ("k", file) is one of K's
blocks (any format ffmpeg reads; levelled to V's reading level and stored as 16-bit PCM);
("req", request_id, seconds) is one of V's existing lines, played through its vanilla request."""
import os, re, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'tools'))
from hircedit import Bank, fnv1_32, wel_add, wel_remove
from pcmwem import pcm_wem
from bankpatch import PLUGIN_PCM

BOOK_EVENT, BOOK_REQ = 3785754320, 1165536672      # vanilla book voice (silenced; the script reads instead)
VOICE_MIXER = 663303014                             # actor-mixer holding V's lines
PLAY_TEMPLATE = 737566874                           # the book event's Play action (copied for new events)
PCM_TEMPLATE = 345184297                            # sound object cloned for K's PCM blocks
TARGET_RMS_DB = -28.2
PLUGIN_VORBIS = 0x00040001

POEMS = [  # (key, title, slot, stanzas); slot: neutral | dt_empty | forward | back (lock-on + direction) | circle
    ("auguries", "Auguries of Innocence", "neutral", [
        ("v", 1053620301, 345184297),               # stanza 1 is V: "To see a World in a Grain of Sand..."
        ("k*", "auguries_of_innocence_")]),         # then K's stanzas: auguries_of_innocence_<n>, n = 2, 3, ...
    ("angel", "The Angel that presided o'er my birth", "dt_empty", [("v", 438040676, 326481841)]),
    ("tyger", "The Tyger", "forward", [("k*", "tyger_")]),
    ("trish_pasta", "Trish Pasta", "circle", [("k*", "trish_pasta_")]),       # an easter egg; the last part ends with V's own "So it is written" (cutscene cut_m04_200, joined outside the repo)
    ("folly", "Proverbs of Hell", "back", [("req", 1947678887, 4.8)]),   # placeholder: V's "The hours of folly..."
]

def load(path):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', '48000', '-f', 's16le', '-'],
                         check=True, capture_output=True).stdout
    a = np.frombuffer(raw, '<i2').astype(np.float64) / 32768
    g = 10 ** ((TARGET_RMS_DB - 20 * np.log10(np.sqrt(np.mean(a ** 2)))) / 20)
    return (np.clip(a * g, -1, 1) * 32767).astype('<i2').tobytes()

def wem_seconds(w):
    import struct
    o = 12
    while o < len(w):
        cid, sz = w[o:o + 4], struct.unpack_from('<I', w, o + 4)[0]
        if cid == b'fmt ':
            fmt, ch, rate = struct.unpack_from('<HHI', w, o + 8); body = w[o + 8: o + 8 + sz]
            if fmt == 0xFFFF: return struct.unpack_from('<I', body, 0x18)[0] / rate
        if cid == b'data' and fmt == 0xFFFE: return sz / (2 * ch * rate)
        o += 8 + sz + (sz & 1)

def vorbis_wem(wem_dir, key, n):
    """Wwise-converted WEM for stanza n of poem `key` (newest if Wwise left several), or None."""
    if not wem_dir: return None
    hits = [f for f in os.listdir(wem_dir) if re.fullmatch(r'ubw_%s_%02d_[0-9A-F]+\.wem' % (key, n), f)]
    if not hits: return None
    f = max(hits, key=lambda h: os.path.getmtime(os.path.join(wem_dir, h)))
    w = open(os.path.join(wem_dir, f), 'rb').read()
    i = w.find(b'fmt '); tag = int.from_bytes(w[i + 8:i + 10], 'little')
    assert tag == 0xFFFF, '%s is not Vorbis (fmt tag 0x%04x): set the Wwise conversion to Vorbis' % (f, tag)
    return w

def main(bank_path, wel_path, blocks, out, wem_dir=None):
    bank = Bank(open(bank_path, 'rb').read()); wel = open(wel_path, 'rb').read()
    exts = {os.path.splitext(f)[0]: os.path.join(blocks, f) for f in os.listdir(blocks)}
    bank.empty_event(BOOK_EVENT)
    table, wel_new = [], []
    for key, title, slot, stanzas in POEMS:
        rows = []
        expanded = []
        for st in stanzas:                           # ("k*", prefix) -> every <prefix><n> block, in number order
            if st[0] != 'k*': expanded.append(st); continue
            nums = sorted(int(m.group(1)) for f in exts if (m := re.fullmatch(re.escape(st[1]) + r'(\d+)', f)))
            assert nums == list(range(nums[0], nums[0] + len(nums))), 'gap in stanza numbers: %s' % nums
            expanded += [('k', st[1] + str(n)) for n in nums]
        stanzas = expanded
        for n, st in enumerate(stanzas, 1):
            tag = 'blake_warks_%s_%02d' % (key, n)
            if st[0] == 'req': rows.append((st[1], st[2])); continue
            sid, eid, aid, req = (fnv1_32(tag + s) for s in ('_sound', '', '_play', '_request'))
            if st[0] == 'v':
                bank.clone_sound(st[2], sid, VOICE_MIXER, st[1])
                secs = wem_seconds(bank.media[st[1]])
            else:
                wid = fnv1_32(tag + '_wem')
                v = vorbis_wem(wem_dir, key, int(re.search(r'(\d+)$', st[1]).group(1)))
                if v:   # Wwise Vorbis, as V's own lines (the template sound is one of them)
                    bank.clone_sound(PCM_TEMPLATE, sid, VOICE_MIXER, wid, media=v, plugin=PLUGIN_VORBIS)
                    secs = wem_seconds(v)
                else:
                    w = pcm_wem(load(exts[st[1]]))
                    bank.clone_sound(PCM_TEMPLATE, sid, VOICE_MIXER, wid, media=w, plugin=PLUGIN_PCM)
                    secs = wem_seconds(w)
            bank.add_play_event(eid, aid, sid, PLAY_TEMPLATE)
            wel_new.append((req, eid)); rows.append((req, round(secs, 2)))
        table.append((key, title, slot, rows))
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, 'pl0200_v.bnk.2.x64.en'), 'wb').write(bank.build())
    # The page marker still posts BOOK_REQ; even with an empty event, the request takes V's voice slot and
    # cuts the stanza the script started. Removing the request makes the marker post nothing.
    wel = wel_add(wel, wel_new, BOOK_REQ)
    open(os.path.join(out, 'snd_pl0200_v.wel.11'), 'wb').write(wel_remove(wel, [BOOK_REQ]))
    lua = ['-- generated by build/build_mod.py: { key, title, slot, { {request id, seconds}, ... } }', 'return {']
    for key, title, slot, rows in table:
        lua.append('  { key = "%s", title = "%s", slot = "%s", stanzas = { %s } },' % (key, title.replace('"', '\\"'), slot,
                   ', '.join('{ %d, %.2f }' % r for r in rows)))
    lua.append('}')
    open(os.path.join(out, 'poems.lua'), 'w').write('\n'.join(lua) + '\n')

if __name__ == '__main__':
    main(*sys.argv[1:6])
