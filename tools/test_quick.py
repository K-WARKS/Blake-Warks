"""Stand-in for src/quick.lua : windows set earlier, and only there.   usage: python3 tools/test_quick.py src/quick.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, PRE, APP = {}, {}, {}
function obj(kind, m, f) return { f=f or {}, get_address=function() return 1 end, get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end,
  set_field=function(s,k,x) assert(s.f[k]~=nil, kind.." has no field "..k); s.f[k]=x end, call=function(s,k,...) local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end } end
function track(kind, keys) local f = {}; for _, k in ipairs(keys) do f[k.."Reserve"], f[k.."Start"] = false, false end; return obj(kind, {}, f) end
function motion(m) local l = obj("layer", { get_MotionBankID=function() return m.bank end, get_MotionID=function() return m.id end, get_Frame=function() return m.f end }); return obj("Motion", { getLayer=function(i) assert(i==0); return l end }) end
function fsm(who) return obj("MotionFsm2", { getCurrentNodeName=function(i) return who.node end }) end
VM, SM = { bank=0, id=0, f=0, node="BaseMove.Wait" }, { bank=0, id=0, f=0, node="Wait" }
PT = track("app.PlayerGilverTrack", { "Command", "Jump", "Provoke", "All" }); ST = track("app.Em5801ServantTrack", { "NormalAttack", "ComboAttack", "CommandAttack" })
b = function(k) return "<"..k..">k__BackingField" end
SC = obj("ServantController", { get_cachedMotion=motion(SM), getServantTrack=function(i) assert(i==0); return ST end }, { [b"status"]=0, [b"order"]=obj("OrderInfo", {}, { Enable=false, Type=0 }), [b"reviveTimer"]=0.0, [b"windRetreatBanSummonsTimer"]=0.0, [b"isRetreatReserve"]=false, [b"isSetup"]=true })
S = obj("Em5801", { get_cachedServantController=SC }, { [b"cachedMotionFSM2"]=fsm(SM) })
H, G = 0.0, true
V = obj("PlayerV", { get_cachedMotion=motion(VM), get_playerTrack=PT, get_shadow=S, get_griffon=S, isGround=function() return G end, get_position=function() return { y = 5.0 + H } end, get_groundHeight=5.0 },
  { [b"cachedMotionFSM2"]=fsm(VM), [b"isEm5801Enable"]=true, [b"isEm5800Enable"]=true, [b"instructionBanTimer"]=0.0,
    CharacteristicParameter=obj("GilverParameter", {}, { ServantAppear=obj("A", {}, { Shadow=obj("S", {}, { ConditionsList=obj("List", { get_Count=1, get_Item=obj("C", {}, { Appear=3, Action=5, CheckStatus=32, TargetDistance={ s=0.0, r=2.0 }, TargetAngleRange=60.0, MyHeight={ s=0.0, r=9.0 } }) }) }) }) }) })
function getV() return V end; shared = {}; log = { info=function(x) LOG[#LOG+1]=x end }
re = { on_application_entry=function(n,f) APP[n]=f end, on_pre_application_entry=function(n,f) PRE[n]=f end }
function clear(t) for k in pairs(t.f) do t.f[k]=false end end
function at(m, t, bank, id, f, k) clear(PT); clear(ST); m.bank, m.id, m.f = bank, id, f; PRE.UpdateBehavior(); return (t.f[k.."Reserve"] and "kept" or "")..(t.f[k.."Start"] and "free" or "") end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, got); assert got == want, (what, got, want)
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
v = lambda bank, id, k, *f: [ev('at')(L.globals().VM, L.globals().PT, bank, id, x, k) for x in f]
s = lambda bank, id, k, *f: [ev('at')(L.globals().SM, L.globals().ST, bank, id, x, k) for x in f]
expect('back dodge', v(0, 2510, 'Command', 39, 40, 44.9, 45, 64, 65), ['', 'kept', 'kept', 'free', 'free', '']); expect('all of it', v(0, 2510, 'All', 45), ['free'])
expect('Shadow called in the air', v(20, 1100, 'Jump', 18, 19, 24), ['', 'kept', 'free']); expect('Griffon', v(20, 2100, 'Command', 24, 25, 30), ['', 'kept', 'free'])
expect('others are left alone', v(0, 2010, 'Command', 45) + v(20, 2510, 'Command', 45), ['', '']); L.execute('VM.bank, VM.id = 0, 0')
expect('Combo B, second part', s(20, 11, 'NormalAttack', 110, 111, 116, 140), ['', 'kept', 'free', '']); expect('not the combo command', s(20, 11, 'ComboAttack', 120), [''])
if 'CHECK' in src:
    L.execute('for i=1,3 do APP.UpdateBehavior() end; shared.pressed(1, false); for i=1,50 do APP.UpdateBehavior() end'); expect('not out: told', any('pressed, not out' in x for x in ev('LOG').values()), True)
    L.execute('G=false; H=0.4; VM.node="BaseMove.Fall"; shared.pressed(1, false); APP.UpdateBehavior(); VM.node="SummonShadow.Air.Air-Summon_Shadow"; for i=1,6 do APP.UpdateBehavior() end; H=0; G=true; VM.node="BaseMove.Wait"; APP.UpdateBehavior()')
    expect('low summon: told', [any(w in x for x in ev('LOG').values()) for w in ('0.40 m up, from BaseMove.Fall', 'air summon from 0.40 m')], [True, True])
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
