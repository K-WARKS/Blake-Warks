"""Stand-in for src/ride_camera.lua : the camera on the ridden Behemoth.   usage: python3 tools/test_ride_camera.py src/ride_camera.lua"""
import sys, math
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, STORE, state, shared = {}, {}, {}, {}, {}; function save() end
function obj(m, f) local o; o={ add_ref=function(s) return s end, get_field=function(_,k) assert(f[k]~=nil,k); return f[k] end, set_field=function(_,k,x) assert(f[k]~=nil,k); f[k]=x end, call=function(_,k) local x=m[k]; assert(x~=nil,k); if type(x)=="function" then return x() end; return x end }; return o end
NUM = { InitialDamping=0.05, AccelerationDamping=0.05, MaxDamping=0.05, FinishLengthRate=0.5 }; MEM = {}
ASKED = ""; CAM = obj({ get_deltaSec=1/60, RequestSpecialBehindCamera=function() ASKED=ASKED.."+" end, finishSpecialBehindCamera=function(x) ASKED=ASKED.."-" end }, { SettingData=obj({}, { NormalBehindCameraParameter=obj({}, NUM) }) }); CAM.read_float=function(_,o) return MEM[o] end; CAM.write_float=function(_,o,x) MEM[o]=x end
P, YAW = { x=0,y=0,z=0 }, 0; BEAST = obj({ get_position=function() return P end, get_rotation=function() return { x=0,y=math.sin(YAW/2),z=0,w=math.cos(YAW/2) } end }, {})
WALL, ROOF = -999, 999; shared.hits=function(ax,ay,az,cx,cy,cz) for i=0,60 do local k=i/60; if az+(cz-az)*k < WALL or ay+(cy-ay)*k > ROOF then return true end end; return false end
sdk = { find_type_definition=function(t) assert(t=="app.PlayerCameraController"); return { get_method=function(_,n) assert(n=="updateDefaultCamera" or n=="updatePlayerPosition"); return n end } end, hook=function(m,a,z) if m=="updatePlayerPosition" then PLACE={ a, z } else HOOK={ a, z } end end, get_primary_camera=function() return obj({ get_FOV=FOV, get_GameObject=obj({ get_Transform=obj({ get_Position=function() return EYE end },{}) },{}) },{}) end, to_managed_object=function(x) return x end }
thread = { get_hook_storage=function() return STORE end }; log = { info=function(x) LOG[#LOG+1]=x end }; re = { on_script_reset=function(f) RESET=f end, on_application_entry=function(n,f) LATE=f end }; FOV=50; EYE={ x=0,y=0,z=0 }; imgui = { text=function() end, slider_float=function(_,x) return false,x end, button=function() return false end }
function frame()          -- the game's: 7 m behind, 2 m over V, level
  local g = { P.x, P.y+2.9, P.z-6, P.x, P.y+2.9, P.z+1 }; for i=0,2 do MEM[0x790+4*i], MEM[0x6C0+4*i] = g[i+1], g[i+4] end
  HOOK[1]{ 0, CAM }; X = { MEM[0x790], MEM[0x794], MEM[0x798], MEM[0x6C0], MEM[0x6C4], MEM[0x6C8] }; assert(HOOK[2](5)==5); for i=0,2 do assert(MEM[0x790+4*i]==g[i+1] and MEM[0x6C0+4*i]==g[i+4]) end end
function frames(n) for i=1,n do frame() end end
''')
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values()))
at = lambda: [round(x, 2) for x in ev('X').values()]
L.execute('frame()'); expect('no ride: the game\'s', at(), [0, 2.9, -6, 0, 2.9, 1])
L.execute('shared.ridden={ k={}, e=BEAST, act="idle" }; frame()'); expect('it begins where the game has it', abs(at()[2] + 6) < 0.1, True); L.execute('frames(60)')
c, s = math.cos(math.radians(14)), math.sin(math.radians(14)); expect('then from above, 14 m away (K)', at(), [0, round(2.3 + 14 * s, 2), round(1 - 14 * c, 2), 0, 2.3, 1])
expect('slower behind it, and it does not give up in narrow places', (round(ev('NUM.MaxDamping'), 3), ev('NUM.FinishLengthRate'), ev('NUM.AccelerationDamping')), (0.025, 0.0, 0.05))
L.execute('WALL=-3; frames(30)'); expect('a wall behind: closer, on the same slope', (-3.0 < at()[2] < -2.4, at()[1] > 3.0), (True, True)); L.execute('WALL=-999; frames(200)'); expect('and back', round(at()[2], 1), round(1 - 14 * c, 1))
L.execute('ROOF=2.2; frames(40)'); expect('a low roof: under it', (at()[1] < 2.2, at()[4] < 2.2), (True, True)); L.execute('ROOF=999; frames(200)')
L.execute('shared.ridden.air={}; P={ x=0,y=6,z=0 }; frames(60)'); expect('the pounce: half of its height', at()[4], 5.3); L.execute('shared.ridden.air=nil; P={ x=0,y=0,z=0 }; shared.ridden.act="rampage"; frames(200)'); expect('the rampage: further back', at()[2], round(1 - 17.5 * c, 2))
L.execute('shared.ridden.act="idle"; shared.ridden.ending="x"; frames(5)'); expect('its end: the game\'s numbers are back', (ev('NUM.MaxDamping'), ev('NUM.FinishLengthRate')), (0.05, 0.5)); L.execute('shared.ridden=nil; frames(60)'); expect('and the game\'s place', at(), [0, 2.9, -6, 0, 2.9, 1])
L.execute('shared.ridden={ k={}, e=BEAST, act="idle" }; frames(9); RESET()'); expect('Reset Scripts puts the numbers back', ev('NUM.MaxDamping'), 0.05); expect('the Behemoth\'s state asks for the camera behind him itself: we don\'t', ev('ASKED'), ''); L.execute('shared.ridden={ k={ state="x", sits=1.5, ahead=-0.5 }, e=BEAST, act="idle" }; frames(9); shared.ridden=nil; frames(60)'); expect('for the others we do, once, and end it', ev('ASKED'), '+-'); L.execute('shared.ridden={ k={ state="x", sits=1.5, ahead=0.0, away=11, down=22 }, e=BEAST, act="idle" }; frames(400)'); expect('the Queen: her own distance, steeper down (K)', at()[:3], [0, round(2.9 + 11 * math.sin(math.radians(22)), 2), round(-11 * math.cos(math.radians(22)), 2)]); expect('errors', list(ev('LOG').values()), [])
L.execute('shared.ridden=nil; frames(200); ASKED=nil; local c=CAM.call; CAM.call=function(s,k,...) if k:find("SpecialBehind") then ASKED=k end; return c(s,k,...) end; WALL=-999; frame(); G=X; shared.ridden={ e=BEAST, k={ state="x", free=1.35, lift=0.55 }, act="idle" }; frames(80)'); a, g = at(), [round(x, 2) for x in ev('G').values()]
expect('one V is in: the game\'s own free camera, only further off and higher, and not asked to stay behind him', (round(a[4] - g[4], 2), round((a[2] - a[5]) / (g[2] - g[5]), 2), ev('ASKED'), ev('NUM.InitialDamping')), (0.55, 1.35, None, 0.05))
L.execute('WALL=X[3]+2; frame()'); expect('a wall behind: nearer', at()[2] > ev('WALL') - 0.01, True); L.execute('WALL=-999; shared.ridden=nil; frames(80)'); expect('over: the game\'s', at() == [round(x, 2) for x in ev('G').values()], True)
# V into a demon: what the camera takes for his place
L.execute('''function place(x,z) MEM[0x720],MEM[0x724],MEM[0x728]=x,1.6,z; PLACE[1]{ 0, CAM }; assert(PLACE[2](7)==7); LATE(); return MEM[0x720], MEM[0x724], MEM[0x728] end''')
expect('nobody goes into anybody: V\'s own', tuple(ev('{ place(3,4) }').values()), (3, 1.6, 4)); L.execute('shared.sight={}'); expect('it begins where he is', (tuple(ev('{ place(3,4) }').values()), ev('shared.sight.x'), ev('shared.sight.vz')), ((3, 1.6, 4), 3, 0))
L.execute('shared.sight.z=5; shared.sight.w=1'); expect('then where it is told, at his height', tuple(ev('{ place(0,0) }').values()), (3, 1.6, 5)); L.execute('shared.sight.w=0.5'); expect('and over to his own again', tuple(ev('{ place(0,0) }').values()), (1.5, 1.6, 2.5))
L.execute('N=#LOG; EYE={ x=1,y=0,z=0 }; place(0,0); A=LOG[#LOG]; place(0,0)'); expect('a leap of the picture is in the log', (ev('#LOG-N'), '1.00 m' in ev('A')), (1, True)); L.execute('A={ x=0,z=0 }; B={ x=0,z=1 }; local J=function(q) return obj({ get_Position=function() return q end },{}) end; shared.sight.pair={ root=J(A), base=J(B) }; place(0,0); N=#LOG; A.z=0.05; place(0,0); C=#LOG-N; B.x=1.8; place(0,0)'); expect('one of the two leaps: in the log, a step is not', (ev('C'), ev('#LOG-N'), 'the demon goes 1.80 m' in ev('LOG[#LOG]')), (0, 1, True))
L.execute('shared.sight=nil'); expect('over', tuple(ev('{ place(0,0) }').values()), (0, 1.6, 0)); print('all right')
