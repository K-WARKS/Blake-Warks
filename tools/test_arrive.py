"""Stand-in for src/arrive.lua : lock-on moves out of the tattoos.   usage: python3 tools/test_arrive.py src/arrive.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, APP, HOOKS, CALLS = {}, {}, {}, {}
function obj(kind, m, f) return { f=f or {}, get_address=function() return 1 end, get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end,
  set_field=function(s,k,x) assert(s.f[k]~=nil, kind.." has no field "..k); s.f[k]=x end, call=function(s,k,...) local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end } end
b = function(k) return "<"..k..">k__BackingField" end
P = function(x,y,z) return { x=x, y=y, z=z } end
function fsm(who) return obj("MotionFsm2", { getCurrentNodeName=function(i) return who.node end }) end
function familiar(name)
  local w = { node="Empty" }
  w.c = obj("ServantController", { ["setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"]=function(n,l,f,m,c,t)
      assert(l==0 and f==10.0 and m==1 and c==0 and t==1); CALLS[#CALLS+1]="order "..n; w.node=n..".Start" end }, { [b"status"]=0, [b"commandType"]=0, [b"isInstruction"]=false, [b"order"]=obj("OrderInfo", { reset=function() CALLS[#CALLS+1]="reset" end }) })
  w.go = obj(name, { get_cachedServantController=w.c, get_position=P(1,0,0) }, { [b"cachedMotionFSM2"]=fsm(w) }); return w
end
VW = { node="BaseMove.Wait" }; G, FREE, RECALLS = true, true, false
S, GR = familiar("Em5801"), familiar("Em5800"); WH = { [0]=S, [1]=GR }
function cond(appear, from, much) local o = obj("Conditions", {}, { Appear=appear }); o.m={ [0x28]=from, [0x2C]=much }; o.read_float=function(s,a) return s.m[a] end; o.write_float=function(s,a,x) s.m[a]=x end; return o end
CO = { cond(4, 2.5, 997.5), cond(3, 0.0, 1.0) }
SK = obj("ShadowData", {}, { Stinger=1, DartSpecial=true, Spear=true }); GK = obj("GriffonData", {}, { Rush=true, ElectricScissors=1 }); PAD = obj("PadInput", {}, { [b"buttonOnFlags"]=0x11 })
V = obj("PlayerV", { get_shadow=S.go, get_griffon=GR.go, isGround=function() return G end, get_isInstructionGesture=function() return FREE end, get_position=P(0,0,0), get_padInput=PAD,
  summonsServant=function(who, seq, kind, draw) assert(kind==-2 and seq==false); local w = WH[who]; if w.c.f[b"status"]==0 then w.c.f[b"status"]=1; w.c.f[b"isInstruction"]=true; CALLS[#CALLS+1]="summon "..who end end,
  setInstructionAction=function(c) assert(c.f[b"isInstruction"]==false); CALLS[#CALLS+1]="gesture" end,
  ["setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"]=function(a) CALLS[#CALLS+1]="pose "..a; VW.node = a==4 and "SummonShadow.Air.Air-Summon_Shadow" or "SummonGriffon.Air.Summon" end },
  { [b"cachedMotionFSM2"]=fsm(VW), _IsSummon=false, [b"saveData"]=obj("VData", {}, { Shadow=SK, Griffon=GK }),
    CharacteristicParameter=obj("GilverParameter", {}, { ServantAppear=obj("A", {}, { Shadow=obj("S", {}, { ConditionsList=obj("List", { get_Count=2, get_Item=function(i) return CO[i+1] end }) }) }) }) })
function getV() return V end; shared = { arriveOff=false, recallHeld=function() return RECALLS end }; log = { info=function(x) LOG[#LOG+1]=x end }
re = { on_application_entry=function(n,f) APP[n]=f end }
local store
thread = { get_hook_storage=function() return store end }
sdk = { create_managed_string=function(x) return x end, to_ptr=function(x) return x end, PreHookResult={ SKIP_ORIGINAL="skip" }, to_int64=function(x) return x==true and 1 or x==false and 0 or x end, find_type_definition=function(t) assert(t=="app.PlayerV"); return { get_method=function(s,n) return n end } end, hook=function(m,pre,post) HOOKS[m]={pre,post} end }
function game(w, method, command)                       -- as PlayerV.update..CommandCancel at status 0; args[1]: thread context, [2] this
  w.c.f[b"commandType"] = command; store = {}
  if HOOKS[method][1]({ 0, 1 }) ~= "skip" then CALLS[#CALLS+1]="the game" end; RET = HOOKS[method][2](0); APP.UpdateBehavior()
end
function reset() for _, w in pairs(WH) do w.c.f[b"status"]=0; end; VW.node="BaseMove.Wait"; for i=1,8 do APP.UpdateBehavior() end; CALLS={}; G, FREE, RECALLS = true, true, false end
function run(w, method, command) game(w, method, command); return table.concat(CALLS, ", ") end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def run(who, command, before=''): L.execute('reset() ' + before); return ev('run')(L.globals()['S' if who == 's' else 'GR'], 'updateShadowCommandCancel' if who == 's' else 'updateGriffonCommandCancel', command)
G_ = 'summon 0, gesture, reset, order %s'
expect('Stinger', [run('s', 1), ev('RET')], [G_ % 'Stinger', 1]); expect('High Time', run('s', 2), G_ % 'HighTime'); expect('Skewer', run('s', 16), G_ % 'Skewer')
expect('in the air: his pose', [run('s', 1, 'G=false'), run('s', 2, 'G=false')], [G_ % 'DartRush, pose 4', G_ % 'DartFall, pose 4'])
expect('in the air, V not free', run('s', 1, 'G=false; FREE=false'), G_ % 'DartRush'); expect('Skewer in the air: the game', [run('s', 16, 'G=false'), ev('RET')], ['the game', 0])
expect('Stinger not bought', run('s', 1, 'SK.f.Stinger=0'), 'the game'); expect('air moves not bought', run('s', 2, 'SK.f.Stinger=1; SK.f.DartSpecial=false; G=false'), 'the game'); L.execute('SK.f.DartSpecial=true')
expect('Griffon', [run('g', c) for c in (4, 8, 32)], ['summon 1, gesture, reset, order ' + n for n in ('Rush', 'AmbientElectric', 'ElectricScissors')]); expect('Griffon in the air', run('g', 4, 'G=false'), 'summon 1, gesture, reset, order Rush, pose 3')
expect('Griffon, not bought', [run('g', 4, 'GK.f.Rush=false'), run('g', 32, 'GK.f.ElectricScissors=0')], ['the game', 'the game'])
expect('no direction', run('s', 0), 'the game'); expect('Recall held', run('s', 1, 'RECALLS=true'), 'the game')
expect('no lock-on', run('s', 1, 'PAD.f[b"buttonOnFlags"]=1'), 'the game'); L.execute('PAD.f[b"buttonOnFlags"]=0x11')
expect('already out', run('s', 1, 'S.c.f[b"status"]=1'), 'the game'); expect('on the way in', run('s', 1, 'S.c.f[b"status"]=3'), 'the game')
expect('her air attack from low down, the other conditions as they were', [ev('CO[1].m[0x28]'), ev('CO[1].m[0x2C]'), ev('CO[2].m[0x28]'), ev('CO[2].m[0x2C]')], [0.5, 999.5, 0.0, 1.0])
expect('the summon itself is not hooked', ev('HOOKS.summonsServant'), None)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
