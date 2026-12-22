-- V in the air (K, 2026-12-22).
-- 1) Griffon carries him until he lands, lets go of the button or does something else. The game's glide ends after 120 frames: MoveCurve (where the glide has taken him, by its timer) has no more keys, and GlideAction says it is over. So shortly before that the
--    timer goes back by some frames, and with it the place on the curve that the next step is measured from (oldPos): the same steps again, at the same pace, down all the way. V's motion for it (0/1311) ends at 127, and the state after it asks for one that isn't
--    in the game (0/1336). Capcom made him a loop, though (0/1330, begins in the pose where 1311 ends, with the track that keeps Griffon there), and never used it: that one goes on in its place. Griffon has his own (0/1110).
local FROM, BACK = 104.0, 116.0                          -- frames of the timer that are gone through again; the last ones, as he is slower at the start
local TIMER, OLD = 0xA0, 0xB0                            -- GlideAction: timer, oldPos (vec3)
local START, LOOP, OVER, AGAIN = 1311, 1330, 118.0, 148.0        -- its motions in bank 0; the frame from which the loop takes over; the frame of the loop at which it begins anew (150 long)
local MISSING = { [1336] = 1330, [1337] = 1333, [1338] = 1334 }  -- asked for by Glide's Loop, SwingL and SwingR; what there is instead
local function L(fmt, ...) log.info(string.format("[UBW air] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end return ok and e end
local function node(v) local f = v:get_field("<cachedMotionFSM2>k__BackingField"); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local glide = nil                                        -- { at: the first of those frames as it was, f, rounds, y: V's height at the start }
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0200.GlideAction"):get_method("update"), function(args)
    guarded("glide", function()
        local a, v = sdk.to_managed_object(args[2]), getV(); if not a or not v or a:read_qword(0x60) ~= v:get_address() then return end
        local t = a:read_float(TIMER); if not glide or t < glide.t - 20.0 then glide = { rounds = 0, f = 0, y = v:call("get_position").y } end
        glide.t, glide.f = t, glide.f + 1
        if t >= FROM and t < BACK and not glide.at then glide.at = { t, a:read_float(OLD), a:read_float(OLD + 4), a:read_float(OLD + 8) }
        elseif t >= BACK and glide.at then local g = glide.at; a:write_float(TIMER, g[1]); for i = 0, 2 do a:write_float(OLD + 4 * i, g[i + 2]) end; glide.t, glide.rounds = g[1], glide.rounds + 1 end
    end)
end, function(r) return r end)
re.on_pre_application_entry("UpdateMotion", function()
    if not glide then return end
    guarded("loop", function()
        local v = getV(); local n = v and node(v) or ""
        if n:sub(1, 6) ~= "Glide." then
            if v and glide.rounds > 0 then local p = v:call("get_position"); L("CHECK glide over after %d frames, %d rounds, %.1f m down, for %s", glide.f, glide.rounds, glide.y - p.y, n) end
            glide = nil; return
        end
        local l = v:call("get_cachedMotion"):call("getLayer", 0); if l:call("get_MotionBankID") ~= 0 then return end
        local id, f = l:call("get_MotionID"), l:call("get_Frame")
        if id == START and f >= OVER then l:call("changeMotion", 0, LOOP, 0.0, 8.0, 2, 1)
        elseif id == LOOP and f >= AGAIN then l:call("changeMotion", 0, LOOP, 0.0, 2.0, 2, 1)
        elseif MISSING[id] and l:call("get_EndFrame") <= 0.0 then
            if not glide.told then glide.told = true; L("CHECK glide: %s asked for motion %d, which isn't there", n, id) end
            l:call("changeMotion", 0, MISSING[id], 0.0, 8.0, 2, 1)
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
