"""Stand-in for src/skewer.lua : V on Shadow's Skewer.   usage: python3 tools/test_skewer.py src/skewer.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOKS, shared = {}, {}, {on=function(k) return not (OFF and OFF[k]) end}
function P(x,y,z) return { x=x, y=y, z=z } end; Vector3f = { new=P }
function obj(kind, m, f, a) return { f=f or {}, m={}, get_address=function() return a or 1 end, get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end,
  call=function(s,k,...) local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end, write_float=function(s,o,x) s.m[o]=x end } end
b = function(k) return "<"..k..">k__BackingField" end
A, Z = P(0,1,0), P(0,5,8)                                -- the drill: 8 m level, 4 m up
S = obj("Em5801", {}, {}, 7); OWNER = S
SHELL = obj("WeaponEm5801CannonShell", { get_GameObject=obj("GameObject", { get_Transform=obj("Transform", { getJointByName=function(n) return obj("Joint", { get_Position=function() return n=="Head" and A or n=="whip13" and Z end }) end }) }) }, { [b"cachedEm5801"]=S })
ACT = obj("WeaponEm5801_12_02", {}, { cachedCannonShell=SHELL }, 9)
NODE, GROUND, POS = "BaseMove.Jump.JumpUp.JumpUp", false, P(0,0,0)
V = obj("PlayerV", { get_shadow=S, get_position=function() return POS end, set_position=function(p) POS=p end, isGround=function() return GROUND end }, { [b"cachedMotionFSM2"]=obj("Fsm", { getCurrentNodeName=function() return NODE end }) })
function getV() return V end; log = { info=function(x) LOG[#LOG+1]=x end }; re = { on_application_entry=function(n,f) FRAME=f end }
local store = {}; thread = { get_hook_storage=function() return store end }
sdk = { to_managed_object=function(x) return x end, to_int64=function(x) return x:get_address() end, find_type_definition=function(t) assert(t=="app.fsm2.enemy.em5801.weapon.WeaponEm5801_12_02"); return { get_method=function(s,n) return n end } end, hook=function(m,a,z) HOOKS[m]={a,z} end }
function begin() HOOKS.start[1]({ 0, ACT }); HOOKS.start[2](0) end
function over() HOOKS["end"][1]({ 0, ACT }) end
function fall(x, y, z, n, dx) over(); begin(); POS=P(x,y,z); for i=1,n do FRAME(); POS=P(POS.x+(dx or 0), POS.y-0.08, POS.z) end end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
ev = L.eval; L.execute('(function() ' + src + '\nend)()')
L.execute('begin()'); expect('her timer stands while he does', [ev('SHELL.m[0x380]'), ev('SHELL.m[0x384]')], [0, 0])
L.execute('fall(0.9, 4.5, 4, 20)'); expect('beside it, coming down: led to the middle', abs(ev('POS.x')) < 0.01, True)
L.execute('fall(-0.9, 4.5, 4, 20)'); expect('from the other side, too', abs(ev('POS.x')) < 0.01, True)
L.execute('fall(0.3, 2.8, 4, 12)'); expect('a little too low: up onto it', ev('POS.y') > 2.85, True)
L.execute('fall(1.5, 4.5, 4, 10)'); expect('too far off: left alone', ev('POS.x'), 1.5)
L.execute('fall(0.5, 4.5, 4, 10, 0.05)'); expect('moving away: at most a frame of it', ev('POS.x') > 0.85, True)
L.execute('fall(0.5, 4.5, 9, 10)'); expect('beyond its end', ev('POS.x'), 0.5)
L.execute('over(); begin(); POS=P(0.5,3.2,4); for i=1,10 do FRAME(); POS=P(POS.x, POS.y+0.05, POS.z) end'); expect('on his way up', ev('POS.x'), 0.5)
L.execute('NODE="AirAttack"; fall(0.5, 4.5, 4, 10)'); expect('in a move of his', ev('POS.x'), 0.5); L.execute('NODE="BaseMove.Fall"; GROUND=true; fall(0.5, 3.1, 4, 1)'); expect('standing', ev('POS.x'), 0.5)
L.execute('GROUND=false; over(); POS=P(0.9,4,4); for i=1,3 do FRAME() end'); expect('gone: nothing', ev('POS.x'), 0.9)
L.execute('SHELL.m={}; SHELL.f[b"cachedEm5801"]=obj("Em5801", {}, {}, 8); begin()'); expect('a hostile Shadow: not hers', ev('SHELL.m[0x380]'), None)
L.execute('SHELL.m={}; SHELL.f[b"cachedEm5801"]=OWNER; OFF={ familiars=true }; begin()'); expect('switched off: as long as ever', ev('SHELL.m[0x380]'), None); L.execute('OFF=nil; begin()'); expect('   on again', ev('SHELL.m[0x380]'), 0)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
