"""Stand-in for Knightfall (src/knightfall.lua): files that load late, V away and back, the stick, leap and attacks with their hits, walls, pause, death.   usage: python3 tools/test_knightfall.py src/knightfall.lua      (twice: put together by the script, and out of the prefab)"""
import sys, math, random, os, subprocess
FILE = os.environ.get("FILE")
if not FILE:
    for f in "10": out = subprocess.run([sys.executable, *sys.argv], env={**os.environ, "FILE": f}, capture_output=True, text=True); print("== out of the prefab" if f == "1" else "== by the script"); print(out.stdout + out.stderr); assert out.returncode == 0
    sys.exit()
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); L.globals().FROMFILE = FILE == '1'; src = open(sys.argv[1], encoding='utf8').read()
L.execute(r'''
SHORT={}; FRAMES=0; FOES, FIRES = {}, {}; function foe(x,z) FOES[#FOES+1]={ call=function(_,m) assert(m=="get_position"); return {x=x,y=2,z=z} end } end; LOG, CB, LATE, MADE, GONE, HAVE, ALL = {}, {}, 0, 0, 0, true, {}; log={ info=function(s) LOG[#LOG+1]=s end }
FULL='setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)'; DT=0.52
Vector3f={ new=function(x,y,z) return {x=x,y=y,z=z} end }; Quaternion={ new=function(w,x,y,z) return {w=w,x=x,y=y,z=z} end }
-- frames, way, turn (degrees) of each motion, from the files
-- turn: [3] degrees, by frame [4] to [5]; [6] the way goes aside
H={ ["0/1"]={269,0}, ["1/1004"]={160,6,90,0,120}, ["1/1005"]={160,6,-90,0,120}, ["1/1014"]={95,9.6,90,5,60}, ["1/1016"]={95,9.6,-90,5,60}, ["1/1015"]={95,8.5,180,5,60}, ["1/1017"]={95,9,-180,5,60}, ["1/1000"]={169,8.8}, ["1/1001"]={169,8.8}, ["1/1002"]={169,8.8}, ["1/1003"]={86,3.9}, ["1/1006"]={83,3.1}, ["1/1010"]={144,27.82}, ["1/1011"]={144,27.82}, ["1/1012"]={144,27.82}, ["1/1013"]={95,9.7}, ["1/1018"]={87,8.5},
  ["1/103"]={105,1.2,180,10,60}, ["1/102"]={105,1.2,-180,10,60}, ["20/0"]={86,12.1}, ["20/25"]={60,2.5,180,5,55}, ["20/26"]={60,2.5,-180,5,55}, ["20/22"]={63,20}, ["20/23"]={63,20}, ["20/24"]={63,20}, ["1/300"]={97,21.5}, ["20/20"]={98,17.2,59,40,98}, ["20/45"]={139,3.1}, ["20/90"]={105,-1}, ["20/94"]={63,-.2}, ["20/92"]={58,-.8}, ["20/50"]={133,22.4}, ["20/51"]={63,20}, ["20/57"]={187,15,-180,40,140} }
for k, b in pairs{ [1001]=1, [1002]=1, [1011]=1, [1012]=1, [23]=20, [24]=20 } do H['40/'..k]=FROMFILE and H[b..'/'..k] or nil end      -- the bent ones without tracks, in our own list
K={ ["0/0"]={190}, ["20/1095"]={85}, ["20/20"]={98}, ["20/45"]={139}, ["20/90"]={105}, ["20/94"]={63}, ["20/92"]={133}, ["20/50"]={133}, ["20/51"]={62}, ["20/54"]={187}, ["20/40"]={70}, ["20/43"]={98}, ["20/41"]={77}, ["20/12"]={70}, ["20/14"]={120}, ["20/9"]={125}, ["20/21"]={139} }
W={ ["20/9999"]={30} }; for _, i in ipairs{9,0,1,2,6,12,13,14,15,20,21,40,41,42,43,50,51,54,80,81,82,92} do W["20/"..i]={99} end
local function obj(t) t.add_ref=function(s) return s end; t.get_address=function(s) return tostring(s) end; t.call=function(s, m, ...) local f=s[m]; if not f then error("no such call: "..tostring(m), 2) end; return f(s, ...) end; t.set_field=function(s,k,x) s[k]=x end; return t end
local function layer() return obj{ rate=1, f=0, wrap=0, log={}, get_Resource=function(s) return s.own end, clearMotionResource=function(s) s.own=nil end, changeMotion=function(s,b,i,at,blend) local k=b.."/"..i; assert(s.list[k], "no motion "..k); if s.own then s.b,s.i=b,i; return end; s.b,s.i,s.key,s.pend=b,i,k,at; s.log[#s.log+1]=k; if s.list~=W and blend>0 then if s.when and FRAMES-s.when<8 then SHORT[#SHORT+1]=(s.was or '?')..' > '..k..' after '..(FRAMES-s.when) end; s.when=FRAMES; s.was=k end end, set_Speed=function(s,x) s.rate=x end, set_WrapMode=function(s,x) s.wrap=x end, set_Frame=function(s,x) assert(not s.pend, "frame set on a motion that has not begun"); s.drawn=s.drawn or s.f; s.f=x; SYNC=(SYNC or 0)+1 end,
    set_BlendRate=function(s,x) assert(x>=0 and x<=1); s.w=x end, set_BlendMode=function(s,x) s.m=x end, get_Frame=function(s) return s.f end, get_MotionBankID=function(s) return s.b end, get_MotionID=function(s) return s.i end } end
local function transform(go) return obj{ get_GameObject=function() return go end, p={x=0,y=0,z=0}, q={w=1,x=0,y=0,z=0}, set_Position=function(s,p) s.p=p end, get_Position=function(s) return s.p end, set_Rotation=function(s,q) s.q=q end, get_Rotation=function(s) return s.q end, set_LocalScale=function(s,x) s.k=x.x end, set_Parent=function(s,x) assert(x) s.up=x end, get_Parent=function(s) return s.up end, get_Child=function(s) return s.kid end, get_Next=function(s) return s.nxt end, set_ParentJoint=function(s,n) s.at=n end,
    set_LocalPosition=function() end, set_LocalRotation=function() end, set_SameJointsConstraint=function(s,x) s.same=x end, get_AxisZ=function() return {x=0,y=0,z=1} end, getJointByName=function(s,n) return obj{ set_LocalPosition=function(_,p) s.JL=s.JL or {}; s.JL[n]=p end, set_LocalRotation=function(_,q) s.Q=s.Q or {}; s.Q[n]=q end, get_LocalRotation=function() return s.Q and s.Q[n] or {w=1,x=0,y=0,z=0} end, get_Position=function() if ASTRAY and n=="L_Rein_03" then return {x=s.p.x-.2,y=s.p.y+2,z=s.p.z} end; if n=='Stomach' and NOW.UBW_Geryon and s==NOW.UBW_Geryon.t then local l=NOW.UBW_Geryon.c['via.motion.Motion'].slots[0]; return {x=s.p.x,y=s.p.y+2+.08*math.sin(l.f/28*2*math.pi),z=s.p.z} end; if n=="L_Rein_00_const" or n=="R_Rein_00_const" then return {x=5,y=4,z=9} end; if n=="L_Rein_07_const" or n=="R_Rein_07_const" then return {x=5,y=4.2,z=8} end; return {x=s.p.x,y=s.p.y+(n=="Head" and 3 or .08),z=s.p.z} end, get_Rotation=function() return s.Q and s.Q[n] or {w=1,x=0,y=0,z=0} end, set_LocalScale=function(_,x) s.small=x.x end, set_Position=function(_,p) s.J=s.J or {}; s.J[n]=p end, set_Rotation=function(_,q) s.Q=s.Q or {}; s.Q[n]=q end } end } end
local function component(go, t)
    if t=="via.render.Mesh" then return obj{ draw=true, set_DrawDefault=function(s,x) s.draw=x end, setMesh=function(s,h) assert(h.kind=="via.render.MeshResource"); s.ok=LATE<=0 end, set_Material=function(s,h) assert(h.kind=="via.render.MeshMaterialResource") end, get_MaterialNum=function(s) return s.ok and 2 or 0 end } end
    if t=="via.motion.Motion" then return obj{ mode=0, on=true, set_Enabled=function(s,x) s.on=x end, slots={}, set_MotionBankAsset=function(s,h) assert(h.kind=="via.motion.MotionBankResource") end, setLayerCount=function(s,n) s.n=n end, getLayer=function(s,i) return s.slots[i] end, setLayer=function(s,i,x) assert(i<s.n); x.list=go.name=="UBW_Geryon" and H or go.name=="UBW_Knight_lance" and W or K; s.slots[i]=x end, set_RootMotion=function(s,m) s.mode=m end, get_RootMotion=function(s) return s.mode end, ["hasMotion(System.UInt32, System.UInt32)"]=function() return LATE<=0 end } end
    if t=="via.motion.Chain" then return obj{ timing=1, get_UpdateTiming=function(s) return s.timing end, set_UpdateTiming=function(s,x) s.timing=x end, restart=function(s) s.again=true end, set_ChainAsset=function(s,h) assert(h.kind=="via.motion.ChainResource") end } end
    if t=="via.wwise.WwiseContainer" then return obj{ ["trigger(System.UInt32)"]=function(_,id) assert(({ [0xC36DFAD9]=1, [0x404FDC98]=1, [0x612AC762]=1 })[id]); GUSTS=(GUSTS or 0)+1 end } end
    if t=="via.motion.JointConstraints" then return obj{ slots={}, setLayerCount=function() end, getLayer=function() end, setLayer=function() end } end
    if t=="via.relib.effect.behavior.ReLibEPVStandardChild" then return obj{} end
    if t=="via.effect.script.ObjectEffectManager" then FIRST=NOW.UBW_Knight_lance and 1 or 0; OEM=obj{ get_field=function(s,k) return s[k] end, ["requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)"]=function(s,a,b) FX=(FX or "")..(go.name=="UBW_Geryon" and " horse " or " knight ")..a.."-"..b; return obj{ finishAll=function() FX=FX.." ends" end } end }; return OEM end
end
local function object(name) local go; go=obj{ name=name, ok=true, c={}, awake=true, shown=true, set_UpdateSelf=function(s,x) s.awake=x end, set_DrawSelf=function(s,x) s.shown=x end, get_Name=function(s) return s.name end, ["getComponent(System.Type)"]=function(s,t) return s.c[t] end, get_Valid=function(s) return s.ok end, get_Transform=function(s) return s.t end, ["createComponent(System.Type)"]=function(s,t) local c=component(s,t); s.c[t]=c; return c end }; go.t=transform(go); return go end
V=object("V"); V.t.p={x=10,y=2,z=20}; HAVE=true
PAD={ on=0, far=0.0, s={x=0,y=0} }; STATE, TREE2, RATE, PAUSED, HP, FLOOR, WALLX, GROUND, NIGHT, FLAGS, REQ, LOCKED, EVENT, DREW, SAVED, NOACT = "BaseMove.Wait", "None", 1.0, false, 1000, 2, nil, true, 2, {}, {}, nil, 0, true, 0, 0
local function bits(name) return { read_qword=function() return name=="systemStatus" and EVENT or FLAGS[name] or 0 end, write_qword=function(_,_,x) FLAGS[name]=x end } end
local FIELDS={ buttonOnFlags=function() return PAD.on end, axisMagnitudeL=function() return PAD.far end, axisRaw_L=function() return PAD.s end }
local pad={ get_field=function(_,k) return FIELDS[k:match("<(.-)>")]() end }
SETS={}; for _, id in ipairs{407,413,125,139,483,132,118} do SETS[id]=obj{ id=id } end
GROUPS=1; local rsc=obj{ getRequestSetGroupsCount=function() return GROUPS end, setRequestSetGroupsCount=function(_,n) GROUPS=n end, setRequestSetGroups=function(_,i,g) assert(i==3 and i==GROUPS-1, "group "..i); OURS=g end, ["getRequestSetUserData(System.UInt32, System.UInt32)"]=function(_,g,id) assert(g==3); return READY~=false and SETS[id] or nil end }
local hc=obj{ ColliderAssetIndex=0, requestCollider=function(s,id) assert(s.ColliderAssetIndex==3, "wrong group"); REQ[#REQ+1]=id end, get_hitPoint=function() return HP end }; hc.get_field=function(s,k) return s[k] end; hc.get_address=function() return "HC" end; VHC=hc
VL=obj{ b=100, i=4010, get_MotionBankID=function(s) return s.b end, get_MotionID=function(s) return s.i end, get_Frame=function() return 5 end, changeMotion=function(s,b,i) s.b,s.i=b,i end, set_WrapMode=function() end }; ME=obj{ get_cachedMotion=function() return obj{ getLayer=function() return VL end } end, get_GameObject=function() return V end, get_padInput=function() return pad end, get_position=function() return V.t.p end, get_rotation=function() return V.t.q end, set_rotation=function(_,q) V.t.q=q end, set_drawSelf=function(_,x) DREW=x end, get_cachedHitController=function() return hc end, get_cachedRequestSetCollider=function() return rsc end,
    set_position=function(_,p) V.t.p={ x=(WALLX and p.x>WALLX) and WALLX or p.x, y=math.max(p.y, FLOOR), z=p.z } end, get_cachedWorkRate=function() return obj{ get_Rate=function() return RATE end } end, get_nightmare=function() return obj{ get_cachedServantController=function() return { get_field=function() return NIGHT end } end } end, isGround=function() return GROUND end, get_deltaSec=function() return DT/60 end }
ME[FULL]=function(_,name,tree) if tree==2 then TREE2=name else STATE=name; WENT=(WENT or "").." "..name end end
ME.get_field=function(_,k) k=k:match("<(.-)>"); if k=="cachedMotionFSM2" then return { call=function(_,_,t) return t==2 and TREE2 or STATE end } end; return bits(k) end
getV=function() return HAVE and ME or nil end; NOW={}; save=function() SAVED=SAVED+1 end; state={ knightfall={ high=2.5, far=1.15, away=1.7, file=FROMFILE } }
PADS={ phys=0, get_address=function() return "PAD" end, get_field=function(_,k) k=k:match("<(.-)>"); return k=="padButton" and PADS.phys or PAD.on end }; pad.get_address=PADS.get_address
function nightButton() local a={nil,PADS,0x400,0x10000}; local real=PADS; a[2]="PAD"; HOOK.checkButton(a); local seen=a[3]~=0 and PADS.phys&0x400~=0; if seen then SEENIGHT=(SEENIGHT or 0)+1 end end
shared={ night=0x400, aboard=function() return shared.riding end, hits=function(ax,ay,az,cx,cy,cz) if math.min(ay,cy)<FLOOR and math.max(ay,cy)>=FLOOR then return true end; if CEIL and math.max(ay,cy)>CEIL then return true end; return WALLX~=nil and math.max(ax,cx)>WALLX+0.3 end, colliders=function() if GROUPS<3 then GROUPS=3; return nil end; return 1 end, lockTarget=function() if LOCKED then return {}, LOCKED end end }
function cast(p)
    LATE=0; local function make(name, as, parts, up) local g=object(name); MADE=MADE+1; NOW[as]=g; g.t.p={x=p.x,y=p.y,z=p.z}; for _, c in ipairs(parts) do g.c[c]=component(g, c) end; if up then g.t.up=up.t; up.kids=up.kids or {}; local k=up.kids; if #k>0 then k[#k].t.nxt=g.t else up.t.kid=g.t end; k[#k+1]=g end
        local m=g.c["via.motion.Motion"]; if m then m.n=1; m.mode=(as=="UBW_Geryon" and 2 or 0); local l=layer(); l.own="a motion of its own"; m.slots[0]=l; l.list=as=="UBW_Geryon" and H or as=="UBW_Knight_lance" and W or K end; local mesh=g.c["via.render.Mesh"]; if mesh then mesh.ok=true end; return g end
    local M, N, C, F="via.render.Mesh", "via.motion.Motion", "via.motion.Chain", "via.effect.script.ObjectEffectManager"; local h=make("UBW_Geryon","UBW_Geryon",{M,C,N,F,"via.wwise.WwiseContainer"}); h.t.k=.5; local k=make("em5501_angelo_gabriello","UBW_Knight",{M,N,F},h)
    make("wpem5501_00","UBW_Knight_lance",{M,N},k); make("em5501_01","UBW_Knight_mantle",{M,C,N},k); make("em5500_00","UBW_Knight_reins",{M,C,N},k); make("em5501_10","UBW_Knight_stirrups",{M},k); make("UBW_V_face","UBW_Knight_face",{M},k); make("UBW_V_hair","UBW_Knight_hair",{M},k); return h
end
VF=obj{ get_Path=function() return "V's folder" end }; V.get_Folder=function() return VF end
sdk={ typeof=function(t) return t end, create_managed_string=function(s) return s end, create_resource=function(k,p) if p:find("Knightfall") and NOFILE then return nil end; return { add_ref=function(s) return s end, create_holder=function(_,h) assert(h==k.."Holder"); return obj{ kind=k } end } end,
    create_instance=function(n) if n=="via.motion.TreeLayer" then return layer() end; if n=="via.physics.RequestSetCollider.RequestSetGroup" then return obj{ set_Resource=function() end } end; if n=="via.Prefab" then return obj{ [".ctor"]=function() end, set_Path=function(s,p) s.path=p end, set_Standby=function() end, get_Ready=function(s) s.n=(s.n or 0)+1; return not NOPREFAB and s.n>60 end, ["instantiate(via.vec3, via.Folder)"]=function(s,p,d) assert(s.path:find("UBW_Knightfall") and d==VF); return cast(p) end } end; assert(n=="via.motion.JointConstraintsLayer"); return obj{ set_JointConstraintsAsset=function() end } end,
    PreHookResult={ SKIP_ORIGINAL="skip" }, hook=function(m,f) HOOK=HOOK or {}; HOOK[m]=f end, to_ptr=function(x) return x end, to_int64=function(x) return x end, to_managed_object=function(x) return x=="PAD" and PADS or x end, get_primary_camera=function() return obj{ get_GameObject=function() return obj{ get_Transform=function() return obj{ get_AxisZ=function() return {x=0,y=0,z=-1} end, get_Position=function() return {x=0,y=3,z=0} end } end } end } end, get_managed_singleton=function(n) if n=="app.EnemyManager" then return obj{ getAliveEnemyList=function() return obj{ get_Count=function() return #FOES end, get_Item=function(_,i) return FOES[i+1] end } end } end; assert(n=="app.GameManager"); return obj{ get_isPause=function() return PAUSED end } end,
    get_native_singleton=function(n) return n end, call_native_func=function(_,_,m) assert(m=="get_CurrentScene"); return obj{ ["findComponents(System.Type)"]=function(_,t) assert(t=="via.effect.EffectPlayer"); return { get_elements=function() return { FIRES[1], FIRES[2], FIRES[3] } end } end } end,
    find_type_definition=function(n) return { get_method=function(_,m) if n~="via.GameObject" then return m end; return { call=function(_,_,x) if m=="create(System.String)" then MADE=MADE+1; LATE=LATE-1; local g=object(x); NOW[x]=g; return g end; assert(m=="destroy(via.GameObject)"); x.ok=false; GONE=GONE+1 end } end } end }
re={ on_pre_application_entry=function(n,f) if n=="UpdateMotion" then CB.again=f elseif n=="BeginRendering" then CB.draw=f else assert(n=="UpdateBehavior"); CB.update=f end end, on_application_entry=function(n,f) CB[n=="UpdateMotion" and "motion" or "late"]=f end, on_script_reset=function(f) CB.reset=f end }
imgui={ tree_node=function() return true end, tree_pop=function() end, same_line=function() end, text=function(s) SAID=s end, button=function(s) SEEN[s]=true; if PRESS==s then PRESS=nil; return true end; return false end, slider_float=function(_,x) return false,x end, checkbox=function(_,x) return false,x end, combo=function(_,x) if PICK then x=PICK; PICK=nil; return true,x end; return false,x end }
local function run(l, dt) if l.pend then l.f=l.pend; l.pend=nil; l.drawn=nil; return 0 end; if not l.key then return 0 end; local n=l.list[l.key][1]; local a=l.f; l.f=l.f+dt*l.rate; local d=l.f-(l.drawn or a); l.drawn=nil; if l.f>=n then if l.wrap==2 then l.f=l.f-n else d=n-a; l.f=n end end; return d/n end
function frame(dt)                                       -- the game after our script: the motions go on, the way goes onto the horse
    DT=dt or DT; FLAGS={}; FRAMES=FRAMES+1; nightButton(); local y0=2*math.atan(V.t.q.y,V.t.q.w); CB.update(); EARLYFLAGS=FLAGS; FLAGS={}; if CB.again then CB.again() end; if STATE=="Event.IdleMode" and V.t.p.y>FLOOR+.05 and (FLAGS.playerStatusTmp or 0)&0x1000000000==0 and (FLAGS.tempStatus or 0)&0x2==0 then STATE="BaseMove.Fall" end; local y1=2*math.atan(V.t.q.y,V.t.q.w); if shared.riding then local d=math.abs((y1-y0+math.pi)%(2*math.pi)-math.pi)/DT; if d>(WIDEST or 0) and NOACT>5 then WIDEST=d; WIDE=NOW.UBW_Geryon.c["via.motion.Motion"].slots[0].key end end; if shared.riding and not PAUSED then AIR=(FLAGS.tempStatus or 0)&0x2~=0; if V.t.p.y>(TOP or 0) then TOP=V.t.p.y end; assert((FLAGS.playerStatusTmp or 0)&0x1000200000==0x1000200000 and (FLAGS.tempStatus or 0)&0x20~=0, "flags missing"); assert((EARLYFLAGS.playerStatusTmp or 0)&0x200000~=0, "orders of V's own"); NOACT=NOACT+1 end
    for _, n in ipairs{ "UBW_Geryon", "UBW_Knight", "UBW_Knight_lance" } do local g=NOW[n]; local m=g and g.ok and g.c["via.motion.Motion"]; if m then for i=0,1 do local l=m.slots[i]; if l then local f0=l.f; local r=run(l,DT)
        if i==0 and m.mode==2 and l.key then local w=H[l.key]; local a=2*math.atan(g.t.q.y,g.t.q.w); local d=w[2]*r*g.t.k; g.t.p={x=g.t.p.x+d*math.sin(a),y=g.t.p.y+.01,z=g.t.p.z+d*math.cos(a)}
            if w[3] and r>0 then local function t(f) return math.max(0,math.min(1,(f-w[4])/(w[5]-w[4]))) end; a=a+math.rad(w[3])*(t(l.f)-t(f0)); g.t.q={w=math.cos(a/2),x=0,y=math.sin(a/2),z=0} end end end end end end
    if shared.riding and VL.b==100 then V.t.p={x=V.t.p.x+.03,y=V.t.p.y,z=V.t.p.z} end      -- V walks on
    if not PAUSED and NOW.UBW_Knight then NOW.UBW_Knight.t.Q=nil end; CB.motion(); CB.late();      -- the motion writes the knight's pose anew, not in the pause
    if CB.draw then CB.draw() end; local g=NOW.UBW_Geryon; if shared.riding and not PAUSED and g and g.ok then local a,b=g.t.p,V.t.p; local d=math.sqrt((a.x-b.x)^2+(a.z-b.z)^2); if d>(APART or 0) then APART=d; APARTWHEN=g.c["via.motion.Motion"].slots[0].key end end
end
function press(s) PRESS=s; SEEN={}; MENU(); assert(not PRESS, "no button "..s) end''')
L.execute('MENU=(function()\n' + src + '\nend)()'); G = L.globals(); G.SEEN = L.table(); ev = L.eval
def expect(what, got, want=True): print('ok  ' if got == want else 'FAIL', what, '' if got == want else (got, want)); assert got == want, (what, got, want)
def log(s): return [x for x in ev('LOG').values() if s in x]
HAND = FILE != '1'
def clean(): expect('no errors', [x for x in ev('LOG').values() if 'rror' in x or 'no such' in x or 'no motion' in x][:3], [])
def run(n, dt=0.52): [G.frame(dt) for _ in range(n)]
def push(x, z): n = math.hypot(x, z); G.PAD.far = min(1.0, n); G.PAD.s = L.table(x=-x, y=z)
HELD = [0.0, 0.0]
def stick(deg=None, far=1.0, ms=60):                     # deg: a way in the world, 0 = +Z, 90 = +X (the camera looks along +Z; its right is -X). A thumb: thrown to another side the stick goes there in a straight line, through or near its centre, and takes some time
    a = math.radians(deg or 0); to = (math.sin(a) * far, math.cos(a) * far) if deg is not None else (0.0, 0.0); was = tuple(HELD); HELD[:] = to
    if math.hypot(*was) > .5 and math.hypot(*to) > .5 and was[0] * to[0] + was[1] * to[1] < 0: [(push(was[0] + (to[0] - was[0]) * k / (ms / 8.7), was[1] + (to[1] - was[1]) * k / (ms / 8.7)), G.frame(.52)) for k in range(1, int(ms / 8.7) + 1)]
    push(*to)
def button(bit, n=3, hold=0):
    if bit == NIGHT: G.PAD.on = hold; G.PADS.phys = 0x400; run(n); G.PADS.phys = 0; return
    G.PAD.on = hold | bit; run(n); G.PAD.on = hold
def yaw(): q = ev('V.t.q'); return math.degrees(2 * math.atan2(q.y, q.w)) % 360
def near(a, b, by): return abs((a - b + 180) % 360 - 180) < by
def seq(who='UBW_Geryon', k=0): return list(ev('NOW.%s.c["via.motion.Motion"].slots[%d].log' % (who, k)).values())
def place(): p = ev('V.t.p'); return p.x, p.z
def until(what, f, most=4000):
    for i in range(most):
        if f(): return i
        G.frame(.52)
    raise AssertionError('never: ' + what)
def since(f, who='UBW_Geryon'): n = len(seq(who)); f(); return seq(who)[n:]
CANE, LOCK, BOOK, JUMP, NIGHT = 0x1000, 0x10, 0x2000, 4, 'night'
G.LATE = 5; run(5); button(NIGHT); run(300); expect("Nightmare's button alone is Nightmare's", ev('MADE'), 0); G.NIGHT = 1; button(NIGHT, hold=BOOK); run(300); expect('not while he is out', ev('MADE'), 0); G.NIGHT = 2; SEEN0 = ev('SEENIGHT')
G.TREE2 = 'DTRecovery.Loop'; button(NIGHT, hold=BOOK); run(20); expect('V stays until all of it is there', (ev('STATE'), ev('DREW'), not HAND or ev('MADE')), ('BaseMove.Wait', True, not HAND or 0)); run(500); G.PAD.on = 0; run(3)
expect('he rides: V unseen, in the empty state, the book closed, the other modules quiet', (ev('STATE'), ev('DREW'), ev('TREE2'), ev('shared.riding'), ev('shared.ridden.k.free'), ev('shared.ridden.k.name')), ('Event.IdleMode', False, 'None', True, 1.7, 'Knightfall'))
expect('horse, knight and his parts to be seen', not HAND and ev('NOW.UBW_Geryon.shown') or all(ev('NOW.%s.c["via.render.Mesh"].draw' % n) for n in ('UBW_Geryon', 'UBW_Knight', 'UBW_Knight_mantle', 'UBW_Knight_lance', 'UBW_Knight_reins', 'UBW_Knight_face', 'UBW_Knight_hair')))
expect("the helmet shrunk, V's head where it was", (ev('NOW.UBW_Knight.t.small') < .01, abs(ev('NOW.UBW_Knight_face.t.p.y + 1.7467 + .045 - NOW.UBW_Knight.t.p.y') - 3.0) < .02), (True, True)); J = ev('NOW.UBW_Knight_reins.t.J')
if HAND:
    P_ = lambda n: (J[n].x, J[n].y, J[n].z); rein = ['L_Rein_' + n for n in ('00', '01', '02', '03', '04', '05', '06', '07_end')]; ys = [round(P_(n)[1], 2) for n in rein]
    expect('the reins hang in a curve from the bit to the hand', (P_('L_Rein_00_const'), tuple(round(x, 3) for x in P_('L_Rein_07_end')), ys == sorted(ys[:ys.index(min(ys))], reverse=True) + sorted(ys[ys.index(min(ys)):]), min(ys) < 3.9, len(list(J.keys()))), ((5, 4, 9), (5, 4.2, 8), True, True, 20)); expect('no cloth on them', ev('NOW.UBW_Knight_reins.c["via.motion.Chain"] == nil')); expect('the weapon in his hand', ev('NOW.UBW_Knight_lance.t.JL._000.x'), 0.0)
    mark = lambda n: ev('NOW.UBW_Knight_%s.c["via.relib.effect.behavior.ReLibEPVStandardChild"].RelationChildId' % n); expect('weapon and mantle marked for their effects, before the fire is lit', (mark('lance'), mark('mantle'), ev('FIRST') > 0), (0, 1, True))
else: expect('the reins: the game\'s cloth, only their far ends put to the hand', (sorted(J.keys()), J['L_Rein_07_end'].y, ev('NOW.UBW_Knight_reins.c["via.motion.Chain"].again')), (['L_Rein_07_end', 'R_Rein_07_end'], 4.2, True)); expect('made once, in V\'s folder', ev('MADE'), 8)
expect("V's unseen hands on weapon and horse", sorted(ev('V.t.J').keys()), ['L_WeaponHand', 'R_WeaponHand']); expect("the hits are V's fourth group, with our numbers", (ev('GROUPS'), ev('SETS[407].DamageValue'), ev('SETS[125].HitStopTime')), (4, 110.0, 8.0)); x0 = place(); run(200); expect('called out of a walk he stands still: V does not walk on under him', math.dist(x0, place()) < .1); clean()
# the stick
x0 = place(); expect('half the stick: walk', since(lambda: (stick(0, .4), run(700), stick(), run(700))), ['1/1003', '1/1000', '1/1006', '0/1']); expect('two thirds of the stick: canter, and it stays one', since(lambda: (stick(0, .7), run(1500))), ['1/1013', '1/1010']); stick(); run(700); expect('straight on', near(yaw(), 0, 3) and place()[1] > x0[1] + 3)
G.FX = ''; expect('a quick push goes straight into the canter, and all the way, held, he gallops', since(lambda: (stick(0, .4), run(3), stick(0, 1), run(700))), ['1/1013', '20/22']); expect('  into it with the bow wave, the sprint, its beginning and the kick', G.FX.split()[:10] == ['knight', '2-0', 'horse', '300-2', 'horse', '300-3', 'horse', '300-4', 'horse', '300-1'] or [x for x in G.FX.split() if x[:5] != '300-2' or len(x) == 5][:12], True if FILE == '1' else []); expect('  and his snort, the kick-off and the gust', ev('GUSTS or 0'), 3 if FILE == '1' else 0); feet = [x for x in G.FX.split() if x[:5] == '300-1' and len(x) > 5]; expect('  each hoof throws up dust, one after the other', feet[:8] == ['300-10', '300-11', '300-12', '300-13'] * 2 or feet, True if FILE == '1' else []); G.FX = ''; stick(); run(200); expect('  out of it the wave breaks', [x for x in G.FX.split() if x != 'horse' and x[:4] != '300-'], ['ends'] * 3 + ['knight', '2-1'] if FILE == '1' else []); stick(0, 1); run(700)
v = place(); run(100); w = place(); expect('at a gallop more than 10 m/s', 10 < math.dist(v, w) / (52 / 60) < 14)
expect('letting go passes through the walk: no change but the stop', since(lambda: (stick(0, .5), run(3), stick(), run(700))), ['1/1018', '0/1'])
for deg, m in ((90, '1/1014'), (180, '1/1014'), (0, '1/1015'), (-60, '1/1016'), (-100, '1/1013')):
    a = yaw(); got = since(lambda: (stick(deg, 1), run(260)))[0]; rel = (deg - a + 180) % 360 - 180; expect('from %.0f to %d out of the stand: %s' % (a, deg, got), (got in (m, '1/1017') if m == '1/1015' else got == m, near(yaw(), deg, 4)), (True, True)); stick(); run(900); expect('  and stands', seq()[-1], '0/1')
stick(0, 1); run(700); t0 = ev('FRAMES'); stick(180, 1); until('turned', lambda: near(yaw(), 180, 10) and seq()[-1] == '20/22'); t = (ev('FRAMES') - t0) * .52 / 60; print('    about turn at a gallop in %.1f s' % t); expect('about turn at a gallop: the boss\'s own wheel, in under a second, and on in the gallop', (t < 1.0, '20/26' in seq()[-2:], seq()[-1]), (True, True, '20/22')); clean()
for gait, loop in (('gallop', '20/22'), ('canter', '1/1010')):      # K's run of v0.88.0: one frame at the centre and he braked, so no wheel at all
    got = {}
    for ms in (20, 60, 120, 200, 260):
        for off in (0, 8, -8):
            stick(); run(900); stick(0, 1); run(260 if gait == 'gallop' else 150); assert gait != 'gallop' or seq()[-1] == loop; d = since(lambda: (stick(180 + off, 1, ms), run(150))); got[ms, off] = (d[:1] in (['20/25'], ['20/26']) and '1/1018' not in d and near(yaw(), 180 + off, 15)) or (print('   ', gait, ms, off, d, round(yaw())), False)[1]
    expect('the stick thrown through its centre at a %s, in 20 to 260 ms: he wheels, he never brakes' % gait, [k for k, x in got.items() if not x], [])
stick(); run(900); stick(0, 1); run(700); stick(); t0 = ev('FRAMES'); until('he brakes', lambda: seq()[-1] == '1/1018'); t = (ev('FRAMES') - t0) * .52; print('    let go, he brakes after %.0f ticks' % t); expect('let go, he brakes at once all the same', t < 9); run(900); stick(180, 1); run(900); clean()
expect('half the stick at a gallop: the canter first, then the walk', since(lambda: (stick(180, .7), run(300), stick(180, .4), run(300))), ['1/1010', '1/1000']); stick(); run(900)
# the leap
expect('leap out of the stand, and to a halt', since(lambda: (button(JUMP), run(900))), ['1/300', '1/1018', '0/1']); stick(180, 1); run(500)
expect('out of the gallop, and on in the canter', since(lambda: (button(JUMP), run(180)))[:2], ['1/300', '1/1010']); run(300)
def leap(f): G.TOP = 0; a = place(); f(); return ev('TOP') - 2, math.dist(a, place())
up, far = leap(lambda: (stick(180, 1), run(20), button(JUMP), until('in the air', lambda: ev('AIR')), until('down', lambda: not ev('AIR')))); expect('the leap: 2.5 m up, out of the gallop more than 10 m far, and on the ground again', (abs(up - 2.5) < .1, 10 < far < 18, round(ev('V.t.p.y'), 1)), (True, True, 2)); t0 = ev('FRAMES'); button(JUMP); until('in the air', lambda: ev('AIR')); t1 = ev('FRAMES'); until('down', lambda: not ev('AIR')); print('    off the ground after %.2f s, %.2f s in the air' % ((t1 - t0) * .52 / 60, (ev('FRAMES') - t1) * .52 / 60)); run(400)
G.CEIL = 6.5; up, _ = leap(lambda: (button(JUMP), until('in the air', lambda: ev('AIR')), until('down', lambda: not ev('AIR')))); expect('under a low roof not through it', up < 1.3); G.CEIL = None; run(300)
button(JUMP); until('in the air', lambda: ev('AIR')); G.FLOOR = -6; until('far down', lambda: ev('V.t.p.y') < -5.5); run(5); expect('over an edge he falls until there is ground', (not ev('AIR'), abs(ev('V.t.p.y') + 6) < .1), (True, True)); G.FLOOR = 2; G.V.t.p.y = 2.0; run(400); clean()
# blows
def strikes(f): G.REQ = L.table(); f(); r = list(ev('REQ').values()); return [x for i, x in enumerate(r) if not i or r[i - 1] != x]
k = len(seq('UBW_Knight')); expect('V Attack at a gallop: a slash, he runs on', (strikes(lambda: expect('  horse', since(lambda: (button(CANE), run(300))), [])), seq('UBW_Knight')[k:]), ([407], ['20/1095', '0/0'])); expect("the weapon with the boss's own sword", seq('UBW_Knight_lance')[-2:], ['20/43', '20/9999'])
def taps(n, every): [(button(CANE), run(every)) for _ in range(n)]; run(300)
expect('tapped at a gallop: front, back, front, back', strikes(lambda: taps(8, 42))[:4], [407, 413, 407, 413]); stick(); run(900); button(CANE); run(300); run(300)
k = len(seq('UBW_Knight')); h = len(seq()); got = strikes(lambda: (taps(3, 62), run(200))); expect('on the spot: slash, back slash, then the horse rises and hooves and lance come down', (got, seq('UBW_Knight')[k:], seq()[h:]), ([407, 413, 118], ['20/1095', '20/41', '20/21', '0/0'], ['20/90', '20/94', '20/92', '0/1'])); run(300)
def early():                                             # every request with the frame of the knight's motion: none before its window
    bad = []; G.REQ = L.table(); W = {407: 20, 413: 13, 125: 22, 139: 47, 132: 20, 118: 36}
    for i in range(1200):
        if i % 37 == 0: G.PAD.on = CANE
        if i % 37 == 3: G.PAD.on = 0
        G.frame(.52)
        for x in ev('REQ').values():
            f = ev('NOW.UBW_Knight.c["via.motion.Motion"].slots[0].f')
            if x in W and f < W[x]: bad.append((x, f))
        G.REQ = L.table()
    return bad
expect('no blow hits before its time (v0.85.0: in its first frame)', early()[:3], []); run(300)
k = len(seq('UBW_Knight')); t0 = ev('FRAMES'); G.REQ = L.table(); button(CANE); until('hit', lambda: len(ev('REQ')) > 0); t = (ev('FRAMES') - t0) * .52; print('    first slash hits after %.0f ticks' % t); expect('a slash hits within half a second', t < 30); run(300)
def toTarget(): p, q = place(), ev('LOCKED'); return math.degrees(math.atan2(q.x - p[0], q.z - p[1]))
ahead = lambda d, side=0: (lambda a, p: L.table(x=p[0] + d * math.sin(a) + side * math.cos(a), y=2, z=p[1] + d * math.cos(a) - side * math.sin(a)))(math.radians(yaw()), place())      # side: to his left
def launcher(far, then=None):                            # lock-on, the stick away from the target, V Attack five ticks later
    G.LOCKED = ahead(far); G.PAD.on = LOCK; t = ev('LOCKED'); p = place(); stick(math.degrees(math.atan2(p[0] - t.x, p[1] - t.z)), 1); run(8); button(CANE, hold=LOCK); G.PAD.on = 0; stick(then); run(400)
k = len(seq('UBW_Knight')); a = yaw(); expect('lock-on, away from the target before him: he rears, the knight throws it up', (strikes(lambda: expect('  horse', since(lambda: launcher(5)), ['20/90', '20/94', '20/92', '0/1'])), seq('UBW_Knight')[k:]), ([125], ['20/9', '0/0'])); expect('  with it a little to his right', near(yaw(), toTarget() + 12, 5)); run(500)
def reached(far, out_of):                                # how far the target is from his root when the lance meets it
    stick(0, 1) if out_of == 'gallop' else stick(); run(900); G.LOCKED = ahead(far); G.PAD.on = LOCK; stick(toTarget() + 180, 1); run(8); G.REQ = L.table(); button(CANE, hold=LOCK); stick(); until('hits', lambda: 125 in list(ev('REQ').values())); t = ev('LOCKED'); d = math.dist(place(), (t.x, t.z)); G.PAD.on = 0; G.LOCKED = None; stick(); run(700); return round(d, 1)
got = [(d, o, reached(d, o)) for d, o in ((2, 'stand'), (4, 'stand'), (5, 'stand'), (5, 'gallop'), (8, 'gallop'))]; print('    the launcher meets a target from', got); expect('in reach (to 4 m) from up to five metres, out of the gallop from eight', all(x[2] < 4.4 for x in got)); G.LOCKED = ahead(5); a = yaw()
t = ev('LOCKED'); k = len(seq('UBW_Knight')); got = strikes(lambda: expect('with it behind him he wheels round on his hind legs', since(lambda: launcher(-5))[0] in ('1/103', '1/102'))); expect('  and strikes as he faces it', (got, near(yaw(), toTarget() + 12, 8), seq('UBW_Knight')[k:]), ([125], True, ['20/9', '0/0'])); run(500); G.LOCKED = None
def juggle(): G.LOCKED = ahead(3); G.PAD.on = LOCK; stick(toTarget() + 180, 1); run(8); button(CANE, hold=LOCK); G.PAD.on = 0; stick(); run(30); [(button(CANE), run(27)) for _ in range(4)]; run(500)
k = len(seq('UBW_Knight')); got = strikes(lambda: expect('tapped on: he stays up for the back slash and comes down with the lance', since(juggle), ['20/90', '20/94', '20/92', '0/1'])); expect('  launcher, back slash, crash', (got, seq('UBW_Knight')[k:]), ([125, 413, 118], ['20/9', '20/41', '20/21', '0/0'])); G.LOCKED = None; run(300)
stick(0, 1); run(700); G.LOCKED = ahead(12); G.PAD.on = LOCK; stick(180, 1); a = yaw(); run(14); expect('lock-on, the stick away: for a moment he goes on', near(yaw(), a, 12)); run(300); expect('  then he wheels as asked', ('20/26' in seq()[-4:], near(yaw(), 180, 10)), (True, True)); G.PAD.on = 0; G.LOCKED = None; stick(); run(900)
got = strikes(lambda: (setattr(G.PAD, 'on', LOCK), stick(yaw() + 180, 1), run(6), button(CANE, hold=LOCK), stick(), run(400))); expect('nobody locked on to: the launcher goes ahead', (got, seq()[-4]), ([125], '20/90')); G.PAD.on = 0; run(600); clean()
# riding past
def past(side, lock, hit=True, d=9):                     # at a gallop, the target ahead and a little aside: how far from his root does it pass, and on which side?
    stick(0, 1); run(900); t = ahead(d, side); G.FOES = L.table(); G.LOCKED = None
    if lock: G.LOCKED = t
    else: ev('foe')(t.x, t.z)
    if hit: button(CANE)
    best = (99, 0)
    for i in range(200):
        G.frame(.52); a = math.radians(yaw()); p = place(); dx, dz = t.x - p[0], t.z - p[1]; r = math.hypot(dx, dz)
        if r < best[0]: best = (r, math.cos(a) * dx - math.sin(a) * dz)
    G.LOCKED = None; G.FOES = L.table(); return round(best[1], 1)
for what, lock in (('locked on to', True), ('near by', False)):
    got = [past(x, lock) for x in (-3, -1.5, 0, 1.5)]; print('    a target %s, 3, 1.5 to his right, ahead, 1.5 to his left: passes at' % what, got, '(minus: to his right)'); expect('it passes on his right, where the sword is', all(-2.6 < x < -.9 for x in got))
expect('nobody struck at: he runs where the stick points', abs(past(0, False, False)) < .3); got = past(8, True); expect('one far aside is left alone', got > 5); stick(); run(900)
def charge(): G.PAD.on = LOCK; stick(toTarget(), 1); button(CANE, 200, hold=LOCK); G.PAD.on = LOCK; stick(); run(900)
p = place(); G.LOCKED = L.table(x=p[0] + 8, y=2, z=p[1] - 22); stick(toTarget(), 1); run(40); stick(); run(600)
got = strikes(lambda: expect('lock-on, towards it: the charge', since(charge)[:4], ['20/50', '20/51', '20/22', '1/1018'])); expect('the horse hits, then the lance', got, [483, 132]); expect('  through it and on', near(yaw(), toTarget() + 180, 40)); G.LOCKED = None
def back(): G.PAD.on = LOCK; stick(toTarget(), 1); button(CANE, 60, hold=LOCK); G.PAD.on = LOCK; until('he charges', lambda: seq()[-1] == '20/51'); stick(toTarget() + 180, 1); until('he wheels', lambda: seq()[-1] != '20/51'); run(200)
stick(0, 1); run(500); stick(); run(900); got = since(lambda: (setattr(G.PAD, 'on', LOCK), stick(yaw(), 1), button(CANE, 900, hold=LOCK))); expect('he charges as long as the button is held', got, ['20/50', '20/51']); got = since(lambda: run(30)); expect('  let go: the thrust', (got, seq('UBW_Knight')[-1]), (['20/22'], '20/54')); stick(); G.PAD.on = 0; run(900)
G.LOCKED = ahead(22); got = strikes(lambda: expect('the stick held back: about turn at the end of it', since(back)[:3], ['20/50', '20/51', '20/57'])); expect('  with the same hits', got, [483, 132]); G.PAD.on = 0; G.LOCKED = None; stick(); run(900)
stick(0, 1); run(900); k = len(seq('UBW_Knight')); got = since(lambda: (setattr(G.PAD, 'on', LOCK), button(CANE, 200, hold=LOCK), stick(), run(700)))[:2]; expect('out of the gallop the horse runs on, only the lance comes down', (got, seq('UBW_Knight')[k:][:3]), (['20/51', '20/22'], ['20/50', '20/51', '20/54'])); G.PAD.on = 0; run(600)
stick(0, 1); run(600); G.REQ = L.table(); k = len(seq('UBW_Knight')); got = since(lambda: (button(JUMP), run(25), button(CANE), run(260)))[:3]; expect('V Attack in the leap: leap and stab', (got, seq('UBW_Knight')[k:][:2], list(ev('REQ').values())[0]), (['1/300', '20/20', '1/1010'], ['20/20', '0/0'], 139))
def dive(d, out_of, late=25):                                     # where he comes down, from the target
    stick(0, 1) if out_of == 'gallop' else stick(); run(900); G.LOCKED = ahead(d); t = ev('LOCKED'); button(JUMP); run(late); button(CANE); until('in the air', lambda: ev('AIR')); until('down', lambda: not ev('AIR')); p = place(); G.LOCKED = None; return round(math.hypot(t.x - p[0], t.z - p[1]), 1)
got = [(d, o, dive(d, o)) for d, o in ((5, 'stand'), (9, 'stand'), (10, 'gallop'), (14, 'gallop'))]; print('    the dive comes down from its target at', got); expect('two metres before it', all(1.2 < x[2] < 2.8 for x in got))
def late(n): stick(); run(900); G.REQ = L.table(); G.LOCKED = ahead(6); G.PAD.on = LOCK; stick(toTarget(), 1); button(JUMP, hold=LOCK); stick(); until('in the air', lambda: ev('AIR')); run(n); t = ev('FRAMES'); button(CANE, hold=LOCK); until('hits', lambda: len(ev('REQ'))); G.PAD.on = 0; G.LOCKED = None; return list(ev('REQ').values())[0], round((ev('FRAMES') - t) * .52 / 60, 2)
got = [late(n) for n in (1, 15, 30, 45, 60, 75)]; print('    V Attack, lock-on and the stick at the target, later and later in the air: the lance comes down after', [x[1] for x in got], 's'); expect('always the lance, whatever the stick says', [x[0] for x in got], [139] * 6); stick(); run(900); clean()
# walls, pause, slow motion
stick(90, 1); run(200); G.WALLX = place()[0] + 15; run(900); expect('a wall stops him, nose and all', G.WALLX - 2.2 < place()[0] <= G.WALLX); G.WALLX = None; stick(); run(700)
awake = lambda: ev('NOW.UBW_Geryon.awake'); stick(0, 1); run(900); a = []; [(run(1), a.append(place())) for _ in range(200)]; d = [math.dist(x, y) for x, y in zip(a, a[1:])]; expect('at a gallop always the same speed, from loop to loop', max(d) - min(d) < .003); G.PAUSED = True; run(2); expect('the horse is switched off, and all that hangs on him, his fire too (out of the prefab by V\'s folder: the game\'s own)', awake(), not HAND); a = (place(), ev('NOW.UBW_Geryon.c["via.motion.Motion"].slots[0].f')); button(CANE); button(JUMP); stick(); run(200); b = (place(), ev('NOW.UBW_Geryon.c["via.motion.Motion"].slots[0].f')); expect('the pause menu: nothing moves', a == b); n = len(seq()); G.PAUSED = False; run(3); expect('  and on again after it', awake(), True); expect('and its buttons do nothing after it', len(seq()) - n <= 1); run(600)
stick(0, 1); run(700); a = place(); run(50); x = math.dist(a, place()); G.RATE = .2; run(2); a = place(); run(50); expect('in a hit stop he nearly stands', math.dist(a, place()) < x * .25); G.RATE = 1.0
# hurt, and hits on others
class_ = lambda s: L.execute(s); class_('DI={ set_field=function(s,k,x) s[k]=x end, get_field=function(s,k) return s[k] end, call=function(s) return { get_address=function() return "HC" end } end, Damage=100, DamageReaction=5 }; FOE={ call=function() return DYING end, get_field=function() return nil end }')
L.execute('HOOK.damageProc({nil,"HC",DI})'); expect('V is hurt but not thrown off', (ev('DI.Damage'), ev('DI.DamageReaction'), ev('HOOK.setDamageReaction({nil,ME:get_address()})')), (100, 0.0, 'skip'))
L.execute('DI.DamageReaction=5; DYING=false; HOOK.damageProc({nil,FOE,DI})'); a = (ev('DI.Damage'), ev('DI.DamageReaction')); L.execute('DYING=true; HOOK.damageProc({nil,FOE,DI})'); expect('his blows never kill', (a, ev('DI.Damage')), ((100, 5), 0.0)); clean()
# the end
gone = lambda: (ev('MADE'), ev('DREW'), bool(ev('shared.riding')), ev('shared.ridden')); y = ev('V.t.p.y'); expect('the game sees nothing of his button while he rides', ev('SEENIGHT'), SEEN0); print('    he never turns by more than %.1f degrees a tick (%s)' % (math.degrees(ev('WIDEST')), ev('WIDE'))); expect('no turn all at once', math.degrees(ev('WIDEST')) < 10); button(NIGHT); run(5); expect('the same button: V falls out of the saddle', (ev('STATE'), round(ev('V.t.p.y') - y, 3), gone()), ('BaseMove.Fall', 1.8, (ev('GONE'), True, False, None)))
def again(): G.STATE = 'BaseMove.Wait'; button(NIGHT, hold=BOOK); G.PAD.on = 0; until('he rides', lambda: ev('shared.riding')); run(20)
t0 = ev('FRAMES'); again(); print('    the second time he is there after %.1f s' % ((ev('FRAMES') - t0) * .52 / 60)); expect('called again, the group is not put in twice', ev('GROUPS'), 4); G.EVENT = 0x10; run(3); expect('a scene of the game: V out of the empty state', (ev('STATE'), gone()), ('BaseMove.Fall', (ev('GONE'), True, False, None))); G.EVENT = 0
again(); G.STATE = 'Damage.CatchBase.Catch'; run(3); expect('caught: the game keeps him', (ev('STATE'), gone()), ('Damage.CatchBase.Catch', (ev('GONE'), True, False, None)))
again(); G.HP = 0; expect('dead: the blow goes through', ev('HOOK.setDamageReaction({nil,ME:get_address()})'), None); run(10); expect('  and he is not left behind', (ev('STATE') != 'Event.IdleMode', gone()), (True, (ev('GONE'), True, False, None))); G.HP = 1000
again(); L.execute('NOW.UBW_Geryon.ok=false; GONE=GONE+1'); run(2); expect('the horse is taken away: V is back', (ev('DREW'), bool(ev('shared.riding'))), (True, False))
again(); G.HAVE = False; run(2); expect('no V: all gone', (bool(ev('shared.riding')), ev('MADE') - ev('GONE')), (False, 0)); G.HAVE = True; again(); G.CB.reset(); expect('a reset of the scripts gives V back', gone(), (ev('GONE'), True, False, None)); clean()
# the rider's give, and the arm in the slash
if FILE == '1':
    hangs = lambda: ev('NOW.UBW_Knight_reins.c["via.motion.Motion"].on'); again(); stick(); run(600); expect('the reins: a limp rope once they hang', hangs(), False); G.ASTRAY = True; seen = [(run(1), hangs())[1] for _ in range(60)]; G.ASTRAY = False; expect('  one comes over to the other side: hung anew, for a few frames', (bool(log('hung anew')), 2 <= seen.count(True) <= 12), (True, True)); run(20); expect('  and limp again', hangs(), False); button(NIGHT); run(3); clean()
def turned(joint): q = ev('NOW.UBW_Knight.t.Q and NOW.UBW_Knight.t.Q["%s"]' % joint); return math.degrees(2 * math.acos(min(1, abs(q.w)))) * (1 if q.x >= 0 else -1) if q else 0.0
def back(): return turned('Waist') / .35
again(); stick(); run(600); a = []; [(run(1), a.append(back())) for _ in range(200)]; print('    standing (the stand-in\'s saddle goes up and down 0.16 m in every gait): %.1f to %.1f degrees' % (min(a), max(a)))
stick(0, 1); run(900); a = []; [(run(1), a.append(back())) for _ in range(200)]; print('    at a gallop: %.1f to %.1f degrees forward' % (min(a), max(a))); expect('the rider goes with the horse at a gallop, forward, and not out of the saddle', (max(a) - min(a) > 6, min(a) > 0, max(a) < 35), (True, True, True))
G.PAUSED = True; run(3); x = back(); run(50); expect('  in the pause he stays as he is', abs(back() - x) < .01); G.PAUSED = False; stick(); run(25); print('    braking: %.1f degrees' % back()); run(900)
button(CANE); run(40); expect('in a slash he has his own motion, and the arm is swung out once', (round(abs(turned('Waist'))), round(abs(turned('R_UpperArm')))), (0, 30)); run(300); button(NIGHT); run(3); clean()
# at random, for minutes
again(); random.seed(5); slow = 0
for i in range(2500):
    stick(random.choice([None, 0, 45, 90, 135, 180, 225, 270, 315]), random.choice([.4, .7, 1, 1, 1])); G.LOCKED = L.table(x=place()[0] + random.uniform(-25, 25), y=2, z=place()[1] + random.uniform(-25, 25)) if random.random() < .5 else None; G.RATE = random.choice([1, 1, 1, 1, .2]); h = random.choice([0, LOCK]); G.PAD.on = h
    if random.random() < .7: button(random.choice([CANE, CANE, JUMP]), random.randint(1, 60), hold=h)
    a = place(); run(random.randint(1, 90), random.choice([.52, .5, 1.0])); assert not log('rror'), log('rror'); assert ev('shared.riding'), log('over')[-1]
from collections import Counter
print('    the horse as drawn is never further from V than %.2f m (%s)' % (ev('APART'), ev('APARTWHEN'))); expect('nobody else moves him (v0.88.1: 4.9 m for a frame in each round of the gallop)', ev('APART') < .35)
C = Counter(x.rsplit(' after', 1)[0] for x in ev('SHORT').values()); print('    motions that were only there for a moment:', sum(C.values()), C.most_common(12))
stick(); G.RATE = 1; G.PAD.on = 0; G.LOCKED = None; run(3000); expect('pressed at random for minutes: he comes to a stand, the knight sits', (seq()[-1], seq('UBW_Knight')[-1]), ('0/1', '0/0')); button(NIGHT); run(3); expect('and V is back', gone(), (ev('GONE'), True, False, None)); clean()
