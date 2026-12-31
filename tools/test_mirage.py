"""Stand-in game for src/mirage_edge.lua: usage python3 tools/test_mirage.py src/mirage_edge.lua"""
import math, sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(); code = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, CB, HOOK, SOUND, REQ, FX, MAT = {}, {}, {}, {}, {}, {}, {}
function obj(m) return setmetatable({m=m, f={}}, {__index={call=function(s,n,...) n=n:match("^[%w_.]+"); local x=s.m[n]; if x==nil then error("no method "..n) end
   if type(x)=="function" then return x(...) end return x end, get_field=function(s,k) return s.f[k] end, set_field=function(s,k,x) s.f[k]=x end,
   add_ref=function(s) return s end, get_address=function(s) return tostring(s.m) end, create_holder=function(s) return s end}}) end
local function nop() end
local function vec(x,y,z,w) return {x=x,y=y,z=z,w=w} end
Vector3f={new=function(x,y,z) return vec(x,y,z) end}; Vector4f={new=vec}; Quaternion={new=function(w,x,y,z) return vec(x,y,z,w) end}
DT, DYING, DAMAGE, PAD, DESTROYED = 5000, false, false, 0, 0
L0, L2 = {bank=0,id=0,frame=0}, {bank=0,id=0xFFFFFFFF,frame=0}
local function lay(get,set) return obj{get_MotionBankID=function() return get().bank end, get_MotionID=function() return get().id end, get_Frame=function() return get().frame end, get_BlendRate=1.0, get_Speed=function() return get().speed or 1.0 end, set_Speed=function(x) get().speed=x end,
  changeMotion=function(b,i,f,inter) set({bank=b,id=i,frame=f,blend=inter}) end} end
local layers = {[0]=lay(function() return L0 end, function(x) L0=x end), [2]=lay(function() return L2 end, function(x) L2=x end)}      -- no layer 1: it adds, nothing of ours may play there
groups = 1
rsc = obj{getRequestSetGroupsCount=function() return groups end, setRequestSetGroupsCount=function(n) groups=n end, setRequestSetGroups=function(i,g) assert(i==1 or i==2); assert(i==groups-1) end,
  getRequestSetUserData=function(g,id) return (g==1 and id==408 or g==2 and id==65) and groups==3 and {} or nil end}
hc = obj{requestCollider=function(id) REQ[#REQ+1]=string.format("%d:%d:%d", hc.f.ColliderAssetIndex, id, math.floor(L0.frame)) end}; hc.f.ColliderAssetIndex=0
B_HELD=false; pad = obj{isBackInput=function() return BACKWARD end, isFrontInput=function() return FORWARD end, isButtonOn=function(x) assert(x==4096); return B_HELD end}; pad.f["<padButton>k__BackingField"]=0; pad.f["<buttonTriggerFlags>k__BackingField"]=0; pad.f["<buttonOnFlags>k__BackingField"]=0; pad.f["<axisMagnitudeL>k__BackingField"]=0
PLACE = nil; SEEN = {}
AX={x=0,y=0,z=1}
local btr = obj{set_Parent=nop, set_ParentJoint=function(j) PLACE=j end, set_LocalPosition=nop, set_LocalRotation=nop}
local names={"EmissiveColor_Low","EmissiveColor_High","AlphaValue","DissolveTransparent","Other"}
local mesh = obj{get_MaterialNum=1, getMaterialVariableNum=5, getMaterialVariableName=function(i,k) return names[k+1] end, setMaterialFloat4=function(i,k,x) MAT[names[k+1]]=x end, setMaterialFloat=function(i,k,x) MAT[names[k+1]]=x end, getMaterialFloat=function(i,k) return 0.9 end, set_DrawDefault=function(x) SEEN[#SEEN+1]=x and MAT.EmissiveColor_High~=nil end}
GROUPS={}; local el = obj{CopyTo=nop, [".ctor"]=nop, setResourcesCount=nop, setResources=nop}; els = obj{Add=nop}; el.f.GroupNameParameters=obj{set_Item=function(i,p) assert(i==0); GROUPS[#GROUPS+1]=p.f.GroupName end}
data = obj{getElementFromID=function(id) return id<100 and el or nil end}; data.f.Elements=els
NO = {}
oem = obj{getStandardData=function(c) assert(c==1) return data end, requestEffectFromFsm=function(c,id) assert(c==1); for _,x in pairs(shared.tinted) do assert(type(x)=='table') end FX[#FX+1]=id; if id==908 then TINT=shared.tinted[vgo:get_address()] end; return obj{finishAll=function() FX[#FX+1]=-id end, killAll=function() FX[#FX+1]='K'..id end} end}
local wc = obj{trigger=function(id) SOUND[#SOUND+1]=id end}
go = obj{get_Transform=btr, get_Valid=true, getComponent=function(t) return ({["via.render.Mesh"]=mesh, ["via.effect.script.ObjectEffectManager"]=oem, ["via.wwise.WwiseContainer"]=wc})[t] end}
GROUNDED=true; LOCK, BACKWARD, FLOWN, Y = false, false, {}, 0
vgo = obj{get_Transform=obj{get_Position=function() return vec(0,Y,Z) end, get_AxisZ=function() return AX end, get_Rotation=function() return 'turn' end, getJointByName=function(n) assert(n=='R_Hand' or n=='Chest' or n=='L_WeaponHand' or n=='L_Shoulder'); return obj{get_Position=function() return vec(0.2,Y+1.4,Z+0.8) end} end}, get_UpdateSelf=true, getComponent=function(t) return ({["via.effect.script.ObjectEffectManager"]=oem, ["via.wwise.WwiseContainer"]=wc})[t] end}
COUNT, OFF, STICK_L, KEEPS = 0, 0, 0, nil; SUP=obj{}; SUP.f.Griffon=obj{}; TRK=obj{}; TRK.f.Support=SUP
HAD=vec(0,0,0); V = obj{get_LShoulder=false, get_inertiaVectorReserved=function() return HAD end, get_playerTrack=function() return TRK end, set_inertiaVectorReserved=function(p) KEEPS=p.x+p.z; HAD=p end, get_inputAngleDiff=function() return OFF end, get_jumpAttackCount=function() return COUNT end, set_jumpAttackCount=function(x) COUNT=x end, get_address=function() return 'V' end, set_position=function(p) Z=p.z; Y=p.y end, get_cachedMotion=obj{getLayerCount=3, getLayer=function(i) return layers[i] end}, get_cachedRequestSetCollider=rsc, get_cachedHitController=hc, get_padInput=pad, get_deltaSec=1/60,
  get_GameObject=vgo, get_position=function() return vec(0,Y,Z) end, _=0, get_devilTriggerGauge=function() return DT end, get_maxDevilTriggerGauge=6000, addDevilTriggerGauge=function(x) DT=DT+x end, get_griffon=function() return griffon end, get_shadow=function() return shadow end, get_nightmare=function() return nightmare end, get_isDevilTrigger=false, summonsServant=function(a,b,c) CALLED[#CALLED+1]='summon'..a..':'..c end,
  setAction=function(a) CALLED[#CALLED+1]='action'..a; L0={bank=0,id=a==20 and 2420 or 1070,frame=0} end, set_jumpCount=function(n) CALLED[#CALLED+1]='jumps'..n end, get_cachedHairObj=function() return hairObj end, get_isDamage=function() return DAMAGE end,
  isGround=function() return GROUNDED end, get_isLockOn=function() return LOCK end, set_speedY=function(x) SPEED=x; FLOWN[#FLOWN+1]=x end, set_inertiaVector=nop}
local function control(state) local p; p=obj{get_ColorScale=function() return p.s end, set_ColorScale=function(c) p.s=c end, get_ColorOffset=function() return p.o end, set_ColorOffset=function(c) p.o=c end,
  get_PlayState=function() return p.state end, set_PlayState=function(x) p.state=x end, get_PlayFrame=function() return p.frame end, set_PlayFrame=function(x) p.frame=x end, set_Play=nop}; p.s=vec(1,1,1,1); p.o=vec(0,0,0); p.state=state; p.frame=40; return p end
HAIR=0; hairObj=obj{getComponent=function() return obj{get_MaterialNum=1, getMaterialVariableNum=2, getMaterialVariableName=function(i,k) return k==1 and 'TransParam' or 'x' end, getMaterialFloat=function(i,k) return HAIR end, setMaterialFloat=function(i,k,x) assert(k==1); HAIR=x end} end}
CALLED={}; KILLED=''; servant=obj{get_isSupport=function() return FREE end, setOrder=function(n) CALLED[#CALLED+1]=n end}; FREE=true; servant.f['<status>k__BackingField']=1; GY=5.0; GX,GZ=1,1; local gtr=obj{get_Position=function() return vec(GX,GY,GZ) end, getJointByName=function(n) if n=='R_Toe' then return obj{get_Position=function() return vec(GX-0.1,GY+1.4,GZ+0.6) end} end assert(n=='Null_Offset'); return obj{get_Position=function() return vec(GX,GY-2.83,GZ) end} end}
griffon=obj{get_GameObject=obj{get_Transform=gtr, getComponent=function() return obj{requestEffectFromFsm=function(c,id) FX[#FX+1]='G'..c..id; return obj{finishAll=nop} end} end}, set_position=function(p) GX,GY,GZ=p.x,p.y,p.z end, set_rotation=function(r) assert(r=='turn') end, get_cachedServantController=servant, get_cachedHitController=obj{get_hitPoint=500, addHp=function(x,n) KILLED=KILLED..x end}, setForceDie=function() KILLED=KILLED..' dead'; servant.f['<status>k__BackingField']=4 end}; V.f=V.f or {}; V.f['<isEm5800Enable>k__BackingField']=true; V.f['<isEm5801Enable>k__BackingField']=true; V.f['<isEm5802Enable>k__BackingField']=true; V.f['_IsSummon']=false; V.f['<commandType>k__BackingField']=0
sh=obj{get_isSupport=function() return SHADOW_HELPS end, setOrder=function(n) CALLED[#CALLED+1]=n end}; DRAWN=true; SM={b=0,i=0,f=0}; ST=obj{}; sh.m.get_cachedMotion=obj{getLayer=function() return obj{get_MotionBankID=function() return SM.b end, get_MotionID=function() return SM.i end, get_Frame=function() return SM.f end} end}; sh.m.getServantTrack=function(i) assert(i==0); return ST end; SHADOW_HELPS=true; sh.f['<status>k__BackingField']=1; shadow=obj{get_cachedServantController=sh, get_drawSelf=function() return DRAWN end, set_drawSelf=function(x) DRAWN=x end};
 RATE=0; MELT=obj{}; MELT.f.BlendParts=20; local part=obj{get_GameObject=obj{get_Transform=obj{set_LocalScale=function(x) assert(x.x==x.z and x.y==1); SIZE=x.x end}}}; part.f['<animationRateMatCtrl>k__BackingField']=obj{get_ValueF=function() return RATE end}; MELT.f['<cachedMelt>k__BackingField']=part;
 function melt(x) RATE=x; SIZE=nil; local h=HOOK['app.fsm2.enemy.em5801.Em5801MeltAnimationAction:update']; h[1]({0,MELT}); h[2](0); return SIZE end Z=0; FORWARD=false
local nc=obj{}; nc.f['<status>k__BackingField']=0; nightmare=obj{get_cachedServantController=nc, get_GameObject=obj{get_UpdateSelf=true, getComponent=function(t) assert(t=='via.wwise.WwiseContainer'); return obj{} end}}; local cp,sk,fl=obj{},obj{},obj{}; fl.f.DTCost=1000; sk.f.Flash=fl; cp.f.Skill=sk; V.f.CharacteristicParameter=cp
 V.f['<cachedConstraintParent>k__BackingField']=obj{}; V.f['<cachedConstraintParent>k__BackingField'].f['<maxBlendTime>k__BackingField']=10
inner, pips = {}, {}; for i=0,9 do inner[i]=control(i==2 and "STAGE" or "DEFAULT"); pips[i]=control("AVAILABLE") end
gui = obj{get_GameObject=obj{getComponent=obj{trigger=function(id) SOUND[#SOUND+1]=id end}}}; gui.f.c_DT_gauge=obj{get_Item=function(i) return pips[i] end}; gui.f.c_gauge_in=obj{get_Item=function(i) return inner[i] end}
local store = {}; thread = {get_hook_storage=function() return store end}
sdk = {PreHookResult={SKIP_ORIGINAL='skip'}, create_managed_string=function(x) return x end, typeof=function(t) return t end, create_resource=function(k,p) return obj{} end, get_managed_singleton=function() return obj{get_isPause=false} end,
  create_instance=function(t) return t=="via.Prefab" and obj{[".ctor"]=nop, set_Path=nop, set_Standby=nop, get_Ready=true, instantiate=function() return go end}
     or t:find("Element") and el or t:find("GroupNameParameter") and obj{[".ctor"]=nop} or obj{set_Resource=nop} end,
  find_type_definition=function(t) return {get_method=function(_,m) return {t..":"..m, call=function(_,_,x) if t=="app.MenuSound" then SOUND[#SOUND+1]=x else DESTROYED=DESTROYED+1 end end} end} end, hook=function(m,a,b) HOOK[m[1]]={a,b} end, to_managed_object=function(x) return x end, to_int64=function(x) return tostring(x) end, to_ptr=function(x) return "ptr"..x end}
log = {info=function(s) LOG[#LOG+1]=s end}
local function chain(n,f) local was=CB[n]; CB[n]=was and function() was(); f() end or f end       -- the engine runs them all, in order
re = {on_pre_application_entry=function(n,f) chain("pre"..n,f) end, on_application_entry=function(n,f) chain(n,f) end, on_script_reset=function(f) chain("reset",f) end}
CANE={}; NEAR=false; state, save, getV, shared = {canes={colour=3}}, nop, function() return V end, {on=function(k) return not (OFF and OFF[k]) end, aboard=function() return ABOARD==true end, his=function() return ABOARD==true or HIS==true end, mirage=false, tinted={}, skill=function(k) return TWO and k=='stinger2' or AERIAL and k=='aerial' or SECOND and k=='comboB' or ROULETTE and k=='roulette' or MILLION and k=='millionstab' or OVERS and k=='overdrive' or DRIVES and k=='drive' or TRIPS and k=='roundtrip' or false end, cane=function(_,hit) CANE[#CANE+1]=hit end, ready=function() return true end, weakenedNear=function() return NEAR end, clearHeight=function() return ROOM end}; ROOM=5.0
function tick(n) pad.f['<axisMagnitudeL>k__BackingField']=STICK_L; V.f['<inputAngle>k__BackingField']=OFF; for i=1,n or 1 do CB.preUpdateBehavior(); SHOWN=L0.id==2420; CB.UpdateBehavior(); CB.preUpdateMotion(); L0.frame=L0.frame+1; L2.frame=L2.frame+1; CB.UpdateMotion()
  HOOK["app.ui1016GUI:doUpdate"][1]{nil,gui}; CB.preLateUpdateBehavior() end end
function play(b,i) L0={bank=b,id=i,frame=0}; tick(1) end
function press(x) pad.f["<buttonOnFlags>k__BackingField"]=0x100; tick(1); pad.f["<buttonOnFlags>k__BackingField"]=0; tick(2) end
function dmg() local d=obj{get_AttackHitController=hc}; d.f.Damage=7.5; HOOK["app.HitController:damageProc"][1]{nil, obj{isStateDying=DYING}, d}; return d.f.Damage end
function check() HOOK["app.HitController:callbackAttackCheckHit"][1]{nil, hc} end
''')
L.execute('MENU = (function()\n' + code + '\nend)()'); g = L.globals()
# Drive and Round Trip are files of their own: their hooks are kept apart, as the engine runs all of them
L.execute("HOOKM, HOOK, NOQUAT = HOOK, {}, Quaternion; Quaternion={new=function(w,x,y,z) return {w=w,x=x,y=y,z=z} end}; local i,p=sdk.to_int64,nil; sdk.to_int64=function(x) return type(x)=='number' and x or i(x) end"); L.execute('(function()\n' + open(sys.argv[1].replace('mirage_edge', 'drive'), encoding='utf8').read() + '\nend)()'); L.execute("HOOKD, HOOK = HOOK, HOOKM")
L.execute("""HOOKM, HOOK = HOOK, {}; local num = sdk.to_int64; sdk.to_int64=function(x) return type(x)=='number' and x or x:get_address() end
  local def, single = sdk.find_type_definition, sdk.get_managed_singleton; SHELL, SAID = nil, {}; local function nop() end
  sdk.find_type_definition=function(t) if t=='app.VariableHubAccessor' then return {get_method=function() return {call=function(_,_,_,h,x) assert(h==0xEA3E3F76); SHELL.air=x end} end} end return def(t) end
  sdk.get_managed_singleton=function(t) if t~='app.ShellManager' then return single(t) end
    return obj{createShell=function(p,pos,rot,v) assert(v==V); SHELL={node='Move.Update', valid=true, drawn=true, pos=pos}; local S=SHELL
      local go=obj{getComponent=function(c) return ({['via.render.Mesh']=obj{set_DrawDefault=function(x) S.drawn=x end, get_MaterialNum=0}, ['via.wwise.WwiseContainer']=obj{trigger=function(x) SOUND[#SOUND+1]=x end},
        ['via.effect.script.ObjectEffectManager']=obj{requestEffectFromFsm=function(c,id) assert(c==0); FX[#FX+1]='T'..id..(next(shared.tinted) and SHELL.key and shared.tinted[SHELL.key] and '*' or '') end}})[c] end}; S.key=go:get_address()
      S.hc=obj{}; S.o=obj{get_GameObject=go, set_initVector=nop, get_Valid=function() return S.valid end, get_isDelete=function() return not S.valid end, setAction=function(n) S.node='Move.'..n; SAID[#SAID+1]=n end, get_cachedHitController=S.hc,
        registRequestCollider=function(id) REQ[#REQ+1]='T'..id end, get_cachedFSM2=obj{findUserVariable='hub', getCurrentNodeName=function() return S.node end}}; return S.o end} end""")
L.execute('(function()\n' + open(sys.argv[1].replace('mirage_edge', 'round_trip'), encoding='utf8').read() + '\nend)()'); L.execute("HOOKT, HOOK = HOOK, HOOKM")
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, got); assert got == want, (what, got, want)
now = lambda: (g.L0.bank, g.L0.id)
def ten(): g.SECOND = True; L.execute('L0={bank=191,id=14,frame=50}'); g.tick(1); g.play(20, 5000); g.SECOND = False      # the first swing of Combo B
def take(t): x = list(g[t].values()); L.execute(t + '={}'); return x
g.tick(3); g.play(20, 5000); expect('without the blade: the cane', now(), (20, 5000)); g.play(0, 0)
g.DT = 2500; g.press(8); expect('refused', g.shared.mirage, False); expect('its sound', take('SOUND'), ['SND_DF_UI_CMN_ERROR'])
pip = lambda i: (g.inner[i].state, round(g.inner[i].frame), round(g.pips[i].s.y, 1), round(g.inner[i].s.x))
g.tick(13); expect('third pip red and lit, second not', (pip(2), g.pips[2].s.x > 7, g.inner[2].s.w == 1, pip(1)), (('STAGE', 100, 0.0, 8.0), True, True, ('DEFAULT', 40, 1.0, 1)))
g.tick(13); expect('never transparent', g.inner[2].s.w, 1); expect('as it really is between the two', (round(g.inner[2].frame), g.inner[2].s.x < 1.5, g.inner[2].s.y > 0.9, g.inner[2].s.w), (50, True, True, 1))
purple = L.eval('function() for i=0,2 do if inner[i].frame > 55 and inner[i].s.y > 0.01 then return true end end return false end'); g.tick(50); expect('put back', (pip(2), g.pips[2].o.x), (('STAGE', 50, 1.0, 1), 0))
g.press(8); g.tick(10); g.DT = 3100; g.tick(60); expect('filled meanwhile: stays full', pip(2), ('STAGE', 100, 1.0, 1))
g.DT = 500; g.press(8); g.tick(10); expect('an empty one is filled too', pip(1), ('STAGE', 100, 0.0, 8.0)); seen = []; [(g.tick(1), seen.append(purple())) for _ in range(42)]; expect('never looks like a full one', any(seen), False); g.tick(60); expect('and emptied', (pip(0), pip(1)), (('STAGE', 50, 1.0, 1), ('STAGE', 0, 1.0, 1)))
g.DT = 0; g.tick(80); g.press(8); low = []; [(g.tick(1), low.append((g.inner[1].s.w, g.inner[1].frame))) for _ in range(54)]; expect('an empty one: never transparent, and at 0 between the two', (min(x[0] for x in low), min(x[1] for x in low[20:34])), (1, 0)); g.DT = 500; g.tick(80); take('SOUND')
g.DT = 3000; g.press(8); expect('drawn', (g.shared.mirage, g.PLACE), (True, 'Chest')); expect('effects', take('FX'), [0, 11, 908]); expect('seen only once it has its colour', list(g.SEEN.values()), [False, True]); expect('sound', take('SOUND'), [3005048639]); expect('violet', round(g.MAT.EmissiveColor_High.x, 3), 0.2)
g.DT = 1500; ten(); expect('first swing, also under three bars', now(), (191, 10)); g.tick(5); expect('in hand', g.PLACE, 'L_WeaponHand')
g.tick(34); req = take('REQ'); expect('requests', (req[0], req[1], req[-1], len(req)), ('1:402:14', '1:402:15', '1:12002:33', 18)); expect('own group again', g.hc.f.ColliderAssetIndex, 0)
expect('sounds', take('SOUND'), [3438663417, 3664727337]); expect('less red than his violet when it appears', round(g.TINT[1] / g.TINT[3], 3), round(0.2 * 0.48 / 0.682, 3)); expect('trail', [x for x in take('FX') if abs(x) == 100], [100, -100, 100, -100])
g.play(20, 5000); expect('second swing', now(), (191, 11)); expect('hit', g.dmg(), 7.5); g.DYING = True; expect('weakened: no damage', g.dmg(), 0.0)
g.tick(45); g.play(20, 5000); expect('third swing', now(), (191, 12)); take('FX'); g.tick(30); expect('thrust', take('FX'), [902, 922, 100, 901, 921, -922, -902]); g.tick(40); g.play(20, 5000); expect('from the top', now(), (191, 13)); ten(); g.tick(2); expect('drawn again', g.PLACE, 'L_WeaponHand')
arm = lambda: (g.L2.bank, g.L2.id); EMPTY = (0, 0xFFFFFFFF)
g.tick(60); expect('arm layer free until shortly before he can walk', arm(), EMPTY); g.tick(4); expect('then on both layers', (now(), arm()), ((191, 10), (191, 20))); expect('in step', g.L2.frame, g.L0.frame)
g.tick(4); f = g.L2.frame; g.play(0, 5); expect('walks out: the arm goes on', (arm(), g.L2.frame, g.PLACE), ((191, 20), f + 1, 'L_WeaponHand')); g.tick(50); expect('sheathed', g.PLACE, 'Chest'); g.tick(15); expect('arm let go', arm(), EMPTY)
ten(); g.tick(140); g.play(0, 0); g.tick(3); expect('standing: on the back, arm let go', (g.PLACE, arm()), ('Chest', EMPTY))
ten(); g.tick(50); g.play(0, 7); expect('jumps out early: the arm alone', (arm(), g.L2.frame), ((191, 20), 64)); g.tick(5); g.DAMAGE = True; g.tick(1); expect('hit meanwhile: let go', (g.PLACE, arm()), ('Chest', EMPTY)); g.DAMAGE = False
ten(); g.tick(70); g.play(0, 5); g.tick(3); L.execute('L2={bank=20,id=901,frame=0}'); g.tick(2); expect('reads meanwhile: the arm is his', (g.PLACE, arm()), ('Chest', (20, 901)))
ten(); g.tick(70); g.play(0, 5); expect('layer taken: on the back, his motion stays', (g.PLACE, arm()), ('Chest', (20, 901))); L.execute('L2={bank=0,id=0xFFFFFFFF,frame=0}')
ten(); g.tick(70); g.play(0, 5); g.tick(3); ten(); expect('swings again meanwhile: arm let go', (now(), arm()), ((191, 10), EMPTY)); g.play(0, 0); g.tick(80)
ten(); g.tick(20); g.DAMAGE = True; g.play(50, 1); expect('hit out of it: on the back at once', (g.PLACE, arm()), ('Chest', EMPTY)); g.DAMAGE = False
g.NEAR = True; g.play(20, 5000); expect('weakened near: V\'s own', now(), (20, 5000)); g.NEAR = False; g.play(0, 0)
ten(); g.tick(10); g.DT = 900; g.tick(5); expect('under a bar: the move goes on', g.shared.mirage, True); g.play(20, 5000); expect('then it is the cane', now(), (20, 5000)); g.tick(2); expect('gone', g.shared.mirage, False); expect('its sound', g.SOUND[len(g.SOUND)], 160354771)
g.tick(100); expect('destroyed', g.DESTROYED, 1); g.play(0, 0)
g.DT = 5000; g.press(8); ten(); g.tick(10); g.press(4); expect('switched during a swing', now(), (191, 10)); g.tick(110); g.play(0, 0); g.tick(20); expect('cane after it', g.shared.mirage, False)
g.tick(100); g.DT = 5000; g.press(8); ten(); g.tick(10); g.state.mirage.enabled = False; g.tick(2); expect('switched off during a swing: it goes on', (now()[0], g.PLACE), (191, 'L_WeaponHand')); g.tick(110); g.play(0, 0); g.tick(20); expect('   the cane after it', g.shared.mirage, False)
g.tick(100); g.press(8); g.tick(5); expect('   and no drawing it', g.shared.mirage, False); g.play(20, 5000); expect('   nor its swings', now(), (20, 5000)); g.play(0, 0); g.state.mirage.enabled = True
g.tick(100); g.press(4); expect('left draws it too', g.shared.mirage, True); take('FX'); g.press(4); expect('put away at once: the first one ends before the second', [x for x in take('FX') if x in (908, 'K908', -908)], ['K908', 908]); g.tick(100); expect('which ends by itself, once', [x for x in take('FX') if x in (908, 'K908', -908)], [-908]); g.tick(100); g.press(4); g.tick(100); g.play(20, 5000); g.tick(20); g.press(8); expect('the cane at once, in the middle of a swing', g.shared.mirage, False); g.play(20, 5000); expect('next attack: his own', now(), (20, 5000)); g.tick(100); g.press(4); g.tick(20); take('FX'); g.press(4); expect('gone at once when he stands', 908 in take('FX'), True); g.tick(100)
g.press(8); g.tick(5); g.press(4); g.tick(5); g.press(8); expect('drawn again while it fades', g.shared.mirage, True)
g.tick(100); ten(); g.tick(70); g.play(0, 5); expect('arm busy', arm(), (191, 20)); g.CB.reset(); expect('script reset meanwhile: arm let go', arm(), EMPTY)
g.tick(100); g.press(8); g.play(0, 0); hook = lambda t: L.eval('HOOK["%s"][2]("own")' % t); FINISH = 'app.fsm2.player.pl0200.VFinishAttackCondition:evaluate'
ten(); g.tick(10); expect('in the hand', g.PLACE, 'L_WeaponHand'); g.play(0, 9000); g.tick(1); expect('Gambit out of a swing: on his back', (g.PLACE, g.L2.id), ('Chest', 4294967295)); g.play(0, 0); g.tick(5); g.play(20, 6000); expect('air, no direction: his own', now(), (20, 6000)); g.play(0, 1010); expect('and the fall after it', now(), (0, 1010))
g.LOCK = g.BACKWARD = True; g.Y = 7.5; take('FX'); take('SOUND'); take('REQ'); take('FLOWN'); g.play(20, 6000); expect('Helm Breaker', now(), (191, 30)); expect('speed', g.L0.speed, 1.3); expect('no finish in it', hook(FINISH), 'ptr0')
L.execute('for i=1,13 do L0.frame=L0.frame+0.3; tick(1) end'); expect('in hand', g.PLACE, 'L_WeaponHand'); fl = take('FLOWN'); expect('up, then down, and almost back', (max(fl) > 0.05, min(fl) < -0.05, abs(sum(x - 0.008 for x in fl) - 0.045) < 0.06), (True, True, True))
expect('his grunt', 1415886990 in list(g.SOUND.values()), True); expect('wind-up hits', [x[:8] for x in take('REQ')[:3]], ['1:454:12', '1:454:14', '1:12061:']); g.play(0, 1010); expect('the drop', (now(), g.PLACE), ((191, 31), 'L_WeaponHand')); g.tick(9); fl = take('FLOWN'); expect('faster and faster, to a limit', (round(fl[0], 3), round(fl[-1], 3)), (-0.642, -1.492)); expect('finish condition is its own again', hook(FINISH), 'own')
take('REQ'); g.Y = 0; g.play(0, 1020); expect('the landing', now(), (191, 32)); g.tick(5); expect('from high up', take('REQ'), ['1:853:3', '1:853:4', '1:853:5']); expect('ground', sorted(x for x in take('FX') if x in (903, 904)), [903, 904])
expect('sounds', take('SOUND'), [3596298276, 1415886990, 270035326]); g.tick(26); expect('arm ready', arm(), (191, 42)); g.play(0, 5); g.tick(25); expect('sheathed', g.PLACE, 'Chest'); g.tick(15); expect('arm let go', arm(), EMPTY)
g.Y = 2; g.play(20, 6000); g.tick(3); g.Y = 0; take('REQ'); g.play(0, 1020); g.tick(6); expect('lands in the wind-up, low', (now(), take('REQ')), ((191, 32), ['1:456:3', '1:456:4', '1:456:5'])); g.tick(16); g.BACKWARD = False; g.play(20, 5000); expect('Combo A after it', now(), (191, 13)); g.BACKWARD = True; g.play(0, 0); g.tick(80)
g.play(20, 6000); g.tick(5); g.DAMAGE = True; g.play(50, 1); expect('hit out of it: on the back, no arm', (g.PLACE, arm()), ('Chest', EMPTY)); g.DAMAGE = False; take('FLOWN'); g.tick(5); expect('his speed is his own', take('FLOWN'), [])
g.press(4); g.tick(100); g.play(20, 6000); expect('with the cane: his own', now(), (20, 6000)); g.play(0, 0); g.LOCK = False
L.execute("""imgui={tree_node=function() return true end, tree_pop=function() end, same_line=function() end, text=function() end, button=function(x) return x==PRESS end, checkbox=function(_,x) return false,x end,
  slider_float=function(_,x) return false,x end, slider_int=function(_,x) return false,x end, combo=function(_,x) return false,x end}"""); g.MENU()
g.DT = 5000; g.press(8); g.tick(5); g.play(0, 0); g.LOCK = g.BACKWARD = True; take('CALLED'); take('REQ'); take('FX'); take('SOUND'); GROUND = 'app.fsm2.player.GroundCheckCondition:evaluate'
g.B_HELD = True; g.play(20, 5000); expect('High Time', now(), (191, 33)); expect('quick at first', g.L0.speed, 1.3); g.tick(5); expect('then not', g.L0.speed, 1.0); g.B_HELD = False; g.tick(25)
expect('a tap: the slash, nobody called', (now(), take('CALLED'), take('REQ')[:2]), ((191, 33), [], ['1:450:21', '1:12051:21'])); expect('gash', 906 in take('FX'), True); expect('its sounds', take('SOUND'), [1715987554, 3076249663]); g.tick(60); g.play(0, 0); g.tick(3)
g.B_HELD = True; g.Y = 0; g.play(20, 5000); g.tick(19); expect('nobody before the strike', take('CALLED'), []); g.tick(2); expect('Griffon, and the jump', take('CALLED'), ['JumpSupport', 'action2', 'jumps2']); g.tick(1); expect('the hop', (now(), g.PLACE, hook(GROUND)), ((191, 34), 'L_WeaponHand', 'ptr0'))
push = lambda i: L.eval('HOOK["app.fsm2.player.pl0200.JumpAction:start"][%d]' % i)('own'); V_ = g.V.f; LEVER = '<moveInputMagnitude>k__BackingField'; V_[LEVER] = 0.8
expect('no steering in the hop', L.eval('HOOK["app.Player:setFreePadAddPos"][1]()'), 'skip'); push(1); expect('nor while he carries him', V_[LEVER], 0.0); push(2); expect('the stick put back', V_[LEVER], 0.8); g.GROUNDED = False
g.tick(2); g.Y = 0.82; way = []
for i in range(40):
    if i: g.tick(1)
    else: g.play(0, 1060)
    g.Y = g.GY - 2.83; way.append(g.Y); g.GY += 0.05                                     # Griffon moves on his own as well
step = [b - a for a, b in zip([0.42, 0.82] + way, [0.82] + way)]; expect('no jolt on the way up', max(abs(b - a) for a, b in zip(step, step[1:])) < 0.08, True); expect('as high as Vergil, and down again', (round(max(way), 1), way[-1] < 3.0), (3.9, True))
L0_ = now(); expect('caught', (L0_, hook(GROUND)), ((191, 35), 'own')); g.tick(20); g.Y = 3.9; g.tick(1); g.play(0, 1010); g.tick(2); expect('falls after it, blade away', (now(), g.PLACE), ((0, 1010), 'Chest')); expect('hair stays', g.HAIR, 0)
g.play(0, 1060); expect('his own double jump is his own', (now(), L.eval('HOOK["app.Player:setFreePadAddPos"][1]()')), ((0, 1060), None)); push(1); expect('with the stick', V_[LEVER], 0.8); push(2); g.GROUNDED = True; g.play(0, 0); g.tick(30); g.Y = 0
g.ROOM = 2.5; g.Y = 0; g.play(20, 5000); g.tick(24); g.Y = 0.8; low = []
for i in range(20):
    g.tick(1) if i else g.play(0, 1060)
    g.Y = g.GY - 2.83; low.append(g.Y)
expect('under a ceiling', round(max(low), 2), 1.5); g.ROOM = 5.0; g.play(0, 0); g.tick(30); g.Y = 0; take('CALLED')
g.DT = 6000; g.GROUNDED = True; take('SOUND'); g.play(20, 6000); g.tick(4); expect('full DT: slam it down', 459941015 in take('SOUND'), True); g.play(0, 1010); g.play(0, 1020); g.tick(70); g.play(0, 0); g.tick(60); g.Y = 0; g.GROUNDED = False; take('FX'); g.play(20, 5000); g.tick(22); expect('full DT: alone', (take('CALLED'), now()), (['action2'], (191, 36))); g.tick(8); expect('white hair, no aura', (g.HAIR, 909 in take('FX')), (1, False)); g.play(0, 1010); g.tick(40); expect('white as long as he is in the air', g.HAIR, 1); g.play(20, 6000); g.tick(30); expect('in an attack there too', g.HAIR, 1); g.GROUNDED = True; g.tick(10); expect('fades on the ground', 0.5 < g.HAIR < 0.7, True); g.tick(30); expect('black again', g.HAIR, 0)
g.DT = 5000; g.FREE = False; g.play(0, 0); g.play(20, 5000); g.tick(22); expect('Griffon busy: he stays', (take('CALLED'), now()), ([], (191, 33))); take('SOUND'); g.tick(10); expect('the bar up to full DT says no', (pip(5)[0], pip(4)[0]), ('STAGE', 'DEFAULT')); g.FREE = True; g.tick(80)
g.servant.f['<status>k__BackingField'] = 0; g.play(0, 0); g.play(20, 5000); g.tick(22); expect('Griffon put away: summoned', take('CALLED'), ['summon1:11', 'action2', 'jumps2']); g.play(0, 0); g.tick(40); g.LOCK = g.BACKWARD = g.B_HELD = False; g.press(4); g.tick(100)
g.press(8); g.tick(5); g.LOCK = g.FORWARD = True; g.BACKWARD = False; g.DT = 5000; take('CALLED'); take('FX'); take('SOUND'); take('REQ'); g.play(20, 5000); expect('Stinger: Shadow not yet, she would be seen', (take('CALLED'), g.L0.id), ([], 37)); g.tick(1); expect('but before the next update, with his dodge', (take('CALLED'), g.SHOWN), (['AvoidanceSupport', 'action20'], True))
mute = lambda: L.eval('oem.f.disableVFXTriggerTrack == true'); expect('the dodge may not start its own wave', mute(), True)
g.tick(1); expect('our motion in its place', now(), (191, 37)); expect('the wave', [x for x in take('FX') if x > 0], [913]); expect('her sound', 1071587432 in list(g.SOUND.values()), True)
def run(n, step=0.48):
    for _ in range(n):
        g.Z += step if g.L0.frame > 10 else 0; g.tick(1)
        if g.L0.id == 39: break
run(40); FXS = take('FX'); expect('Vergil\'s light, without his smoke, dust on the way, ended with the dash', ([x for x in FXS if abs(x) in (907, 927, 910)], FXS.count(911)), ([907, -907], 3)); f = g.Z; expect('4.2 m, then the stab', (now(), 3.8 < f < 4.8), ((191, 39), True)); expect('a small puddle, then all of her', [round(g.melt(x), 2) for x in (0, 0.335, 0.7)], [0.4, 0.7, 1.0]); HOOK_END = L.eval('HOOK["app.fsm2.enemy.em5801.Em5801MeltAnimationAction:end"][2]'); g.melt(0); HOOK_END(0); expect('her own size afterwards', g.SIZE, 1.0); g.tick(2); expect('the slime stays, his effects are on again', (-913 in take('FX'), mute()), (False, False)); expect('dash hits', take('REQ')[:2], ['1:440:10', '1:441:10']); g.tick(6); expect('stab hits', take('REQ')[-2:], ['1:442:8', '1:12043:8']); expect('speed of the stab', g.L0.speed, 1.55 if g.L0.frame < 8 else 1.0); expect('hair as it is', g.HAIR, 0); g.tick(90); g.play(0, 0); g.tick(40)
expect('after a dodge as ever', g.melt(0), None); g.play(20, 5000); g.tick(1); g.L0.frame = 10; run(2); g.dmg(); run(2); expect('hits from afar: goes on', now(), (191, 37)); g.check(); run(2); expect('meets an enemy: the stab', now(), (191, 39)); g.tick(90); g.play(0, 0); g.tick(40)
g.play(20, 5000); g.tick(1); g.L0.frame = 10; run(5, 0.02); expect('a wall: the stab', now(), (191, 39)); g.tick(90); g.play(0, 0); g.tick(40)
g.play(20, 5000); g.tick(3); g.DAMAGE = True; g.play(50, 1); g.tick(2); expect('hit out of it', (g.PLACE, mute()), ('Chest', False)); g.DAMAGE = False; g.play(0, 2420); expect('his own dodge is his own', now(), (0, 2420)); g.play(0, 0); g.tick(5)
g.TWO = True; g.Z = 0; take('REQ'); g.play(20, 5000); g.tick(1); expect('the longer wave', 914 in take('FX'), True); run(40); expect('its light a second time', [x for x in take('FX') if abs(x) == 907], [907, -907, 907, -907]); expect('level 2: farther', (now(), 5.5 < g.Z < 6.3), ((191, 39), True)); expect('and its dash hits', take('REQ')[:3], ['1:440:10', '1:841:10', '1:12045:10']); g.tick(8); expect('and its stab', take('REQ')[-2:], ['1:842:8', '1:12046:8']); g.TWO = None; g.tick(90); g.play(0, 0); g.tick(40)
g.SHADOW_HELPS = False; take('SOUND'); take('CALLED'); g.play(20, 5000); expect('no Shadow: on the spot', (now(), take('CALLED'), 'SND_DF_UI_CMN_ERROR' in take('SOUND')), ((191, 40), [], True)); g.tick(12); expect('and the stab', now(), (191, 39)); g.tick(90); g.play(0, 0); g.tick(40)
g.DT = 6000; g.play(20, 5000); g.tick(6); expect('full DT: alone, white', (now(), take('CALLED'), g.HAIR), ((191, 37), [], 1)); take('FX'); g.L0.frame = 10; g.tick(1); expect('alone: with smoke', sorted(x for x in take('FX') if x > 0), [907, 910, 911, 927]); g.L0.frame = 19; g.tick(60); expect('black again', (now(), g.HAIR), ((191, 39), 0)); g.play(0, 0); g.tick(40); g.LOCK = g.FORWARD = False; g.SHADOW_HELPS = True
no = lambda: 'SND_DF_UI_CMN_ERROR' in take('SOUND')
def flags(on, trig): g.pad.f['<buttonOnFlags>k__BackingField'] = on; g.pad.f['<buttonTriggerFlags>k__BackingField'] = trig; g.tick(1); flags_ = g.pad.f; flags_['<buttonOnFlags>k__BackingField'] = flags_['<buttonTriggerFlags>k__BackingField'] = 0; g.tick(60)
take('SOUND'); g.DT = 2900; flags(0x10000, 0x10000); expect('Nightmare without DT', no(), True); g.DT = 3000; flags(0x10000, 0x10000); expect('with', no(), False); g.DT = 900; flags(0x4001, 1); expect('Shadow on her own without DT', no(), True); flags(1, 1); expect('her attack', no(), False)
fork = L.eval('function(r) return HOOK["app.PlayerV:checkCommand"][2](r) end'); L.execute("to=sdk.to_int64; sdk.to_int64=function(x) return type(x)=='number' and x or to(x) end"); V_['<commandType>k__BackingField'] = 0x100000000000; fork(0); expect('Royal Fork without DT', no(), True); g.tick(60); fork(1); expect('with', no(), False); V_['<commandType>k__BackingField'] = 0; g.DT = 5000
g.PRESS = 'Kill Griffon'; g.servant.f['<status>k__BackingField'] = 1; g.shared.kills(); g.PRESS = None; g.tick(2); expect('killed, once', g.KILLED, '-500 dead'); g.PRESS = 'Kill Griffon'; g.shared.kills(); g.tick(2); expect('not twice', g.KILLED, '-500 dead')
# Stinger in the air
g.CB.reset(); g.DT = 5000; g.play(0, 0); g.tick(100); g.press(8); g.tick(5); g.LOCK = g.FORWARD = True; g.BACKWARD = g.B_HELD = False; g.FREE = True; g.SHADOW_HELPS = True; g.servant.f['<status>k__BackingField'] = 1; g.GROUNDED = False; g.Z = 0; g.Y = 3.0
[take(x) for x in ('CALLED', 'FX', 'REQ', 'SOUND', 'FLOWN')]; AIR_FINISH = lambda: hook(FINISH); GL = 'app.fsm2.enemy.em5800.Em5800GlideSupportAction:update'; glide = lambda: (L.eval('HOOK["%s"][1]()' % GL), g.SUP.f.Griffon.f.Glide)[1]
g.play(20, 6000); expect('not bought: his own', (now(), take('CALLED')), ((20, 6000), [])); g.play(0, 1010); g.TWO = True
def run(most=60):                                        # the game's side: frames by the motion's speed, his height by speedY
    way = []
    while now()[1] in (50, 52) and most:
        g.L0.frame += (g.L0.speed or 1.0) - 1; g.tick(1); g.Y += g.SPEED - 0.008; most -= 1; foot = (g.GX - 0.1 - 0.2, g.GY + 1.4 - (g.Y + 1.4 + 0.05), g.GZ + 0.6 - (g.Z + 0.8)); way.append((g.L0.frame, foot))
    return way
g.play(20, 6000); expect('in the air', (now(), take('CALLED'), g.L0.speed), ((191, 50), ['GlideSupport'], 1.8)); expect('Griffon is told to glide', glide(), True); expect('no finish in it', AIR_FINISH(), 'ptr0'); expect('his attack counts as one, like Vergil\'s', g.COUNT, 1); expect('nothing left of before', g.KEEPS, 0); expect('Griffon\'s poof', 'G31' in list(g.FX.values()), True)
way = run(); expect('the stab', now(), (191, 51)); expect('4 m, 0.8 up', (4.0 <= g.Z < 4.11, abs(g.Y - 3.8) < 0.12), (True, True)); held = [max(abs(a) for a in (x[1][0], x[1][2])) for x in way if x[0] > 11 and x[0] < 18]; expect('the cane stays in his claws', max(held) < 0.01, True)
expect('its own effects, colour and rest', sorted({x for x in take('FX') if isinstance(x, int) and 900 < x < 990}), [931, 951]); expect('asked for by the names of the groups in its file', sorted(set(g.GROUPS.values())), ['人_集中0_空中', '人_集中2_空中']); expect('hits of level 2', {x.split(':')[1] for x in take('REQ')}, {'440', '841', '12045'}); expect('let go', glide(), False); g.SUP.f.Griffon.f.Glide = 'his'; expect('once', glide(), 'his')
y, gy = g.Y, g.GY; g.L0.frame = 0
for _ in range(5): g.L0.frame += 0.5; g.tick(1); g.Y += g.SPEED - 0.008
z = g.Z; g.L0.frame += 0.5; g.tick(1); expect('on ahead, as Vergil', round(g.Z - z, 3), 0.1); g.STICK_L = 1.0; z = g.Z; g.L0.frame += 0.5; g.tick(1); expect('faster with the stick', 0.16 < g.Z - z < 0.166, True); g.OFF = 3.1; z = g.Z; g.L0.frame += 0.5; g.tick(1); expect('not backwards', round(g.Z - z, 3), 0.1); g.OFF = g.STICK_L = 0
expect('up in the stab', 0.3 < g.Y - y < 0.6, True); expect('Griffon flies off upwards', g.GY > gy + 0.2, True); take('FLOWN'); g.tick(5); expect('then he falls by himself', take('FLOWN'), []); expect('the stab', [x for x in take('FX') if x in (932, 952)], [932, 952]); expect('its hits', {x.split(':')[1] for x in take('REQ')}, {'842', '12046'})
g.play(0, 1010); g.tick(40); gz = g.GZ; g.tick(5); expect('on his back; Griffon is his own again', (g.PLACE, g.GZ), ('Chest', gz))
g.play(20, 6000); expect('once per jump', (now(), take('CALLED')), ((20, 6000), [])); g.play(0, 1010); L.execute('HOOK["app.Player:enemyStep"][1]{0, V}'); g.play(20, 6000); expect('enemy step: again', now(), (191, 50)); g.tick(12); g.check(); g.tick(2); expect('met someone', now(), (191, 51)); g.play(0, 1010); g.tick(40)
g.GROUNDED = True; g.tick(1); g.GROUNDED = False; g.FREE = False; g.Z = 0; g.Y = 3.0; take('CALLED'); take('REQ'); take('SOUND'); g.play(20, 6000); expect('landed, but no Griffon: on the spot', now(), (191, 52)); expect('and the sound', 'SND_DF_UI_CMN_ERROR' in take('SOUND'), True); run(); expect('stays where he is', (now(), g.Z < 0.1, round(g.Y, 1), take('CALLED')), ((191, 51), True, 3.0, [])); z = g.Z; g.L0.frame += 0.5; g.tick(1); expect('a tiny bit ahead', round(g.Z - z, 3), 0.04); y = g.Y; [(g.tick(1), setattr(g, 'Y', g.Y + g.SPEED - 0.008)) for _ in range(6)]; expect('and a tiny bit up', 0.05 < g.Y - y < 0.3, True); g.play(0, 1010); g.tick(90)
g.GROUNDED = True; g.tick(1); g.GROUNDED = False; g.DT = 6000; g.Z = 0; gz = g.GZ; take('FX'); g.play(20, 6000); run(); expect('full DT: alone, as far, white', (now(), 4.0 <= g.Z < 4.11, g.GZ, take('CALLED'), g.HAIR), ((191, 51), True, gz, [], 1)); g.play(0, 1010); g.tick(90); expect('black again', g.HAIR, 0)
g.GROUNDED = True; g.tick(1); g.GROUNDED = False; g.DT = 5000; g.FREE = True; g.servant.f['<status>k__BackingField'] = 0; g.play(20, 6000); expect('out of the tattoos', take('CALLED'), ['summon1:12']); g.DAMAGE = True; g.play(50, 1); expect('hit: let go', (glide(), g.PLACE), (False, 'Chest')); g.DAMAGE = False; g.tick(60); g.GROUNDED = True; g.LOCK = g.FORWARD = g.TWO = False; g.servant.f['<status>k__BackingField'] = 1; g.play(0, 0); g.tick(5)
# Shadow around the Stinger
g.CB.reset(); g.GROUNDED = True; g.DT = 5000; g.play(0, 0); g.tick(100); g.press(8); g.tick(5); g.LOCK = g.FORWARD = True; g.sh.f['<status>k__BackingField'] = 0; take('CALLED'); g.DRAWN = True
g.play(20, 5000); g.tick(1); expect('out of the tattoos', take('CALLED'), ['summon0:6', 'action20']); expect('not drawn at once', g.DRAWN, False); g.DRAWN = True; g.tick(1); expect('nor if the game shows her', g.DRAWN, False)
g.L0.frame = 12; g.tick(1); g.DRAWN = True; g.tick(1); expect('then it is her state\'s', g.DRAWN, True); g.sh.f['<status>k__BackingField'] = 1; g.L0.frame = 19; g.tick(1); g.L0.frame = 99; g.tick(2); expect('the stab', now(), (191, 39))
F = lambda: (g.ST.f.NormalAttackReserve, g.ST.f.NormalAttackStart); L.execute('SM={b=10,i=2,f=20}'); g.tick(1); expect('still melting: nothing', F(), (None, None)); L.execute('HOOK["app.fsm2.enemy.em5801.Em5801MeltAnimationAction:end"][2](0)')
g.SM.f = 5; g.tick(1); expect('not yet', F(), (None, None)); g.SM.f = 14; g.tick(1); expect('remembers', F(), (True, False)); g.SM.f = 30; g.tick(1); expect('lands: attacks', (F(), g.ST.f.CommandAttackStart), ((False, True), True)); g.SM.b = 0; g.tick(10); g.SM.b = 10; g.SM.f = 14; g.tick(1); expect('her next motion is her own', F(), (False, True)); g.LOCK = g.FORWARD = False; g.play(0, 0); g.tick(60)
# Nero's Aerial Combo and Roulette Spin
g.CB.reset(); g.DT = 5000; g.play(0, 0); g.tick(100); g.press(8); g.tick(5); g.GROUNDED = False; g.Z = 0; g.COUNT = 4; [take(x) for x in ('CALLED', 'FX', 'REQ', 'SOUND', 'FLOWN')]
VEC = L.eval('function(x, z) HAD = Vector3f.new(x, 0, z) end')
def swing(upto, had=(0, 0)):                             # V's attack begins, its frames run to `upto`; how far up or down he has come
    g.COUNT += 4; VEC(*had); y = g.Y; g.play(20, 6000); n = now(); g.Y += (g.SPEED - 0.008) if n[0] == 191 else 0
    while g.L0.frame < upto: g.tick(1); g.Y += g.SPEED - 0.008
    return n, round(g.Y - y, 2)
g.AERIAL = False; expect('not bought: his own', swing(5)[0], (20, 6000)); g.play(0, 1010); g.AERIAL = True; g.COUNT = 0; take('REQ'); take('SOUND')
n, y = swing(26, (0.3, 0.6)); expect('first swing, level', (n, abs(y) < 0.05, g.COUNT), ((191, 60), True, 1)); expect('a third of what V keeps', abs(g.KEEPS - (0.9 - 26 * 0.0003 * 1.342) / 3) < 0.01, True); expect('his hits, from his own file', take('REQ'), ['2:65:16', '2:65:17', '2:65:18', '2:64:18', '2:65:19', '2:64:19']); expect('sounds, voice', take('SOUND'), [2124597612, 3438663417]); expect('the arc', 941 in take('FX'), True); expect('no finish in it', hook(FINISH), 'ptr0'); expect('black', g.HAIR, 0)
n, y = swing(22); expect('second sinks', (n, abs(y + 0.04 + 22 * 0.039) < 0.06), ((191, 61), True)); expect('no flash', 'SND_DF_UI_CMN_ERROR' in take('SOUND'), False)
n, y = swing(27); expect('third sinks; the game adds its own', (n, abs(y + 0.07 + 27 * 0.039) < 0.06), ((191, 62), True)); n, y = swing(40); expect('again, sinking at once', (n, y < -1.4), ((191, 60), True)); expect('too late for the second', swing(5)[0], (191, 60)); g.play(0, 1010); g.tick(5); expect('on his back', g.PLACE, 'Chest')
L.execute('HOOK["app.Player:enemyStep"][1]{0, V}'); expect('enemy step: level again', abs(swing(26)[1]) < 0.05, True); swing(33); take('SOUND'); expect('a pause, Roulette not bought: the third', (swing(5)[0], 'SND_DF_UI_CMN_ERROR' in take('SOUND')), ((191, 62), False)); g.play(0, 1010); g.ROULETTE = True
swing(26); swing(33); take('SOUND'); expect('bought, but no full DT: the third, and no', (swing(5)[0], 'SND_DF_UI_CMN_ERROR' in take('SOUND')), ((191, 62), True)); g.play(0, 1010); g.DT = 6000
expect('full DT: level', [abs(swing(x)[1]) < 0.15 for x in (26, 22, 27)], [True] * 3); expect('white', g.HAIR, 1); swing(26); swing(33); take('REQ'); take('FX'); take('SOUND'); n, y = swing(30); expect('Roulette rises 2 m', (n, abs(y - 2.0) < 0.1), ((191, 63), True))
expect('its hits', take('REQ'), ['2:%d:%d' % (i, f) for i, a in ((69, 10), (70, 17), (71, 24)) for f in range(a, a + 3)]); expect('whirl, grunt', (944 in take('FX'), {3596298276, 1415886990} <= set(take('SOUND'))), (True, True))
g.tick(6); take('REQ'); expect('out of it: half a metre up, before the strike', abs(swing(16)[1] - 0.35) < 0.08, True); swing(20); expect('with Roulette: all the DT', {x.split(':')[1] for x in take('REQ')} <= {'112', '64', '113', '68'}, True); g.play(0, 1010); swing(26); swing(33); take('SOUND'); expect('once per jump: the third, without a no', (swing(5)[0], 'SND_DF_UI_CMN_ERROR' in take('SOUND')), ((191, 62), False)); g.GROUNDED = True; g.tick(60); expect('black on the ground', g.HAIR, 0); g.play(0, 0); g.GROUNDED = False
swing(26); swing(33); expect('landed: again', swing(5)[0], (191, 63)); g.play(0, 1010); swing(26); g.DT = 5000; expect('full DT, and then not: sinks', swing(22)[1] < -0.8, True); g.play(0, 1010)
g.NEAR = True; expect('weakened near: his own', swing(3)[0], (20, 6000)); g.NEAR = False; g.play(0, 1010); g.LOCK = g.BACKWARD = True; swing(26); expect('Helm Breaker still', now(), (191, 30)); g.LOCK = g.BACKWARD = False; g.play(0, 1010); swing(20); g.DAMAGE = True; g.play(50, 1); expect('hit out of it', g.PLACE, 'Chest'); g.DAMAGE = False; g.GROUNDED = True; g.AERIAL = g.ROULETTE = False; g.play(0, 0); g.tick(60); g.MENU()
errors = [x for x in g.LOG.values() if 'error' in x]; expect('errors', errors, [])
# the two combos that begin with the cane
g.CB.reset(); g.LOCK = g.FORWARD = g.BACKWARD = g.SECOND = False; g.GROUNDED = True; g.DT = 5000; g.DAMAGE = False; g.NEAR = False; g.play(0, 0); g.tick(100); g.press(8); g.tick(5); take('REQ'); take('CANE'); take('SOUND'); take('FX')
def to(frame): g.tick(frame - int(g.L0.frame))
g.play(20, 5000); expect('the cane first, the blade stays on the back', (now(), take('CANE'), g.PLACE), ((191, 13), [1], 'Chest')); to(16); g.play(20, 5000); expect('and again', (now(), take('CANE'), g.PLACE), ((191, 14), [2], 'Chest'))
to(27); expect('no hits of the blade so far', take('REQ'), []); g.play(20, 5000); expect('at once: the Scudo\'s first swing', now(), (191, 15)); to(3); expect('and in the hand that has reached it', g.PLACE, 'L_WeaponHand'); expect('its own time', g.L0.speed, 1.0); to(12); expect('no hit in the wind-up', take('REQ'), []); to(26); expect('its hits, of Nero\'s file', sorted({x.rsplit(':', 1)[0] for x in take('REQ')}), ['2:32', '2:33'])
for n, i, hits, end in (('the second', 16, ['2:34', '2:35'], 26), ('the third', 17, ['2:30', '2:31'], 23), ('the last', 44, ['2:36', '2:37'], 86)): g.play(20, 5000); to(end); expect(n, (now(), sorted({x.rsplit(':', 1)[0] for x in take('REQ')}), g.PLACE), ((191, i), hits, 'L_WeaponHand'))
expect('of effects only the bent air of the last blow; no flash without a pause', [x for x in take('FX') if 940 < x < 990], [967]); expect('sounds', take('SOUND'), [3438663417, 3664727337, 3438663417, 3076249663, 1415886990, 3569142403]); g.play(20, 5000); expect('from the top, the blade still in hand', (now(), g.PLACE), ((191, 13), 'L_WeaponHand')); to(10); expect('and then on the back', g.PLACE, 'Chest')
g.play(0, 0); g.tick(60); g.play(20, 5000); to(16); g.play(20, 5000); to(27); g.play(20, 5000); to(37); g.play(20, 5000); expect('pressed late: over from where he is, more softly', (now(), g.L0.blend), ((191, 16), 8.0)); to(51); g.play(20, 5000); expect('too late: from the top', now(), (191, 13)); g.play(0, 0); g.tick(60)
g.play(0, 0); g.tick(60); take('FX'); take('REQ'); take('SOUND'); g.play(20, 5000)
g.play(0, 7); g.tick(1); expect('jumps out of it', (g.PLACE, arm()), ('Chest', EMPTY)); g.play(0, 0); g.play(20, 5000); to(16); g.play(20, 5000); to(45); g.play(20, 5000); expect('a pause, Combo B not bought', now(), (191, 15)); to(45); g.play(0, 5); expect('walks out: the arm goes on', arm(), (191, 25)); g.tick(70); expect('done', (g.PLACE, arm()), ('Chest', EMPTY))
g.play(0, 0); g.tick(60); take('FX'); take('SOUND'); g.play(20, 5000); to(16); g.play(20, 5000); to(40); expect('Combo B not bought: no flash', ([x for x in take('FX') if x == 965], 3796313100 in take('SOUND')), ([], False)); g.play(0, 0); g.tick(60)
g.SECOND = True; g.play(20, 5000); to(16); g.play(20, 5000); to(33); g.play(20, 5000); expect('no pause: A', now(), (191, 15)); g.play(0, 0); g.play(20, 5000); to(16); g.play(20, 5000); take('SOUND'); take('FX'); to(33); a = 3796313100 in take('SOUND'), [x for x in take('FX') if x == 965]; to(35); expect('the flash as the pause is over, with its sound', (a, [x for x in take('FX') if x == 965], 3796313100 in take('SOUND')), ((False, []), [965], True)); g.play(20, 5000); expect('a pause: B', now(), (191, 10)); to(47); g.play(20, 5000); to(59); g.play(20, 5000); expect('its thrust', now(), (191, 12)); to(70); g.play(20, 5000); expect('and the cane', now(), (191, 13))
to(4); g.press(4); g.tick(2); expect('weapon switched during the cane: at once', g.shared.mirage, False); g.play(0, 0)
g.CB.reset(); g.tick(100); g.press(8); g.tick(5)
def late(*steps):                                        # attacks at these frames, each of the motion before
    g.play(0, 0); g.play(20, 5000)
    for f in steps: to(f); g.play(20, 5000)
    return now()[1]
expect('too late after the cane', (late(16, 53), late(16, 56)), (10, 13)); expect('after the Scudo\'s', (late(16, 27, 45), late(16, 27, 54), late(16, 27, 30, 53)), (16, 13, 13)); expect('after Vergil\'s: until the blade is on his back', (late(16, 40, 117), late(16, 40, 121), late(16, 40, 47, 115)), (11, 13, 13))
g.CB.reset(); g.play(0, 0); g.tick(100); g.press(8); g.tick(5); late(16, 40); expect('Combo B: on the back', (now(), g.PLACE), ((191, 10), 'Chest')); to(3); expect('then drawn', g.PLACE, 'L_WeaponHand'); to(47); g.play(20, 5000); expect('and kept', (now(), g.PLACE), ((191, 11), 'L_WeaponHand'))
# Million Stab
def fresh(dt=5000, mill=True):
    g.CB.reset(); g.DT = 5000; g.MILLION = mill; g.TWO = False; g.GROUNDED = True; g.B_HELD = False; g.LOCK = g.FORWARD = g.BACKWARD = False; g.play(0, 0); g.tick(100); g.press(8); g.tick(5); g.DT = dt; [take(x) for x in ('FX', 'SOUND', 'REQ', 'CALLED')]
def mash(times, every=8, first=4, dt=5000, mill=True, skill=True, last=70):      # Combo B's second swing, B tapped so many times, every so many frames from this one on; the swings seen, where it changed, DT
    fresh(5000, mill); L.execute('L0={bank=191,id=10,frame=44}'); g.tick(1); g.B_HELD = True; g.play(20, 5000); assert now()[1] == 11, now(); g.DT = dt; seen = {}
    for _ in range(last):
        f = g.L0.frame; k, r = divmod(f - first, every); g.B_HELD = 0 <= k < times and r < every / 2 or f < 2; new = g.B_HELD and r == 0 and 43 <= f <= 58
        if new: g.ASKED = True
        if f >= 58 and getattr(g, 'ASKED', False) and now()[1] == 11: g.ASKED = False; g.play(20, 5000)      # the game's own: the next swing
        else: g.tick(1)
        seen.setdefault(now()[1], f)
        if now()[1] == 18: break
    g.ASKED = False; return list(seen), seen.get(18), g.DT
def thrust(held=True, dt=5000, mill=True):               # Combo B to Million Stab, or to its thrust
    if held and dt >= 1000 and mill: mash(6, every=7, dt=dt); g.B_HELD = False; assert now()[1] == 18, now(); return
    fresh(dt, mill); L.execute('L0={bank=191,id=11,frame=58}'); g.tick(1); g.play(20, 5000)
def stabs(tap=False, most=400):                          # until the last blow: frames of 18, with or without tapping
    n = 0
    while now()[1] == 18 and n < most: g.B_HELD = tap and n % 10 < 3; g.tick(1); n += 1
    return n
thrust(False); g.tick(30); expect('a short press: the thrust, with the strong grunt', (now(), 1415886990 in take('SOUND'), g.DT), ((191, 12), True, 5000))
thrust(mill=False); g.tick(30); expect('not bought: the thrust', (now(), g.DT), ((191, 12), 5000))
r = mash(6, every=7); expect('tapped six times in the second swing: Million Stab, after its last hit', (r[0], 46 <= r[1] <= 48, r[2]), ([11, 18], True, 4000)); expect('five times: the thrust', mash(5, every=11)[0], [11, 12])
expect('six a second are enough', mash(6, every=10, first=6)[0], [11, 18]); expect('too slow', mash(6, every=12)[0], [11, 12]); expect('not bought', mash(6, every=7, mill=False)[0::2], ([11], 5000)); expect('never', mash(0)[0], [11])
L.execute('DT=5000'); r = mash(6, every=7, dt=900); expect('under one bar: nothing, and the bars say no', (r[0], r[2], no()), ([11], 900, True))
thrust(); take('REQ'); g.B_HELD = False
stabs(); hits = [x for x in take('REQ') if ':482:' in x]; expect('three rounds', len({int(x.split(':')[2]) for x in hits}), 16); expect('then the last blow', (now(), g.L0.speed), ((191, 19), 1.8)); fx = take('FX')
expect('flurry: one at a time, coloured and plain, ended', (fx.count(933), fx.count(-933), fx.count(953), fx.count(-953)), (4, 4, 4, 4)); g.tick(40); r = take('REQ'); expect('its hits', ('1:483:32' in r, sum(':482:' in x for x in r)), (True, 6))
expect('voice and thrust', (32037752 in take('SOUND'), {901, 921, 902, 922, 904, 949, 950} <= set(take('FX'))), (True, True)); g.tick(50); g.play(0, 5); g.tick(12); expect('sheathed', (g.PLACE, arm()[1]), ('Chest', 29)); g.tick(40); expect('arm let go', arm(), EMPTY)
thrust(); n = stabs(True); expect('tapping in Combo B: seven rounds', (round((n - 24) / 16), now()), (7, (191, 19)))
thrust(dt=1000); expect('the last bar may go', (now(), g.DT), ((191, 18), 0)); stabs(); expect('the blade stays until it is over', g.shared.mirage, True); g.tick(90); g.play(0, 0); g.tick(60); expect('then it goes', g.shared.mirage, False)
def sting(hold, tap=False, near=False, shadow=True):
    fresh(); g.SHADOW_HELPS = shadow; g.sh.f['<status>k__BackingField'] = 1; g.LOCK = g.FORWARD = True; g.Z = 0; g.B_HELD = True; g.play(20, 5000); n = 0
    while now()[1] in (37, 40, 2420) and n < 60:
        n += 1; g.B_HELD = n < hold
        if now()[1] == 37: g.L0.frame += (g.L0.speed or 1) - 1
        if near and g.L0.frame > 10: g.check()
        g.Z += 0.48 if g.L0.frame > 10 else 0; g.tick(1)
    return now()[1], n
expect('Stinger, let go: the stab', sting(8)[0], 39); far = sting(99); expect('held: Million Stab, bar paid, light ended', (far[0], g.DT, take('FX').count(-907) > 0), (18, 4000, True)); n = stabs(True); expect('fourteen rounds', (round((n - 24) / 16), now()), (14, (191, 19)))
a, b = sting(7, near=True), sting(99, near=True); expect('right before him: a tap is the stab, a little later than at once', (a[0], b[0], b[1] - a[1] <= 4), (39, 18, True)); expect('on the spot as well', sting(99, shadow=False)[0], 18)
g.tick(15); g.DAMAGE = True; take('FX'); g.play(50, 1); expect('hit out of it: on his back, the flurry over', (g.PLACE, -933 in take('FX')), ('Chest', True)); g.DAMAGE = False; g.play(0, 0)
thrust(); g.tick(15); take('FX'); g.play(0, 1000); expect('jumps out of it', (g.PLACE, -933 in take('FX')), ('Chest', True))
thrust(); stabs(); one = take('SOUND'); thrust(); stabs(); two = take('SOUND'); expect('its two lines in turn', [sorted(x for x in (a) if x in (32037752, 3841313966)) for a in (one, two)] in ([[32037752], [3841313966]], [[3841313966], [32037752]]), True)
# --- Round Trip ---
L.execute("""RAWB = false      -- what the player does; the pad's own fields, as PadInput.update sees them, and what the game gets for the cane's button
  local was = tick; local prev = false
  function tick(n) for i=1,n or 1 do
    pad.f['<padButton>k__BackingField']=RAWB and 64 or 0; pad.f['<padButtonDown>k__BackingField']=RAWB and not prev and 64 or 0; pad.f['<padButtonUp>k__BackingField']=prev and not RAWB and 64 or 0; prev=RAWB
    HOOKD['app.PadInput:checkButton'][1]{nil, pad, 64, 4096}; local h=HOOKT['app.PadInput:checkButton']; h[1]{nil, pad, 64, 4096}; GOT=pad.f['<padButton>k__BackingField']~=0; EDGE=pad.f['<padButtonDown>k__BackingField']~=0; h[2]('r'); assert(pad.f['<padButton>k__BackingField']==(RAWB and 64 or 0))
    B_HELD=GOT; pad.f['<padButton>k__BackingField']=(RAWB and 64 or 0); pad.f['<buttonOnFlags>k__BackingField']=DPAD; if EDGE then PRESSES=PRESSES+1; if TAKES then L0={bank=20,id=GROUNDED and 5000 or 6000,frame=0} end end; was(1) end end
  function press(x) DPAD=0x100; tick(1); DPAD=0; tick(2) end
  PRESSES, TAKES, DPAD = 0, true, 0""")
def fresh(**k):
    g.Y = 0; g.RAWB = False; g.LOCK = g.FORWARD = g.BACKWARD = g.NEAR = g.DAMAGE = False; g.MILLION = g.SECOND = g.AERIAL = False; g.TRIPS = True; g.GROUNDED = True; g.tick(5); g.play(0, 0); g.tick(80); g.DT = 5000
    for a, x in k.items(): setattr(g, a, x)
    if not g.shared.mirage: g.press(8); g.play(0, 0); g.tick(120)
    g.tick(5); g.PRESSES = 0; [take(x) for x in ('FX', 'SOUND', 'SAID', 'REQ')]
def hold(n): g.RAWB = True; g.tick(n); g.RAWB = False
g.press(4); g.tick(200); fresh(); g.TRIPS = False; hold(10); expect('not bought: on the press, as before', (g.PRESSES, now()), (1, (191, 13)))
fresh(); g.RAWB = True; g.tick(10); expect('held: nothing yet', (g.PRESSES, now()[0]), (0, 0)); g.RAWB = False; g.tick(2); expect('let go early: the first swing', (g.PRESSES, now()), (1, (191, 13)))
g.tick(40); g.RAWB = True; g.tick(1); expect('in the combo: on the press', g.PRESSES, 2); g.RAWB = False; g.tick(1)
fresh(LOCK=True, FORWARD=True); g.RAWB = True; g.tick(3); expect('lock-on with a direction: at once', (g.PRESSES, now()[1] in (37, 40)), (1, True))
fresh(NEAR=True); g.RAWB = True; g.tick(3); expect("a weakened enemy near: V's finish, at once", (g.PRESSES, now()), (1, (20, 5000)))
fresh(); g.RAWB = True; g.tick(44); expect('not yet', take('FX'), []); g.tick(3); expect('it glows', (take('FX'), take('SOUND')), ([4], [4001776391, 1444191021])); g.tick(60); expect('and waits', g.PRESSES, 0)
g.RAWB = False; g.tick(2); expect('let go: the throw', now(), (191, 1)); expect('glow off', (take('FX'), take('SOUND')), ([-4], [1152089220])); dt = g.DT; g.tick(40); expect('still in the hand', (g.SHELL, g.DT, g.PLACE), (None, dt, 'L_WeaponHand'))
L.execute('L0.frame=52'); g.tick(5); S = g.SHELL; expect('gone, for a bar', (S is not None, g.DT, g.SEEN[len(g.SEEN)]), (True, dt - 1000, False)); expect('from the chest, on the ground', (S.air, S.pos.y > 1), (None, True))
fx = take('FX'); expect('turning: blue coloured, the rest not', [x for x in fx if str(x)[0] == 'T'], ['T0*', 'T2']); expect('seen once coloured', S.drawn, True); expect('no colour left on it', g.shared.tinted[S.key], None)
H = L.eval('''function(list) local act=obj{get_cachedShell=SHELL.o}; act.f.colIndexListLevel0=obj{get_Count=#list, get_Item=function(i) return list[i+1] end}; local h=HOOKT['app.fsm2.shell.SetRequestColliderConcentRateSwitch:update']; h[1]{nil,act}; h[2](0) end'''); H(L.table(0, 10)); expect('its hits, by the lowest concentration', take('REQ'), ['T0', 'T10'])
dmg = L.eval('''function(dying) local d=obj{get_AttackHitController=SHELL.hc}; d.f.Damage=7; HOOKT['app.HitController:damageProc'][1]{nil, obj{isStateDying=dying}, d}; return d.f.Damage end'''); expect('hits, and spares the weakened', (dmg(False), dmg(True)), (7, 0.0))
g.play(0, 0); g.tick(30); expect('it stays out, he walks', (g.shared.mirage, g.SEEN[len(g.SEEN)]), (True, False)); g.PRESSES = 0; g.RAWB = True; g.tick(2); expect('B calls it, on the press', (g.PRESSES, now(), take('SAID')), (1, (191, 3), ['Return'])); g.RAWB = False; take('SOUND')
S.node = 'Move.new state 4FD5A640'; g.tick(1); S.valid = False; g.tick(2); fx = take('FX'); expect('back in his hand, the arm puts it away', (g.PLACE, g.SEEN[len(g.SEEN)], 'T3*' in fx, 11 in fx, 0 in fx, arm()), ('L_WeaponHand', True, True, True, True, (191, 41)))
take('SOUND'); g.tick(10); expect('not heard yet', 3569142403 in take('SOUND'), False); g.tick(8); expect('its sound', 3569142403 in take('SOUND'), True); g.play(0, 5); expect('walks on, the arm as well', (g.PLACE, arm()), ('L_WeaponHand', (191, 41))); g.tick(30); expect('on his back', g.PLACE, 'Chest'); g.tick(20); expect('arm let go', arm(), EMPTY); g.play(191, 3)
L.execute('L0.frame=36'); g.tick(3); g.RAWB = True; g.tick(20); expect('out of the call: held again', (g.PRESSES, g.L0.id), (1, 3)); g.RAWB = False
def thrown(**k):
    fresh(**k); hold(50); g.tick(2); L.execute('L0.frame=%d' % (52 if g.GROUNDED else 17)); g.tick(6); g.play(0, 0); g.tick(3); return g.SHELL
S = thrown(); expect('thrown', (S.valid, g.SEEN[len(g.SEEN)]), (True, False)); g.press(4); expect('changed to the cane meanwhile: it stays out', (g.shared.mirage, S.valid, g.DESTROYED), (False, True, g.DESTROYED)); d = g.DESTROYED; g.tick(30)
g.L0.bank, g.L0.id = 20, 5000; g.tick(1); expect('B is the cane then', (now(), take('SAID')), ((20, 5000), [])); S.valid = False; g.tick(2); expect('back too late: it vanishes', (g.DESTROYED, g.shared.mirage), (d + 1, False))
S = thrown(); g.press(4); g.tick(5); g.press(8); S.valid = False; g.tick(2); expect('changed back in time: it is there', (g.shared.mirage, g.SEEN[len(g.SEEN)]), (True, True))
S = thrown(DT=1000); expect('the last bar', g.DT, 0); g.tick(50); expect('still out', S.valid, True); g.play(20, 5000); expect('and B calls it', now(), (191, 3)); d = g.DESTROYED; S.valid = False; g.tick(2); expect('no bar left: it vanishes', g.DESTROYED, d + 1)
fresh(GROUNDED=False); g.Y = 3; hold(50); g.tick(2); expect('in the air', now(), (191, 2)); take('FLOWN'); g.tick(15); L.execute('L0.frame=17'); g.tick(6); expect('stops after 2 m there', g.SHELL.air, True); expect('he hovers', set(round(x, 4) for x in take('FLOWN')), {0.008})
L.execute('L0.frame=50'); g.tick(1); take('FLOWN'); g.tick(5); expect('then falls', take('FLOWN'), []); g.play(0, 1010); g.tick(5); g.RAWB = True; g.tick(1); g.RAWB = False; g.tick(1); expect('called in the air', now(), (191, 4)); g.SHELL.valid = False; g.tick(3)
fresh(); hold(50); g.TAKES = False; g.tick(40); g.TAKES = True; g.RAWB = True; g.tick(3); g.RAWB = False; g.tick(3); expect('a throw the game did not take is forgotten', now(), (191, 13))
fresh(); g.RAWB = True; g.tick(50); g.DAMAGE = True; g.tick(1); take('FX'); g.DAMAGE = False; g.RAWB = False; g.tick(5); expect('hit meanwhile: nothing', (g.PRESSES, now()[0]), (0, 0))
def back(): S = thrown(); take('SOUND'); S.valid = False; g.tick(3)
back(); expect('comes back by itself: the same', (g.PLACE, arm()), ('L_WeaponHand', (191, 41))); g.DAMAGE = True; g.tick(2); expect('hit meanwhile: on his back', (g.PLACE, arm()), ('Chest', EMPTY)); g.DAMAGE = False
back(); g.tick(20); g.RAWB = True; g.tick(2); g.RAWB = False; g.tick(3); expect('a swing meanwhile', (now()[0], arm(), g.PLACE), (191, EMPTY, 'Chest'))
# held on in a swing, as Vergil's
def drawn_():                                             # through the cane's two hits, about to draw the blade
    fresh(SECOND=True); hold(5); g.tick(3); assert now()[1] == 13, now(); g.tick(15); hold(2); g.tick(2); assert now()[1] == 14, now(); g.L0.frame = 50; g.tick(2)
drawn_(); g.RAWB = True; g.tick(3); expect('Combo B, B held on', now(), (191, 10)); take('FX'); g.TAKES = False; g.tick(55); expect('loads from 20 on', (4 in take('FX'), now()[1]), (False, 10)); g.tick(10); expect('glows', (4 in take('FX'), now()[1]), (True, 10))
g.RAWB = False; g.tick(2); expect('let go: thrown out of the swing', (now(), g.L0.blend), ((191, 1), 8.0)); g.TAKES = True
drawn_(); g.RAWB = True; g.tick(30); g.RAWB = False; g.tick(5); expect('let go too early: goes on', now(), (191, 10))
fresh(LOCK=True, FORWARD=True); g.TAKES = True; g.RAWB = True; g.tick(60); expect('held into Stinger: nothing loads', 4 in take('FX'), False); g.RAWB = False; g.tick(3)
fresh(LOCK=True, BACKWARD=True); g.RAWB = True; g.tick(3); g.TAKES = False; expect('High Time', now(), (191, 33)); g.tick(70); expect('loads in it', 4 in take('FX'), True); g.RAWB = False; g.tick(3); g.TAKES = True
fresh(GROUNDED=False, AERIAL=True); g.Y = 3; hold(5); g.tick(3); expect('Aerial Combo', now(), (191, 60)); g.L0.frame = 27; g.tick(2); g.RAWB = True; g.tick(2); expect('its next, on the press', now(), (191, 61)); g.TAKES = False; g.tick(70); expect('loads', 4 in take('FX'), True); g.JUMPS = None; g.RAWB = False; g.tick(2); expect('thrown in the air', now(), (191, 2)); g.TAKES = True
S = thrown(); g.CB.reset(); expect('script reset: it is deleted', 'Delete' in take('SAID'), True)
expect('no errors', [x for x in g.LOG.values() if 'UBW trip' in x and 'error' in x], [])
# --- Drive ---
L.execute('''WAVES, MADE, PAID_AT = {}, 0, nil; AIM=nil; shared.lockTarget=function() if AIM then return 1, AIM end end; local single=sdk.get_managed_singleton
  sdk.get_managed_singleton=function(t) if t~='app.ShellManager' then return single(t) end
    return obj{createShell=function(p,pos,rot,v,n) local W={valid=true, pos=pos, rot=rot, n=n, fx={}, hc=obj{}}; MADE=MADE+1; WAVES[MADE]=W
      local go=obj{getComponent=function(c) return obj{requestEffectFromFsm=function(c,id) assert(c==1); if LATE then LATE=false; return nil end W.fx[#W.fx+1]=id..(shared.tinted[W.key] and '*' or ''); return obj{} end} end}; W.key=go:get_address()
      W.o=obj{get_GameObject=go, get_Valid=function() return W.valid end, get_isDelete=function() return not W.valid end, get_cachedHitController=W.hc, registRequestCollider=function(id) REQ[#REQ+1]='W'..id end, setChargeLevel=function(m,l) assert(m==false); W.level=l end}; return W.o end} end
  function ahead(q) local x,y,z=0,0,1; local w,a,b,c=q.w,q.x,q.y,q.z; local tx,ty,tz=2*(b*z-c*y),2*(c*x-a*z),2*(a*y-b*x); return x+w*tx+b*tz-c*ty, y+w*ty+c*tx-a*tz, z+w*tz+a*ty-b*tx end
  function over(q) local x,y,z=0,1,0; local w,a,b,c=q.w,q.x,q.y,q.z; local tx,ty,tz=2*(b*z-c*y),2*(c*x-a*z),2*(a*y-b*x); return x+w*tx+b*tz-c*ty, y+w*ty+c*tx-a*tz, z+w*tz+a*ty-b*tx end''')
LEVER_ = '<leverStatusL>k__BackingField'
def flick(back=3, rest=3, press=True, again=True):       # the stick from the middle back for so many frames, then forward, then B
    g.LOCK = True; g.BACKWARD = True; g.pad.f[LEVER_] = 1 if again else 2; g.tick(1); g.pad.f[LEVER_] = 2; g.tick(back - 1); g.BACKWARD = False; g.FORWARD = True; g.tick(rest)
    if press: g.RAWB = True; g.tick(3); g.RAWB = False; g.tick(1)
g.DRIVES = g.SHADOW_HELPS = True; fresh(); flick(); expect('Drive', (now(), g.L0.blend), ((191, 38), 4.0))
fresh(); flick(back=9, rest=9); expect('as slow as Vergil may', now(), (191, 38)); fresh(); flick(back=12); expect('back held, as for High Time: Stinger', now()[1], 37); fresh(); flick(rest=13); expect('forward held: Stinger', now()[1], 37)
fresh(); flick(again=False); expect('the stick did not come from the middle: Stinger', now()[1], 37); g.DRIVES = False; fresh(); flick(); expect('not bought: Stinger', now()[1], 37); g.DRIVES = True
fresh(); flick(); g.tick(3); g.LOCK = g.FORWARD = False; take('REQ'); take('SOUND'); dt = g.DT; g.MADE = 0; L.execute('WAVES={}; AIM={x=0,y=1.4,z=10}')
while g.L0.frame < 23: g.tick(1)
expect('nothing yet', (g.MADE, g.DT), (0, dt)); expect('the blade hits', take('REQ')[0], '1:489:22'); expect('his speed', g.L0.speed, 1.8)
while g.L0.frame < 27: g.tick(1)
W = g.WAVES[1]; expect('the first wave, for a bar', (g.MADE, g.DT, W.n), (1, dt - 1000, 0)); x, y, z = L.eval('{ahead(WAVES[1].rot)}').values(); expect('level, straight ahead', (round(x, 3), round(y, 3), round(z, 3)), (0.0, 0.0, 1.0))
x, y, z = L.eval('{over(WAVES[1].rot)}').values(); expect('rolled 20 degrees, mirrored', round(math.degrees(math.atan2(x, y)), 1), 20.0); expect('its effect, tinted', list(W.fx.values()), ['0*']); expect('no colour left on it', g.shared.tinted[W.key], None)
L.execute('''local act=obj{get_cachedShell=WAVES[1].o}; act.f.colIndexListLevel0=obj{get_Count=1, get_Item=function() return 0 end}; local h=HOOKD['app.fsm2.shell.SetRequestColliderConcentRateSwitch:update']; h[1]{nil,act}; h[2](0)'''); expect('its hit', 'W0' in take('REQ'), True)
dmg = L.eval('''function(dying, of) local d=obj{get_AttackHitController=of and WAVES[1].hc or obj{}}; d.f.Damage=80; HOOKD['app.HitController:damageProc'][1]{nil, obj{isStateDying=dying}, d}; return d.f.Damage end'''); expect('hits, spares the weakened, and no business of others', (dmg(False, True), dmg(True, True), dmg(True, False)), (80, 0.0, 80))
L.execute('AIM={x=0,y=9,z=10}; LATE=true'); g.press(4)
while g.L0.frame < 49: g.tick(1)
expect('the second, also when he changes to the cane meanwhile', (g.MADE, g.DT, g.WAVES[2].n), (2, dt - 1000, 1)); x, y, z = L.eval('{ahead(WAVES[2].rot)}').values(); expect('aimed up by 15 degrees at most', round(math.degrees(math.asin(y)), 1), 15.0)
expect('its effect a frame later, if not at once', list(g.WAVES[2].fx.values()), ['0*']); s_ = take('SOUND'); expect('sounds', s_.count(1678330133), 2); g.tick(3); expect('then the blade goes', g.shared.mirage, False); g.play(0, 0); g.tick(100)
fresh(); flick(); g.tick(60); g.LOCK = g.FORWARD = False; g.play(0, 0); g.RAWB = True; g.tick(2); g.RAWB = False; g.tick(3); expect('the next press is none', now(), (191, 13))
fresh(); g.DT = 1400; flick(); g.tick(50); expect('the last bar', g.DT, 400); expect('the blade is still there', g.shared.mirage, True); g.LOCK = g.FORWARD = False; g.play(0, 0); g.tick(90); expect('and goes after the move', g.shared.mirage, False)
# --- Over Drive ---
def overdrive(at=50, hold=0, dt=5000, bought=True, takes=False, after=0):      # Drive, then B pressed anew at that frame of it and held so many frames after the loop began; the swings seen
    fresh(); g.OVERS = bought; g.DT = dt; flick(); g.LOCK = g.FORWARD = False; g.TAKES = False; seen = []      # takes: the game starts V's attack on any press it is told of, once Over Drive is on
    while g.L0.frame < at and now()[1] == 38: g.tick(1)
    g.RAWB = True; loop = None; n = 0
    while n < 900:
        g.tick(1); n += 1; i = now()[1]
        if not seen or seen[-1] != i: seen.append(i)
        if takes and i == 45: g.TAKES = True
        if i == 46 and loop is None: loop = n
        if loop is not None and n - loop >= hold: g.RAWB = False
        if i not in (38, 45, 46, 47): break
        if i == 47 and g.L0.frame > 40 + after: break
    g.RAWB = False; g.TAKES = True; return seen
g.MADE = 0; L.execute('WAVES={}'); take('SOUND'); seen = overdrive(hold=250); W = g.WAVES[g.MADE]; snd = take('SOUND')
expect("his charge's sounds: begun once, ended once", (snd.count(1535384810), snd.count(407841494), snd.index(1535384810) < snd.index(407841494)), (1, 1, True))
expect('Drive, start, loop, release', [x for x in seen if x in (38, 45, 46, 47)], [38, 45, 46, 47]); expect('the third level: its effect, its glows on the blade', (W.level, list(W.fx.values())), (3, ['9*']))
fx = take('FX'); expect('glows 1, 2, 3, each ended', [x for x in fx if x in (1, 2, 3, -1, -2, -3)], [1, -1, 2, -2, 3, -3])
x, y, z = L.eval('{over(WAVES[MADE].rot)}').values(); expect('rolled 90, mirrored (as Drive: -20 measures 20)', round(math.degrees(math.atan2(x, y)), 1), 90.0); expect('two bars: Drive and Over Drive', g.DT, 3000.0)
expect('the line', 1527027396 in take('SAID') + snd, True)
g.Y = -3.0; g.LOCK = True; seen = overdrive(hold=10); x, y, z = L.eval('{ahead(WAVES[MADE].rot)}').values(); g.LOCK = False; g.Y = 0
expect('level, though who is locked on is higher', round(y, 3), 0.0)
expect('Round Trip neither loads nor glows from Over Drive\'s press', [x for x in snd if x == 1444191021], []); expect('a sound at stages 2 and 3 of the charge', snd.count(4001776391), 2)
g.PRESSES = 0; seen = overdrive(hold=60, takes=True, after=80); expect('nothing after it, and the game told of no press but Drive\'s and its own', (seen[-1], g.PRESSES), (47, 2))
g.MADE = 0; seen = overdrive(hold=0); expect('tapped: level 1', (g.WAVES[g.MADE].level, list(g.WAVES[g.MADE].fx.values())), (1, ['3*']))
take('SOUND'); seen = overdrive(hold=130); expect('held 130 frames: level 2', g.WAVES[g.MADE].level, 2); expect('stage 2: once', take('SOUND').count(4001776391), 1); overdrive(hold=20); expect('let go in stage 1: none', take('SOUND').count(4001776391), 0)
seen = overdrive(at=40); expect('pressed before 45: no Over Drive', 45 in seen, False)
seen = overdrive(at=60); expect('pressed at 60: at once', 45 in seen, True)
seen = overdrive(bought=False); expect('not bought', 45 in seen, False)
g.MADE = 0; seen = overdrive(dt=1500); expect('no second bar: no Over Drive, Drive goes on', (45 in seen, g.DT), (False, 500.0))
def kept(press):                                          # the game starts V's attack at the release's window (62) from the press Drive's window kept
    seen = overdrive(hold=0); g.TAKES = False
    while g.L0.frame < 55: g.tick(1)
    if press: g.RAWB = True; g.tick(2); g.RAWB = False; g.tick(1)
    while g.L0.frame < 62: g.tick(1)
    L.execute('L0.bank, L0.id, L0.frame = 20, 5000, 0'); g.tick(2); g.TAKES = True; return now()[1], g.L0.frame
id_, f_ = kept(False); expect('no new press: the game\'s attack is not his, the release plays on', (id_, f_ > 60), (47, True))
id_, f_ = kept(True); expect('pressed after the release: on to the attack', id_ != 47, True)
fresh(); g.OVERS = True; flick(); g.LOCK = g.FORWARD = False; g.TAKES = False
while g.L0.frame < 50: g.tick(1)
g.RAWB = True
while now()[1] != 46: g.tick(1)
g.tick(30); take('FX'); take('SOUND'); g.MADE = 0; g.play(0, 0); g.tick(3); g.RAWB = False; g.TAKES = True; g.tick(100); expect('jumped out of the charge: no wave, the bar kept, the glow and its sound ended', (g.MADE, g.DT, take('FX').count(-1), take('SOUND').count(407841494)), (0, 4000.0, 1, 1))
L.execute('''EXPL=nil; local single=sdk.get_managed_singleton; local w=WAVES[1].o; HOOKD['app.player.pl0800.wp08_003.shell.DriveShell:createShell'][1]{nil, w}; EXPL=obj{get_GameObject=obj{}, get_Valid=true, get_isDelete=false, get_cachedHitController=obj{}, registRequestCollider=function(id) REQ[#REQ+1]='E'..id end}
  for k, h in pairs(HOOKD) do if k:find('ShellManager:createShell') then h[2](EXPL) end end; HOOKD['app.player.pl0800.wp08_003.shell.DriveShell:createShell'][2](0)''')
# off Shadow's Skewer (src/leap.lua ends the dash): she isn't called, he goes on for as long as the drill is, in the two rounds of the motion's light
L.execute("shared.drill={ on=function() return true end }; GOING=false; shared.leap={ going=function() return GOING end }"); fresh(); g.LOCK = g.FORWARD = True; g.BACKWARD = False; g.play(0, 0); take('CALLED'); take('FX'); g.play(20, 5000)
seen = []
for i in range(60): g.Z += 0.5; g.tick(1); seen.append((now(), round(g.L0.frame)))
expect('on the drill: the dash, and on', ({x[0] for x in seen}, max(x[1] for x in seen) <= 27, take('CALLED')), ({(191, 37)}, True, [])); fx = take('FX'); expect('neither wave nor dust on it, the light again and again', (any(x in fx for x in (910, 911, 913, 914)), len(fx) > 8), (False, True))
g.GOING = True; g.tick(20); L.execute('check()'); g.tick(3); expect('he leaps: no stab in between', now(), (191, 37)); g.GOING = False; g.tick(1); expect('someone met: the stab', now(), (191, 39)); L.execute('shared.drill, shared.leap = nil, nil'); g.play(0, 0); g.LOCK = g.FORWARD = False
fresh(); g.ABOARD = True; g.PRESSES = 0; g.TAKES = False; g.RAWB = True; g.tick(1); first = (g.GOT, g.EDGE); g.tick(40); expect('aboard: a held B is the game\'s from its first frame on', (first, g.GOT, g.PRESSES), ((True, True), True, 1))
g.RAWB = False; g.tick(1); expect('and let go with it, no tap after it', (g.GOT, g.PRESSES), (False, 1)); g.tick(5); expect('still none', g.PRESSES, 1)
was = g.shared.mirage; g.press(8); expect('aboard: Change Weapon does nothing', g.shared.mirage, was)
g.RAWB = True; g.tick(3); g.ABOARD = False; g.tick(40); expect('held on while V gets off: his until it is let go', (g.GOT, g.PRESSES), (True, 2)); g.RAWB = False; g.tick(5); g.HIS = True; g.RAWB = True; g.tick(1); expect('his button with B, to mount him: at once', (g.GOT, g.EDGE), (True, True)); g.HIS = False; g.RAWB = False; g.tick(5)
expect('no errors in it', [x for x in g.LOG.values() if 'error' in x], [])
