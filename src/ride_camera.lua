-- The camera on the ridden Behemoth (K, 2026-12-22): from further up, so that one sees over its back what is before it. The game's own (app.PlayerCameraController; SpecialBehindCameraKind.Behind) stands 7 m behind V, 2 m up and level, and its hip is as high as he sits.
-- Which way it looks stays the game's: behind the beast by itself, the right stick or mouse, the lock-on; only slower (its damping: the part of the way per frame, 0.05 as the game has it). Where it stands is ours: updateDefaultCamera takes its place (finalPos) and what it looks at
-- (currentPOG) and hands them on, shakes come after that; both are ours for that one call.
local tune = { away = 14.0, up = 1.4, tilt = 14.0, swing = 2.5 }                -- K's pick (2026-12-22): metres from the point it looks at; that point over V; degrees down; percent of the way per frame
state.ride_camera = nil
local SEAT, AHEAD, HEAD, NEAR = 0.9, 1.0, 1.6, 0.4                              -- V from the beast's root: up, ahead; from where the rays go; metres it keeps from a wall
local POS, POG = 0x790, 0x6C0                                                    -- PlayerCameraController.finalPos, currentPOG (via.vec3)
local MINE = { InitialDamping = true, AccelerationDamping = true, MaxDamping = true, FinishLengthRate = true }     -- of its NormalBehindCameraParameter; the last: from which part of its distance on it gives up in a narrow place
local asked = false
local cam, saved = nil, nil                                                      -- cam: { w: how much of it is ours, x y z: V without his shaking, away }; saved: the game's numbers
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; log.info("[UBW ride camera] " .. what .. " error: " .. tostring(e)) end; return ok and e end
local function read(c, o) return { c:read_float(o), c:read_float(o + 4), c:read_float(o + 8) } end
local function write(c, o, p) for i = 0, 2 do c:write_float(o + 4 * i, p[i + 1]) end end
local function to(a, c, k) return a + (c - a) * k end
local function numbers(c)                                                        -- the game's own: ours while V rides, then as they were
    local on = shared.ridden and not shared.ridden.ending
    local ask = on and shared.ridden.k.state ~= nil and not shared.ridden.k.free or false; if ask ~= asked then asked = ask; if ask then c:call("RequestSpecialBehindCamera", 1) else c:call("finishSpecialBehindCamera", false) end end      -- the Behemoth's state asks for it itself
    if on and not shared.ridden.k.free then
        if not saved then local p = c:get_field("SettingData"):get_field("NormalBehindCameraParameter"); saved = { p:add_ref(), {} }; for k in pairs(MINE) do saved[2][k] = p:get_field(k) end end
        for k in pairs(MINE) do saved[1]:set_field(k, k == "FinishLengthRate" and 0.0 or k == "AccelerationDamping" and saved[2][k] or tune.swing / 100.0) end
    elseif saved then for k, x in pairs(saved[2]) do saved[1]:set_field(k, x) end; saved = nil end
end
local function free(a, c)                                                        -- how much of the way from a to c has no wall
    if not shared.hits(a[1], a[2], a[3], c[1], c[2], c[3]) then return 1.0 end
    local lo, hi = 0.0, 1.0; for _ = 1, 6 do local m = (lo + hi) / 2.0; if shared.hits(a[1], a[2], a[3], to(a[1], c[1], m), to(a[2], c[2], m), to(a[3], c[3], m)) then hi = m else lo = m end end; return lo
end
local tall = nil                                         -- { w, by, up }: the game's own free camera, only further off and higher, for one V is in; and by how much
local function further(c, pos, pog)
    local dt = math.min((c:call("get_deltaSec") or 0.0) * 60.0, 4.0); local r = shared.ridden; local on = r ~= nil and not r.ending and r.k.free ~= nil; if on and not tall then tall = { w = 0.0, by = r.k.free, up = r.k.lift } end; if not tall then return end
    tall.w = math.max(0.0, math.min(1.0, tall.w + (on and dt or -dt) / 40.0)); if tall.w <= 0.0 and not on then tall = nil; return end
    local w = tall.w * tall.w * (3.0 - 2.0 * tall.w); local top = { pog[1], pog[2] + tall.up * w, pog[3] }; local k = 1.0 + (tall.by - 1.0) * w; local at = {}; for i = 1, 3 do at[i] = top[i] + (pos[i] - pog[i]) * k end
    local n = math.sqrt((at[1] - top[1]) ^ 2 + (at[2] - top[2]) ^ 2 + (at[3] - top[3]) ^ 2); if n > NEAR then local go = free(top, at); if go < 1.0 then go = math.max(0.0, go - NEAR / n); for i = 1, 3 do at[i] = to(top[i], at[i], go) end end end
    return at, top
end
local function place(c, pos, pog)                                                -- from the game's place and point to ours
    local dt = math.min((c:call("get_deltaSec") or 0.0) * 60.0, 4.0); local r = shared.ridden; local on = r ~= nil and not r.ending
    if on then
        local p = r.e:call("get_position"); local q = r.e:call("get_rotation"); local yaw = math.atan(2.0 * (q.x * q.z + q.w * q.y), 1.0 - 2.0 * (q.x * q.x + q.y * q.y))
        if not cam then cam = { w = 0.0, away = tune.away, tilt = tune.tilt, floor = p.y, y = p.y } end
        if not r.air then cam.floor = p.y end; cam.y = to(cam.y, r.air and (cam.floor + p.y) / 2.0 or p.y, 1.0 - 0.85 ^ dt)     -- in the pounce only half of the height
        cam.x, cam.z = p.x + (r.k.ahead or AHEAD) * math.sin(yaw), p.z + (r.k.ahead or AHEAD) * math.cos(yaw); cam.sits = r.k.sits or SEAT; cam.far, cam.down = r.k.away or tune.away, r.k.down or tune.tilt; cam.wide = r.act == "rampage" and 1.25 or 1.0
    end
    cam.w = math.max(0.0, math.min(1.0, cam.w + (on and dt or -dt) / 40.0)); if cam.w <= 0.0 and not on then cam = nil; return end
    local dx, dz = pog[1] - pos[1], pog[3] - pos[3]; local n = math.sqrt(dx * dx + dz * dz); if n < 0.05 then return end; dx, dz = dx / n, dz / n
    local low, top = { cam.x, cam.y + HEAD, cam.z }, { cam.x, cam.y + cam.sits + tune.up, cam.z }; if top[2] > low[2] then local k = free(low, top); if k < 1.0 then top[2] = low[2] + (top[2] - low[2]) * k - 0.1 end end
    local far, open, tilt = cam.far * cam.wide + NEAR, 0.0, cam.down                                                    -- a wall behind: closer, as steep; a low roof: flatter
    for _, k in ipairs({ 1.0, 0.5, 0.0 }) do
        local t = math.rad(cam.down * k); local s, u = math.cos(t), math.sin(t); local x = far * free(top, { top[1] - dx * s * far, top[2] + u * far, top[3] - dz * s * far })
        if x > open * 1.5 then open, tilt = x, cam.down * k end; if open > far * 0.6 then break end
    end
    open = math.max(1.0, open - NEAR); cam.away = to(cam.away, open, 1.0 - (open < cam.away and 0.6 or 0.94) ^ dt); cam.tilt = to(cam.tilt, tilt, 1.0 - 0.85 ^ dt)     -- at once closer, slowly back
    local t = math.rad(cam.tilt); local s, u = math.cos(t), math.sin(t)
    local w = cam.w * cam.w * (3.0 - 2.0 * cam.w); local mine = { top[1] - dx * s * cam.away, top[2] + u * cam.away, top[3] - dz * s * cam.away }; local a, b = {}, {}
    for i = 1, 3 do a[i], b[i] = to(pos[i], mine[i], w), to(pog[i], top[i], w) end; return a, b
end
sdk.hook(sdk.find_type_definition("app.PlayerCameraController"):get_method("updateDefaultCamera"), function(args)
    local st = thread.get_hook_storage(); st.c = nil; if not shared.ridden and not cam and not saved and not asked and not tall then return end
    guarded("place", function()
        local c = sdk.to_managed_object(args[2]); numbers(c); if not shared.ridden and not cam and not tall then return end
        local pos, pog = read(c, POS), read(c, POG); local a, b; if tall or shared.ridden and shared.ridden.k.free then a, b = further(c, pos, pog) else a, b = place(c, pos, pog) end; if not a then return end
        write(c, POS, a); write(c, POG, b); st.c, st.pos, st.pog = c, pos, pog
    end)
end, function(r)
    local st = thread.get_hook_storage(); if st.c then guarded("back", function() write(st.c, POS, st.pos); write(st.c, POG, st.pog) end); st.c = nil end; return r
end)
-- V into a demon and out again: what the camera takes for his place (fx.look in ride.lua)
local PLACE = 0x720                                                              -- PlayerCameraController.playerPosition (via.vec3)
sdk.hook(sdk.find_type_definition("app.PlayerCameraController"):get_method("updatePlayerPosition"), function(args)
    local st = thread.get_hook_storage(); st.at = shared.sight and args[2] or nil
end, function(r)
    local st = thread.get_hook_storage(); local s = shared.sight; if not st.at or not s then return r end
    guarded("sight", function()
        local c = sdk.to_managed_object(st.at); local p = read(c, PLACE); if not s.x then s.x, s.z, s.vx, s.vz = p[1], p[3], 0.0, 0.0 end; local w = s.w or 1.0
        c:write_float(PLACE, to(p[1], s.x, w)); c:write_float(PLACE + 8, to(p[3], s.z, w))
    end)
    st.at = nil; return r
end)
-- CHECK, until K sees no jump any more: where the picture itself still leaps
local eye, lines, bodies = nil, 0, nil
re.on_application_entry("LateUpdateBehavior", function()
    if not shared.sight then eye, lines, bodies = nil, 0, nil; return end
    guarded("leaps", function()
        local x, now = shared.sight.pair, nil; if x and x.root and x.base then now = {}; for i, j in ipairs({ x.root, x.base }) do local q = j:call("get_Position"); now[i] = { q.x, q.z } end end
        if now and bodies and lines < 14 then for i, n in ipairs({ "V", "the demon" }) do local d = math.sqrt((now[i][1] - bodies[i][1]) ^ 2 + (now[i][2] - bodies[i][2]) ^ 2); if d > 0.12 then lines = lines + 1; log.info(string.format("[UBW ride camera] CHECK %s: %s goes %.2f m in a frame", tostring(shared.sight.stage), n, d)) end end end; bodies = now
        local cam = sdk.get_primary_camera(); local p, f = cam:call("get_GameObject"):call("get_Transform"):call("get_Position"), cam:call("get_FOV"); local was = eye; eye = { p.x, p.y, p.z, f }; if not was then return end
        local d = math.sqrt((p.x - was[1]) ^ 2 + (p.y - was[2]) ^ 2 + (p.z - was[3]) ^ 2); if (d > 0.15 or math.abs(f - was[4]) > 1.5) and lines < 14 then lines = lines + 1; log.info(string.format("[UBW ride camera] CHECK %s: the camera goes %.2f m in a frame, view %.1f > %.1f", tostring(shared.sight.stage), d, was[4], f)) end
    end)
end)
re.on_script_reset(function() if saved then pcall(function() for k, x in pairs(saved[2]) do saved[1]:set_field(k, x) end end); saved = nil end end)
