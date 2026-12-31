"""Stand-in for the bare test of Geryon in src/geryon.lua: files that load late, the way tried out, gaits round V, hooves that don't slide.   usage: python3 tools/test_geryon.py src/geryon.lua"""
import sys, math
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute(r'''
LOG, CB, LATE, MADE, GONE, HAVE = {}, {}, 0, 0, 0, true; log={ info=function(s) LOG[#LOG+1]=s end }
Vector3f={ new=function(x,y,z) return {x=x,y=y,z=z} end }; Quaternion={ new=function(w,x,y,z) return {w=w,x=x,y=y,z=z} end }
local LEN, WAY = { ["0/1"]=269, ["1/1001"]=169, ["1/1010"]=144, ["1/1011"]=144, ["20/23"]=63, ["1/300"]=97, ["20/90"]=105, ["20/92"]=58, ["20/45"]=139 }, { ["1/1010"]=27.82 }
local function obj(t) t.add_ref=function(s) return s end; t.get_address=function(s) return tostring(s) end; t.call=function(s, m, ...) local f=s[m]; if not f then error("no such call: "..tostring(m), 2) end; return f(s, ...) end; return t end
function layer() return obj{ rate=1, f=0, len=1, wrap=0, changeMotion=function(s,b,i,at) local k=b.."/"..i; assert(LEN[k], "no motion "..k); s.next={b,i,at,k} end, set_Speed=function(s,x) s.rate=x end, set_WrapMode=function(s,x) s.wrap=x end,
    get_Frame=function(s) return s.f end, get_MotionBankID=function(s) return s.b end, get_MotionID=function(s) return s.i end } end
local function transform(go) return obj{ p={x=0,y=0,z=0}, set_Position=function(s,p) s.p=p end, get_Position=function(s) return s.p end, set_Rotation=function(s,q) s.q=q end, set_LocalScale=function(s,x) s.k=x.x end, set_Parent=function(s,x) assert(x) s.up=x end,
    set_SameJointsConstraint=function(s,x) s.same=x end, get_AxisZ=function() return {x=0,y=0,z=1} end, getJointByName=function(s,n) return obj{ get_Position=function() local h={ root=0, L_Toe=0.18, Head=5 }; local d=n=="root" and (s.off or 0) or 0; return {x=s.p.x+d,y=s.p.y+h[n]*(s.k or 1),z=s.p.z} end } end } end
local function component(go, t)
    if t=="via.render.Mesh" then return obj{ draw=true, set_DrawDefault=function(s,x) s.draw=x end, setMesh=function(s,h) assert(h.kind=="via.render.MeshResource"); s.ok=LATE<=0 end, set_Material=function(s,h) assert(h.kind=="via.render.MeshMaterialResource") end, get_MaterialNum=function(s) return s.ok and 2 or 0 end } end
    if t=="via.motion.Motion" then return obj{ mode=0, slots={}, set_MotionBankAsset=function(s,h) assert(h.kind=="via.motion.MotionBankResource") end, setLayerCount=function(s,n) s.n=n end, getLayer=function(s,i) return s.slots[i] end, setLayer=function(s,i,x) assert(i<s.n); s.slots[i]=x end, set_RootMotion=function(s,m) s.mode=m end, ["hasMotion(System.UInt32, System.UInt32)"]=function() return LATE<=0 end } end
    if t=="via.motion.Chain" then return obj{ set_ChainAsset=function(s,h) assert(h.kind=="via.motion.ChainResource") end } end
    if t=="via.motion.JointConstraints" then return obj{ slots={}, setLayerCount=function() end, getLayer=function() end, setLayer=function() end } end
end
local function object(name) local go; go=obj{ name=name, ok=true, c={}, get_Valid=function(s) return s.ok end, get_Transform=function(s) return s.t end, ["createComponent(System.Type)"]=function(s,t) local c=component(s,t); s.c[t]=c; return c end }; go.t=transform(go); return go end
V=object("V"); V.t.p={x=10,y=2,z=20}; ME=obj{ get_GameObject=function() return V end }; getV=function() return HAVE and ME or nil end; NOW={}
sdk={ typeof=function(t) return t end, create_managed_string=function(s) return s end, create_resource=function(k,p) return { add_ref=function(s) return s end, create_holder=function(_,h) assert(h==k.."Holder"); return obj{ kind=k } end } end,
    create_instance=function(n) if n=="via.motion.TreeLayer" then return layer() end; assert(n=="via.motion.JointConstraintsLayer"); return obj{ set_JointConstraintsAsset=function() end } end,
    find_type_definition=function(n) assert(n=="via.GameObject"); return { get_method=function(_,m) return { call=function(_,_,x) if m=="create(System.String)" then MADE=MADE+1; LATE=LATE-1; local g=object(x); NOW[x]=g; return g end; assert(m=="destroy(via.GameObject)"); x.ok=false; GONE=GONE+1 end } end } end }
re={ on_pre_application_entry=function(_,f) CB.update=f end, on_script_reset=function(f) CB.reset=f end }
imgui={ tree_node=function() return true end, tree_pop=function() end, same_line=function() end, text=function(s) SAID=s end, button=function(s) SEEN[s]=true; if PRESS==s then PRESS=nil; return true end; return false end, slider_float=function(_,x) return false,x end, checkbox=function(n,x) if TICK then TICK=nil; return true,true end; return false,x end }
function frame(dt)                                       -- the game after our script: the motion goes on; mode 1 carries the object, 3 the joint, the others nothing
    CB.update(); local g=NOW.UBW_Geryon; if not g or not g.ok then return end; local m=g.c["via.motion.Motion"]; local l=m and m.slots[0]; if not l then return end
    if l.next and not l.wait then l.wait=true; return elseif l.next then l.b,l.i,l.f,l.len,l.key=l.next[1],l.next[2],l.next[3],LEN[l.next[4]],l.next[4]; l.next,l.wait=nil,nil end
    if not l.key then return end; local d=dt*l.rate; l.f=l.f+d; if l.f>=l.len then if l.wrap==2 then l.f=l.f-l.len else l.f=l.len end end
    local w=(WAY[l.key] or 0)*d/l.len; if m.mode==1 then g.t.p={x=g.t.p.x,y=g.t.p.y,z=g.t.p.z+w} end; g.t.off=m.mode==3 and 1.0 or 0
end
function press(s) PRESS=s; SEEN={}; MENU(); assert(not PRESS, "no button "..s) end''')
L.execute('MENU=(function()\n' + src + '\nend)()'); G = L.globals(); G.SEEN = L.table()
def expect(what, got, want=True): print('ok  ' if got == want else 'FAIL', what, '' if got == want else (got, want)); assert got == want, (what, got, want)
near = lambda a, b, e: abs(a - b) <= e
def run(n, dt=0.52):
    P = []
    for _ in range(n): G.frame(dt); p = G.NOW.UBW_Geryon.t.p; P.append((p.x, p.y, p.z))
    return P
def log(s): return [x for x in L.eval('LOG').values() if s in x]
def clean(): expect('no errors', [x for x in L.eval('LOG').values() if 'rror' in x], [])
G.LATE = 5; G.press('Put Geryon here')
for _ in range(40): G.frame(0.52)
expect('nothing made before the files had time', G.MADE, 0)
for _ in range(400): G.frame(0.52)
expect('made anew until the files were there', bool(log('made at try')) and G.MADE >= 4); expect('the empty ones are gone', G.MADE - G.GONE, 2)
expect('all five ways tried', len(log('root mode')), 5); expect('one that keeps him in his place', log('taken')[0][-1], '0'); m = L.eval('NOW.UBW_Geryon.c["via.render.Mesh"].draw'); expect('and only then seen', m)
p = run(5)[-1]; expect('he stands before V, at his size, on V\'s ground', (round(math.hypot(p[0] - 10, p[2] - 20), 2), p[1], L.eval('NOW.UBW_Geryon.t.k')), (8.0, 2, 0.42)); clean()
for name, way, frames in (('Walks', 8.8, 169), ('Canters', 27.82, 144), ('Gallops', 20.0, 63)):
    G.press(name); run(60); P = run(1200); want = way / frames * 0.52 * 1.5 * 0.42; step = [math.dist(a, b) for a, b in zip(P, P[1:])]
    expect(name + ': as far a frame as his hooves go', near(min(step), want, want * .03) and near(max(step), want, want * .03)); expect(name + ': round V', all(near(math.hypot(x - 10, z - 20), 8.0, .02) for x, _, z in P))
    a, b = P[-2], P[-1]; q = L.eval('NOW.UBW_Geryon.t.q'); yaw = 2 * math.atan2(q.y, q.w); expect(name + ': he looks where he goes', near(math.cos(yaw - math.atan2(b[0] - a[0], b[2] - a[2])), 1, .001))
    side = (10 - b[0]) * math.cos(yaw) - (20 - b[2]) * math.sin(yaw); expect(name + ': V on the side he is bent to (his left, +x)', side > 7.9)
for name, metres in (('Leaps', 21.48), ('Kicks backwards', 3.11), ('Rears up and stamps', -1.03 - .84)):
    a = run(1)[0]; q = L.eval('NOW.UBW_Geryon.t.q'); yaw = 2 * math.atan2(q.y, q.w); G.press(name); b = run(420)[-1]; on = (b[0] - a[0]) * math.sin(yaw) + (b[2] - a[2]) * math.cos(yaw)
    expect(name + ': %.1f m, and he stands again' % (metres * .42), near(on, metres * .42, .35) and L.eval('NOW.UBW_Geryon.c["via.motion.Motion"].slots[0].key') == '0/1')
G.press('Canters'); run(50); a = run(1)[0]; b = run(200, 0.0)[-1]; expect('the game paused: he stands still', near(math.dist(a, b), 0, .1)); clean()
G.press('Send him away'); expect('sent away', G.MADE, G.GONE); G.TICK = True; G.press('Put Geryon here'); [G.frame(.52) for _ in range(400)]; expect('with cloth and helper joints', 'joints true, cloth true' in log('made at try')[-1])
G.HAVE = False; G.frame(.52); expect('no V: he goes', G.MADE, G.GONE); clean()
G.HAVE = True; G.press('Put Geryon here'); [G.frame(.52) for _ in range(300)]; G.CB.reset(); expect('a reset of the scripts takes him along', G.MADE, G.GONE); clean()
