"""Stand-in for src/ride_camera.lua : the camera on the ridden Behemoth.   usage: python3 tools/test_ride_camera.py src/ride_camera.lua"""
import sys, math
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, STORE, state, shared = {}, {}, {}, {}, {}; function save() end
function obj(m, f) local o; o={ add_ref=function(s) return s end, get_field=function(_,k) assert(f[k]~=nil,k); return f[k] end, set_field=function(_,k,x) assert(f[k]~=nil,k); f[k]=x end, call=function(_,k) local x=m[k]; assert(x~=nil,k); if type(x)=="function" then return x() end; return x end }; return o end
MEM = { [0x29C]=0 }; PITCH = 0; CAM = obj({ get_deltaSec=1/60 }, {}); CAM.write_dword=function(_,o,x) MEM[o]=x end; CAM.read_float=function(_,o) return MEM[o] end; CAM.write_float=function(_,o,x) MEM[o]=x end
P, YAW = { x=0,y=0,z=0 }, 0; BEAST = obj({ get_position=function() return P end, get_rotation=function() return { x=0,y=math.sin(YAW/2),z=0,w=math.cos(YAW/2) } end }, {})
WALL, ROOF = -999, 999; shared.hits=function(ax,ay,az,cx,cy,cz) for i=0,60 do local k=i/60; if az+(cz-az)*k < WALL or ay+(cy-ay)*k > ROOF then return true end end; return false end
sdk = { find_type_definition=function(t) assert(t=="app.PlayerCameraController"); return { get_method=function(_,n) assert(n=="updateDefaultCamera" or n=="updatePlayerPosition" or n=="checkSpecialBehindCamera"); return n end } end, hook=function(m,a,z) if m=="checkSpecialBehindCamera" then CHECK={ a, z } elseif m=="updatePlayerPosition" then PLACE={ a, z } else HOOK={ a, z } end end, get_primary_camera=function() return obj({ get_FOV=FOV, get_GameObject=obj({ get_Transform=obj({ get_Position=function() return EYE end },{}) },{}) },{}) end, to_managed_object=function(x) return x end }
thread = { get_hook_storage=function() return STORE end }; log = { info=function(x) LOG[#LOG+1]=x end }; re = { on_script_reset=function(f) RESET=f end, on_application_entry=function(n,f) LATE=f end }; FOV=50; EYE={ x=0,y=0,z=0 }; imgui = { text=function() end, slider_float=function(_,x) return false,x end, button=function() return false end }
function frame()          -- the game's: 7 m behind, 2 m over V, level (or as the player has turned it)
  MEM[0xAF0]=1; CHECK[1]{ 0, CAM }; CHECK[2](0); KIND=MEM[0xAF0]
  local g = { P.x, P.y+2.9+7*math.tan(math.rad(PITCH)), P.z-6, P.x, P.y+2.9, P.z+1 }; for i=0,2 do MEM[0x790+4*i], MEM[0x6C0+4*i] = g[i+1], g[i+4] end
  HOOK[1]{ 0, CAM }; X = { MEM[0x790], MEM[0x794], MEM[0x798], MEM[0x6C0], MEM[0x6C4], MEM[0x6C8] }; assert(HOOK[2](5)==5); for i=0,2 do assert(MEM[0x790+4*i]==g[i+1] and MEM[0x6C0+4*i]==g[i+4]) end end
function frames(n) for i=1,n do frame() end end
''')
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values()))
at = lambda: [round(x, 2) for x in ev('X').values()]
L.execute('frame()'); expect('no ride: the game\'s', at(), [0, 2.9, -6, 0, 2.9, 1])
L.execute('shared.ridden={ k={}, e=BEAST, act="idle" }; frame()'); expect('it begins where the game has it', abs(at()[2] + 6) < 0.1, True); L.execute('frames(60)')
c, s = math.cos(math.radians(14)), math.sin(math.radians(14)); expect('then from above, 14 m away (K)', at(), [0, round(2.3 + 14 * s, 2), round(1 - 14 * c, 2), 0, 2.3, 1])
expect('it never turns behind him by itself: the kind the state asks for is taken back', ev('KIND'), 0)
def tilt(): a = ev('X'); return round(math.degrees(math.atan2(a[2] - a[5], a[6] - a[3])), 1)
L.execute('PITCH=12; frame()'); expect('the game tilts it by itself (a slope, whom V is locked on to): K\'s angle stays', tilt(), 14.0); L.execute('MEM[0x29C]=0.3; for i=1,20 do PITCH=PITCH+1; frame() end; MEM[0x29C]=0; frames(5)'); expect('the player does, by 20 degrees: at once, and it stays', tilt(), 34.0)
L.execute('MEM[0x29C]=-0.3; for i=1,70 do PITCH=PITCH-1; frame() end'); expect('down to the ground, no further', tilt(), -5.0); L.execute('for i=1,19 do PITCH=PITCH+1; frame() end; MEM[0x29C]=0; PITCH=0; frames(30)'); expect('and up again without a dead way', tilt(), 14.0)
L.execute('WALL=-3; frames(30)'); expect('a wall behind: closer, on the same slope', (-3.0 < at()[2] < -2.4, at()[1] > 3.0), (True, True)); L.execute('WALL=-999; frames(200)'); expect('and back', round(at()[2], 1), round(1 - 14 * c, 1))
L.execute('ROOF=2.2; frames(40)'); expect('a low roof: under it', (at()[1] < 2.2, at()[4] < 2.2), (True, True)); L.execute('ROOF=999; frames(200)')
L.execute('shared.ridden.air={}; P={ x=0,y=6,z=0 }; frames(60)'); expect('the pounce: half of its height', at()[4], 5.3); L.execute('shared.ridden.air=nil; P={ x=0,y=0,z=0 }; shared.ridden.act="rampage"; frames(200)'); expect('the rampage: further back', at()[2], round(1 - 17.5 * c, 2))
L.execute('shared.ridden.act="idle"; shared.ridden.ending="x"; frames(5); shared.ridden=nil; frames(60)'); expect('its end: the game\'s place, and its special cameras', (at(), ev('KIND')), ([0, 2.9, -6, 0, 2.9, 1], 1))
L.execute('shared.ridden={ k={ state="x", sits=1.5, ahead=0.0, away=11, down=22 }, e=BEAST, act="idle" }; frames(400)'); expect('the Queen: her own distance, steeper down (K)', at()[:3], [0, round(2.9 + 11 * math.sin(math.radians(22)), 2), round(-11 * math.cos(math.radians(22)), 2)]); expect('errors', list(ev('LOG').values()), [])
L.execute('shared.ridden=nil; frames(200); WALL=-999; frame(); G=X; shared.ridden={ e=BEAST, k={ state="x", free=1.35, lift=0.55 }, act="idle" }; frames(80)'); a, g = at(), [round(x, 2) for x in ev('G').values()]
expect('one V is in: the game\'s own free camera, only further off and higher', (round(a[4] - g[4], 2), round((a[2] - a[5]) / (g[2] - g[5]), 2)), (0.55, 1.35))
L.execute('WALL=X[3]+2; frame()'); expect('a wall behind: nearer', at()[2] > ev('WALL') - 0.01, True); L.execute('WALL=-999; shared.ridden=nil; frames(80)'); expect('over: the game\'s', at() == [round(x, 2) for x in ev('G').values()], True)
# V into a demon: what the camera takes for his place
L.execute('''function place(x,z) MEM[0x720],MEM[0x724],MEM[0x728]=x,1.6,z; PLACE[1]{ 0, CAM }; assert(PLACE[2](7)==7); return MEM[0x720], MEM[0x724], MEM[0x728] end''')
expect('nobody goes into anybody: V\'s own', tuple(ev('{ place(3,4) }').values()), (3, 1.6, 4)); L.execute('shared.sight={}'); expect('it begins where he is', (tuple(ev('{ place(3,4) }').values()), ev('shared.sight.x'), ev('shared.sight.vz')), ((3, 1.6, 4), 3, 0))
L.execute('shared.sight.z=5; shared.sight.w=1'); expect('then where it is told, at his height', tuple(ev('{ place(0,0) }').values()), (3, 1.6, 5)); L.execute('shared.sight.w=0.5'); expect('and over to his own again', tuple(ev('{ place(0,0) }').values()), (1.5, 1.6, 2.5))
L.execute('shared.sight=nil'); expect('over', tuple(ev('{ place(0,0) }').values()), (0, 1.6, 0)); print('all right')
