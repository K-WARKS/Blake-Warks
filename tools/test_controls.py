"""Stand-in for src/controls.lua : V's lists in K's order, new defaults, an old save put in order once.   usage: python3 tools/test_controls.py src/controls.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, APP, S, CLOCK, UPDATES = {}, {}, {}, {}, 0, 0
local function ty(n) return { get_full_name=function() return n end, is_a=function() return false end } end
function obj(kind, m, f) local o; o = { f=f or {}, add_ref=function(s) return s end, get_type_definition=function() return ty(kind) end,
  get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end, set_field=function(s,k,x) assert(s.f[k]~=nil or s.new, kind.." has no field "..k); s.f[k]=x end,
  call=function(s,k,...) k=k:gsub("%(.*",""); local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
function list(t) local o; o = obj("List", { get_Count=function() return #t end, get_Item=function(i) return t[i+1] end, Add=function(x) t[#t+1]=x end, Clear=function() for i=#t,1,-1 do t[i]=nil end end }); o.t=t; return o end
function link(kind, field, id, ga, b) local f={ID=id, GameAction=ga, Default=b}; f[field]=b; return obj(kind, {}, f) end
-- the game's defaults for V, in the game's order (KeyAssign.init / KeyboardAssign.init, read in the exe)
function padDefaults(t) for _, x in ipairs({{22,0,0x10},{23,1,0x40},{27,16,0x100},{2,2,0x20},{7,5,0x1000},{4,4,0x400},{26,12,0x80},{28,13,0x800},{25,14,0x200},{8,15,0x2000}}) do t[#t+1]=link("app.config.Link","Button",x[1],x[2],x[3]) end end
function keyDefaults(t) for _, x in ipairs({{22,0,1},{23,1,2},{27,16,0x46},{2,2,0x20},{7,5,0xa2},{4,4,0xa0},{26,12,4},{28,13,0x45},{25,14,0x51},{8,15,0xa4},{6,3,0x52},{29,18,0x57},{30,19,0x53},{31,20,0x41},{32,21,0x44},{33,22,0x26},{34,23,0x28},{35,24,0x25},{36,25,0x27}}) do t[#t+1]=link("app.config.KeyLink","Key",x[1],x[2],x[3]) end end
function assign(kind, id, fill) local t={}; local o; o=obj(kind, { init=function() for i=#t,1,-1 do t[i]=nil end fill(t); local h=HOOK[kind..":init"]; S={}; h[1]({0,o}); h[2](1) end }, { TargetID=id, LinkList=list(t) }); o.t=t; return o end
sdk = { to_managed_object=function(x) return x end, hook=function(m,a,b) HOOK[m]={a,b} end,
  create_instance=function(kind) return obj(kind, {}, {ID=0, GameAction=0, Default=0, Button=0, Key=0}) end,
  find_type_definition=function(t) return { get_method=function(_,m) return t..":"..m end } end,
  to_valuetype=function(g) return obj("System.Guid", { ToString=g }) end, to_int64=function(x) return x end, to_ptr=function(x) return x end,
  get_managed_singleton=function(n) if n=="app.SaveDataManager" then return SAVE end if n=="app.GameManager" then return GM end end }
GM = obj("app.GameManager", { updatePlayerPadInput=function() UPDATES=UPDATES+1 end })
thread = { get_hook_storage=function() return S end }; re = { on_application_entry=function(n,f) APP[n]=f end }; log = { info=function(x) LOG[#LOG+1]=x end }
imgui = {}; os.clock = function() return CLOCK end
function tick() CLOCK=CLOCK+2; APP.UpdateBehavior() end
function rows(a, field) local r={}; for i, l in ipairs(a.t) do r[i]=l.f.GameAction..":"..l.f[field] end return table.concat(r," ") end
function defaults(a) local r={}; for i, l in ipairs(a.t) do r[i]=l.f.Default end return table.concat(r," ") end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, got); assert got == want, (what, got, want)
L.execute('MENU = (function() ' + src + '\nend)()'); ev = L.eval
ORDER = '0 1 2 12 16 13 4 5 15 14 9 8'
ga = lambda r: ' '.join(x.split(':')[0] for x in r.split())
# a new save: the game's init, then ours
L.execute('P = assign("app.config.KeyAssign", 2, padDefaults); K = assign("app.config.KeyboardAssign", 2, keyDefaults); P:call("init"); K:call("init")')
expect('pad: K\'s order', ga(ev('rows(P,"Button")')), ORDER)
expect('pad: new defaults (Auto D-pad Up, Recall D-pad Down, Change Weapon LT)', ev('rows(P,"Button")').split()[-3:], ['14:1', '9:2', '8:512'])
expect('pad: what the menu restores is the same', ev('defaults(P)').split()[-3:], ['1', '2', '512'])
expect('pad: row names', [ev('P.t[%d].f.ID' % i) for i in (11, 12)], [30, 17])
expect('keys: K\'s order, Taunt, then movement and camera', ga(ev('rows(K,"Key")')), ORDER + ' 3 18 19 20 21 22 23 24 25')
expect('keys: Auto mouse 5, Recall mouse 4, Change Weapon Q', ev('rows(K,"Key")').split()[9:12], ['14:6', '9:5', '8:81'])
expect('keys: row names', [ev('K.t[%d].f.ID' % i) for i in (11, 12)], [38, 17])
L.execute('OTHER = assign("app.config.KeyAssign", 1, padDefaults); OTHER:call("init")'); expect("Dante's list untouched", ev('#OTHER.t'), 10)
# an old save with its own buttons: Auto still on LT, D-pad Down taken by Book
L.execute('OLD = assign("app.config.KeyAssign", 2, padDefaults); padDefaults(OLD.t); OLD.t[8].f.Button=0x2')
L.execute('OK = assign("app.config.KeyboardAssign", 2, keyDefaults); keyDefaults(OK.t); OK.t[9].f.Key=0x5a')
L.execute('SAVE = obj("app.SaveDataManager", { getKeyAssignArray=function(i) assert(i==2) return OLD end, getKeyBoardAssignArray=function(i) assert(i==2) return OK end })')
before = ev('#OLD.t'); L.execute('tick()')
expect('old save: put in order', (before, ga(ev('rows(OLD,"Button")'))), (10, ORDER))
expect('its own buttons stay; Auto moved; Recall unbound (D-pad Down is Book\'s); Change Weapon LT', [x for x in ev('rows(OLD,"Button")').split() if x.split(':')[0] in ('13', '14', '9', '8')], ['13:2', '14:1', '9:0', '8:512'])
expect('keys: Auto on Z stays; Change Weapon Q is free', [x for x in ev('rows(OK,"Key")').split() if x.split(':')[0] in ('14', '9', '8')], ['14:90', '9:5', '8:81'])
expect('the pad told once', ev('UPDATES'), 1)
L.execute('OLD.t[11].f.Button = 0x8; tick(); tick()'); expect('once only: the player\'s own changes stay', (ev('OLD.t[11].f.Button'), ev('#OLD.t'), ev('UPDATES')), (8, 12, 1))
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
FIRST = "2defb578-0fb9-4906-9a2c-02ef2c8d8216"
def name(row, guid=FIRST):
    one = ev('(function() HOOK["app.ui4000GUI:doOnOpen"][1]({}); local h=HOOK["app.MenuBase:setMessageId(via.gui.Text, System.Guid, System.Int32)"]; S={}; local said; local t=obj("via.gui.Text", { set_Message=function(x) said=x end }); local a={0,0,t,"%s",%d}; h[1](a); h[2](1); return said or a[5] end)()' % (guid, row))
    two = ev('(function() local h=HOOK["app.MenuBase:setMessageId(via.gui.Control, System.String, System.Guid, System.Int32)"]; S={}; local said; local t=obj("via.gui.Text", { set_Message=function(x) said=x end }); local c=obj("via.gui.Control", { getObject=function(p) assert(p=="path") return t end }); local a={0,0,c,"path","{%s}",%d}; h[1](a); h[2](1); return said or a[6] end)()' % (guid.upper(), row))
    assert one == two, (one, two); return one
expect('names follow the actions: Jump, Finisher, Nightmare, Book', [name(r) for r in (2, 3, 4, 5)], [3, 6, 2, 7])
expect('ours', [name(r) for r in (10, 11)], ['RECALL FAMILIAR', 'CHANGE WEAPON'])
expect('keyboard: Taunt, then movement and the last camera row', [name(r) for r in (12, 13, 20)], [10, 11, 18])
expect("other texts untouched (Dante's first)", name(2, '371287ae-5a3e-4aec-9025-5fa4dd2d24f0'), 2)
L.execute('HOOK["app.ui4000GUI:doOnClose"][1]({})'); expect('menu closed: nothing looked at', ev('(function() local a={0,0,0,"%s",2}; S={}; HOOK["app.MenuBase:setMessageId(via.gui.Text, System.Guid, System.Int32)"][1](a); return a[5] end)()' % FIRST), 2)
L.execute('imgui = { tree_node=function() return true end, tree_pop=function() end, text=function() end, button=function() return true end }; MENU()')
expect('restore: the game\'s own lists, the pad told', (ga(ev('rows(OLD,"Button")')), ev('#OK.t'), ev('UPDATES')), ('0 1 16 2 5 4 12 13 14 15', 19, 2))
L.execute('tick()'); expect('and left so until the scripts are reset', ev('#OLD.t'), 10)
expect('names after restoring: the game\'s own', [name(r) for r in (2, 10)], [2, 10])
L.execute('OLD:call("init")'); expect("the menu's default button afterwards: ours again", ev('#OLD.t'), 12)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
L.execute('FRESH = assign("app.config.KeyAssign", 2, padDefaults); padDefaults(FRESH.t); FK = assign("app.config.KeyboardAssign", 2, keyDefaults); keyDefaults(FK.t); DANTE = assign("app.config.KeyAssign", 1, padDefaults); padDefaults(DANTE.t)')
L.execute('UI = obj("app.ui4000GUI", {}, { KeyAssignList=list({DANTE, FRESH}), KeyboardAssignList=list({FK}) }); S={}; HOOK["app.ui4000GUI:setupKeyConfigList"][1]({0,UI})')
expect("the screen's own copies counted with our rows (pause menu)", (ev('#FRESH.t'), ev('#FK.t'), ev('#DANTE.t')), (12, 21, 10))
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
