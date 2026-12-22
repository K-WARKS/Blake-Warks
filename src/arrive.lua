-- A familiar's lock-on + direction move out of the tattoos (K, 2026-12-22). The game knows the command there, but only summons (PlayerV.updateShadowCommandCancel / updateGriffonCommandCancel at status 0).
-- Here the familiar is brought out just before the game looks, without V's summoning gesture, and may be given a command in that one frame: the game's own code then sees a familiar that is out, gives the move's order
-- in the place of Appear, and V his order gesture. That is how the game does it for V's jump, glide and dodge out of the tattoos (summonsServant with type 6, 11 to 13).
-- In the air V plays his summoning pose, which holds him up (K); its motion would summon once more, which is left out. Not bought: the game's plain summon, as ever. Recall held: the plain summon, too (K).
local HOME, ACTIVE, ATTACK, LOCKON = 0, 1, 1, 0x10       -- ServantController.Status; OrderInfo.OrderType; lock-on held, in PadInput's flags
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local function b(k) return "<" .. k .. ">k__BackingField" end
local WHO = {                                            -- may: may this command be a move now? as the game asks at status 0 and 1 (commandType: Shadow's Lever..WS, Griffon's Lever..WL)
    Shadow = { get = "get_shadow", servant = 0, pose = 4, at = "SummonShadow", check = "updateShadowCommandCancel", skills = "Shadow",
        may = { [0x1] = function(s, ground) if ground then return s:get_field("Stinger") >= 1 end return s:get_field("DartSpecial") end,
                [0x2] = function(s, ground) return ground or s:get_field("DartSpecial") end, [0x10] = function(s, ground) return ground and s:get_field("Spear") end } },
    Griffon = { get = "get_griffon", servant = 1, pose = 3, at = "SummonGriffon", check = "updateGriffonCommandCancel", skills = "Griffon",
        may = { [0x4] = function(s) return s:get_field("Rush") end, [0x8] = function() return true end, [0x20] = function(s) return s:get_field("ElectricScissors") >= 1 end } },
}
local failed, posing = {}, nil                           -- posing: the familiar whose pose V plays though it is out already
local function L(fmt, ...) log.info(string.format("[UBW arrive] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local function node(o) local f = o:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local function skilled(v, who, command, ground)
    local may = who.may[command]; if not may then return false end
    return v:get_field("_IsSummon") or may(v:get_field(b("saveData")):get_field(who.skills), ground)
end
local watch = nil                                        -- CHECK
for name, who in pairs(WHO) do
    sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method(who.check), function(args)
        local st = thread.get_hook_storage(); st.c = nil
        guarded(name, function()
            local v = getV(); if not v or sdk.to_int64(args[2]) ~= v:get_address() then return end
            local s = v:call(who.get); local c = s and s:call("get_cachedServantController"); if not c or c:get_field(b("status")) ~= HOME then return end
            local command = tonumber(c:get_field(b("commandType"))); if not command or command == 0 or shared.recallHeld and shared.recallHeld() then return end
            local pad = v:call("get_padInput"); if not pad or pad:get_field(b("buttonOnFlags")) & LOCKON == 0 then return end      -- the game's own condition for a move
            local ground = v:call("isGround"); if not skilled(v, who, command, ground) then return end
            local free = not ground and v:call("get_isInstructionGesture")
            v:call("summonsServant", who.servant, false, -2, false); if c:get_field(b("status")) ~= ACTIVE then return end
            local t = c:call("getServantTrack", 0); if not t then return end
            c:call("set_isCancel", false); c:call("set_cancelBlock", false); t:set_field("CommandStart", true)
            st.c, st.t, st.v, st.free, st.command, st.ground = c, t, v, free, command, ground
        end)
    end, function(ret)
        local st = thread.get_hook_storage(); local c = st.c; st.c = nil
        if c then guarded(name .. " after", function()
            st.t:set_field("CommandStart", false); local o = c:get_field(b("order")); local taken = o:get_field("Type") == ATTACK
            if taken and st.free then posing = { who = who, f = 0 }; st.v:call(ACTION, who.pose, 0, 0.0, 10.0, 2, 0, true, true) end
            watch = { name = name, who = who, f = 0 }    -- CHECK
            L("CHECK %s out of the tattoos, command %d, %s: %s (order %s, type %s), pose %s", name, st.command, st.ground and "ground" or "air", taken and "taken" or "NOT TAKEN", tostring(o:get_field("Action")), tostring(o:get_field("Type")), tostring(st.free))
        end) end
        return ret
    end)
end
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("summonsServant"), function(args)      -- the pose's motion asks for it, too (isSequenceSetting)
    if posing and sdk.to_int64(args[4]) & 0xFF == 1 and sdk.to_int64(args[3]) & 0xFFFFFFFF == posing.who.servant then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(ret) return ret end)
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then posing, watch = nil, nil; return end
    if posing then guarded("pose", function() posing.f = posing.f + 1; if posing.f > 3 and node(v):sub(1, #posing.who.at) ~= posing.who.at then posing = nil end end) end
    if watch then guarded("check", function()            -- CHECK
        watch.f = watch.f + 1; local s = v:call(watch.who.get); local n = node(s)
        if n ~= watch.n and watch.f <= 60 then watch.n = n; local p, q = s:call("get_position"), v:call("get_position")
            L("CHECK   frame %d: %s at %s, %.1f m from V, V at %s", watch.f, watch.name, n, math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 + (p.z - q.z) ^ 2), node(v)) end
        if watch.f > 60 then watch = nil end
    end) end
end)
