"""Stand-in for src/behemoth.lua : the test button.   usage: python3 tools/test_behemoth.py src/behemoth.lua"""
import sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True)
L.execute('''LOG={}; function P(x,y,z) return {x=x,y=y,z=z} end; Vector3f={new=P}
function obj(m,f,a) local o; o={ add_ref=function(s) return s end, get_address=function() return a or 1 end, get_field=function(s,k) return assert(f and f[k] or k=='Armor' and 1,k) end, call=function(s,k,...) k=k:match("^[%w_]+"); local x=m[k]; assert(x~=nil,k); if type(x)=="function" then return x(...) end return x end }; return o end
HP, READY, ASKED = 0, false, nil; GO, OTHER = obj({},{},77), obj({},{},5)
HC=obj{ get_hitPoint=function() return HP end, get_maxHitPoint=5000, addHp=function(x,no) assert(no==true); if WAKING then return end; HP=HP+x end }; FREED=0
PF=obj{ get_Ready=function() return READY end, instantiate=function(p) AT=p; return GO end }
PM=obj{ requestLoad=function(id,x) ASKED=id end, getPrefab=function(id) assert(id==12); return ASKED and PF or nil end }
LIST=obj{ get_Count=2, get_Item=function(i) return i==0 and obj{ get_GameObject=OTHER } or obj{ get_GameObject=GO, get_cachedHitController=HC, setAllBreakCore=function() FREED=FREED+1 end, setAllBreakPartsControlOnly=function() FREED=FREED+10 end } end }
EM=obj({ getAliveEnemyList=LIST }, { PrefabManager=PM }); sdk={ get_managed_singleton=function() return EM end }
V=obj{ get_GameObject=obj{ get_Transform=obj{ get_Position=P(1,2,3), get_AxisZ=P(0,0,1) } } }; function getV() return V end
log={info=function(x) LOG[#LOG+1]=x end}; re={on_pre_application_entry=function(_,f) STEP=f end, on_application_entry=function() end}; imgui={ button=function() return PRESS end, same_line=function() end, text=function(x) SAID=x end }''')
menu = L.execute('return (function() ' + open(sys.argv[1], encoding='utf8').read() + '\nend)()'); ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
L.execute('PRESS=true'); menu(); expect('asked for', (ev('ASKED'), ev('SAID')), (12, 'loading')); L.execute('PRESS=false; for i=1,50 do STEP() end'); expect('waits for it', ev('AT'), None)
L.execute('READY=true; STEP()'); expect('before V', ev('AT.z'), 9.0); L.execute('for i=1,40 do STEP() end'); expect('no health yet', ev('HP'), 0); L.execute('HP=5000; WAKING=true; STEP(); STEP()'); expect('still waking', ev('HP'), 5000); L.execute('WAKING=false; for i=1,3 do STEP() end'); menu(); expect('one point left, its chains off once', (ev('HP'), ev('SAID'), ev('FREED')), (1, 'ready: 1 of 5000 health', 11))
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
