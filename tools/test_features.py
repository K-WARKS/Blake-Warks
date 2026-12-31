"""Stand-in for the script's menu: each feature's options only while it is on.   usage: python3 tools/test_features.py <the packaged script>"""
import sys
from lupa.lua54 import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); code = open(sys.argv[1], encoding='utf8').read()
L.execute(r'''
local nop; nop = setmetatable({}, { __index=function() return nop end, __call=function() return nop end })
json = { load_file=function(f) return CONFIG and f=="unlimited_blake_works.json" and CONFIG or nil end, dump_file=function(f, s) SAVED = s end }; log = { info=function(s) end }
sdk = setmetatable({ PreHookResult={}, get_managed_singleton=function() return nil end, hook=function() end, find_type_definition=function() return nop end }, { __index=function() return function() return nop end end })
re = setmetatable({ on_draw_ui=function(f) UI = f end }, { __index=function() return function() end end }); thread = nop
SHUT, CLICK, OUT, AT = {}, nil, {}, 0
local function say(x) OUT[#OUT+1] = string.rep("  ", AT)..x end
imgui = { tree_node=function(n) say("+ "..n); if SHUT[n] then return false end; AT = AT + 1; return true end, tree_pop=function() AT = AT - 1 end, indent=function() AT = AT + 1 end, unindent=function() AT = AT - 1 end,
  checkbox=function(n, x) assert(type(x)=="boolean", n); say((x and "[x] " or "[ ] ")..n); if CLICK==n then return true, not x end; return false, x end, combo=function(n, x) say(n); if CLICK==n then return true, 4 end; return false, x end,
  color_edit3=function(n, x) say(n); return false, x end, button=function(n) say("("..n..")"); return CLICK==n end, text=function(n) say(n) end, same_line=function() end, set_next_item_open=function() end, slider_int=function(_, x) return false, x end,
  is_item_hovered=function() return true end, set_tooltip=function(x) assert(type(x)=="string") end }
Vector3f = { new=function(x,y,z) return { x=x, y=y, z=z } end }; Vector4f = { new=function(...) return { ... } end }; Quaternion = Vector4f; ValueType = nop
function draw(click) CLICK, OUT, AT = click, {}, 0; UI(); CLICK = nil; assert(AT==0, "a tree or an indent left open"); return table.concat(OUT, "\n") end
''')
L.execute(code); g = L.globals(); draw = g.draw
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, '' if got == want else got); assert got == want, (what, got, want)
def lines(click=None): draw(click); return [x for x in draw(None).split('\n')]
NAMES = ['Expanded Poems', 'Cane Combo', 'Summoned Canes', 'Vorpal Blade', 'Familiar Improvements', 'Nightmare Improvements', 'Demon Capture']
g.SHUT['For testing'] = True; x = lines(); print('\n'.join(x)); expect('seven features, all on', [y.strip()[4:] for y in x if y.startswith('    [x]')], NAMES)
expect('reading for DT is off', any('[ ] DT Rhyme Downtime' in y for y in x), True); expect('the colour once', sum(y.strip() == 'Colour' for y in x), 1)
x = lines('Summoned Canes'); i = [y.strip() for y in x].index('[x] Vorpal Blade'); expect('canes off: their colour goes over to the blade', [y.strip() for y in x[i - 1:i + 2]], ['[ ] Summoned Canes', '[x] Vorpal Blade', 'Colour']); expect('saved', g.SAVED.canes.enabled, False)
for n in NAMES: lines(n) if n != 'Summoned Canes' else None
x = lines(); expect('all off: nothing under them', [y.strip() for y in x[2:9]], ['[ ] ' + n for n in NAMES]); expect('then the way out', x[9].strip(), '+ Before uninstalling')
f = g.SAVED.features; expect('all of it saved', (f.poems, f.familiars, f.nightmare, f.capture, g.SAVED.combo.enabled, g.SAVED.mirage.enabled), (False,) * 6)
