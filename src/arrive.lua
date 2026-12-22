-- A familiar's lock-on + direction move out of the tattoos (K, 2026-12-22). The game knows the command there, but only summons (PlayerV.updateShadowCommandCancel / updateGriffonCommandCancel at status 0).
-- Here the familiar is brought out without V's summoning gesture, and the move's order takes the place of Appear, with the numbers and V's gesture of the game's own order code for a familiar that is out
-- (the lambdas of those two functions). That is how the game does it for V's jump, glide and dodge out of the tattoos (summonsServant with type 6, 11 to 13).
-- In the air V plays his summoning pose, which holds him up (K); that its motion summons once more does nothing: summonsServant leaves a familiar alone that is out.
-- Not bought: the game's plain summon, as ever. Recall held: the plain summon, too (K). Without a direction nothing is changed here: her attacks on arrival (out of the ground, an enemy within 6 m; out of the air) stay.
local HOME, ACTIVE, LOCKON = 0, 1, 0x10                  -- ServantController.Status; lock-on held, in PadInput's flags
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local ORDER = "setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"
local function b(k) return "<" .. k .. ">k__BackingField" end
local WHO = {                                            -- move: what this command orders, or nil if it isn't bought; as the game asks (commandType: Shadow's Lever..WS, Griffon's Lever..WL)
    Shadow = { get = "get_shadow", servant = 0, pose = 4, check = "updateShadowCommandCancel", skills = "Shadow", move = {
        [0x1] = function(s, ground, all) if ground then return (all or s:get_field("Stinger") >= 1) and "Stinger" end return (all or s:get_field("DartSpecial")) and "DartRush" end,
        [0x2] = function(s, ground, all) if ground then return "HighTime" end return (all or s:get_field("DartSpecial")) and "DartFall" end,
        [0x10] = function(s, ground, all) return ground and (all or s:get_field("Spear")) and "Skewer" end } },
    Griffon = { get = "get_griffon", servant = 1, pose = 3, check = "updateGriffonCommandCancel", skills = "Griffon", move = {
        [0x4] = function(s, _, all) return (all or s:get_field("Rush")) and "Rush" end, [0x8] = function() return "AmbientElectric" end,
        [0x20] = function(s, _, all) return (all or s:get_field("ElectricScissors") >= 1) and "ElectricScissors" end } },
}
local failed = {}
local function L(fmt, ...) log.info(string.format("[UBW arrive] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local watch = nil                                        -- CHECK
local function arrive(name, who, this)                   -- true: done, the game needn't look any more
    if shared.arriveOff then return false end            -- CHECK
    local v = getV(); if not v or this ~= v:get_address() then return false end
    local s = v:call(who.get); local c = s and s:call("get_cachedServantController"); if not c or c:get_field(b("status")) ~= HOME then return false end
    local move = who.move[tonumber(c:get_field(b("commandType")))]; if not move or shared.recallHeld and shared.recallHeld() then return false end
    local pad = v:call("get_padInput"); if not pad or pad:get_field(b("buttonOnFlags")) & LOCKON == 0 then return false end
    local ground = v:call("isGround"); local order = move(v:get_field(b("saveData")):get_field(who.skills), ground, v:get_field("_IsSummon")); if not order then return false end
    local pose = not ground and v:call("get_isInstructionGesture")
    v:call("summonsServant", who.servant, false, -2, false); if c:get_field(b("status")) ~= ACTIVE then return false end
    c:set_field(b("isInstruction"), false); v:call("setInstructionAction", c)      -- the summon counts as an instruction; V's gesture asks that there was none
    c:get_field(b("order")):call("reset")               -- Appear, still waiting: with it setOrder would make ours a forced one (OrderMode), not the usual
    c:call(ORDER, sdk.create_managed_string(order), 0, 10.0, 1, 0, 1)
    if pose then v:call(ACTION, who.pose, 0, 0.0, 10.0, 2, 0, true, true) end
    watch = { name = name, who = who, f = 0 }; L("CHECK %s out of the tattoos into %s, %s", name, order, ground and "ground" or pose and "air, pose" or "air")
    return true
end
for name, who in pairs(WHO) do
    sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method(who.check), function(args)
        local st = thread.get_hook_storage(); st.done = guarded(name, arrive, name, who, sdk.to_int64(args[2]))
        if st.done then return sdk.PreHookResult.SKIP_ORIGINAL end
    end, function(ret) if thread.get_hook_storage().done then return sdk.to_ptr(1) end return ret end)
end
-- Shadow called in the air comes out as an attack (Appear 4: Dart, his plain air summon), but the game asks for 2.5 m under him, more than most of a jump. K: from low down, too.
local AIR, LOW = 4, 0.5                                  -- metres
local set = nil
local function lower(v)
    local list = v:get_field("CharacteristicParameter"):get_field("ServantAppear"):get_field("Shadow"):get_field("ConditionsList")
    for i = 0, list:call("get_Count") - 1 do local x = list:call("get_Item", i)
        if x:get_field("Appear") == AIR and x:read_float(0x28) > LOW then local top = x:read_float(0x28) + x:read_float(0x2C)      -- MyHeight, a via.Range: from, how much
            x:write_float(0x28, LOW); x:write_float(0x2C, top - LOW); L("CHECK her air attack from %.1f m (up to %.0f)", x:read_float(0x28), x:read_float(0x28) + x:read_float(0x2C)) end
    end
end
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then set, watch = nil, nil; return end
    if set ~= v:get_address() then set = v:get_address(); guarded("height", lower, v) end
    if watch then guarded("check", function()            -- CHECK
        local function node(o) local f = o:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
        watch.f = watch.f + 1; local s = v:call(watch.who.get); local n = node(s)
        if n ~= watch.n and watch.f <= 90 then watch.n = n; local p, q = s:call("get_position"), v:call("get_position")
            L("CHECK   frame %d: %s at %s, %.1f m from V, %.1f higher, V at %s", watch.f, watch.name, n, math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2), p.y - q.y, node(v)) end
        if watch.f > 90 then watch = nil end
    end) end
end)
