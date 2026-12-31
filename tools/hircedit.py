"""Structural edits to a Wwise v125 bank: clone sounds, add events/actions, re-parent into an
actor-mixer, empty an event, swap media. Objects are kept as raw records and re-serialized.
Python 3, stdlib only."""
import struct
from hirc import sections, hirc

def fnv1_32(name):
    h = 0x811C9DC5
    for b in name.lower().encode():
        h = (h * 0x01000193) & 0xFFFFFFFF; h ^= b
    return h

class Bank:
    def __init__(self, data):
        self.d = bytes(data); self.sec = sections(self.d); self.objs = hirc(self.d, self.sec)
        h0, hs = self.sec['HIRC']; hb = self.d[h0:h0 + hs]; n = struct.unpack_from('<I', hb, 0)[0]
        self.recs = []; p = 4
        for _ in range(n):
            t, s, i = struct.unpack_from('<BII', hb, p); self.recs.append([t, i, bytearray(hb[p + 9: p + 5 + s])]); p += 5 + s
        o, sz = self.sec['DIDX']; dat = self.sec['DATA'][0]
        self.media = {}
        for k in range(0, sz, 12):
            wid, off, ln = struct.unpack_from('<III', self.d, o + k); self.media[wid] = self.d[dat + off: dat + off + ln]
        self.ids = {r[1] for r in self.recs}

    @property
    def number(self): return struct.unpack_from('<I', self.d, self.sec['BKHD'][0] + 4)[0]
    def rec(self, oid): return next(r for r in self.recs if r[1] == oid)
    def index(self, oid): return next(n for n, r in enumerate(self.recs) if r[1] == oid)

    def clone_sound(self, src_sound, new_id, parent, wem_id, media=None, plugin=None):
        """New sound object copied from src_sound, pointing at wem_id (existing media, or `media` bytes)."""
        assert new_id not in self.ids
        body = bytearray(self.rec(src_sound)[2]); o = self.objs[src_sound]
        if media is not None: self.media[wem_id] = media
        if plugin is not None: struct.pack_into('<I', body, 0, plugin)
        struct.pack_into('<I', body, 5, wem_id); struct.pack_into('<I', body, 9, len(self.media[wem_id]))
        pl = struct.unpack_from('<I', body, 0)[0]
        so = 14 + ((4 + struct.unpack_from('<I', body, 14)[0]) if pl & 0xF == 2 else 0)
        fx = body[so + 1]; po = so + 2 + ((1 + 7 * fx) if fx else 0) + 1 + 4
        struct.pack_into('<I', body, po, parent)
        self.recs.insert(self.index(parent), [2, new_id, body]); self.ids.add(new_id)
        self._add_child(parent, new_id)

    def _add_child(self, parent, child):
        r = self.rec(parent); assert r[0] == 7, 'actor-mixer parents only'
        b = r[2]; kids = self.objs[parent]['kids']
        k = len(kids); cs = len(b) - 4 - 4 * k
        cur = list(struct.unpack_from('<%dI' % k, b, cs + 4)); assert struct.unpack_from('<I', b, cs)[0] == k
        cur = sorted(set(cur) | {child}); self.objs[parent]['kids'] = cur
        r[2] = b[:cs] + struct.pack('<I', len(cur)) + b''.join(struct.pack('<I', c) for c in cur)

    def add_play_event(self, event_id, action_id, target, template_action):
        assert event_id not in self.ids and action_id not in self.ids
        a = bytearray(self.rec(template_action)[2]); assert struct.unpack_from('<H', a, 0)[0] == 0x0403
        struct.pack_into('<I', a, 2, target)
        self.recs.append([3, action_id, a]); self.recs.append([4, event_id, bytearray(b'\x01' + struct.pack('<I', action_id))])
        self.ids |= {event_id, action_id}

    def graft(self, other, events, prefix):
        """Events of another bank with everything they need, into this one: every object under a number of its own (fnv1 of prefix and old number), so that both banks may be loaded; recordings keep theirs, as the game's own banks do. {old event: new}"""
        need = set()
        def down(i):
            if i in need or i not in other.objs: return
            need.add(i)
            if other.objs[i]['type'] == 4: [(need.add(k), down(other.objs[k]['target'])) for k in other.objs[i]['actions']]; return      # an action may set off another event (the Fury's cries do): that one needs its own actions, or the whole bank is refused and everything in it is silent (the Queen, v0.74.0)
            [down(k) for k in other.objs[i]['kids']]; p = other.objs[i].get('parent')
            while p in other.objs and p not in need: need.add(p); p = other.objs[p].get('parent')      # the parents alone, not their other children
        acts = [a for e in events for a in other.objs[e]['actions']]; [down(other.objs[a]['target']) for a in acts]
        bodies = b''.join(bytes(b) for t, i, b in other.recs if i in need); need |= {i for t, i, b in other.recs if t not in (2, 3, 4, 5, 6, 7, 9) and struct.pack('<I', i) in bodies}      # attenuations, effects
        new = {i: fnv1_32('%s_%d' % (prefix, i)) for i in need | set(acts) | set(events)}; assert not set(new.values()) & self.ids and len(set(new.values())) == len(new)
        above, last = [], []
        for t, i, b in other.recs:
            if i not in new: continue
            b = bytearray(b)
            if t == 7:                                       # a mixer: only the children that come along
                kids = other.objs[i]['kids']; cs = len(b) - 4 - 4 * len(kids); assert struct.unpack_from('<I', b, cs)[0] == len(kids); mine = [k for k in kids if k in new]; b = b[:cs] + struct.pack('<I', len(mine)) + b''.join(struct.pack('<I', new[k]) for k in sorted(mine, key=new.get))
            for old, now in new.items():
                x = struct.pack('<I', old); at = b.find(x)
                while at >= 0: b[at:at + 4] = struct.pack('<I', now); at = b.find(x, at + 4)
            if t == 3 and struct.unpack_from('<H', b)[0] == 0x0403: assert struct.unpack_from('<I', b, len(b) - 4)[0] == other.number; struct.pack_into('<I', b, len(b) - 4, self.number)      # a play names the bank its sound is in; with the other one's it is silent unless that is loaded too
            if t == 2: w = other.objs[i]['src']; assert self.media.setdefault(w, other.media[w]) == other.media[w]
            (last if t in (3, 4) else above).append([t, new[i], b])
        self.recs[:0] = above; self.recs += last; self.ids |= set(new.values()); return {e: new[e] for e in events}

    def volume(self, oid, more=0.0):
        """What a sound, container or mixer adds in dB by its own Volume; `more` is put on top."""
        return self.prop(oid, 0, more)

    def pitch(self, oid, more=0.0):
        """The same for its Pitch, in cents."""
        return self.prop(oid, 2, more)

    def prop(self, oid, what, more=0.0):
        r = self.rec(oid); b = r[2]; o = 0
        if r[0] == 2: o = 14 + ((4 + struct.unpack_from('<I', b, 14)[0]) if struct.unpack_from('<I', b, 0)[0] & 0xF == 2 else 0)
        n = b[o + 1]; o += 2 + ((1 + 7 * n) if n else 0) + 10; c = b[o]; ids = list(b[o + 1:o + 1 + c]); at = o + 1 + c      # effects, bus, parent, flags; then so many properties, their numbers, their values
        now, = struct.unpack_from('<f', b, at + 4 * ids.index(what)) if what in ids else (0.0,)
        if more and what in ids: struct.pack_into('<f', b, at + 4 * ids.index(what), now + more)
        elif more: k = sum(x < what for x in ids); r[2] = b[:o] + bytes([c + 1]) + bytes(ids[:k]) + bytes([what]) + bytes(ids[k:]) + b[at:at + 4 * k] + struct.pack('<f', more) + b[at + 4 * k:]      # in the order of their numbers, as the game's are
        return now

    def empty_event(self, event_id):
        self.rec(event_id)[2] = bytearray(b'\x00')

    def whole(self):
        """Nothing may be missing that an object names: one such reference and Wwise takes none of the bank"""
        for t, i, b in self.recs:
            if t == 4: k = struct.unpack_from('<%dI' % b[0], b, 1); assert not set(k) - self.ids, ('an event without its action', i, k)
            if t == 3 and struct.unpack_from('<H', b)[0] == 0x0403 and struct.unpack_from('<I', b, len(b) - 4)[0] == self.number: assert struct.unpack_from('<I', b, 2)[0] in self.ids, ('plays what is not here', i)
        assert len({r[1] for r in self.recs}) == len(self.recs), 'a number twice'

    def build(self):
        self.whole()
        hb = struct.pack('<I', len(self.recs)) + b''.join(struct.pack('<BII', t, len(b) + 4, i) + bytes(b) for t, i, b in self.recs)
        data = bytearray(); didx = bytearray()
        for wid in sorted(self.media):
            while len(data) % 16: data.append(0)
            didx += struct.pack('<III', wid, len(data), len(self.media[wid])); data += self.media[wid]
        out = bytearray()
        for tag, (s0, ssz) in self.sec.items():
            body = {'DIDX': didx, 'DATA': data, 'HIRC': hb}.get(tag, self.d[s0: s0 + ssz])
            out += tag.encode() + struct.pack('<I', len(body)) + body
        return bytes(out)

def wel_add(wel, entries, template_req):
    """Append (request_id, event_id) entries to an RE Engine .wel.11, cloning template_req's entry."""
    n = struct.unpack_from('<I', wel, 0x200)[0]; ents = [wel[0x204 + 62 * i: 0x204 + 62 * (i + 1)] for i in range(n)]
    tpl = next(e for e in ents if struct.unpack_from('<I', e, 0)[0] == template_req)
    have = {struct.unpack_from('<I', e, 0)[0] for e in ents}
    for req, ev in entries:
        assert req not in have; e = bytearray(tpl); struct.pack_into('<II', e, 0, req, ev); ents.append(bytes(e))
    return wel[:0x200] + struct.pack('<I', len(ents)) + b''.join(ents)

def wel_remove(wel, requests):
    """Drop entries by request id from an RE Engine .wel.11."""
    n = struct.unpack_from('<I', wel, 0x200)[0]; ents = [wel[0x204 + 62 * i: 0x204 + 62 * (i + 1)] for i in range(n)]
    keep = [e for e in ents if struct.unpack_from('<I', e, 0)[0] not in set(requests)]
    assert len(keep) == n - len(set(requests)), 'request not found'
    return wel[:0x200] + struct.pack('<I', len(keep)) + b''.join(keep)
