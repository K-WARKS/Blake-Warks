"""Stand-in for src/ride.lua : V rides the Behemoth.   usage: python3 tools/test_ride.py src/ride.lua"""
import sys, math
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, CB, STORE = {}, {}, {}, {}; state, shared = {}, { refuse=function() REFUSED=(REFUSED or 0)+1 end }; function save() end
function P(x,y,z) return { x=x, y=y, z=z } end; Vector3f={ new=P }; Quaternion={ new=function(w,x,y,z) return { w=w, x=x, y=y, z=z } end }
function obj(kind, m, f, a) local o; o={ add_ref=function(s) return s end, get_address=function() return a or 1 end, get_type_definition=function() return { get_full_name=function() return kind end } end,
  get_field=function(s,k) local x=f and f[k]; assert(x~=nil, kind..": "..k); return x end, set_field=function(s,k,x) assert(f[k]~=nil,k); f[k]=x end,
  call=function(s,k,...) k=k:match("^[%w_]+"); local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
LEN={ [4000]={ [0]=120, [1000]=120, [10]=98, [20]=139, [30]=139, [40]=192, [1010]=98, [1020]=139, [1030]=139, [1040]=121 }, [1]={ [50]=69, [51]=70, [52]=99 }, [20]={ [10]=210, [20]=168, [21]=168, [30]=242, [40]=118, [41]=25, [42]=195, [50]=590, [103]=100, [110]=99, [111]=80, [113]=117, [114]=130, [115]=239 } }
function lay(M) return obj("Layer", { get_MotionBankID=function() return M.b end, get_MotionID=function() return M.i end, get_Frame=function() return M.f end, get_EndFrame=function() return LEN[M.b][M.i] end, set_Frame=function(f) M.f=f end, set_Speed=function(x) M.s=x end,
  changeMotion=function(b,i,f) assert(LEN[b] and LEN[b][i], b.."/"..i); M.b, M.i, M.f, M.s = b, i, f, 1; M.n=(M.n or 0)+1 end }) end
VM, EM = { b=4000, i=1000, f=119, s=1 }, { b=4000, i=0, f=119, s=1 }; VP, EP, VQ, EQ = P(0,1,1), P(0,0,0), { w=1,x=0,y=0,z=0 }, { w=1,x=0,y=0,z=0 }
DS = 1/60; KNOWN = { ["app.Collision.CollisionSystem.Filter"]={ TerrainCheckEnemyLarge=true, TerrainCheckPlayer=true }, ["app.character.Character"]=true, ["app.fsm2.SetBool"]=true, ["app.fsm2.player.ButtonCheckCondition"]=true, ["app.HitController"]=true, ["app.PlayerV"]=true, ["app.player.pl0200.Pl0200CheckmateParameter"]=true }
NODE, DT, ARMOR, FLOOR, CLIFF, CLOCK, VAR = "x", 3000.0, 0, 0, 999, 0, true
JAWT = obj("Joint", { get_Position=function() return P(EP.x,EP.y+1.3,EP.z) end, get_Rotation=function() return EQ end }); ROOT = obj("Joint", { get_LocalPosition=P(0,0,0), get_LocalRotation={ w=1,x=0,y=0,z=0 } })
LEAVES={}; function hc(a) return obj("HitController", { isIgnoreHitObject=function(go,k) return (LEAVES[a..go.who] or 0) & k ~= 0 end, addIgnoreHitObject=function(go,k) LEAVES[a..go.who]=k end, removeIgnoreHitObject=function(go) LEAVES[a..go.who]=nil end, get_hitPoint=1.0, isStateDying=false }, {}, a=="beast" and 70 or 80) end
TS = { read_qword=function(_,o) return TSV end, write_qword=function(_,o,x) assert(o==0x10); TSV=x end }; TSV=0; PS = { read_qword=function(_,o) return PSV end, write_qword=function(_,o,x) assert(o==0x10); PSV=x end }; PSV=0
EHC = hc("beast")
E = obj("app.Em0400", { get_cachedMotion=obj("Motion", { getLayer=lay(EM) }), get_position=function() return EP end, set_position=function(p) EP=p end, get_rotation=function() return EQ end, set_rotation=function(q) EQ=q end, get_cachedHitController=EHC, set_speedY=0,
  get_GameObject=obj("GO", { get_Transform=obj("T", { getJointByName=JAWT }) }), setAllBreakCore=function() ARMOR=1 end, setAllBreakPartsControlOnly=0 }, setmetatable({}, { __index=function(_,k) return k=="<tempStatus>k__BackingField" and TS or ARMOR end }), 60)
PADF = { ["<buttonOnFlags>k__BackingField"]=0, ["<axisMagnitudeL>k__BackingField"]=0, ["<axisRaw_L>k__BackingField"]=P(0,0,0) }; PAD = obj("PadInput", { isFrontInput=function() return FRONT==true end }, PADF)
VHC = hc("V"); E.m_go=nil
FAM={}; for i,n in ipairs({ "shadow", "griffon", "nightmare" }) do local h=obj("HC",{},{},90+i); FAM[n]=obj(n,{ get_cachedHitController=h },{}); FAM[n].hc=h end
V = obj("PlayerV", { get_cachedMotion=obj("Motion", { getLayer=lay(VM) }), get_position=function() return VP end, set_position=function(p) VP=p end, get_rotation=function() return VQ end, set_rotation=function(q) VQ=q end, get_deltaSec=function() return DS end, get_catchTarget=function() return E end, get_padInput=PAD, get_devilTriggerGauge=function() return DT end,
  addDevilTriggerGauge=function(x) DT=math.max(0,DT+x) end, get_shadow=FAM.shadow, get_griffon=FAM.griffon, get_nightmare=FAM.nightmare, get_cachedHitController=VHC, get_GameObject=obj("GO", { get_Transform=obj("T", { getJointByName=function(n) assert(n=="root"); return ROOT end }) }) }, { ["<cachedMotionFSM2>k__BackingField"]=obj("Fsm", { getCurrentNodeName=function() return NODE end }), ["<playerStatusTmp>k__BackingField"]=PS }, 50)
E:call("get_GameObject").who="beast"; V:call("get_GameObject").who="V"; function getV() return V end
CAST = obj("CS", { castRay=function(a,c) local n=20; for k=0,n do local y=a.y+(c.y-a.y)*k/n; local z=a.z+(c.z-a.z)*k/n; if y<FLOOR or z>CLIFF then return true end end return false end })
EMAN = obj("EM", { getAliveEnemyList=obj("List", { get_Count=1, get_Item=E }) })
sdk = { get_managed_singleton=function(n) return assert(({ ["app.Collision.CollisionSystem"]=CAST, ["app.EnemyManager"]=EMAN })[n], n) end, find_type_definition=function(t) assert(KNOWN[t], t); return { get_method=function(_,n) return t..":"..n end, get_field=function(_,n) assert(KNOWN[t][n], n); return { get_data=function() return {} end } end } end, hook=function(m,a,z) HOOK[m]={ a, z } end,
  to_int64=function(x) return type(x)=="number" and x or x:get_address() end, to_managed_object=function(x) return x end, to_ptr=function(x) return x end, PreHookResult={ SKIP_ORIGINAL="skip" },
  get_primary_camera=function() return obj("Cam", { get_GameObject=obj("GO", { get_Transform=obj("T", { get_AxisZ=P(0,0,-1), get_Position=P(0,2,-4) }) }) }) end }
thread = { get_hook_storage=function() return STORE end }; log = { info=function(x) LOG[#LOG+1]=x end }
re = { on_pre_application_entry=function(n,f) CB["pre"..n]=CB["pre"..n] or {}; table.insert(CB["pre"..n], f) end, on_application_entry=function(n,f) CB[n]=CB[n] or {}; table.insert(CB[n], f) end }
function run(n) for _, f in ipairs(CB[n] or {}) do f() end end
function caught(id) if HOOK["app.character.Character:setCaughtTargetMotion"][1]{ 0, V, 4000, id } ~= "skip" then EM.b, EM.i, EM.f, EM.s = 4000, id, 0, 1 end end
SB = obj("SetBool", { set_timer=function(x) CLOCK=x end }, { SetTimer=300.0, Status=false })
LOOPN = "Checkmate.FinishDedicated.Em0400.Normal.Loop"
-- the way of a motion's root, per frame, ahead
WAY = { [1]={ [50]=1.41/69, [51]=3.93/70 }, [20]={ [110]=4.6/99, [111]=7.3/80, [30]=-8.67/242 } }
function goal(n) NODE=n; if n==LOOPN..".Normal" then VM.b, VM.i, VM.f = 4000, 1010, 0; caught(10) elseif n:find("Attack") then VM.b, VM.i, VM.f = 4000, 1020, 0; caught(20) elseif n:find("Finish") then VM.b, VM.i, VM.f = 4000, 1040, 0; caught(40) end end
function frame()
  run("preUpdateBehavior")
  if NODE:sub(1,#LOOPN)==LOOPN then
    HOOK["app.fsm2.SetBool:update"][1]{ 0, SB }; CLOCK=CLOCK+1; if CLOCK>=300 then VAR=false end
    local st = JUMP and 1 or 0; HOOK["app.fsm2.player.ButtonCheckCondition:evaluate"][1]{ 0, obj("Cond", {}, { GameAction=2, Type=3 }) }; st = HOOK["app.fsm2.player.ButtonCheckCondition:evaluate"][2](st)
    if st==1 then goal("Checkmate.FinishDedicated.Em0400.Normal.Finish.Jump") elseif NODE==LOOPN..".Normal" and not VAR then goal("Checkmate.FinishDedicated.Em0400.Normal.Finish.Normal")
    elseif NODE==LOOPN..".Normal" and SWING then goal(LOOPN..".LeftAttack") elseif NODE==LOOPN..".LeftAttack" and VM.f>=97 then goal(LOOPN..".Normal") end
    local w = WAY[EM.b] and WAY[EM.b][EM.i] or 0; local a = 2*math.atan(EQ.y, EQ.w); EP=P(EP.x+math.sin(a)*w*EM.s, EP.y, EP.z+math.cos(a)*w*EM.s); VP=P(EP.x, EP.y+1.1, EP.z+1)
  end
  TSV=0; PSV=0; run("preUpdateMotion"); if EP.y>FLOOR+0.8 and (TSV & 2 == 0 or PSV & 0x1000000000 == 0) then FLOPPED=(FLOPPED or 0)+1; goal("BaseMove.Fall") end; VM.f=VM.f+1; if VM.f>=LEN[VM.b][VM.i] then VM.f=VM.i==1010 and 0 or LEN[VM.b][VM.i] end; EM.f=EM.f+EM.s; if EM.f>=LEN[EM.b][EM.i] then EM.f=EM.i==10 and EM.b==4000 and 0 or LEN[EM.b][EM.i] end; run("UpdateMotion"); run("preLateUpdateBehavior") end
function push(x,y) PADF["<axisRaw_L>k__BackingField"]=P(x,y,0); PADF["<axisMagnitudeL>k__BackingField"]=math.sqrt(x*x+y*y) end
function press(f) PADF["<buttonOnFlags>k__BackingField"]=f; frame(); PADF["<buttonOnFlags>k__BackingField"]=f & 0x10 end
function frames(n) for i=1,n do frame() end end
function mount(dt, armor) push(0,0); PADF["<buttonOnFlags>k__BackingField"]=0; JUMP=nil; SWING=nil; DT, ARMOR, CLOCK, VAR = dt, armor or 0, 0, true; EP, EQ, VQ = P(0,0,0), { w=1,x=0,y=0,z=0 }, { w=1,x=0,y=0,z=0 }; FLOOR, CLIFF = 0, 999; NODE="x"; frame(); goal(LOOPN..".Normal"); frame(); frame() end
function deg() return math.deg(2*math.atan(EQ.y, EQ.w)) end
''')
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values())[-5:])
now = lambda: (ev('EM.b'), ev('EM.i'))
L.execute('mount(3000)'); expect('on: its chains off, the canes stay away', (ev('ARMOR'), ev('shared.riding'), now()), (1, True, (4000, 10)))
L.execute('frames(200)'); expect('without the stick it thrashes where it is', (now(), round(ev('EP.z'), 2)), ((4000, 10), 0)); L.execute('frames(150); X=DT'); expect('five seconds are free, then it costs', 2650 < ev('X') < 2800, True)
L.execute('push(0,0.5); frames(200)'); expect('a little: it walks and runs', (now(), 5 < ev('EP.z') < 12), ((1, 51), True)); L.execute('push(0,1); frames(90)'); expect('all the way: its rush', now()[1] in (110, 111), True); L.execute('frames(30); X=EP.z; frames(60)'); expect('at the game\'s pace', round((ev('EP.z') - ev('X')) / 60, 2), 0.11)
L.execute('push(1,0); frames(5)'); expect('a sharp way in the rush: its turn to the right', now(), (20, 113)); L.execute('push(0,0); mount(3000); push(-0.5,0); frames(60)'); expect('it turns to where the stick points (left)', 80 < ev('deg()') <= 90.1, True)
L.execute('mount(3000); CLIFF=12; push(0,1); frames(150)'); expect('a wall in the rush: it runs into it', (now(), ev('EP.z') < 9), ((20, 103), True)); L.execute('push(0,0); CLIFF=999')
for stick, name, want in (('0,0', 'alone: tongues', 10), ('1,0', 'to the right', 20), ('-1,0', 'to the left', 21), ('0,-1', 'back', 30)):
    L.execute(f'mount(3000); push({stick}); press(0x1000); push(0,0); frames(3)'); expect('V Attack ' + name, now(), (20, want)); L.execute('frames(260)'); expect('   and back to thrashing', now(), (4000, 10))
L.execute('mount(3000); press(0x1000); frames(20); CUT={}; LF=0; for i=1,800 do if i%40==0 then press(0x1000) else frame() end; if EM.i==10 and EM.b==20 then if EM.f<LF then CUT[#CUT+1]=LF end; LF=EM.f end end'); expect('hammering V Attack: each time the tongues finish first', (len(ev('CUT')) >= 3, min(ev('CUT').values()) >= 195), (True, True))
L.execute('mount(3000); press(0x1000); push(0,1); frames(133); A=EM.i; press(0x1000); B=EM.i; frames(8); C=EM.i; frames(8)'); expect('nor by way of a step: the walk comes in first', (ev('A') != 10, ev('B') != 10, ev('C') != 10, now()), (True, True, True, (20, 10)))
L.execute('mount(3000); push(0,1); FRONT=false; press(0x1000); frames(2)'); expect('forward without lock-on: no pounce', now(), (20, 10))
L.execute('mount(3000); frames(20); push(0,1); press(0x1010); push(0,0); PADF["<buttonOnFlags>k__BackingField"]=0; TOP=0; IDS={}; for i=1,130 do frame(); TOP=math.max(TOP, EP.y); IDS[EM.i]=true end'); expect('lock-on, forward: the pounce', (round(ev('TOP'), 1), 12 < ev('EP.z') < 14.5, abs(ev('EP.y')) < 0.05, now()), (6.0, True, True, (20, 42)))
L.execute('mount(3000); EP=P(0,0,0); push(0,1); press(0x1010); push(0,0); PADF["<buttonOnFlags>k__BackingField"]=0; frames(75); FLOOR=-6; frames(25); JUMP=true; frame(); JUMP=nil; A=NODE; frames(60)'); expect('in the air neither falls by itself', ev('FLOPPED'), None); expect('off a ledge: it falls on, down to the ground', abs(ev('EP.y') + 6) < 0.05, True); expect('the button for jumping in the air: remembered', (ev('A').endswith('Loop.Normal'), ev('NODE').endswith('Finish.Jump')), (True, True)); L.execute('frames(20)'); expect('V is upright again, the canes are back', (round(ev('VQ.x'), 3), round(ev('VQ.z'), 3), ev('shared.riding')), (0, 0, False))
L.execute('mount(3000); frames(300); D=(EM.f-VM.f)'); expect('thrashing: both motions together, V left to the game', (abs(ev('D')) <= 1, ev('VP.y')), (True, 1.1)); L.execute('push(1,0); press(0x1000); push(0,0); frames(230); D=(EM.f-VM.f)'); expect('together again after an attack', (now(), abs(ev('D')) <= 1), ((4000, 10), True))
L.execute('REAL=os.clock; T0=0; os.clock=function() T0=T0+1/120; return T0 end; mount(3000); DS=0; push(0,1); frames(150); DS=1/60; os.clock=REAL'); expect('without the game\'s time: by the clock', now()[1] in (110, 111), True)
circle = 'for i=0,24 do push(math.sin(i*math.pi/12), math.cos(i*math.pi/12)); PADF["<buttonOnFlags>k__BackingField"]=0x10; frame() end; '
L.execute('mount(3000); push(0,0.5); frames(100); FLOOR=-4; frames(60)'); expect('runs off an edge: falls, lands, V still on', (abs(ev('EP.y') + 4) < 0.05, ev('NODE').find('Loop') > 0, ev('FLOPPED')), (True, True, None)); L.execute('FLOOR=0'); expect('nobody locks on to it', ev('TSV & 0x80000000 ~= 0'), True)
L.execute('NODE="BaseMove.Fall"; frame()'); expect('it got away: they may hit each other again', ev('LEAVES["Vbeast"]'), None)
L.execute('mount(3000); ' + circle + 'X=DT; press(0x1010); push(0,0)'); L.execute('PADF["<buttonOnFlags>k__BackingField"]=0; frames(3)'); expect('lock-on and a full circle: the rampage, for a bar', (now(), ev('X') - ev('DT')), ((20, 50), 1000))
L.execute('mount(500); REFUSED=0; ' + circle + 'press(0x1010); push(0,0); PADF["<buttonOnFlags>k__BackingField"]=0; frames(3)'); expect('without a bar: refused', (now()[1] == 50, ev('REFUSED')), (False, 1))
L.execute('mount(0); frames(310)'); expect('the finishing hit may touch it', (ev('LEAVES["Vbeast"]'), ev('LEAVES["beastV"]')), (4, 4)); expect('no DT: the game\'s five seconds and its finish', (ev('NODE').endswith('Finish.Normal'), now()), (True, (4000, 40)))
L.execute('mount(1000); frames(310); push(0,0.5); frames(150); push(0,0); frames(60)'); expect('a bar: three seconds more', ev('NODE').endswith('Finish.Normal'), True)
L.execute('mount(3000); push(1,0); press(0x1000); push(0,0); frames(20); X=EM.n; SWING=true; frames(5)'); expect('the state\'s own swing changes nothing', (now(), ev('EM.n') == ev('X'), ev('VM.i')), ((20, 20), True, 1010)); L.execute('SWING=nil; DT=0; frames(500)'); expect('and it still ends', ev('NODE').endswith('Finish.Normal'), True)
L.execute('''mount(3000); function hit(by) DI=obj("Info", { get_AttackHitController=by }, { Damage=50.0, DamageReaction=9.0, DamageReactionSubBelowThreshold=9.0 }); HOOK["app.HitController:damageProc"][1]{ 0, VHC, DI }; return DI:get_field("Damage"), DI:get_field("DamageReaction"), HOOK["app.HitController:damageProc"][2](1) end''')
expect('hurt by others, not thrown off', ev('hit(obj("HC",{ get_GameObject=obj("GO",{ get_Name="x" }) },{},99))'), (50.0, 0.0, 1)); expect('they leave each other alone', (ev('LEAVES["Vbeast"]'), ev('LEAVES["beastV"]')), (7, 7)); expect('no reaction', ev('HOOK["app.PlayerV:setDamageReaction"][1]{ 0, V, DI }'), 'skip'); L.execute('function sting(whom, by) DI=obj("Info", { get_AttackHitController=by }, { Damage=150.0 }); local x=HOOK["app.HitController:damageProc"][1]{ 0, whom, DI }; return x end'); expect('it does not hurt the familiars; others do, and it hurts others', (ev('sting(FAM.shadow.hc, EHC)'), ev('sting(FAM.nightmare.hc, EHC)'), ev('sting(FAM.griffon.hc, obj("HC",{},{},99))'), ev('sting(obj("HC",{ get_hitPoint=900.0, get_maxHitPoint=1000.0, get_GameObject=obj("GO",{ get_Name="Angelo" }) },{},98), EHC)')), ('skip', 'skip', None, None)); expect('its own does him nothing', ev('hit(EHC)')[2], 0)
L.execute('frames(5); push(0,1); frames(30); A={ JAWT:call("get_Position"), VP }'); expect('V stands on its jaw', 0.3 < math.dist([ev('A[1].' + k) for k in 'xyz'], [ev('A[2].' + k) for k in 'xyz']) < 0.8, True)
L.execute('X=#LOG'); L.execute('state.ride.enabled=false; NODE="x"; frame(); mount(3000); frames(20)'); expect('switched off: the game\'s', ev('shared.riding'), False)
L.execute('''state.ride.enabled=true; MEM={ [0x1d]=1, [0x3c]=1 }; D=obj("Info", {}, { EnemyID=12, CheckmateNo=3, Always=false, Last1=true }, 500); D.read_byte=function(_,o) return MEM[o] or 0 end; D.write_byte=function(_,o,x) MEM[o]=x end; D.read_dword=function() return 0 end; D.read_float=function() return 0.0 end
OTHER=obj("Info", {}, { EnemyID=4 }, 501); PARAM=obj("Param", {}, { Dedicateds=obj("List", { get_Count=2, get_Item=function(i) return i==0 and OTHER or D end }) }); function finish() local h=HOOK["app.player.pl0200.Pl0200CheckmateParameter:checkDedicated"]; PADF["<buttonOnFlags>k__BackingField"]=0x3000; h[1]{ 0, PARAM, V, E }; HELD=h[2](D); PADF["<buttonOnFlags>k__BackingField"]=0x1000; h[1]{ 0, PARAM, V, E }; ALONE=h[2](D); PADF["<buttonOnFlags>k__BackingField"]=0 end; finish()''')
expect('the ride no longer by lot or for the last one only', (ev('MEM[0x1d]'), ev('MEM[0x3c]')), (0, 0)); expect('the ride with the book held, else the plain finisher', (ev('HELD==D'), ev('ALONE')), (True, 0)); L.execute('state.ride.enabled=false; finish()'); expect('switched off: as the game had it', (ev('MEM[0x1d]'), ev('MEM[0x3c]'), ev('ALONE==D')), (1, 1, True))
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
