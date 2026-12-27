-- V in the air (K, 2026-12-22).
-- 1) Griffon carries him until he lands, lets go of the button or does something else. The game's glide ends after 120 frames: MoveCurve (where the glide has taken him, by its timer) has no more keys, and GlideAction says it is over. So shortly before that the
--    timer goes back by some frames, and with it the place on the curve that the next step is measured from (oldPos): the same steps again, at the same pace, down all the way. V's motion for it (0/1311) ends at 127, and the state after it asks for one that isn't
--    in the game (0/1336). Capcom made him a loop (0/1330) and never used it, but there his hand is open and he hangs differently: K wants him as he is, all the way. So his motion doesn't get to its end: from 112 on, where his legs have
--    swung back the farthest, it goes a few frames to and fro, slower and slower, down to the pace of that loop. His fist and the IK of his hand are in it. Griffon has a loop of his own (0/1110).
--    But V hangs on Griffon's joint Null_Offset: 2.75 m under him in his start (0/1100), at his root in that loop, which the game never gets to; so V sat on top of him (K's run of v0.26.0). The joint is kept where it was in the start.
--    His hand: he holds on to Griffon's right foot with his left, and in the game nothing sees to it (the glide's IK has a weight of 0, so it is never set up). It only fits because their two start motions were made together, and not even then when he steers: Griffon's body and legs roll by up to
--    15 degrees, the joint V hangs on doesn't. So the place he hangs at follows the foot (hold): at the end of each frame his hand is measured against it, and the next frame he is moved by what was missing.
--    The sink: the game's 1.46 m in the first two seconds, from then on twice as much every two seconds (K): what its curve lacks for that is added to that old place each frame.
local FROM, BACK = 104.0, 116.0                          -- frames of the timer that are gone through again; the last ones, as he is slower at the start
local TIMER, OLD = 0xA0, 0xB0                            -- GlideAction: timer, oldPos (vec3)
local START, MIDDLE, SWAY = 1311, 112.0, 8.0             -- its motion in bank 0; the frame around which it goes to and fro, and how far
local PACE, CALMS = 2.0 * math.pi / 150.0, 25.0          -- once in 150 frames, as Capcom's loop; the frames in which it slows down to that
local MISSING = { [1336] = true, [1337] = true, [1338] = true }        -- asked for by Glide's Loop, SwingL and SwingR, and not there: the same instead
local STARTS = 1100                                      -- Griffon's start, in bank 0; there the joint is at -0.04 -2.75 -0.43
local FOOT, HAND, GRIP = "R_Toe", "L_Hand", { 0.04, -0.02, -0.05 }      -- his hand off the foot as the two start motions have it, frames 18 to 126: side, up, ahead, as Griffon sees it
local SETTLED, GAIN, FAR = 15.0, 0.5, 0.8                -- from this frame of his start on (V is brought to him within 10); how much of what is missing is made up for in one frame; farther off than this his hand is busy with something else (metres)
local PERIOD, SPEED, FASTEST = 120.0, 1.4583 * math.log(2) / 60.0, 0.2      -- frames in which the sink doubles; metres per frame at 120, such that 120 to 240 make twice 1.46 m; as fast as he falls
local function L(fmt, ...) log.info(string.format("[UBW air] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end return ok and e end
local function node(v) local f = v:get_field("<cachedMotionFSM2>k__BackingField"); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local glide = nil                                        -- { at: the first of those frames as it was, f, rounds, hang: where the joint is, by: what V is moved by to keep his hand on the foot }
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0200.GlideAction"):get_method("update"), function(args)
    guarded("glide", function()
        local a, v = sdk.to_managed_object(args[2]), getV(); if not a or not v or a:read_qword(0x60) ~= v:get_address() then return end
        local t = a:read_float(TIMER); if not glide or t < glide.t - 20.0 then glide = { rounds = 0, f = 0, own = 0.0 } end
        glide.t, glide.f = t, glide.f + 1; local dt = math.min((v:call("get_deltaSec") or 0.0) * 60.0, 4.0)
        if glide.last and dt > 0.0 then glide.own = (glide.last - a:read_float(OLD + 4)) / dt; if glide.at then glide.first = glide.first or glide.own end end      -- what the curve does by itself
        if t >= FROM and t < BACK and not glide.at then glide.at = { t, a:read_float(OLD), a:read_float(OLD + 4), a:read_float(OLD + 8) }
        elseif t >= BACK and glide.at then local g = glide.at; a:write_float(TIMER, g[1]); for i = 0, 2 do a:write_float(OLD + 4 * i, g[i + 2]) end; glide.t, glide.rounds, glide.own = g[1], glide.rounds + 1, glide.first or glide.own end
        glide.long = (glide.long or t) + dt; glide.last = a:read_float(OLD + 4)      -- goes on where the timer goes back
        local more = math.min(FASTEST, SPEED * 2.0 ^ ((glide.long - PERIOD) / PERIOD)) - glide.own; if more > 0.0 and glide.f > 2 then a:write_float(OLD + 4, glide.last + dt * more) end
    end)
end, function(r) return r end)
local function hang()                                    -- after the motions, before V is put to it
    local v = getV(); local g = v and node(v):sub(1, 6) == "Glide." and v:call("get_griffon"); if not g then return end
    glide.joint = glide.joint or g:call("get_GameObject"):call("get_Transform"):call("getJointByName", "Null_Offset"); if not glide.joint then error("no Null_Offset") end
    local l = g:call("get_cachedMotion"):call("getLayer", 0); local b, id, at = l:call("get_MotionBankID"), l:call("get_MotionID"), glide.hang
    if b == 0 and id == STARTS then
        local f = l:call("get_Frame"); if f <= SETTLED then return end
        local p = glide.joint:call("get_LocalPosition"); at = { p.x, p.y, p.z }; if f > 30.0 then glide.hang = at end
    end
    if not at then return end                            -- still in his way up to V (0/1020), before his start
    glide.by = glide.by or { 0.0, 0.0, 0.0 }; glide.joint:call("set_LocalPosition", Vector3f.new(at[1] + glide.by[1], at[2] + glide.by[2], at[3] + glide.by[3]))
end
local function hold()                                    -- at the end of the frame, with Griffon's roll in it
    if not glide.by or glide.held == glide.f then return end; glide.held = glide.f      -- once for each frame of the glide, not in a pause
    local v = getV(); local g = v and node(v):sub(1, 6) == "Glide." and v:call("get_griffon"); if not g then return end
    local t = g:call("get_GameObject"):call("get_Transform")
    glide.foot = glide.foot or t:call("getJointByName", FOOT); glide.hand = glide.hand or v:call("get_GameObject"):call("get_Transform"):call("getJointByName", HAND); if not glide.foot or not glide.hand then error("no foot or no hand") end
    local f, h, miss, off = glide.foot:call("get_Position"), glide.hand:call("get_Position"), {}, 0.0
    for i, axis in ipairs({ "get_AxisX", "get_AxisY", "get_AxisZ" }) do local a = t:call(axis); miss[i] = (f.x - h.x) * a.x + (f.y - h.y) * a.y + (f.z - h.z) * a.z + GRIP[i]; off = off + miss[i] ^ 2 end
    off = math.sqrt(off); if off > FAR then glide.busy = (glide.busy or 0) + 1; return end
    local by = glide.by; for i = 1, 3 do by[i] = math.max(-FAR, math.min(FAR, by[i] + GAIN * miss[i])) end
    glide.moved = math.max(glide.moved or 0.0, math.sqrt(by[1] ^ 2 + by[2] ^ 2 + by[3] ^ 2)); glide.n = (glide.n or 0) + 1; glide.last5 = glide.last5 or {}; table.insert(glide.last5, off); if #glide.last5 > 5 then local o = table.remove(glide.last5, 1); if glide.n > 20 and o > (glide.off or 0.0) then glide.off, glide.when = o, glide.f - 5 end end      -- CHECK: without the last five frames, in which he lets go
    local _, roll = pcall(function() return math.abs(math.deg(g:get_field("<cachedBankJointOw>k__BackingField"):get_field("overwriteAngle").z)) end); if type(roll) == "number" then glide.roll = math.max(glide.roll or 0.0, roll) end      -- CHECK
end
re.on_application_entry("LateUpdateBehavior", function() if glide then guarded("hold", hold) end end)
re.on_application_entry("UpdateMotion", function() if glide then guarded("hang", hang) end end)
re.on_pre_application_entry("UpdateMotion", function()
    if not glide then return end
    guarded("loop", function()
        local v = getV(); local n = v and node(v) or ""
        if n:sub(1, 6) ~= "Glide." then
            if v and glide.moved then L("CHECK glide, %d frames: V moved by up to %.2f m to keep his hand on the foot, at most %.2f m off (frame %d); Griffon rolled up to %.0f degrees; busy hand: %d frames", glide.f, glide.moved, glide.off or 0.0, glide.when or 0, glide.roll or 0.0, glide.busy or 0) end
            glide = nil; return
        end
        local l = v:call("get_cachedMotion"):call("getLayer", 0); if l:call("get_MotionBankID") ~= 0 then return end
        local id, f = l:call("get_MotionID"), l:call("get_Frame")
        if id == START and (glide.sway or f >= MIDDLE) then
            local dt = math.min((v:call("get_deltaSec") or 0.0) * 60.0, 4.0); local w = glide.sway or { at = 0.0, n = 0.0 }; glide.sway = w
            l:call("set_Frame", MIDDLE + SWAY * math.sin(w.at)); w.n = w.n + dt; w.at = w.at + dt * (PACE + (1.0 / SWAY - PACE) * math.exp(-w.n / CALMS))
        elseif MISSING[id] and l:call("get_EndFrame") <= 0.0 then
            if not glide.told then glide.told = true; L("CHECK glide: %s asked for motion %d, which isn't there", n, id) end
            l:call("changeMotion", 0, START, MIDDLE, 8.0, 2, 1)
        end
    end)
end)

-- 2) A wall kick leaves him his double jump: Griffon hasn't lifted him yet (K). The game counts it as a jump twice over: Player.wallJump adds one, and checkJumpCancel makes sure that it is two. The count of wall kicks stays: one until he lands, none after the double jump.
local kick = nil                                         -- the count before it
sdk.hook(sdk.find_type_definition("app.Player"):get_method("wallJump"), function(args)
    guarded("kick", function() local v = getV(); if v and sdk.to_int64(args[2]) == v:get_address() then kick = v:call("get_jumpCount") end end)
end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.Player"):get_method("checkJumpCancel"), function() end, function(r)
    if kick then guarded("count", function() local v = getV(); L("CHECK wall kick: jumps %d, would be %d", kick, v:call("get_jumpCount")); v:call("set_jumpCount", kick) end); kick = nil end
    return r
end)
