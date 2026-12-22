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
  w.track = obj("ServantTrack", {}, { CommandStart=false }); w.order = obj("OrderInfo", {}, { Type=0, Action="" })
  w.c = obj("ServantController", { getServantTrack=function(i) assert(i==0); return w.track end, set_isCancel=function(x) w.c.f.cancel=x end, set_cancelBlock=function(x) w.c.f.block=x end },
    { [b"status"]=0, [b"commandType"]=0, [b"order"]=w.order, cancel=true, block=true })
  w.go = obj(name, { get_cachedServantController=w.c, get_position=P(1,0,0) }, { [b"cachedMotionFSM2"]=fsm(w) }); return w
end
VW = { node="BaseMove.Wait" }; G, FREE, RECALLS = true, true, false
S, GR = familiar("Em5801"), familiar("Em5800"); WH = { [0]=S, [1]=GR }
SK = obj("ShadowData", {}, { Stinger=1, DartSpecial=true, Spear=true }); GK = obj("GriffonData", {}, { Rush=true, ElectricScissors=1 }); PAD = obj("PadInput", {}, { [b"buttonOnFlags"]=0x11 })
V = obj("PlayerV", { get_shadow=S.go, get_griffon=GR.go, isGround=function() return G end, get_isInstructionGesture=function() return FREE end, get_position=P(0,0,0), get_padInput=PAD,
  summonsServant=function(...) return hooked("summonsServant", { 0, 1, ... }, function(who, seq, kind) CALLS[#CALLS+1]="summon "..who.." "..tostring(seq); local w = WH[who]; w.c.f[b"status"]=1; w.order.f.Type=3; w.order.f.Action="Appear" end) end,
  ["setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"]=function(a) CALLS[#CALLS+1]="pose "..a; VW.node = a==4 and "SummonShadow.Air.Air-Summon_Shadow" or "SummonGriffon.Air.Summon" end },
  { [b"cachedMotionFSM2"]=fsm(VW), _IsSummon=false, [b"saveData"]=obj("VData", {}, { Shadow=SK, Griffon=GK }) })
function getV() return V end; shared = { recallHeld=function() return RECALLS end }; log = { info=function(x) LOG[#LOG+1]=x end }
re = { on_application_entry=function(n,f) APP[n]=f end }
local store
thread = { get_hook_storage=function() return store end }
sdk = { PreHookResult={ SKIP_ORIGINAL="skip" }, to_int64=function(x) return x==true and 1 or x==false and 0 or x end, find_type_definition=function(t) assert(t=="app.PlayerV"); return { get_method=function(s,n) return n end } end, hook=function(m,pre,post) HOOKS[m]={pre,post} end }
function hooked(m, args, original)                      -- args[1]: thread context, as in REFramework (index 1 = context, 2 = this)
  local was = store; store = {}; local skip = HOOKS[m] and HOOKS[m][1](args)
  if skip ~= "skip" then original(args[3], args[4], args[5]) end
  local mine = store; if HOOKS[m] then HOOKS[m][2](0) end; store = was; return skip
end
function game(w, method, command)                       -- as PlayerV.update..CommandCancel: status 0 only summons, 1 gives the order if she may be given one
  w.c.f[b"commandType"] = command
  hooked(method, { 0, 1 }, function()
    if w.c.f[b"status"] == 0 then CALLS[#CALLS+1] = "plain"
    elseif w.track.f.CommandStart and not w.c.f.cancel and not w.c.f.block and PAD.f[b"buttonOnFlags"] & 0x10 ~= 0 then w.order.f.Type=1; w.order.f.Action="move "..command; CALLS[#CALLS+1]="order "..command end end)
  APP.UpdateBehavior()
end
function reset() for _, w in pairs(WH) do w.c.f[b"status"]=0; w.order.f.Type=0; w.c.f.cancel=true; w.c.f.block=true; w.track.f.CommandStart=false end; VW.node="BaseMove.Wait"; for i=1,8 do APP.UpdateBehavior() end; CALLS={}; G, FREE, RECALLS = true, true, false end
function run(w, method, command) game(w, method, command); return table.concat(CALLS, ", ") end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def run(who, command, before=''): L.execute('reset() ' + before); return ev('run')(L.globals()['S' if who == 's' else 'GR'], 'updateShadowCommandCancel' if who == 's' else 'updateGriffonCommandCancel', command)
expect('Stinger', run('s', 1), 'summon 0 false, order 1'); expect('her window is closed again', ev('S.track.f.CommandStart'), False)
expect('High Time', run('s', 2), 'summon 0 false, order 2'); expect('Skewer', run('s', 16), 'summon 0 false, order 16')
expect('in the air: his pose', run('s', 1, 'G=false'), 'summon 0 false, order 1, pose 4')
expect("the pose's own summon is left out", [ev('V.call')(ev('V'), 'summonsServant', 0, True, -2, False), ev('table.concat(CALLS, ", ")')], ['skip', 'summon 0 false, order 1, pose 4'])
expect('the other familiar is not', ev('V.call')(ev('V'), 'summonsServant', 1, True, -2, False), None)
L.execute('reset()'); expect('after the pose it counts again', ev('V.call')(ev('V'), 'summonsServant', 0, True, -2, False), None)
expect('in the air, V not free', run('s', 1, 'G=false; FREE=false'), 'summon 0 false, order 1'); expect('Skewer in the air: the game', run('s', 16, 'G=false'), 'plain')
expect('Stinger not bought', run('s', 1, 'SK.f.Stinger=0'), 'plain'); expect('air moves not bought', run('s', 2, 'SK.f.Stinger=1; SK.f.DartSpecial=false; G=false'), 'plain'); L.execute('SK.f.DartSpecial=true')
expect('Griffon', [run('g', c) for c in (4, 8, 32)], ['summon 1 false, order %d' % c for c in (4, 8, 32)]); expect('Griffon in the air', run('g', 4, 'G=false'), 'summon 1 false, order 4, pose 3')
expect('Griffon, not bought', [run('g', 4, 'GK.f.Rush=false'), run('g', 32, 'GK.f.ElectricScissors=0')], ['plain', 'plain'])
expect('no direction', run('s', 0), 'plain'); expect('Recall held', run('s', 1, 'RECALLS=true'), 'plain')
expect('no lock-on: never out without an order', run('s', 1, 'PAD.f[b"buttonOnFlags"]=1'), 'plain'); L.execute('PAD.f[b"buttonOnFlags"]=0x11')
expect('already out: the game alone', run('s', 1, 'S.c.f[b"status"]=1; S.track.f.CommandStart=true; S.c.f.cancel=false; S.c.f.block=false'), 'order 1')
expect('errors', [x for x in ev('LOG').values() if 'error' in x or 'NOT TAKEN' in x], [])
