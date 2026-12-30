"""Stand-in for src/ride_hints.lua : the controls of the ride on the screen.   usage: python3 tools/test_ride_hints.py src/ride_hints.lua"""
import sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, STORE, state, shared, CB = {}, {}, {}, {}, {}, nil; function save() end
KIND = { ["via.gui.MaterialText"]={ ["via.gui.Text"]=true }, ["via.gui.Text"]={ ["via.gui.Text"]=true }, ["via.gui.Control"]={ ["via.gui.TransformObject"]=true }, ["via.gui.Texture"]={} }
function el(kind, name, msg, kids) local o; o={ msg=msg, add_ref=function(s) return s end, get_type_definition=function() return { is_a=function(_,k) return KIND[kind][k]==true end, get_full_name=function() return kind end } end,
  call=function(_,k,x) if k=="get_Name" then return name elseif k=="get_Message" then return o.msg elseif k=="set_Message" then o.msg=x elseif k=="get_Next" then return o.next elseif k=="get_Child" then return kids and kids[1] else error(k) end end }
  if kids then for i=1,#kids-1 do kids[i].next=kids[i+1] end end; return o end
LIST = {}; function list(t) return { call=function(_,k,i) if k=="get_Count" then return #t elseif k=="get_Item" then return t[i+1] else error(k) end end } end
MM = { call=function(_,k,x) if k=="get_TutorialList" then return list(LIST) elseif k=="requestTutorialCommand" then LIST[#LIST+1]=x elseif k=="removeTutorialCommand" then for i=#LIST,1,-1 do if LIST[i]==x then table.remove(LIST,i) end end else error(k) end end }
sdk = { get_managed_singleton=function(n) assert(n=="app.MenuManager"); return MM end, create_managed_string=function(x) return x end, to_int64=function(x) return x end, to_managed_object=function(x) return x end,
  find_type_definition=function(t) assert(t=="app.ui7002GUI"); return { get_method=function(_,n) return n end } end, hook=function(m,a,z) HOOK[m]={ a, z } end }
thread = { get_hook_storage=function() return STORE end }; log = { info=function(x) LOG[#LOG+1]=x end }; re = { on_application_entry=function(n,f) assert(n=="LateUpdateBehavior"); CB=f end, on_script_reset=function(f) RESET=f end }; imgui = { checkbox=function(_,x) return false,x end, slider_float=function(_,x) return false,x end }
AT={ x=10,y=20,z=0 }; Vector3f={ new=function(x,y,z) return { x=x,y=y,z=z } end }; TOP={ add_ref=function(s) return s end, get_address=function() return 7 end, call=function(_,k,x) if k=="get_Position" then return AT else AT=x end end }
function box() local t={ el("via.gui.MaterialText","m_tutorial","TUTORIAL"), el("via.gui.Texture","m_command"), el("via.gui.Text","m_command_name",""), el("via.gui.Text","m_command_name_sub",""), el("via.gui.Text","m_command","") }; return el("via.gui.Control","c_command",nil,{ el("via.gui.Control","c_set",nil,t) }), t end
function frame() CB(); if #LIST>0 and not GUI then A,TA=box(); B,TB=box(); GUI={ get_field=function(_,k) if k=="topPanel" then return TOP end; assert(k=="commandPanel"); return list({ A, B }) end }; for i=0,1 do HOOK.setupCommandPanel[1]{ 0, GUI, i }; HOOK.setupCommandPanel[2](0) end elseif #LIST==0 then GUI=nil end; if GUI then HOOK.doUpdate[1]{ 0, GUI }; HOOK.doUpdate[2](0) end end
''')
L.execute('(function() ' + src + '\nend)()'); ev = L.eval
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '|', got); assert got == want, (what, got, want, list(ev('LOG').values()))
L.execute('frame()'); expect('nothing without a ride', ev('#LIST'), 0)
L.execute('shared.ridden={ k={}, old=0 }; frame(); frame()'); expect('a ride: two boxes, our titles, the rest left', (ev('#LIST'), ev('TA[3].msg'), ev('TB[3].msg'), ev('TA[1].msg'), ev('TA[4].msg')), (2, 'BEHEMOTH BONDAGE', 'ATTACK', 'TUTORIAL', '')); expect('two lines', ev('TA[5].msg').count('\r\n'), 1)
L.execute('shared.ridden.old=0x1010; frame()'); expect('lock-on held', (ev('TA[3].msg'), ev('TB[3].msg')), ('SPECIAL ATTACKS', 'RAMPAGE')); L.execute('shared.ridden.old=0; frame()'); expect('and let go', ev('TA[3].msg'), 'BEHEMOTH BONDAGE')
L.execute('shared.ridden.ending="x"; frame()'); expect('its end: gone', ev('#LIST'), 0)
L.execute('LIST={ 28 }; GUI=nil; shared.ridden={ k={}, old=0 }; frame()'); expect('the game has its own there: left alone', (ev('#LIST'), ev('TA[3].msg')), (1, ''))
L.execute('LIST={}; GUI=nil; frame(); state.ride.hints=false; frame()'); expect('switched off', ev('#LIST'), 0); L.execute('state.ride.hints=true; frame(); RESET()'); expect('Reset Scripts takes them away', ev('#LIST'), 0)
L.execute('GUI=nil; LIST={}; state.ride.hints=true; shared.ridden=nil; frame(); shared.ridden={ k={ name="app.Em0103", joint="x" }, old=0 }; frame(); frame()'); expect('the Queen: her own', (ev('TA[3].msg'), ev('TB[3].msg')), ('EMPUSA QUEEN DETHRONED', 'ATTACK')); L.execute('shared.ridden.old=0x10; frame()'); expect('and her second page', (ev('TA[3].msg'), ev('TB[3].msg'), ev('TA[5].msg').count('\n')), ('SPECIAL ATTACKS', 'ROYAL RUSHDOWN', 1))
L.execute('shared.ridden=nil; frame(); GUI=nil; shared.ridden={ k={ name="app.Em0500" }, old=0 }; frame()'); expect('a demon without texts: nothing', ev('#LIST'), 0)
expect('errors', [x for x in ev('LOG').values() if 'error' in x], [])
