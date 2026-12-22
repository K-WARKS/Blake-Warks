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
local function node(o) local f = o:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local watch = nil                                        -- CHECK
local DEEP = 8.0                                         -- metres under V: from here on there is no ground for Shadow
local fresh = {}                                         -- name: out a moment ago: { f, who, seen }
local function begin(s, c, action)                       -- as SetOrderAction does with an order it takes up: the action, then the order is done with
    s:call(ACT, sdk.create_managed_string(action), 0, 0.0, 0.0, 1, 0, true, true, false, 0); c:get_field(b("order")):call("reset")
end
-- Shadow comes as what she is in between, a puddle (K: never above the ground between the tattoos and a Stinger, which sinks her first; her appearing blended into the attack). Her moves all begin with a wind-up, so nothing is
-- waited for: while it runs she is under the floor, as in the game's own appearing next to an enemy (10/100, from 1.4 m below), and on her way to where the move can hit at all. High Time's blade only hits close by; Stinger carries
-- her some 7 m; Skewer's drill is aimed at the target (Em5801SkewerAction, 25 degrees down to 50 up) and some 12 m long, so she stays at V's side for it (K). In a mission she waits next to the enemy, so the game never has this.
local MOVES = {                                          -- reach: metres from the target at which it hits; glide: frames of the way; up: the frame at which she has come up; soon: the frame from which she does, with no way to go
    Stinger = { reach = 6.5, glide = 20, hidden = 30 },  -- under until its dash begins; the motion has faded her out at 26
    HighTime = { reach = 1.8, glide = 11, up = 17 },     -- crouches until 18, then leaps: she comes up into that
    Skewer = { reach = 10.0, glide = 12, up = 45, soon = 1 },          -- she turns into the cannon until 53, where her own mesh goes off: K wants to see that as she rises
}
local DEPTH = 2.0                                        -- metres under the floor
local MORE, UNKNOWN = 2.0, 8.0                           -- metres on top of the game's own range; the range should it not be readable
-- How far from V she may come up: OrderArea, over which the game measures her from V (ServantController.updateBattleMode: farther off she leaves the fight and is fetched back), and a little more (K).
local function range(c) local ok, x = pcall(function() return c:get_field("CharacteristicParameter"):call("get_orderAction"):get_field("OrderArea") end); return (ok and x and x > 1.0 and x or UNKNOWN) + MORE, ok and x end
local dive = nil                                         -- { s, m, order, f, from, to, down, hip, base, wrote }
local function plunge(v, s, order, up, c)
    local q, p, m = v:call("get_position"), s:call("get_position"), MOVES[order]; local x, z = p.x - q.x, p.z - q.z; local far = math.max(1.0, math.sqrt(x * x + z * z)); x, z = x / far, z / far
    local a = { x = q.x + x, z = q.z + z }; local to, o = a, v:call("get_lockOnTarget"); local d = 0.0
    if o and o:call("get_isValid") then
        local t = o:call("get_position"); x, z = t.x - q.x, t.z - q.z; d = math.sqrt(x * x + z * z); local way = math.min(d - m.reach, (range(c)))
        if way > 1.0 then to = { x = q.x + x / d * way, z = q.z + z / d * way } end
    end
    s:call("set_position", Vector3f.new(a.x, q.y - up, a.z)); dive = { s = s, m = m, order = order, f = 0, first = to ~= a and m.glide or m.soon or m.glide, from = a, to = to, down = 1.0 }
    L("CHECK %s: target %.1f m from V, she goes %.1f m; the game's range %s", order, d, math.sqrt((to.x - a.x) ^ 2 + (to.z - a.z) ^ 2), tostring(select(2, range(c))))
end
-- Griffon's back attack has two forms (state AmbientElectric): around V, if an enemy is within 4 m of V, if the target is dying, or if Griffon is more than 5 m from V; else at the target. The summon puts him anywhere from 2 to 12 m
-- from V, so out of the tattoos it was a matter of luck (K). He begins at V's side: then it only hangs on whether V needs him.
local function beside(v, s) local q, p = v:call("get_position"), s:call("get_position"); local x, z = p.x - q.x, p.z - q.z; local far = math.max(1.0, math.sqrt(x * x + z * z)); s:call("set_position", Vector3f.new(q.x + x / far, q.y + 2.0, q.z + z / far)) end
-- Shadow is let out of the tattoos into her Wait for a frame, unseen under the floor, and the move begins from there, as when she is out. Straight out of the state Empty its first frame is lost, and what hangs on that alone: Skewer's
-- cannon (Em5801BlendPartsTrack, frame 0 of 20/200), so that she went off at 53 with nothing in her place, and the drill came with the next motion, too late to hit.
local pending = {}                                       -- name: { s, c, order, f }
local function step(name)
    local p = pending[name]; p.f = p.f + 1; if node(p.s) == "Empty" and p.f < 5 then return end
    pending[name] = nil; begin(p.s, p.c, p.order)
end
local function arrive(name, who, this)                   -- true: done, the game needn't look any more
    local v = getV(); if not v or this ~= v:get_address() or shared.aboard(v) then return false end
    local s = v:call(who.get); local c = s and s:call("get_cachedServantController"); if not c or c:get_field(b("status")) ~= HOME then return false end
    local move = who.move[tonumber(c:get_field(b("commandType")))]; if not move or shared.recallHeld and shared.recallHeld() then return false end
    local pad = v:call("get_padInput"); if not pad or pad:get_field(b("buttonOnFlags")) & LOCKON == 0 then return false end
    local ground, up = v:call("isGround"), v:call("get_groundHeight"); if who == WHO.Shadow and up > DEEP then return false end
    local order = move(v:get_field(b("saveData")):get_field(who.skills), v:get_field("_IsSummon")); if not order then return false end
    local pose = not ground and v:call("get_isInstructionGesture")
    v:call("summonsServant", who.servant, false, -2, true); if c:get_field(b("status")) ~= ACTIVE then return false end
    if who == WHO.Shadow then guarded("dive", plunge, v, s, order, up, c) elseif order == "AmbientElectric" then beside(v, s) end
    c:set_field(b("isInstruction"), false); v:call("setInstructionAction", c)      -- the summon counts as an instruction; V's gesture asks that there was none
    -- The order for all that hangs on it, then the action itself: in the tattoos (state Empty) her thinking takes up an arrival, but never an attack, and she would stay there, out and unseen, deaf to every button (v0.22.1, log)
    c:call(ORDER, sdk.create_managed_string(order), 0, 10.0, 1, 0, 1)
    if who == WHO.Shadow then begin(s, c, "Wait"); pending[name] = { s = s, c = c, order = order, f = 0 } else begin(s, c, order) end; if dive and dive.s == s then s:call("set_drawSelf", false) end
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
local function puddle(s) return s:call("get_cachedEffect"):call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 2, 1, -1) end
local function diving()                                  -- after the behaviours: her way, and when she comes up
    local d = dive; if not d then return end; local s, m, n = d.s, d.m, node(d.s)
    if n == "Empty" or n:sub(1, 7) == "Retreat" or d.f == 0 and n:sub(1, 4) == "Wait" then d.wait = (d.wait or 0) + 1; if d.wait > 10 then shown(s); dive = nil end; return end
    d.f = d.f + 1; local l = s:call("get_cachedMotion"):call("getLayer", 0); local f = l:call("get_Frame")
    local first = n:sub(1, #d.order + 1) == d.order .. "." and (m.up or n:sub(-6) == ".Start")
    if d.f <= m.glide and (first or m.up) then local k = d.f / m.glide; s:call("set_position", Vector3f.new(d.from.x + (d.to.x - d.from.x) * k, s:call("get_position").y, d.from.z + (d.to.z - d.from.z) * k)) end
    if m.up then
        if d.f == m.glide and d.to ~= d.from then guarded("puddle", puddle, s) end
        d.down = d.f < d.first and 1.0 or math.max(0.0, 1.0 - (d.f - d.first) / (m.up - d.first)); d.down = d.down * d.down * (3.0 - 2.0 * d.down)
        if d.f >= d.first then shown(s) end; if d.down <= 0.0 then dive = nil end
    else
        if not first or f >= m.hidden then shown(s) end      -- drawn again before the dash's state looks what it has to give back
        if not first then dive = nil end
    end
end
local function sink()                                    -- after the motions: her hip, and all that hangs on it, under the floor
    local d = dive; if not d or d.f < 1 and node(d.s) == "Empty" then return end      -- from the very frame on which she leaves the tattoos: she was seen for one (K)
    d.hip = d.hip or d.s:call("get_GameObject"):call("get_Transform"):call("getJointByName", "Hip"); if not d.hip then return end
    local p = d.hip:call("get_LocalPosition"); if not (d.wrote and math.abs(p.y - d.wrote) < 1e-4) then d.base = p.y end      -- a motion that stands still doesn't write anew
    d.wrote = d.base - DEPTH * d.down; d.hip:call("set_LocalPosition", Vector3f.new(p.x, d.wrote, p.z))
end
re.on_application_entry("UpdateMotion", function() if dive then guarded("sink", sink) end end)
local function enter(v, name)
    local a = fresh[name]; local who = a.who; local s = v:call(who.get); local n = s and node(s) or ""
    if not a.seen then
        a.f = a.f + 1; if a.f > 10 then fresh[name] = nil; return end
        if n == "Empty" or n:sub(1, 7) == "Retreat" then return end
        a.seen, a.f = true, 0; if not (dive and who == WHO.Shadow) then shown(s) end; guarded("sound", function() s:call("triggerSE(System.String)", sdk.create_managed_string(who.sound)) end)
        L("CHECK %s to be seen: drawn %s, model %s", name, tostring(s:call("get_drawSelf")), tostring(s:call("get_cachedMesh"):call("get_Enabled")))
    end
    for _, e in ipairs(who.effects) do if e[1] == a.f then guarded("effect", function()
        local c = s:call("get_cachedEffect"):call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", e[2], e[3], -1); if not c then L("CHECK %s effect %d-%d did not start", name, e[2], e[3]) end end) end end
    a.f = a.f + 1; if n:sub(1, 4) == "Wait" or n:sub(1, 4) == "Move" or n:sub(-4) == ".End" then shown(s) end      -- a state of the move's may hide it and give back what it found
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
    local ok, v = pcall(getV); if not ok or not v then set, watch, fresh, dive, pending = nil, nil, {}, nil, {}; return end
    guarded("guide", guide, v); for name in pairs(WHO) do if pending[name] then guarded("step", step, name) end end; if dive then guarded("diving", diving) end
    for name, who in pairs(WHO) do if fresh[name] and not pending[name] and not (who == WHO.Shadow and dive and dive.f == 0) then guarded("enter", enter, v, name) end end
    for name, who in pairs(WHO) do guarded("wake", wake, v, name, who) end
    if set ~= v:get_address() then set = v:get_address(); guarded("height", lower, v) end
    if watch then guarded("check", function()            -- CHECK
        watch.f = watch.f + 1; local s = v:call(watch.who.get); local n = node(s)
        if n ~= watch.n and watch.f <= 90 then watch.n = n; local p, q = s:call("get_position"), v:call("get_position")
            local o = v:call("get_lockOnTarget"); local t = o and o:call("get_isValid") and o:call("get_position")
            L("CHECK   frame %d: %s at %s, %.1f m from V, %.1f higher, %.1f m from the target, V at %s", watch.f, watch.name, n, math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2), p.y - q.y, t and math.sqrt((p.x - t.x) ^ 2 + (p.z - t.z) ^ 2) or -1.0, node(v)) end
        if n:sub(1, 6) == "Skewer" and (watch.f == 12 or watch.f == 60 or watch.f == 150) then local g = s:call("getBlendParts", 14); L("CHECK   frame %d: her %s, cannon %s", watch.f, s:call("get_drawSelf") and "drawn" or "off", g and (g:call("get_DrawSelf") and "drawn" or "off") or "none") end
        if watch.f > 240 then L("CHECK   %d hits%s", watch.hits or 0, watch.first and ", the first at frame " .. watch.first or ""); watch = nil end
    end) end
end)
for _, t in ipairs({ "app.ServantController", "app.EnemyWeapon" }) do                    -- CHECK: does the move hit
    sdk.hook(sdk.find_type_definition(t):get_method("onAtkCalcDamageEnd"), function() if watch then watch.hits = (watch.hits or 0) + 1; watch.first = watch.first or watch.f .. " (" .. t .. ")" end end, function(ret) return ret end)
end
