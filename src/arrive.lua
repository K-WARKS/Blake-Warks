-- A familiar's lock-on + direction move out of the tattoos (K, 2026-12-22). The game knows the command there, but only summons (PlayerV.updateShadowCommandCancel / updateGriffonCommandCancel at status 0).
-- Here the familiar is brought out without V's summoning gesture, and the move's order takes the place of Appear, with the numbers and V's gesture of the game's own order code for a familiar that is out
-- (the lambdas of those two functions). That is how the game does it for V's jump, glide and dodge out of the tattoos (summonsServant with type 6, 11 to 13).
-- In the air V plays his summoning pose, which holds him up (K); that its motion summons once more does nothing: summonsServant leaves a familiar alone that is out.
-- Not bought: the game's plain summon, as ever. Recall held: the plain summon, too (K). Without a direction nothing is changed here: her attacks on arrival (out of the ground, an enemy within 6 m; out of the air) stay.
local HOME, ACTIVE, LOCKON = 0, 1, 0x10                  -- ServantController.Status; lock-on held, in PadInput's flags
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local ORDER = "setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"
local ACT = "setAction(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local function b(k) return "<" .. k .. ">k__BackingField" end
local WHO = {                                            -- move: what this command orders, or nil if it isn't bought; as the game asks (commandType: Shadow's Lever..WS, Griffon's Lever..WL)
    Shadow = { get = "get_shadow", servant = 0, pose = 4, check = "updateShadowCommandCancel", skills = "Shadow", move = {
        [0x1] = function(s, all) return (all or s:get_field("Stinger") >= 1) and "Stinger" end, [0x2] = function() return "HighTime" end, [0x10] = function(s, all) return (all or s:get_field("Spear")) and "Skewer" end },
        effects = { { 0, 2, 1 } }, sound = "SND_MOT_EM5801_SHADOW_APPEAR" },                   -- what her and his appearing next to an enemy (10/100) has: frame, container, effect; and its sound
    Griffon = { get = "get_griffon", servant = 1, pose = 3, check = "updateGriffonCommandCancel", skills = "Griffon", move = {
        [0x4] = function(s, all) return (all or s:get_field("Rush")) and "Rush" end, [0x8] = function() return "AmbientElectric" end,
        [0x20] = function(s, all) return (all or s:get_field("ElectricScissors") >= 1) and "ElectricScissors" end },
        effects = { { 0, 0, 1 }, { 9, 2, 0 } }, sound = "SND_MOT_EM5800_SUMMON" },
}
local failed = {}
local function L(fmt, ...) log.info(string.format("[UBW arrive] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local watch = nil                                        -- CHECK
local DEEP = 8.0                                         -- metres under V: from here on there is no ground for Shadow
local fresh = {}                                         -- name: out a moment ago: { f, who, seen }
local function begin(s, c, action)                       -- as SetOrderAction does with an order it takes up: the action, then the order is done with
    s:call(ACT, sdk.create_managed_string(action), 0, 0.0, 0.0, 1, 0, true, true, false, 0); c:get_field(b("order")):call("reset")
end
local function arrive(name, who, this)                   -- true: done, the game needn't look any more
    local v = getV(); if not v or this ~= v:get_address() then return false end
    local s = v:call(who.get); local c = s and s:call("get_cachedServantController"); if not c or c:get_field(b("status")) ~= HOME then return false end
    local move = who.move[tonumber(c:get_field(b("commandType")))]; if not move or shared.recallHeld and shared.recallHeld() then return false end
    local pad = v:call("get_padInput"); if not pad or pad:get_field(b("buttonOnFlags")) & LOCKON == 0 then return false end
    local ground, up = v:call("isGround"), v:call("get_groundHeight"); if who == WHO.Shadow and up > DEEP then return false end
    local order = move(v:get_field(b("saveData")):get_field(who.skills), v:get_field("_IsSummon")); if not order then return false end
    local pose = not ground and v:call("get_isInstructionGesture")
    v:call("summonsServant", who.servant, false, -2, true); if c:get_field(b("status")) ~= ACTIVE then return false end
    if who == WHO.Shadow and not ground then             -- V in the air: her moves of the ground, there, as when she is out (the game goes by where she is, not he; K: one outcome). The air arrival had put her metres ahead
        local q, p = v:call("get_position"), s:call("get_position"); local x, z = p.x - q.x, p.z - q.z; local far = math.max(1.0, math.sqrt(x * x + z * z))
        s:call("set_position", Vector3f.new(q.x + x / far, q.y - up, q.z + z / far))
    end
    c:set_field(b("isInstruction"), false); v:call("setInstructionAction", c)      -- the summon counts as an instruction; V's gesture asks that there was none
    -- The order for all that hangs on it, then the action itself: in the tattoos (state Empty) her thinking takes up an arrival, but never an attack, and she would stay there, out and unseen, deaf to every button (v0.22.1, log)
    c:call(ORDER, sdk.create_managed_string(order), 0, 10.0, 1, 0, 1); begin(s, c, order)
    if pose then v:call(ACTION, who.pose, 0, 0.0, 10.0, 2, 0, true, true) end
    fresh[name] = { f = 0, who = who }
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
-- That attack turns where she is put and drifts on with V's jump: past an enemy who stands close (K). With one within reach of her attack out of the ground she goes over to him while she takes shape, and comes down there.
local NEAR, STEP = 6.0, 0.25                             -- metres; metres per frame: 30 frames of taking shape
local blade = nil                                        -- { target, x, z }
local function node(o) local f = o:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local function guide(v)
    local s = v:call("get_shadow"); local n = s and node(s) or ""
    if n:sub(1, 10) ~= "Dart.Dart." or s:get_field(b("appearNo")) ~= AIR then blade = nil; return end
    local p = s:call("get_position")
    if not blade then
        local o = v:call("get_lockOnTarget"); local d = v:call("get_targetLengthXZ"); blade = { target = o and o:call("get_isValid") and d <= NEAR and o or nil }
        local q = v:call("get_position"); L("CHECK her air attack: %.1f m from V, target %.1f m from him%s", math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2), d, blade.target and "" or ", left alone")
    end
    if not blade.target then return end
    if n == "Dart.Dart.Start" and blade.target:call("get_isValid") then local t = blade.target:call("get_position"); blade.x, blade.z = t.x, t.z end      -- from then on she stays over that place
    if n ~= "Dart.Dart.Start" and n ~= "Dart.Dart.Loop" or not blade.x then return end
    local x, z = blade.x - p.x, blade.z - p.z; local far = math.sqrt(x * x + z * z); if far < 0.01 then return end
    local k = math.min(1.0, STEP / far); s:call("set_position", Vector3f.new(p.x + x * k, p.y, p.z + z * k))
end
-- The arrival is what makes a familiar seen and heard; its state never runs here. In the tattoos the model is off (Griffon's stays off, Shadow's goes back to what it was before), so it is switched on here, and the arrival's
-- own effect and sound come with the move, which doesn't wait for them (K).
local function shown(s) local m = s:call("get_cachedMesh"); if not s:call("get_drawSelf") then s:call("set_drawSelf", true) end; if m and not m:call("get_Enabled") then m:call("set_Enabled", true) end end
local function enter(v, name)
    local a = fresh[name]; local who = a.who; local s = v:call(who.get); local n = s and node(s) or ""
    if not a.seen then
        a.f = a.f + 1; if a.f > 10 then fresh[name] = nil; return end
        if n == "Empty" or n:sub(1, 7) == "Retreat" then return end
        a.seen, a.f = true, 0; shown(s); guarded("sound", function() s:call("triggerSE(System.String)", sdk.create_managed_string(who.sound)) end)
        L("CHECK %s to be seen: drawn %s, model %s", name, tostring(s:call("get_drawSelf")), tostring(s:call("get_cachedMesh"):call("get_Enabled")))
    end
    for _, e in ipairs(who.effects) do if e[1] == a.f then guarded("effect", function()
        local c = s:call("get_cachedEffect"):call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", e[2], e[3], -1); if not c then L("CHECK %s effect %d-%d did not start", name, e[2], e[3]) end end) end end
    a.f = a.f + 1; if n:sub(1, 4) == "Wait" or n:sub(1, 4) == "Move" then shown(s) end      -- a state of the move's may hide it and give back what it found
    if a.f > 300 then fresh[name] = nil end
end
-- An order she (or he) never takes up in the tattoos leaves a familiar out, unseen and deaf. Should one wait there, whoever gave it, it is begun here.
local WAIT, EVENT = 20, 16                               -- frames; Character.SystemStatus.Event
local waiting = {}
local function wake(v, name, who)
    local s = v:call(who.get); local c = s and s:call("get_cachedServantController"); local o = c and c:get_field(b("order")); local a = o and o:get_field("Action"); a = a and tostring(a) or ""
    if a == "" or c:get_field(b("status")) ~= ACTIVE or node(s) ~= "Empty" or v:call("get_systemStatus"):call("getRawData") & EVENT ~= 0 then waiting[name] = nil; return end
    waiting[name] = (waiting[name] or 0) + 1; if waiting[name] < WAIT then return end
    waiting[name] = nil; L("%s was stuck in the tattoos with the order %s", name, a); begin(s, c, a)
end
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then set, watch, fresh = nil, nil, {}; return end
    guarded("guide", guide, v); for name in pairs(WHO) do if fresh[name] then guarded("enter", enter, v, name) end end
    for name, who in pairs(WHO) do guarded("wake", wake, v, name, who) end
    if set ~= v:get_address() then set = v:get_address(); guarded("height", lower, v) end
    if watch then guarded("check", function()            -- CHECK
        watch.f = watch.f + 1; local s = v:call(watch.who.get); local n = node(s)
        if n ~= watch.n and watch.f <= 90 then watch.n = n; local p, q = s:call("get_position"), v:call("get_position")
            L("CHECK   frame %d: %s at %s, %.1f m from V, %.1f higher, V at %s", watch.f, watch.name, n, math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2), p.y - q.y, node(v)) end
        if watch.f > 90 then watch = nil end
    end) end
end)
