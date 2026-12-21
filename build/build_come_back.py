"""V's Come Back over walking: a state more in the state machine of his upper layer (layer 2), cloned from the game's own wince in the wind. How and why: docs/STATE_MACHINES.md.
usage: python3 build/build_come_back.py <folder with the extracted natives/> <out natives/ folder> <rszdmc5.json>
Needs pl0200_override.motfsm2.31. The motion is 190/90 of build_motions.py; src/recall.lua starts and ends the state."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, '..', 'tools')]
from motfsm import Fsm
from build_motions import BANK, COME_BACK
PATH, NAME = 'natives/x64/animation/player/pl0200/motfsm/pl0200_override.motfsm2.31', 'ComeBackU'
IN, OUT = 8, 72                                          # frames: the arm is his from here, and until here; then it goes back to the walk by the motion's end (K)

def machine(data, types):
    f = Fsm(data, types); s = f.clone('Damage.DamageWindU', NAME, 'root'); n = COME_BACK['frames']; there = [(0, 0), (IN / n, 1), (OUT / n, 1), (1, 0)]
    f.action(s, 'Fsm2ActionPlayMotion').set(v3_BankID=BANK, v4_MotionID=COME_BACK['id'], v5_Speed=1.0)
    f.action(s, 'UpperBlendSetting').set(MaxMoveBlendRate=1.0)      # he keeps his pace (K); the game slows him to 0.27 here, to 0.56 on landing
    f.curve(s, 'UpperBlendSetting', 'BlendCurve', there); f.curve(s, 'UpperBlendSetting', 'UpperBlendCurve', there); f.blend(s, 0, 10.0); return f.save()

if __name__ == '__main__':
    game, out, types = sys.argv[1:4]; d = machine(open(os.path.join(game, PATH), 'rb').read(), json.load(open(types))); p = os.path.join(out, PATH)
    os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(d); print(len(d), PATH)
