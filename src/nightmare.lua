-- Nightmare's handling (K, 2026-12-22): he may be heavy, not deaf. What was measured and what is settled: docs/NIGHTMARE.md. No file of the game's is replaced.
--   Ridden: a press counts from the moment his attack lands until he can act, and the newest one is done (the game remembers a press for 5 to 30 frames only and throws away the rest);
--           a hit no longer slows his time to 0.3 for 25 frames.
--           Turning on the spot goes faster, and so do the steps that belong to it (they are at 0.9 m/s, his walk at 1.46), so that he doesn't creep out of it.
--   Unsummoned by hand (K): his blow still lands, or the beam ends, then he goes, without the recovery; the game makes him wait for that. With the DT used up he finishes as ever. His moves cost a fifth less DT, Domination keeps its three bars.
--   Always: he turns while he walks as fast as the slider says (the game's: 0.45 degrees a frame, 0.25 in the first steps), and walks faster, the whole motion, so that his feet don't slide.
--   A special arrival (through a wall, from the ceiling, as a meteorite ...) goes before a plain one wherever V stands in the area of one: the game lets most of them out only every second or third time.
local tune = state.nightmare or {}; state.nightmare = tune
if type(tune.turn) ~= "number" then tune.turn = 1.0 end      -- degrees a frame
if type(tune.spot) ~= "number" then tune.spot = 1.6 end      -- times the game's: turning on the spot
if type(tune.walk) ~= "number" then tune.walk = 1.25 end     -- times his own speed
local function b(k) return "<" .. k .. ">k__BackingField" end
local C, M, N, J = "ComboAttackReserve", "CommandAttackReserve", "NormalAttackReserve", "JumpReserve"
local HEARS = {                                          -- bank, motion: lands, may act (the game's own), and what may follow there
    [20] = { [0] = { 69, 126, C, M, J }, [1] = { 93, 160, C, M, J }, [2] = { 95, 165, C, M, J },             -- Combo A 1, and out of a turn
             [10] = { 56, 90, C, M, J }, [20] = { 89, 165, M, N, J }, [52] = { 55, 165, M, N, J },           -- Combo A 2 and 3, Combo B's end
             [120] = { 7, 192, M, N, J }, [1000] = { 55, 100, M, N, J }, [1010] = { 55, 100, M, N, J },      -- Desperado; Strongpoint, Critical Position: the bursts, 30 behind the beam
             [1050] = { 65, 105, C, M, N, J }, [2020] = { 0, 234, M, N, J } },                               -- Domination, once it is over
    [0] = { [1000] = { 40, 60, M, N, J }, [1100] = { 45, 60, M, N, J }, [1020] = { 0, 85, C, M, N, J }, [1120] = { 0, 85, C, M, N, J },      -- off the ground, landing
            [9060] = { 30, 80, M, N, J }, [9150] = { 40, 75, M, N, J } } }                                   -- Illegal Move
local LANDED = {                                         -- bank, motion: from here on the blow has landed (or the beam is over). In a motion of these banks that is missing here he doesn't leave: a wind-up, a fall, a beam
    [20] = { [0] = 90, [1] = 121, [2] = 125, [10] = 80, [20] = 98, [52] = 60, [120] = 12, [1000] = 52, [1010] = 52, [1050] = 67, [2020] = 5 },
    [0] = { [0] = 0, [10] = 0, [20] = 0, [1020] = 5, [1120] = 5, [9010] = 50, [9060] = 45, [9150] = 45 } }      -- idle; landings; Illegal Move
local WALKS = { [0] = true, [10] = true, [20] = true }       -- bank 1
local SLOW = 0.3                                         -- ServantParameter.Damage.HitSlow.Rate
local PLAIN, JUMPS_IN = { [0] = true, [1] = true }, 5        -- AppearType: Portal and Ground; Jump
local TURNED, STEPS = 72, 1.5                            -- the turn on the spot is done by this frame; the steps after it, times his walk
local CHEAPER, ALL = 0.8, 3000.0                         -- the price of his moves; Domination's
local RETREAT, GOING = 5, 3                              -- OrderInfo.OrderType, ServantController.Status: setOrder sets both at once
local ACT = "setAction(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local VIEW, NEAR = 90.0, 8.0                             -- the camera turns to him as he arrives if he is this near to its view (degrees; the game's 45) and at least this far off (metres; 12.5 to 18)
local him, slowed = {}, nil
local failed, told = {}, 0
local function L(fmt, ...) log.info(string.format("[UBW nightmare] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local function CHECK(...) if told < 60 then told = told + 1; L("%s", "CHECK " .. ...) end end

local function hitSlow(rate) if him.c and slowed ~= rate then him.c:get_field("CharacteristicParameter"):get_field("Damage"):get_field("HitSlow"):set_field("Rate", rate); slowed = rate end end
local function pace()
    local l, want = him.layer, nil
    if him.bank == 1 then if WALKS[him.id] then want = tune.walk elseif him.id >= 8000 then want = him.f < TURNED and tune.spot or tune.walk * STEPS end end
    if want then if math.abs(l:call("get_Speed") - want) > 0.001 then l:call("set_Speed", want) end; him.fast = want
    elseif him.fast then if math.abs(l:call("get_Speed") - him.fast) < 0.001 then l:call("set_Speed", 1.0) end; him.fast = nil end
end
local function nodeOf(n) local m = n:get_field(b("cachedMotionFSM2")); return m and tostring(m:call("getCurrentNodeName", 0)) or "" end
local function leave(v)                                  -- V has taken him back: setOrder puts his status to 3 and leaves the action "Retreat" with him (its field Enable is never used), which waits for the end of the recovery
    local c, n = him.c, v:call("get_nightmare"); local o = c and c:get_field(b("order")); if not o then return end
    local st, act = c:get_field(b("status")), o:get_field("Action"); act = act and tostring(act) or ""
    local pad = v:call("get_padInput")                  -- CHECK: is the press taken at all
    if pad and st == 1 and shared.night and pad:get_field(b("buttonReleaseFlags")) & shared.night ~= 0 then him.press = 0 end
    if him.press then him.press = st == 1 and him.press + 1 or nil; if him.press == 20 then him.press = nil; CHECK(string.format("button let go, he stays: %s %d/%d frame %.0f, DT %.0f, barred %s, he arrives %s, V barred %s", nodeOf(n), him.bank, him.id, him.f, v:call("get_devilTriggerGauge"),
        tostring(v:call("get_isNightmareBanRetreat")), tostring(n:call("isTag", 0xda2a7a5f, 0)), tostring(v:call("isTag", 0xfbb18672, 0)))) end end
    if st ~= GOING then him.spent = nil; return end
    if him.spent == nil then                             -- by hand or with the DT used up: only now to be told apart, it fills again at once
        him.spent = v:call("get_devilTriggerGauge") < 10.0; CHECK(string.format("taken back at %s %d/%d frame %.0f, DT %.0f, order '%s' type %d", nodeOf(n), him.bank, him.id, him.f, v:call("get_devilTriggerGauge"), act, o:get_field("Type")))
    end
    if him.spent or act == "" or o:get_field("Type") ~= RETREAT then return end
    local at = nodeOf(n); if at == "" or at == "Empty" or at:find("^Appear") or at:find("^Retreat") or at:find("^Damage") or at:find("^Provoke") then return end
    local from = him.bank == 1 and 0 or (LANDED[him.bank] or {})[him.id]; if not from or him.f < from then return end
    CHECK(string.format("goes from %s %d/%d frame %.0f", at, him.bank, him.id, him.f)); n:call(ACT, sdk.create_managed_string(act), 0, 0.0, 10.0, 1, 0, true, true, false, 0); o:call("reset")
end
local function hear()                                    -- what is remembered already is put aside, so that a new press shows
    local t, kinds = him.c:call("getServantTrack", 0), nil; if not t then return end
    if him.bank == 1 and him.id >= 8000 then if not t:get_field("AllStart") then kinds = { 0, 0, M } end          -- turning on the spot: punch and jump he takes at once, the rest once he may walk on
    else local m = HEARS[him.bank]; m = m and m[him.id]; if m and him.f >= m[1] and him.f < m[2] then kinds = m end end
    if not kinds then return end
    for i = 3, #kinds do t:set_field(kinds[i], true) end
    him.was = him.c:get_field(b("cancelReserveBit")); if him.was ~= 0 then him.c:call("set_cancelReserveBit", 0) end; him.kept = true
end
re.on_pre_application_entry("UpdateBehavior", function()
    him.kept = nil; local ok, v = pcall(getV); if not ok or not v then him = {}; slowed = nil; return end
    guarded("him", function()
        local n = v:call("get_nightmare"); local c = n and n:call("get_cachedServantController"); if not c then him = {}; slowed = nil; return end
        local a = c:get_address(); if him.addr ~= a then him = { addr = a }; slowed = nil end; him.c = c
        local l = c:call("get_cachedMotion"); l = l and l:call("getLayer", 0); him.layer = l; if not l then return end
        him.bank, him.id, him.f, him.ride = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame"), v:call("get_isRide") == true
        hitSlow(him.ride and 1.0 or SLOW); pace(); if him.ride then hear() end
        local st = c:get_field(b("status")); if st == 1 and him.st ~= 1 then CHECK("he comes, special place: " .. tostring(him.special) .. ", kinds in this level: " .. (him.kinds or "?")); him.special = nil end; him.st = st
    end)
end)
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if ok and v then guarded("leave", leave, v) end
    if not him.kept then return end; him.kept = nil
    guarded("remember", function()
        local now = him.c:get_field(b("cancelReserveBit"))
        if now == 0 and him.was ~= 0 then him.c:call("set_cancelReserveBit", him.was) end
    end)
end)
sdk.hook(sdk.find_type_definition("app.fsm2.servant.ServantDevilTriggerCostAction"):get_method("start"), function(args)      -- only he has them
    local st = thread.get_hook_storage(); st.a = nil
    guarded("price", function() local a = sdk.to_managed_object(args[2]); local own = a:get_field("Cost"); if own < ALL then st.a, st.cost = a, own; a:set_field("Cost", own * CHEAPER) end end)
end, function(r) local st = thread.get_hook_storage(); if st.a then st.a:set_field("Cost", st.cost); st.a = nil end; return r end)
-- turning: the game reads the speed right here, from the track of the motion
sdk.hook(sdk.find_type_definition("app.fsm2.servant.ServantCommonAction"):get_method("updateHoming"), function(args)
    local st = thread.get_hook_storage(); st.t = nil; if him.bank ~= 1 then return end
    guarded("turn", function()
        local c = sdk.to_managed_object(args[2]):get_field(b("cachedServantController")); if not c or c:get_address() ~= him.addr then return end
        local t = c:call("getServantTrack", 0); local own = t and t:get_field("RotationSpeed"); if own and own > 0.0 and own < tune.turn then st.t, st.own = t, own; t:set_field("RotationSpeed", tune.turn) end
    end)
end, function(r) local st = thread.get_hook_storage(); if st.t then st.t:set_field("RotationSpeed", st.own); st.t = nil end; return r end)

-- Special arrivals. The table gives each kind its priority (kinds of the same one are drawn), its timer and how many summonings it sits out after use; a place can have its own
local function each(list, f) for i = 0, list:call("get_Count") - 1 do local x = list:call("get_Item", i); if x then f(x) end end end
sdk.hook(sdk.find_type_definition("app.NightmareSpecialAppearManager"):get_method("getAppearInfo"), function(args)
    guarded("arrivals", function()
        local m = sdk.to_managed_object(args[2])
        local k = {}; each(m:get_field("appearCalcDataList"), function(x) local l = x:get_field("appearSettingList"); k[#k + 1] = x:get_field("Type") .. " (" .. (l and l:call("get_Count") or 0) .. ")" end); him.kinds = table.concat(k, " ")      -- CHECK
        each(m:get_field("appearCalcDataList"), function(x) if not PLAIN[x:get_field("Type")] then x:set_field("IntervalTimer", 0.0); x:set_field("IntervalCount", 0) end end)
    end)
end, function(r)
    him.special = nil; if sdk.to_int64(r) ~= 0 then guarded("which", function() local s = sdk.to_managed_object(r):get_field("AppearSetting"); him.special = s and s:get_field("ActionType") end) end; return r      -- CHECK
end)
local tabled = nil
re.on_application_entry("UpdateBehavior", function()     -- the priorities are read when a level brings its places
    guarded("table", function()
        local m = sdk.get_managed_singleton("app.NightmareSpecialAppearManager"); local u = m and m:get_field("appearUserData"); if not u or u:get_address() == tabled then return end
        each(u:get_field("RoutineData"), function(x) if x:get_field("ActionType") == JUMPS_IN and x:get_field("Priority") == 3 then x:set_field("Priority", 4) end end); tabled = u:get_address()
    end)
end)
-- the camera at his arrival: its rule stands in a list of the camera's, read right after this
local seen = nil
sdk.hook(sdk.find_type_definition("app.PlayerCameraController"):get_method("RequestNightmareAppearCamera"), function(args)
    guarded("camera", function()
        local l = sdk.to_managed_object(args[2]):get_field("_NightmareAppearParameterList"); if not l or l:get_address() == seen then return end
        each(l:get_field("CameraParameterList"), function(x) for _, k in ipairs({ "GroundParameter", "AirParameter" }) do local p = x:get_field(k); if p then p:set_field("PermissionAngle", VIEW); p:set_field("PermissionDistanceMin", NEAR) end end end); seen = l:get_address()
    end)
end, function(r) return r end)
re.on_script_reset(function() pcall(hitSlow, SLOW); if him.fast then pcall(function() him.layer:call("set_Speed", 1.0) end) end end)

return function()
    if not imgui.tree_node("Nightmare") then return end
    local c, x = imgui.slider_float("Turning while he walks (degrees a frame, the game's: 0.45)", tune.turn, 0.45, 1.6, "%.2f"); if c then tune.turn = x; save() end
    c, x = imgui.slider_float("Turning on the spot (times the game's)", tune.spot, 1.0, 2.6, "%.2f"); if c then tune.spot = x; save() end
    c, x = imgui.slider_float("Walking speed (times the game's)", tune.walk, 1.0, 1.6, "%.2f"); if c then tune.walk = x; save() end
    imgui.tree_pop()
end
