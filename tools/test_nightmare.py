"""Stand-in for src/nightmare.lua: remembered presses, hit slow-down, turning, walking, special arrivals.   usage: python3 tools/test_nightmare.py src/nightmare.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, PRE, POST, HK, RESET = {}, {}, {}, {}, {}; local n = 0
function obj(kind, m, f) n = n + 1; local a = n; return { add_ref=function(s) return s end, f=f or {}, get_address=function() return a end, get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end,
  set_field=function(s,k,x) assert(s.f[k]~=nil, kind.." has no field "..k); s.f[k]=x end, call=function(s,k,...) local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end } end
function list(t) return obj("List", { get_Count=function() return #t end, get_Item=function(i) return t[i+1] end }) end
b = function(k) return "<"..k..">k__BackingField" end
M = { bank=20, id=0, f=0, speed=1.0 }; RIDE = true
T = obj("Em5802ServantTrack", {}, { NormalAttackStart=false, CommandAttackStart=false, JumpStart=false, ComboAttackReserve=false, CommandAttackReserve=false, NormalAttackReserve=false, DelayAttackStart=false, JumpReserve=false, AllStart=false, RotationSpeed=0.0 })
SLOWINFO = obj("HitSlowInfo", {}, { Rate=0.3 })
MOVED = {}; LAYER = obj("layer", { get_MotionBankID=function() return M.bank end, get_MotionID=function() return M.id end, get_Frame=function() return M.f end, get_Speed=function() return M.speed end, set_Speed=function(x) M.speed=x end, changeMotion=function(b,i,f,n,m,c) MOVED[#MOVED+1]={b,i,f,n,m,c}; DONE[#DONE+1]="idle blend "..n end })
ELS = { [12]=obj("El", { CopyTo=function(to) to.f.like=12 end }, { ID=12 }) }; STARTED = {}; HEARD = {}; PLAYED = {}; OWNS = true; WC = obj("WC", { ["trigger(System.UInt32)"]=function(id) if id==0xE2E66129 then HEARD[#HEARD+1]=M.f else PLAYED[#PLAYED+1]={ M.f, id } end end, ["stopTriggered(System.UInt32, System.Single)"]=function(id) if id==0xE2E66129 then HEARD[#HEARD+1]="off" else assert(id==0x44704b9f); ROAR=M.f end end }); ELDATA = obj("Data", { getElementFromID=function(i) return ELS[i] end }, { Elements=obj("Els", { Add=function(e) assert(e.f.like==12 and e.res); ELS[e.f.ID]=e end }) })
OEM = obj("OEM", { getStandardData=function(c, x) assert(c==1 and x==-1); return ELDATA end, ["requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)"]=function(c, i, x) STARTED[#STARTED+1]=i; return ELS[i] end }); SWAPS = {}; DONE, NODE, GAUGE = {}, "Combo.A-01", 2000.0; ORDER = obj("OrderInfo", { reset=function() ORDER.f.Action=""; DONE[#DONE+1]="reset" end }, { Enable=false, Type=5, Action="" }); AN = 0
C = nil; C = obj("Em5802ServantController", { getServantTrack=function(i) assert(i==0); return T end, get_cachedMotion=obj("Motion", { getLayer=function(i) assert(i==0); return LAYER end }), set_cancelReserveBit=function(x) C.f[b"cancelReserveBit"]=x end, get_targetAngle=function() return GOAL or YAW end },
  { [b"cancelReserveBit"]=0, [b"status"]=0, [b"order"]=ORDER, CharacteristicParameter=obj("P", {}, { Damage=obj("D", {}, { HitSlow=SLOWINFO }) }) })
OTHER = obj("Em5801ServantController", {})
ACT = "setAction(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
GROUPS, ADDED, ASKED = 1, 0, {}; HITDATA = obj("AttackUserData", {}, { DamageValue=600.0, GuardDmgValue=600.0, DmgReactionValue=350.0, DamageTypeLean=2, DamageTypeBlown=4, BlownTransType=3, CustomTransScaleParamID=-1, HitStopTime=5.0, HitEffType=8, HitSeType=5, StylishPoint=500.0, HitDisableTime=600.0 }); HITDATA.add_ref=function(s) return s end; OURDATA = { [88]=HITDATA }; RAMDATA = obj("AttackUserData", {}, { DamageValue=600.0, GuardDmgValue=600.0, StylishPoint=500.0, BlownTransType=2 }); RAMDATA.add_ref=function(s) return s end; for id, x in pairs({ [33]={ DamageValue=55.0, HitDisableTime=30.0 }, [71]={ DamageValue=350.0, DamageTypeBlown=4, BlownTransType=2, HitDisableTime=15.0 } }) do local o; o=obj("AttackUserData", {}, x); o.add_ref=function(s) return s end; OURDATA[id]=o end; UPPER = obj("AttackUserData", {}, { DamageValue=550.0, GuardDmgValue=550.0, BlownTransType=2 }); UPPER.add_ref=function(s) return s end
FULLNAME = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
HITS = obj("HitController", { requestCollider=function(id, x) ASKED[#ASKED+1] = { id, HITS.f.ColliderAssetIndex, M.f } end }, { ColliderAssetIndex=0 })
Vector3f = { new=function(...) return { ... } end }; YAW = 0.0; FREE = 0.0
STICKBACK = false; PAD = obj("PadInput", { isBackInput=function(d) assert(d==45.0); return STICKBACK end }, { [b"buttonOnFlags"]=0, [b"padButtonDown"]=0 }); TARGET = nil
V = obj("PlayerV", { get_nightmare=function() return NM end, get_isRide=function() return RIDE end, get_padInput=function() return PAD end, get_lockOnTarget=function() return TARGET end, get_devilTriggerGauge=function() return GAUGE end, }, { [b"nightmareAppearNo"]=8, [b"moveInputMagnitude"]=0.0, [b"inputAngle"]=0.0 }); NM = obj("Em5802", { get_cachedEffect=function() return OEM end, get_cachedServantController=function() return C end, [FULLNAME]=function(a, layer, from, blend) SWAPS[#SWAPS+1]={ a, from, blend }; NEXT=a end, [ACT]=function(a) DONE[#DONE+1]=a end,
  get_position=function() return { x=0, y=0, z=0 } end, setFreeAddPos=function(v) FREE = v[3] end,
  get_cachedRequestSetCollider=obj("RSC", { getRequestSetGroupsCount=function() return GROUPS end, setRequestSetGroupsCount=function(n) GROUPS=n end, setRequestSetGroups=function(i, g) assert(i==GROUPS-1); ADDED=ADDED+1 end,
    ["getRequestSetUserData(System.UInt32, System.UInt32)"]=function(i, id) if i==0 and id==32 then return UPPER end; if i==0 and id==87 then return RAMDATA end; assert(i==GROUPS-1 and OURDATA[id]); return OURDATA[id] end }),
  get_cachedHitController=HITS, get_GameObject=obj("GO", { ["getComponent(System.Type)"]=function(t) assert(t=="via.wwise.WwiseContainer"); return WC end, get_Transform=obj("TR", { get_AxisZ=function() return { x=math.sin(YAW), y=0, z=math.cos(YAW) } end }), }) }, { [b"cachedTargetController"]=obj("TC", {}, { [b"TargetPosition"]={ x=0, y=0, z=5 } }), [b"cachedMotionFSM2"]=obj("Fsm", { getCurrentNodeName=function() return NODE end }) })
C.f[b"owner"]=V; function getV() return V end; state = {}; function save() SAVED = true end; shared = {on=function(k) return not (OFF and OFF[k]) end}; log = { info=function(x) LOG[#LOG+1]=x end }
function calc(t, timer, count) return obj("AppearCalcData", {}, { Type=t, IntervalTimer=timer, IntervalCount=count, appearSettingList=list({ 1, 2 }) }) end
CALC = { calc(3, 5.0, 0), calc(7, 20.0, 2), calc(1, 9.0, 1), calc(0, 0.0, 0) }
ROWS = {}; for i, p in ipairs({ 3, 3, 10, 10, 10, 3, 8, 6, 6, 8, 3 }) do ROWS[i] = obj("Data", {}, { ActionType=i-1, Priority=p }) end
MAN = obj("Manager", {}, { appearCalcDataList=list(CALC), appearUserData=obj("U", {}, { RoutineData=list(ROWS) }) })
local store = {}; thread = { get_hook_storage=function() return store end }
GROUP = obj("Group", { set_Resource=function(x) assert(x=="holder") end }); GROUP.add_ref=function(s) return s end
SKIP = {}; sdk = { PreHookResult={ SKIP_ORIGINAL=SKIP }, create_resource=function(k,p) FILE=p; if NOFILE then return nil end; return { add_ref=function(s) return s end, create_holder=function(_, h) assert(h==k.."Holder"); return { add_ref=function() return "holder" end } end } end, create_instance=function(t) if t=="via.effect.script.EPVStandardData.Element" then local e; e=obj("El", { [".ctor"]=true, setResourcesCount=true, setResources=function(i, r) assert(i==0 and r=="holder"); e.res=FILE end }, { ID=0 }); e.add_ref=function(x) return x end; return e end; assert(t=="via.physics.RequestSetCollider.RequestSetGroup"); return GROUP end,
  typeof=function(t) return t end, create_managed_string=function(x) return x end, to_int64=function(x) return type(x)=="table" and x:get_address() or x end, to_managed_object=function(x) return x end, to_ptr=function(x) return x end, get_managed_singleton=function() return MAN end,
  find_type_definition=function(t) return { get_method=function(s,m) if m=="isCheckSkillMemory" then return { call=function(_, no, a, id) assert(a==3 and id==339); return OWNS end } end; return m end } end, hook=function(m,p,q) HK[m]={p,q} end }
MOTION = {}; re = { on_application_entry=function(k,f) if k=="UpdateMotion" then MOTION[1]=f; return end; POST[#POST+1]=f end, on_pre_application_entry=function(k,f) PRE[#PRE+1]=f end, on_script_reset=function(f) RESET[1]=f end }
function clear() for k, x in pairs(T.f) do T.f[k] = type(x)=="number" and 0.0 or false end end
-- one frame: the motion writes its track, we, the game (it adds the bit of a press if a kind that hears is asked), we
function frame(bank, id, f, press, bit, all) clear(); T.f.AllStart = all == true; M.bank, M.id, M.f = bank, id, f; for _, g in ipairs(PRE) do g() end
  if press and T.f[press] then C.f[b"cancelReserveBit"] = C.f[b"cancelReserveBit"] | bit end; for _, g in ipairs(POST) do g() end; return C.f[b"cancelReserveBit"] end
function homing(c, own) T.f.RotationSpeed = own; HK.updateHoming[1]({ 0, obj("Action", {}, { [b"cachedServantController"]=c, TargetHoming=1 }) }); local x = T.f.RotationSpeed; HK.updateHoming[2](0); return x, T.f.RotationSpeed end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, got); assert got == want, (what, got, want)
L.execute('MENU = (function() ' + src + '\nend)()'); ev = L.eval; fr = ev('frame'); bits = lambda n: L.execute('C.f[b"cancelReserveBit"]=%d' % n)
C, M, N, J = 'ComboAttackReserve', 'CommandAttackReserve', 'NormalAttackReserve', 'JumpReserve'
expect('before the punch lands: ignored', [fr(20, 0, 10, C, 4), fr(20, 0, 68.9, C, 4)], [0, 0])
expect('from the hit: remembered', fr(20, 0, 69, C, 4), 4); expect('kept', [fr(20, 0, 80), fr(20, 0, 125)], [4, 4])
expect('the newest wins', [fr(20, 0, 100, J, 8), fr(20, 0, 101), fr(20, 0, 102, M, 2), fr(20, 0, 125.9)], [8, 8, 2, 2])
expect('from then on the game has it', [fr(20, 0, 126), ev('T.f.ComboAttackReserve')], [2, False]); bits(0)
expect('only what may follow there', [fr(20, 0, 100, N, 1), fr(20, 20, 100, N, 1)], [0, 1]); bits(0)
expect('Desperado', [fr(20, 120, 6, C, 4), fr(20, 120, 8, M, 2)], [0, 2]); bits(0)
expect('other motions', fr(20, 50, 100, M, 2), 0)
expect('turning on the spot', [fr(1, 9000, 10, M, 2), fr(1, 9000, 30), fr(1, 9000, 61, M, 2, True)], [2, 2, 2]); bits(0)
expect('hit slow-down gone aboard', ev('SLOWINFO.f.Rate'), 1.0)
L.execute('RIDE=false'); expect('on foot: no presses, slow-down back', [fr(20, 0, 100, C, 4), ev('SLOWINFO.f.Rate')], [0, 0.3])
fr(1, 0, 10); expect('walks faster', ev('M.speed'), 1.25);  fr(20, 0, 0); expect('own speed afterwards', ev('M.speed'), 1.0)
L.execute('M.speed=0.5'); fr(20, 0, 3); expect('others\' speeds left alone', ev('M.speed'), 0.5); L.execute('M.speed=1.0')
fr(1, 0, 10); expect('turns faster, the track is given back', ev('{homing(C, 0.45)}').__len__() and list(ev('{homing(C, 0.45)}').values()), [1.0, 0.45])
expect('no turning where he has none', list(ev('{homing(C, 0.0)}').values()), [0.0, 0.0]); expect('not the others', list(ev('{homing(OTHER, 0.45)}').values()), [0.45, 0.45])
fr(20, 0, 10); expect('not in attacks', list(ev('{homing(C, 0.5)}').values()), [0.5, 0.5])
expect('table: the jump goes before the plain ones', [ev('ROWS[%d].f.Priority' % i) for i in range(1, 12)], [3, 3, 10, 10, 10, 4, 8, 6, 6, 8, 3])
L.execute('HK.getAppearInfo[1]({0, MAN}); HK.getAppearInfo[2](1)')
expect('no waiting for the special ones', [[ev('CALC[%d].f.%s' % (i, k)) for k in ('IntervalTimer', 'IntervalCount')] for i in (1, 2, 3)], [[0.0, 0], [0.0, 0], [9.0, 1]])
info = 'obj("AppearInfo", {}, { AppearSetting=obj("S", {}, { ActionType=4 }) })'
L.execute('HK.getAppearInfo[1]({0, MAN}); HK.getAppearInfo[2](%s); C.f[b"status"]=1' % info); fr(10, 10, 0);
expect('turning on the spot, and the steps after it', [(fr(1, 9000, f), round(ev('M.speed'), 3))[1] for f in (10, 71, 72, 200)], [1.6, 1.6, 1.875, 1.875]); fr(20, 0, 0)
def gone(node, at=(20, 0, 95), gauge=2000.0, kind=5, act='Retreat', status=3):
    L.execute('C.f[b"status"]=1; GAUGE=2000.0; ORDER.f.Action=""'); fr(at[0], at[1], at[2]); L.execute('DONE={}; NODE="%s"; GAUGE=%f; ORDER.f.Type=%d; ORDER.f.Action="%s"; C.f[b"status"]=%d' % (node, gauge, kind, act, status)); fr(*at); L.execute('GAUGE=500.0'); fr(*at); return [x for x in ev('DONE').values() if 'idle' not in x]
go = [['reset']]
expect('unsummoned: goes once the blow has landed', [gone('Combo.A-01', (20, 0, f)) for f in (10, 80, 89, 90, 200)], [[], [], []] + go * 2)
expect('Desperado: not in the air, from the shock on', [gone('Hammer.Loop', (20, 110, 0)), gone('Hammer.Finish', (20, 120, 7)), gone('Hammer.Finish', (20, 120, 12))], [[], []] + go)
expect('beams', [gone('Lazer.Lazer_L2R', (20, 1000, 40)), gone('Lazer.Lazer_L2R', (20, 1000, 52)), gone('WaveCannon.Loop', (20, 2010, 0)), gone('WaveCannon.End', (20, 2020, 5))], [[]] + go + [[]] + go)
expect('walking: at once; idle: the game does it; jump: once he lands', [gone('Move.Loop', (1, 10, 3)), gone('Wait.Wait', (0, 0, 3)), gone('Jump.JumpFront.Start', (0, 1100, 50)), gone('Jump.JumpFront.Landing', (0, 1120, 6))], go + [[], []] + go)
gone('Combo.A-01', (20, 0, 100)); L.execute('DONE={}'); [fr(20, 0, 100 + i) for i in range(1, 20)]; expect('quick recovery', [ev('M.speed'), list(ev('DONE').values())], [2.5, []])
fr(20, 0, 151); expect('   idle blended in', [ev('M.speed'), list(ev('DONE').values())], [1.0, ['idle blend 20.0']]); [fr(0, 0, i) for i in range(20)]; expect('   then the melt', list(ev('DONE').values()), ['idle blend 20.0', 'Retreat'])
expect('not while he arrives, goes or is hit; not with the DT used up, even as it fills again; no other order', [gone('Appear.Ground'), gone('Retreat.Melt'), gone('Damage.DamageStandS'), gone('Combo.A-01', gauge=0.0), gone('Combo.A-01', kind=1, status=1), gone('Combo.A-01', act='')], [[]] * 6)
L.execute('P1, P2 = obj("Par", {}, { PermissionAngle=45.0, PermissionDistanceMin=12.5 }), obj("Par", {}, { PermissionAngle=45.0, PermissionDistanceMin=18.0 }); HK.RequestNightmareAppearCamera[1]({0, obj("Cam", {}, { _NightmareAppearParameterList=obj("PL", {}, { CameraParameterList=list({ obj("Agg", {}, { GroundParameter=P1, AirParameter=P2 }) }) }) })})')
expect('camera at his arrival', [ev('%s.f.%s' % (p, k)) for p in ('P1', 'P2') for k in ('PermissionAngle', 'PermissionDistanceMin')], [90.0, 8.0, 90.0, 8.0])
price = lambda x: list(ev('(function() local a = obj("Cost", {}, { Cost=%f }); HK.start[1]({0, a}); local x = a.f.Cost; HK.start[2](0); return { x, a.f.Cost } end)()' % x).values())
expect('a fifth cheaper, Domination not', [price(250.0), price(3000.0)], [[200.0, 250.0], [3000.0, 3000.0]])
# --- step 2: the stick, the jump, arrivals
L.execute("""RIDE=true; C.f[b"status"]=1; ORDER.f.Action=""; NODE="Combo.A-01.C"
function stick(mag, deg, lock) V.f[b"moveInputMagnitude"]=mag; V.f[b"inputAngle"]=math.rad(deg); PAD.f[b"buttonOnFlags"]=lock and 0x10 or 0 end
function homes(own) local a = obj("Action", {}, { [b"cachedServantController"]=C, TargetHoming=1 }); T.f.RotationSpeed=own; HK.updateHoming[1]({0, a}); SEEN=V.f[b"inputAngle"]; local h, x = a.f.TargetHoming, T.f.RotationSpeed; HK.updateHoming[2](0); return { h, x, a.f.TargetHoming, T.f.RotationSpeed } end
function side(who, lo) local c = obj("Cond", {}, { [b"cachedEnemy"]=who, Angle=obj("P", {}, { param={ x=lo, y=lo + 105 } }) }); HK.evaluate[1]({0, c}); return HK.evaluate[2]("own") end""")
st = ev('stick'); homes = lambda own: list(ev('homes')(own).values())
# the game's homing after what our hook leaves it with, and the motion's own swing: where a move ends that begins d degrees off its goal
L.execute("""function strike(id, d, till, ours, own)
  local swing = ({ { 0,0,0,0,0,33,70,107,143,177,180 }, { 0,0,-7,-30,-52,-75,-98,-121,-143,-166,-180 } })[id] or { 0,0,0,0,0,0,0,0,0,0,0 }
  local function at(f) local i = math.floor(f / 10); return swing[i+1] + ((swing[i+2] or swing[i+1]) - swing[i+1]) * (f / 10 - i) end
  local a = obj("Action", {}, { [b"cachedServantController"]=C, TargetHoming=1 }); YAW = 0.0; frame(1, 0, 0); if AIMED then V.f[b"inputAngle"] = math.rad(d) else GOAL = math.rad(d) end
  for f = 0, till - 1 do
    if LETGO == f then V.f[b"moveInputMagnitude"] = 0.0 end; frame(20, id, f); T.f.RotationSpeed = f < (({ [10]=29, [20]=49, [1000]=20 })[id] or 35) and (own or 3.0 - 2.5 * f / 35) or 0.0; if ours then HK.updateHoming[1]({0, a}) end
    local to = YAW; if a.f.TargetHoming == 1 then to = GOAL or YAW elseif V.f[b"moveInputMagnitude"] > 0.1 then to = V.f[b"inputAngle"] end
    local e, r = (math.deg(to - YAW) + 180) % 360 - 180, T.f.RotationSpeed; YAW = YAW + math.rad(math.max(-r, math.min(r, e)) + at(f + 1) - at(f)); if ours then HK.updateHoming[2](0) end
  end
  local g = math.rad(d); YAW, GOAL, g = 0.0, nil, (math.deg(g - YAW) + 180) % 360 - 180; return g
end""")
strike = lambda *a: int(round(ev('strike')(*a)))
st(0, 0, True)
expect('punches out of a turn as the game has them, target 164 left, 134 right (in the game: -79, 92)', [abs(strike(1, 164, 93, False) + 79) < 10, abs(strike(2, -134, 95, False) - 92) < 20], [True, True])
expect('   with lock-on they end where the target is, left', [abs(strike(1, d, 93, True)) <= 3 for d in (75, 100, 130, 164, 179)], [True] * 5); expect('   right', [abs(strike(2, -d, 95, True)) <= 9 for d in (75, 100, 130, 164, 179)], [True] * 5)
expect('second and third punch, beams: lock-on turns him as quickly as the stick', [strike(10, 40, 56, True, 0.5), strike(20, 70, 89, True, 0.5), strike(1000, 40, 25, True, 0.3), strike(10, 40, 56, False, 0.5)], [0, 0, 0, 26]); expect('   no further than while the game lets him turn', strike(10, 80, 56, True, 0.5), 36)
st(1, 0); L.execute('AIMED=true'); expect('the same after the stick', [abs(strike(1, 164, 93, True)) <= 3, strike(10, 40, 56, True, 0.5)], [True, 0])
L.execute('LETGO=5'); st(1, 0); expect('   and when it is let go early', [strike(10, 40, 56, True, 0.5)], [0]); L.execute('LETGO=nil; AIMED=nil')
st(0, 0); fr(1, 0, 0); fr(20, 0, 1); expect('no stick, no lock-on: the target, as ever', homes(3.0), [1, 3.0, 1, 3.0]); expect('V has his stick back', [ev('V.f[b"moveInputMagnitude"]'), ev('V.f[b"inputAngle"]')], [0, 0.0])
st(1, 40); fr(20, 0, 2); expect('stick: after it, his own speed', homes(3.0), [2, 3.0, 1, 3.0]); st(0, 0); fr(20, 0, 9); expect('   kept while the move lasts', homes(0.5), [2, 0.5, 1, 0.5])
fr(20, 10, 1); expect('   the next one is new', homes(0.5), [1, 0.5, 1, 0.5]); st(1, 40); fr(20, 10, 2); expect('   the second punch and the beams turn quicker', [homes(0.5), (fr(20, 1000, 3), homes(0.3))[1]], [[2, 1.5, 1, 0.5], [2, 3.0, 1, 0.3]]); expect('   but not where he is meant to stand', homes(0.0), [2, 0.0, 1, 0.0])
st(1, 40, True); fr(20, 10, 3); L.execute('GOAL=1.0'); expect('lock-on: the target, not the stick, as quickly', [homes(0.5), round(ev('SEEN'), 3), round(ev('V.f[b"inputAngle"]'), 3)], [[2, 1.5, 1, 0.5], 1.0, 0.698]); L.execute('GOAL=nil')
side = ev('side'); st(1, 120); fr(1, 0, 5); expect('turning punch: left, not right', [side(ev('NM'), 75.0), side(ev('NM'), -180.0)], [1, 0]); st(1, 10); fr(1, 0, 6); expect('   ahead: neither', [side(ev('NM'), 75.0), side(ev('NM'), -180.0)], [0, 0]); expect('   others ask for themselves', side(ev('OTHER'), 75.0), 'own')
st(0, 0); fr(1, 0, 7); L.execute('GOAL=math.rad(-28)'); a = [side(ev('NM'), 75.0), side(ev('NM'), -180.0)]; L.execute('GOAL=math.rad(-130)'); expect('   without the stick: after the target', a + [side(ev('NM'), 75.0), side(ev('NM'), -180.0)], [0, 0, 0, 1]); L.execute('GOAL=nil; RIDE=false'); fr(1, 0, 8); L.execute('RIDE=true'); st(1, 180); fr(1, 0, 8); L.execute('GOAL=math.rad(4); PAD.f[b"buttonOnFlags"]=0x1010'); expect('   lock-on pressed together with B, the stick held back: the target counts', [side(ev('NM'), 75.0), side(ev('NM'), -180.0)], [0, 0]); st(0, 0); L.execute('GOAL=nil; RIDE=false'); fr(1, 0, 8); expect('   on foot the game answers', side(ev('NM'), 75.0), 'own'); L.execute('RIDE=true'); fr(1, 0, 9)
def jump(target=None):
    L.execute('TARGET=%s' % ('nil' if target is None else 'obj("LO", { get_isValid=true, get_position={ x=0, y=0, z=%f } })' % target)); st(1, 0, target is not None); fr(1, 0, 0); x = 0.0
    for f in range(0, 110):
        L.execute('FREE=0.0'); fr(0, 1100, f); x += ev('FREE')
    fr(0, 1120, 0); return round(x + 0.66 + 62 * 0.0609, 1)
expect('jump: K\'s 7.5 m; to the target if it is nearer; past none', [jump(), jump(5.0), jump(20.0)], [7.5, 4.7, 7.5]); L.execute('TARGET=nil')
st(0, 0); expect('arrival: one press remembered from mounting on', [fr(10, 0, 100, N, 1), fr(10, 0, 200, N, 1), fr(10, 0, 349)], [0, 1, 1]); fr(10, 0, 350); expect('   done as soon as he stands', [ev('T.f.AllStart'), bits(0) or ev('C.f[b"cancelReserveBit"]')], [True, 0])
fr(10, 202, 80); expect('   out of a portal, too', ev('T.f.AllStart'), True); L.execute('RIDE=false'); fr(10, 0, 360); expect('   not on foot', ev('T.f.AllStart'), False)
# --- Rook Lift: lock-on + back + B. The stand-in for the game: B begins A-01 (or what is given) in the next frame; a swap takes effect a frame later, as setActionFullName may
L.execute("""RIDE=true; C.f[b"status"]=1; NM.f = NM.f
function B(back, lock) PAD.f[b"buttonOnFlags"] = 0x1000 | (lock and 0x10 or 0); STICKBACK = back end
function up() PAD.f[b"buttonOnFlags"] = PAD.f[b"buttonOnFlags"] & ~0x1000 end
function cost(own) local a = obj("Cost", {}, { Cost=own }); HK.start[1]({0, a}); local x = a.f.Cost; HK.start[2](0); return x end
function lifted(back, lock, begins, own) SWAPS, NEXT = {}, nil; NODE="Wait.Wait"; for i=1,8 do frame(0, 0, i) end; B(back, lock); frame(0, 0, 9); local paid = cost(own); NODE = begins; frame(0, 0, 10); up()
  if NEXT then paid = paid + cost(NEXT=="Combo.A-03" and 450.0 or 250.0); frame(0, 0, 11); NODE = NEXT; NEXT = nil end; return paid end""")
lifted, swaps = ev('lifted'), lambda: [list(x.values()) for x in ev('SWAPS').values()]
UPPERCUT = ['Combo.A-03', 22.0, 20.0]
expect('Rook Lift: the uppercut instead of the first punch, at its price, paid once', [lifted(True, True, 'Combo.A-01.C', 250.0), swaps()], [200.0, [UPPERCUT]])
expect('   damage of the first punch, size M', [ev('UPPER.f.DamageValue'), ev('UPPER.f.BlownTransType')], [250.0, 1])
def fx(who, c, e): L.execute('SKIPPED = HK.requestEffectFromFsmOrSequence[1]({ 0, %s, %d, %d, -1 }) == SKIP; GOT = HK.requestEffectFromFsmOrSequence[2](7)' % (who, c, e)); return ev('GOT'), ev('SKIPPED')
fr(20, 20, 85); expect('   the burst out of the ground is left out, the trail and others\' effects are not', [fx('OEM', 1, 11), fx('OEM', 1, 10), fx('T', 1, 11)], [(0, True), (7, False), (7, False)])
fr(20, 20, 41); expect('   B remembered from the blow on, not before', [fr(20, 20, 88, N, 1), fr(20, 20, 89, N, 1), fr(20, 20, 103)], [0, 1, 1]); bits(0)
expect('   closed until 104', ev('T.f.NormalAttackStart'), False); fr(20, 20, 104); expect('   then open for all but walking', [ev('T.f.' + k) for k in ('NormalAttackStart', 'CommandAttackStart', 'JumpStart', 'AllStart')], [True, True, True, False])
L.execute('T.f.JumpStart=false; MOTION[1]()'); expect('   also right after the motion has written its own', ev('T.f.JumpStart'), True)
L.execute('SWAPS={}; B(false, true); C0=cost(250.0); NODE="Combo.A-01.C"'); fr(20, 0, 0); L.execute('up(); C1=cost(250.0)'); expect('   B after it: the left punch, paid once', [swaps(), ev('C0'), ev('C1')], [[['Combo.A-02', 26.0, 12.0]], 200.0, 0.0])
expect('   the combo\'s own uppercut has its numbers back', [ev('UPPER.f.DamageValue'), ev('UPPER.f.BlownTransType')], [550.0, 2]); L.execute('NODE="Combo.A-02"'); fr(20, 10, 12); fr(20, 10, 13); expect('   and goes on as ever', [len(swaps()), ev('T.f.NormalAttackStart')], [1, False])
expect('      and the ground bursts again', fx('OEM', 1, 11), (7, False)); L.execute('SWAPS={}; NODE="Wait.Wait"'); fr(0, 0, 0); L.execute('NODE="Combo.A-02"'); fr(20, 10, 60); L.execute('B(false, true)'); fr(20, 10, 61); L.execute('up()')
L.execute('SWAPS={}; NODE="Combo.A-03"'); p = ev('cost')(450.0); fr(20, 20, 0); fr(20, 20, 104); expect('B again: the third punch of the combo, untouched', [swaps(), p, ev('UPPER.f.DamageValue'), ev('T.f.NormalAttackStart')], [[], 360.0, 550.0, False])
expect('without lock-on, or the stick elsewhere: the punch', [lifted(True, False, 'Combo.A-01.C', 250.0), swaps(), lifted(False, True, 'Combo.A-01.C', 250.0), swaps()], [200.0, [], 200.0, []])
expect('out of the first punch (the game would go on to the second), out of the second (third), at a delay (Combo B)', [[lifted(True, True, x, c), swaps()] for x, c in (('Combo.A-02', 250.0), ('Combo.A-03', 450.0), ('Combo.B-01.Start', 550.0))], [[200.0, [UPPERCUT]]] * 3)
lifted(True, True, 'Combo.A-01.C', 250.0); fr(20, 20, 41); fr(20, 20, 60); fr(1, 0, 0); expect('broken off: numbers back', ev('UPPER.f.DamageValue'), 550.0)
lifted(False, True, 'Combo.B-01.Start', 550.0); L.execute('SWAPS={}; B(true, true)'); fr(20, 51, 5); L.execute('NODE="Combo.B-01.Loop"'); fr(20, 51, 6); L.execute('NODE="Combo.B-01.End"'); fr(20, 52, 0); L.execute('up()'); expect('mashing back + B in Combo B: goes on', swaps(), [])
L.execute('B(true, true); C0=cost(300.0); up()'); expect('other moves keep their price', ev('C0'), 240.0)
L.execute("""function turnlift(d) lifted(true, true, "Combo.A-01.L", 250.0); YAW=0.0; FAST=0.0; GOAL=math.rad(d); V.f[b"moveInputMagnitude"]=1.0; V.f[b"inputAngle"]=math.pi; PAD.f[b"buttonOnFlags"]=0; local a = obj("Action", {}, { [b"cachedServantController"]=C, TargetHoming=1 })
  for f = 23, 92 do frame(20, 20, f); T.f.RotationSpeed = f < 49 and 0.5 or 0.0; HK.updateHoming[1]({0, a}); local to = a.f.TargetHoming==1 and GOAL or V.f[b"inputAngle"]; local e = (math.deg(to-YAW)+180)%360-180; local r=T.f.RotationSpeed; local by=math.max(-r, math.min(r, e)); FAST=math.max(FAST, math.abs(by)); YAW=YAW+math.rad(by); HK.updateHoming[2](0) end
  local x = math.deg(YAW); YAW, GOAL = 0.0, nil; V.f[b"moveInputMagnitude"]=0.0; return x end""")
expect('turns to the target, however far round, never after the stick held back, even with lock-on let go', [round(ev('turnlift')(d)) for d in (5, 60, -80, 126, 145, -170)], [5, 60, -80, 126, 145, -170])
expect('   no faster than needed up to 90 degrees, never over 3 a frame', [round(ev('FAST'), 2) for d in (60, 90, 145, 179) if ev('turnlift')(d) is not None], [1.45, 1.45, 2.34, 2.89]); fr(1, 0, 0); L.execute('NODE="Combo.A-01.C"')
# not into itself: back + B in its own recovery waits until that is over; out of everything else at once
def press(back, lock=True, bit=0x40): L.execute('B(%s, %s); PAD.f[b"padButtonDown"]=%d; HK.checkButton[1]({ 0, PAD, %d, 0x1000 }); SEEN=PAD.f[b"padButtonDown"]; HK.checkButton[2](1); LEFT=PAD.f[b"padButtonDown"]; PAD.f[b"padButtonDown"]=0' % (str(back).lower(), str(lock).lower(), bit, bit)); return ev('SEEN'), ev('LEFT')
def after(): lifted(True, True, 'Combo.A-01.C', 250.0); L.execute('SWAPS={}'); fr(20, 20, 41); fr(20, 20, 95); bits(0)
after(); expect('Rook Lift into itself: the game doesn\'t see the press', press(True), (0, 0x40)); L.execute('up()'); expect('   it waits', [fr(20, 20, 96), fr(20, 20, 104), fr(20, 20, 164)], [0, 0, 0]); expect('   until he has recovered', fr(20, 20, 165), 1); bits(0)
L.execute('NODE="Combo.A-01.C"'); fr(20, 0, 0); expect('   and is a Rook Lift again', swaps(), [UPPERCUT]); L.execute('NODE="Wait.Wait"'); fr(1, 0, 0)
after(); press(True); L.execute('up()'); fr(20, 20, 97); expect('another B after it counts instead', press(False), (0x40, 0x40)); L.execute('up()'); fr(20, 20, 98, N, 1); L.execute('NODE="Combo.A-01.C"'); fr(20, 0, 0); expect('   the left punch', swaps(), [['Combo.A-02', 26.0, 12.0]]); bits(0)
L.execute('NODE="Combo.A-02"'); fr(20, 10, 27); fr(20, 10, 60); expect('out of that left punch: seen by the game', press(True), (0x40, 0x40)); fr(20, 10, 61); L.execute('SWAPS={}; NODE="Combo.A-03"'); fr(20, 20, 0); L.execute('up()'); expect('   Rook Lift', swaps(), [UPPERCUT]); L.execute('NODE="Wait.Wait"'); fr(1, 0, 0)
lifted(True, True, 'Combo.A-01.C', 250.0); L.execute('SWAPS={}'); fr(20, 20, 41); expect('before the blow: nothing', [press(True), fr(20, 20, 60), fr(20, 20, 165)], [(0, 0x40), 0, 0]); L.execute('up(); NODE="Wait.Wait"'); fr(1, 0, 0); bits(0)
# the left punch after it turns to the target, too; an ordinary second punch is left to the rule above
def left(d, stick=False):
    lifted(True, True, 'Combo.A-01.C', 250.0); fr(20, 20, 41); fr(20, 20, 105); L.execute('SWAPS={}; B(false, true); NODE="Combo.A-01.C"'); fr(20, 0, 0); L.execute('up(); NODE="Combo.A-02"; YAW=0.0; GOAL=math.rad(%f)' % d); st(1 if stick else 0, 180, not stick)
    for f in range(26, 57):
        fr(20, 10, f); L.execute('local a = obj("Action", {}, { [b"cachedServantController"]=C, TargetHoming=1 }); T.f.RotationSpeed = M.f < 29 and 0.5 or 0.0; HK.updateHoming[1]({0, a}); local to = a.f.TargetHoming==1 and GOAL or V.f[b"inputAngle"]; local e=(math.deg(to-YAW)+180)%360-180; local r=T.f.RotationSpeed; YAW=YAW+math.rad(math.max(-r, math.min(r, e))); HK.updateHoming[2](0)')
    x = round(ev('math.deg(YAW)')); L.execute('YAW, GOAL = 0.0, nil; NODE="Wait.Wait"'); st(0, 0); fr(1, 0, 0); return x
expect('the left punch after it turns to the target, also with the stick still held back', [left(30), left(-62), left(20, True)], [30, -62, 20])
# --- Combo B: the second punch is split at 90
def second(*frames): L.execute('NODE="Combo.A-02"; STARTED={}; HEARD={}'); fr(20, 10, 20); return [fr(20, 10, f) and 0 or [ev('T.f.DelayAttackStart'), ev('T.f.NormalAttackStart'), ev('T.f.NormalAttackReserve')] for f in frames]
heard = lambda: list(ev('HEARD').values())
bits(0); L.execute('RIDE=true; T.f.NormalAttackStart=false'); expect('Combo B from 90 to 150, not before, not after', [x[0] for x in second(60, 81, 82, 89, 90, 120, 149, 150)], [False, False, False, False, True, True, True, False])
expect('   one flash, at 90, and its sound 8 frames sooner', [list(ev('STARTED').values()), heard(), ev('ELS[91].res')], [[91], [82], 'VFX/EffectEditer/EFD_Enemy/UBW_Eye/efd_03_ubw_eye_own.efx'])
L.execute('NODE="Combo.A-02"; STARTED={}; HEARD={}'); fr(20, 10, 20); fr(20, 10, 60); bits(4); fr(20, 10, 81); fr(20, 10, 85); fr(20, 10, 90); expect('   none when a press from before leads on to the third punch', [len(ev('STARTED')), heard(), ev('C.f[b"cancelReserveBit"]')], [0, [], 4]); bits(0)
second(81, 83); bits(4); fr(20, 10, 85); fr(20, 10, 88); fr(20, 10, 90); expect('   pressed while it swells: it ends, no flash', [heard(), len(ev('STARTED'))], [[83, 'off'], 0]); bits(0)
L.execute('OWNS=false'); expect('   Combo B not bought: as the game has it', [[x[0] for x in second(82, 90, 120)], heard(), len(ev('STARTED'))], [[False] * 3, [], 0]); L.execute('OWNS=true')
L.execute('RIDE=false'); expect('   not on foot', [x[0] for x in second(90, 120)] + [len(ev('STARTED'))], [False, False, 0]); L.execute('RIDE=true')
def windup(d, stick=False):
    L.execute('NODE="Combo.B-01.Start"; YAW=0.0; GOAL=math.rad(%f)' % (0 if stick else d)); st(1 if stick else 0, d, not stick)
    for f in range(0, 95):
        fr(20, 50, f); L.execute('local a = obj("Action", {}, { [b"cachedServantController"]=C, TargetHoming=1 }); T.f.RotationSpeed=0.0; HK.updateHoming[1]({0, a}); local to = a.f.TargetHoming==1 and GOAL or V.f[b"inputAngle"]; local e=(math.deg(to-YAW)+180)%360-180; local r=T.f.RotationSpeed; YAW=YAW+math.rad(math.max(-r, math.min(r, e))); HK.updateHoming[2](0)')
    x = round(ev('math.deg(YAW)')); L.execute('YAW, GOAL = 0.0, nil; NODE="Wait.Wait"'); st(0, 0); fr(1, 0, 0); return x
expect('Combo B begins towards the target, or the stick', [windup(50), windup(-120), windup(70, True)], [50, -120, 70])
# --- Combo C: the first punch, from 126 on
asked = lambda: [list(x.values()) for x in ev('ASKED').values()]
L.execute('MOVED={}; MINE={}; shared.skill=function(k) return MINE[k]==true end; ')
def first(i, *frames): L.execute('NODE="Combo.A-01.C"; STARTED={}; HEARD={}; MOVED={}; SWAPS={}; ASKED={}'); bits(0); fr(20, i, 20); [fr(20, i, f) for f in frames]
def pushed(): press(False, False); return ev('SEEN'), ev('LEFT')
first(0, 110, 118, 126, 140); expect('Combo C not bought: the first punch is the game\'s', [list(ev('STARTED').values()), heard(), pushed()], [[], [], (0x40, 0x40)]); L.execute('up()')
L.execute('MINE.comboC=true'); first(0, 110, 118, 125); expect('bought: a B before 126 is the second punch', pushed(), (0x40, 0x40)); L.execute('up()'); expect('   the sound at 118', heard(), [118])
fr(20, 0, 126); expect('   the flash at 126, from then on the game doesn\'t see the B', [list(ev('STARTED').values()), pushed()], [[91], (0, 0x40)]); L.execute('up()')
fr(20, 0, 130); fr(20, 0, 134); expect('   it waits for his pose', swaps(), []); fr(20, 0, 135); expect('   and begins at 135 in the state of the second punch, at its price', [swaps(), ev('cost(250.0)')], [[['Combo.A-02', 0.0, 14.0]], 200.0])
L.execute('NODE="Combo.A-02"'); fr(20, 10, 0); expect('   as the charge, not from its first frame (the wall)', [list(x.values()) for x in ev('MOVED').values()], [[10, 20, 2.0, 14.0, 2, 1]]); expect('   with the second punch\'s damage', [ev('RAMDATA.f.' + k) for k in ('DamageValue', 'BlownTransType')], [250.0, 1])
def ram(i): L.execute('local a = obj("Action", {}, { [b"cachedServantController"]=C, TargetHoming=1 }); T.f.RotationSpeed=0.0; HK.updateHoming[1]({0, a}); local to = a.f.TargetHoming==1 and GOAL or V.f[b"inputAngle"]; local e=(math.deg(to-YAW)+180)%360-180; local r=T.f.RotationSpeed; YAW=YAW+math.rad(math.max(-r, math.min(r, e))); HK.updateHoming[2](0)')
L.execute('GOAL=math.rad(30); YAW=0.0; ASKED={}; PLAYED={}; ROAR=0'); st(0, 0, True)
for f in range(2, 50): fr(10, 20, f); ram(f)
expect('   turns to the target, can be hit and pushes from the start', [round(ev('math.deg(YAW)')), sorted(set(x[0] for x in asked())), max(x[2] for x in asked()), set(x[1] for x in asked())], [30, [5, 11], 24, {0}]); L.execute('GOAL=nil; YAW=0.0'); st(0, 0)
expect('   sounds of our own, once each; the late roar is ended', [[list(x.values()) for x in ev('PLAYED').values()], ev('ROAR')], [[[2, 0x8bee9ad9], [2, 0xf798b079], [17, 0xd1db828d], [47, 0x923404cf]], 11])
L.execute('HEARD={}'); fr(10, 20, 60); a = fx('OEM', 1, 12); expect('   the arrival\'s flash and its sound stay out', [a, fx('OEM', 1, 4)[1]], [(0, True), False]); [fr(10, 20, f) for f in (79, 80, 81)]; expect('      ', heard(), ['off', 'off'])
L.execute('T.f.NormalAttackStart=false; T.f.JumpStart=false; T.f.AllStart=false'); fr(10, 20, 79); a = [ev('T.f.NormalAttackStart'), ev('T.f.JumpStart')]; fr(10, 20, 80); b_ = [ev('T.f.NormalAttackStart'), ev('T.f.JumpStart'), ev('T.f.AllStart')]; fr(10, 20, 110); expect('   recovers at 80, walks at 110', [a, b_, ev('T.f.AllStart')], [[False, False], [True, True, False], True])
L.execute('T.f.NormalAttackStart=false; T.f.JumpStart=false; T.f.AllStart=false; NODE="Wait.Wait"'); fr(1, 0, 0); expect('   the arrival\'s own numbers are back', [ev('RAMDATA.f.' + k) for k in ('DamageValue', 'GuardDmgValue', 'StylishPoint', 'BlownTransType')], [600.0, 600.0, 500.0, 2])
first(0, 118, 126); expect('Combo C: lock-on and the stick are Rook Lift\'s and the beams\'', (L.execute('V.f[b"moveInputMagnitude"]=1.0'), press(True, True))[1], (0x40, 0x40)); L.execute('up(); V.f[b"moveInputMagnitude"]=0.0')
first(0, 118, 126); pushed(); L.execute('up(); NODE="Jump.JumpVertical"'); fr(0, 1000, 0); fr(0, 1000, 20); expect('   a jump pressed after it counts instead', swaps(), []); L.execute('NODE="Wait.Wait"'); fr(1, 0, 0)
first(1, 152, 160); a = pushed(); L.execute('up()'); fr(20, 1, 179); n = len(swaps()); fr(20, 1, 180); expect('   out of a turn: from 160, begins at 180', [a, n, swaps()], [(0, 0x40), 0, [['Combo.A-02', 0.0, 14.0]]]); L.execute('NODE="Wait.Wait"'); [fr(1, 0, f) for f in range(0, 14)]
def lifted2(*frames): lifted(True, True, 'Combo.A-01.C', 250.0); L.execute('SWAPS={}; STARTED={}; HEARD={}; MOVED={}'); fr(20, 20, 41); [fr(20, 20, f) for f in (95, 104) + frames]; bits(0)
lifted2(116, 123); expect('after Rook Lift: a B before 124 is the left punch', [heard(), pushed()], [[116], (0x40, 0x40)]); L.execute('up(); NODE="Combo.A-01.C"'); fr(20, 0, 0); expect('      ', swaps(), [['Combo.A-02', 26.0, 12.0]]); L.execute('NODE="Combo.A-02"'); fr(20, 10, 27); L.execute('NODE="Wait.Wait"'); [fr(1, 0, f) for f in range(0, 14)]
lifted2(116, 124); a = [list(ev('STARTED').values()), pushed()]; L.execute('up()'); fr(20, 20, 127); n = len(swaps()); fr(20, 20, 128); expect('   from 124 on, with the flash, Combo C, blended longer', [a, n, swaps(), ev('cost(250.0)')], [[[91], (0, 0x40)], 0, [['Combo.A-02', 0.0, 20.0]], 200.0])
expect('   the uppercut\'s own numbers are back', ev('UPPER.f.DamageValue'), 550.0); L.execute('NODE="Combo.A-02"'); fr(20, 10, 0); fr(10, 20, 2); expect('      ', [list(x.values()) for x in ev('MOVED').values()], [[10, 20, 2.0, 20.0, 2, 1]]); L.execute('NODE="Wait.Wait"'); [fr(1, 0, f) for f in range(0, 14)]
lifted2(116, 130); expect('   back + B there still waits for Rook Lift\'s recovery', press(True), (0, 0x40)); L.execute('up()'); fr(20, 20, 140); a = swaps(); expect('      ', [a, fr(20, 20, 165)], [[], 1]); bits(0); L.execute('NODE="Wait.Wait"'); [fr(1, 0, f) for f in range(0, 14)]
L.execute('MINE={}'); lifted2(116, 130); expect('   Combo C not bought: the left punch, as before', [heard(), pushed()], [[], (0x40, 0x40)]); L.execute('up(); MINE.comboC=true; NODE="Wait.Wait"'); [fr(1, 0, f) for f in range(0, 14)]
first(0, 118, 126, 186); expect('   too late: the game\'s first punch', pushed(), (0x40, 0x40)); L.execute('up(); MINE={}; NODE="Wait.Wait"'); fr(1, 0, 0); bits(0)
# --- his body in a leap
asked = lambda: [list(x.values()) for x in ev('ASKED').values()]
L.execute('RIDE=true; ASKED={}; ADDED=0; GROUPS=1; LOG={}; body0=HITS.f.ColliderAssetIndex'); fr(1, 0, 0); [fr(0, 1100, f) for f in range(0, 109)]; fr(0, 1120, 0); a = asked()
expect('leap: his body hits from the ground on until he lands, once put beside his own file', [ev('ADDED'), a[0], a[-1], len(a), ev('HITS.f.ColliderAssetIndex')], [1, [88, 1, 47], [88, 1, 108], 62, 0])
expect('   what it does', [ev('HITDATA.f.' + k) for k in ('DmgReactionValue', 'DamageValue', 'DamageTypeBlown', 'BlownTransType', 'CustomTransScaleParamID', 'HitDisableTime')], [300.0, 60.0, 4, 0, 102, 120.0]); expect('   the file', ev('FILE'), 'Collision/CharacterCollider/Enemy/em5802_UBW_Leap.rcol')
L.execute('ASKED={}'); [fr(0, 1000, f) for f in (0, 46, 47)]; fr(0, 1010, 0); fr(0, 1020, 0); fr(20, 0, 60); expect('   jump up: too, not on the ground', [x[2] for x in asked()], [47, 0])
def which(): return sorted(set((x[0], x[1]) for x in asked()))
L.execute('ASKED={}'); [fr(20, 50, f) for f in range(0, 129, 4)]; a = asked(); fr(20, 51, 0); fr(20, 51, 35); [fr(20, 52, f) for f in (0, 24, 25, 60)]
expect('Combo B: the arms\' second hit, further down, as long as they are out', [which(), a[0][2], [x[2] for x in asked()][len(a):], ev('OURDATA[33].f.DamageValue'), ev('OURDATA[33].f.HitDisableTime')], [[(33, 1)], 108, [0, 35, 0, 24], 55.0, 30.0])
L.execute('ASKED={}'); [fr(20, 100, f) for f in (0, 40)]; fr(20, 110, 0); [fr(20, 120, f) for f in range(0, 12)]
expect('Desperado: his fists hit until the shock takes over', [asked(), [ev('OURDATA[71].f.%s' % k) for k in ('DamageValue', 'DamageTypeBlown', 'BlownTransType', 'HitDisableTime')]], [[[71, 1, 0], [71, 1, 1], [71, 1, 2]], [350.0, 6, 1, 30.0]])
L.execute("""function hurt(dt, ours) local who = obj("Em0000", { get_position=function() return { x=0, y=0, z=0 } end }, { [b"systemStatus"]={ read_qword=function(s, o) assert(o==0x10); return dt and 0x401 or 1 end } }); who.get_type_definition=function() return { get_name=function() return "Em0000" end } end
  local i = obj("DamageInfo", { get_AttackUserData=function() return ours and HITDATA or UPPER end }, { DamageRateReaction=1.0, DamageReaction=300.0 }); HK.calcDamageReaction[1]({ 0, obj("HC", {}, { [b"cachedCharacter"]=who }), i }); HK.calcDamageReaction[2](0); return i.f.DamageRateReaction end""")
expect('   knocks over whoever is not in Devil Trigger; other hits are left alone', [ev('hurt(false, true)'), ev('hurt(true, true)'), ev('hurt(true, false)')], [1.0, 0.0, 1.0])
L.execute('RIDE=true'); fr(1, 0, 0); L.execute('RESET[1]()'); expect('script reset', [ev('SLOWINFO.f.Rate'), ev('M.speed')], [0.3, 1.0])
L.execute('NM0=NM; NM=nil'); fr(1, 0, 0); L.execute('getV=function() end'); fr(1, 0, 0)
L.execute('getV=function() return V end; NM=NM0; RIDE=true'); fr(1, 10, 5); expect('he walks faster', ev('M.speed') > 1.0, True); L.execute('OFF={ nightmare=true }'); fr(1, 10, 6)
expect('switched off: his pace, his way of being hit, the table of arrivals', (ev('M.speed'), ev('SLOWINFO.f.Rate'), ev('ROWS[6].f.Priority')), (1.0, 0.3, 3)); expect('   his prices', price(250.0), [250.0, 250.0]); L.execute('C.f[b"cancelReserveBit"]=0'); fr(20, 0, 100); expect('   his windows', ev('T.f.CommandAttackReserve'), False)
L.execute('CAM = function() HK.RequestNightmareAppearCamera[1]({0, obj("Cam", {}, { _NightmareAppearParameterList=nil or CAMLIST })}) end; CAMLIST=obj("PL", {}, { CameraParameterList=list({ obj("Agg", {}, { GroundParameter=P1, AirParameter=P2 }) }) }); CAM()'); cam = lambda: [ev('%s.f.%s' % (p, k)) for p in ('P1', 'P2') for k in ('PermissionAngle', 'PermissionDistanceMin')]
expect('   the camera\'s own numbers', cam(), [45.0, 12.5, 45.0, 18.0]); L.execute('OFF=nil'); fr(1, 10, 7); L.execute('CAM()'); expect('on again', (ev('M.speed') > 1.0, ev('ROWS[6].f.Priority'), cam()), (True, 4, [90.0, 8.0, 90.0, 8.0])); L.execute('RESET[1]()'); expect('a script reset leaves nothing behind', (ev('M.speed'), ev('ROWS[6].f.Priority'), cam()), (1.0, 3, [45.0, 12.5, 45.0, 18.0]))
L.execute('getV=function() end'); fr(1, 0, 0)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
L.execute('getV=function() return V end; NM=NM0'); L.execute('for k in pairs(PRE) do PRE[k]=nil end; for k in pairs(POST) do POST[k]=nil end; ELS={ [12]=ELS[12] }; STARTED={}; NOFILE=true; LOG={}; ASKED={}; MENU2 = (function() ' + src + '\nend)()'); fr(1, 0, 0); [fr(0, 1100, f) for f in range(0, 109)]; expect('the file is missing: each said once, the rest goes on', [len([x for x in ev('LOG').values() if 'file not found' in x]), round(ev('FREE'), 3) > 0], [2, True])
L.execute('RIDE=true; NODE="Combo.A-02"; C.f[b"cancelReserveBit"]=0'); fr(20, 10, 60); fr(20, 10, 91); expect('   without the flash Combo B is there all the same', [len(ev('STARTED')), ev('T.f.DelayAttackStart'), len([x for x in ev('LOG').values() if 'error' in x])], [0, True, 2])
