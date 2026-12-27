"""What Nightmare's body hits in a leap (K): a copy of his collider file under a name of our own, put beside his by src/nightmare.lua. The game's file stays as it is.
usage: python3 build/build_leap.py <folder with the extracted natives/> <out folder>
Needs Collision/CharacterCollider/Enemy/em5802_Nightmare_servant.rcol.
Taken: 88, his tackle out of a wall in the air, three shapes: a ball (hip, 2.5 m) and one along each forearm. In a leap his soles are up to 1.9 m over the ground, his chest at 5.8: so here one along each leg, from foot to chest, that reaches down to 1.0 m at the top, and a ball
at the chest as his fall in Desperado has it (70). What it does is written in the script. The other sets stay in the file, nobody asks for them."""
import struct, sys
from build_sword_colours import native, write
PATH, OURS = 'Collision/CharacterCollider/Enemy/em5802_Nightmare_servant.rcol', 'Collision/CharacterCollider/Enemy/em5802_UBW_Leap.rcol'
TACKLE, LEG, CHEST = 88, 1.3, (0.0, 0.1, 1.1, 1.7)       # metres; the ball: where from the joint, radius
SHAPE, J1, J2, H1, H2, KIND, PAR, BALL, CAPSULE = 0xA0, 48, 56, 64, 68, 72, 80, 2, 4

def leap(d):
    d = bytearray(d); groups, _, _, sets = struct.unpack_from('<4i', d, 4); go, _, ro = struct.unpack_from('<3Q', d, 32)
    G = [(struct.unpack_from('<i', d, go + 0x50 * g + 32)[0], struct.unpack_from('<Q', d, go + 0x50 * g + 40)[0]) for g in range(groups)]
    at = {}
    for i in range(sets): sid, g = struct.unpack_from('<2i', d, ro + 0x30 * i); n, so = G[g]; at[sid] = [so + SHAPE * k for k in range(n)]
    def name(o, end): return bytes(d[struct.unpack_from('<Q', d, o + end)[0]:][:32]).decode('utf-16le', 'replace').split('\0')[0]
    joints = {}                                          # name: its string and its hash, as other shapes have them
    for n, so in G:
        for k in range(n): o = so + SHAPE * k; joints.setdefault(name(o, J1), (d[o + J1:o + J1 + 8], d[o + H1:o + H1 + 4]))
    def put(o, end, joint): text, hashed = joints[joint]; d[o + end:o + end + 8] = text; h = H1 if end == J1 else H2; d[o + h:o + h + 4] = hashed
    kind = lambda o: struct.unpack_from('<i', d, o + KIND)[0]
    ball, right, left = at[TACKLE]; assert [kind(o) for o in at[TACKLE]] == [BALL, CAPSULE, CAPSULE] and [name(o, J1) for o in at[TACKLE]] == ['Waist', 'R_ForeArm', 'L_ForeArm']
    put(ball, J1, 'Chest'); struct.pack_into('<4f', d, ball + PAR, *CHEST)
    for o, foot in ((right, 'R_Foot'), (left, 'L_Foot')):
        put(o, J1, foot); put(o, J2, 'Chest'); struct.pack_into('<12f', d, o + PAR, *[0.0] * 8, *[LEG] * 4)
    return bytes(d)

if __name__ == '__main__':
    src, out = sys.argv[1:3]; write(out, OURS, '.10', leap(open(native(src, PATH, '.10'), 'rb').read()))
