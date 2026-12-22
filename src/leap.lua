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

-- With Shadow under his feet she leaps, too, ahead of him along the same track (K). As after any dodge she melts up out of the puddle and leaps (motion 10/2: out of the ground by 8, at its highest at 20); that motion lands at 30, so from
-- its stretched pose on she goes over into the loop of her own fall (1/2010, the same pose) and lands out of that (1/2020). The way is V's motion's, read out of it, a few frames ahead of him; she comes up to it out of the ground.
local TRACK = { [0] = { 0, 0 }, { 0, 0 }, { 0.232, 0.225 }, { 1.238, 1.108 }, { 2.09, 1.899 }, { 2.722, 2.696 }, { 3.161, 3.389 }, { 3.43, 4.067 }, { 3.564, 4.732 }, { 3.6, 5.389 }, { 3.571, 6.041 }, { 3.482, 6.69 }, { 3.327, 7.34 }, { 3.101, 7.994 },
                { 2.774, 8.652 }, { 2.281, 9.306 }, { 1.692, 9.971 }, { 1.037, 10.645 }, { 0.28, 11.323 }, { -0.54, 12.0 } }      -- 1/2150, every 3 frames: up, ahead
-- Her puddle is a thing of the ground and came along as a disc in the air (K): so she goes straight into the leap itself (End), without melting up first (Melt). The motion hides her until 9 and lets her take shape until 25.
local OUT, SHOWN = "AvoidanceSupport.End", 12.0
local ACT = "setAction(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local function out(v) v:call("get_shadow"):call(ACT, sdk.create_managed_string(OUT), 0, 0.0, 0.0, 1, 0, true, true, false, 0) end
local MELTS, FALLS, LANDS = { 10, 2 }, { 1, 2010 }, { 1, 2020 }
local GOESOVER, ROUND = 24.0, 24.0                       -- the frame of the first from which the loop takes over; that of the loop at which it begins anew (26 long)
local LEAD, FIRST, NEVER, LONGEST = 8.0, 3.0, 30.0, 150.0        -- frames ahead of V, and at the start; how long she may take to begin; after that she falls by herself
local BODY, NOSE = 0.8, 1.0                              -- metres: the height at which walls are looked for, and how far before her
local her = nil                                          -- { x, y, z: where V took off, yaw, late, t, at, down }
local function smooth(x) x = math.max(0.0, math.min(1.0, x)); return x * x * (3.0 - 2.0 * x) end
local function along(u)                                  -- V's way: up, ahead
    local i = math.floor(u / 3.0); if i >= #TRACK then i = #TRACK - 1 end; local a, e, k = TRACK[i], TRACK[i + 1], u / 3.0 - i
    return a[1] + (e[1] - a[1]) * k, a[2] + (e[2] - a[2]) * k
end
local function hits(a, e, filter) return sdk.get_managed_singleton(CS):call("castRay(via.vec3, via.vec3, via.physics.FilterInfo)", a, e, known("Filter", filter or "TerrainCheckPlayer")) end
local function is(l, m) return l:call("get_MotionBankID") == m[1] and l:call("get_MotionID") == m[2] end
local function carry(v)                                  -- after the motions, so that her own way in them doesn't count
    local h, s, dt = her, v:call("get_shadow"), math.min((v:call("get_deltaSec") or 0.0) * 60.0, 4.0); local l = s:call("get_cachedMotion"):call("getLayer", 0)
    if not h.t then
        if is(l, MELTS) then h.t = 0.0; L("CHECK Shadow leaps, %.0f frames after him, as %s", h.late, node(s)) else h.late = h.late + dt; if h.late > NEVER then L("CHECK Shadow never leapt: %s", node(s)); her = nil end; return end
    end
    if h.down then if not h.asked and not is(l, LANDS) then her = nil end; return end
    if not is(l, MELTS) and not is(l, FALLS) or h.t > LONGEST then L("CHECK Shadow off the track after %.0f frames, in %s", h.t, node(s)); her = nil; return end
    h.t = h.t + dt; local up, ahead = along(h.t + FIRST + (LEAD - FIRST) * smooth((h.t - 6.0) / 16.0)); up = up * smooth((h.t - 3.0) / 16.0)
    local sx, sz = math.sin(h.yaw), math.cos(h.yaw); local at = h.at or { x = h.x, y = h.y, z = h.z }; local to = { x = h.x + sx * ahead, y = h.y + up, z = h.z + sz * ahead }
    if h.stopped or hits(Vector3f.new(at.x, at.y + BODY, at.z), Vector3f.new(to.x + sx * NOSE, to.y + BODY, to.z + sz * NOSE)) then      -- a wall: down before it
        if not h.stopped then h.stopped = true; L("CHECK Shadow: a wall after %.0f frames", h.t) end; to.x, to.z = at.x, at.z
    end
    if h.t > 20.0 and to.y < at.y then
        local top = at.y + BODY; local function floor(y) local a, e = Vector3f.new(to.x, top, to.z), Vector3f.new(to.x, y, to.z); return hits(a, e) or hits(a, e, "TerrainCheckEnemy") end
        if floor(to.y) then
            local lo, hi = to.y, top; for _ = 1, 7 do local m = (lo + hi) / 2; if floor(m) then lo = m else hi = m end end
            to.y = lo; h.down, h.asked = true, true; L("CHECK Shadow lands after %.0f frames, %.1f m ahead, %.1f m up", h.t, ahead, to.y - h.y)
        end
    end
    if h.t >= SHOWN and not h.shown then
        h.shown = true; local m = s:call("get_cachedMesh"); local a, e = s:call("get_drawSelf"), m and m:call("get_Enabled")
        if not a or m and not e then L("CHECK Shadow not drawn (%s, %s), in %s", tostring(a), tostring(e), node(s)); if not a then s:call("set_drawSelf", true) end; if m and not e then m:call("set_Enabled", true) end end
    end
    h.at = to; s:call("set_speedY", 0.0); s:call("set_rotation", Quaternion.new(math.cos(h.yaw / 2), 0.0, math.sin(h.yaw / 2), 0.0)); s:call("set_position", Vector3f.new(to.x, to.y, to.z))
end
local function pose(v)                                   -- before the motions
    local h = her; if not h.t then return end; local s = v:call("get_shadow"); local l = s:call("get_cachedMotion"):call("getLayer", 0); local f = l:call("get_Frame")
    if h.asked then h.asked = nil; l:call("changeMotion", LANDS[1], LANDS[2], 0.0, 4.0, 2, 1)
    elseif h.down then return
    elseif is(l, MELTS) and f >= GOESOVER and node(s):sub(-4) == ".End" then l:call("changeMotion", FALLS[1], FALLS[2], 0.0, 6.0, 2, 1)
    elseif is(l, FALLS) and f >= ROUND then l:call("changeMotion", FALLS[1], FALLS[2], 0.0, 2.0, 2, 1) end
end
local function listen(v)                                 -- her attacks: remembered on the way, begun when she lands, as after the stab
    local h = her; if not h.t or h.t < 12.0 then return end; local t = v:call("get_shadow"):call("get_cachedServantController"):call("getServantTrack", 0); if not t then return end
    for _, k in ipairs({ "NormalAttack", "ComboAttack", "CommandAttack" }) do t:set_field(k .. "Reserve", not h.down); t:set_field(k .. "Start", h.down == true) end
end
for _, x in ipairs({ { re.on_application_entry, "UpdateMotion", "carry", carry }, { re.on_pre_application_entry, "UpdateMotion", "pose", pose }, { re.on_pre_application_entry, "UpdateBehavior", "listen", listen } }) do
    x[1](x[2], function() if not her then return end; local ok, v = pcall(getV); if not ok or not v then her = nil; return end; local before = failed[x[3]]; guarded(x[3], x[4], v); if failed[x[3]] and not before then her = nil end end)
end

local function leap(v, yaw, why)
    go = { yaw = yaw, f = 0 }; way = nil; turn(v, yaw)
    v:call(FULL, sdk.create_managed_string(JUMP), 0, 0.0, 4.0, 2, 0, true, true, false, 0)
    local p = v:call("get_position"); her = shared.edge.leaves() and { x = p.x, y = p.y, z = p.z, yaw = yaw, late = 0.0 } or nil
    if her then guarded("out", out, v) end
    L("CHECK off: %s, frame %.0f of the dash, at %.1f %.1f %.1f, %.0f degrees", why, shared.edge.playing().at, p.x, p.y, p.z, math.deg(yaw))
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
