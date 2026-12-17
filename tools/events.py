import sys; sys.path.insert(0, __import__('os').path.dirname(__file__))
from hirc import *; from wems import wem_info
d = open(sys.argv[1], 'rb').read(); sec = sections(d); o = hirc(d, sec); dx = didx(d, sec)
def leaves(i, path):
    x = o.get(i)
    if not x: return []
    if x['type'] == 2: return [(x, path)]
    r = []
    for k in x['kids']: r += leaves(k, path + [x])
    return r
for e in sorted((v for v in o.values() if v['type'] == 4), key=lambda v: v['id']):
    for a in e['actions']:
        ac = o.get(a, {})
        if ac.get('atype', 0) >> 8 != 4: print('%10d  action %04x -> %s' % (e['id'], ac.get('atype', -1), ac.get('target'))); continue
        t = o.get(ac['target'], {})
        cont = 'RanSeq %d %s' % (t['id'], 'SEQ' if t.get('mode') == 1 else 'RND') if t.get('type') == 5 else TYPES.get(t.get('type'), '?')
        durs = []
        for s, p in leaves(ac['target'], []):
            if s['src'] in dx:
                off, sz = dx[s['src']]; wi = wem_info(d[off:off+sz]); durs.append('%d:%.1fs' % (s['src'], wi.get('samples', 0) / wi.get('rate', 1)))
            else: durs.append('silence')
        print('%10d  %-22s %s' % (e['id'], cont, ' '.join(durs)))
