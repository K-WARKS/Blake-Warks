"""Stand-in for the HUD's switch in src/spawn.lua.   usage: python3 tools/test_spawn.py src/spawn.lua"""
import sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, CB, DOWN, PAUSE, STORE = {}, {}, nil, false, {}; log={ info=function(s) LOG[#LOG+1]=s end }; Vector4f={ new=function() return {} end }; getV=function() end
KB={ call=function(_, m, k) assert(m=="isTrigger"); return DOWN==k end }; HUD={ ok=true, call=function(s, m, x) assert(m=="set_IsDrawOK"); s.ok=x end, set_field=function(s, k, x) assert(k=="dispTimer"); s.t=x end }
sdk={ find_type_definition=function(n) return { get_method=function(_, m) return n..":"..m end } end, hook=function(m, a, b) assert(m=="app.HudBase:checkDrawParameter"); PRE, POST = a, b end, to_managed_object=function(x) return x end,
  get_native_singleton=function() return 1 end, call_native_func=function() return KB end, get_managed_singleton=function(n) assert(n=="app.GameManager"); return { call=function() return PAUSE end } end }
thread={ get_hook_storage=function() return STORE end }
re={ on_pre_application_entry=function(_, f) CB.update=f end, on_frame=function(f) CB.frame=f end, on_pre_gui_draw_element=function(f) CB.gui=f end }
imgui={ checkbox=function(_, x) if TICK then TICK=nil; return true, not x end return false, x end, button=function() return false end, same_line=function() end, combo=function(_, x) return false, x end, slider_int=function(_, x) return false, x end, text=function() end }
function frame(k) DOWN=k; CB.update(); CB.frame(); HUD.ok=true; PRE({ 0, HUD }); POST(0); return HUD.ok, CB.gui() end''')
L.execute('MENU=(function()\n' + src + '\nend)()'); frame = L.globals().frame
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what); assert got == want, (what, got, want)
expect('at the start: all there', frame(), (True, True)); expect('F8: gone', (frame(119), frame()), ((False, False), (False, False)))
L.execute('PAUSE=true'); expect('the pause menu is there', frame(), (True, True)); L.execute('PAUSE=false'); expect('and gone after it', frame(), (False, False)); expect('F8 again: back', frame(119), (True, True))
L.execute('TICK=true; MENU()'); expect('by the menu, too', frame(), (False, False)); expect('F6 is another matter', frame(117), (False, False)); expect('no errors', [x for x in L.eval('LOG').values() if 'rror' in x or 'hud' in x or 'keyboard' in x], [])
