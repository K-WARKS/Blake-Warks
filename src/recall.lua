-- Recall Familiar (K, 2026-12-21). Recall held, then Shadow's or Griffon's button:
--   a tap: it finishes the attack it is in, then warps to V's side (WarpReturn, as Auto Attack's end does it) and V says the Auto Attack end line;
--          from the tattoos it comes out beside him without attacking (as PlayerV.summonAllServant calls it).
--   a hold: it goes into the tattoos (Retreat, as PlayerV.retreatServant orders it: the game's warp hole and sound) and V plays a motion, Come Back or Order (K picks).
-- Not for Nightmare. A downed familiar, or a hold on one in the tattoos: nothing. Recall alone does nothing: none of V's commands reads its flag.
-- The press is hidden from the game for as long as it lasts, at PadInput.checkButton (as src/round_trip.lua does for B), so no attack or charge starts from it.
-- Facts: docs/MIRAGE_EDGE.md, Facts, "Sending a familiar back".
local RECALL = 0x200                                     -- GameAction 9's flag (src/controls.lua)
local HOLD = 20                                          -- frames a press must last to be a hold: the game's one held button (ButtonCommand type Charge: Vergil's, 20)
local WHO = {
    [0x1] = { name = "Shadow", get = "get_shadow", enabled = "<isEm5801Enable>k__BackingField", servant = 0 },
    [0x2] = { name = "Griffon", get = "get_griffon", enabled = "<isEm5800Enable>k__BackingField", servant = 1 },
}
local ACTIVE, AUTO, DEAD, TAUNT = 1, 2, 4, 5             -- ServantController.Status; 0 = in the tattoos, 3 = going in
local ATTACK, SUPPORT, WARPING = 0x40b51c10, 0xfca25e62, 0x10f76a19      -- tags of the familiars' states: attacks (what isAction asks), carrying V, WarpReturn
local ORDER = "setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local RETREAT_ORDER = 5                                  -- OrderInfo.OrderType Retreat; blend 10, mode 1 as retreatServant
local MOTIONS = { { key = "comeback", label = "Come Back", ground = 26, air = 26 }, { key = "order", label = "Order", ground = 24, air = 26 } }      -- PlayerV.Actions; Order has no air state
local PB, PBD, PBU = "<padButton>k__BackingField", "<padButtonDown>k__BackingField", "<padButtonUp>k__BackingField"
local ON = "<buttonOnFlags>k__BackingField"

local failed = {}
local function L(fmt, ...) log.info(string.format("[UBW recall] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local tune = state.recall or {}; state.recall = tune
tune.motion = tune.motion or "comeback"

local pad, recalling, recallBit = nil, false, 0         -- V's pad (address); Recall held last frame; its button, as the game asks for it (checkButton(button, 0x200))
local press = { [0x1] = {}, [0x2] = {} }                 -- per button: down, ours, frames, done
local asked = {}                                         -- what the presses asked for, done in UpdateBehavior: { flag, "tap" | "hold" }
local waiting = {}                                       -- flag: a tap waiting for the attack to end

sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    local st = thread.get_hook_storage(); st.pad = nil
    local flag = sdk.to_int64(args[4]) & 0xFFFFFFFF; local p = press[flag]
    if sdk.to_int64(args[2]) ~= pad then return end
    if flag == RECALL then recallBit = sdk.to_int64(args[3]) & 0xFFFFFFFF; return end
    if not p then return end
    guarded("button", function()
        local pi, bit = sdk.to_managed_object(args[2]), sdk.to_int64(args[3]) & 0xFFFFFFFF
        local on, dn, up = pi:get_field(PB), pi:get_field(PBD), pi:get_field(PBU); local raw = bit ~= 0 and on & bit ~= 0
        if raw and not p.down then p.ours, p.frames, p.done = recalling or recallBit ~= 0 and on & recallBit ~= 0, 0, false end      -- a new press: Recall decides now, also pressed in the same frame
        if p.ours then
            if raw then
                p.frames = p.frames + 1                  -- checkButton runs once a frame for each action
                if not p.done and p.frames >= HOLD then p.done = true; asked[#asked + 1] = { flag, "hold" } end
            elseif p.down and not p.done then p.done = true; asked[#asked + 1] = { flag, "tap" } end
            st.pad, st.on, st.dn, st.up = pi, on, dn, up
            pi:set_field(PB, on & ~bit); pi:set_field(PBD, dn & ~bit); pi:set_field(PBU, up & ~bit)
        end
        p.down = raw; if not raw then p.ours = false end
    end)
end, function(r)
    local st = thread.get_hook_storage(); local pi = st.pad
    if pi then pi:set_field(PB, st.on); pi:set_field(PBD, st.dn); pi:set_field(PBU, st.up); st.pad = nil end
    return r
end)

-- The Auto Attack end line: ServantController.resetAutoMode plays it on V with GameModel.triggerSE(String), a name only the game's metadata has. TEMPORARY: caught and logged once K
-- ends Auto Attack; then it is written in here and the catching goes.
local line, ending = nil, false
sdk.hook(sdk.find_type_definition("app.ServantController"):get_method("resetAutoMode"), function(args)
    ending = true; L("resetAutoMode(isForce %s)", tostring((sdk.to_int64(args[3]) & 1) == 1))
end, function(r) ending = false; return r end)
sdk.hook(sdk.find_type_definition("app.GameModel"):get_method("triggerSE(System.String)"), function(args)
    if not ending then return end
    guarded("line", function() local s = sdk.to_managed_object(args[3]); local name = s and s:call("ToString()"); L("Auto Attack end line: %s", tostring(name)); if name then line = name end end)
end, function(r) return r end)
local function say(v) if line then v:call("triggerSE(System.String)", sdk.create_managed_string(line)) else L("no line yet: end Auto Attack once first") end end

local function familiar(v, who)                          -- its controller and status, if V has it
    if not v:get_field(who.enabled) then return end
    local s = v:call(who.get); local c = s and s:call("get_cachedServantController"); if not c then return end
    return c, c:get_field("<status>k__BackingField"), s
end
local function tagged(s, tag) return s:call("isTag", tag, 0) end                -- on layer 0, as the game asks
local function motion(v)                                 -- only when he is free: never over an attack of his, a hit or a ride
    if v:call("get_isDamage") or v:call("get_isAttack") then return end
    local m = MOTIONS[1]; for _, x in ipairs(MOTIONS) do if x.key == tune.motion then m = x end end
    local air = not v:call("isGround()")
    if not air and not (v:call("get_isWait") or v:call("get_isMove")) then return end
    v:call(ACTION, air and m.air or m.ground, 0, 0.0, 10.0, 2, 0, true, true)
end

local function tap(v, flag)
    local who = WHO[flag]; local c, status = familiar(v, who); if not c or status == DEAD or status == 3 then return end
    if status == 0 then v:call("summonsServant", who.servant, false, -2, false); say(v); L("%s out of the tattoos", who.name)
    else waiting[flag] = true; L("%s called back", who.name) end
end
local function hold(v, flag)
    local who = WHO[flag]; local c, status = familiar(v, who); waiting[flag] = nil
    if not c or not (status == ACTIVE or status == AUTO or status == TAUNT) then return end
    c:call(ORDER, sdk.create_managed_string("Retreat"), 0, 10.0, 1, 0, RETREAT_ORDER); guarded("motion", motion, v); L("%s sent into the tattoos", who.name)
end
local function warp(v, flag)                             -- once its attack is over, as resetAutoMode does it: not while it carries V or warps already
    local who = WHO[flag]; local c, status, s = familiar(v, who)
    if not c or not (status == ACTIVE or status == AUTO or status == TAUNT) then waiting[flag] = nil; return end
    if tagged(s, ATTACK) or tagged(s, SUPPORT) then return end
    waiting[flag] = nil
    if tagged(s, WARPING) then return end
    c:call("warpAction"); say(v)
end

re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then pad, recalling, asked, waiting = nil, false, {}, {}; return end
    guarded("update", function()
        local pi = v:call("get_padInput"); pad = pi and pi:get_address()
        recalling = pi ~= nil and (pi:get_field(ON) or 0) & RECALL ~= 0
        local now = asked; asked = {}
        for _, a in ipairs(now) do if a[2] == "tap" then guarded("tap", tap, v, a[1]) else guarded("hold", hold, v, a[1]) end end
        for flag in pairs(waiting) do guarded("warp", warp, v, flag) end
    end)
end)

shared.recallMenu = function()
    imgui.text("Recall Familiar: hold it, then tap Shadow or Griffon to call it back, hold to send it into the tattoos.")
    local names, at = {}, 1
    for i, m in ipairs(MOTIONS) do names[i] = m.label; if m.key == tune.motion then at = i end end
    local changed, i = imgui.combo("V's motion when sending one back", at, names)
    if changed and MOTIONS[i] then tune.motion = MOTIONS[i].key; save() end
end
