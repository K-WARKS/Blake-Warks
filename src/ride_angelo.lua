-- A Proto Angelo with V in him (K, 2026-12-28): V takes him in his arms as he does Vergil, runs the cane through them both, dissolves into him, and it is he who fights from then on. On his shoulder, the first design, V was thrown about like a ragdoll. What src/ride.lua needs to know of him: motions, hits, what follows what.
-- How it was found: docs/IDEAS.md, "Proto Angelo, second design"; how well two motions fit: kit links.py. The attacks are still those of the first version but for the second of the combo; K goes through them next.
-- He is as fast as the game makes him under a fifth of his health (its "desperate mode", 1.3; K: weakened by definition, it would be dumb for him to be slow), and has its glow. The frames below are those of his motions; what V takes him over with, and his salute, go at their own speed (`calm`).
local TURN = { { 0, 0.5 }, { 11, 0.6 }, { 20, 1.0 } }
-- How far a motion has carried him, every 2 frames (kit links.py), and where the blade then comes down before him: ride.lua makes the way as long as it takes
local SLASHWAY = { from = 22, settled = 56.0, claws = 1.7, least = 0.0, most = 2.2, 0.08, 0.12, 0.17, 0.23, 0.28, 0.35, 0.41, 0.48, 0.54, 0.61, 0.68, 0.74, 0.83, 0.94, 1.06, 1.17, 1.31, 1.4, 1.46, 1.5, 1.54 }
local UPWAY = { from = 24, settled = 76.0, claws = 2.0, least = -0.2, most = 1.5, 0.13, 0.19, 0.26, 0.33, 0.42, 0.52, 0.64, 0.77, 0.89, 0.98, 1.05, 1.11, 1.17, 1.22, 1.27, 1.33, 1.4, 1.49, 1.57, 1.67, 1.77, 1.87, 1.98, 2.08, 2.19, 2.28, 2.37, 2.45, 2.52, 2.58, 2.64, 2.67 }
local DOWNWAY = { from = 0, settled = 46.0, claws = 2.0, least = -0.2, most = 1.4, 0.0, 0.23, 0.44, 0.66, 0.9, 1.17, 1.44, 1.69, 1.9, 2.08, 2.24, 2.36, 2.47, 2.57, 2.67, 2.76, 2.85, 2.94, 3.02, 3.09, 3.16, 3.24, 3.3, 3.37, 3.44, 3.51, 3.58, 3.65, 3.73 }
local DASHWAY = { from = 24, settled = 46.0, claws = 2.0, least = -0.2, most = 2.0, table.unpack(DOWNWAY, 13) }
-- A hit of ours: number of the set, damage, points (from 50 on it flattens the small ones, 400 all but the biggest), what it does (-1: they stagger; 5: up; 6: flat on the ground). His own numbers are for the player, 700 to 1600
local function hit(damage, points, blown, more) local x = { DamageValue = damage, DmgReactionValue = points, DamageTypeBlown = blown, DamageTypeLean = 2, GuardDmgValue = 0.0 }; for k, y in pairs(more or {}) do x[k] = y end; return x end
local HIGH = { BlownTransType = 1 }                      -- how high the launchers throw: his own is S, 2.4 m, and down again after 58 frames; the sweep comes 72 after it (K: he lands before it). M: 3.8 m, and a metre up at that moment; L would be 8.4
local NEAR, STRIKES, BEHIND = 6.0, 4.6, 135.0           -- metres: up to there forward is the slam at once, else the dash first; from there on he slams out of the dash; degrees
local SCUDO, MOVES = "Animation/Enemy/em0601/em0601_UBW_Scudo.motbank", 194      -- the Scudo Angelo's motions fit him, joint by joint (K: "it looks sick"); a bank of ours names the game's own lists: 193 its attacks, 194 its moves (build/build_ride.py)
local WHOOSH, STEPL, STEPR = 2104489163, 2849736287, 2339720599      -- SND_MOT_EM0601_FX_WOOSH_TIPS, _MT_RUN_L, _MT_RUN_R
local LOCK, FULL = 0x10, 0.85                            -- PadInput: lock-on; from where the stick is all the way
local LAPS = 240.0                                       -- the longest charge, four laps nearly
local CHAIN = { slash = "sweep", cut = "sweep", launch = "sweep", upcut = "sweep", sweep = "overhead", mend = "overhead" }

shared.mounts = shared.mounts or {}
shared.mounts["app.Em0601"] = { name = "app.Em0601", state = "Checkmate.FinishDedicated.Em0601", id = 15, takes = true, locks = true, evades = true, haste = 1.3, buffer = 45.0, joint = "Chest", bow = { 2, 701 }, weak = { 2, 700 }, wall = 1.8,
    -- the camera is the game's, free, only further off and higher: V is where he is, and he is taller. Behind him, as with the others, it turned with every turn of his, and the stick goes by the camera: he walked in circles (K)
    -- `locks`: the attacks with a direction need lock-on held, as everybody's in DMC. He goes where the stick points, so without it forward was always held and there was no combo out of a walk
    -- `buffer`: his swings are long, so a press is remembered for longer
    free = 1.35, lift = 0.55, acts = {
    idle      = { 0, 0, free = 0.0, loops = true, blend = 14.0 },
    rise      = { 2, 701, calm = true, speed = 1.8, free = 20.0, settles = 20.0, next = "sworn", ease = 12.0 },      -- off his knees, by the way out of his stun (stun_revive); if K leaves him alone, the sword goes up before his face at once
    sworn     = { 0, 11, calm = true, free = 0.0, next = "dismiss" },      -- up to the flash (90, his sign to the Scudos), and on as he does it: the sword comes down in a wide sweep into his guard, and out of that he stands up. The four meet to the centimetre (kit links.py); broken off anywhere before it had no weight (K)
    dismiss   = { 0, 13, calm = true, free = 0.0, settles = 100.0, next = "lower", ease = 6.0 },
    walk      = { 1, 0, turns = 4.0, free = 0.0, next = "run", goes = true, starts = true },
    run       = { 1, 1, turns = 4.0, free = 0.0, loops = true, goes = true },
    halt      = { 1, 2, free = 0.0, next = "idle" },
    windup    = { 20, 30, from = 88.0, turns = 4.0, free = 0.0, next = "rush", goes = true, fast = true, starts = true, soft = 14.0 },      -- the dash of his slam: he has no run. From where it gets going
    rush      = { 20, 31, from = 20.0, round = { 28.0, 64.0 }, turns = 3.0, free = 0.0, loops = true, goes = true, fast = true },      -- the start-up's last frame is its 20th to the millimetre; its end doesn't fit its beginning (a hand's breadth, a quarter of the speed), 64 fits 28 (kit dash.py)
    stop      = { 1, 2, free = 0.0, next = "idle", soft = 18.0 },
    crash     = { 0, 0, free = 0.0, loops = true, blend = 14.0, soft = 14.0 },
    -- lock-on held: he keeps his eyes on the one it is on (`faces`: degrees a frame) and walks round him. The game has all four ways, but he only does 0.9 m/s to the sides
    march     = { 1, 1, faces = 3.0, free = 0.0, loops = true, soft = 12.0 },
    retreat   = { 1, 21, speed = 1.2, faces = 3.0, free = 0.0, loops = true, soft = 12.0 },
    sideR     = { 1, 4, speed = 1.5, faces = 3.0, free = 0.0, loops = true, soft = 12.0 },
    sideL     = { 1, 7, speed = 1.5, faces = 3.0, free = 0.0, loops = true, soft = 12.0 },
    -- His combo, as his state machine has it (Kesa, Swipe, SwordSlam) and K saw it: slash or launcher, sweep, overhead. The poses meet to the millimetre at 100 of the slash, 130 of the launcher and 38 of the sweep (IsCancelAttack; kit links.py); the first two go on a little earlier, a hand's breadth off
    -- The first slash without the slow beginning of its wind-up: it hits 0.6 s after the press (it was a second)
    slash     = { 20, 0, from = 16.0, aims = 34.0, strides = SLASHWAY, free = 72.0, settles = 114.0, next = "idle", hits = true, ease = 24.0 },
    sweep     = { 20, 10, aims = 26.0, free = 38.0, settles = 110.0, next = "idle", hits = true },
    overhead  = { 20, 15, aims = 80.0, free = 140.0, settles = 200.0, next = "idle", hits = true },
    launch    = { 20, 5, aims = 74.0, ahead = true, strides = UPWAY, free = 122.0, settles = 190.0, next = "idle", hits = true, ease = 24.0 },
    -- to a side: he turns round, and what is missing or too much we turn (`side`); with nobody there it is a quarter turn (`astray`). Then the slash from its last wind-up on
    turnR     = { 20, 9090, aims = 44.0, side = -180.0, astray = -90.0, free = 1e9, next = "cut", hits = true },
    turnL     = { 20, 9091, speeds = TURN, aims = 46.0, side = 180.0, astray = 90.0, free = 1e9, next = "cut", hits = true },
    cut       = { 20, 0, from = 54.0, aims = 8.0, free = 34.0, settles = 76.0, next = "idle", hits = true },
    -- forward: the slam, near by from its start, out of the dash from where the sword is up
    lunge     = { 20, 30, from = 88.0, aims = 1e9, most = 4.0, steers = true, free = 1e9, next = "home", hits = true, soft = 14.0 },
    home      = { 20, 31, from = 20.0, round = { 28.0, 64.0 }, aims = 1e9, most = 3.0, steers = true, free = 1e9, loops = true, hits = true },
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
    -- The book's button held: the guard, from the frame of the press on (K). Nothing hurts either of them (`safe`), and whoever strikes gets the flick and the slash behind it, with the stick back the spin and the rising slash
    ward      = { 20, 80, free = 1e9, next = "guard", safe = true },
    guard     = { 20, 81, aims = 1e9, most = 1.5, ahead = true, free = 1e9, loops = true, safe = true },
    slide     = { 1, 203, free = 1e9, next = "guard", safe = true },
    lower     = { 20, 83, free = 12.0, next = "idle" },
    parry     = { 20, 82, free = 1e9, next = "riposte", hits = true, safe = true },
    riposte   = { 20, 90, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "cut", hits = true, safe = true },
    whirl     = { 20, 91, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "upcut", hits = true, safe = true },
    -- Lock-on, a direction and the button for jumping: the dodge. To the sides the Scudo's run, he has none; back his own slide, into the guard's pose, and V Attack out of it is his spin into the sweep. As V's own dodge has it: nothing touches him for 45 frames of time (`ghost`), another move from 30 on, another dodge from 25 (`slips`)
    evadeR    = { MOVES, 60, from = 14.0, speed = 1.54, faces = 6.0, ghost = 1e9, free = 1e9, next = "slipR", rings = { { 15, WHOOSH }, { 20, STEPR }, { 48, STEPL } } },
    evadeL    = { MOVES, 63, from = 14.0, speed = 1.54, faces = 6.0, ghost = 1e9, free = 1e9, next = "slipL", rings = { { 15, WHOOSH }, { 25, STEPL }, { 52, STEPR } } },
    slipR     = { MOVES, 62, speed = 1.23, faces = 6.0, ghost = 34.0, slips = 8.0, free = 14.0, settles = 30.0, next = "idle", ease = 16.0, rings = { { 10, STEPR }, { 27, STEPL } } },
    slipL     = { MOVES, 65, speed = 1.23, faces = 6.0, ghost = 30.0, slips = 4.0, free = 10.0, settles = 28.0, next = "idle", ease = 16.0, rings = { { 10, STEPL }, { 22, STEPR } } },
    evadeB    = { 1, 203, speed = 1.15, faces = 6.0, ghost = 58.0, slips = 33.0, free = 40.0, settles = 58.0, next = "lower", ease = 14.0 },
    spin      = { 20, 93, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "sweep", hits = true },
    upcut     = { 20, 5, from = 70.0, free = 52.0, settles = 120.0, next = "idle", hits = true, ease = 24.0 },      -- the launcher from its last wind-up on, which is where the spin ends; so it goes on into the sweep, too
    -- the taunt: his command to the Scudos
    salute    = { 0, 11, calm = true, free = 30.0, next = "dismiss" } },
    behind = "launch", tame = {}, flat = { overhead = "weak", slam = "all", smite = "all", reap = "all", launch = "all", upcut = "all" },
    file = "Collision/CharacterCollider/Enemy/em0601_UBW_Ride.rcol", strikes = {
        slash    = { { 62, 67, 16, hit(300.0, 50.0, -1) } }, cut = { { 62, 67, 16, hit(300.0, 50.0, -1) } },
        upcut    = { { 79, 84, 37, hit(350.0, 200.0, 5, HIGH) } }, launch = { { 79, 84, 37, hit(300.0, 200.0, 5, HIGH) } },
        sweep    = { { 29, 33, 26, hit(250.0, 50.0, -1) } }, overhead = { { 89, 94, 31, hit(450.0, 60.0, 6) } },
        slam     = { { 49, 53, 42, hit(500.0, 400.0, 6) } }, smite = { { 49, 53, 42, hit(500.0, 400.0, 6) } },
        tackle   = { { 0, 64, 11, hit(120.0, 50.0, -1, { HitStopTime = 0.0, HitDisableTime = 24.0 }) } }, reap = { { 63, 72, 38, hit(500.0, 400.0, 6) } } },
}
local HIM = shared.mounts["app.Em0601"]
-- Before he is needed: the Scudo's motions, behind whatever banks he has (as V gets ours: cane_combo.lua). True once they are there
local bank, whose
function HIM.readies(e)
    local m = e:call("get_cachedMotion"); if m:call("hasMotion(System.UInt32, System.UInt32)", MOVES, 60) then log.info("[UBW ride] CHECK the Scudo's motions are there"); return true end
    if whose ~= e:get_address() then
        bank, whose = shared.bank(SCUDO), e:get_address(); local n = math.max(m:call("getDynamicMotionBankCount"), 1); m:call("setDynamicMotionBankCount", n + 1); m:call("setDynamicMotionBank", n, bank)
    end
end
-- V dissolves into him: his desperate mode, if the fight hasn't brought it on already (Em0601.setDesperate: armour and sword glow, a burst at his chest). It has no speed in it, that comes with his next action, which there is none of while V has him: ride.lua does it, by the same number (Motion.PlaySpeed)
function HIM.enters(e)
    local was = e:call("get_desperateStatus"); was = type(was) == "number" and was or was and was:get_field("value__") or 0
    log.info(string.format("[UBW ride] CHECK desperate before V: %d, his speed %.2f", was, e:call("get_cachedMotion"):call("get_PlaySpeed"))); if was ~= 2 then e:call("setDesperate") end
end
-- A sign that V is in him: the fire the game has for his sword (Em0601.setSwordAuraEffect), which it only lights for an attack out of the guard
function HIM.sign(e, on) e:call("setSwordAuraEffect", on) end
function HIM.begins(e) if state.ride.aura ~= false then HIM.sign(e, true) end end
function HIM.ends(e) e:call("get_cachedMotion"):call("set_PlaySpeed", 1.0); if state.ride.aura ~= false then HIM.sign(e, false) end end      -- the execution runs in step with V's
-- which of them a press is: x, by where the stick points
function HIM.pick(h, ride, v, x)
    local act = ride.act; if x == "charge" then ride.turned = nil; return (act == "slash" or act == "cut") and "goadS" or (act == "reap" or act == "mend") and "goadR" or "goad" end
    if x == "strike" and act == "evadeB" then return "spin" end
    if x == "counterR" then return "turnR" elseif x == "counterL" then return "turnL" elseif x == "back" then return "launch" end
    if x == "strike" and act == "rush" then x = "crouch" end; if x == "strike" then return CHAIN[act] or "slash" end      -- out of the dash it is the slam, whatever is held
    local fresh = act == "windup" and ride.f < 12.0      -- the stick pushed for this press: he has hardly set off
    if x == "crouch" or act == "rush" or act == "windup" then
        local _, d = h.target(v); if act == "rush" or act == "windup" and not fresh then return d and d > STRIKES and (act == "rush" and "home" or "lunge") or "slam" end      -- in the dash: on to him, or down with it
        return d and d <= NEAR and "smite" or "lunge"
    end
    return CHAIN[act] or "slash"
end
local SHIELD = { ward = true, guard = true, slide = true, parry = true, riposte = true, whirl = true, evadeB = true, evadeR = true, evadeL = true, rise = true }      -- the guard's own, and what it can't break off
local PAID = { goad = true, goadS = true, goadR = true, tackle = true, skid = true, reap = true }      -- a bar went into it
-- What the table can't say. True: decided for this frame
function HIM.special(h, ride, v, a, l, yaw, rel)
    local act, set = ride.act, h.set; local f = h.plays(l, a[1], a[2]) and l:call("get_Frame") or 0.0; local on, stop = ride.held > 0.0, ride.dry or ride.leave; local back = ride.far >= 0.5 and math.abs(rel) > BEHIND
    local wards = ride.wards and not stop; local own = HIM.strikes[act]; local blow = own and not a.loops and f >= own[1][1] - 14.0 and f <= own[#own][2] + 3.0      -- in the middle of a blow nothing breaks him off
    if ride.dodge and ride.t > ride.dodge[2] then ride.dodge = nil
    elseif ride.dodge and not stop and not blow and ride.f >= (a.slips or act == "rise" and a.free or 0.0) and act ~= "evadeR" and act ~= "evadeL" then
        local to = "evade" .. ride.dodge[1]; ride.dodge = nil; if to == "evadeB" or h.has(MOVES, 60) then ride.press, ride.struck = nil, nil; set(to, 6.0); return true end
    end
    if act == "evadeB" and wards and f >= 60.0 then set("guard", 12.0); return true
    elseif wards and not SHIELD[act] and (ride.f >= a.free or a.hits and not PAID[act] and not blow and (not own or f < own[1][1])) then ride.press = nil; set("ward", 6.0); return true end
    if ride.struck then ride.struck = nil; if act == "ward" or act == "guard" or act == "slide" then ride.whirls = back; set("parry", 3.0); return true end end
    if act == "parry" then if f >= 22.0 then set(ride.whirls and "whirl" or "riposte", 3.0); return true end
    elseif act == "ward" then if f >= 24.0 and not wards then set("lower", 12.0); return true end
    elseif act == "guard" then if not wards then set("lower", 8.0); return true elseif back and not h.wall(yaw + 180.0) then set("slide", 10.0); return true end
    elseif act == "slide" then if f >= 130.0 then set(wards and "guard" or "lower", 12.0); return true end
    elseif act == "lunge" or act == "home" then
        local _, d = h.target(v); if stop or h.wall(yaw) or d and d <= STRIKES and (act == "home" or f >= 96.0) or act == "home" and ride.f >= (d and 150.0 or 40.0) then set("slam", 6.0); return true end
    elseif act == "goad" or act == "goadS" or act == "goadR" then if f >= 55.0 and h.wall(yaw) then set("reap", 8.0); return true end
    elseif act == "tackle" then
        if h.wall(yaw) then set("reap", 6.0); return true
        elseif on and back and not stop and not ride.turned then ride.turned = true; set("skid", 6.0); return true
        elseif (f >= 14.0 and f <= 20.0 or f >= 44.0 and f <= 52.0) and (not on or stop or ride.f >= LAPS) then set("reap", 3.0); return true end      -- where the sweep fits on to it
    elseif act == "skid" then if f >= 118.0 then set("tackle", 10.0); return true end
    elseif ride.taunts and not ride.press and ride.far <= 0.0 and ride.f >= a.free and act ~= "salute" then ride.taunts = nil; set("salute", 12.0); return true
    elseif not ride.press and a.free <= 0.0 and act ~= "sworn" then      -- lock-on: round him; a full tilt towards him is the dash all the same
        if (ride.old or 0) & LOCK ~= 0 and ride.far > 0.0 then
            local d = h.wrap(ride.way - (h.target(v, true) or yaw)); local to = math.abs(d) <= 50.0 and "march" or math.abs(d) >= 130.0 and "retreat" or d < 0.0 and "sideR" or "sideL"
            if to ~= "march" or ride.far < FULL then
                if h.wall(ride.way) then to = "idle" end; if act ~= to then set(to, 12.0) elseif a.loops and f >= l:call("get_EndFrame") - 1.0 then set(to, 2.0) end; return true
            end
        elseif a.faces and ride.far <= 0.0 then set("idle", 14.0); return true end
    end
    ride.taunts = nil; return false
end
