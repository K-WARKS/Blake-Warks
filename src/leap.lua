-- The leap out of Mirage Edge's Stinger (settled with K, 2026-12-22): off Shadow's Skewer, and at a ledge, as Dante's. The motion is V's own, his leap out of Shadow's sprint (1/2150: 3.5 m up, 12 m far); no enemy met on the way, or it is the stab as ever.
-- On the drill she is no wave: the dash runs on it to its end, however far that is (mirage_edge.lua goes round in the dash's motion). With the target not in line with it he leaps off its side towards him.
-- The state is that of his jump forward, not the sprint's own: over that stands ShadowDash._Move, which ends (ShadowDashEnd) when she isn't his sprint. So book, landing, wall and fall are those of any jump. Its motion (0/1100) gives way to the
-- leap's, whose track (AnimationMoveTrack) moves him from then on. The jump would go where the stick points (UsePadRotation): it is told the way instead.
local RUSH, READY = 37, 10                               -- the dash in the bank of Mirage Edge, and the frame from which on it is one
local JUMP, OWN, MOVES, LEAP = "BaseMove.Jump.JumpFront.JumpFront", 1100, 1, 2150
local HEARS, FREE = 27.0, 37.0                           -- Dante's (0/1320): remembers a press from here on, lets him do everything from there on; V's own motion would let him jump at 10 and do the rest at 15
local LINE, EDGE, PULL = math.cos(math.rad(30.0)), 0.5, 0.05     -- in line with the drill; metres before its end (a frame of the dash is 0.48); metres per frame back to its middle
local UP, AHEAD = 0.3, 1.5                               -- Dante's look for a ledge (app.fsm2.player.StingerJump)
local FULL = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local function L(fmt, ...) log.info(string.format("[UBW leap] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end return ok and e end
local go, way = nil, nil                                 -- the leap: { yaw, f, on: his motion is the leap's }; the dash on the drill: { yaw, sign: to which of its ends, or nil: off its side }
local function layer(v) return v:call("get_cachedMotion"):call("getLayer", 0) end
local function turn(v, yaw) v:call("set_rotation", Quaternion.new(math.cos(yaw / 2), 0.0, math.sin(yaw / 2), 0.0)) end
local function node(v) local f = v:get_field("<cachedMotionFSM2>k__BackingField"); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end

-- A ledge as Dante's Stinger finds it: the wall that only stops who walks or attacks (it lets through what ignores "fall stops"), 0.3 m up and within 1.5 m, not one where Capcom has switched it off, and no other wall before it.
local CS = "app.Collision.CollisionSystem"
local function known(class, name) return sdk.find_type_definition(CS .. "." .. class):get_field(name):get_data(nil) end
-- What the wall is made of only the game's own query says; a list for castRay can't be made from here (create_instance gives nil: v0.25.0). true: no leap here
local function off(a, e, filter)
    local q, r, h = sdk.create_instance("via.physics.CastRayQuery"), sdk.create_instance("via.physics.CastRayResult"), sdk.create_instance(CS .. ".HitResult")
    if not q or not r or not h then error(string.format("nothing to ask with: %s %s %s", tostring(q), tostring(r), tostring(h))) end
    q:call("clearOptions"); q:call("enableAllHits"); q:call("enableNearSort"); q:call("setRay(via.vec3, via.vec3)", a, e); q:call("set_FilterInfo", filter)
    sdk.find_type_definition("via.physics.System"):get_method("castRay(via.physics.CastRayQuery, via.physics.CastRayResult)"):call(nil, q, r)
    local n = r:call("get_NumContactPoints"); local bits, stop, not_ = 0, known("MaskBits.Terrain", "TbIgnoreFallStop"), known("Attribute", "TaDisableStingerJump"); local found, shut = false, false
    for i = 0, n - 1 do h:call("setup", r, i); bits = h:get_field("MaskBits"); if bits & stop ~= 0 then found = true; shut = shut or h:get_field("MaterialAttribute") & not_ ~= 0 end end
    L("CHECK a ledge: %d hits, the last one's mask %x, a wall for falls %s, switched off %s", n, bits, tostring(found), tostring(shut)); return shut or n > 0 and not found
end
local function ledge(v)
    local cs = sdk.get_managed_singleton(CS); local t = v:call("get_GameObject"):call("get_Transform"); local p, z = t:call("get_Position"), t:call("get_AxisZ"); local stops, walls = known("Filter", "TerrainCheckPlayerFallStop"), known("Filter", "TerrainCheckPlayer")
    local a, e = Vector3f.new(p.x, p.y + UP, p.z), Vector3f.new(p.x + z.x * AHEAD, p.y + UP, p.z + z.z * AHEAD)
    local function hits(from, to, filter) return cs:call("castRay(via.vec3, via.vec3, via.physics.FilterInfo)", from, to, filter) end
    if not hits(a, e, stops) or hits(a, e, walls) or hits(e, a, walls) then return false end
    local ok, shut = pcall(off, a, e, stops); if not ok then if not failed.query then failed.query = true; L("query error: %s", tostring(shut)) end; return true end
    return not shut
end

local function leap(v, yaw, why)
    go = { yaw = yaw, f = 0 }; way = nil; turn(v, yaw)
    v:call(FULL, sdk.create_managed_string(JUMP), 0, 0.0, 4.0, 2, 0, true, true, false, 0); shared.edge.leaves()
    local p = v:call("get_position"); L("CHECK off: %s, frame %.0f of the dash, at %.1f %.1f %.1f, %.0f degrees", why, shared.edge.playing().at, p.x, p.y, p.z, math.deg(yaw))
end
sdk.hook(sdk.find_type_definition("app.fsm2.player.SequenceTrackMove"):get_method("start"), function(args) thread.get_hook_storage().me = go and not go.told and args[2] or nil end, function(ret)
    local me = thread.get_hook_storage().me; if not me then return ret end
    guarded("way", function() local a, v = sdk.to_managed_object(me), getV(); local who = a:get_field("<cachedPlayer>k__BackingField")
        if go and who and v and who:get_address() == v:get_address() then go.told = true; a:call("setTargetAngle", go.yaw) end end)
    return ret
end)

-- on the drill: along it if the target is before or behind him, else off its side
local function heading(v, d)
    local p, o = v:call("get_position"), v:call("get_lockOnTarget"); local x, z
    if o and o:call("get_isValid") then local t = o:call("get_position"); x, z = t.x - p.x, t.z - p.z else local a = v:get_field("<inputAngle>k__BackingField"); x, z = math.sin(a), math.cos(a) end
    local far = math.sqrt(x * x + z * z); if far < 0.01 then x, z, far = d.x, d.z, 1.0 end
    local dot = (x * d.x + z * d.z) / far; local sign = dot >= LINE and 1.0 or dot <= -LINE and -1.0 or nil
    L("CHECK on the drill: %.1f of %.1f m along, target %.1f m off, %.0f degrees from its line, %s", d.along, d.far, far, math.deg(math.acos(math.max(-1.0, math.min(1.0, dot)))), sign and "along it" or "off its side")
    return { sign = sign, yaw = sign and math.atan(d.x * sign, d.z * sign) or math.atan(x, z) }
end
local function ride(v, p, dash)
    local d = shared.drill.where(v); if not d then L("CHECK the drill is gone"); dash.drill, way = nil, nil; return end
    way = way or heading(v, d); if p.met and p.at >= READY then return end      -- the stab
    local why = not v:call("isGround") and "no ground" or way.sign and (way.sign > 0.0 and d.far - d.along or d.along) < EDGE and "the drill's end" or not way.sign and p.at >= READY and "the drill's side" or nil
    if why then shared.drill.leave(); leap(v, way.yaw, why)
    elseif way.sign and math.abs(d.side) > 0.01 then
        local q, pull = v:call("get_position"), math.max(-PULL, math.min(PULL, d.side)); v:call("set_position", Vector3f.new(q.x + d.z * pull, q.y, q.z - d.x * pull))
    end
end
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then go, way = nil, nil; return end
    if go then return end
    local p, dash = shared.edge.playing(), shared.edge.dash(); if not p or p.id ~= RUSH or not dash then way = nil; return end
    if dash.drill then guarded("drill", ride, v, p, dash)
    elseif p.at >= READY and not p.met and guarded("ledge", ledge, v) == true then guarded("leap", function() local z = v:call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); leap(v, math.atan(z.x, z.z), "a ledge") end) end
end)
re.on_pre_application_entry("UpdateMotion", function()
    if way then guarded("turn", function() turn(getV(), way.yaw) end) end      -- in line with the drill, not with the target
    if not go then return end
    guarded("motion", function()
        local v = getV(); local l = layer(v); local b, id = l:call("get_MotionBankID"), l:call("get_MotionID"); go.f = go.f + 1
        if not go.on and b == 0 and id == OWN then l:call("changeMotion", MOVES, LEAP, 0.0, 4.0, 2, 1); go.on = true
        elseif go.on and (b ~= MOVES or id ~= LEAP) or not go.on and go.f > 10 then
            local p = v:call("get_position"); L("CHECK %s after %d frames, for %s, at %.1f %.1f %.1f, jumps %s", go.on and "left" or "never began", go.f, node(v), p.x, p.y, p.z, tostring(v:call("get_jumpCount"))); go = nil
        end
    end)
end)
-- when he may do something else: said in the place of the motion's own track, before the game asks
local WHAT = { "Command", "Jump", "Provoke", "Gun", "All" }
re.on_pre_application_entry("UpdateBehavior", function()
    if not go or not go.on then return end
    guarded("free", function()
        local v = getV(); local f, t = layer(v):call("get_Frame"), v:call("get_playerTrack"); go.held = f < FREE
        t:set_field("AttackReserve00", go.held and f >= HEARS); t:set_field("AttackStart00", not go.held)
        for _, k in ipairs(WHAT) do t:set_field(k .. "Reserve", go.held and f >= HEARS); t:set_field(k .. "Start", not go.held) end
    end)
end)
shared.leap = { going = function() return go ~= nil end, held = function() return go ~= nil and go.held ~= false end }      -- for the stab, which would come in between; for the book (airbook.lua)
