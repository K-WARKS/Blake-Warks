"""Build V's new motions: his cane combo (the first two hits of Vergil's Yamato Combo A) and his Mirage Edge moves, mirrored from Vergil,
as V's own motion lists and one motion bank.
usage: python3 build_motions.py <folder with the extracted natives/> <out natives/ folder>
Needs pl0200_battle.motlist.85 (V's idle, his cane attack), pl0200_basic.motlist.85 (his double jump), pl0800_yamato.motlist.85 and pl0800_forceedge.motlist.85 (Vergil),
pl0000_rq.motlist.85 (Nero; he holds Red Queen in his left hand, as V the blade: nothing is mirrored).

Both skeletons have the same joint names and the same axes, and their left and right sides are mirror images. So mirroring is: swap L_/R_,
negate x of translations, negate y and z of rotations. Cane combo: Vergil's scabbard hand becomes V's cane hand; the cane keeps V's own grip
from the moment of his own cane attack (frame 17), which points it the way the scabbard points, to 8 degrees. Mirage Edge: Vergil's right hand
becomes V's left. Joint L_WeaponHand always carries the blade and R_WeaponHand the cane; where Vergil takes the blade into the other hand,
V swaps the two.
The sequence tracks (hits, cancel windows, sounds, turning) are those of V's cane attack, with Vergil's timing."""
import os, struct, sys
import numpy as np
from scipy.interpolate import PchipInterpolator
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from mot import motlist, local, world, clips, slerp, qrot, qmul, qinv, U
import flurry, settle

BANK, MIRAGE = 190, 191
MOT = 'natives/x64/animation/player/pl0200/motlist/'
NERO = 'natives/x64/animation/player/pl0000/motlist/pl0000_rq.motlist.85'
VERGIL = 'natives/x64/animation/player/pl0800/motlist/pl0800_%s.motlist.85'
SCALE = 0.971                                        # V's leg length / Vergil's
SCUDO_SCALE = 0.713                                  # V's / the Scudo Angelo's: 0.89 m and 1.25 m. With Vergil's he floated 25 cm over the ground (K saw it)
GRIP = 17                                            # the frame of V's cane attack whose grip is used
# req: V's request sets with spheres along the cane, from his powered-up taunt: 80 and 81 (its first two hits), 85 (around the hand)
# ready, go: next attack pressed, started; all: everything else, walking too. Hit one has Vergil's times. Hit two ends the chain with the downtime
# of V's own cane attack when it meets nothing (motion 5000, strike at 15): attack 40 frames after the strike, the rest 50.
# The jump keeps Vergil's time: DMC lets you jump out of recoveries. Vergil's: 25, 25, 52.
HITS = [dict(id=1, src=100, start=5, back=(44, 82), name='UBW_Cane_A_1', hit=(10, 14), req=(80, 85), ready=8, go=15, all=43, jump=(5, 15),
             turn=9, snd=8, voice=2),
        dict(id=2, src=101, start=0, back=(44, 100), name='UBW_Cane_A_2', hit=(7, 11), req=(81, 85), ready=42, go=47, all=57, jump=(15, 25),
             turn=9, snd=5, voice=1)]

# Mirage Edge. ready/go: the next swing; all, jump as above. swap: the frames in which Vergil has the blade in his other hand.
# back: from the frame in which the blade is on the back; only then V's idle may come in, or the arm leaves the blade's way to the back.
SWINGS = [dict(id=10, src=100, start=4, back=(119, 149), name='UBW_Mirage_A_1', ready=29, go=46, jump=(29, 46), all=66, turn=9, voice=1, rest=((66, 94), (74, 110)), draw=(2, 6)),
          dict(id=11, src=101, start=0, back=(112, 142), name='UBW_Mirage_A_2', ready=43, go=58, jump=(38, 53), all=85, turn=11, voice=2, swap=(14, 63), rest=((69, 93), (74, 106))),
          dict(id=12, src=102, start=0, back=(86, 116), name='UBW_Mirage_A_3', ready=63, go=69, jump=(45, 51), all=76, turn=9, rest=((53, 79), (58, 90)))]

# Helm Breaker: wind-up, drop, landing. The wind-up takes the place of V's cane attack in the air (6000), whose action moves him as Vergil's does, and the drop that of
# his fall: from frame 0 on he falls freely (free), so the script has his speed. The drop is one frame of Vergil's; hold = so many frames of it. Nothing cancels these two.
# shake: Vergil's camera shake and rumble: from, to, which. back: over so many frames into V's idle; where that is later than Vergil's motion ends, his last frame stays.
NEVER = (9999, 10000)
HELM = [dict(id=30, src=300, start=0, back=NEVER, name='UBW_Mirage_Helm_1', base=6000, turn=9, spin=45.0),
        dict(id=31, src=301, start=0, back=NEVER, name='UBW_Mirage_Helm_2', base=6000, hold=60),
        dict(id=32, src=302, start=0, back=(50, 80), name='UBW_Mirage_Helm_3', ready=9, go=20, jump=(4, 15), all=30, rest=((28, 54), (32, 64)), shake=((0, 3, 3), (0, 3, 3)))]

# High Time: the slash, from the ground. If B is still held, V goes up in his own double jump state, whose two motions ours replace: HOP for the one in which he
# jumps and Griffon comes (1070), LIFT for the one in which he hangs from him (1060). With full DT he goes up alone, in the first state only, as Vergil does.
HIGH = [dict(id=33, src=200, start=4, back=(49, 79), name='UBW_Mirage_High_1', ready=33, go=43, jump=(24, 34), all=55, turn=9, rest=((36, 60), (42, 70)), shake=((20, 22, 3), (20, 22, 5)))]
RISE = [dict(id=34, base=1070, name='UBW_Mirage_High_Hop'), dict(id=35, base=1060, name='UBW_Mirage_High_Lift'), dict(id=36, base=1070, name='UBW_Mirage_High_Alone')]

# Stinger. The wind-up (500, his speed in the script) and the dash (501, again and again) are one motion here, as V's states end with their motion; the script goes over to
# the stab when he meets an enemy or has come REACH metres. With Shadow he is in V's own side dodge, whose motion (2420) asks for her as long as its track says; 40 is the
# wind-up on the spot, when neither she nor full DT helps.
REACH, DASH = 8.5, 0.48                              # metres: more than any level of it needs (the script ends the dash; Vergil's are 3 and 6, Dante's 5 and 8), metres per frame (Vergil's)
RUSH = [dict(id=37, base=2420, name='UBW_Mirage_Stinger_Rush', loops=3), dict(id=40, base=2420, name='UBW_Mirage_Stinger_Spot', loops=1)]
STAB = [dict(id=39, src=502, start=0, back=(60, 90), name='UBW_Mirage_Stinger_Stab', ready=30, go=40, jump=(30, 40), all=55, rest=((25, 51), (34, 70)), shake=((0, 15, 1), (4, 10, 4)))]

# Million Stab, out of Stinger or of Combo B's thrust. 18: Vergil's beginning (550, two stabs) and then his loop (551, two each) again and again in one motion, as V's states end with their motion; the script
# leaves it for the end (19) where a round is over. One round more than it ever plays (14). The last frame of each piece is left out: the next one begins there. Vergil may jump at any time, but for the last blow.
# His camera shake 102 is "medium" of his own list, 2 in V's.
ROUNDS = 15
FLURRY = [dict(id=18, name='UBW_Mirage_Million', turn=9, spin2=0.0, jumps=((0, 9999),), shake=(None, (15, 9999, 3)))]
STAB.append(dict(id=19, src=552, start=0, back=(93, 123), name='UBW_Mirage_Million_End', ready=38, go=48, jump=(38, 48), jumps=((0, 29), (48, 9999)), all=85, rest=((61, 87), (66, 98)), shake=((32, 38, 2), (32, 38, 4))))
def million(ids, gids):
    parts = [swing(dict(src=550, start=0, back=NEVER), ids, gids)] + [swing(dict(src=551, start=0, back=NEVER), ids, gids)] * ROUNDS; out = {}; at = parts[0]['root'][0][-1:]
    for k in parts[0]: out[k] = tuple(np.concatenate([P[k][j][:-1] for P in parts] + [parts[1][k][j][:1]]) for j in (0, 1))
    n = len(parts[0]['root'][0]) - 1; out['root'][0][n:] = at; return out

# Stinger in the air (600-602), all of it in the state of V's cane attack in the air (6000): its mover is the same as Vergil's there. Like Vergil's it ignores how far a motion goes by itself (NullTransOff),
# so the roots stay where they are, and the script moves him: up, ahead, and from frame 9 of the stab he falls. 52 is the wind-up on the spot.
AIR = [dict(id=50, base=6000, name='UBW_Mirage_Air_Rush', loops=2, turn=8, spin=60.0), dict(id=52, base=6000, name='UBW_Mirage_Air_Spot', loops=1, turn=8, spin=60.0)]
AIRSTAB = [dict(id=51, base=6000, name='UBW_Mirage_Air_Stab', ready=25, go=30, jump=(15, 20), all=39, sheathed=36, shake=((4, 8, 3), (4, 8, 3)))]

# Nero's Aerial Combo (1010, 1020, 1030) and Roulette Spin (1100), in the state of V's cane attack in the air, like the Stinger there. His frames for everything; sheathed: where he has put Red Queen on his back.
# shake: his camera shakes 101 and 102 are "small" and "medium" of his own list, 1 and 2 in V's; the rumble has the same number for both.
AERIAL = [dict(id=60, src=1010, name='UBW_Mirage_Aerial_1', ready=11, go=26, jump=(16, 26), all=45, spin=12.0, spin2=13.0, turn=10, sheathed=47),
          dict(id=61, src=1020, name='UBW_Mirage_Aerial_2', ready=7, go=22, jump=(12, 22), all=51, spin=12.0, spin2=13.0, turn=10, sheathed=51),
          dict(id=62, src=1030, name='UBW_Mirage_Aerial_3', ready=17, go=27, jump=(17, 27), all=41, spin=12.0, spin2=16.0, turn=10, sheathed=54, shake=((14, 17, 1), (14, 16, 6))),
          dict(id=63, src=1100, name='UBW_Mirage_Roulette', ready=25, go=35, jump=(20, 30), all=41, spin=12.0, spin2=13.0, turn=10, sheathed=51, shake=((11, 14, 2),))]
for hit in AERIAL: hit['base'] = 6000

# Round Trip (400, 450) and calling the blade back (410, 451): Vergil's frames. 1 and 2 throw it, 3 and 4 call it; in the air (2, 4) in the state of V's cane attack there, over into his own fall at `fall`. The blade has
# left the hand at 54 (19) and comes back onto the back, so nothing is sheathed. His camera shake 3 is the same one in V's list.
TRIP = [dict(id=1, src=400, start=4, back=(105, 137), name='UBW_Mirage_Trip', ready=80, go=101, jump=(80, 101), all=107, turn=20, spin2=0.0, rest=((72, 104), (84, 120)), shake=((50, 54, 3), (50, 54, 3))),
        dict(id=3, src=410, start=0, back=(50, 80), name='UBW_Mirage_Trip_Call', ready=20, go=30, jump=(0, 5), all=50, rest=((32, 54), (38, 62)), shake=((17, 19, 3), (17, 19, 7)))]
AIRTRIP = [dict(id=2, src=450, base=6000, name='UBW_Mirage_Air_Trip', ready=40, go=49, jump=(40, 49), all=49, turn=20, spin2=0.0, fall=42, shake=((26, 30, 3), (26, 30, 3))),
           dict(id=4, src=451, base=6000, name='UBW_Mirage_Air_Trip_Call', ready=20, go=30, jump=(0, 5), all=50, fall=40, shake=((18, 20, 3), (18, 20, 7)))]

# Drive (700): Vergil's two slashes, each of which throws a wave (src/drive.lua), at 25 and 47. He turns 20 degrees a frame until 10, then less, none from 21: one straight line here with the same sum. Left out: the 1 to 2 degrees a frame
# with which he turns again before the second wave (35 to 44). Two shakes each: camera and pad.
DRIVE = [dict(id=38, src=700, start=4, back=(121, 151), name='UBW_Mirage_Drive', ready=45, go=75, jump=(45, 55), all=118, rest=((80, 110), (90, 126)), turn=20, spin=27.5, spin2=5.0, shakes=((21, 32, 42, 53, 2), (22, 26, 44, 48, 5)))]

# Over Drive (701, 702, 703): Vergil's start, his loop while B is held, and the release, whose wave leaves at 27 (src/drive.lua). Jump at any time until the release, as his; his windows in the release.
# The start turns as his first track (30 a frame until 11); his second, slower one (6 to 12, 6 to 25) is left out. The release shakes all through, his eight short shakes as one.
OVER = [dict(id=45, src=701, start=0, back=NEVER, name='UBW_Mirage_OverDrive_Start', jumps=((0, 9999),), turn=11, spin=30.0, spin2=0.0),
        dict(id=46, src=702, start=0, back=NEVER, name='UBW_Mirage_OverDrive_Loop', jumps=((0, 9999),), turn=1, spin=0.0, spin2=0.0),
        dict(id=47, src=703, start=0, back=(102, 132), name='UBW_Mirage_OverDrive_End', ready=52, go=62, jump=(35, 45), all=102, rest=((61, 91), (71, 107)), shake=((18, 61, 2), (16, 61, 3)))]

# Combo A and B with the blade out (K): the two cane hits again, with Vergil's times for what follows them (25 after the second, not V's own long one: the combo goes on), the blade on the back.
# Then, for Combo A, four of the Scudo Angelo's one-handed swings (GROUND); for Combo B the three of SWINGS.
CANE = [dict(HITS[0], id=13, name='UBW_Mirage_Cane_1'), dict(HITS[1], id=14, name='UBW_Mirage_Cane_2', ready=12, go=25)]
# The Scudo Angelo's flurry (em0600_attack 105 to 108, Berserker_rengeki A to D) (K, 2026-12-30): the Angelos are made after Nelo Angelo, who was Vergil; it is the one style of the sword his body learned as a slave. He has the joints V and Vergil
# have and the sword in the right hand, so it goes through swing() as Vergil's moves do, the arm of his shield being that of the cane. A fifth swing (109), the game's own last one, K left out: the fourth is wider and carries the blade over his shoulder.
# slow: from this frame on the motion runs out instead of stopping dead at its end, where the next one would begin. then: where he has finished, the rest comes from one of ours, whose pose is the nearest (kit tails.py): from frame a on, that one's
# frame b, over so many frames; so he puts the blade away as ever. The windows are frames of the motions, which src/mirage_edge.lua plays 1.2 to 2 times as fast (pace): blow to blow as in Nero's combo with the pause (kit tempo.py).
TAKE = YIDS = NIDS = None; LAYERS = {}
SCUDO = 'natives/x64/animation/enemy/em0600/motlist/em0600_attack.motlist.85'
# time: (frame of ours, frame of the one take: build/flurry.py), then one to one. As the other players' swings go (kit shape.py): quickly into the wind-up, a moment still, 110 to 160 m/s through the enemy in 4 to 6 frames, and still again until the
# next one. The Scudo never stops and is never fast: heavy for his size, floating for V's (K: loose, too smoothed-out). His last blow has the wind-up over the head and the end of the lunge held, before the blade goes on up to the shoulder.
# Each begins in the pose the one before is held in, so the way into the wind-up is the take's own; the game's blend goes in a straight line at one speed and stops dead (K: jerky).
# The pose is held for as long as the next blow may come, at the end of the blade's way and with his hips at rest (kit rebound.py); then he goes home from it. Before, he went on into the next wind-up after 8 frames, blow or no blow: pressed late, he had to go back for it (K: bouncy).
# drive: from, to, how much farther he goes in the blow (m): Nero and Dante slide into theirs, too. home: frames in which the cane goes over to how he holds it at rest. cane: (frame, angle in his hand: flurry.cane): he keeps it in one grip but for the way into the last blow, where it would go through his thigh: once round (K: only where it has to).
# then, coast (so much farther he runs out in it) and rest are the take's frames, all others ours.
GROUND = [dict(id=15, name='UBW_Mirage_Black_A_1', next=16, settle=(18, 420, 21, 24, 14), slower=0.8, time=((0, 11), (9, 16), (10, 17), (17, 33.5), (24, 35), (48, 36)), out=9, drive=(10, 17, 0.30), home=(64, 92), ready=14, go=25, jump=(13, 24), all=50, turn=10, spin=20.0, spin2=6.0, voice=6, then=(36, 10, 88, 24), rest=((44, 72), (50, 84))),
          dict(id=16, name='UBW_Mirage_Black_A_2', next=17, settle=(20, 130, 24, 14, 0), slower=0.8, time=((0, 36), (1, 36.5), (5, 45.5), (8, 51.3), (10, 53.7), (13, 61.5), (15, 65.5), (20, 73), (26, 74.4), (48, 75)), drive=(12, 19, 0.25), home=(64, 92), ready=17, go=26, jump=(16, 26), all=50, turn=11, spin=20.0, spin2=6.0, then=(75, 10, 88, 24), rest=((83, 109), (89, 121))),
          dict(id=17, name='UBW_Mirage_Black_A_3', next=44, settle=(16, 420, 21, 24, 8), slower=0.8, time=((0, 75), (1, 76.3), (2, 78.6), (3, 80.2), (4, 81.4), (5, 82.7), (6, 84.2), (7, 85.8), (8, 87.4), (9, 88.5), (15, 100), (22, 101.4), (46, 102)), drive=(8, 14, 0.30), home=(62, 90), ready=12, go=23, jump=(11, 22), all=48, turn=8, spin=20.0, spin2=6.0, voice=4, then=(102, 10, 92, 24), rest=((110, 136), (116, 148))),
          dict(id=44, name='UBW_Mirage_Black_A_4', settle=(36, 140, 31, 18, 10), slower=0.8, time=((0, 102), (1, 102.5), (21, 142.5), (30, 150.5), (36, 163), (57, 165)), drive=(29, 36, 0.50), cane=((0, -28), (5, -28), (21, 332)), home=(64, 90), ready=42, go=58, jump=(34, 48), all=87, turn=28, spin=15.0, spin2=6.0, then=(178, 10, 92, 14), coast=6, park=165, rest=((191, 215), (197, 229)), shake=((33, 37, 2), (33, 37, 4)))]

# Putting the blade away with the arm alone, for when V walks out of a swing: the rest of that swing, only the left arm. So the arm goes on
# without a break. Vergil's own motion for it (3010) starts with a flourish, and the way there went through V's body. The base is V's
# own motion for one arm.
AWAY = [dict(id=hit['id'] + 10, of=hit, name=hit['name'].replace('_A_', '_Away_').replace('Helm', 'Away_Helm').replace('High', 'Away_High').replace('Stinger', 'Away_Stinger').replace('Million', 'Away_Million').replace('Drive', 'Away_Drive'), base=21) for hit in SWINGS + GROUND + HELM[2:] + HIGH + STAB + DRIVE + OVER[2:]]
# Round Trip's blade comes back: Vergil's 3010 after all, the flourish and onto the back. It is his for that (PutAwayForceedge, asked for by onRoundTripDeleted), and it begins with the arm hanging down, not out of a swing.
AWAY.append(dict(id=41, of=dict(id=41, src=3010, start=0, back=(44, 74)), name='UBW_Mirage_Away_Trip', base=21))
# V's Come Back over walking (K: the arm alone; a layer over the body has no mask, a motion takes what it has tracks for: docs/STATE_MACHINES.md): the left arm of 20/4010, up to where it hangs again. Without its tracks: the
# script says the line and the rustle of his coat. In the cane's bank: src/mirage_edge.lua takes the arm's motions of its own bank for blades being put away.
COME_BACK = dict(id=90, src=4010, name='UBW_Come_Back_Arm', base=21, of=None, frames=102)
# where the blade sits on the chest (src/mirage_edge.lua has the same), and the frames in which the hand takes it there
BACK = np.array([[0.145, 0.229, -0.125]]), np.array([[-0.096, -0.731, 0.67, 0.088]]); LAND = 14

def smooth(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def other(n): return {'L': 'R', 'R': 'L'}[n[0]] + n[1:] if n[:2] in ('L_', 'R_') else n
FINGER = ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky', 'Palm')

def pose(hit, ids, gids):
    """joint name -> (translations, rotations) for every frame"""
    src = gids[hit['src']]; n = int(src.frames) + 1; fr = np.arange(n, dtype=float)
    G = local(src, fr); idle = local(ids[0], np.zeros(1)); cut = local(ids[5000], np.array([float(GRIP)]))
    into = smooth(fr / hit['start']) if hit['start'] else np.ones(n)
    w = into * (1 - smooth((fr - hit['back'][0]) / (hit['back'][1] - hit['back'][0])))      # 0 = V's idle, 1 = Vergil's motion
    out = {}
    for b in ids[5000].bones:
        name = b['name']; m = other(name); ct, cq = (x.repeat(n, 0) for x in cut[name])
        it, iq = (x.repeat(n, 0) for x in idle.get(name, cut[name]))
        if name == 'root':
            t, q = G[name]; out[name] = (t * [-SCALE, 0, SCALE], np.tile([0., 0, 0, 1], (n, 1))); continue
        if name == 'R_WeaponHand' or (name[:2] == 'R_' and any(f in name for f in FINGER)): t, q = ct, cq
        elif name == 'L_WeaponHand' or (name[:2] == 'L_' and any(f in name for f in FINGER)) or m not in G: t, q = it, iq
        else:
            q = G[m][1] * [1, -1, -1, 1]
            t = G[m][0] * [-SCALE, SCALE, SCALE] if name == 'Hip' else it
        out[name] = (it * (1 - w)[:, None] + t * w[:, None], slerp(iq, q, w))
    return out

def mul(a, b): return a[0] + qrot(a[1], b[0]), qmul(a[1], b[1])        # (translation, rotation) pairs
def inv(a): q = qinv(a[1]); return -qrot(q, a[0]), q
def flip(a): return a[0] * [-1, 1, 1], a[1] * [1, -1, -1, 1]
def mix(a, b, w): return a[0] * (1 - w)[:, None] + b[0] * w[:, None], slerp(a[1], b[1], w)

def calm(q, width=2.0):
    """takes the jerks out of a rotation track"""
    q = q / np.linalg.norm(q, axis=1)[:, None]; q = q * np.where(np.cumprod(np.r_[1.0, np.where((q[1:] * q[:-1]).sum(1) < 0, -1.0, 1.0)]) < 0, -1, 1)[:, None]
    k = np.exp(-np.arange(-6, 7) ** 2 / (2 * width ** 2)); out = np.stack([np.convolve(np.pad(q[:, c], 6, mode='edge'), k / k.sum(), 'valid') for c in range(4)], 1)
    return out / np.linalg.norm(out, axis=1)[:, None]

def swing(hit, ids, gids, scale=SCALE):
    """a Mirage Edge move: Vergil's whole body mirrored, blade in V's left hand, cane in his right, changing places where Vergil changes hands"""
    src = gids[hit['src']]; n = hit.get('hold', hit.get('last', int(src.frames))) + 1
    if 'hold' not in hit and hit['back'] != NEVER: n = max(n, hit['back'][1] + 1)
    fr = np.arange(n, dtype=float); at = np.minimum(fr, src.frames) * ('hold' not in hit)
    if 'slow' in hit: a = hit['slow']; left = src.frames - a; u = np.clip((fr - a) / (2 * left), 0, 1); at = np.where(fr < a, fr, a + left * (2 * u - u * u))      # as fast as it was, then slower to its last frame
    G = local(src, at); idle = local(ids[0], np.zeros(1)); cut = local(ids[5000], np.array([float(GRIP)]))
    into = smooth(fr / hit['start']) if hit['start'] else np.ones(n); w = into * (1 - smooth((fr - hit['back'][0]) / (hit['back'][1] - hit['back'][0])))
    a, b = hit.get('swap', (9999, 9999)); other_hand = smooth((fr - a + 1) / 3) * (1 - smooth((fr - b + 1) / 3))      # 1 = blade right, cane left
    rep = lambda x: tuple(v.repeat(n, 0) for v in x); finger = lambda name: name[:2] in ('L_', 'R_') and any(f in name for f in FINGER)
    out = {}
    for joint in ids[5000].bones:
        name = joint['name']; m = other(name); it, iq = rep(idle.get(name, cut[name]))
        if name == 'root': out[name] = ((G[name][0] - G[name][0][0]) * [-scale, 0, scale], np.tile([0., 0, 0, 1], (n, 1))); continue
        if name in ('L_WeaponHand', 'R_WeaponHand'): continue
        if finger(name):                                     # the hand with the cane has V's grip, the other one Vergil's hand
            grip = rep(cut[name] if name[0] == 'R' else flip(cut[m])); blade = (it, G[m][1] * [1, -1, -1, 1])
            t, q = mix(grip, blade, other_hand if name[0] == 'R' else 1 - other_hand); t = it
        elif m in G: q = G[m][1] * [1, -1, -1, 1]; t = G[m][0] * [-scale, scale, scale] if name == 'Hip' else it
        else: t, q = it, iq
        out[name] = (it * (1 - w)[:, None] + t * w[:, None], slerp(iq, q, w))
    full = {**out, 'L_WeaponHand': rep(idle['L_WeaponHand']), 'R_WeaponHand': rep(idle['R_WeaponHand'])}; W = world(ids[5000].bones, full)
    grip = rep(cut['R_WeaponHand'])
    blade = mix(mul(W['L_Hand'], flip(G['R_WeaponHand'])), mul(W['R_Hand'], flip(G['L_WeaponHand'])), other_hand)
    blade = mix(blade, mul(W['Chest'], rep(BACK)), smooth((fr - hit['back'][0] + 1 + LAND) / LAND))
    passing = smooth((fr - a + 4) / 8) * (1 - smooth((fr - b + 4) / 8))
    cane = mix(mul(W['R_Hand'], mix(rep(idle['R_WeaponHand']), grip, w)), mul(W['L_Hand'], flip(grip)), passing); cane = cane[0], calm(cane[1])
    out['L_WeaponHand'] = mul(inv(W['L_Hand']), blade); out['R_WeaponHand'] = mul(inv(W['R_Hand']), cane)
    return out

def sheathed(P, ids, frames=1.0):
    """the blade on the back (frames: where it is), whatever the hand does"""
    n = len(P['Hip'][0]); W = world(ids[5000].bones, P); w = np.ones(n) * frames
    P['L_WeaponHand'] = mul(inv(W['L_Hand']), mix(W['L_WeaponHand'], mul(W['Chest'], tuple(x.repeat(n, 0) for x in BACK)), w)); return P

# The blade's hand at the hilt on his back: where Vergil puts it away in our 10, frame 118, the blade in the hand is 5 cm and 11 degrees from the one on the back. So the second cane hit ends with that hand up there
# (K's idea), and the swing after it begins there: the blade stays on the back until the hand has it. Before, it jumped into a hand that was down by the hip.
HILT = 118
def drawn(P, ids, gids, w, blade=None):
    """the blade's arm at the hilt, as far as w says; blade: how far it is on the back, None = as it is"""
    n = len(P['Hip'][0]); at = swing(next(h for h in SWINGS if h['id'] == 10), ids, gids)
    for k in P:
        if k[:2] == 'L_' and k != 'L_WeaponHand' and any(x in k for x in ARM): P[k] = mix(P[k], tuple(x[HILT:HILT + 1].repeat(n, 0) for x in at[k]), w)
    return P if blade is None else sheathed(P, ids, blade)
def cane(hit, ids, gids, yids):
    P = pose(hit, ids, yids); fr = np.arange(len(P['Hip'][0]), dtype=float)
    if hit['id'] == 14: drawn(P, ids, gids, 0.92 * smooth((fr - 13) / 13) * (1 - smooth((fr - 52) / 30)))
    return sheathed(P, ids)

def turned(a, b):
    """the shortest turn from direction a to b, for every frame"""
    a, b = (v / np.linalg.norm(v, axis=1)[:, None] for v in (a, b)); q = np.concatenate([np.cross(a, b), 1 + (a * b).sum(1)[:, None]], 1); return q / np.linalg.norm(q, axis=1)[:, None]
LONG = np.array([0., 0, 1])                             # the cane lies along z of its joint
def planted(P, ids, at, src):
    """the lower toe as high over the ground as in the motion it comes from: the proportions of thigh, shin and foot aren't the same. But never in the air: he hops into his last blow, and with the wind-up held V would hang there"""
    low = lambda W: np.minimum(W['L_Toe'][0][:, 1], W['R_Toe'][0][:, 1]); t, q = P['Hip']
    P['Hip'] = t - np.outer(low(world(ids[5000].bones, P)) - np.minimum(low(world(src.bones, local(src, at))), 0.035), [0, 1, 0]), q; return P
LAG = lambda k: 0 if k == 'Hip' or any(x in k for x in ('Thigh', 'Shin', 'Foot', 'Toe')) else 2 if k in ('Waist', 'Chest') else 4 if 'Neck' in k or k == 'Head' else 3 if k[:2] == 'L_' else 5      # going home the hips lead, the rest follows
def bare(hit, ids, gids, sids):
    """a piece of the one take, in our time, then the end of one of ours; how far it has gone over to that"""
    global TAKE
    if TAKE is None: TAKE = flurry.take(sys.modules[__name__], ids, gids, sids)
    at, whose, there, over = hit['then']; first = hit['time'][0][1]; tail = swing(next(h for h in SWINGS if h['id'] == whose), ids, gids); n = at - first + len(tail['Hip'][0]) - there; g = first + np.arange(n, dtype=float); seen = np.round(np.where(g <= at, g, at + hit.get('coast', 0) * (1 - np.exp((at - g) / 6)))).astype(int); h = np.maximum(g - at + there, there).astype(int); w = lambda k: smooth((g - at - LAG(k)) / over)
    cane_arm = lambda k: np.minimum(seen, hit.get('park', 999)) if k[:2] == 'R_' and any(x in k for x in ARM) else seen      # park: from this frame on the cane's arm waits; the Scudo draws his shield in, which put the cane into V's back
    out = {k: mix((TAKE[k][0][cane_arm(k)], TAKE[k][1][cane_arm(k)]), (tail[k][0][h], tail[k][1][h]), w(k)) for k in TAKE if k != 'root'}; step = lambda z: np.diff(z, axis=0, prepend=z[:1])
    out['root'] = np.cumsum(step(TAKE['root'][0][seen]) * (1 - w('Hip'))[:, None] + step(tail['root'][0][h]) * w('Hip')[:, None], axis=0), np.tile([0., 0, 0, 1], (n, 1)); rest = tuple((a - first, b - first) for a, b in hit['rest']); gone = w('Hip'); now = when(hit, n)
    return timed(settled(out, ids, rest), hit), np.interp(now, np.arange(n), gone)
def black(hit, ids, gids, sids):
    """that, with what still moves in him while he holds the pose (settle.py). The next blow begins in the pose this one is in at the earliest press, and loses the rest of it on the way into its wind-up"""
    P, gone = bare(hit, ids, gids, sids); bones = ids[5000].bones; f = np.arange(float(len(gone)))
    layer = lambda h: LAYERS.setdefault(h['id'], settle.layers(bare(h, ids, gids, sids)[0], bones, h, NIDS)); prev = next((h for h in GROUND if h.get('next') == hit['id']), None)
    if prev: T = layer(prev)(np.full(len(f), float(prev['go'] - prev['settle'][0]))); settle.lean(P, bones, T, 1 - settle.ease(f / 8))
    settle.lean(P, bones, layer(hit)(f - hit['settle'][0]), np.where(f > hit['settle'][0], 1 - gone, 0.0))
    return flurry.finished(P, ids, hit, lambda: cane(CANE[1], ids, gids, YIDS), sys.modules[__name__])

# Combo B's second swing, if he stops after it: at his left hip the cane changes hands with its tip behind him, and then the hand goes across in front, so the cane went through him. Frame, where the tip points:
# along his left side, round the front, down on the right. It turns in the fingers, not with the wrist.
ROUND = {11: ((56, None), (61, (0.18, -0.15, -0.97)), (64, (0.50, -0.55, -0.67)), (67, (0.62, -0.78, -0.10)), (71, (0.28, -0.95, 0.05)), (75, (-0.12, -0.98, -0.02)), (79, (-0.22, -0.85, -0.48)), (83, (-0.05, -0.50, -0.86)), (94, None), (97, None))}
def rounded(P, ids, keys):
    n = len(P['Hip'][0]); fr = np.arange(n, dtype=float); W = world(ids[5000].bones, P); unit = lambda v: v / np.linalg.norm(v, axis=-1, keepdims=True); at, q = W['R_WeaponHand']; lies = qrot(q, np.tile(LONG, (n, 1)))
    t, v = zip(*[(f, lies[f] if k is None else unit(np.array(k))) for f, k in keys]); way = np.where(((fr > t[0]) & (fr < t[-1]))[:, None], unit(PchipInterpolator(t, np.array(v))(np.clip(fr, t[0], t[-1]))), lies)
    palm = W['R_Hand'][0] + (W['R_Palm'][0] - W['R_Hand'][0] if 'R_Palm' in W else 0); hold = at + lies * ((palm - at) * lies).sum(1)[:, None]; turn = turned(lies, way)      # about the place where he holds it
    P['R_WeaponHand'] = mul(inv(W['R_Hand']), (hold + qrot(turn, at - hold), qmul(turn, q))); return P

def made(hit, ids, gids, sids):
    if hit in GROUND: return black(hit, ids, gids, sids)
    P = swing(hit, ids, gids)
    if 'draw' in hit: a, b = hit['draw']; fr = np.arange(len(P['Hip'][0]), dtype=float); drawn(P, ids, gids, 1 - smooth((fr - a) / (b - a)), np.maximum(1 - smooth((fr - a) / 2), 0) * (fr < 20))
    P = settled(P, ids, hit['rest']) if 'rest' in hit else P; P = rounded(P, ids, ROUND[hit['id']]) if hit['id'] in ROUND else P; return P
def when(hit, n):
    """which frame of the piece (from its first one, and what follows it) is seen at each of ours"""
    t, x = (list(v) for v in zip(*hit['time'])); x = [v - x[0] for v in x]; a, b = t[-1], x[-1]; r = hit.get('slower', 1.0); g = np.arange(int(np.ceil((n - 1 - b) / r)) + a + 1.0); curve = PchipInterpolator(t + [a + 8, a + 16, a + 24], x + [b + 8 * r, b + 16 * r, b + 24 * r])
    return np.clip(np.where(g < a + 16, curve(np.minimum(g, a + 24)), (g - a) * r + b), 0, n - 1)
def timed(P, hit):
    n = len(P['Hip'][0]); at = when(hit, n); i = np.minimum(at.astype(int), n - 2); w = at - i; out = {k: mix((t[i], q[i]), (t[i + 1], q[i + 1]), w) for k, (t, q) in P.items()}
    a, b, far = hit['drive']; g = np.arange(len(at), dtype=float); t, q = out['root']; out['root'] = t + np.outer(far * smooth((g - a) / (b - a)), [0, 0, 1]), q; return out
def settled(P, ids, rest):
    """V comes to his own rest, while only the blade's arm is still busy: Vergil's has the cane hanging by his thigh and his neck straight, and V went there first and from there to his own with a jerk (K).
    rest: the frames in which the cane's arm and the neck, and then the rest of him, go over to his idle"""
    idle = local(ids[0], np.zeros(1)); n = len(P['Hip'][0]); fr = np.arange(n, dtype=float); (a, b), (c, d) = rest; first, then = smooth((fr - a) / (b - a)), smooth((fr - c) / (d - c))
    for name in P:
        if name == 'root' or name not in idle or name[:2] == 'L_' and any(x in name for x in ARM): continue
        early = name[:2] == 'R_' and any(x in name for x in ARM) or 'Neck' in name or name == 'Head'
        P[name] = mix(P[name], tuple(x.repeat(n, 0) for x in idle[name]), first if early else then)
    return P

def away(hit, ids, gids, sids):
    P = made(hit['of'], ids, gids, sids); return {other(b['name']): P[other(b['name'])] for b in ids[hit['base']].bones if other(b['name']) in P}

def along(keys, f):
    """a curve through (frame, value, slope), as the game's own"""
    f = np.asarray(f, float); out = np.full(len(f), float(keys[-1][1])); out[f < keys[0][0]] = keys[0][1]
    for (a, x, m), (b, y, k) in zip(keys, keys[1:]):
        on = (f >= a) & (f <= b); t = (f[on] - a) / (b - a); d = b - a
        out[on] = (2 * t ** 3 - 3 * t ** 2 + 1) * x + (t ** 3 - 2 * t ** 2 + t) * d * m + (3 * t ** 2 - 2 * t ** 3) * y + (t ** 3 - t ** 2) * d * k
    return out
VERGILS = ((0, 0.0, 0.42), (9, 2.9, 0.16), (24, 3.9, 0.0))  # metres over frames, with Griffon too. Once he has him the height is not the motion's: src/mirage_edge.lua has this curve again
CATCH = 3                                            # about the frame of the rise in which he does: the first at which the game finds him ready
ARM = ('Shoulder', 'UpperArm', 'Forearm', 'Hand', 'WeaponHand') + FINGER

def rise(hit, ids, gids, basic):
    """High Time's way up. Vergil's rising slash (201) mirrored; hanging from Griffon, V's own double jump mirrored, so that the cane's hand has him and the left one the blade"""
    n = int(basic[hit['base']].frames) + 1; fr = np.arange(n, dtype=float); one = np.zeros(1)
    U_ = swing(dict(src=201, start=0, back=NEVER), ids, gids); top = len(U_['Hip'][0]) - 1
    at = lambda P, f: {k: (v[0][f], v[1][f]) for k, v in P.items()}
    jump = local(basic[1060], np.arange(45.)); fall = {k: (v[0].repeat(n, 0), v[1].repeat(n, 0)) for k, v in local(basic[1010], one).items()}
    hang = {k: ((jump[other(k)][0] * [-1, 1, 1] if k in ('root', 'Hip') else jump[k][0]), jump[other(k)][1] * [1, -1, -1, 1]) for k in jump if other(k) in jump}
    for k in U_:                                                                                 # both hands hold what they hold in the slash
        if 'WeaponHand' in k or any(f in k for f in FINGER): hang[k] = at(U_, np.full(45, top))[k]; fall[k] = at(U_, np.full(n, top))[k]
    left = lambda k: k[:2] == 'L_' and any(a in k for a in ARM)
    f = fr.astype(int); up = at(U_, np.minimum(f, top)); out = {}
    if hit['id'] == 35:                                                                          # the hand stays where the other one was: on Griffon
        W = world(basic[1060].bones, jump); hand = W['L_Hand'][0] - jump['root'][0]; held = 1 - smooth((fr - 30) / 10)
        root = np.zeros((n, 3))                                                                  # V is held to Griffon's Null_Offset: the root moves nothing here, so the hip does
        late = at(U_, np.minimum(CATCH + f, top))
        for k in U_: w = smooth((fr - 24) / 18) if left(k) else np.ones(n); out[k] = mix(late[k], hang[k], w) if k in hang else late[k]
        out['Hip'] = out['Hip'][0] + hand * [2, 0, 0] * held[:, None], out['Hip'][1]
        for k in U_:                                                                             # the blade's arm goes down to V's fall
            if left(k) and 'WeaponHand' not in k and k in fall: out[k] = mix(late[k], fall[k], smooth((fr - 24) / 18))
    else:
        start = at(hang, np.zeros(n, int))
        for k in U_:
            reach = smooth(fr / 6) if hit['id'] == 34 and not left(k) else np.zeros(n)
            out[k] = mix(up[k], start[k], reach) if k in start else up[k]
            if k in fall: out[k] = mix(out[k], fall[k], smooth((fr - top) / 17))
        root = np.zeros((n, 3)); root[:, 1] = along(VERGILS, fr)
    out['root'] = root, np.tile([0., 0, 0, 1], (n, 1))
    W = world(ids[5000].bones, {**{b['name']: (b['t'][None].repeat(n, 0), b['q'][None].repeat(n, 0)) for b in ids[5000].bones}, **out})
    blade = mix(W['L_WeaponHand'], mul(W['Chest'], tuple(x.repeat(n, 0) for x in BACK)), smooth((fr - (n - 1) + LAND) / LAND)); out['L_WeaponHand'] = mul(inv(W['L_Hand']), blade)
    return out

def airstab(hit, ids, gids, basic):
    """the stab in the air: Vergil's, and from where the blade goes to the back over into V's own fall"""
    P = swing(dict(src=602, start=0, back=NEVER), ids, gids); n = len(P['Hip'][0]); fr = np.arange(n, dtype=float); fall = local(basic[1010], np.zeros(1)); out = dict(P)
    for k in P:
        if k in fall and 'WeaponHand' not in k and not any(f in k for f in FINGER): out[k] = mix(P[k], tuple(x.repeat(n, 0) for x in fall[k]), smooth((fr - 26) / 14))
    out['root'] = np.zeros((n, 3)), np.tile([0., 0, 0, 1], (n, 1))
    W = world(ids[5000].bones, {**{b['name']: (b['t'][None].repeat(n, 0), b['q'][None].repeat(n, 0)) for b in ids[5000].bones}, **out})
    blade = mix(W['L_WeaponHand'], mul(W['Chest'], tuple(x.repeat(n, 0) for x in BACK)), smooth((fr - hit['sheathed'] + LAND) / LAND)); out['L_WeaponHand'] = mul(inv(W['L_Hand']), blade)
    return out

def airtrip(hit, ids, gids, basic):
    """in the air he stays where he is (the script moves him); over into V's own fall. The blade is out of sight from the throw on, and on the back while it is called"""
    P = swing(dict(src=hit['src'], start=0, back=NEVER), ids, gids); n = len(P['Hip'][0]); fr = np.arange(n, dtype=float); fall = local(basic[1010], np.zeros(1)); over = smooth((fr - hit['fall']) / (n - 1 - hit['fall']))
    for k in P:
        if k in fall and 'WeaponHand' not in k and not any(f in k for f in FINGER): P[k] = mix(P[k], tuple(x.repeat(n, 0) for x in fall[k]), over)
    P['root'] = np.zeros((n, 3)), np.tile([0., 0, 0, 1], (n, 1)); return sheathed(P, ids, 1.0 if hit['id'] == 4 else over)

def aerial(hit, ids, nids, basic):
    """Nero's swing as it is; the cane in V's grip in the other hand. From where he sheathes the sword over into V's own fall"""
    src = nids[hit['src']]; n = int(src.frames) + 1; fr = np.arange(n, dtype=float); G = local(src, fr); idle = local(ids[0], np.zeros(1)); cut = local(ids[5000], np.array([float(GRIP)])); fall = local(basic[1010], np.zeros(1))
    rep = lambda x: tuple(v.repeat(n, 0) for v in x); finger = lambda name: any(f in name for f in FINGER); out = {}
    legs = lambda m: sum(np.linalg.norm(b['t']) for b in m.bones if b['name'] in ('L_Shin', 'L_Foot')); scale = legs(ids[5000]) / legs(src)
    over = smooth((fr - hit['sheathed'] + 3) / (n - 1 - hit['sheathed'] + 3))
    for joint in ids[5000].bones:
        name = joint['name']; it, iq = rep(idle.get(name, cut[name]))
        if name == 'root': out[name] = np.zeros((n, 3)), np.tile([0., 0, 0, 1], (n, 1)); continue       # the script moves him
        if name[:2] == 'R_' and ('WeaponHand' in name or finger(name)): out[name] = rep(cut[name]); continue
        if name == 'L_WeaponHand': out[name] = G[name]; continue
        out[name] = (G[name][0] * scale if name == 'Hip' else it, G[name][1]) if name in G else (it, iq)
        if name in fall and not finger(name): out[name] = mix(out[name], rep(fall[name]), over)
    W = world(ids[5000].bones, out); blade = mix(W['L_WeaponHand'], mul(W['Chest'], rep(BACK)), smooth((fr - hit['sheathed'] + LAND) / LAND)); out['L_WeaponHand'] = mul(inv(W['L_Hand']), blade)
    return out

def rush(hit, ids, gids):
    air = hit in AIR; a, b = (swing(dict(src=s, start=0, back=NEVER), ids, gids) for s in ((600, 601) if air else (500, 501))); n = len(b['Hip'][0]) - 1
    P = {k: tuple(np.concatenate([a[k][i]] + [b[k][i][1:]] * hit['loops']) for i in (0, 1)) for k in a}
    z = a['root'][0][:, 2]; far = z[-1] + np.minimum(DASH * np.arange(1, n * hit['loops'] + 1), REACH)
    root = np.zeros((len(P['Hip'][0]), 3)); root[:, 2] = np.concatenate([z, far]) * (hit['id'] == 37); P['root'] = root, P['root'][1]
    return P

# --- writing ---
def positive(q):                                     # the format leaves w out and takes it as positive
    return np.where(q[:, 3:4] < 0, -q, q)
def track(buf, kind, v, frames):
    """appends key data; returns the 40-byte track header (offsets from the motion's start)"""
    const = np.abs(v - v[0]).max() < 1e-6
    if const: v = v[:1]
    n = len(v); pad = lambda a: buf.extend(b'\0' * (-len(buf) % a))
    pad(4); fi = len(buf); wide = frames > 255; buf.extend(struct.pack('<%d%s' % (n, 'H' if wide else 'B'), *range(n))); pad(4); fd = len(buf); up = 0
    if kind == 't': flags = 0x2000F2; buf.extend(v.astype('<f4').tobytes())
    elif const: flags = 0x2B0112; buf.extend(positive(v)[:, :3].astype('<f4').tobytes())
    else:
        flags = 0x270112; pad(8); fd = len(buf); q = positive(v)[:, :3]; lo, ext = q.min(0), np.maximum(q.max(0) - q.min(0), 1e-9)
        k = np.round((q - lo) / ext * 0x1FFFFF).astype(np.uint64)
        buf.extend((k[:, 0] | k[:, 1] << np.uint64(21) | k[:, 2] << np.uint64(42)).astype('<u8').tobytes())
        up = len(buf); buf.extend(struct.pack('<8f', *ext, 0, *lo, 0))
    if wide: flags += 0x200000                           # frame numbers of two bytes (2 in the top bits: one, 4: two), as the game's own long motions
    return struct.pack('<IIIfQQQ', flags, n, 60, frames, fi, fd, up)

def edit_clips(buf, m, hit, frames):
    """V's sequence tracks with this hit's timing. In place: the tables keep their size, unused keys stay behind unused."""
    def clip(no):
        p = U(buf, m.clip + 8 * no, 'Q')[0]; co, td = U(buf, p + 8, '2Q'); H = U(buf, co + 40, '3Q'); nt = U(buf, co + 12, 'I')[0]
        return co, H, nt, td
    def prop(H, i, keys, kind='i'):
        q = H[1] + 112 * i; cs, cm = struct.unpack_from('<QH', buf, q + 72)
        if not keys: struct.pack_into('<ff', buf, q + 4, -1, -1); struct.pack_into('<H', buf, q + 80, 0); return
        assert len(keys) <= cm, (i, cm)
        for k, (f, v) in enumerate(keys):
            o = H[2] + 40 * (cs + k); struct.pack_into('<f', buf, o, f)
            if v is not None: struct.pack_into('<d' if kind == 'd' else '<q', buf, o + 16, v)
        struct.pack_into('<ff', buf, q + 4, keys[0][0], keys[-1][0]); struct.pack_into('<H', buf, q + 80, len(keys))
    def lend(H, i, donor, keys):                                                             # a property without keys gets the place of another one's, of the same type
        at, = struct.unpack_from('<Q', buf, H[1] + 112 * donor + 72); struct.pack_into('<QH', buf, H[1] + 112 * i + 72, at, len(keys)); prop(H, i, keys)
    if hit in SWINGS + GROUND:                               # his middle grunt, not the cane attack's short one (K): the name is as long
        a, b = (('SND_AUTO_PL0200_V_ATK_%s\0' % x).encode('utf-16le') for x in 'SM'); assert buf.count(a) == 1; at = buf.find(a); buf[at:at + len(a)] = b
    C = clips(m); end = float(frames)
    for no in range(2):
        co, H, nt, td = clip(no); struct.pack_into('<f', buf, co + 8, end)
        for ti, t in enumerate(C[no]['T']):
            q = H[0] + 96 * ti; first = t['pi']; P = C[no]['P']; full = end
            at = {}
            for i in range(first, first + t['pc']): at.setdefault(P[i]['name'], i)
            p = lambda name, keys, kind='i': prop(H, at[name], keys, kind)
            if t['name'].endswith('ColliderReqTracks'):
                if ti == 1: spare = [at['reqId7'], at['reqId8']]
                for r in '1234':
                    if P[at['reqId' + r]]['cm']: p('reqId' + r, [(0, None), (end, None)])
                if 'hit' in hit: a, b = hit['hit']; p('reqId5', [(a, hit['req'][0]), (b, -1)]); p('reqId6', [(a, hit['req'][1]), (b, -1)])
                else: p('reqId5', []); p('reqId6', [])                                          # the script asks for the blade's hits
                p('reqId7', []); p('reqId8', [])
                if ti == 1: struct.pack_into('<iIII', buf, td + 16 * (ti - 1), -1, 0, 0, 0)     # one track for V's normal and powered-up state
                if ti == 2: [p('reqId' + r, []) for r in '123456']; free = at['reqId1'], at['reqId2']
            elif t['name'] == 'app.PlayerGilverTrack':
                for what, a, b in (('Command', hit['ready'], hit['go']), ('Jump', *hit['jump']), ('Provoke', hit['all'] - 10, hit['all'])) if 'all' in hit else ():
                    p(what + 'Reserve', [(a, 1), (b, 0)]); p(what + 'Start', [(b, 1), (end, 1)])
                if 'all' in hit: p('AllStart', [(hit['all'], 1), (end, 1)])
                else: [p(x, []) for x in ('CommandReserve', 'CommandStart', 'JumpReserve', 'JumpStart', 'ProvokeReserve', 'ProvokeStart', 'AllStart', 'JumpTrigger')]
                if 'jumps' in hit:                                                              # more than one time for it: four keys, those of two others that lie side by side
                    (a,), (b,) = (struct.unpack_from('<Q', buf, H[1] + 112 * i + 72) for i in free); assert b == a + 2
                    lend(H, at['JumpStart'], free[0], [(min(f, end), v) for a, b in hit['jumps'] for f, v in ((a, 1), (b, 0 if b < end else 1))])
                p('ConstShortWeapon', [(0, None), (end, None)])
                if 'shakes' in hit:                                                             # twice: four keys each
                    places = [[struct.unpack_from('<Q', buf, H[1] + 112 * i + 72)[0] for i in two] for two in (spare, free)]; assert all(b == a + 2 for a, b in places), places
                    for x, d, (a, b, e, f_, v) in zip(('CameraShake', 'PadShake'), (spare[0], free[0]), hit['shakes']): lend(H, at[x], d, [(a, v), (b, -1), (e, v), (f_, -1)])
                if 'shake' in hit: [lend(H, at[x], d, [(a, v), (min(b, end), -1)]) for x, d, (a, b, v) in ((x, d, k) for x, d, k in zip(('CameraShake', 'PadShake'), spare, hit['shake']) if k)]
            elif t['name'] == 'app.SequenceTrackObject.AnimationMoveTrack': p('FreeFallStart', [(0, 1)]); p('JumpTrigger', [])
            elif t['name'] == 'app.player.RotationSpeedTrack':
                if 'turn' in hit: p('RotationSpeed', [(0, hit.get('spin', 20.0)), (hit['turn'], hit.get('spin2', 20.0))], 'd'); full = hit['turn']
                else: p('RotationSpeed', []); p('RotationType', []); full = -1
            elif t['name'] in ('app.GameModelEnableTrack', 'app.AfterImageTrack'):               # V vanishes into his stab
                for i in range(first, first + t['pc']): prop(H, i, [])
                full = -1
            elif 'snd' not in hit and t['name'] in ('app.WwiseWeaponTriggerTracks', 'via.wwise.WwiseManualTriggerTracks'):
                for i in range(first, first + t['pc']): prop(H, i, [])
                full = -1
            elif t['name'] == 'app.WwiseWeaponTriggerTracks':
                for i in range(first, first + t['pc']): prop(H, i, [(hit['snd'], None)])         # the cut through the air, not the cane set down
                full = hit['snd']; struct.pack_into('<f', buf, q + 8, full)
            elif t['name'] == 'via.wwise.WwiseManualTriggerTracks': prop(H, first, [(hit['snd'] + 2, None)]); full = hit['snd'] + 2; struct.pack_into('<f', buf, q + 8, full)
            elif t['name'] == 'app.WwiseFacialTriggerTracks' and 'voice' not in hit: prop(H, first, []); full = -1
            elif t['name'] == 'app.WwiseFacialTriggerTracks': prop(H, first, [(hit['voice'], None)]); full = hit['voice']; struct.pack_into('<f', buf, q + 8, full)
            if ti == 0 and no == 1: struct.pack_into('<f', buf, q + 8, 0.0)
            struct.pack_into('<f', buf, q + 12, full)

def edit_rise(buf, m, hit):
    """the tracks of V's double jump: when he may do what, where Griffon can catch him, when he falls"""
    C = clips(m)[:2]; G, free, HELD = (10, 15, 23), 24, 12
    for no, c in enumerate(C):
        co, = U(buf, U(buf, m.clip + 8 * no, 'Q')[0] + 8, 'Q'); H = U(buf, co + 40, '3Q')
        for i, p in enumerate(c['P']):
            q = H[1] + 112 * i
            def keys(ks):
                for k, (f, v) in enumerate(ks):
                    o = H[2] + 40 * (p['cs'] + k); struct.pack_into('<f', buf, o, f)
                    if v is not None: struct.pack_into('<q', buf, o + 16, v)
                struct.pack_into('<ff', buf, q + 4, *((ks[0][0], ks[-1][0]) if ks else (-1, -1))); struct.pack_into('<H', buf, q + 80, len(ks)); done.append(p['name'])
            done = []
            if not p['cm']: continue
            if p['name'] == 'FreeFallStart': keys([(free, 1)])
            elif hit['id'] == 35 and p['name'] == 'reqId2': keys([(0, None), (44, None)])        # he can be hit all the way (K); the jump has boxes for dodging instead
            elif hit['id'] == 35 and p['name'] in ('reqId5', 'reqId6'): keys([])
            elif hit['id'] == 35 and p['name'] in ('CommandReserve', 'JumpReserve', 'ProvokeReserve'): keys([(0, 1), (HELD, 0)])      # he is caught earlier than in his own jump
            elif hit['id'] == 35 and p['name'] in ('CommandStart', 'JumpStart', 'ProvokeStart', 'AllStart'): keys([(HELD, 1), (44, 1)])
            elif hit['id'] == 34 and p['name'] == 'Jump': keys([(CATCH - 1, 1), (20, 1)])
            elif hit['id'] == 36 and p['name'] == 'Jump': keys([])                               # Griffon stays out of it
            elif hit['id'] == 36 and p['name'].endswith('Reserve') or hit['id'] == 36 and p['name'] == 'AttackReserve00': keys([(G[0], 1), (G[1], 0)])
            elif hit['id'] == 36 and p['name'] == 'AllStart': keys([(G[2], 1), (43, 1)])
            elif hit['id'] == 36 and p['name'].endswith(('Start', 'Start00')): keys([(G[1], 1), (43, 1)])
        for ti, t in enumerate(c['T']):
            if hit['id'] != 35 and t['name'] in ('app.WwiseFacialTriggerTracks', 'via.wwise.WwiseManualTriggerTracks'):      # what he says when the jump fails
                for i in range(t['pi'], t['pi'] + t['pc']): q = H[1] + 112 * i; struct.pack_into('<ff', buf, q + 4, -1, -1); struct.pack_into('<H', buf, q + 80, 0)
                struct.pack_into('<ff', buf, H[0] + 96 * ti + 8, -1, -1)
            if t['name'] == 'app.SequenceTrackObject.AnimationMoveTrack': struct.pack_into('<f', buf, H[0] + 96 * ti + 12, free)

def edit_rush(buf, m, hit, frames):
    """the tracks of V's dodge with Shadow: nothing of his own to see, hear or do, he can be hit, and she stays with him all the way"""
    for no, c in enumerate(clips(m)):
        co, = U(buf, U(buf, m.clip + 8 * no, 'Q')[0] + 8, 'Q'); H = U(buf, co + 40, '3Q')
        if no == 0: struct.pack_into('<f', buf, co + 8, frames)
        for i, p in enumerate(c['P']):
            q = H[1] + 112 * i; keep = p['name'] in ('reqId1', 'reqId2', 'reqId3', 'reqId4', 'ConstShortWeapon', 'IsHighSpeedAction', 'Avoid')
            if no == 0 and p['name'] in ('Support', 'Shadow') and p['cm']: struct.pack_into('<ff', buf, q + 4, -1, frames); continue
            if p['ty'] == 19 or p['name'] in ('RotationSpeed', 'RotationType'): continue
            if no == 0 and keep and p['cm']:
                for k, f in enumerate((0, frames)): struct.pack_into('<f', buf, H[2] + 40 * (p['cs'] + k), f)
                struct.pack_into('<q', buf, H[2] + 40 * (p['cs'] + 1) + 16, struct.unpack_from('<q', buf, H[2] + 40 * p['cs'] + 16)[0])
                struct.pack_into('<ff', buf, q + 4, 0, frames)
            else: struct.pack_into('<ff', buf, q + 4, -1, -1); struct.pack_into('<H', buf, q + 80, 0)
        for ti, t in enumerate(c['T']):
            if no and ti: struct.pack_into('<ff', buf, H[0] + 96 * ti + 8, -1, -1)
            elif not no and not t['name'].endswith('RotationSpeedTrack'): struct.pack_into('<f', buf, H[0] + 96 * ti + 12, frames)

def motion(hit, ids, P):
    m = ids[hit.get('base', 5000)]; arm = 'of' in hit; size = min(x.o for x in ids.values() if x and x.o > m.o) - m.o
    frames = len(P['root'][0]) - 1
    buf = bytearray(m.d[m.o:m.o + size]); bh, bc = U(buf, 16, '2Q'); nc = U(buf, 0x6A, 'H')[0]
    if 'quiet' in hit: hit['quiet'](buf, m)                   # the game's own tracks but for some (chariot.py)
    elif hit in RISE: edit_rise(buf, m, hit)
    elif hit in RUSH: edit_rush(buf, m, hit, frames)
    elif not arm: edit_clips(buf, m, hit, frames)
    last = min([x for x in U(buf, 0x30, '4Q') if x > bc] + [size])
    table = bytearray(buf[bc:bc + 24 * nc])
    if arm:                                                  # the other arm's joints
        side = {b['name']: b for b in m.bones}
        for i in range(nc):
            b = side[other(next(x['name'] for x in m.bones if x['hash'] == struct.unpack_from('<I', table, 24 * i + 4)[0]))]
            struct.pack_into('<H', table, 24 * i, b['i']); struct.pack_into('<I', table, 24 * i + 4, b['hash'])
    buf[bc:last] = b'\0' * (last - bc)                  # the old keys
    byhash = {b['hash']: b['name'] for b in m.bones}; heads = []; own = local(m, np.zeros(1)); P = {**own, **P}       # own: two joints of his coat that only 6000 moves
    for i in range(nc):
        name = byhash[struct.unpack_from('<I', table, 24 * i + 4)[0]]; t, q = P[name]; fl = table[24 * i + 2]; hs = []
        if fl & 1: hs.append(track(buf, 't', t, frames))
        if fl & 2: hs.append(track(buf, 'r', q, frames))
        if fl & 4: hs.append(track(buf, 't', np.ones((1, 3)), frames))
        heads.append(hs)
    buf.extend(b'\0' * (-len(buf) % 16)); pos = len(buf) + len(table); pos += -pos % 16; start = pos
    for i, hs in enumerate(heads): struct.pack_into('<Q', table, 24 * i + 16, pos); pos += 40 * len(hs)
    struct.pack_into('<Q', buf, 24, len(buf)); buf.extend(table); buf.extend(b'\0' * (start - len(buf)))
    for hs in heads: buf.extend(b''.join(hs))
    buf.extend(b'\0' * (-len(buf) % 16)); no = len(buf); buf.extend((hit['name'] + '\0').encode('utf-16le')); buf.extend(b'\0' * (-len(buf) % 16))
    struct.pack_into('<Q', buf, 0x50, no); struct.pack_into('<4f', buf, 0x58, frames, -1, 0, frames)
    return bytes(buf)

def motion_list(name, hits, motions, category):
    assert len({h['id'] for h in hits}) == len(hits), 'a number twice'
    order = sorted(range(len(hits)), key=lambda i: hits[i]['id']); hits, motions = [hits[i] for i in order], [motions[i] for i in order]      # the game halves its way to a motion
    name = (name + '\0').encode('utf-16le')
    f = bytearray(struct.pack('<I4sQQQQQI', 85, b'mlst', 0, 0, 0, 0x34, 0, len(motions)) + name); f += b'\0' * (-len(f) % 16)
    pt = len(f); f += b'\0' * (8 * len(motions)); f += b'\0' * (-len(f) % 16); po = []
    for x in motions: po.append(len(f)); f += x
    col = len(f)
    for h in hits: f += struct.pack('<QHHIQ', 0, h['id'], 1, category, 0)
    struct.pack_into('<2Q', f, 16, pt, col); struct.pack_into('<%dQ' % len(po), f, pt, *po)
    return f
def motion_bank(entries):
    b = bytearray(struct.pack('<I4sQQQI', 1, b'mbnk', 0, 0, 0, len(entries))); b += b'\0\0'; b += b'\0' * (-len(b) % 16); e = len(b)
    struct.pack_into('<QQ', b, 16, e, 0x24); b += b'\0' * (24 * len(entries))
    for i, (path, bank) in enumerate(entries): struct.pack_into('<QIIQ', b, e + 24 * i, len(b), bank, 0, 0); b += (path + '\0').encode('utf-16le')
    return b + b'\0' * (-len(b) % 4)

def build(natives, out):
    _, _, ids = motlist(os.path.join(natives, MOT, 'pl0200_battle.motlist.85')); category = ids[5000].col[3]; files = {}
    global YIDS; _, _, yids = motlist(os.path.join(natives, VERGIL % 'yamato')); YIDS = yids
    files[MOT + 'pl0200_ubw_cane.motlist.85'] = motion_list('pl0200_UBW_Cane', HITS + [COME_BACK], [motion(h, ids, pose(h, ids, yids)) for h in HITS] + [motion(COME_BACK, ids, local(ids[4010], np.arange(103.)))], category)
    _, _, gids = motlist(os.path.join(natives, VERGIL % 'forceedge'))
    global NIDS; _, _, nids = motlist(os.path.join(natives, NERO)); NIDS = nids; _, _, sids = motlist(os.path.join(natives, SCUDO))
    _, _, basic = motlist(os.path.join(natives, MOT, 'pl0200_basic.motlist.85'))
    files[MOT + 'pl0200_ubw_mirage.motlist.85'] = motion_list('pl0200_UBW_Mirage', CANE + GROUND + SWINGS + HELM + HIGH + STAB + TRIP + DRIVE + OVER + FLURRY + AIRTRIP + RISE + RUSH + AIR + AIRSTAB + AERIAL + AWAY,
        [motion(h, ids, cane(h, ids, gids, yids)) for h in CANE] + [motion(h, ids, made(h, ids, gids, sids)) for h in GROUND + SWINGS + HELM + HIGH + STAB + TRIP + DRIVE + OVER] + [motion(h, ids, million(ids, gids)) for h in FLURRY] + [motion(h, ids, airtrip(h, ids, gids, basic)) for h in AIRTRIP] + [motion(h, basic, rise(h, ids, gids, basic)) for h in RISE] + [motion(h, basic, rush(h, ids, gids)) for h in RUSH] + [motion(h, ids, rush(h, ids, gids)) for h in AIR] + [motion(h, ids, airstab(h, ids, gids, basic)) for h in AIRSTAB] + [motion(h, ids, aerial(h, ids, nids, basic)) for h in AERIAL] + [motion(h, ids, away(h, ids, gids, sids)) for h in AWAY], category)
    folder = 'Animation/Player/pl0200/motlist/'
    files['natives/x64/animation/player/pl0200/pl0200_ubw_cane.motbank.1'] = motion_bank([(folder + 'pl0200_UBW_Cane.motlist', BANK), (folder + 'pl0200_UBW_Mirage.motlist', MIRAGE), (folder + 'pl0200_UBW_Ride.motlist', 192)])
    for rel, data in files.items():
        p = os.path.join(out, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(data); print(len(data), rel)

if __name__ == '__main__': build(*sys.argv[1:3])
