"""The hits of the ridden Behemoth that its own file doesn't have: a copy of its collider file under a name of our own, put beside it by src/ride.lua while V rides. The game's file stays as it is. Why: docs/IDEAS.md, "Hits of its own".
usage: python3 build/build_ride.py <folder with the extracted natives/> <out folder>
Needs Collision/CharacterCollider/Enemy/em0400_Behemoth.rcol, em0103_empusa_soldier.rcol, em0601_proto_angelo.rcol, the Behemoth's em0400_Todome.motlist V's pl0200_basic.motlist, the Queen's em0103_Move.motlist, the banks em0600_sfx and em0601_sfx with their event lists, the finishes em0600_Todome.motlist (Angelos) and pl0300_Todome.motlist (Vergil).
42 (both tongues): as thick as they look; 46 (backwards): as wide as its body with the legs, which push everyone aside out of the way of a thinner one; 48 (the rampage): both, the body from hip to head; 49 (a stamp, once a ball around its right foot): the ground that breaks where the pounce lands."""
import math, os, struct, sys
import numpy as np
from build_motions import motlist, motion_bank
from chariot import chariot
from build_sword_colours import native, write
from steps import gaits
from hircedit import Bank, fnv1_32, wel_add
from validate import decode
PATH, OURS = 'Collision/CharacterCollider/Enemy/em0400_Behemoth.rcol', 'Collision/CharacterCollider/Enemy/em0400_UBW_Ride.rcol'
TONGUES, BODY, ROLLING = 0.9, 2.4, 2.0                   # radius (were 0.65, 0.55, 0.4 from root to tip; 1.1; 1.7, around the head alone)
CRACK, AHEAD, DOWN = 4.2, 2.0, 2.0                       # the cracked ground (efd_03_em0400_006_01): a decal of 5 m each way, visible to 0.85 of it, 2 m before the root. A ball with its middle this far under the floor, so that it is 4.2 m wide there and 2.6 high
SHAPE, PAR, SPHERE, CAPSULE = 0xA0, 80, 1, 3

def ride(d):
    d = bytearray(d); groups, _, _, sets = struct.unpack_from('<4i', d, 4); go, _, ro = struct.unpack_from('<3Q', d, 32)
    G = [(struct.unpack_from('<i', d, go + 0x50 * g + 32)[0], struct.unpack_from('<Q', d, go + 0x50 * g + 40)[0]) for g in range(groups)]
    at = {}
    for i in range(sets): sid, g = struct.unpack_from('<2i', d, ro + 0x30 * i); n, so = G[g]; at[sid] = [so + SHAPE * k for k in range(n)]
    kind = lambda o: struct.unpack_from('<i', d, o + 72)[0]
    def name(o, end): return bytes(d[struct.unpack_from('<Q', d, o + 48 + 8 * end)[0]:][:12]).decode('utf-16le').split('\0')[0]
    head, *tongues = at[48]; hip, = at[46]; assert (name(head, 0), name(head, 1), name(hip, 0)) == ('Chest', 'Head', 'Hip')
    d[head + 48:head + 56] = d[hip + 48:hip + 56]; d[head + 64:head + 68] = d[hip + 64:hip + 68]; struct.pack_into('<3f', d, head + PAR, 0.0, 0.0, 0.0)      # from the hip on, not the chest
    for shapes, n, r in ((at[42], 6, TONGUES), (at[46], 1, BODY), (tongues, 6, TONGUES), ([head], 1, ROLLING)):
        assert len(shapes) == n
        for o in shapes: assert kind(o) == CAPSULE; struct.pack_into('<4f', d, o + PAR + 32, r, r, r, r)
    root, = [o for o in at[14]]; ball, = at[49]; assert kind(root) == kind(ball) == SPHERE and d[struct.unpack_from('<Q', d, root + 48)[0]:][:10] == 'root\0'.encode('utf-16le')
    d[ball + 48:ball + 56] = d[root + 48:root + 56]; d[ball + 64:ball + 68] = d[root + 64:root + 68]; struct.pack_into('<4f', d, ball + PAR, 0.0, -DOWN, AHEAD, math.hypot(CRACK, DOWN)); return bytes(d)

# The Empusa Queen's hits on demons are 0.8 m around hand and forearm. Her short claws swing 1.7 m and more above the ground, over the heads of small demons, the counter hardly lower: so they are as thick as it takes to reach down to a demon's chest; slam and both claws a little wider than what one sees
QUEEN, HERS = 'Collision/CharacterCollider/Enemy/em0103_empusa_soldier.rcol', 'Collision/CharacterCollider/Enemy/em0103_UBW_Ride.rcol'
WIDTH = {22: 1.6, 27: 1.6, 62: 1.5, 32: 1.4, 75: 1.4, 89: 1.3}
# Her bite (53, a ball at her mouth) and the end of her throw (70, a ball on the ground) are made for players: the groups get the mask of those against demons. The bite small enough for the one in her claws, the ball where he comes down
BITE, THROWN = (0.0, -0.559, 0.358, 1.3), (0.0, 0.0, 3.6, 3.0)
def queen(d):
    d = bytearray(d); groups, _, _, sets = struct.unpack_from('<4i', d, 4); go, _, ro = struct.unpack_from('<3Q', d, 32); G = [(struct.unpack_from('<i', d, go + 0x50 * g + 32)[0], struct.unpack_from('<Q', d, go + 0x50 * g + 40)[0]) for g in range(groups)]; seen = {}
    for i in range(sets):
        sid, g = struct.unpack_from('<2i', d, ro + 0x30 * i)
        if sid not in WIDTH: continue
        r = max(WIDTH[sid], seen.get(g, 0)); seen[g] = r      # two hits may share a group of shapes
        for k in range(G[g][0]):
            o = G[g][1] + SHAPE * k; assert max(abs(x - 0.8) for x in struct.unpack_from('<4f', d, o + PAR + 32)) < 1e-4, sid
    for i in range(sets):
        sid, g = struct.unpack_from('<2i', d, ro + 0x30 * i)
        if sid in WIDTH:
            for k in range(G[g][0]): struct.pack_into('<4f', d, G[g][1] + SHAPE * k + PAR + 32, *[seen[g]] * 4)
    of = dict(struct.unpack_from('<2i', d, ro + 0x30 * i) for i in range(sets)); mask = lambda sid: go + 0x50 * of[sid] + 56
    for sid, ball in ((53, BITE), (70, THROWN)):
        n, o = G[of[sid]]; assert n == 1 and struct.unpack_from('<i', d, o + 72)[0] == SPHERE and sum(g == of[sid] for g in of.values()) == 1 and d[mask(sid):mask(sid) + 8] != d[mask(75):mask(75) + 8]
        d[mask(sid):mask(sid) + 8] = d[mask(75):mask(75) + 8]; struct.pack_into('<4f', d, o + PAR, *ball)
    return bytes(d)

# The Proto Angelo has no hits against demons at all. All his groups of shapes get the mask of the two against demons that he has (his body's), and his sword is wider than its blade: a demon beside the stroke is hit, too
PROTO, HIS, BROAD = 'Collision/CharacterCollider/Enemy/em0601_proto_angelo.rcol', 'Collision/CharacterCollider/Enemy/em0601_UBW_Ride.rcol', 1.6
AGAINST, CONTINUOUS = bytes.fromhex('d7de74de393a954ea725af017affbd19'), 2
def proto(d):
    d = bytearray(d); groups, = struct.unpack_from('<i', d, 4); go, = struct.unpack_from('<Q', d, 32); G = [go + 0x50 * g for g in range(groups)]; mask, = struct.unpack_from('<Q', d, G[0] + 56); assert d[mask:mask + 16] == AGAINST and struct.unpack_from('<i', d, G[0] + 36)[0] == 1; blades = 0
    for q in G:
        n, masks = struct.unpack_from('<2i', d, q + 32); shapes, = struct.unpack_from('<Q', d, q + 40)
        if masks != 3: continue                          # his body, and the checks that do no damage
        struct.pack_into('<i', d, q + 36, 1); struct.pack_into('<Q', d, q + 56, mask)
        for o in (shapes + SHAPE * k for k in range(n)):
            if struct.unpack_from('<i', d, o + 72)[0] == CONTINUOUS: r, = struct.unpack_from('<f', d, o + PAR + 12); assert .2 < r < .6; struct.pack_into('<f', d, o + PAR + 12, r * BROAD); blades += 1
    assert blades == 9; return bytes(d)

# The Scudo Angelo's attacks and moves for the Proto Angelo, who has the same joints: the game's own lists, by their paths, under numbers that he has none of
SCUDO, LISTS = 'Animation/Enemy/em0601/em0601_UBW_Scudo.motbank', [('Animation/Enemy/em0600/motlist/em0600_%s.motlist' % n, i) for n, i in (('Attack', 193), ('Move', 194))]

# The Queen's steps as gaits (steps.py), under a number that she has no list for
GAITS, HER, NUMBER = 'Animation/Enemy/em0103/motlist/em0103_UBW_Ride.motlist', 'Animation/Enemy/em0103/em0103_UBW_Ride.motbank', 195

# His strafe is the Scudo's walk to the sides, whose steps (thud, clank, rattle; his own have the thud alone) are in the Scudo's bank: K heard at once that his own didn't fit. So those two sounds go into his, under numbers of their own, and the motion's own tracks set them off
BANKS, LISTED, STEPS_ASIDE, LIKE = 'Sound/Wwise/em060%d_sfx.bnk', 'Sound/Resource/snd_eventlist/el_enemy/snd_em060%d_sfx.wel', (40151757, 3898768289), 3425561341      # SND_MOT_EM0600_MT_SIDE_WALK_R, _L; his own _L, after which the entries are made
THUD, LOWER = 2589103804, -500.0                         # of the Scudo's three sounds in a step the one that isn't metal; the others five semitones down (K, v0.75.0: "lowered in pitch to match his other walks"): above 700 Hz his own steps have their middle at 2640 Hz, the Scudo's at 3370, so lowered at 2630 (kit stepmix.py)
def aside(banks, lists):
    his, scudos = Bank(banks[1]), Bank(banks[0]); n, = struct.unpack_from('<I', lists[0], 0x200); wants = [struct.unpack_from('<2I', lists[0], 0x204 + 62 * i) for i in range(n)]; wants = [(r, e) for r, e in wants if r in STEPS_ASIDE]; assert len(wants) == 6
    metal = sorted({e for r, e in wants} - {THUD}); assert len(metal) == 2; new = his.graft(scudos, metal, 'blake_warks_scudo')
    for t in {his_target(his, e) for e in new.values()}: his.pitch(t, LOWER)
    n, = struct.unpack_from('<I', lists[1], 0x200); own = next(e for r, e in (struct.unpack_from('<2I', lists[1], 0x204 + 62 * i) for i in range(n)) if r == LIKE); new[THUD] = own      # the thud is his own
    return his.build(), wel_add(lists[1], [(r, new[e]) for r, e in wants], LIKE)
def his_target(bank, event):
    a = struct.unpack_from('<I', bank.rec(event)[2], 1)[0]; return struct.unpack_from('<I', bank.rec(a)[2], 2)[0]

# The cries of whom the Queen eats, in her own voice bank. From the demon itself they reached the ear 10 to 12 dB under her chewing (eight times over, from just before the camera; kit levels.py): K wasn't sure he heard anything. So each gets the gain its recordings need to be as loud as the next one's, on a mixer of its own.
# Per demon: its bank and the requests as it is seized, bitten, thrown. Those who share a voice in the game share it here
CRY, VOICE, LIKE_HER = {'caina': ('em0000', 2368310708, 1566398829, 1566398829), 'antenora': ('em0001', 2893348911, 3320238467, 2893348911), 'empusa': ('em0100', 2196449577, 2196449577, 2196449577), 'riot': ('em0200', 876628192, 876628192, 1067511102),
    'riot2': ('em0202', 876628192, 876628192, 1067511102), 'angelo': ('em0600', 3377757620, 1742110750, 3377757620), 'bat': ('em0700', 1503551775, 3795802251, 3827741914), 'fury': ('em0800', 535159938, 2993015624, 535159938)}, ('Sound/Wwise/%s_v.bnk', 'Sound/Resource/snd_eventlist/el_enemy/snd_%s_v.wel'), 3261118227      # her chewing: its entry is the pattern
LOUD = -18.0                                             # dB with every volume on the way counted in; the camera is 14 m off, which takes 4.5: as loud as her own roars, as her chewing (-23 at the ear). K's, of three (v0.76.0; 6 dB less and more were the others)
def sounds(wem): rate, ch, x = decode(wem); x = np.abs(x.reshape(len(x), -1)).max(1); return float(np.flatnonzero(x > x.max() * .02)[-1] / rate)      # until when there is anything to hear
def lengths():
    import re
    t = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'ride.lua'), encoding='utf8').read(); t = t[t.index('local LASTS = {'):t.index('-- end of LASTS')]; return {(who, int(r)): [float(x) for x in l.split(', ')] for who, row in re.findall(r'^    (\w+) = \{ (.*) \},$', t, re.M) for r, l in re.findall(r'\[(\d+)\] = \{ ([\d., ]+) \}', row)}
LENGTHS = lengths()
def loudness(wem): rate, ch, x = decode(wem); e = (x[:len(x) // 480 * 480].reshape(-1, 480) ** 2).mean(1); return 10 * np.log10(e[e > e.max() / 30].mean())
def cries(src, hers, listed):
    her, new = Bank(hers), []
    for who, (bank, *asked) in CRY.items():
        its = Bank(open(native(src, VOICE[0] % bank, '.2.x64'), 'rb').read()); d = open(native(src, VOICE[1] % bank, '.11'), 'rb').read(); n, = struct.unpack_from('<I', d, 0x200); events = dict(struct.unpack_from('<2I', d, 0x204 + 62 * i) for i in range(n))
        for r in dict.fromkeys(asked):
            level = {}                                   # of each recording, with all that is put on it on its way up
            def down(i, dB):
                o = its.objs[i]; dB += its.volume(i)
                if o['type'] == 2:
                    if o['src'] in its.media: level[o['src']] = loudness(its.media[o['src']]) + dB
                else: [down(k, dB) for k in o['kids']]
            def above(i): p = its.objs[i].get('parent'); return its.volume(p) + above(p) if p in its.objs else 0.0
            for a in its.objs[events[r]]['actions']:
                if its.objs[a]['atype'] == 0x0403: t = its.objs[a]['target']; down(t, above(t))
            was = float(np.mean(list(level.values()))); tag = 'blake_warks_cry_%s_%d' % (who, r); got = her.graft(its, [events[r]], tag); mine = {fnv1_32('%s_%d' % (tag, i)): i for t, i, b in its.recs} ; tops = [x for x, i in mine.items() if x in her.ids and its.rec(i)[0] == 7 and its.objs[i].get('parent') not in its.objs]
            assert len(tops) == 1, (who, tops); her.volume(tops[0], LOUD - was)
            play = next(a for a in its.objs[events[r]]['actions'] if its.objs[a]['atype'] == 0x0403); one = {its.objs[i]['src']: x for x, i in mine.items() if x in her.ids and its.rec(i)[0] == 2 and its.objs[i]['src'] in level}; last = []      # each recording by an event of its own: the script takes its pick and knows how long it is
            for k, w in enumerate(sorted(one), 1):
                name = '%s_%d' % (tag, k); her.add_play_event(fnv1_32(name + '_event'), fnv1_32(name + '_play'), one[w], fnv1_32('%s_%d' % (tag, play))); new.append((fnv1_32(name), fnv1_32(name + '_event'))); last.append(sounds(its.media[w]))
            said = LENGTHS[who, r]; assert len(said) == len(last) and all(abs(a - b) < .02 for a, b in zip(said, last)), ('src/ride.lua, CRIES', who, r, [round(x, 2) for x in last])
            print('%s %d: %d recordings, %.1f dB, %+.1f; %s s' % (who, r, len(level), was, LOUD - was, ' '.join('%.2f' % x for x in last)))
    return her.build(), wel_add(listed, new, LIKE_HER)

if __name__ == '__main__':
    src, out = sys.argv[1:3]; write(out, OURS, '.10', ride(open(native(src, PATH, '.10'), 'rb').read()))
    write(out, HERS, '.10', queen(open(native(src, QUEEN, '.10'), 'rb').read()))
    write(out, HIS, '.10', proto(open(native(src, PROTO, '.10'), 'rb').read()))
    finish, basic = 'Animation/%s_Todome.motlist', 'Animation/Player/pl0200/motlist/pl0200_basic.motlist'      # V on the back of other demons, and into a Proto Angelo
    lists = [motlist(native(src, p, '.85'))[2] for p in (finish % 'Enemy/em0400/motlist/em0400', basic, finish % 'Enemy/em0600/motlist/em0600', finish % 'Player/pl0300/motlist/pl0300')]
    write(out, 'Animation/Player/pl0200/motlist/pl0200_UBW_Ride.motlist', '.85', bytes(chariot(*lists)[0]))
    write(out, SCUDO, '.1', bytes(motion_bank(LISTS)))
    write(out, GAITS, '.85', bytes(gaits(motlist(native(src, 'Animation/Enemy/em0103/motlist/em0103_Move.motlist', '.85'))[2]))); write(out, HER, '.1', bytes(motion_bank([(GAITS, NUMBER)])))
    read = lambda name, ext: [open(native(src, name % i, ext), 'rb').read() for i in (0, 1)]; bank, listed = aside(read(BANKS, '.2.x64'), read(LISTED, '.11')); write(out, BANKS % 1, '.2.x64', bank); write(out, LISTED % 1, '.11', listed)
    bank, listed = cries(src, *[open(native(src, v % 'em0103', x), 'rb').read() for v, x in zip(VOICE, ('.2.x64', '.11'))]); write(out, VOICE[0] % 'em0103', '.2.x64', bank); write(out, VOICE[1] % 'em0103', '.11', listed)
