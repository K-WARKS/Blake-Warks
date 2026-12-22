"""Stand-in for src/leap.lua and Stinger's side of src/skewer.lua: the leap off the drill and at a ledge.   usage: python3 tools/test_leap.py src/leap.lua"""
import math, sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); read = lambda p: open(p, encoding='utf8').read(); src = read(sys.argv[1]); drill = read(sys.argv[1].replace('leap.lua', 'skewer.lua'))
L.execute('''
LOG, HOOK, CB, CALLED = {}, {}, {}, {}
function P(x,y,z) return { x=x, y=y, z=z } end; Vector3f = { new=P }; Quaternion = { new=function(w,x,y,z) return { w=w, x=x, y=y, z=z } end }
function b(k) return "<"..k..">k__BackingField" end
function obj(kind, m, f, a) local o; o = { m=m, f=f or {}, mem={}, get_address=function() return a or tostring(o) end, add_ref=function(s) return s end, write_float=function(s,k,x) s.mem[k]=x end,
  get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end, set_field=function(s,k,x) assert(s.f[k]~=nil, kind.." has no field "..k); s.f[k]=x end,
  call=function(s,k,...) k=k:match("^[%w_.]+"); local x=s.m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
-- the drill: 9 m long, along z
A, Z = P(0,1,0), P(0,1,9); S = obj("Em5801", {}, {}, 7)
SHELL = obj("Shell", { set_timeSpeedRate=function(x) SPEED=x end, get_GameObject=obj("GameObject", { get_Transform=obj("Transform", { getJointByName=function(n) return obj("Joint", { get_Position=function() return n=="Head" and A or Z end }) end }) }) }, { [b"cachedEm5801"]=S })
ACT = obj("WeaponEm5801_12_02", { setTerrainCollidersEnabled=function(x) SOLID=x end }, { cachedCannonShell=SHELL }, 9)
M = { bank=20, id=5000, f=0 }; POS, YAW, GROUND, LOCK, STICK, NODE = P(0,1,3), 0, true, nil, 0, "Attack"
LAYER = obj("Layer", { get_MotionBankID=function() return M.bank end, get_MotionID=function() return M.id end, get_Frame=function() return M.f end, changeMotion=function(k,i,f) M={ bank=k, id=i, f=f } end })
TRACK = obj("Track", {}, {}); for _,k in ipairs{"Attack","Command","Jump","Provoke","Gun","All"} do for _,e in ipairs{"Reserve","Start"} do TRACK.f[k..e..(k=="Attack" and "00" or "")]=false end end
VT = obj("Transform", { get_Position=function() return POS end, get_AxisZ=function() return P(math.sin(YAW),0,math.cos(YAW)) end })
V = obj("PlayerV", { get_shadow=S, get_position=function() return POS end, set_position=function(p) POS=p end, isGround=function() return GROUND end, get_lockOnTarget=function() return LOCK end, get_jumpCount=0, get_playerTrack=TRACK,
  get_cachedMotion=obj("Motion", { getLayer=function(i) assert(i==0); return LAYER end }), get_GameObject=obj("GameObject", { get_Transform=VT }), set_rotation=function(q) YAW=2*math.atan(q.y,q.w) end,
  setActionFullName=function(n) CALLED[#CALLED+1]=n; NODE=n; M={ bank=0, id=1100, f=0 }; START(V) end }, { [b"cachedMotionFSM2"]=obj("Fsm", { getCurrentNodeName=function() return NODE end }), [b"inputAngle"]=0 }, 1)
function START(who) local h=HOOK["app.fsm2.player.SequenceTrackMove:start"]; h[1]{0, obj("SequenceTrackMove", { setTargetAngle=function(x) TOLD=x end }, { [b"cachedPlayer"]=who })}; assert(h[2]("own")=="own") end
function enemy(x,y,z) LOCK=obj("Enemy", { get_isValid=true, get_position=function() return P(x,y,z) end }) end
WALL, ORDINARY, OFF = false, false, false
CS = obj("CollisionSystem", { castRay=function(a,e,x) if x=="TerrainCheckPlayerFallStop" then FAR=math.sqrt((e.x-a.x)^2+(e.z-a.z)^2); return WALL end; assert(x=="TerrainCheckPlayer"); return ORDINARY end })
MASK = 0x40
local KNOWN = { ["MaskBits.Terrain:TbIgnoreFallStop"]=0x40, ["Attribute:TaDisableStingerJump"]=0x100, ["Filter:TerrainCheckPlayerFallStop"]="TerrainCheckPlayerFallStop", ["Filter:TerrainCheckPlayer"]="TerrainCheckPlayer" }
function getV() return V end; log = { info=function(x) LOG[#LOG+1]=x end }; local store = {}; thread = { get_hook_storage=function() return store end }
sdk = { to_managed_object=function(x) return x end, to_int64=function(x) return x:get_address() end, create_managed_string=function(x) return x end, get_managed_singleton=function(t) assert(t=="app.Collision.CollisionSystem"); return CS end,
  create_instance=function(t) if BROKEN then return nil end
    if t=="via.physics.CastRayQuery" then return obj("Query", { clearOptions=0, enableAllHits=0, enableNearSort=0, setRay=0, set_FilterInfo=function(f) assert(f=="TerrainCheckPlayerFallStop"); return 0 end }) end
    if t=="via.physics.CastRayResult" then return obj("Result", { get_NumContactPoints=1 }) end
    assert(t=="app.Collision.CollisionSystem.HitResult"); local h; h=obj("HitResult", { setup=function(r,i) assert(i==0); h.f={ MaskBits=MASK, MaterialAttribute=OFF and 0x100 or 0 } end }, {}); return h end,
  find_type_definition=function(t) return { get_method=function(_,n) if t=="via.physics.System" then return { call=function(_,none,q,r) assert(none==nil and q and r) end } end return t..":"..n end, get_field=function(_,k) local x=KNOWN[t:gsub("app.Collision.CollisionSystem.","")..":"..k]; assert(x, t..k); return { get_data=function() return x end } end } end, hook=function(m,a,z) HOOK[m]={a,z} end }
local function add(n,f) local was=CB[n]; CB[n]=was and function() was(); f() end or f end
re = { on_application_entry=add, on_pre_application_entry=function(n,f) add("pre"..n,f) end }
PLAYING, DASH, LEFT = nil, nil, 0; shared = { edge={ playing=function() return PLAYING end, dash=function() return DASH end, leaves=function() LEFT=LEFT+1 end } }
WAY = 0.48
function frame() CB.preUpdateBehavior(); CB.UpdateBehavior(); if CB.UpdateMotionX then CB.UpdateMotionX() end; if #CALLED>0 and PLAYING then PLAYING, DASH = nil, nil end; CB.preUpdateMotion(); M.f=M.f+1
  if PLAYING then PLAYING.at=PLAYING.at+1; if PLAYING.at>10 then local x=POS.x+math.sin(YAW)*WAY; if DASH.drill then x=math.max(-0.2,math.min(0.2,x)) end; POS=P(x,POS.y,POS.z+math.cos(YAW)*WAY) end end end
function stinger(kind, n) CALLED, TOLD, SPEED, SOLID, LEFT, PLAYING, DASH = {}, nil, nil, true, 0, nil, nil; frame(); PLAYING, DASH = { id=37, at=0 }, { [kind]=true }; M={ bank=191, id=37, f=0 }; for i=1,n do if #CALLED>0 then return i end; frame() end end
function out() local h=HOOK["app.fsm2.enemy.em5801.weapon.WeaponEm5801_12_02:start"]; h[1]{0,ACT}; h[2](0) end
function over() local h=HOOK["app.fsm2.enemy.em5801.weapon.WeaponEm5801_12_02:end"]; h[1]{0,ACT}; for i=1,3 do NODE, M = "BaseMove.Move", { bank=0, id=1, f=0 }; frame() end end
function again(x, z) over(); out(); GROUND, POS, YAW, NODE = true, P(x,1.1,z), 0, "Attack"; frame() end
''')
for code in (drill, src): L.execute('(function() ' + code + '\nend)()')
ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values())[-4:])
JUMP = 'BaseMove.Jump.JumpFront.JumpFront'; near = lambda a, b, d=0.02: abs(a - b) < d
L.execute('again(0.2, 3)'); expect('he stands on it', ev('shared.drill.on()'), True)
L.execute('enemy(1, 0, 16); stinger("drill", 60)'); expect('target before him: to the end of it, then off', (list(ev('CALLED').values()), 8.4 < ev('POS.z') < 9.0), ([JUMP], True)); expect('along the drill, not to the target', (near(ev('YAW'), 0), near(ev('TOLD'), 0)), (True, True))
expect('from its middle', near(ev('POS.x'), 0), True); expect('floor and walls gone, her timer runs out', (ev('SOLID'), ev('shared.drill.on()')), (False, False)); L.execute('frame()'); expect('so fast', ev('SPEED'), 60.0)
L.execute('local h=HOOK["app.fsm2.enemy.em5801.weapon.WeaponEm5801_12_02:update"]; SOLID=true; h[1](); h[2](0)'); expect('she makes no walls again', ev('SOLID'), False)
expect('his own leap', (ev('M.bank'), ev('M.id')), (1, 2150)); flags = lambda: tuple(ev('TRACK.f.' + k) for k in ('AttackReserve00', 'AttackStart00', 'JumpReserve', 'JumpStart', 'AllStart'))
L.execute('M.f=20; TRACK.f.JumpStart=true; TRACK.f.AllStart=true; frame()'); expect('held at 20, whatever its own track says', (flags(), ev('shared.leap.held()')), ((False,) * 5, True))
L.execute('M.f=27; frame()'); expect('remembers from 27', flags(), (True, False, True, False, False)); L.execute('M.f=37; frame()'); expect('free from 37', (flags(), ev('shared.leap.held()')), ((False, True, False, True, True), False))
L.execute('NODE, M = "BaseMove.Fall", { bank=0, id=1010, f=0 }; frame()'); expect('over', ev('shared.leap.going()'), False); expect('the log says so', 'left after' in list(ev('LOG').values())[-1], True)
L.execute('again(0, 5); enemy(0.5, 0, -8); stinger("drill", 60)'); expect('target behind him: to the other end', (near(abs(ev('YAW')), math.pi), 0 < ev('POS.z') < 0.6), (True, True))
L.execute('again(0, 5); enemy(8, 0, 5)'); n = ev('stinger("drill", 60)'); expect('square to it: off its side as the dash begins', (near(ev('YAW'), math.pi / 2), near(ev('TOLD'), math.pi / 2), 10 <= n <= 13, near(ev('POS.z'), 5, 0.1)), (True, True, True, True))
L.execute('again(0, 5); LOCK=nil; V.f[b"inputAngle"]=math.pi/2; stinger("drill", 60)'); expect('no target: where the stick points', near(ev('YAW'), math.pi / 2), True)
L.execute('again(0, 3); enemy(0, 1, 8); stinger("drill", 12); PLAYING.met=true; for i=1,5 do frame() end'); expect('someone in his way: no leap', (len(ev('CALLED')), ev('shared.drill.on()')), (0, True)); L.execute('PLAYING, DASH = nil, nil; frame()')
L.execute('again(0, 3); stinger("drill", 5); GROUND=false; frame()'); expect('nothing under him: off at once, never through it', len(ev('CALLED')), 1)
L.execute('over(); GROUND, POS, YAW, LOCK = true, P(20,0,0), 0.5, nil; stinger("shadow", 25)'); expect('no ledge: nothing', len(ev('CALLED')), 0)
L.execute('WALL=true'); n = ev('stinger("shadow", 25)'); expect('a ledge: off it, on as he went', (n in (11, 12), near(ev('YAW'), 0.5), near(ev('TOLD'), 0.5), ev('LEFT'), near(ev('FAR'), 1.5)), (True, True, True, 1, True))
L.execute('over(); stinger("alone", 25)'); expect('also with full DT', len(ev('CALLED')), 1); L.execute('over(); ORDINARY=true; stinger("shadow", 25)'); expect('a real wall before it', len(ev('CALLED')), 0)
L.execute('over(); ORDINARY, OFF = false, true; stinger("shadow", 25)'); expect('switched off by Capcom', len(ev('CALLED')), 0); L.execute('over(); OFF=false; stinger("shadow", 9); PLAYING.met=true; for i=1,9 do frame() end'); expect('someone met: the stab', len(ev('CALLED')), 0)
L.execute('over(); PLAYING, DASH, MASK = nil, nil, 1; stinger("shadow", 25)'); expect('a wall of another kind', len(ev('CALLED')), 0)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
L.execute('over(); BROKEN = true; stinger("shadow", 25)'); expect('nothing to ask with: off it all the same, and said so', (len(ev('CALLED')), len([x for x in ev('LOG').values() if 'query error' in x])), (1, 1)); L.execute('LOG = {}')
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
