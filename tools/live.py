"""live.py <game>: which loose files under natives/ the game ignores, because its archives still have the entry (Fluffy blanks it when it installs a mod; a file copied over by hand isn't blanked). Prints time, size, archive, path. Needs pakx.py beside it"""
import os, sys, time; game = sys.argv[1]; src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pakx.py')).read(); exec(src[:src.index('game, out, lst')])
paks = sorted(glob.glob(os.path.join(game, 're_chunk_000.pak.patch_*.pak')), reverse=True) + [os.path.join(game, 're_chunk_000.pak')]; opened = [(os.path.basename(p), read_index(p)[1]) for p in paks]; n = bad = 0
for d, _, fs in os.walk(os.path.join(game, 'natives')):
    for f in fs:
        p = os.path.join(d, f); rel = os.path.relpath(p, game).replace(os.sep, '/'); k = key(rel); n += 1; hit = next((a for a, i in opened if k in i), None)
        if hit: bad += 1; s = os.stat(p); print(time.strftime('%m-%d %H:%M', time.localtime(s.st_mtime)), s.st_size, hit.replace('re_chunk_000.', ''), rel)
print(n, 'loose files,', bad, 'ignored')
