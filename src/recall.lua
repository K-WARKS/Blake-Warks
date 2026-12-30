-- Recall Familiar (K, 2026-12-21). Recall held, then Shadow's or Griffon's button:
--   a tap: it warps to V's side at once (WarpReturn, as Auto Attack's end does it, also out of an attack) and V says the Auto Attack end line; its dissolve is cut short
--          after WARP frames (K: V's buttons must answer quickly): Griffon to WarpReturn.End, Shadow to WarpReturn.MeltIn (her own Skip goes there), where it moves beside V;
--   a hold (V says one of K's two lines for it, in turn: build/add_lines.py): it goes into the tattoos (Retreat, as PlayerV.retreatServant orders it: the game's warp hole and sound), V plays Come Back (over anything but an attack or a hit:
--          K, it cuts his summoning), and his tattoos form as it starts to dissolve, not after (K): PlayerV.homeServant, which the game calls only at the end of Retreat
--          (ServantController.inactivate), is called when the dissolving state begins (Griffon Retreat.Return, Shadow Retreat.Start), and the game's own call then left out.
--   Come Back over walking (K): with the stick pushed only his left arm plays it, over his legs, at full pace: a state of ours on his upper layer (build/build_come_back.py, docs/STATE_MACHINES.md). Pushing the
--          stick during the standing one lets him walk at once (the game's own MoveCancel, whose Always is switched on for it) and the arm goes on from the same frame. Anything but walking, stopping, turning and
--          dashing takes it off. In the air the whole body plays it. No gesture while he puts the blade away with that arm.
--   While he reads: the familiar goes in or comes, without gesture and line; the poem is not to be interrupted (K).
--   His line: the game has two of its own that would cut ours off: Come Back's motion says one at frame 6, the end of Auto Attack one when the Retreat ends. They are left out while ours lasts.
-- On Nightmare's back and on a captured demon (K): both work as on foot, with the line, without the gesture, which would take V out of his seat.
-- A familiar in the tattoos: Recall plays no part, the press is the game's own summon (K). Not for Nightmare. A downed one: nothing. Recall alone does nothing: none of V's
-- commands reads its flag. A press of ours is hidden from the game for as long as it lasts, at PadInput.checkButton (as src/round_trip.lua does for B): no attack or charge from it.
-- Facts: docs/MIRAGE_EDGE.md, Facts, "Sending a familiar back" and "Held buttons".
local RECALL = 0x200                                     -- GameAction 9's flag (src/controls.lua)
local HOLD = 20                                          -- frames a press must last to be a hold: the game's one held button (ButtonCommand type Charge: Vergil's, 20)
local WHO = {
    [0x1] = { name = "Shadow", get = "get_shadow", enabled = "<isEm5801Enable>k__BackingField", lines = { 2708749076, 2179358147 } },        -- "Sheathe thy claws", "Quit thy form"
    [0x2] = { name = "Griffon", get = "get_griffon", enabled = "<isEm5800Enable>k__BackingField", lines = { 4135230116, 792093675 } },      -- "Seek thy nest", "Fold thy wings"
}
local HOME, ACTIVE, AUTO, GOING, DEAD, TAUNT = 0, 1, 2, 3, 4, 5      -- ServantController.Status
local SUPPORT, WARPING = 0xfca25e62, 0x10f76a19          -- tags of the familiars' states: carrying V, WarpReturn (resetAutoMode leaves those alone)
local LINE = "SND_AUTO_PL0200_V_AUTOMODE_OUT"            -- what resetAutoMode says on V (logged in v0.18.0)
local ORDER = "setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local RETREAT_ORDER, COME_BACK = 5, 26                   -- OrderInfo.OrderType Retreat (blend 10, mode 1 as retreatServant); PlayerV.Actions ComeBack (its state picks ground or air)
local ID = "<enemyID>k__BackingField"                    -- what inactivate gives homeServant
local FSM = "<cachedMotionFSM2>k__BackingField"
local JUMP = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local UPPER, REST, ARM, OUT = "ComeBackU", "None", 2, 72  -- the arm's state and the empty one on his upper layer; until this frame of Come Back the arm still has something to play (build_come_back.py)
local WALK = { "BaseMove.Move.", "BaseMove.Strafe", "BaseMove.Wait", "BaseMove.FallEnd", "BaseMove.GroundCheckBranch", "ShadowDash" }     -- what his legs may do under the arm
local GOES = { "BaseMove.Move.", "BaseMove.Strafe", "ShadowDash" }                 -- and where the stick takes him out of the standing one
local AWAY = 191                                         -- bank of the arm's motions that put Mirage Edge away
local ORDER_BACK, RUSTLE = 377730114, "SND_MOT_PL_CMN_DODGE_CLOTH"                 -- what Come Back's motion says (SND_AUTO_PL0200_V_ORDER_BACK, frame 6) and how his coat rustles (frame 14)
local SPEAKS = 105                                       -- frames: the longest of the four lines, 1.7 s
local DISSOLVE = { [0x1] = { "Start", "MeltOut" }, [0x2] = { "Start" } }            -- WarpReturn's dissolving states
local APPEAR = { [0x1] = "WarpReturn.MeltIn", [0x2] = "WarpReturn.End" }           -- and where it moves beside V
local GOING_IN = { [0x1] = "Start", [0x2] = "Return" }                             -- Retreat's dissolving state
local PB, PBD, PBU = "<padButton>k__BackingField", "<padButtonDown>k__BackingField", "<padButtonUp>k__BackingField"
local ON = "<buttonOnFlags>k__BackingField"

local WARP = 10                                          -- frames of the dissolve before it moves beside V (K; the game's: Griffon 45, Shadow her Start motion and a 40-frame melt)
if state.recall then state.recall = nil; save() end      -- settings of the test versions
local failed = {}
local standing, arm, quiet, mine = nil, nil, 0, false    -- Come Back with the whole body: { f, seen, age }; with the arm: { seen, age, rustled }; frames in which his own two lines are left out; a line of ours
local function L(fmt, ...) log.info(string.format("[UBW recall] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end

local pad, recalling, recallBit = nil, false, 0         -- V's pad (address); Recall held last frame; its button, as the game asks for it (checkButton(button, 0x200))
shared.recallHeld = function() return recalling end      -- for src/arrive.lua
local press = { [0x1] = {}, [0x2] = {} }                 -- per button: down, ours, frames, done
local home = {}                                          -- flag: in the tattoos last frame
local asked = {}                                         -- what the presses asked for, done in UpdateBehavior: { flag, "tap" | "hold" }
local early = {}                                         -- enemyID: its tattoos formed already, so the game's homeServant at the end of this Retreat is left out
local warping, going = {}, {}                            -- flag: the frames since a tap; flag: a Retreat ordered, tattoos waiting for its dissolve

sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    local st = thread.get_hook_storage(); st.pad = nil
    local flag = sdk.to_int64(args[4]) & 0xFFFFFFFF; local p = press[flag]
    if sdk.to_int64(args[2]) ~= pad then return end
    if flag == RECALL then recallBit = sdk.to_int64(args[3]) & 0xFFFFFFFF; return end
    if not p then return end
    guarded("button", function()
        local pi, bit = sdk.to_managed_object(args[2]), sdk.to_int64(args[3]) & 0xFFFFFFFF
        local on, dn, up = pi:get_field(PB), pi:get_field(PBD), pi:get_field(PBU); local raw = bit ~= 0 and on & bit ~= 0
        if raw and not p.down then                       -- a new press: Recall decides now, also pressed in the same frame; from the tattoos it is the game's summon
            p.ours, p.frames, p.done = not home[flag] and (recalling or recallBit ~= 0 and on & recallBit ~= 0), 0, false
            if shared.pressed then shared.pressed(flag, p.ours) end      -- CHECK
            -- Now and then the game sees a button held, but never that it was pressed: no order comes of it (K: Shadow's; log of v0.25.0, 12:39:21: no trigger in the very frame). If it did look a moment ago, it is a press all the same.
            local mask, gap = pi:get_field("<isInteractionKeyMask>k__BackingField"), os.clock() - (p.seen or -9.0)
            if dn & bit == 0 or mask then
                local mend = dn & bit == 0 and not mask and gap < 0.1
                L("CHECK %s's button: held, pressed %s, kept for something to interact with %s, last look %.3f s ago%s", WHO[flag].name, tostring(dn & bit ~= 0), tostring(mask), gap, mend and ": counted as pressed" or "")
                if mend then st.pad, st.on, st.dn, st.up = pi, on, dn, up; pi:set_field(PBD, dn | bit) end
            end
        end
        if p.ours then
            if raw then
                p.frames = p.frames + 1                  -- checkButton runs once a frame for each action
                if not p.done and p.frames >= HOLD then p.done = true; asked[#asked + 1] = { flag, "hold" } end
            elseif p.down and not p.done then p.done = true; asked[#asked + 1] = { flag, "tap" } end
            st.pad, st.on, st.dn, st.up = pi, on, dn, up
            pi:set_field(PB, on & ~bit); pi:set_field(PBD, dn & ~bit); pi:set_field(PBU, up & ~bit)
        end
        p.seen = os.clock(); p.down = raw; if not raw then p.ours = false end
    end)
end, function(r)
    local st = thread.get_hook_storage(); local pi = st.pad
    if pi then pi:set_field(PB, st.on); pi:set_field(PBD, st.dn); pi:set_field(PBU, st.up); st.pad = nil end
    return r
end)
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("homeServant"), function(args)
    local id = sdk.to_int64(args[3]) & 0xFFFFFFFF; local e = early[id]
    if e then early[id] = nil; return sdk.PreHookResult.SKIP_ORIGINAL end      -- the game's at the end of Retreat: done already
end, function(r) return r end)

local function familiar(v, who)                          -- its controller, status and GameModel, if V has it
    if not v:get_field(who.enabled) then return end
    local s = v:call(who.get); local c = s and s:call("get_cachedServantController"); if not c then return end
    return c, c:get_field("<status>k__BackingField"), s
end
local function out(status) return status == ACTIVE or status == AUTO or status == TAUNT end
local function tagged(s, tag) return s:call("isTag", tag, 0) end                -- on layer 0, as the game asks
local function retreating(c, status)                     -- going in, or still ordered to
    local o = c:get_field("<order>k__BackingField")
    return status == GOING or out(status) and o ~= nil and o:get_field("Enable") and o:get_field("Type") == RETREAT_ORDER
end
local function node(s) local f = s:get_field(FSM); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local function is(n, parent, child) return n:find(parent, 1, true) ~= nil and n:sub(-#child - 1) == "." .. child end
local function on(v, layer) local f = v:get_field(FSM); return f and tostring(f:call("getCurrentNodeName", layer)) or "" end      -- V's state on a layer
local function among(n, list) for _, x in ipairs(list) do if n:sub(1, #x) == x then return true end end return false end
local function reading(v) return on(v, 0):find("DTRecovery", 1, true) ~= nil or on(v, ARM):find("DTRecovery", 1, true) ~= nil end
local function layer(v, i) return v:call("get_cachedMotion"):call("getLayer", i) end
local function upper(v, state, from, blend) v:call(JUMP, sdk.create_managed_string(state), ARM, from, blend, 1, 0, true, true, false, 0) end
local function pushed(v) return not v:call("get_padInput"):call("isNoLeverInputL", 5.0) end      -- as MoveCancel asks
local function free(v) return layer(v, ARM):call("get_MotionBankID") ~= AWAY end
local function begin(v, from) upper(v, UPPER, from, 0.0); arm = { age = 0, rustled = from > 14 } end      -- its curve brings it in, no blend
local function motion(v)                                 -- over anything but an attack of his or a hit (K)
    if v:call("get_isDamage") or v:call("get_isAttack") or not free(v) then return end
    if among(on(v, 0), WALK) and pushed(v) then standing = nil; begin(v, 0.0); return end
    v:call(ACTION, COME_BACK, 0, 0.0, 10.0, 2, 0, true, true); standing = { f = 0, age = 0 }
end
local function follow(v)                                 -- both kinds, every frame
    if quiet > 0 then quiet = quiet - 1 end
    local n = on(v, 0)
    if standing then
        local s = standing; s.age = s.age + 1
        if n == "ComeBack.Ground" then s.seen = true; s.f = layer(v, 0):call("get_Frame")
        elseif s.seen or s.age > 3 then
            standing = nil; if s.seen and s.f < OUT and among(n, GOES) and free(v) and not reading(v) then begin(v, s.f + 1.0) end
        end
    end
    if arm then
        local a = arm; a.age = a.age + 1
        if on(v, ARM) == UPPER then
            a.seen = true
            if not a.rustled and layer(v, ARM):call("get_Frame") >= 14 then a.rustled = true; v:call("triggerSE(System.String)", sdk.create_managed_string(RUSTLE)) end
            if not among(n, WALK) then upper(v, REST, 0.0, 6.0); arm = nil end
        elseif a.seen or a.age > 3 then
            arm = nil; if not a.seen and not failed.state then failed.state = true; L("the arm's state is not there: is the mod installed with Fluffy?") end
        end
    end
end
sdk.hook(sdk.find_type_definition("app.fsm2.player.MoveCancel"):get_method("update"), function(args)            -- out of the standing one at any time, not from frame 45
    local st = thread.get_hook_storage(); st.cancel = nil
    if standing and standing.seen then guarded("cancel", function()
        local a, v = sdk.to_managed_object(args[2]), getV(); local p = a:get_field("<cachedPlayer>k__BackingField")
        if p and v and p:get_address() == v:get_address() then st.cancel, st.always = a, a:get_field("Always"); a:set_field("Always", true) end
    end) end
end, function(r) local st = thread.get_hook_storage(); if st.cancel then st.cancel:set_field("Always", st.always); st.cancel = nil end; return r end)
sdk.hook(sdk.find_type_definition("app.WwiseFacialController"):get_method("trigger(System.UInt32)"), function(args)
    if quiet > 0 and sdk.to_int64(args[3]) & 0xFFFFFFFF == ORDER_BACK then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.GameModel"):get_method("triggerSE(System.String)"), function(args)
    if quiet <= 0 or mine then return end
    if guarded("line", function() return sdk.to_managed_object(args[3]):call("ToString()") == LINE end) then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)

local function tap(v, flag)                              -- at once, as resetAutoMode: not while it carries V or warps already
    local who = WHO[flag]; local c, status, s = familiar(v, who); if not c or not out(status) then return end
    if tagged(s, SUPPORT) or tagged(s, WARPING) then return end
    c:call("warpAction"); mine = true; if not reading(v) then v:call("triggerSE(System.String)", sdk.create_managed_string(LINE)) end; mine = false; warping[flag] = { f = 0 }; L("%s called back", who.name)
end
local function hold(v, flag)
    local who = WHO[flag]; local c, status, s = familiar(v, who); if not c or not out(status) then return end
    c:call(ORDER, sdk.create_managed_string("Retreat"), 0, 10.0, 1, 0, RETREAT_ORDER); warping[flag] = nil; going[flag] = true
    L("%s sent into the tattoos", who.name); quiet = SPEAKS; if reading(v) then return end
    if not shared.aboard(v) and not shared.riding then guarded("motion", motion, v) end
    who.turn = (who.turn or 0) % #who.lines + 1; local wc = comp(v, "via.wwise.WwiseContainer"); if wc then wc:call("trigger(System.UInt32)", shared.spoken and shared.spoken(who.lines[who.turn]) or who.lines[who.turn]) end
end
local function tattoos(v, flag)                          -- when its dissolve begins: V's tattoos with it
    local who = WHO[flag]; local c, status, s = familiar(v, who)
    if not c or not retreating(c, status) then going[flag] = nil; return end      -- the game's own end stays
    if not is(node(s), "Retreat", GOING_IN[flag]) then return end
    local id = s:get_field(ID); early[id] = nil; v:call("homeServant", id); early[id] = { flag = flag }      -- marked after our own call, so the hook passes it either way
    going[flag] = nil
end
local function shorten(v, flag)                          -- a tap's dissolve, cut short
    local who = WHO[flag]; local c, status, s = familiar(v, who); local w = warping[flag]; w.f = w.f + 1; local f = w.f
    local n = c and node(s) or ""
    if n:find("WarpReturn", 1, true) then w.inside = true
    elseif not c or w.inside or f > 10 then warping[flag] = nil; return end     -- over, or never began
    local dissolving = false; for _, d in ipairs(DISSOLVE[flag]) do if is(n, "WarpReturn", d) then dissolving = true end end
    if dissolving and f >= WARP then s:call(JUMP, sdk.create_managed_string(APPEAR[flag]), 0, 0.0, 0.0, 0, 0, false, false, false, 0); warping[flag] = nil end
end

re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then pad, recalling, asked, early, home, warping, going, standing, arm, quiet = nil, false, {}, {}, {}, {}, {}, nil, nil, 0; return end
    guarded("update", function()
        local pi = v:call("get_padInput"); pad = pi and pi:get_address()
        recalling = pi ~= nil and (pi:get_field(ON) or 0) & RECALL ~= 0
        for flag, who in pairs(WHO) do local c, status = familiar(v, who); home[flag] = c ~= nil and status == HOME end
        local now = asked; asked = {}
        for _, a in ipairs(now) do if a[2] == "tap" then guarded("tap", tap, v, a[1]) else guarded("hold", hold, v, a[1]) end end
        for flag in pairs(warping) do guarded("shorten", shorten, v, flag) end
        for flag in pairs(going) do guarded("tattoos", tattoos, v, flag) end
        guarded("follow", follow, v)
        for id, e in pairs(early) do                     -- kept only while it retreats: going in, or still ordered to; else (taken back, a hit) the next homeServant is the game's
            local c, status = familiar(v, WHO[e.flag])
            if not (c and retreating(c, status)) then early[id] = nil end
        end
    end)
end)

shared.recallMenu = function()
    imgui.text("Recall Familiar: hold it, then tap Shadow or Griffon to call it back, hold to send it into the tattoos.")
end
