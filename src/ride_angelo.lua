-- A Proto Angelo under V (K, 2026-12-28): V hangs on his left shoulder as on Nightmare's back. What src/ride.lua needs to know of him: motions, hits, what follows what. How it was found: docs/IDEAS.md, "Proto Angelo, what he has"; how well two motions fit: kit links.py.
-- He is played at the game's own speed: all of his motions run at 1.0 but the turn to the left.
local TURN = { { 0, 0.5 }, { 11, 0.6 }, { 20, 1.0 } }
-- How far a motion has carried him, every 2 frames (kit links.py), and where the blade then comes down before him: ride.lua makes the way as long as it takes
local SLASHWAY = { from = 22, settled = 56.0, claws = 1.7, least = 0.0, most = 2.2, 0.08, 0.12, 0.17, 0.23, 0.28, 0.35, 0.41, 0.48, 0.54, 0.61, 0.68, 0.74, 0.83, 0.94, 1.06, 1.17, 1.31, 1.4, 1.46, 1.5, 1.54 }
local UPWAY = { from = 24, settled = 76.0, claws = 2.0, least = -0.2, most = 1.5, 0.13, 0.19, 0.26, 0.33, 0.42, 0.52, 0.64, 0.77, 0.89, 0.98, 1.05, 1.11, 1.17, 1.22, 1.27, 1.33, 1.4, 1.49, 1.57, 1.67, 1.77, 1.87, 1.98, 2.08, 2.19, 2.28, 2.37, 2.45, 2.52, 2.58, 2.64, 2.67 }
local DOWNWAY = { from = 0, settled = 46.0, claws = 2.0, least = -0.2, most = 1.4, 0.0, 0.23, 0.44, 0.66, 0.9, 1.17, 1.44, 1.69, 1.9, 2.08, 2.24, 2.36, 2.47, 2.57, 2.67, 2.76, 2.85, 2.94, 3.02, 3.09, 3.16, 3.24, 3.3, 3.37, 3.44, 3.51, 3.58, 3.65, 3.73 }
local DASHWAY = { from = 24, settled = 46.0, claws = 2.0, least = -0.2, most = 2.0, table.unpack(DOWNWAY, 13) }
-- A hit of ours: number of the set, damage, points (from 50 on it flattens the small ones, 400 all but the biggest), what it does (-1: they stagger; 5: up; 6: flat on the ground). His own numbers are for the player, 700 to 1600
local function hit(damage, points, blown, more) local x = { DamageValue = damage, DmgReactionValue = points, DamageTypeBlown = blown, DamageTypeLean = 2, GuardDmgValue = 0.0 }; for k, y in pairs(more or {}) do x[k] = y end; return x end
local NEAR, STRIKES, HELD, BEHIND = 6.0, 4.6, 20.0, 135.0      -- metres: up to there forward is the slam at once, else the dash first; from there on he slams out of the dash; frames V Attack is held for the guard; degrees
local LAPS = 240.0                                       -- the longest charge, four laps nearly
local CHAIN = { slash = "rise2", cut = "rise2", rise2 = "sweep", upcut = "sweep", sweep = "overhead", mend = "overhead" }

shared.mounts = shared.mounts or {}
shared.mounts["app.Em0601"] = { name = "app.Em0601", state = "Checkmate.FinishDedicated.Em0601", id = 15, sits = 1.1, ahead = -0.3, away = 9.0, down = 14.0, bow = { 2, 701 }, weak = { 2, 700 }, wall = 1.8,
    -- V's place on him: the joint, his root as seen from it (metres, x y z w): kit hang2.py. `grows`: how much bigger he is while V rides (K). `leads`: in his finish the game puts the demon to V, not V to him as with the Queen and the Behemoth (VTargetConstraintAction.Const): turned round, else he would be pulled after his own rider
    joint = "Chest", hang = { 0.283, -1.401, -0.478, -0.078, 0.249, 0.011, 0.965 }, grows = 1.1, leads = true, acts = {
    idle      = { 0, 0, free = 0.0, loops = true, blend = 14.0 },
    rise      = { 2, 701, free = 20.0, settles = 42.0, next = "idle" },                     -- out of the stun (stun_revive), while V gets a hold
    walk      = { 1, 0, turns = 2.0, free = 0.0, next = "run", goes = true, starts = true },
    run       = { 1, 1, turns = 2.0, free = 0.0, loops = true, goes = true },
    halt      = { 1, 2, free = 0.0, next = "idle" },
    windup    = { 20, 30, from = 88.0, turns = 2.5, free = 0.0, next = "rush", goes = true, fast = true, starts = true, soft = 14.0 },      -- the dash of his slam: he has no run. From where it gets going
    rush      = { 20, 31, turns = 1.8, free = 0.0, loops = true, goes = true, fast = true },
    stop      = { 1, 2, free = 0.0, next = "idle", soft = 18.0 },
    crash     = { 0, 0, free = 0.0, loops = true, blend = 14.0, soft = 14.0 },
    retreat   = { 1, 21, speed = 1.2, turns = 1.5, free = 0.0, loops = true, back = true, soft = 12.0 },
    -- the four of his combo; each goes on from the frame at which his own does
    slash     = { 20, 0, aims = 50.0, strides = SLASHWAY, free = 76.0, settles = 130.0, next = "idle", hits = true, ease = 24.0 },
    rise2     = { 20, 20, aims = 6.0, free = 41.0, settles = 100.0, next = "idle", hits = true },
    sweep     = { 20, 10, aims = 26.0, free = 38.0, settles = 110.0, next = "idle", hits = true },
    overhead  = { 20, 15, aims = 80.0, free = 140.0, settles = 200.0, next = "idle", hits = true },
    launch    = { 20, 5, aims = 74.0, ahead = true, strides = UPWAY, free = 130.0, settles = 190.0, next = "idle", hits = true, ease = 24.0 },
    -- to a side: he turns round, and what is missing or too much we turn (`side`); with nobody there it is a quarter turn (`astray`). Then the slash from its last wind-up on
    turnR     = { 20, 9090, aims = 44.0, side = -180.0, astray = -90.0, free = 1e9, next = "cut", hits = true },
    turnL     = { 20, 9091, speeds = TURN, aims = 46.0, side = 180.0, astray = 90.0, free = 1e9, next = "cut", hits = true },
    cut       = { 20, 0, from = 54.0, aims = 8.0, free = 22.0, settles = 76.0, next = "idle", hits = true },
    -- forward: the slam, near by from its start, out of the dash from where the sword is up
    lunge     = { 20, 30, from = 88.0, aims = 1e9, most = 4.0, steers = true, free = 1e9, next = "home", hits = true, soft = 14.0 },
    home      = { 20, 31, aims = 1e9, most = 3.0, steers = true, free = 1e9, loops = true, hits = true },
    slam      = { 20, 32, from = 24.0, aims = 20.0, strides = DASHWAY, free = 80.0, settles = 104.0, next = "idle", hits = true, ease = 24.0 },
    smite     = { 20, 32, aims = 40.0, strides = DOWNWAY, free = 104.0, settles = 128.0, next = "idle", hits = true, soft = 8.0, ease = 24.0 },
    -- back to front, a bar: the charge with the sword before him, for as long as V Attack is held; the stick back turns him round once (his skid, faster: K wanted it to flow); the sweep ends it. goadS, goadR: into it out of the slash and out of the sweep, as he does it
    goad      = { 20, 40, speed = 1.4, aims = 1e9, most = 3.0, steers = true, free = 1e9, next = "tackle", hits = true },
    goadS     = { 20, 92, aims = 1e9, most = 3.0, steers = true, free = 1e9, next = "tackle", hits = true },
    goadR     = { 20, 46, aims = 1e9, most = 3.0, steers = true, free = 1e9, next = "tackle", hits = true },
    tackle    = { 20, 41, aims = 1e9, most = 2.0, steers = true, free = 1e9, loops = true, hits = true },
    skid      = { 20, 44, speed = 1.8, free = 1e9, next = "idle", hits = true },
    reap      = { 20, 42, aims = 56.0, free = 1e9, next = "mend", hits = true },
    mend      = { 20, 10, from = 36.0, free = 6.0, settles = 74.0, next = "idle", soft = 12.0 },
    -- V Attack held: the guard. Nothing hurts either of them (`safe`), and whoever strikes gets the flick and the slash behind it, with the stick back the spin and the rising slash
    ward      = { 20, 80, free = 1e9, next = "guard", safe = true },
    guard     = { 20, 81, aims = 1e9, most = 1.5, ahead = true, free = 1e9, loops = true, safe = true },
    slide     = { 1, 203, free = 1e9, next = "guard", safe = true },
    lower     = { 20, 83, free = 12.0, next = "idle" },
    parry     = { 20, 82, free = 1e9, next = "riposte", hits = true, safe = true },
    riposte   = { 20, 90, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "cut", hits = true, safe = true },
    whirl     = { 20, 91, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "upcut", hits = true, safe = true },
    upcut     = { 20, 20, free = 41.0, settles = 100.0, next = "idle", hits = true },
    -- the taunt: his command to the Scudos
    salute    = { 0, 11, free = 30.0, next = "command" },
    command   = { 0, 12, free = 0.0, next = "dismiss" },
    dismiss   = { 0, 13, free = 0.0, next = "idle" } },
    behind = "launch", tame = {}, flat = { overhead = "weak", slam = "all", smite = "all", reap = "all", launch = "all", upcut = "all" },
    file = "Collision/CharacterCollider/Enemy/em0601_UBW_Ride.rcol", strikes = {
        slash    = { { 62, 67, 16, hit(300.0, 50.0, -1) } }, cut = { { 62, 67, 16, hit(300.0, 50.0, -1) } },
        rise2    = { { 4, 13, 37, hit(200.0, 50.0, -1) } }, upcut = { { 4, 13, 37, hit(350.0, 200.0, 5) } }, launch = { { 79, 84, 37, hit(300.0, 200.0, 5) } },
        sweep    = { { 29, 33, 26, hit(250.0, 50.0, -1) } }, overhead = { { 89, 94, 31, hit(450.0, 60.0, 6) } },
        slam     = { { 49, 53, 42, hit(500.0, 400.0, 6) } }, smite = { { 49, 53, 42, hit(500.0, 400.0, 6) } },
        tackle   = { { 0, 64, 11, hit(120.0, 50.0, -1, { HitStopTime = 0.0, HitDisableTime = 24.0 }) } }, reap = { { 63, 72, 38, hit(500.0, 400.0, 6) } } },
}
local HIM = shared.mounts["app.Em0601"]
-- which of them a press is: x, by where the stick points
function HIM.pick(h, ride, v, x)
    local act = ride.act; if x == "charge" then ride.turned = nil; return (act == "slash" or act == "cut") and "goadS" or (act == "reap" or act == "mend") and "goadR" or "goad" end
    if x == "counterR" then return "turnR" elseif x == "counterL" then return "turnL" elseif x == "back" then return "launch" end
    local fresh = act == "windup" and ride.f < 12.0      -- the stick pushed for this press: he has hardly set off
    if x == "crouch" or act == "rush" or act == "windup" then
        local _, d = h.target(v); if act == "rush" or act == "windup" and not fresh then return d and d > STRIKES and (act == "rush" and "home" or "lunge") or "slam" end      -- in the dash: on to him, or down with it
        return d and d <= NEAR and "smite" or "lunge"
    end
    return CHAIN[act] or "slash"
end
-- What the table can't say. True: decided for this frame
function HIM.special(h, ride, v, a, l, yaw, rel)
    local act, set = ride.act, h.set; local f = h.plays(l, a[1], a[2]) and l:call("get_Frame") or 0.0; local on, stop = ride.held > 0.0, ride.dry or ride.leave; local back = ride.far >= 0.5 and math.abs(rel) > BEHIND
    if ride.strikes and ride.held >= HELD then
        if act == "slash" and ride.f < a.aims or ride.f >= a.free then ride.strikes, ride.press = false, nil; set("ward", 8.0); return true end
    elseif not on then ride.strikes = false end
    if ride.struck then ride.struck = nil; if act == "ward" or act == "guard" or act == "slide" then ride.whirls = back; set("parry", 3.0); return true end end
    if act == "parry" then if f >= 22.0 then set(ride.whirls and "whirl" or "riposte", 3.0); return true end
    elseif act == "ward" then if f >= 24.0 and (not on or stop) then set("lower", 12.0); return true end
    elseif act == "guard" then if not on or stop then set("lower", 8.0); return true elseif back and not h.wall(yaw + 180.0) then set("slide", 10.0); return true end
    elseif act == "slide" then if f >= 130.0 then set(on and not stop and "guard" or "lower", 12.0); return true end
    elseif act == "lunge" or act == "home" then
        local _, d = h.target(v); if stop or h.wall(yaw) or d and d <= STRIKES and (act == "home" or f >= 96.0) or act == "home" and ride.f >= (d and 150.0 or 40.0) then set("slam", 6.0); return true end
    elseif act == "goad" or act == "goadS" or act == "goadR" then if f >= 55.0 and h.wall(yaw) then set("reap", 8.0); return true end
    elseif act == "tackle" then
        if h.wall(yaw) then set("reap", 6.0); return true
        elseif on and back and not stop and not ride.turned then ride.turned = true; set("skid", 6.0); return true
        elseif (f >= 14.0 and f <= 20.0 or f >= 44.0 and f <= 52.0) and (not on or stop or ride.f >= LAPS) then set("reap", 3.0); return true end      -- where the sweep fits on to it
    elseif act == "skid" then if f >= 118.0 then set("tackle", 10.0); return true end
    elseif ride.taunts and not ride.press and ride.far <= 0.0 and ride.f >= a.free and act ~= "salute" and act ~= "command" and act ~= "dismiss" then ride.taunts = nil; set("salute", 12.0); return true
    elseif not ride.press and (a.back or a.free <= 0.0) then
        if ride.far > 0.0 and math.abs(rel) > (a.back and 110.0 or BEHIND) and not h.wall(yaw + 180.0) then if not a.back then set("retreat", 12.0); return true end; if f < l:call("get_EndFrame") - 1.0 then return true end
        elseif a.back then set("idle", 14.0); return true end
    end
    ride.taunts = nil; return false
end
