-- The camera on the ridden Behemoth (K, 2026-12-22): from further up, so that one sees over its back what is before it. The game's own (app.PlayerCameraController; SpecialBehindCameraKind.Behind) stands 7 m behind V, 2 m up and level, and its hip is as high as he sits.
-- Which way it looks stays the game's: behind the beast by itself, the right stick or mouse, the lock-on; only slower (its damping: the part of the way per frame, 0.05 as the game has it). Where it stands is ours: updateDefaultCamera takes its place (finalPos) and what it looks at
-- (currentPOG) and hands them on, shakes come after that; both are ours for that one call.
local tune = state.ride_camera or {}; state.ride_camera = tune
local FIRST = { away = 8.0, up = 1.5, tilt = 20.0, swing = 2.0 }                 -- metres from the point it looks at; that point over V; degrees down; percent of the way per frame
for k, x in pairs(FIRST) do if tune[k] == nil then tune[k] = x end end
local SEAT, AHEAD, HEAD, NEAR = 0.9, 1.0, 1.6, 0.4                              -- V from the beast's root: up, ahead; from where the rays go; metres it keeps from a wall
local POS, POG = 0x790, 0x6C0                                                    -- PlayerCameraController.finalPos, currentPOG (via.vec3)
local MINE = { InitialDamping = true, AccelerationDamping = true, MaxDamping = true, FinishLengthRate = true }     -- of its NormalBehindCameraParameter; the last: from which part of its distance on it gives up in a narrow place
local cam, saved = nil, nil                                                      -- cam: { w: how much of it is ours, x y z: V without his shaking, away }; saved: the game's numbers
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; log.info("[UBW ride camera] " .. what .. " error: " .. tostring(e)) end; return ok and e end
local function read(c, o) return { c:read_float(o), c:read_float(o + 4), c:read_float(o + 8) } end
local function write(c, o, p) for i = 0, 2 do c:write_float(o + 4 * i, p[i + 1]) end end
local function to(a, c, k) return a + (c - a) * k end
local function numbers(c)                                                        -- the game's own: ours while V rides, then as they were
    local on = shared.ridden and not shared.ridden.ending
    if on then
        if not saved then local p = c:get_field("SettingData"):get_field("NormalBehindCameraParameter"); saved = { p:add_ref(), {} }; for k in pairs(MINE) do saved[2][k] = p:get_field(k) end end
        for k in pairs(MINE) do saved[1]:set_field(k, k == "FinishLengthRate" and 0.0 or k == "AccelerationDamping" and saved[2][k] or tune.swing / 100.0) end
    elseif saved then for k, x in pairs(saved[2]) do saved[1]:set_field(k, x) end; saved = nil end
end
local function free(a, c)                                                        -- how much of the way from a to c has no wall
    if not shared.hits(a[1], a[2], a[3], c[1], c[2], c[3]) then return 1.0 end
    local lo, hi = 0.0, 1.0; for _ = 1, 6 do local m = (lo + hi) / 2.0; if shared.hits(a[1], a[2], a[3], to(a[1], c[1], m), to(a[2], c[2], m), to(a[3], c[3], m)) then hi = m else lo = m end end; return lo
end
local function place(c, pos, pog)                                                -- from the game's place and point to ours
    local dt = math.min((c:call("get_deltaSec") or 0.0) * 60.0, 4.0); local r = shared.ridden; local on = r ~= nil and not r.ending
    if on then
        local p = r.e:call("get_position"); local q = r.e:call("get_rotation"); local yaw = math.atan(2.0 * (q.x * q.z + q.w * q.y), 1.0 - 2.0 * (q.x * q.x + q.y * q.y))
        if not cam then cam = { w = 0.0, away = tune.away, tilt = tune.tilt, floor = p.y, y = p.y } end
        if not r.air then cam.floor = p.y end; cam.y = to(cam.y, r.air and (cam.floor + p.y) / 2.0 or p.y, 1.0 - 0.85 ^ dt)     -- in the pounce only half of the height
        cam.x, cam.z = p.x + AHEAD * math.sin(yaw), p.z + AHEAD * math.cos(yaw); cam.wide = r.act == "rampage" and 1.25 or 1.0
    end
    cam.w = math.max(0.0, math.min(1.0, cam.w + (on and dt or -dt) / 40.0)); if cam.w <= 0.0 and not on then cam = nil; return end
    local dx, dz = pog[1] - pos[1], pog[3] - pos[3]; local n = math.sqrt(dx * dx + dz * dz); if n < 0.05 then return end; dx, dz = dx / n, dz / n
    local low, top = { cam.x, cam.y + HEAD, cam.z }, { cam.x, cam.y + SEAT + tune.up, cam.z }; if top[2] > low[2] then local k = free(low, top); if k < 1.0 then top[2] = low[2] + (top[2] - low[2]) * k - 0.1 end end
    local far, open, tilt = tune.away * cam.wide + NEAR, 0.0, tune.tilt                                                    -- a wall behind: closer, as steep; a low roof: flatter
    for _, k in ipairs({ 1.0, 0.5, 0.0 }) do
        local t = math.rad(tune.tilt * k); local s, u = math.cos(t), math.sin(t); local x = far * free(top, { top[1] - dx * s * far, top[2] + u * far, top[3] - dz * s * far })
        if x > open * 1.5 then open, tilt = x, tune.tilt * k end; if open > far * 0.6 then break end
    end
    open = math.max(1.0, open - NEAR); cam.away = to(cam.away, open, 1.0 - (open < cam.away and 0.6 or 0.94) ^ dt); cam.tilt = to(cam.tilt, tilt, 1.0 - 0.85 ^ dt)     -- at once closer, slowly back
    local t = math.rad(cam.tilt); local s, u = math.cos(t), math.sin(t)
    local w = cam.w * cam.w * (3.0 - 2.0 * cam.w); local mine = { top[1] - dx * s * cam.away, top[2] + u * cam.away, top[3] - dz * s * cam.away }; local a, b = {}, {}
    for i = 1, 3 do a[i], b[i] = to(pos[i], mine[i], w), to(pog[i], top[i], w) end; return a, b
end
sdk.hook(sdk.find_type_definition("app.PlayerCameraController"):get_method("updateDefaultCamera"), function(args)
    local st = thread.get_hook_storage(); st.c = nil; if not shared.ridden and not cam and not saved then return end
    guarded("place", function()
        local c = sdk.to_managed_object(args[2]); numbers(c); if not shared.ridden and not cam then return end
        local pos, pog = read(c, POS), read(c, POG); local a, b = place(c, pos, pog); if not a then return end
        write(c, POS, a); write(c, POG, b); st.c, st.pos, st.pog = c, pos, pog
    end)
end, function(r)
    local st = thread.get_hook_storage(); if st.c then guarded("back", function() write(st.c, POS, st.pos); write(st.c, POG, st.pog) end); st.c = nil end; return r
end)
re.on_script_reset(function() if saved then pcall(function() for k, x in pairs(saved[2]) do saved[1]:set_field(k, x) end end); saved = nil end end)

shared.rideCamera = function()                                                   -- for K to pick; his choice becomes the default, and they go
    local function slider(k, label, lo, hi, form) local c, x = imgui.slider_float(label, tune[k], lo, hi, form); if c then tune[k] = x; save() end end
    imgui.text("Camera while riding"); slider("away", "Distance", 4.0, 16.0, "%.1f m"); slider("up", "Height of the point it looks at, over V", 0.0, 6.0, "%.1f m"); slider("tilt", "Looks down", 0.0, 50.0, "%.0f degrees")
    slider("swing", "Swings behind the Behemoth (the game: 5)", 0.2, 5.0, "%.1f")
    if imgui.button("As it came") then for k, x in pairs(FIRST) do tune[k] = x end; save() end
end
