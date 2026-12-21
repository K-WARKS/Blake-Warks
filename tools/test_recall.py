"""Stand-in for src/recall.lua : Recall held + a familiar's button, tap and hold.   usage: python3 tools/test_recall.py src/recall.lua"""
import sys
from lupa import LuaRuntime
L = LuaRuntime(unpack_returned_tuples=True); src = open(sys.argv[1], encoding='utf8').read()
L.execute('''
LOG, HOOK, APP, S, CALLS = {}, {}, {}, {}, {}
local function rec(...) CALLS[#CALLS+1] = table.concat((function(...) local t={} for i,x in ipairs({...}) do t[i]=tostring(x) end return t end)(...), " ") end
function obj(kind, m, f) local o; o = { f=f or {}, kind=kind, get_address=function(s) return s.addr or 0 end,
  get_field=function(s,k) local x=s.f[k]; assert(x~=nil, kind.." has no field "..k); return x end, set_field=function(s,k,x) assert(s.f[k]~=nil, kind.." has no field "..k); s.f[k]=x end,
  call=function(s,k,...) local x=m[k]; assert(x~=nil, kind.." has no method "..k); if type(x)=="function" then return x(...) end return x end }; return o end
-- the familiars: a controller with a status, a GameModel with tags
TAGS = { Shadow = {}, Griffon = {} }; NODE = {}
ORD = { Shadow = obj("OrderInfo", {}, { Enable=false, Type=0 }), Griffon = obj("OrderInfo", {}, { Enable=false, Type=0 }) }
function familiar(name)
  local c = obj("app.ServantController", {
    warpAction=function() rec(name, "warpAction") end,
    ["setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"]=function(a, l, f, m, c, t) rec(name, "setOrder", a.s, l, f, m, c, t); ORD[name].f.Enable, ORD[name].f.Type = true, t end,
  }, { ["<status>k__BackingField"]=1, ["<order>k__BackingField"]=ORD[name] })
  NODE[name] = "Wait.Loop"
  local fsm = obj("via.motion.MotionFsm2", { getCurrentNodeName=function(layer) assert(layer == 0); return NODE[name] end })
  local s = obj("app.enemy", { get_cachedServantController=function() return c end, isTag=function(tag, layer) assert(layer == 0); return TAGS[name][tag] == true end,
    ["setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"]=function(a) rec(name, "jump", a.s); NODE[name] = a.s end,
  }, { ["<enemyID>k__BackingField"]=(name == "Shadow" and 51 or 50), ["<cachedMotionFSM2>k__BackingField"]=fsm })
  return s, c
end
SH, SHC = familiar("Shadow"); GR, GRC = familiar("Griffon")
V = { ground=true, wait=true, move=false, attack=false, damage=false }
PAD = obj("app.PadInput", {}, { ["<padButton>k__BackingField"]=0, ["<padButtonDown>k__BackingField"]=0, ["<padButtonUp>k__BackingField"]=0, ["<buttonOnFlags>k__BackingField"]=0 }); PAD.addr = 0x5000
VO = obj("app.PlayerV", {
  get_shadow=function() return SH end, get_griffon=function() return GR end, get_padInput=function() return PAD end,
  get_isDamage=function() return V.damage end, get_isAttack=function() return V.attack end, ["isGround()"]=function() return V.ground end,
  get_isWait=function() return V.wait end, get_isMove=function() return V.move end,
  ["setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"]=function(a, l, s, i, m, c) rec("V", "setAction", a, l, s, i, m, c) end,
  summonsServant=function(who, seq, kind, force) rec("V", "summonsServant", who, seq, kind, force) end,
  homeServant=function(id) local h = HOOK["app.PlayerV:homeServant"]; S = {}; if h[1]({0, VO, id}) ~= SKIP then rec("V", "homeServant", id) end; h[2](0) end,
  ["triggerSE(System.String)"]=function(x) rec("V", "line", x.s) end,
}, { ["<isEm5801Enable>k__BackingField"]=true, ["<isEm5800Enable>k__BackingField"]=true })
function getV() return VO end
WC = obj("via.wwise.WwiseContainer", { ["trigger(System.UInt32)"]=function(id) rec("V", "says", id) end })
function comp(o, t) assert(o == VO and t == "via.wwise.WwiseContainer"); return WC end
SAVED = 0; state, shared = { recall = { motion='comeback' }, canes = {} }, {}; function save() SAVED = SAVED + 1 end
SKIP = "skip"
sdk = { PreHookResult = { SKIP_ORIGINAL = SKIP }, to_managed_object=function(x) return x end, to_int64=function(x) if type(x)=="table" then return x.addr end return x end, hook=function(m,a,b) HOOK[m]={a,b} end,
  find_type_definition=function(t) return { get_method=function(_,m) return t..":"..m end } end, create_managed_string=function(s) return { s=s, call=function(_, m) assert(m == "ToString()", m); return s end } end }
thread = { get_hook_storage=function() return S end }; re = { on_application_entry=function(n,f) APP[n]=f end }; log = { info=function(x) LOG[#LOG+1]=x end }
imgui = { text=function() end }
-- one frame: the pad's buttons, PadInput.update asking checkButton for Shadow (1), Griffon (2) and Recall (0x200), then UpdateBehavior
BUTTON = { [1]=0x10, [2]=0x40, [0x200]=0x2 }          -- pad buttons on those actions
SEEN = {}                                              -- flag: what the game saw of it this frame
function frame(held)
  local on = 0; for flag, b in pairs(BUTTON) do if held[flag] then on = on | b end end
  local old = PAD.f["<padButton>k__BackingField"]; PAD.f["<padButton>k__BackingField"] = on
  PAD.f["<padButtonDown>k__BackingField"] = on & ~old; PAD.f["<padButtonUp>k__BackingField"] = old & ~on
  local flags = 0
  for _, flag in ipairs({1, 2, 0x200}) do
    S = {}; local h = HOOK["app.PadInput:checkButton"]; h[1]({0, PAD, BUTTON[flag], flag})
    SEEN[flag] = PAD.f["<padButton>k__BackingField"] & BUTTON[flag] ~= 0; if SEEN[flag] then flags = flags | flag end
    h[2](0)
  end
  assert(PAD.f["<padButton>k__BackingField"] == on, "the pad was not given back")
  PAD.f["<buttonOnFlags>k__BackingField"] = flags
  APP.UpdateBehavior()
end
function frames(n, held) for i = 1, n do frame(held) end end
function calls() local c = table.concat(CALLS, " | "); CALLS = {}; return c end
''')
def expect(what, got, want): print('ok  ' if got == want else 'FAIL', what, repr(got)); assert got == want, (what, got, want)
L.execute('MENU = (function() ' + src + '\nend)()'); ev, ex = L.eval, L.execute

expect('the test versions\' settings are gone, saved once, the rest kept', (ev('state.recall == nil and state.canes ~= nil'), ev('SAVED')), (True, 1))

# without Recall the button is the game's
ex('frames(3, {[2]=true}); SAW = SEEN[2]; frames(2, {})')
expect('no Recall: Griffon reaches the game', ev('SAW'), True)
expect('no Recall: nothing of ours', ev('calls()'), '')

# Recall held, a tap: hidden from the game, the warp at once with the Auto Attack end line; its dissolve cut short after 10 frames
ex('frames(2, {[0x200]=true}); frames(3, {[0x200]=true, [2]=true}); SAW = SEEN[2]; frame({[0x200]=true})')
expect('tap: hidden from the game', ev('SAW'), False)
expect('tap: warps, with the line', ev('calls()'), 'Griffon warpAction | V line SND_AUTO_PL0200_V_AUTOMODE_OUT')
ex('NODE.Griffon = "WarpReturn.Start"; frames(8, {})')
expect('tap: dissolving, not yet', ev('calls()'), '')
ex('frame({})')
expect('tap: at the 10th frame Griffon goes to End', ev('calls()'), 'Griffon jump WarpReturn.End')
ex('frames(3, {}); NODE.Griffon = "Wait.Loop"; frames(3, {})')
expect('tap: once', ev('calls()'), '')
ex('shared.recallMenu(); frames(2, {[0x200]=true, [1]=true}); frame({}); calls(); NODE.Shadow = "WarpReturn.Start"; frames(4, {}); NODE.Shadow = "WarpReturn.MeltOut"; frames(4, {})')
expect('Shadow: dissolving, not yet', ev('calls()'), '')
ex('frame({})')
expect('Shadow from MeltOut to MeltIn at the 10th', ev('calls()'), 'Shadow jump WarpReturn.MeltIn')
ex('NODE.Shadow = "Wait.Loop"; frames(12, {})')
ex('frames(2, {[0x200]=true, [2]=true}); frames(12, {})')
expect('a warp that never begins: nothing', ev('calls()'), 'Griffon warpAction | V line SND_AUTO_PL0200_V_AUTOMODE_OUT')

# mid-attack: at once all the same (K)
ex('TAGS.Shadow[0x40b51c10] = true; frames(2, {[0x200]=true, [1]=true}); frame({[0x200]=true}); TAGS.Shadow[0x40b51c10] = nil')
expect('tap mid-attack: at once', ev('calls()'), 'Shadow warpAction | V line SND_AUTO_PL0200_V_AUTOMODE_OUT')
ex('frames(12, {})')
expect('tap: only once', ev('calls()'), '')
# carrying V, or warping already: nothing, as resetAutoMode
ex('TAGS.Griffon[0xfca25e62] = true; frames(2, {[0x200]=true, [2]=true}); frames(2, {}); TAGS.Griffon[0xfca25e62] = nil')
expect('while he carries V: nothing', ev('calls()'), '')
ex('TAGS.Griffon[0x10f76a19] = true; frames(2, {[0x200]=true, [2]=true}); frame({}); TAGS.Griffon[0x10f76a19] = nil')
expect('already warping: nothing', ev('calls()'), '')

# 19 frames is still a tap, 20 a hold: Retreat, his tattoos at once, Come Back
ex('frames(19, {[0x200]=true, [2]=true}); frame({[0x200]=true})')
expect('19 frames: a tap', ev('calls()'), 'Griffon warpAction | V line SND_AUTO_PL0200_V_AUTOMODE_OUT')
ex('frames(20, {[0x200]=true, [2]=true})')
expect('20 frames: Retreat as retreatServant orders it, Come Back', ev('calls()'), 'Griffon setOrder Retreat 0 10.0 1 0 5 | V setAction 26 0 0.0 10.0 2 0 | V says 4135230116')
ex('frames(2, {[0x200]=true, [2]=true}); NODE.Griffon = "Retreat.Return"; frame({[0x200]=true, [2]=true})')
expect('the tattoos when his dissolve begins', ev('calls()'), 'V homeServant 50')
ex('frames(10, {[0x200]=true, [2]=true}); frame({})')
expect('hold: once, and nothing on letting go', ev('calls()'), '')
ex('GRC.f["<status>k__BackingField"] = 3; ORD.Griffon.f.Enable = false; frames(3, {}); VO:call("homeServant", 50)')
expect('the game\'s homeServant at the end of Retreat: left out', ev('calls()'), '')
ex('GRC.f["<status>k__BackingField"] = 0; frame({}); VO:call("homeServant", 50)')
expect('the next one is the game\'s again', ev('calls()'), 'V homeServant 50')
ex('GRC.f["<status>k__BackingField"] = 1; frame({})')

# Shadow: her tattoos at Retreat.Start; a Retreat taken back or never taken leaves the game's own call alone
ex('frames(20, {[0x200]=true, [1]=true}); frame({}); calls(); NODE.Shadow = "Retreat.Start"; frame({})')
expect('Shadow: tattoos at Retreat.Start', ev('calls()'), 'V homeServant 51')
ex('SHC.f["<status>k__BackingField"] = 3; ORD.Shadow.f.Enable = false; frame({}); SHC.f["<status>k__BackingField"] = 1; NODE.Shadow = "Wait.Loop"; frame({}); VO:call("homeServant", 51)')
expect('Retreat taken back: the game\'s homeServant stays', ev('calls()'), 'V homeServant 51')
ex('frames(20, {[0x200]=true, [1]=true}); frame({}); calls(); ORD.Shadow.f.Enable = false; frame({}); NODE.Shadow = "Retreat.Start"; frame({}); VO:call("homeServant", 51)')
expect('a Retreat order that never took: no early tattoos, the game\'s call stays', ev('calls()'), 'V homeServant 51')
ex('NODE.Shadow = "Wait.Loop"; frame({})')

# Come Back over anything but an attack or a hit (K: it cuts his summoning); in the air too
ex('V.wait = false; frames(20, {[0x200]=true, [1]=true}); frame({}); ORD.Shadow.f.Enable = false; V.wait = true')
expect('during his summoning: Come Back; her lines in turn', ev('calls()'), 'Shadow setOrder Retreat 0 10.0 1 0 5 | V setAction 26 0 0.0 10.0 2 0 | V says 2708749076')
ex('V.ground = false; frames(20, {[0x200]=true, [1]=true}); frame({}); ORD.Shadow.f.Enable = false; V.ground = true')
expect('in the air: Come Back', ev('calls()'), 'Shadow setOrder Retreat 0 10.0 1 0 5 | V setAction 26 0 0.0 10.0 2 0 | V says 2179358147')
ex('V.attack = true; frames(20, {[0x200]=true, [1]=true}); frame({}); ORD.Shadow.f.Enable = false; V.attack = false')
expect('V attacking: she goes in, no motion, the line all the same', ev('calls()'), 'Shadow setOrder Retreat 0 10.0 1 0 5 | V says 2708749076')
ex('V.damage = true; frames(20, {[0x200]=true, [1]=true}); frame({}); ORD.Shadow.f.Enable = false; V.damage = false')
expect('V hit: she goes in, no motion', ev('calls()'), 'Shadow setOrder Retreat 0 10.0 1 0 5 | V says 2179358147')
ex('frame({})')

# in the tattoos: Recall plays no part, the press is the game's summon (K); downed: nothing
ex('SHC.f["<status>k__BackingField"] = 0; frame({}); frames(2, {[0x200]=true, [1]=true}); SAW = SEEN[1]; frame({})')
expect('in the tattoos, tap: the game\'s', (ev('SAW'), ev('calls()')), (True, ''))
ex('frames(25, {[0x200]=true, [1]=true}); SAW = SEEN[1]; frame({})')
expect('in the tattoos, hold: the game\'s', (ev('SAW'), ev('calls()')), (True, ''))
ex('GRC.f["<status>k__BackingField"] = 4; frames(2, {[0x200]=true, [2]=true}); frame({}); frames(20, {[0x200]=true, [2]=true}); frame({})')
expect('downed: nothing', ev('calls()'), '')

# Recall pressed after the familiar: that press stays the game's
ex('GRC.f["<status>k__BackingField"] = 1; frame({[2]=true}); frames(25, {[0x200]=true, [2]=true}); SAW = SEEN[2]; frame({})')
expect('Recall after the press: the game keeps it', (ev('SAW'), ev('calls()')), (True, ''))
expect('no errors, no diagnostics', [x for x in ev('LOG').values() if 'error' in x or 'CHECK' in x], [])
print('all passed')
