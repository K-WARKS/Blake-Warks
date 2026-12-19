"""Stand-in for src/gambit.lua: the command is exchanged once, jumps that come first, the list of skills.   usage: python3 tools/test_gambit.py src/gambit.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, APP, S = {}, {}, {}, {}
local function ty(n) return { get_full_name=function() return n end, is_a=function(_, x) return n==x or x=="via.gui.TransformObject" and n=="via.gui.Panel" end } end
function obj(kind, m, f) local o; o = { f=f or {}, add_ref=function(s) return s end, get_type_definition=function() return ty(kind) end, get_address=function() return m.address or 1 end,
  get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end, set_field=function(s,k,x) s.f[k]=x end,
  call=function(s,k,...) k=k:gsub("%(.*",""); local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
local function arr(t) return { get_element=function(_,i) return t[i+1] end } end
function button(bit, t) return obj("app.ButtonCommand", { bit=bit, t=t }) end
function lever(a, t, time, trig) return obj("app.LeverCommand", { get_angle=a, get_type=t, get_timer=time, get_trigger=trig }) end
function holder(t, time, parts) local h; local o=obj("app.CommandHolder", { get_type=function() return h.t end, set_type=function(x) h.t=x end, get_timer=time,
  getCommandCount=function() return #parts end, AddCommand=function(c) parts[#parts+1]=c end }, { commandList=arr(parts) }); h=o; o.t=t; o.parts=parts; return o end
local NEW = { ["app.ButtonCommand"]=function(bit,t) return { "button", bit, t } end, ["app.LeverCommand"]=function(a,t,time,trig) return { "lever", a, t, time, trig } end }
sdk = { PreHookResult={SKIP_ORIGINAL="skip"}, to_ptr=function(x) return x end, to_managed_object=function(x) return x end, create_managed_string=function(x) return x end,
  create_instance=function(kind) local made; made = { add_ref=function(s) return s end, call=function(s,k,...) if k:find("^.ctor") then
      if kind=="app.CommandHolder" then local _,t,time=...; local h=holder(t,time,{}); for a,b in pairs(h) do s[a]=b end else s.made=NEW[kind](...) end else error(k) end end }; return made end,
  hook=function(m,a,b) HOOK[m]={a,b} end,
  find_type_definition=function(t) return { get_method=function(_,m) if t=="via.gui.message" then return { call=function(_,_,g) return "<ICON ACT_RB>+<ICON ACT_LS> forward +<ICON ACT_BtnL>" end } end return t..":"..m end } end }
ValueType = { new=function() return obj("System.Guid", { [".ctor"]=function() end }) end }
thread = { get_hook_storage=function() return S end }; re = { on_application_entry=function(n,f) APP[n]=f end }; log = { info=function(x) LOG[#LOG+1]=x end }
GAMBIT = holder(0x800000000000, 0.5, { button(0x10,0), button(0x1000,2) }); local like = holder(0x200, 0.5, { button(0x10,0), lever(45,0,0.1,false), button(0x1000,2) })
all = { like, GAMBIT }
manager = obj("app.CommandManger", { AddCommand=function(h) all[#all+1]=h; manager.f.commandCount=#all end }, { commandList=arr(all), commandCount=2 })
GROUND, STEP, WALL, TYPE = false, false, false, 0x800000000000
V = obj("app.PlayerV", { address=7, get_commandManager=function() return manager end, isGround=function() return GROUND end, checkEnemyStep=function() return STEP end, checkWallJump=function() return WALL end }, { ["<commandType>k__BackingField"]=TYPE })
function getV() return V end
function guid(x) return obj("System.Guid", { ToString=x }) end
function list(t) return obj("List", { get_Count=function() return #t end, get_Item=function(i) return t[i+1] end, Add=function(x) t[#t+1]=x end, RemoveAt=function(i) table.remove(t,i+1) end }) end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, got); assert got == want, (what, got, want)
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
L.execute('APP.UpdateBehavior(); APP.UpdateBehavior()')
expect('one new command, the old one off', (ev('#all'), ev('GAMBIT.t'), ev('all[3].t') == 0x800000000000), (3, 0, True))
expect('lock-on, forward, jump', [list(ev('all[3].parts[%d].made' % i).values()) for i in (1, 2, 3)], [['button', 0x10, 0], ['lever', 45, 0, 0.1, False], ['button', 4, 2]])
check = lambda: ev('(function() S={}; local a=HOOK["app.PlayerV:checkCommand"][1]({0,V}); return a=="skip" and HOOK["app.PlayerV:checkCommand"][2](1)==0 end)()')
expect('in the air: goes on', check(), False); L.execute('STEP=true'); expect('an enemy to step on first', check(), True); L.execute('GROUND=true'); expect('not on the ground', check(), False)
L.execute('GROUND=false; STEP=false; WALL=true'); expect('a wall first', check(), True); L.execute('V.f["<commandType>k__BackingField"]=0x200'); expect('other commands', check(), False)
L.execute('''local G, O = "851c5b1c-1a1a-4117-9b8e-50f100e42358", "other"
local function skill(g) return obj("app.SkillInfo", {}, { CommandID=guid(g) }) end
cane, abil = list({ skill(O), skill(G) }), list({ skill(O) })
A = obj("cat", {}, { Category=0, DataList=abil, PossessNum=1, TotalNum=1 }); C = obj("cat", {}, { Category=27, DataList=cane, PossessNum=2, TotalNum=2 })
local t2 = obj("via.gui.Text", { get_MessageId=guid(G), get_Next=function() end, set_Message=function(x) TEXT=x end }); local t1 = obj("via.gui.Text", { get_MessageId=guid(O), get_Next=t2, set_Message=function() error("wrong text") end })
local inner = obj("via.gui.Panel", { get_Child=t1, get_Next=function() end })
UI = obj("app.ui3110GUI", {}, { categoryData=list({ C, A }), listData=abil, listIndex=1, descPanel=obj("via.gui.Panel", { get_Child=inner }) })
for _, n in ipairs({ "setupSkillData", "updateMemo" }) do local h=HOOK["app.ui3110GUI:"..n]; S={}; h[1]({0,UI}); h[2](0) end''')
expect('in the list', (ev('cane:call("get_Count")'), ev('abil:call("get_Count")'), ev('C.f.TotalNum'), ev('A.f.PossessNum')), (1, 2, 1, 2)); expect('its input', ev('TEXT'), '<ICON ACT_RB>+<ICON ACT_LS> forward +<ICON ACT_BtnD>')
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
