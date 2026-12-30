"""Stand-in for src/ride_voice.lua: what V says while he is in the Proto Angelo.   usage: python3 tools/test_ride_voice.py src/ride_voice.lua"""
import os, re, sys
from lupa.lua54 import LuaRuntime
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), x) for x in ('.', '../build')]
from hircedit import fnv1_32
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read(); ev = L.eval
L.execute('''
LOG, HOOK, SAID, shared, POST, ST, EV = {}, {}, {}, {}, {}, {}, {}; thread = { get_hook_storage=function() return ST end }; re = { on_pre_application_entry=function(n, f) EV[n]=f end }
C = {}; for _, n in ipairs{ "get_shadow", "get_griffon", "get_nightmare" } do local c = { status=0, isInstruction=false }; function c:get_field(k) k=k:match("^<(.*)>k__BackingField$"); return self[k] end; C[n]=c end
V = { get_address=function() return 50 end, call=function(_, k) local c = assert(C[k], k); return { call=function(_, m) assert(m=="get_cachedServantController"); return c end } end }; function getV() return V end
function comp(x, t) assert(x==V and t=="via.wwise.WwiseContainer"); return { call=function(_,k,id) assert(k=="trigger(System.UInt32)"); SAID[#SAID+1]=id end } end
sdk = { PreHookResult={ SKIP_ORIGINAL="skip" }, to_int64=function(x) return type(x)=="table" and x:get_address() or type(x)=="string" and 1 or x end, to_managed_object=function(x) if type(x)=="table" and x.get_field then return x end; return { call=function(_,k) assert(k=="ToString()"); return x end } end,
  find_type_definition=function(t) return { get_method=function(_,m) return t.."::"..m end } end, hook=function(m,a,z) HOOK[m]=a; POST[m]=z end }; log = { info=function(x) LOG[#LOG+1]=x end }
function byName(n, how, who) return HOOK[how or "app.PlayerV::triggerVoice(System.String)"]{ 0, who or V, n } end
function byNumber(n) return HOOK["app.PlayerV::triggerVoice(System.UInt32)"]{ 0, V, n } end
function summon(n, k, works) ST={}; HOOK["app.PlayerV::summonsServant"]{ 0, V, n }; if works~=false then C[k].status=1 end; return POST["app.PlayerV::summonsServant"](7) end
function order(k) HOOK["app.PlayerV::setInstructionAction"]{ 0, V, C[k] } end
function frames(n) for i=1,n do EV.UpdateBehavior() end end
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
# what in the game is in the motions of his gestures: the summons, and the "Hm." at an order
for n, k, wems in ((0, 'get_shadow', (31710979, 175904191, 928105689)), (1, 'get_griffon', (889117835, 591578723)), (2, 'get_nightmare', (884942738, 453302208, 776915667, 708754754, 343738676))):
    L.execute(f'SAID={{}}; R=summon({n}, "{k}")'); expect(f'summons {k[4:]}: he says so, and the game goes on', (ev('R'), len(ev('SAID')), ev('SAID[1]') in {want(x) for x in wems}), (7, 1, True))
    L.execute(f'SAID={{}}; summon({n}, "{k}"); C.{k}.status=0; summon({n}, "{k}", false)'); expect('   who is out already, or doesn\'t come: nothing', len(ev('SAID')), 0)
HM = {want(x) for x in (508008510, 1026221497, 467011514)}
L.execute('SAID={}; frames(60); order("get_shadow"); frames(3)'); a = len(ev('SAID')); L.execute('frames(3)'); expect('an order: "Hm.", a moment later', (a, len(ev('SAID')), ev('SAID[1]') in HM), (0, 1, True))
L.execute('SAID={}; frames(60); order("get_shadow"); byName("SND_AUTO_PL0200_V_ORDER_SHA_NECK_WHIP"); frames(30)'); expect('an order with words: the words alone', [*ev('SAID').values()], [want(653270075)])
L.execute('SAID={}; frames(60); for i=1,10 do order("get_shadow"); frames(8) end'); expect('one order upon the other: not a "Hm." each time', len(ev('SAID')), 2)
L.execute('SAID={}; frames(60); C.get_shadow.isInstruction=true; order("get_shadow"); frames(10); C.get_shadow.isInstruction=false; shared.ridden=nil; order("get_shadow"); summon(0,"get_shadow"); frames(10)'); expect('an order given before, and everything on foot: the game\'s', len(ev('SAID')), 0)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], []); print('all right')
