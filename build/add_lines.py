"""Give lines of V's that the game plays only now and then an event of their own, so that the script can play them for certain.
usage: python3 build/add_lines.py <built bank> <built event list> <out bank> <out event list>"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from hircedit import Bank, fnv1_32, wel_add
from build_mod import PLAY_TEMPLATE, VOICE_MIXER
LINES = {'slam_it_down': 1066378109,
         # for K to pick one for Roulette Spin (names by ear); the others go then
         'dance': 478832808, 'curtain': 750175629, 'the_end': 905638267, 'nothingness': 521555223, 'sting': 528440873, 'die_first': 103277607, 'eager': 108642241, 'nowhere': 956222336,
         'rest': 584882393, 'optimism': 174451674, 'struggle': 438945044, 'no_more_games': 264473912, 'nightmare': 107663308, 'misery': 912314437}                 # WEM id; the game's event 983906814 plays it or silence
TEMPLATE_REQUEST = 1415886990                        # the entry of V's strongest grunt: those of the lines that may be silent have a flag set, and a copy of one was not heard
request = lambda name: fnv1_32('blake_warks_line_%s_request' % name)

if __name__ == '__main__':
    bank, wel = Bank(open(sys.argv[1], 'rb').read()), open(sys.argv[2], 'rb').read(); new = []
    for name, wem in LINES.items():
        own, = [i for i, o in bank.objs.items() if o.get('src') == wem][:1]; tag = 'blake_warks_line_' + name
        sid, aid, eid = (fnv1_32(tag + s) for s in ('_sound', '_play', ''))
        bank.clone_sound(own, sid, VOICE_MIXER, wem); bank.add_play_event(eid, aid, sid, PLAY_TEMPLATE); new.append((request(name), eid)); print(name, request(name))
    open(sys.argv[3], 'wb').write(bank.build()); open(sys.argv[4], 'wb').write(wel_add(wel, new, TEMPLATE_REQUEST))
