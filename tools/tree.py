import sys; sys.path.insert(0, __import__('os').path.dirname(__file__))
from hirc import *
d = open(sys.argv[1], 'rb').read(); sec = sections(d); objs = hirc(d, sec); dx = didx(d, sec)
names = {}
if len(sys.argv) > 2:
    for l in open(sys.argv[2]):
        if l.strip(): h, n = l.split(None, 1); names[int(h)] = n.strip()
def show(i, ind):
    o = objs.get(i)
    if not o: print(' '*ind + 'ext %d' % i); return
    t = TYPES.get(o['type'], o['type'])
    if o['type'] == 2:
        dur = dx.get(o['src'], (0, 0))[1]
        print(' '*ind + 'Sound %d wem=%d %s plugin=%08x bytes=%d' % (i, o['src'], 'embedded' if o['src'] in dx else 'STREAM', o['plugin'], dur)); return
    extra = ''
    if o['type'] == 5: extra = 'mode=%s rmode=%s avoid=%s loop=%s play=%d' % ('SEQ' if o.get('mode') == 1 else 'RND' if o.get('mode') == 0 else o.get('mode'), o.get('rmode'), o.get('avoid'), o.get('loop'), len(o.get('playlist', [])))
    print(' '*ind + '%s %d %s' % (t, i, extra))
    for k in o['kids']: show(k, ind+2)
for o in objs.values():
    if o['type'] == 4:
        print('EVENT %d %s' % (o['id'], names.get(o['id'], '')))
        for a in o['actions']:
            ac = objs.get(a, {}); print('  action %d type=%04x -> %s' % (a, ac.get('atype', -1), ac.get('target')))
            if ac.get('atype', 0) >> 8 == 4: show(ac['target'], 4)
