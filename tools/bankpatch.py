"""Rebuild a Wwise v125 bank with some embedded WEMs replaced, and optional container edits.
Python 3, stdlib only (PCM WEM building lives in pcmwem.py)."""
import struct
from hirc import sections, hirc

PLUGIN_PCM = 0x00010001

def rebuild(bank, replace=None, plugin=None, ranseq=None):
    """replace: {wem_id: bytes}; plugin: {wem_id: plugin_id} for sounds using that wem;
    ranseq: {container_id: (mode, bits)} byte edits in place."""
    replace = replace or {}; plugin = plugin or {}; ranseq = ranseq or {}
    d = bytearray(bank); sec = sections(bytes(d)); objs = hirc(bytes(d), sec)
    o, sz = sec['DIDX']; dat = sec['DATA'][0]
    ents = [struct.unpack_from('<III', d, o + i) for i in range(0, sz, 12)]
    media = {wid: replace.get(wid, bytes(d[dat + off: dat + off + ln])) for wid, off, ln in ents}
    newdata = bytearray(); didx = bytearray(); sizes = {}
    for wid, _, _ in ents:
        while len(newdata) % 16: newdata.append(0)
        didx += struct.pack('<III', wid, len(newdata), len(media[wid])); sizes[wid] = len(media[wid])
        newdata += media[wid]
    # HIRC edits in place (sizes unchanged)
    h0, hs = sec['HIRC']; hirc_b = bytearray(d[h0 - 8: h0 + hs])
    for ob in objs.values():
        body = ob['off'] + 9 - (h0 - 8)
        if ob['type'] == 2 and ob['src'] in replace:
            struct.pack_into('<I', hirc_b, body + 9, sizes[ob['src']])
            if ob['src'] in plugin: struct.pack_into('<I', hirc_b, body, plugin[ob['src']])
        if ob['type'] == 5 and ob['id'] in ranseq:
            mode, bits = ranseq[ob['id']]
            at = body + ob['off_tail'] + 18 + 4  # avoid(2) tmode rmode | mode bits
            assert hirc_b[at] == ob['mode'] and hirc_b[at + 1] == ob['bits'], 'container layout check'
            hirc_b[at] = mode; hirc_b[at + 1] = bits
    out = bytearray()
    for tag in sections(bytes(d)):
        s0, ssz = sec[tag]
        if tag == 'DIDX': out += b'DIDX' + struct.pack('<I', len(didx)) + didx
        elif tag == 'DATA': out += b'DATA' + struct.pack('<I', len(newdata)) + newdata
        elif tag == 'HIRC': out += hirc_b
        else: out += d[s0 - 8: s0 + ssz]
    return bytes(out)


def set_pool(bank, container, wems, plugin_id=PLUGIN_PCM, mode=None, bits=None, template=None, seed=0xB1A4E):
    """Make random/sequence `container` play exactly `wems` (list of (wem_id, bytes)) in that order.
    Existing child sounds are reused in playlist order; extra sounds are cloned from `template`
    (a sound id, default the container's first child) with new ids, inserted after the template.
    Unused old children are detached from the container (left in the bank, unreferenced).
    Returns the new bank bytes."""
    import random
    rnd = random.Random(seed)
    d = bytes(bank); sec = sections(d); objs = hirc(d, sec)
    c = objs[container]; assert c['type'] == 5
    old = [pid for pid, _ in c['playlist']]
    template = template or old[0]
    used = set(objs) | {w for w, _ in wems}
    for o in objs.values():
        if o['type'] == 2: used.add(o['src'])
    def new_id():
        while True:
            i = rnd.randrange(0x01000000, 0x7FFFFFFF)
            if i not in used: used.add(i); return i
    # media: drop the WEMs of sounds we repurpose, add the new ones
    sound_ids, clones = [], []
    for n, (wid, _) in enumerate(wems):
        sid = old[n] if n < len(old) else new_id()
        sound_ids.append(sid)
        if n >= len(old): clones.append((sid, wid))
    repurposed = {objs[s]['src']: wems[n][0] for n, s in enumerate(old[:len(wems)])}
    detached = old[len(wems):]
    h0, hs = sec['HIRC']; hdr = d[h0 - 8: h0]; hb = d[h0: h0 + hs]
    count = struct.unpack_from('<I', hb, 0)[0]
    out = []; p = 4
    tbody = None
    for _ in range(count):
        t, s, i = struct.unpack_from('<BII', hb, p); raw = bytearray(hb[p: p + 5 + s]); p += 5 + s
        body = 9
        if t == 2 and i in sound_ids:
            n = sound_ids.index(i); wid, w = wems[n]
            struct.pack_into('<I', raw, body, plugin_id); struct.pack_into('<I', raw, body + 5, wid)
            struct.pack_into('<I', raw, body + 9, len(w))
        if t == 2 and i == template:
            tbody = bytes(raw)
        if t == 5 and i == container:
            ob = objs[i]; tail = body + ob['off_tail']
            head = raw[:tail + 24]
            if mode is not None: head[tail + 22] = mode
            if bits is not None: head[tail + 23] = bits
            kids = sorted(set(ob['children']) - set(detached) | set(sound_ids))
            new = head + struct.pack('<I', len(kids)) + b''.join(struct.pack('<I', k) for k in kids)
            new += struct.pack('<H', len(sound_ids)) + b''.join(struct.pack('<Ii', k, 50000) for k in sound_ids)
            struct.pack_into('<I', new, 1, len(new) - 5)
            raw = new
        out.append(bytes(raw))
        if t == 2 and i == template:
            for sid, wid in clones:
                cl = bytearray(tbody)
                struct.pack_into('<I', cl, 5, sid)
                w = dict(wems)[wid]
                struct.pack_into('<I', cl, body, plugin_id); struct.pack_into('<I', cl, body + 5, wid)
                struct.pack_into('<I', cl, body + 9, len(w))
                out.append(bytes(cl))
    newh = struct.pack('<I', len(out)) + b''.join(out)
    # media table
    o2, sz = sec['DIDX']
    ents = [struct.unpack_from('<III', d, o2 + i) for i in range(0, sz, 12)]
    dat = sec['DATA'][0]
    media = {wid: d[dat + off: dat + off + ln] for wid, off, ln in ents if wid not in repurposed}
    media.update(dict(wems))
    newdata = bytearray(); didx = bytearray()
    for wid in sorted(media):
        while len(newdata) % 16: newdata.append(0)
        didx += struct.pack('<III', wid, len(newdata), len(media[wid])); newdata += media[wid]
    res = bytearray()
    for tag in sec:
        s0, ssz = sec[tag]
        if tag == 'DIDX': res += b'DIDX' + struct.pack('<I', len(didx)) + didx
        elif tag == 'DATA': res += b'DATA' + struct.pack('<I', len(newdata)) + newdata
        elif tag == 'HIRC': res += b'HIRC' + struct.pack('<I', len(newh)) + newh
        else: res += d[s0 - 8: s0 + ssz]
    return bytes(res)
