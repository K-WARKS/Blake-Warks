"""Give lines of V's that the game plays only now and then an event of their own, so that the script can play them for certain; and K's own single lines.
usage: python3 build/add_lines.py <built bank> <built event list> <out bank> <out event list>
K's lines are <folder of the built bank>/lines/<name>.wav, .mp3 or .ogg: without the silence around them, as loud as V's strongest grunts, 16-bit PCM; or, once he has converted them,
Wwise's Vorbis from the same folder, ubw_<name>_<hash>.wem. With a fifth argument the levelled .wav files for Wwise are written there."""
import os, re, subprocess, sys, tempfile, wave
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from hircedit import Bank, fnv1_32, wel_add
from build_mod import PLAY_TEMPLATE, PLUGIN_VORBIS, VOICE_MIXER
from bankpatch import PLUGIN_PCM
from pcmwem import pcm_wem
from angelovoice import voiced
from validate import decode
LINES = {'slam_it_down': 1066378109}                 # WEM id; the game's event 983906814 plays it or silence
# As the Queen V rides seizes a demon (K, 2026-12-30), src/ride.lua: the game's event 2677129182 has "So hungry for death" behind a switch, 3918192501 "Now, consume them!" by lot with "Checkmate!"
LINES.update({'so_hungry_for_death': 99866718, 'now_consume_them': 697692096})
# Million Stab's last blow, two in turn: without the silence between the words, so that the last one is 0.6 s in, in both. Round Trip, two in turn, as Vergil has. Helm Breaker, in turn with "Slam it down". Drive. The numbers: what is kept, in seconds
RECORDED = {'get_thee_gone': ((0.15, 0.365), (0.415, 0.735), (0.775, 9)), 'get_thee_hence': ((0.15, 0.35), (0.41, 9)),
            'dance_for_me': ((0.04, 9),), 'tie_you_down': ((0.0, 9),), 'on_your_knees': ((0.075, 9),), 'to_hell_with_you': ((0.115, 9),), 'this_is_the_end': ((0.0, 9),),
            # Recall Familiar, held (K, 2026-12-21): Griffon's two and Shadow's two, each pair in turn. Kept from 20 ms before the first sound
            'seek_thy_nest': ((0.07, 9),), 'fold_thy_wings': ((0.12, 9),), 'sheathe_thy_claws': ((0.17, 9),), 'quit_thy_form': ((0.0, 9),)}
LOUD = -23.5                                         # dB, where he speaks; his strongest grunts have -22.8 to -25.4
SOFTER = {'dance_for_me': -3.9, 'tie_you_down': -2.6, 'this_is_the_end': -1.3}   # dB on top: Vergil's four Round Trip lines have -23.9 LUFS on average in their loudest 0.4 s (tools/levels.py), these -19.1 and -20.4 without it, -23.0 with it (K: too loud). "This is the end" -19.5, Vergil's two for Over Drive -21.8 on average
TEMPLATE_REQUEST = 1415886990                        # the entry of V's strongest grunt: those of the lines that may be silent have a flag set, and a copy of one was not heard
DEEP, RATE = ('seek_thy_nest', 'fold_thy_wings', 'sheathe_thy_claws', 'quit_thy_form'), 24000      # these, and all of the game's in the table of src/ride_voice.lua, a second time as they sound out of the Proto Angelo; nothing above 7.5 kHz is left in them
request = lambda name: fnv1_32('blake_warks_line_%s_request' % name)

def line(path, keep, more=0.0):
    a = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', '48000', '-f', 's16le', '-'], check=True, capture_output=True).stdout, '<i2') / 32768
    a = np.concatenate([fade(a[int(x * 48000):int(y * 48000)]) for x, y in keep]); n = 480; e = (a[:len(a) // n * n].reshape(-1, n) ** 2).mean(1); on = np.where(e > e.max() * 10 ** -4)[0]; a = a[:(on[-1] + 1) * n].copy()
    a *= 10 ** ((LOUD + more) / 20) / np.sqrt(e[e > e.max() * 10 ** -2.5].mean()); assert abs(a).max() < 1, path
    a[-480:] *= np.linspace(1, 0, 480); return (a * 32767).astype('<i2').tobytes()
def fade(a): a = a.copy(); a[:144] *= np.linspace(0, 1, 144); a[-144:] *= np.linspace(1, 0, 144); return a
def inside(pcm, rate, work):                             # tools/angelovoice.py; 16-bit samples in and out
    with wave.open(work, 'wb') as f: f.setparams((1, 2, rate, 0, 'NONE', '')); f.writeframes(pcm)
    return (voiced(work, 'B', RATE) * 32767).astype('<i2').tobytes()
def recorded(folder, name):
    hits = [f for f in os.listdir(folder) if re.fullmatch(r'ubw_%s_[0-9A-F]+\.wem' % name, f)]
    if not hits: return line(next(os.path.join(folder, name + x) for x in ('.wav', '.mp3', '.ogg') if os.path.exists(os.path.join(folder, name + x))), RECORDED[name], SOFTER.get(name, 0.0)), None
    w = open(os.path.join(folder, max(hits, key=lambda h: os.path.getmtime(os.path.join(folder, h)))), 'rb').read(); i = w.find(b'fmt '); assert w[i + 8:i + 10] == b'\xff\xff', name + ' is not Vorbis'; return None, w

if __name__ == '__main__':
    bank, wel = Bank(open(sys.argv[1], 'rb').read()), open(sys.argv[2], 'rb').read(); new = []
    for name, wem in LINES.items():
        own, = [i for i, o in bank.objs.items() if o.get('src') == wem][:1]; tag = 'blake_warks_line_' + name
        sid, aid, eid = (fnv1_32(tag + s) for s in ('_sound', '_play', ''))
        bank.clone_sound(own, sid, VOICE_MIXER, wem); bank.add_play_event(eid, aid, sid, PLAY_TEMPLATE); new.append((request(name), eid)); print(name, request(name))
    folder = os.path.join(os.path.dirname(sys.argv[1]), 'lines'); grunt, = [i for i, o in bank.objs.items() if o.get('src') == LINES['slam_it_down']][:1]
    for name in RECORDED:
        pcm, vorbis = recorded(folder, name); tag = 'blake_warks_line_' + name; sid, aid, eid, wid = (fnv1_32(tag + s) for s in ('_sound', '_play', '', '_wem'))
        bank.clone_sound(grunt, sid, VOICE_MIXER, wid, media=vorbis or pcm_wem(pcm), plugin=PLUGIN_VORBIS if vorbis else PLUGIN_PCM); bank.add_play_event(eid, aid, sid, PLAY_TEMPLATE)
        new.append((request(name), eid)); print(name, request(name), 'Vorbis' if vorbis else 'PCM, %.2f s' % (len(pcm) / 96000))
        if pcm and len(sys.argv) > 5:
            with wave.open(os.path.join(sys.argv[5], 'ubw_%s.wav' % name), 'wb') as f: f.setparams((1, 2, 48000, 0, 'NONE', '')); f.writeframes(pcm)
    said = {int(x): None for row in re.findall(r'^    \w+ = \{ \d+, \d+, ([\d, ]+) \},$', open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'ride_voice.lua'), encoding='utf8').read(), re.M) for x in row.split(', ')}; assert len(said) > 60
    with tempfile.TemporaryDirectory() as d:
        def deep(name, pcm, rate):
            tag = 'blake_warks_line_inside_%s' % name; sid, aid, eid, wid = (fnv1_32(tag + s) for s in ('_sound', '_play', '', '_wem')); out = inside(pcm, rate, os.path.join(d, 'x.wav'))
            bank.clone_sound(grunt, sid, VOICE_MIXER, wid, media=pcm_wem(out, RATE), plugin=PLUGIN_PCM); bank.add_play_event(eid, aid, sid, PLAY_TEMPLATE); new.append((request('inside_%s' % name), eid)); return len(out)
        size = sum(deep(n, line(next(os.path.join(folder, n + x) for x in ('.wav', '.mp3', '.ogg') if os.path.exists(os.path.join(folder, n + x))), RECORDED[n], SOFTER.get(n, 0.0)), 48000) for n in DEEP)
        for w in said: rate, ch, x = decode(bank.media[w]); size += deep(w, (x.reshape(-1, ch).mean(1) * 32767).astype('<i2').tobytes(), rate)
    print('%d lines out of the Proto Angelo, %.1f MB' % (len(said) + len(DEEP), size / 1e6))
    open(sys.argv[3], 'wb').write(bank.build()); open(sys.argv[4], 'wb').write(wel_add(wel, new, TEMPLATE_REQUEST))
