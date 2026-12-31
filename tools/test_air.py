"""Stand-in for src/air.lua : the glide without an end, a wall kick that costs no double jump.   usage: python3 tools/test_air.py src/air.lua"""
import sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, CB, POSES, I = {}, {}, {}, {}, true; Quaternion = { new=function(w,x,y,z) return { w=w, x=x, y=y, z=z } end }
function P(x,y,z) return { x=x, y=y, z=z } end
function obj(kind, m, f, a) return { m=m, f=f or {}, mem={}, get_address=function() return a or 1 end, get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind..": "..k); return x end, read_float=function(s,o) return s.mem[o] end, write_float=function(s,o,x) s.mem[o]=x end,
  read_qword=function(s,o) assert(o==0x60); return s.who end, call=function(s,k,...) local x=s.m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end } end
Vector3f={ new=P }; JOINT, G = P(-0.0417,-2.7522,-0.4252), { bank=0, id=1100, f=0 }      -- Griffon: his joint where V hangs, his motion
-- Griffon looks 90 degrees to the side; ROLL turns his foot about his root's long axis, as his bank does; V's root hangs on the joint, his hand is 2.4 m over it. WAVE: his hand is busy
ROLL, WAVE, YAW = 0.0, false, math.pi / 2; function side(x, y, z) return P(POS.x + x*math.cos(YAW) + z*math.sin(YAW), POS.y + y, POS.z - x*math.sin(YAW) + z*math.cos(YAW)) end
function toe() local x, y = -0.08 + (G.id==1110 and 0.05*math.sin(G.f/80) or 0), -0.36; return side(x*math.cos(ROLL) - y*math.sin(ROLL), x*math.sin(ROLL) + y*math.cos(ROLL), -0.36) end
function hand() if WAVE then return side(1, -3, 0) end; return side(JOINT.x, JOINT.y + 2.37, JOINT.z + 0.015) end
function gap() local t, h = toe(), hand(); local d = P(h.x-t.x, h.y-t.y, h.z-t.z); local x, z = d.x*math.cos(YAW) - d.z*math.sin(YAW), d.x*math.sin(YAW) + d.z*math.cos(YAW); return math.sqrt((x-0.04)^2 + (d.y+0.02)^2 + (z+0.05)^2) end
GRIFFON = obj("Em5800", { get_GameObject=obj("GameObject", { get_Transform=obj("Transform", { get_AxisX=function() return P(math.cos(YAW), 0, -math.sin(YAW)) end, get_AxisY=function() return P(0, 1, 0) end, get_AxisZ=function() return P(math.sin(YAW), 0, math.cos(YAW)) end,
  getJointByName=function(n) if n=="R_Toe" then return obj("Joint", { get_Position=toe }) end; assert(n=="Null_Offset"); return obj("Joint", { get_LocalPosition=function() return JOINT end, set_LocalPosition=function(p) JOINT=p end }) end }) }),
  get_cachedMotion=obj("Motion", { getLayer=obj("Layer", { get_MotionBankID=function() return G.bank end, get_MotionID=function() return G.id end, get_Frame=function() return G.f end }) }) }, { ["<cachedBankJointOw>k__BackingField"]=obj("Bank", {}, { overwriteAngle=P(0, 0, 0.2) }) })
M, POS, NODE, JUMPS, LONG = { bank=0, id=1311, f=0 }, P(0,50,0), "Glide.Start", 1, { [1311]=127, [1330]=150, [1333]=151 }
LAYER = obj("Layer", { get_MotionBankID=function() return M.bank end, get_MotionID=function() return M.id end, get_Frame=function() return M.f end, set_Frame=function(f) M.f=f end, get_EndFrame=function() return LONG[M.id] or 0 end, changeMotion=function(b,i,f) M={ bank=b, id=i, f=f }; SWAPS=(SWAPS or 0)+1 end })
V = obj("PlayerV", { get_GameObject=obj("GameObject", { get_Transform=obj("Transform", { getJointByName=function(n) assert(n=="L_Hand"); return obj("Joint", { get_Position=hand }) end }) }), get_deltaSec=1/60, get_griffon=GRIFFON, get_position=function() return POS end, get_cachedMotion=obj("Motion", { getLayer=LAYER }), get_jumpCount=function() return JUMPS end, set_jumpCount=function(n) JUMPS=n end }, { ["<cachedMotionFSM2>k__BackingField"]=obj("Fsm", { getCurrentNodeName=function() return NODE end }) }, 7)
shared = { on=function(k) return not (OFF and OFF[k]) end }; function getV() return V end; log = { info=function(x) LOG[#LOG+1]=x end }; sdk = { to_managed_object=function(x) return x end, to_int64=function(x) return x:get_address() end, find_type_definition=function(t) return { get_method=function(_,n) return t..":"..n end } end, hook=function(m,a,z) HOOK[m]={a,z} end }
re = { on_pre_application_entry=function(n,f) CB[n]=f end, on_application_entry=function(n,f) CB["post"..n]=f end }
-- the game's: the place on the curve by the timer; over at 120 (GlideAction.update)
function curve(t) return P(0, -1.4583*(1-(1-math.min(t,120)/120)^1.55), 10*t/120) end
A = obj("GlideAction", {}, {}); DOWN={}; function take(who) A.who=who; DOWN={}; G={ bank=0, id=1100, f=0 }; JOINT=P(-0.0417,-2.7522,-0.4252); A.mem={ [0xA0]=0.0, [0xB0]=0.0, [0xB4]=0.0, [0xB8]=0.0 }; ENDED=false; M={ bank=0, id=1311, f=0 }; NODE="Glide.Start" end
function frame() HOOK["app.fsm2.player.pl0200.GlideAction:update"][1]{0,A}; local t=A.mem[0xA0]; if t>=120 then ENDED=true end
  local n=t+1; local c=curve(n); local dy, dz=c.y-A.mem[0xB4], c.z-A.mem[0xB8]; A.mem[0xA0], A.mem[0xB4], A.mem[0xB8]=n, c.y, c.z; POS=P(0, POS.y+dy, POS.z+dz); STEPY, STEPZ=dy, dz
  CB.UpdateMotion(); if I then POSES[#POSES+1]=M.f end; G.f=G.f+1; if G.id==1100 and G.f>=127 then G={ bank=0, id=1110, f=0 } end; if G.id==1110 then JOINT=P(0,0,0) else JOINT=P(-0.0417,-2.7522,-0.4252) end; CB.postUpdateMotion(); CB.postLateUpdateBehavior(); GAPS=GAPS or {}; GAPS[#GAPS+1]=gap(); HUNG=math.max(HUNG or -99, JOINT.y); DOWN[#DOWN+1]=POS.y; M.f=M.f+1; assert(LONG[M.id], "a motion that isn't there"); LOW=math.max(LOW or -999, M.f-LONG[M.id]) end
''')
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
L.execute('take(7); steps={}; for i=1,900 do frame(); steps[i]={STEPY,STEPZ} end'); s = [(x[1], x[2]) for x in ev('steps').values()]
expect('fifteen seconds: still gliding, down all the way', (ev('ENDED'), max(y for y, _ in s) < 0), (False, True)); expect('no jolt', max(abs(a[0] - b[0]) + abs(a[1] - b[1]) for a, b in zip(s[1:], s[2:])) < 0.003, True)
p = list(ev('POSES').values()); expect('the same motion all the way, to and fro at its end', (ev('SWAPS'), min(p[130:]) > 103.9, max(p[130:]) < 120.1, max(p[600:]) - min(p[600:]) > 15), (None, True, True, True)); expect('without a jerk', max(abs(a - 2 * b + c) for a, b, c in zip(p, p[1:], p[2:])) < 0.15, True)
expect('V stays under Griffon in his loop', (ev('G.id'), abs(ev('HUNG') + 2.75) < 0.1), (1110, True))
g = list(ev('GAPS').values()); expect('his hand stays on the foot through all of Griffon\'s loop', max(g[60:]) < 0.01, True); d = [0.0] + [50 - y for y in ev('DOWN').values()]; two = [d[i + 120] - d[i] for i in (0, 120, 240, 360)]
expect('every two seconds twice as far down', [abs(b / a - 2) < 0.45 for a, b in zip(two, two[1:])] + [abs(two[0] - 1.46) < 0.4], [True] * 4); print('     metres in each two seconds', [round(x, 2) for x in two])
expect('no faster than a fall', max(-y for y, _ in s) < 0.21, True)
expect('never over', (ev('M.id'), ev('LOW') < 0), (1311, True)); L.execute('NODE="BaseMove.Fall"; CB.UpdateMotion()')
def turned(on):
    L.execute('take(7); GAPS={}; for i=1,300 do ROLL = (i > 100 and i < 220) and math.rad(15) * math.min(1, (i-100)/20, (220-i)/20) or 0.0; frame() end'); return max(list(ev('GAPS').values())[100:])
g = turned(True); print('     steering, 15 degrees of roll: hand off the foot by at most', round(g, 3)); expect('steering: the hand stays on the foot', g < 0.06, True)
L.execute('take(7); GAPS={}; for i=1,60 do frame() end; J0=JOINT.y; WAVE=true; for i=1,60 do frame() end; J1=JOINT.y; WAVE=false'); expect('his hand busy with something else: he isn\'t dragged after it', abs(ev('J1') - ev('J0')) < 0.02, True); L.execute('ROLL=0.0; NODE="BaseMove.Fall"; CB.UpdateMotion()')
L.execute('take(7); for i=1,60 do frame() end; M={ bank=0, id=1337, f=0 }; frame()'); expect('a swing asked for that isn\'t there: the same', (ev('M.id'), ev('M.f')), (1311, 113))
L.execute('LONG[1337]=151; M={ bank=0, id=1337, f=0 }; frame()'); expect('there after all: left alone', ev('M.id'), 1337); L.execute('NODE="BaseMove.Fall"; CB.UpdateMotion(); take(8); for i=1,118 do HOOK["app.fsm2.player.pl0200.GlideAction:update"][1]{0,A}; A.mem[0xA0]=A.mem[0xA0]+1 end'); expect('somebody else\'s glide: untouched', ev('A.mem[0xA0]'), 118)
L.execute('''function jump(how) if how=="wall" then HOOK["app.Player:wallJump"][1]{0,V}; JUMPS=JUMPS+1; HOOK["app.Player:wallJump"][2](0) end; if JUMPS<=1 then JUMPS=JUMPS+1 end; HOOK["app.Player:checkJumpCancel"][2](1) end''')
L.execute('JUMPS=1; jump("wall")'); expect('a wall kick after a jump: the double jump is left', ev('JUMPS'), 1); L.execute('jump("double")'); expect('and counts', ev('JUMPS'), 2); L.execute('JUMPS=0; jump("wall")'); expect('after a fall', ev('JUMPS'), 0)
L.execute('OFF={ familiars=true }; NODE="BaseMove.Fall"; CB.UpdateMotion(); take(7); for i=1,121 do frame() end'); expect('switched off: the glide ends as the game\'s', ev('ENDED'), True); L.execute('JUMPS=1; jump("wall")'); expect('   and a wall kick counts', ev('JUMPS'), 2)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
