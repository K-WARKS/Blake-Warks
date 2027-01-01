"""Stand-in for the bare test of Knightfall in src/geryon.lua: files that load late, gaits with start and stop round V, moves in the order Capcom cut them, the rider.   usage: python3 tools/test_geryon.py src/geryon.lua"""
import sys, math
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute(r'''
LOG, CB, LATE, MADE, GONE, HAVE, ALL = {}, {}, 0, 0, 0, true, {}; log={ info=function(s) LOG[#LOG+1]=s end }
Vector3f={ new=function(x,y,z) return {x=x,y=y,z=z} end }; Quaternion={ new=function(w,x,y,z) return {w=w,x=x,y=y,z=z} end }
-- frames, way, turn (degrees) of each motion, from the files
H={ ["0/1"]={269,0}, ["1/1000"]={169,8.8}, ["1/1001"]={169,8.8}, ["1/1002"]={169,8.8}, ["1/1003"]={86,3.9}, ["1/1006"]={83,3.1}, ["1/1010"]={144,27.82}, ["1/1011"]={144,27.82}, ["1/1012"]={144,27.82}, ["1/1013"]={95,9.7}, ["1/1018"]={87,8.5},
  ["20/0"]={86,12.1}, ["20/22"]={63,20}, ["20/23"]={63,20}, ["20/24"]={63,20}, ["1/300"]={97,21.5}, ["20/20"]={98,17.2,63}, ["20/45"]={139,3.1}, ["20/90"]={105,-1}, ["20/94"]={63,-.2}, ["20/92"]={58,-.8}, ["20/50"]={133,22.4}, ["20/51"]={63,20}, ["20/57"]={187,15,-180} }
K={ ["0/0"]={190}, ["20/20"]={98}, ["20/45"]={139}, ["20/90"]={105}, ["20/94"]={63}, ["20/92"]={133}, ["20/50"]={133}, ["20/51"]={62}, ["20/54"]={187}, ["20/40"]={70}, ["20/43"]={98}, ["20/41"]={77}, ["20/12"]={70}, ["20/14"]={120}, ["20/9"]={125} }
W={ ["20/9999"]={30} }; for _, i in ipairs{0,1,2,6,12,13,14,15,20,21,40,41,42,43,50,51,54,80,81,82,92} do W["20/"..i]={99} end
local function obj(t) t.add_ref=function(s) return s end; t.get_address=function(s) return tostring(s) end; t.call=function(s, m, ...) local f=s[m]; if not f then error("no such call: "..tostring(m), 2) end; return f(s, ...) end; t.set_field=function(s,k,x) s[k]=x end; return t end
local function layer() return obj{ rate=1, f=0, wrap=0, log={}, changeMotion=function(s,b,i,at,blend) local k=b.."/"..i; assert(s.list[k], "no motion "..k); s.next={b,i,at,k}; s.log[#s.log+1]=k end, set_Speed=function(s,x) s.rate=x end, set_WrapMode=function(s,x) s.wrap=x end, set_Frame=function(s,x) s.f=x; SYNC=(SYNC or 0)+1 end,
    set_BlendRate=function(s,x) assert(x>=0 and x<=1); s.w=x end, set_BlendMode=function(s,x) s.m=x end, get_Frame=function(s) return s.f end, get_MotionBankID=function(s) return s.b end, get_MotionID=function(s) return s.i end } end
local function transform(go) return obj{ p={x=0,y=0,z=0}, q={w=1,x=0,y=0,z=0}, set_Position=function(s,p) s.p=p end, get_Position=function(s) return s.p end, set_Rotation=function(s,q) s.q=q end, get_Rotation=function(s) return s.q end, set_LocalScale=function(s,x) s.k=x.x end, set_Parent=function(s,x) assert(x) s.up=x end, set_ParentJoint=function(s,n) s.at=n end,
    set_LocalPosition=function() end, set_LocalRotation=function() end, set_SameJointsConstraint=function(s,x) s.same=x end, get_AxisZ=function() return {x=0,y=0,z=1} end, getJointByName=function(s,n) return obj{ get_Position=function() if n=="L_Rein_00_const" or n=="R_Rein_00_const" then return {x=5,y=4,z=9} end; if n=="L_WeaponHand" then return {x=5,y=3,z=7} end; return {x=s.p.x,y=s.p.y+(n=="Head" and 3 or .08),z=s.p.z} end, get_Rotation=function() return {w=1,x=0,y=0,z=0} end, set_LocalScale=function(_,x) s.small=x.x end, set_Position=function(_,p) s.J=s.J or {}; s.J[n]=p end, set_Rotation=function(_,q) s.Q=s.Q or {}; s.Q[n]=q end } end } end
local function component(go, t)
    if t=="via.render.Mesh" then return obj{ draw=true, set_DrawDefault=function(s,x) s.draw=x end, setMesh=function(s,h) assert(h.kind=="via.render.MeshResource"); s.ok=LATE<=0 end, set_Material=function(s,h) assert(h.kind=="via.render.MeshMaterialResource") end, get_MaterialNum=function(s) return s.ok and 2 or 0 end } end
    if t=="via.motion.Motion" then return obj{ mode=0, slots={}, set_MotionBankAsset=function(s,h) assert(h.kind=="via.motion.MotionBankResource") end, setLayerCount=function(s,n) s.n=n end, getLayer=function(s,i) return s.slots[i] end, setLayer=function(s,i,x) assert(i<s.n); x.list=go.name=="UBW_Geryon" and H or go.name=="UBW_Knight_lance" and W or K; s.slots[i]=x end, set_RootMotion=function(s,m) s.mode=m end, ["hasMotion(System.UInt32, System.UInt32)"]=function() return LATE<=0 end } end
    if t=="via.motion.Chain" then return obj{ timing=1, get_UpdateTiming=function(s) return s.timing end, set_UpdateTiming=function(s,x) s.timing=x end, restart=function(s) s.again=true end, set_ChainAsset=function(s,h) assert(h.kind=="via.motion.ChainResource") end } end
    if t=="via.motion.JointConstraints" then return obj{ slots={}, setLayerCount=function() end, getLayer=function() end, setLayer=function() end } end
    if t=="via.relib.effect.behavior.ReLibEPVStandardChild" then return obj{} end
    if t=="via.effect.script.ObjectEffectManager" then FIRST=NOW.UBW_Knight_lance and 1 or 0; return obj{} end
end
local function object(name) local go; go=obj{ name=name, ok=true, c={}, get_Valid=function(s) return s.ok end, get_Transform=function(s) return s.t end, ["createComponent(System.Type)"]=function(s,t) local c=component(s,t); s.c[t]=c; return c end }; go.t=transform(go); return go end
V=object("V"); V.t.p={x=10,y=2,z=20}; ME=obj{ get_GameObject=function() return V end }; getV=function() return HAVE and ME or nil end; NOW={}
sdk={ typeof=function(t) return t end, create_managed_string=function(s) return s end, create_resource=function(k,p) return { add_ref=function(s) return s end, create_holder=function(_,h) assert(h==k.."Holder"); return obj{ kind=k } end } end,
    create_instance=function(n) if n=="via.motion.TreeLayer" then return layer() end; if n=="via.Prefab" then return obj{ [".ctor"]=function() end, set_Path=function(s,p) s.path=p end, set_Standby=function() end } end; assert(n=="via.motion.JointConstraintsLayer"); return obj{ set_JointConstraintsAsset=function() end } end,
    find_type_definition=function(n) assert(n=="via.GameObject"); return { get_method=function(_,m) return { call=function(_,_,x) if m=="create(System.String)" then MADE=MADE+1; LATE=LATE-1; local g=object(x); NOW[x]=g; return g end; assert(m=="destroy(via.GameObject)"); x.ok=false; GONE=GONE+1 end } end } end }
re={ on_pre_application_entry=function(_,f) CB.update=f end, on_application_entry=function(_,f) CB.late=f end, on_script_reset=function(f) CB.reset=f end }
imgui={ tree_node=function() return true end, tree_pop=function() end, same_line=function() end, text=function(s) SAID=s end, button=function(s) SEEN[s]=true; if PRESS==s then PRESS=nil; return true end; return false end, slider_float=function(_,x) return false,x end, combo=function(_,x) if PICK then x=PICK; PICK=nil; return true,x end; return false,x end }
local function run(l, dt) if l.next then l.b,l.i,l.f,l.key=l.next[1],l.next[2],l.next[3],l.next[4]; l.next=nil; return 0 end; if not l.key then return 0 end; local n=l.list[l.key][1]; local a=l.f; l.f=l.f+dt*l.rate; local d=l.f-a; if l.f>=n then if l.wrap==2 then l.f=l.f-n else d=n-a; l.f=n end end; return d/n end
function frame(dt)                                       -- the game after our script: the motions go on, the way goes onto the horse
    CB.update()
    for _, n in ipairs{ "UBW_Geryon", "UBW_Knight", "UBW_Knight_lance" } do local g=NOW[n]; local m=g and g.ok and g.c["via.motion.Motion"]; if m then for i=0,1 do local l=m.slots[i]; if l then local r=run(l,dt)
        if i==0 and m.mode==2 and l.key then local w=H[l.key]; local a=2*math.atan(g.t.q.y,g.t.q.w); local d=w[2]*r*g.t.k; g.t.p={x=g.t.p.x+d*math.sin(a),y=g.t.p.y+.01,z=g.t.p.z+d*math.cos(a)}; if w[3] then a=a+math.rad(w[3])*r; g.t.q={w=math.cos(a/2),x=0,y=math.sin(a/2),z=0} end end end end end end
    CB.late()
end
function press(s) PRESS=s; SEEN={}; MENU(); assert(not PRESS, "no button "..s) end''')
L.execute('MENU=(function()\n' + src + '\nend)()'); G = L.globals(); G.SEEN = L.table()
def expect(what, got, want=True): print('ok  ' if got == want else 'FAIL', what, '' if got == want else (got, want)); assert got == want, (what, got, want)
def run(n, dt=0.52):
    P = []
    for _ in range(n): G.frame(dt); t = G.NOW.UBW_Geryon.t; P.append((t.p.x, t.p.z, 2 * math.atan2(t.q.y, t.q.w)))
    return P
def log(s): return [x for x in L.eval('LOG').values() if s in x]
def clean(): expect('no errors', [x for x in L.eval('LOG').values() if 'rror' in x or 'no such' in x or 'no motion' in x], [])
def seq(who, k=0): return list(L.eval('NOW.%s.c["via.motion.Motion"].slots[%d].log' % (who, k)).values())
def key(): return L.eval('NOW.UBW_Geryon.c["via.motion.Motion"].slots[0].key')
def at(what, t): return next(i for i in range(6000) if (G.frame(0.52), key() == t)[1]) if key() != t else 0
G.LATE = 5; G.press('Put Geryon here'); [G.frame(.52) for _ in range(40)]; expect('nothing made before the files had time', G.MADE, 0); [G.frame(.52) for _ in range(400)]
expect('he is there, with fire', (L.eval('NOW.UBW_Geryon.c["via.render.Mesh"].draw'), 'gallery' in L.eval('NOW.UBW_Geryon.c["via.effect.script.ObjectEffectManager"].DataContainer.path')), (True, True)); expect('a rider of six parts in the saddle', (L.eval('NOW.UBW_Knight.t.at'), bool(log('rider 3 made')), '6 parts' in log('rider 3')[0]), ('Stomach', True, True))
expect('the helmet shrunk, V\'s head where it was', (L.eval('NOW.UBW_Knight.t.small') < .01, round(L.eval('NOW.UBW_Knight_face.t.p.y + 1.7467 + .045 - NOW.UBW_Knight.t.p.y'), 3)), (True, 3.0)); clean()
J = L.eval('NOW.UBW_Knight_reins.t.J'); expect('the reins at the bit, their other ends left to the knight', (sorted(J.keys()), (J['L_Rein_00_const'].x, J['L_Rein_00_const'].y, J['L_Rein_00_const'].z), len(list(L.eval('NOW.UBW_Knight_reins.t.Q').keys()))), (['L_Rein_00_const', 'R_Rein_00_const'], (5, 4, 9), 2))
expect('hung as the game hangs them: horse, knight, reins', (L.eval('NOW.UBW_Knight_reins.t.up == NOW.UBW_Knight.t'), L.eval('NOW.UBW_Knight.t.up == NOW.UBW_Geryon.t'), L.eval('NOW.UBW_Knight_reins.t.same')), (True, True, True))
expect('all three cloths last in the picture, and begun anew when shown', [(L.eval('NOW.%s.c["via.motion.Chain"].timing' % n), L.eval('NOW.%s.c["via.motion.Chain"].again' % n)) for n in ('UBW_Knight_reins', 'UBW_Knight_mantle')] + [L.eval('NOW.UBW_Geryon.c["via.motion.Chain"].timing')], [(4, True), (4, True), 4])
mark = lambda n: L.eval('NOW.UBW_Knight_%s.c["via.relib.effect.behavior.ReLibEPVStandardChild"].RelationChildId' % n); expect('weapon and mantle marked for their effects', (mark('lance'), mark('mantle')), (0, 1)); expect('before the fire was lit', L.eval('FIRST') > 0)
for name, start, loop, stop in (('Walk', '1/1003', '1/1000', '1/1006'), ('Canter', '1/1013', '1/1010', '1/1018'), ('Gallop', '20/0', '20/22', '1/1018')):
    n = len(seq('UBW_Geryon')); G.press(name); run(6000); P = run(600); r = [math.hypot(x - 10, z - 20) for x, z, _ in P]; expect(name + ': round V at 10 m', abs(sum(r) / len(r) - 10) < .8 and max(r) - min(r) < .5); w = L.eval('NOW.UBW_Geryon.c["via.motion.Motion"].slots[1].w')
    expect(name + ': bent, not all the way', .1 < w < .95); G.press('Stand'); run(900); expect(name + ': starts, goes, stops, stands', seq('UBW_Geryon')[n:], [start, loop, stop, '0/1']); a = run(1)[0]; b = run(100)[-1]; expect(name + ': and stays there', math.dist(a[:2], b[:2]) < .01); clean()
n = len(seq('UBW_Geryon')); G.press('Leap and stab'); run(900); expect('a leap from the stand: with a run', seq('UBW_Geryon')[n:], ['1/1013', '20/20', '1/1018', '0/1']); expect('and the knight\'s own with it', '20/20' in seq('UBW_Knight'))
n = len(seq('UBW_Geryon')); G.press('Canter'); run(600); G.press('Leap'); run(20); G.press('Back kick'); run(1500); expect('out of the canter, a press in the leap waits for its end, and he canters on', seq('UBW_Geryon')[n:], ['1/1013', '1/1010', '1/300', '20/45', '1/1010']); clean()
n, k = len(seq('UBW_Geryon')), len(seq('UBW_Knight')); G.press('Slash'); run(600); expect('a slash while he canters', (seq('UBW_Geryon')[n:], seq('UBW_Knight')[k:]), ([], ['20/40', '20/43', '0/0'])); expect('the weapon goes along', seq('UBW_Knight_lance')[-3:], ['20/40', '20/43', '20/9999'])
G.press('Stand'); run(600); n, k = len(seq('UBW_Geryon')), len(seq('UBW_Knight')); G.press('Lance charge'); run(1500); expect('lance charge', (seq('UBW_Geryon')[n:], seq('UBW_Knight')[k:]), (['20/50', '20/51', '20/57', '0/1'], ['20/50', '20/51', '20/54', '0/0'])); n, k = len(seq('UBW_Geryon')), len(seq('UBW_Knight')); G.press('Stamp'); run(900); expect('stamp: his end is the longer one', (seq('UBW_Geryon')[n:], seq('UBW_Knight')[k:]), (['20/90', '20/94', '20/92', '0/1'], ['20/90', '20/94', '20/92', '0/0']))
G.press('Canter'); run(3000); expect('after a turn by 180 degrees he still finds the circle', abs(math.hypot(run(1)[0][0] - 10, run(1)[0][1] - 20) - 10) < .8); clean()
import random; random.seed(3); B = ['Stand', 'Walk', 'Canter', 'Gallop', 'Leap', 'Leap and stab', 'Stamp', 'Lance charge', 'Back kick', 'Slash', 'Slash behind', 'Cleave', 'Thrust up']
far = 0
for _ in range(700): clean_ = log("error"); assert not clean_, (clean_, log("button")[-4:]); G.press(random.choice(B)); P = run(random.randint(1, 260)); far = max(far, max(math.hypot(x - 10, z - 20) for x, z, _ in P))
G.press('Stand'); run(3000); expect('pressed at random for minutes: he comes to a stand', key(), '0/1'); expect('and the knight sits', seq('UBW_Knight')[-1], '0/0'); print('    farthest from V: %.0f m' % far); clean()
G.PICK = 2; G.MENU(); [G.frame(.52) for _ in range(200)]; expect('the knight with his own head', 'rider 2 made' in log('rider')[-1]); G.PICK = 1; G.MENU(); [G.frame(.52) for _ in range(200)]; expect('nobody, and the fire all the same', (G.MADE - G.GONE, bool(L.eval('NOW.UBW_Geryon.c["via.effect.script.ObjectEffectManager"]'))), (1, True)); G.press('Send him away'); expect('sent away', G.MADE, G.GONE)
G.PICK = 3; G.press('Put Geryon here'); [G.frame(.52) for _ in range(400)]; G.HAVE = False; G.frame(.52); expect('no V: all gone', G.MADE, G.GONE); G.HAVE = True; G.press('Put Geryon here'); [G.frame(.52) for _ in range(400)]; G.CB.reset(); expect('a reset of the scripts takes them along', G.MADE, G.GONE); clean()
