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
