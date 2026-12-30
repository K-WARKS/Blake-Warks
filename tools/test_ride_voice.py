"""Stand-in for src/ride_voice.lua: what V says while he is in the Proto Angelo.   usage: python3 tools/test_ride_voice.py src/ride_voice.lua"""
import os, re, sys
from lupa.lua54 import LuaRuntime
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), x) for x in ('.', '../build')]
from hircedit import fnv1_32
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read(); ev = L.eval
L.execute('''
LOG, HOOK, SAID, shared = {}, {}, {}, {}; V = { get_address=function() return 50 end }; function getV() return V end
function comp(x, t) assert(x==V and t=="via.wwise.WwiseContainer"); return { call=function(_,k,id) assert(k=="trigger(System.UInt32)"); SAID[#SAID+1]=id end } end
sdk = { PreHookResult={ SKIP_ORIGINAL="skip" }, to_int64=function(x) return type(x)=="table" and x:get_address() or type(x)=="string" and 1 or x end, to_managed_object=function(x) return { call=function(_,k) assert(k=="ToString()"); return x end } end,
  find_type_definition=function(t) return { get_method=function(_,m) return t.."::"..m end } end, hook=function(m,a) HOOK[m]=a end }; log = { info=function(x) LOG[#LOG+1]=x end }
function byName(n, how, who) return HOOK[how or "app.PlayerV::triggerVoice(System.String)"]{ 0, who or V, n } end
function byNumber(n) return HOOK["app.PlayerV::triggerVoice(System.UInt32)"]{ 0, V, n } end
function many(n, f, x) SAID={}; local k=0; for i=1,n do if f(x)=="skip" then k=k+1 end end; return k, #SAID end
''')
L.execute('(function() ' + src + '\nend)()')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values()))
want = lambda n: fnv1_32('blake_warks_line_inside_%s_request' % n)
expect('on foot everything is the game\'s', (ev('byName("SND_AUTO_PL0200_V_ORDER_GO")'), ev('byNumber(253038723)'), ev('shared.spoken(4135230116)'), len(ev('SAID'))), (None, None, 4135230116, 0))
L.execute('shared.ridden={ k={ joint="Swollen_Tail1" } }'); expect('on the Queen, too', ev('byName("SND_AUTO_PL0200_V_ORDER_GO")'), None)
L.execute('shared.ridden={ k={ takes=true } }'); expect('in the Proto Angelo: a line of ours in place of the game\'s', (ev('byName("SND_AUTO_PL0200_V_ORDER_SHA_NECK_WHIP")'), ev('SAID[1]')), ('skip', want(653270075)))
expect('by its number the same', (ev('byNumber(2330088108)'), ev('SAID[2]')), ('skip', want(653270075)))
expect('three in turn, never one twice running', tuple(ev('{ many(200, byName, "SND_AUTO_PL0200_V_ORDER_GO") }').values()), (200, 200)); s = [*ev('SAID').values()]; expect('   which', (set(s), any(a == b for a, b in zip(s, s[1:]))), ({want(x) for x in (781704896, 179027998, 889117835)}, False))
n = ev('{ many(3000, byName, "SND_AUTO_PL0200_V_ORDER_SHA_COMBO") }')[2]; expect('where the game keeps quiet seven times in ten, so do we', 750 < n < 1050, True)
L.execute('SAID={}'); expect('called back (triggerSE)', (ev('byName("SND_AUTO_PL0200_V_AUTOMODE_OUT", "app.GameModel::triggerSE(System.String)")'), ev('SAID[1]') in {want(x) for x in (820626815, 867742600, 343233350, 237473438, 626735510, 864485561)}), ('skip', True))
expect('sounds that aren\'t his voice, and other people\'s', (ev('byName("SND_MOT_PL0200_AIRTRICK_IN", "app.GameModel::triggerSE(System.String)")'), ev('byName("SND_AUTO_PL0200_V_ORDER_GO", "app.GameModel::triggerSE(System.String)", { get_address=function() return 9 end })'), ev('byName("SND_AUTO_PL0200_V_ATK_S")'), ev('byNumber(77)')), (None,) * 4)
expect('K\'s four, as they go into the tattoos', [ev(f'shared.spoken({x})') for x in (4135230116, 792093675, 2708749076, 2179358147, 5)], [want(x) for x in ('seek_thy_nest', 'fold_thy_wings', 'sheathe_thy_claws', 'quit_thy_form')] + [5])
expect('errors', list(ev('LOG').values()), []); print('all right')
