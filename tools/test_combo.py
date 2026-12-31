"""Stand-in game for src/cane_combo.lua: usage python3 tools/test_combo.py <built script or src/cane_combo.lua>"""
import os, sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(); code = open(sys.argv[1], encoding='utf8').read()
if 'CANE COMBO' not in code: code = 'state, save, getV, shared = {}, function() end, function() return V end, {on=function(k) return not (OFF and OFF[k]) end, tinted={}}\n;(function()\n' + code + '\nend)()'
L.execute('''
LOG, CB, HOOK = {}, {}, {}
function obj(m) return setmetatable({m=m, f={}}, {__index={call=function(s,n,...) n=n:match("^[%w_]+"); local x=s.m[n]; if x==nil then error("no method "..n) end
   if type(x)=="function" then return x(...) end return x end, get_field=function(s,k) return s.f[k] end, set_field=function(s,k,x) assert(s.f[k]~=nil,k); s.f[k]=x end,
   add_ref=function(s) return s end, get_address=function(s) return tostring(s.m) end, create_holder=function(s) return s end}}) end
DT, DYING, EZ, slots = 5000, false, 2, 0
mot = {bank=0, id=0, frame=0}; bankIn = false
layer = obj{get_MotionBankID=function() return mot.bank end, get_MotionID=function() return mot.id end, get_Frame=function() return mot.frame end,
  changeMotion=function(b,i,f,inter,mode,curve) assert(bankIn); CHANGED=inter; mot={bank=b,id=i,frame=f} end}
motion = obj{getLayer=layer, hasMotion=function(b,i) return bankIn and b==190 end, getDynamicMotionBankCount=function() return slots end,
  getDynamicMotionBank=function() end, setDynamicMotionBankCount=function(n) slots=n end, setDynamicMotionBank=function(i,b) assert(i<slots and i>0); bankIn=true end}
UD = {}; for _,id in ipairs{80,81,85,51,55,56,57,58} do UD[id]=obj{}; for _,k in ipairs{"AttackDir","DamageValue","StylishPoint","DevilTriggerAdd","HitDisableTime","DmgReactionValue","DamageType","DamageTypeLean",
  "DamageTypeBlown","HitStopSpeed","HitStopTime","HitMarkAngle","HitEffType","HitSeType","StylishTime","HitBackDir","BlownTransType","SuctionParamID","AttrPhysics","AttackFlag","GuardDmgValue","SameAttackID"} do UD[id].f[k]=-7 end end
JOINTS = {}
local function at(x,z) return obj{get_Transform=obj{get_Position={x=x,y=0,z=z}, get_AxisZ={x=0,y=0,z=1}, getJointByName=function(n) return JOINTS[n] and obj{get_Position={x=x,y=1,z=z-JOINTS[n]}} end}} end
vhc = obj{}; ehc = obj{isStateDying=function() return DYING end}
V = obj{get_cachedMotion=motion, get_cachedRequestSetCollider=obj{getRequestSetUserData=function(id) return UD[id] end}, get_GameObject=at(0,0), get_devilTriggerGauge=function() return DT end, get_cachedHitController=vhc}
enemy = obj{get_cachedHitController=ehc, get_GameObject=function() return at(0,EZ) end}
list = obj{get_Count=1, get_Item=function() return enemy end}
sdk = {create_resource=function() return obj{} end, create_instance=function() return obj{set_MotionBank=function() end} end, get_managed_singleton=function() return obj{getAliveEnemyList=list} end,
  find_type_definition=function(t) return {get_method=function() return t end} end, hook=function(m,a,b) if m=="app.HitController" then HOOK.pre=a else HOOK.a, HOOK.b = a, b end end, to_ptr=function(x) return x end, to_managed_object=function(x) return x end}
STORE={}; thread={get_hook_storage=function() return STORE end}
function asks(mask) HOOK.a{nil, {read_dword=function(_,o) assert(o==0x48); return mask end}}; return HOOK.b(1) end
log = {info=function(s) LOG[#LOG+1]=s end}; re = {on_pre_application_entry=function(n,f) CB[n]=f end, on_script_reset=function(f) CB.reset=f end}
function tick(n) for i=1,n or 1 do CB.UpdateMotion(); mot.frame=mot.frame+1 end end
function play(b,i) mot={bank=b,id=i,frame=0}; tick(1) end
''')
L.execute(code); g = L.globals()
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, got); assert got == want, (what, got, want)
now = lambda: (g.mot.bank, g.mot.id)
g.tick(3)
g.play(20, 5000); expect('first tap', now(), (190, 1)); expect('damage', g.UD[80].f.DamageValue, 36.0)
g.tick(20); g.play(20, 5000); expect('second tap', now(), (190, 2)); expect('damage', g.UD[81].f.DamageValue, 45.0); expect('first set put back', g.UD[80].f.DamageValue, -7)
g.tick(30); g.play(20, 5000); expect('third tap starts over', now(), (190, 1))
g.play(0, 0); expect('numbers put back', [g.UD[i].f[k] for i in (80, 81, 85) for k in ('DamageValue', 'AttackFlag', 'SameAttackID')], [-7] * 9)
g.DT = 2999; g.play(20, 5000); expect('under three bars: V\'s own', now(), (20, 5000)); g.tick(5); g.DT = 3000; g.tick(5); expect('not changed halfway', now(), (20, 5000))
g.play(20, 5000); expect('again right after it, with three bars', now(), (190, 1)); g.play(0, 0)
g.DYING = True; g.play(20, 5000); expect('weakened in front: V\'s own', now(), (20, 5000)); g.play(0, 0)
g.EZ = -3; g.play(20, 5000); expect('weakened behind', now(), (190, 1)); g.EZ = 2
di = L.eval('obj{get_AttackHitController=vhc}'); L.execute('function dmg(d) d.f.Damage=40; d.f.DamageReaction=50; d.f.DamageReactionSubBelowThreshold=1; HOOK.pre{nil, ehc, d} return d.f.Damage end')
expect('weakened enemy hit', g.dmg(di), 0.0)
L.execute('NO=0; shared.refuse=function(dt) NO=NO+1 end'); g.DT = 2500; g.play(20, 5000); g.tick(12); g.play(20, 5020); g.tick(20); expect('bounces off: the bars say no, once', g.NO, 1); g.play(0, 0)
g.DT = 4000; g.play(20, 6020); g.tick(3); expect('not with three bars', g.NO, 1); g.play(0, 0)
L.execute('SABRE=true; V.f.PhotonSword=obj{get_enable=function() return SABRE end}'); g.DT = 0; g.DYING = False; g.play(20, 5000); expect('powered up, no DT: the combo', now(), (190, 1)); expect('its damage', (round(g.UD[80].f.DamageValue, 2), g.UD[80].f.GuardDmgValue == g.UD[80].f.DamageValue), (46.0, True))
g.tick(20); g.play(20, 5000); expect('and its second hit', (now(), round(g.UD[81].f.DamageValue, 2)), ((190, 2), 57.5)); g.SABRE = False; g.play(0, 0); g.play(20, 5000); expect('worn off: V\'s own', now(), (20, 5000)); g.play(0, 0)
g.DT = 1500; L.execute('shared.mirage=true'); g.play(20, 5000); expect('Mirage Edge out: not from here', now(), (20, 5000)); L.execute('L0_={191,13}; shared.cane(V, 1)'); g.play(191, 13); g.tick(5); expect('but with the same numbers', g.UD[80].f.DamageValue, 36.0)
g.play(20, 5000); L.execute('shared.cane(V, 2)'); g.play(191, 14); g.tick(5); expect('the second', (g.UD[80].f.DamageValue, g.UD[81].f.DamageValue), (-7, 45.0)); g.play(191, 15); g.tick(1); expect('put back', g.UD[81].f.DamageValue, -7); L.execute('shared.mirage=false'); g.play(0, 0)
g.DT = 3000; g.DYING = False; g.play(20, 6000); expect('in the air with three bars: V\'s own, and it goes through', (now(), g.asks(16), g.asks(6)), ((20, 6000), 0, 1)); expect('somebody is moved by it', (g.UD[51].f.DmgReactionValue, g.UD[51].f.DamageValue), (50.0, -7))
g.DT = 100; g.tick(5); expect('not changed halfway', g.asks(16), 0); g.play(20, 6000); expect('the next, with less: it bounces off', (g.asks(16), g.UD[51].f.DmgReactionValue), (1, -7)); g.play(0, 0)
g.DT = 3000; g.DYING = True; g.play(0, 0)
L.execute('JOINTS={Hip=1.5,Tail01=2.5,Tail03=3.3,Tail06=4.3}')      # a Behemoth from behind (its way from the root, 4000/10)
g.EZ = 4.6; g.play(20, 5000); expect('at its rear, the root out of reach: V\'s own', now(), (20, 5000)); g.play(0, 0)
g.EZ = 7.6; g.play(20, 5000); expect('out of reach of the tail, too: the combo', now(), (190, 1)); g.play(0, 0)
g.EZ = -4.6; L.execute('JOINTS={Hip=-1.5}'); g.play(20, 5000); expect('its rear behind V: the combo', now(), (190, 1)); g.play(0, 0); L.execute('JOINTS={}'); g.EZ = 2; g.DYING = False; g.play(0, 0)
g.DT = 3000; g.DYING = True; g.play(20, 6000); expect('a weakened one near: its hits left alone', (g.asks(16), g.asks(6), g.UD[51].f.DmgReactionValue), (0, 1, -7)); g.DYING = False; g.play(20, 6000); g.play(20, 5000); expect('over into the combo', (g.asks(16), g.UD[51].f.DmgReactionValue, g.UD[80].f.DamageValue), (1, -7, 36.0)); g.play(0, 0)
errors = [x for x in g.LOG.values() if 'error' in x or 'no field' in x]; expect('errors', errors, [])
