"""Stand-in for src/menu_blade.lua: Mirage Edge on V's back on the title screen.   usage: python3 tools/test_menu_blade.py src/menu_blade.lua"""
import sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, CB, SCENE, MADE, GLOW, ON = {}, {}, {}, {}, { EmissiveColor_High={ 1, 2, 3 } }, true; LOADED = true; log = { info=function(x) LOG[#LOG+1]=x end }; N = 0
Vector3f = { new=function(x,y,z) return { x, y, z } end }; Quaternion = { new=function(w,x,y,z) return { w, x, y, z } end }
function obj(kind, m) N = N + 1; local id = N; local o; o = { kind=kind, m=m, add_ref=function() return o end, get_address=function() return id end, call=function(s,k,...) local x=s.m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
function person(chest) local p = { draw=true, valid=true }; local tr; tr = obj("Transform", { get_GameObject=function() return p.o end, get_Next=function() return p.next end, getJointByName=function(n) assert(n=="Chest"); return chest end }); p.o = obj("GameObject", { get_Name="pl0200_ev", get_Transform=tr, get_Draw=function() return p.draw end, get_Valid=function() return p.valid end }); p.tr = tr; return p end
function thing() local b = { valid=true, drawn=nil }; b.mesh = obj("Mesh", { set_DrawDefault=function(x) b.drawn=x end, setMesh=function(h) b.file=h.path; b.mats=LOADED and 2 or 0; assert(b.drawn==false, "seen before it has its colour") end, set_Material=function(h) b.skin=h.path end, get_MaterialNum=function() return b.mats end })
  b.tr = obj("Transform", { set_Parent=function(p) b.parent=p end, set_ParentJoint=function(n) b.joint=n end, set_LocalPosition=function(p) b.at=p end, set_LocalRotation=function(q) b.turn=q end })
  b.o = obj("GameObject", { get_Transform=b.tr, get_Valid=function() return b.valid end, ["createComponent(System.Type)"]=function(t) assert(t=="via.render.Mesh"); return b.mesh end }); MADE[#MADE+1]=b; return b end
TYPES = { ["via.GameObject"]={ get_method=function(_, k) return { call=function(_, _, x) if k=="create(System.String)" then return thing().o end; assert(k=="destroy(via.GameObject)"); for _, b in ipairs(MADE) do if b.o==x then b.valid=false end end end } end }, ["via.SceneManager"]="SM" }
sdk = { create_managed_string=function(x) return x end, typeof=function(t) return t end, find_type_definition=function(t) return TYPES[t] end, get_native_singleton=function(t) return t end,
  call_native_func=function(_, _, k) assert(k=="get_CurrentScene"); return obj("Scene", { ["findGameObject(System.String)"]=function(n) return SCENE[n] end }) end,
  create_resource=function(kind, path) if BROKEN then return nil end return { add_ref=function(s) return s end, create_holder=function(_, h) assert(h==kind.."Holder"); return { path=path, add_ref=function(s) return s end } end } end }
re = { on_application_entry=function(n,f) assert(n=="UpdateBehavior"); CB[1]=f end, on_script_reset=function(f) CB.reset=f end }
shared = { on=function(k) return not (OFF and OFF[k]) end, edge={ look=function() if ON then return { x=.1, y=.2, z=-.3, q={ 1, 2, 3, 4 } }, GLOW end end, material=function(v, m) COLOUR = { v.EmissiveColor_High[1], m } end } }
function run(n) for _=1,n do CB[1]() end end
OTHER = person(true); T = obj("GameObject", {})
function knot(name, child, next) local tr, o; tr = obj("Transform", { get_GameObject=function() return o end, get_Child=function() return child() end, get_Next=function() return next end }); o = obj("GameObject", { get_Name=name, get_Transform=tr }); return o, tr end
HERE = nil; local hair = person(true); hair.o.m.get_Name = "pl0200_11_ev"; local _, chr = knot("Character", function() hair.next = HERE and HERE.tr; return hair.tr end); local _, set = knot("Location", function() return nil end, chr); ROOT = knot("m63_100c_Root", function() return set end)
-- where V stands: on the title screen; the menus' V, of the same name, is always there
function title(v) HERE = v; SCENE = { TitleMenuManager=T, pl0200_ev=OTHER.o, m63_100c_Root=ROOT } end
V = person(true)''')
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want)
L.execute('SCENE={ pl0200_ev=V.o }; run(100)'); expect('V in a cutscene, no title: nothing', ev('#MADE'), 0)
L.execute('title(nil); run(100)'); expect('the menus have a V, the title has none yet: nothing', ev('#MADE'), 0)
L.execute('title(V); run(20)'); expect('the title screen: one blade, not seen yet', (ev('#MADE'), ev('MADE[1].drawn')), (1, False)); expect('  on his chest joint, in its place', (ev('MADE[1].parent==V.tr'), ev('MADE[1].joint'), list(ev('MADE[1].at').values()), list(ev('MADE[1].turn').values())), (True, 'Chest', [.1, .2, -.3], [1, 2, 3, 4]))
expect('  the astral blade', (ev('MADE[1].file')[-15:], ev('MADE[1].skin')[-11:]), ('wp08_001_00.mesh'[-15:], 'Astral.mdf2')); L.execute('run(3)'); expect('  coloured, then seen', (ev('COLOUR[1]'), ev('COLOUR[2]==MADE[1].mesh'), ev('MADE[1].drawn')), (1, True, True))
L.execute('V.draw=false; run(1)'); expect('the menu shows Nero: hidden with V', ev('MADE[1].drawn'), False); L.execute('V.draw=true; run(1)'); expect('  and back', ev('MADE[1].drawn'), True)
L.execute('GLOW={ EmissiveColor_High={ 9, 9, 9 } }; run(20)'); expect('another colour chosen', ev('COLOUR[1]'), 9); L.execute('run(500)'); expect('still the same one', ev('#MADE'), 1)
L.execute('ON=false; run(20)'); expect('Mirage Edge off: gone', ev('MADE[1].valid'), False); L.execute('ON=true; run(25)'); expect('on again', (ev('#MADE'), ev('MADE[2].drawn')), (2, True))
L.execute('SCENE={}; run(20)'); expect('the title is left: gone', ev('MADE[2].valid'), False); L.execute('W=person(true); title(W); run(25); W.valid=false; MADE[3].valid=false; SCENE={}; run(30)'); expect('it went with the scene: no errors', (ev('#MADE'), len([x for x in ev('LOG').values() if 'error' in x])), (3, 0))
L.execute('LOG={}; LOADED=false; N0=#MADE; title(V); run(45); LOADED=true; run(45)'); expect('a cold start, the file not loaded yet: made anew until it is there, the empty ones gone, seen', (ev('#MADE - N0'), [ev('MADE[N0+%d].valid' % k) for k in (1, 2, 3)], ev('MADE[#MADE].drawn'), list(ev('LOG').values())), (3, [False, False, True], True, [])); L.execute('SCENE={}; run(20); while #MADE > 3 do table.remove(MADE) end')
L.execute('title(person(nil)); run(40)'); expect('no chest: nothing', ev('#MADE'), 3); L.execute('title(V); run(25); CB.reset()'); expect('scripts reset: gone', ev('MADE[4].valid'), False)
L.execute('LOG={}; (function() ' + src.replace('CB', 'CB') + '\nend)(); title(V); BROKEN=true; run(200)'); expect('a file is missing: said once, nothing left behind', (len(list(ev('LOG').values())), ev('MADE[#MADE].valid')), (1, False))
