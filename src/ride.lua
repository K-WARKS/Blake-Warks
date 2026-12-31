-- V rides the Behemoth (K, 2026-12-22): the game's finish on a weakened Behemoth lets him stand on it for five seconds while it thrashes about where it is. Here he steers it, by its own movements, and has its own attacks for his cane's button.
-- The state stays the game's (Checkmate.FinishDedicated.Em0400.Normal.Loop: V holds on, and the Behemoth plays what he gives it, bank 4000). Only what it plays is ours: its own lists are at hand all the time (K's log: hasMotion for all of them), and their hits come in
-- pairs, one for the player and one that Capcom named "for enemies", so they hurt other demons as they are. It ends as the game's: Finish, by the button for jumping or when the time is up.
-- V stands on its upper jaw. The game puts his root to the Behemoth's root, which fits the ride's own motions alone; in them his feet don't move at all as seen from the joint JoeU. So here he is put to that joint, with his place on it read out of those two motions (SEAT).
local tune = state.ride or {}; state.ride = tune
tune.enabled, tune.queen, tune.chews, state.shape_glow, state.shape_pale = nil, nil, nil, nil, nil; tune.spot, tune.side = nil, nil; tune.gait, tune.pace, tune.riot = nil, nil, nil; tune.third, tune.back, tune.away, tune.down, tune.bite, tune.chew, tune.writhes = nil, nil, nil, nil, nil, nil, nil
local function able() return shared.skill("capture") end   -- the ability of that name (src/menu.lua), bought and switched on: without it all of this is the game's own, its ride on the Behemoth, too (K)
local LOOP = "Checkmate.FinishDedicated.Em0400.Normal.Loop"
local BANK, HIS, ITS, SWINGS = 4000, 1010, 10, { [20] = true, [30] = true }      -- of the ride: V's loop, the Behemoth's, its swings by the stick, which ours take the place of
local CANE, LOCK, BOOK, JUMPS = 0x1000, 0x10, 0x2000, 2                -- PadInput: V's cane, lock-on, the book; GameAction of the button for jumping
local FREE, BAR, RAMPAGE = 300.0, 1000.0, 1000.0         -- frames that cost nothing (the game's own time); a bar of DT; what the rampage costs
local QUIET = 10.0                                       -- frames after the pause menu in which a button may still be down from there
local BACKFRONT = 30.0                                   -- back to front: how long the back counts (as for the canes)
local BUFFER, TILT, FULL = 24.0, 0.25, 0.85              -- frames a press is remembered; the stick: from where it counts, and from where it is all the way
local SIDE, BEHIND, SHARP = 45.0, 135.0, 60.0            -- degrees off its nose: a side, behind; from where it takes the turn in its rush
local LEDGE, DEEP = 2.0, 2.5                                        -- for a demon without a fall: metres before it at which there must be ground, and how far down
local WALL, CHEST, DROP = 3.2, 1.2, 0.7                             -- metres before its root at which a wall stops it (its nose is at 1.2); height of the ray; how far down the floor may be
-- what it plays: bank, motion; speed; turns: degrees a frame, and until which frame; free: from there on something else may begin; again: from there on the same, for only then is it back in the pose it begins with (before, the tongues are 9 m out: it jumped, K); next: what follows; loops. Frames and ways: docs/IDEAS.md
local ACTS = {
    idle      = { BANK, ITS, free = 0.0 },
    walk      = { 1, 50, turns = 2.0, free = 0.0, next = "run", goes = true, starts = true },
    run       = { 1, 51, turns = 1.6, free = 0.0, loops = true, goes = true },
    halt      = { 1, 52, free = 0.0, next = "idle" },
    windup    = { 20, 110, speed = 1.2, turns = 2.0, free = 0.0, next = "rush", goes = true, fast = true, starts = true },       -- 1.2: the game's (Em0400RushAttack.speed)
    rush      = { 20, 111, speed = 1.2, turns = 0.7, free = 0.0, loops = true, goes = true, fast = true },
    right     = { 20, 113, speed = 1.2, free = 108.0, next = "rush", goes = true, fast = true, held = true },
    left      = { 20, 114, speed = 1.2, free = 108.0, next = "rush", goes = true, fast = true, held = true },
    stop      = { 20, 115, speed = 1.2, free = 45.0, next = "idle" },
    crash     = { 20, 103, free = 70.0, next = "idle" },
    -- lock-on held, the stick away from the one it is on: it backs off and keeps its eyes on him (K: it turned round), by its own run backwards, a little faster (3.1 m/s to 2.4)
    recoil    = { 1, 60, speed = 1.3, faces = 2.0, free = 0.0, next = "backing", backs = true },
    backing   = { 1, 61, speed = 1.3, faces = 2.0, free = 0.0, loops = true, backs = true },
    rest      = { 1, 62, speed = 1.2, free = 0.0, next = "idle" },
    -- `aims`: until then it turns to the target, as the others do (K, of the Queen: she didn't, and hit nothing); without one, to where the stick points
    tongues   = { 20, 10, aims = 86.0, most = 1.2, free = 130.0, again = 196.0, next = "idle", hits = true },
    sweepR    = { 20, 20, free = 115.0, again = 140.0, next = "idle", hits = true },
    sweepL    = { 20, 21, free = 115.0, again = 140.0, next = "idle", hits = true },
    back      = { 20, 30, free = 150.0, again = 212.0, next = "idle", hits = true },
    pounce    = { 20, 40, aims = 66.0, most = 2.0, leaps = true, free = 999.0, next = "fall", hits = true, flies = true },
    fall      = { 20, 41, free = 999.0, loops = true, hits = true, flies = true },
    landing   = { 20, 42, free = 80.0, next = "idle", hits = true },
    rampage   = { 20, 50, free = 480.0, next = "idle", hits = true },
}
-- Other demons under him (demon capture, K, 2026-12-28; docs/IDEAS.md). Their motions, by the names that choose() knows; `speeds`: from which frame of the motion on how fast, as the game plays it (track WorkRateSpeed); `free` in frames of time, from a frame of the motion: when()
local function when(speeds, f) local t = 0.0; for i, x in ipairs(speeds) do local to = math.min(speeds[i + 1] and speeds[i + 1][1] or f, f); if to > x[1] then t = t + (to - x[1]) / x[2] end end; return t end
local CLAW, BOTHCLAWS = { { 0, 1.8 }, { 50, 0.6 }, { 52, 1.3 }, { 79, 1.0 } }, { { 0, 1.6 }, { 96, 1.1 }, { 113, 1.3 }, { 158, 1.2 }, { 270, 1.15 } }
local SHORT = { { 0, 1.7 }, { 39, 0.7 }, { 47, 1.25 }, { 74, 1.0 } }
local SLAM = { { 0, 1.0 }, { 8, 1.3 }, { 27, 0.35 }, { 29, 1.15 }, { 46, 1.1 } }
local COUNTER = { { 0, 0.8 }, { 21, 0.9 }, { 76, 1.0 }, { 120, 1.1 } }
-- The Empusa Queen. Her motions strike demons as they are: each asks for two hits, and the second is Capcom's "against EM" (22, 27, 32, 47, 49, 62: 180, both claws 280)
-- `locks`: her attacks with a direction need lock-on held (K, 2026-12-30; until v0.63.0 they went with and without), `sides`: she has some to the sides, too, and in all she does the direction is that to or from the one locked on to
-- `list`: motions of our own for her, behind whatever banks she has
local QUEEN = { locks = true, sides = true, list = { path = "Animation/Enemy/em0103/em0103_UBW_Ride.motbank", bank = 195 }, lasts = 7.0, fury = 1.2, buffer = 45.0, smooth = true, walls = true, name = "app.Em0103", state = "Checkmate.FinishDedicated.Em0103", id = 6, sits = 1.5, ahead = -0.5, away = 14.0, down = 18.0, bow = { 0, 155 }, weak = { 2, 700 }, acts = {
    idle      = { 2, 700, free = 0.0, loops = true, blend = 18.0 },                    -- as she is when she is weakened (stun_loop): she sways and stumbles (K)
    rise      = { 0, 155, speed = 1.6, free = 55.0, settles = 55.0, next = "idle" },                   -- out of the bow in which V gets on (orb_absorb: her head goes down to the ground)
    walk      = { 1, 10, turns = 2.0, free = 0.0, next = "run", goes = true, starts = true },
    run       = { 1, 11, turns = 2.0, free = 0.0, loops = true, goes = true },
    halt      = { 2, 700, free = 0.0, loops = true, blend = 18.0 },
    windup    = { 1, 60, speed = 1.3, turns = 2.8, free = 0.0, next = "rush", goes = true, fast = true, starts = true },
    rush      = { 1, 61, speed = 1.4, turns = 2.5, free = 0.0, loops = true, goes = true, fast = true },      -- her run, 40 % faster than it is (K): 6.7 m/s; the game itself plays it at 0.8
    stop      = { 1, 62, free = 0.0, next = "idle" },
    crash     = { 2, 700, free = 0.0, loops = true, blend = 18.0 },
    -- Long claw: straight down, 4 to 7 m before her; short claw: 5 m wide, from beside her to 4 m ahead; both: 6 to 9 m ahead; slam: 4 to 6 m; counter: all round her, 4 m. `aims`: until then she turns to the target; `side`: how far the motion itself turns her
    farR      = { 20, 0, speeds = CLAW, aims = when(CLAW, 66), free = when(CLAW, 110), next = "idle", hits = true },
    farL      = { 20, 1, speeds = CLAW, aims = when(CLAW, 66), free = when(CLAW, 110), next = "idle", hits = true },
    clawR     = { 20, 2, speeds = SHORT, aims = when(SHORT, 54), free = when(SHORT, 105), next = "idle", hits = true },
    clawL     = { 20, 3, speeds = SHORT, aims = when(SHORT, 54), free = when(SHORT, 105), next = "idle", hits = true },
    claws     = { 20, 5, ahead = true, strides = true, speeds = BOTHCLAWS, aims = when(BOTHCLAWS, 140), free = when(BOTHCLAWS, 330), next = "idle", plants = { 295, 342 }, hits = true },
    -- `soft`: out of the second claw her left hand is 2.4 m from where the slam has it, too far for ten frames (kit snapq.py)
    slam      = { 20, 102, soft = 16.0, speeds = SLAM, aims = when(SLAM, 36), free = when(SLAM, 130), next = "idle", plants = { 85, 228 }, hits = true },
    counterR  = { 20, 60, speeds = COUNTER, aims = when(COUNTER, 44), side = -90.0, free = when(COUNTER, 110), next = "idle", hits = true },
    counterL  = { 20, 61, speeds = COUNTER, aims = when(COUNTER, 44), side = 90.0, free = when(COUNTER, 110), next = "idle", hits = true },
    -- Lock-on held (K, 2026-12-30: as DMC has it, no more "monster cam"; until v0.64.0 back was her step without it, too): her eyes stay on him, and she goes round him sideways, or back
    -- To the sides, too, it is her quick step (K, 2026-12-30: her walk "looks bad", "the side dodge looks amazing as a strafe"), and all three run in loops of our own, made of the game's (build/steps.py): GAITS. Let go she lands by the game's motion, from the same frame on. So there is no dodge any more: it was the same motions
    stepR     = { 195, 1, sides = "R", from = 10.0, faces = 3.0, free = 0.0, blend = 12.0 },
    stepL     = { 195, 2, sides = "L", from = 10.0, faces = 3.0, free = 0.0, blend = 12.0 },
    stepB     = { 195, 3, sides = "B", faces = 3.0, free = 0.0, blend = 10.0 },
    landR     = { 1, 201, fits = { [1] = { { 0, 0 }, { 89, 89 } } }, free = 0.0, settles = 70.0, next = "idle" },
    landL     = { 1, 202, fits = { [2] = { { 0, 0 }, { 89, 89 } } }, free = 0.0, settles = 70.0, next = "idle" },
    landB     = { 1, 203, fits = { [3] = { { 0, 0 }, { 139, 139 } } }, free = 0.0, settles = 62.0, next = "idle" },
    -- the rush (back to front; a bar): the end of its wind-up, a slash every half second for as long as V Attack is held, four laps at most, and the slam
    charge    = { 20, 100, from = 82.0, speed = 1.2, aims = 50.0, free = 1e9, next = "rake", hits = true },
    rake      = { 20, 101, aims = 1e9, most = 2.5, free = 1e9, loops = true, hits = true },
    -- jump and press (forward): the game only takes her up and down (13 m); ours is the way to whom she jumps at (vault)
    -- `fits`: slam, both claws and her landing leave her claws in the ground (`plants`: from when to when), and that is how the leap begins: out of them it goes on from there and she is off a quarter of a second later (K: "a little combo of her own"). How early it may follow is damage: by tools/dps.py no chain with it beats Nightmare's Combo A, powered up neither (kit plants.py: worst joint 0.4 to 0.7 m, from her stand it is 0.8)
    crouch    = { 20, 150, from = 22.0, fits = { bank = 20, [102] = { { 54, 46 }, { 228, 46 }, { 234, 22 } }, [5] = { { 172, 49 }, { 342, 49 }, { 350, 22 } }, [154] = { { 24, 48 }, { 142, 49 }, { 150, 22 } } }, leaps = true, aims = 1e9, free = 1e9, next = "spring", hits = true },
    spring    = { 20, 151, speed = 1.2, free = 1e9, next = "drop", hits = true, flies = true },
    drop      = { 20, 152, speed = 1.2, free = 1e9, loops = true, hits = true, flies = true },
    land      = { 20, 153, free = 1e9, next = "press", hits = true },
    press     = { 20, 154, speed = 1.2, free = 38.0, settles = 95.0, next = "idle", plants = { 24, 142 }, hits = true },
    -- The book's button (K, 2026-12-30: V Attack held bit by accident): the grab, by its motion the slam, and that is what it is if nobody is there; else she lifts him up, bites for as long as it is held, and throws him down over her head
    grab      = { 20, 102, soft = 16.0, speeds = SLAM, aims = when(SLAM, 36), free = when(SLAM, 130), next = "idle", plants = { 85, 228 }, hits = true },
    lift      = { 20, 110, free = 1e9, hits = true },
    bite      = { 20, 111, free = 1e9, loops = true, hits = true },
    fling     = { 20, 112, free = 85.0, settles = 130.0, next = "idle", hits = true } },
    -- V Attack three times: short claws near, long ones from `far` metres on, then the slam; with the stick back both claws, the stronger end (K)
    far = 4.5, near = { "clawR", "clawL" }, long = { "farR", "farL" }, after = { clawR = 2, farR = 2, clawL = 3, farL = 3 }, last = "slam", behind = "claws",
    -- her hits on demons: all threw them away (DamageTypeBlown 4), and nothing could follow (K): the claws, the counter, the rush and the way up only stagger now (-1). The slam had none, now it flattens (6): whom, is the game's to say, by the demon's class and the points of the hit
    -- (50: Caina, Antenora, Empusa, Red Empusa, Scudo Angelo; 400, both claws: all but the crystal Empusa, Behemoth and Queen). Whom it can't flatten, staggers (K), see getReactionDamageType below; the slam in Devil Trigger, too
    -- damage by Nightmare's measure, see WORTH further down (hers: claws 180, both 280, slam 240, jump 320, 200, 350). The way down and the landing share a SameAttackID, so a demon gets one of the two
    worth = { [22] = 205.0, [27] = 205.0, [62] = 260.0, [32] = 570.0, [75] = 235.0, [52] = 135.0, [59] = 135.0, [81] = 150.0, [85] = 320.0, [89] = 320.0 },
    mine = { [53] = { AttackFlag = 0, HitEffType = 5, DamageValue = 60.0 }, [70] = { AttackFlag = 0, DamageValue = 300.0, DamageTypeBlown = 6, DamageTypeLean = 2 } }, tame = { { 22, -1 }, { 27, -1 }, { 62, -1 }, { 52, -1 }, { 59, -1 }, { 81, -1 }, { 75, 6 }, { 32, 6, 400.0 } }, flat = { slam = "weak", grab = "weak", claws = "all", land = "all", fling = "all" },
    -- and hits of our own beside hers, thicker (build/build_ride.py): her short claws go over the heads of small demons. From, to (frames of the motion), hit; the names are the game's, so one swing hits a demon once. 53, 70: her bite and the end of her throw, which she has for players only
    file = "Collision/CharacterCollider/Enemy/em0103_UBW_Ride.rcol", strikes = { clawR = { { 57, 69, 22 } }, clawL = { { 57, 69, 27 } }, counterR = { { 47, 57, 62 } }, counterL = { { 47, 57, 62 } }, claws = { { 154, 161, 32 } }, slam = { { 40, 46, 75 } }, grab = { { 40, 46, 75 } },
        land = { { 3, 7, 89 } }, bite = { { 0, 2, 53 }, { 20, 22, 53 }, { 40, 42, 53 } }, fling = { { 33, 37, 70 } } },
    -- V stands on her abdomen as on a chariot (K): the point between his feet, seen from that joint, and how it is turned (tools/model/chariot_look.py)
    joint = "Swollen_Tail1", deck = { -0.044, 0.367, -0.85, 0.249, 0.016, -0.003, 0.968 },
}
-- Her steps (build/steps.py): motion, from which frame back to which, how fast. To the sides 6.3 m/s, back 5.6
QUEEN.gaits = { R = { 1, 51.0, 18.0, 0.9 }, L = { 2, 51.0, 18.0, 0.9 }, B = { 3, 38.0, 8.0, 1.0 } }
-- Whoever her bite kills makes her a fifth faster (K, 2026-12-30). It is the game's own: her crunching attack on a player powers her up (`isZakuZakuPowerUp`, Em0103CatchPowerUpCheck), with the glow and the aura, for 60 s (75 on the hard ones); a further kill begins them anew. Of what the game adds to it only the pace is left, `fury`, set by us like the Proto Angelo's
function QUEEN.rouse(e) e:call("setPowerUpStart"); e:call("setPowerUpEmissive") end
local BEAST = { backs = 4.6, name = "app.Em0400", acts = ACTS, lasts = 6.5, buffer = 45.0, smooth = true, walls = true }      -- `buffer`, `smooth`: as the Proto Angelo; `walls`: a wall comes before the wait for a blend
local KINDS = { [BEAST.name] = BEAST, [QUEEN.name] = QUEEN }; for n, k in pairs(shared.mounts or {}) do KINDS[n] = k end      -- the others have files of their own (src/ride_angelo.lua)
-- its way in the pounce (20/40), every 4 frames from 66: up, ahead. It is moved along it, and on down with the same slope, until there is ground
local FLIGHT, FLIES = { { 0.0, 0.29 }, { 0.87, 0.85 }, { 2.61, 2.2 }, { 3.91, 3.53 }, { 4.94, 4.83 }, { 5.66, 6.09 }, { 6.0, 7.35 }, { 5.94, 8.56 }, { 5.49, 9.65 }, { 4.81, 10.62 }, { 3.88, 11.46 }, { 2.68, 12.16 }, { 1.47, 12.81 }, { 0.3, 13.43 } }, 66.0
-- Getting on another demon. LEAP: V's root in the Behemoth's scene (4000/1000, ours is 1 of bank 192), every 2 frames from 30 on: x y z yaw. FEET: the point between his feet, seen from his root, every 2 from 80, where he lands (tools/model/chariot_look.py)
local OURS, MOUNTS, STANDS, SLOW = 192, 1, 2, 0.4        -- our bank and its motions (build/chariot.py): up into the pose, the pose; how fast that plays
-- Into a Proto Angelo (build/chariot.py, EMBRACE): our motion, its speed; the frame of the game's finish at which it takes over; the demon's frame in which he kneels, and how fast he gets there; ours from which V dissolves, and from which the demon is his; frames over which the demon gets up out of the kneel
local TAKE = { embrace = 3, speed = 98.0 / 152.0, from = 42.0, kneels = 150.0, slow = 0.75, fades = 88.0, his = 95.0, up = 22.0 }
local LEAP = { {0.08,0,1.05,0}, {0.09,0,1.07,0}, {0.11,0,1.08,0}, {0.12,0,1.08,0}, {0.13,0,1.07,0}, {0.06,0,1.02,0}, {0.02,0,0.84,0}, {0.03,0.64,1.04,0}, {0.01,0.58,1.4,0}, {-0,1.04,1.48,0}, {-0.02,1.47,1.55,0}, {-0.04,1.8,1.64,6}, {-0.05,2.07,1.75,21}, {-0.06,2.27,1.87,43}, {-0.08,2.39,2,69}, {-0.1,2.44,2.13,97}, {-0.12,2.46,2.27,125}, {-0.11,2.45,2.41,149}, {-0.04,2.41,2.55,168}, {0.01,2.34,2.74,179}, {0.05,2.21,2.84,180}, {0.08,1.95,2.8,180}, {0.1,1.41,2.89,180}, {0.11,0.81,2.93,180}, {0.12,0.75,2.83,180}, {0.13,0.84,2.7,180} }
local FEET = { {0.067,0.76,-0.03}, {0.048,0.727,-0.082}, {0.041,0.718,-0.124}, {0.063,0.645,-0.143}, {0.114,0.572,-0.087}, {0.157,0.45,-0.023}, {0.151,0.379,0.027}, {0.117,0.393,0.055}, {0.088,0.419,0.047}, {0.068,0.421,0.031}, {0.053,0.41,0.017}, {0.039,0.394,0.011}, {0.024,0.375,0.011}, {0.013,0.363,0.011}, {0.006,0.362,0.01}, {0.002,0.361,0.01}, {0,0.359,0.01}, {0,0.358,0.01}, {0,0.358,0.01}, {0,0.358,0.01}, {0,0.358,0.01} }
local LEAN = 0.5                                         -- how much of her leaning he takes part in
-- V's root as seen from JoeU, every 2 frames of 4000/1010 with 4000/10: place, rotation (x y z w)
local SEAT = {
    {0.045,-0.409,0.505,0.17,0.022,0.101,0.98}, {0.019,-0.408,0.506,0.172,0.023,0.107,0.979}, {-0.002,-0.395,0.502,0.174,0.025,0.113,0.978}, {-0.014,-0.374,0.494,0.176,0.027,0.124,0.976}, {-0.016,-0.352,0.482,0.176,0.03,0.138,0.974},
    {-0.01,-0.331,0.471,0.177,0.033,0.153,0.972}, {0.004,-0.315,0.463,0.177,0.036,0.167,0.969}, {0.037,-0.307,0.46,0.178,0.037,0.172,0.968}, {0.078,-0.313,0.461,0.179,0.037,0.167,0.969}, {-0.054,-0.321,0.491,0.17,0.011,0.028,0.985},
    {-0.183,-0.283,0.514,0.162,-0.026,-0.072,0.984}, {-0.248,-0.301,0.543,0.173,-0.041,-0.062,0.982}, {-0.148,-0.373,0.552,0.218,0.008,-0.014,0.976}, {-0.05,-0.415,0.542,0.249,0.014,0.049,0.967}, {0.016,-0.428,0.539,0.267,-0.001,0.1,0.958},
    {0.057,-0.423,0.549,0.27,-0.014,0.122,0.955}, {0.067,-0.418,0.551,0.273,-0.026,0.122,0.954}, {0.052,-0.407,0.534,0.274,-0.034,0.109,0.955}, {0.029,-0.392,0.509,0.275,-0.038,0.089,0.957}, {0.008,-0.381,0.487,0.274,-0.041,0.068,0.958},
    {-0.01,-0.374,0.468,0.271,-0.044,0.048,0.96}, {-0.027,-0.36,0.453,0.267,-0.045,0.029,0.962}, {-0.04,-0.345,0.439,0.26,-0.044,0.013,0.964}, {-0.047,-0.331,0.428,0.252,-0.041,0.001,0.967}, {-0.05,-0.321,0.424,0.242,-0.037,-0.006,0.97},
    {-0.056,-0.313,0.424,0.23,-0.032,-0.01,0.973}, {-0.054,-0.312,0.428,0.218,-0.028,-0.011,0.975}, {-0.054,-0.313,0.437,0.205,-0.024,-0.011,0.978}, {-0.052,-0.315,0.45,0.193,-0.02,-0.013,0.981}, {-0.045,-0.319,0.469,0.18,-0.023,0,0.983},
    {-0.034,-0.334,0.488,0.162,-0.039,0.04,0.985}, {-0.024,-0.34,0.511,0.148,-0.055,0.076,0.985}, {-0.023,-0.334,0.531,0.144,-0.062,0.08,0.984}, {-0.024,-0.334,0.537,0.153,-0.063,0.066,0.984}, {-0.018,-0.342,0.533,0.172,-0.062,0.049,0.982},
    {-0.01,-0.352,0.52,0.189,-0.063,0.033,0.979}, {-0.008,-0.355,0.506,0.194,-0.069,0.012,0.979}, {-0.012,-0.347,0.499,0.186,-0.074,-0.014,0.98}, {-0.021,-0.33,0.497,0.175,-0.081,-0.036,0.981}, {-0.031,-0.317,0.492,0.169,-0.086,-0.044,0.981},
    {-0.038,-0.318,0.489,0.164,-0.09,-0.037,0.982}, {-0.047,-0.332,0.49,0.158,-0.092,-0.028,0.983}, {-0.061,-0.357,0.491,0.155,-0.091,-0.018,0.984}, {-0.065,-0.379,0.488,0.153,-0.084,-0.006,0.985}, {-0.045,-0.382,0.488,0.151,-0.056,0.006,0.987},
    {0.008,-0.379,0.494,0.149,-0.022,0.023,0.988}, {0.058,-0.379,0.497,0.151,0.003,0.041,0.988}, {0.075,-0.387,0.495,0.156,0.013,0.064,0.985}, {0.059,-0.4,0.499,0.163,0.019,0.084,0.983}, {0.045,-0.409,0.505,0.169,0.022,0.1,0.98} }
local function L(fmt, ...) log.info(string.format("[UBW ride] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end return ok and e end
local voices = {}                                        -- what is said and cried, see voices.cry
local function b(k) return "<" .. k .. ">k__BackingField" end
local function node(v) local f = v:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
local function layer(c) return c:call("get_cachedMotion"):call("getLayer", 0) end
local function num(x) return type(x) == "number" and x or x and x:get_field("value__") end
local function plays(l, bank, id) return l:call("get_MotionBankID") == bank and l:call("get_MotionID") == id end
local function wrap(a) return (a + 180.0) % 360.0 - 180.0 end
-- quaternions { x, y, z, w }
local function mul(a, c)
    return { a[4] * c[1] + a[1] * c[4] + a[2] * c[3] - a[3] * c[2], a[4] * c[2] - a[1] * c[3] + a[2] * c[4] + a[3] * c[1], a[4] * c[3] + a[1] * c[2] - a[2] * c[1] + a[3] * c[4], a[4] * c[4] - a[1] * c[1] - a[2] * c[2] - a[3] * c[3] }
end
local function inverse(q) return { -q[1], -q[2], -q[3], q[4] } end
local function turned(q, p) local r = mul(mul(q, { p[1], p[2], p[3], 0.0 }), inverse(q)); return { r[1], r[2], r[3] } end
local function mixed(a, c, k)                            -- a to c, the short way
    local d = a[1] * c[1] + a[2] * c[2] + a[3] * c[3] + a[4] * c[4]; local s = d < 0.0 and -1.0 or 1.0; local r, n = {}, 0.0
    for i = 1, 4 do r[i] = a[i] + (c[i] * s - a[i]) * k; n = n + r[i] * r[i] end; n = math.sqrt(n); for i = 1, 4 do r[i] = r[i] / n end; return r
end
local function quat(q) return { q.x, q.y, q.z, q.w } end
local function vec(p) return { p.x, p.y, p.z } end
local function yawOf(q) local z = turned(q, { 0.0, 0.0, 1.0 }); return math.deg(math.atan(z[1], z[3])) end
local function yawed(a) a = math.rad(a) / 2.0; return { 0.0, math.sin(a), 0.0, math.cos(a) } end
local function toQuat(q) return Quaternion.new(q[4], q[1], q[2], q[3]) end
local CS = "app.Collision.CollisionSystem"
local filters = {}
local function hits(ax, ay, az, cx, cy, cz)
    local cs = sdk.get_managed_singleton(CS); for _, n in ipairs({ "TerrainCheckEnemyLarge", "TerrainCheckPlayer" }) do
        filters[n] = filters[n] or sdk.find_type_definition(CS .. ".Filter"):get_field(n):get_data(nil) or error("no filter " .. n)
        if cs:call("castRay(via.vec3, via.vec3, via.physics.FilterInfo)", Vector3f.new(ax, ay, az), Vector3f.new(cx, cy, cz), filters[n]) then return true end
    end
    return false
end
shared.hits = hits                                      -- for the camera (ride_camera.lua)
local ride, off, wanted = nil, nil, false                               -- the ride: { e: the Behemoth, act, f: frames of the act, t: of the ride, ... }; off: V on the way from the jaw to where the game wants him
-- What its attacks on demons are worth. The game's own numbers (150 for a lash or a blow, 300 the pounce) are made for demons that hit each other by chance: by K's log 43 damage a second, less than V's cane. DamageValue of its sets "for enemies" while V rides.
-- How much (K, 2026-12-29): a quarter of what the demon does to a player, for that is what the game does with Nightmare (1000 a punch as a boss, 250 for V); never less than Shadow or V do with the same input, never more a second than Nightmare, and a bar of DT buys a little less than on him (`lasts`: seconds it lasts, by what the demon does a second).
-- tools/dps.py reads all of it out of this file and ride_angelo.lua and checks it: run it after every change of a number, a speed or a window (docs/IDEAS.md, "Damage of the captured demons"). A demon it has hit is safe from the next hit of the same name for HitDisableTime (HitController.isExistHitHistory looks at the name first, then at SameAttackID): 60 frames for the lashes, and the second comes 33 after the first, so it never counted. Hence REST.
-- Its shapes for demons are thinner than what one sees (K): in a side attack only one of the two tongues hits, and not for its whole way; the legs push everybody out of the way of the backwards charge; the pounce has no shock. A copy of its collider file has them as they look (build/build_ride.py: 42 both
-- tongues, 46 the body, 48 both for the rampage, whose own hits stop four times while the tongues sweep on, 49 the ground that breaks), as one more group beside its own, as for Mirage Edge; ours have the names of the game's, so whom one of the two hits is safe from the other
local LASHES, BACK, POUNCE, RAGE, SHOCK, BOTH = { 43, 44 }, 46, 47, 48, 49, 42
local WORTH, REST = { tongues = 215.0, sweep = 215.0, back = 300.0, pounce = 300.0, shock = 175.0, rage = 190.0, rush = 215.0 }, { tongues = 20.0, sweep = 45.0, back = 45.0 }
local FILE, SHAPES = "Collision/CharacterCollider/Enemy/em0400_UBW_Ride.rcol", "via.physics.RequestSetColliderResource"
local STRIKES = { tongues = { { 56, 70, BOTH }, { 90, 106, BOTH } }, sweepR = { { 72, 98, BOTH } }, sweepL = { { 72, 98, BOTH } }, back = { { 92, 116, BACK } }, rampage = { { 57, 420, RAGE } }, landing = { { 0, 3, SHOCK } } }      -- from, until, which of ours
local mount, leave, cap = nil, nil, nil                  -- the others: V on his way up, { e, k, ... }; at the end of it, on her back until he leaps off; cap: caught to be ridden, until V is through with it
local changed, file, group = {}, {}, nil                -- group: the last beast's: { of, index }
local function write(u, k, x) changed[#changed + 1] = { u, k, num(u:get_field(k)) }; u:set_field(k, x) end
local function weaken() for i = #changed, 1, -1 do local c = changed[i]; pcall(c[1].set_field, c[1], c[2], c[3]) end; changed = {} end
-- All its hits on demons throw them away (DamageTypeBlown 4), as the Queen's did (K: nothing could follow): the first lash threw them out of the second, the first blow of the rampage out of the other eight. So these two only stagger (-1), but for the end of the rampage, from RAGES of the motion on; the side attack, the backwards charge and the pounce throw as before
-- And they draw them in: a stagger carries a demon 1 to 2.6 m, away from it, out of the reach of the second lash (7.3 m) and of most of the rampage (K: "pushed around in a way that may put them out of range"; kit lashreach.py: 2 to 3 of 8 blows went home, now 5 to 6). The game has that itself:
-- HitBackDir 6, ToAtkOwner; the stagger looks the same, but its way is turned round (DamageStand.start, isDamageTransXZInverse). 0: away, as before
local RAGES = { from = 395.0, draws = 6 }
local function lash(u) write(u, "DamageValue", WORTH.tongues); write(u, "HitDisableTime", REST.tongues); write(u, "DamageTypeBlown", -1); write(u, "HitBackDir", RAGES.draws); ride.lashes[#ride.lashes + 1] = u end
local function wild(u) write(u, "DamageValue", WORTH.rage); write(u, "DamageTypeBlown", -1); write(u, "HitBackDir", RAGES.draws); ride.wild = ride.wild or {}; ride.wild[#ride.wild + 1] = u end
local function rear(u) write(u, "DamageValue", WORTH.back); write(u, "HitDisableTime", REST.back) end
-- Her chewing, SND_MOT_EM0103_VO_EAT_BITE: her motion has it once in three bites. The bite's hit stays without a sound of its own (K, of three of the game's: "all pretty horrible"). It is soft (-17 dB, her cries -8), and her sounds fade to nothing at 50 m, about 6 dB at the 14 m of the camera.
-- So it sounds from just before the camera, in her direction, and several of its four recordings at once: her voices are limited to one at a time per object, but the engine makes an object of its own for each trigger with a place. Eight by K's ear
local CHEW, CHEWS, EAR = 1714280320, 8, 1.5
local function join(r, path)                              -- a collider file of ours as one more group beside its own
    if not file[path] then
        local x = sdk.create_resource(SHAPES, path); if not x then error("file not found: " .. path) end
        file[path] = x:add_ref():create_holder(SHAPES .. "Holder"):add_ref()
    end
    local n = r:call("getRequestSetGroupsCount")
    if not group or group.of ~= r:get_address() or n <= group.index then
        group = { of = r:get_address(), index = n }; local g = sdk.create_instance("via.physics.RequestSetCollider.RequestSetGroup"):add_ref(); group.g = g
        g:call("set_Resource", file[path]); r:call("setRequestSetGroupsCount", n + 1); r:call("setRequestSetGroups", n, g)
    end
end
local function strengthen(e)
    weaken(); ride.lashes = {}; local r = e:call("get_cachedRequestSetCollider")
    local function of(id) local u = r:call("getRequestSetUserData(System.UInt32)", id); if not u then error("no hit " .. id) end; return u:add_ref() end
    for _, id in ipairs(LASHES) do lash(of(id)) end; rear(of(BACK)); write(of(POUNCE), "DamageValue", WORTH.pounce); wild(of(RAGE)); write(of(41), "DamageValue", WORTH.rush)
    join(r, FILE)
end
local function ours()                                    -- the group's index, once the engine has it
    if ride.ours or not group or not ride.lashes and not ride.k.file then return ride.ours end
    local r = ride.e:call("get_cachedRequestSetCollider"); local function of(id) return r:call("getRequestSetUserData(System.UInt32, System.UInt32)", group.index, id) end
    if ride.k.file then
        for _, h in ipairs(ride.k.tame) do local u = of(h[1]); if not u then return nil end end
        for _, h in ipairs(ride.k.tame) do local u = of(h[1]):add_ref(); write(u, "DamageTypeBlown", h[2]); if h[3] then write(u, "DmgReactionValue", h[3]) end end
        for _, own in pairs(ride.k.strikes) do for _, h in ipairs(own) do if not of(h[3]) then return nil end end end
        for id, x in pairs(ride.k.worth or {}) do local u = of(id); if u then write(u:add_ref(), "DamageValue", x) end end
        for id, x in pairs(ride.k.mine or {}) do local u = of(id):add_ref(); for n, y in pairs(x) do write(u, n, y) end end; ride.ours = group.index; return ride.ours
    end
    local both, body, rage, shock = of(BOTH), of(BACK), of(RAGE), of(SHOCK); if not both or not body or not rage or not shock then return nil end
    lash(both:add_ref()); rear(body:add_ref()); wild(rage:add_ref()); write(shock:add_ref(), "DamageValue", WORTH.shock); write(shock, "DmgReactionValue", 200.0); ride.ours = group.index; return ride.ours
end
local function strike(id, x)                              -- x: its numbers, where one of ours serves two attacks
    local i = ours(); if not i then error("its colliders are not ready") end
    if x then local u = ride.e:call("get_cachedRequestSetCollider"):call("getRequestSetUserData(System.UInt32, System.UInt32)", i, id); for n, y in pairs(x) do u:set_field(n, y) end end
    local hc = ride.e:call("get_cachedHitController"); local own = hc:get_field("ColliderAssetIndex"); hc:set_field("ColliderAssetIndex", i)
    local ok, x = pcall(hc.call, hc, "requestCollider", id, nil); hc:set_field("ColliderAssetIndex", own); if not ok then error(x) end
end

local function begin(v)
    failed = {}
    local e = v:call("get_catchTarget"); local name = e and e:get_type_definition():get_full_name(); local k = name == BEAST.name and BEAST or cap and name == cap.k.name and cap.k
    if not k then error("nothing to ride in his hands") end; ACTS = k.acts
    ride = { e = e:add_ref(), it = e:get_address(), k = k, act = k.joint and "rise" or "idle", f = 0.0, t = 0.0, press = nil, turns = {}, hc = e:call("get_cachedHitController"):get_address(), jaw = e:call("get_GameObject"):call("get_Transform"):call("getJointByName", k.joint or "JoeU"),
             root = v:call("get_GameObject"):call("get_Transform"):call("getJointByName", "root"), his = 0.0, old = 0, w = k.joint and 1.0 or 0.0, quiet = 0.0, deaf = 0 }
    if not ride.jaw or not ride.root then error("no jaw or no root") end
    if k.joint then ride.old = v:call("get_padInput"):get_field(b("buttonOnFlags")) or 0; ride.deaf = ride.old & BOOK; mount = nil; shared.riding, shared.ridden = true, ride; L("CHECK on its back"); if k.takes then guarded("speaks", voices.speak, voices.taken[name]) end
        guarded("tame", function()
            local r = e:call("get_cachedRequestSetCollider")
            for _, h in ipairs(k.tame) do local u = r:call("getRequestSetUserData(System.UInt32)", h[1]); if u then u = u:add_ref(); write(u, "DamageTypeBlown", h[2]); if h[3] then write(u, "DmgReactionValue", h[3]) end end end; for id, x in pairs(k.worth or {}) do local u = r:call("getRequestSetUserData(System.UInt32)", id); if u then write(u:add_ref(), "DamageValue", x) end end; join(r, k.file)
            if k.list and k.list.whose ~= e:get_address() then local m = e:call("get_cachedMotion"); k.list.made, k.list.whose = shared.bank(k.list.path), e:get_address(); local n = math.max(m:call("getDynamicMotionBankCount"), 1); m:call("setDynamicMotionBankCount", n + 1); m:call("setDynamicMotionBank", n, k.list.made) end
            if k.rouse then for _, n in ipairs({ "PowerUpParamNormal", "PowerUpParamHard" }) do local u = e:get_field("Em0103Param"):get_field(n):add_ref(); write(u, "PowerUpRate", 1.0); write(u, "PowerUpMotionSpeedRate", 1.0) end end      -- her power-up: no more damage (K: that is balanced), and the pace is ours, whichever way hers would come in
        end); return
    end
    if num(e:get_field("Armor")) == 0 then e:call("setAllBreakCore"); e:call("setAllBreakPartsControlOnly") end      -- V frees it (K); as its own state does it (Em0400ArmorDestruction)
    shared.riding, shared.ridden = true, ride; guarded("strengthen", strengthen, e)
end
-- Its hits for the player would throw him off (K's run of v0.28.1: each of its attacks did, in the very frame of its first hit). The game has a list for that, each HitController its own: whom it leaves alone. TypeEnum: 1 as the one who hits, 2 as the one who is hit,
-- 4 pushing apart. There is one entry for each other, and a new one takes the old one's place: the hold itself (StandardCatch) has put in the 4, and v0.28.2 lost it with a 1 and a 2; so they pushed each other over the floor, and it slid all over the place. All three, then.
local ALONE = 7
local function truce(v, e)
    for _, x in ipairs({ { v, e }, { e, v } }) do
        local hc, go = x[1]:call("get_cachedHitController"), x[2]:call("get_GameObject"); for _, k in ipairs({ 1, 2, 4 }) do if not hc:call("isIgnoreHitObject", go, k) then hc:call("addIgnoreHitObject", go, ALONE); break end end
    end
end
-- The game's finish hits it with a collider of V's own (FinishAttackHit, 33, in frame 88 of 4000/1040): that one has to get through, or it lives on and lies there for good (K, v0.30.0). So back to what the hold had put in
local function spare(v, e) for _, x in ipairs({ { v, e }, { e, v } }) do x[1]:call("get_cachedHitController"):call("addIgnoreHitObject", x[2]:call("get_GameObject"), 4) end end
local function war(v, e)                                 -- it got away alive: as if nothing had been
    for _, x in ipairs({ { v, e }, { e, v } }) do x[1]:call("get_cachedHitController"):call("removeIgnoreHitObject(via.GameObject)", x[2]:call("get_GameObject")) end
end
-- What they are for this frame only. When V leaves the ground, the game starts his fall (PlayerV.notifyTakeOff > BaseMove.Fall): in v0.28.2 that was the third frame of each pounce, and he dropped off. It asks first for NoAutoFall (PlayerStatusTmp), which its own Nightmare ride sets, too.
-- The beast (TempStatus): Fly keeps the game's gravity (Character.checkFall) out of the pounce; and nobody locks on to the one V rides (K)
local HELDSO = 0x2 | 0x20 | 0x800 | 0x1000000000 | 0x400000000000      -- TempStatus of whom she holds: Fly, PressOff, ThinkOff, NoDie, IgnoreReactionDamage
local NOFALL, FLY, NOLOCK = 0x1000000000, 0x2, 0x80000000
local function flag(x, field, bits) local t = x:get_field(b(field)); if t then t:write_qword(0x10, t:read_qword(0x10) | bits) end end
local function status(v, e) flag(v, "playerStatusTmp", NOFALL); flag(e or ride.e, "tempStatus", not e and ACTS[ride.act].flies and (FLY | NOLOCK) or NOLOCK); if ride and ride.prey then flag(ride.prey.e, "tempStatus", HELDSO) end; if ride and not e and ride.k.status then guarded("his status", ride.k.status, ride.e, ride) end end
local held = nil                                         -- the state's VTargetConstraintAction
local function lead(n) if held then pcall(held.set_field, held, "Const", n); if n == 1 then held = nil end end end
local letgo, hold, vault, thrown                          -- further down: whom she holds, and her jump; the one she threw last
local function over(v, why)
    if v and ride.k.joint and why == "off" then leave = { e = ride.e, k = ride.k, hc = ride.hc, jaw = ride.jaw, root = ride.root, t = 0.0, weak = ride.act == "idle", base = ride.base } elseif v and ride.k.takes then lead(1); pcall(v.call, v, "set_drawSelf", true) elseif v and ride.at then off = { n = 0.0, at = ride.at, q = ride.q, e = ride.e } end; local e = ride.e; if ride.prey then guarded("let go", letgo, "DamageCaughtRelease") end; if ride.k.ends then guarded("ends", ride.k.ends, e) end; if ride.fury ~= nil then guarded("calm", function() e:call("get_cachedMotion"):call("set_PlaySpeed", 1.0); e:call("resetPowerTimer") end) end; ride = nil; shared.riding, shared.ridden = false, nil; weaken()
    if v then if why == "off" or why:find("Finish", 1, true) then guarded("spare", spare, v, e) else guarded("war", war, v, e) end end
end

local function set(name, lerp)
    local a = ACTS[name]; local l = layer(ride.e); local p, y = ride.e:call("get_position"), yawOf(quat(ride.e:call("get_rotation")))
    local was, at = ACTS[ride.act], a.from; local fit = a.fits and (a.fits.bank or was[1]) == was[1] and plays(l, was[1], was[2]) and a.fits[was[2]]
    if fit then local f = l:call("get_Frame"); at = fit[#fit][2]; for i = #fit, 2, -1 do if f < fit[i][1] then local p, q = fit[i - 1], fit[i]; at = p[2] + (q[2] - p[2]) * math.max(0.0, f - p[1]) / (q[1] - p[1]) end end end      -- where its own way is the pose he has now
    if (a.round and was.round or a.runs and was.runs) and name ~= ride.act and plays(l, a[1], a[2]) then ride.act, ride.f, ride.from = name, 0.0, y; return end      -- the same dash, for another end: he runs on
    if a.loops then ride.rung = 0 end; if name ~= ride.act or a.hits and not a.loops then      -- the same attack again counts anew, too: else its time runs on and the stick cuts it off at once (the Proto Angelo's until v0.58.0; until v0.62.0 also the Queen's both claws and the Behemoth's rampage, a bar of DT for one frame)
        local was = ACTS[ride.act]; if name ~= ride.act and was.again and ride.f < was.again then ride.did = { ride.act, ride.t + 15.0 } end
        if not ride.k.rouse and a.hits and (was.safe and not was.hits or (ride.warded or 0.0) < (ride.since or 0.0)) then ride.armed = false end      -- the button still held from before an attack or a counter: no guard after it until it is pressed again (K)
        local kind = name == "tongues" and name or (name == "sweepL" or name == "sweepR") and "sweep"
        if kind and ride.lashes then for _, u in ipairs(ride.lashes) do u:set_field("DamageValue", WORTH[kind]); u:set_field("HitDisableTime", REST[kind]); u:set_field("DamageTypeBlown", kind == "tongues" and -1 or 4); u:set_field("HitBackDir", kind == "tongues" and RAGES.draws or 0) end end
        ride.act, ride.f, ride.rung, ride.since = name, fit and at - (a.from or 0.0) or 0.0, 0, ride.t; ride.from = y; if not a.flies then ride.air = nil end; guarded("speaks", voices.move, name)
    end
    if a.soft then lerp = math.max(lerp or 10.0, a.soft) end; if a.blend or ride.was then lerp = math.max(lerp or 10.0, a.blend or ride.was) end; ride.was = a.blend      -- her weakened pose is far from all others
    ride.lerp = lerp or 10.0; l:call("changeMotion", a[1], a[2], at or name == "idle" and not ride.k.joint and ride.his or 0.0, lerp or 10.0, 2, 1); ride.last = -1.0      -- the thrashing goes with V's own loop
end
-- the stick as a way in the world: how far, and which way (degrees), from the camera
local function stick(pad)
    local far = pad:get_field(b("axisMagnitudeL")); local s = pad:get_field(b("axisRaw_L")); if not far or far < TILT or not s then return 0.0, 0.0 end
    local z = sdk.get_primary_camera():call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); local n = math.sqrt(z.x * z.x + z.z * z.z); if n < 1e-3 then return 0.0, 0.0 end
    local ax, az = -z.x / n, -z.z / n                    -- a camera looks along its -Z
    return far, math.deg(math.atan(ax * s.y - az * s.x, az * s.y + ax * s.x)), math.deg(math.atan(s.x, s.y))
end
local function circled()                                 -- as for the page of the poem: 330 degrees one way within 1.5 seconds
    local sum = 0.0; for _, t in ipairs(ride.turns) do sum = sum + t[2] end; return math.abs(sum) >= 330.0
end
local function paused() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") == true end
local function input(v, dt)
    local pad = v:call("get_padInput"); local on = pad:get_field(b("buttonOnFlags"))
    if ride.quiet > 0.0 then ride.quiet = ride.quiet - dt; ride.deaf = ride.deaf | on end; ride.deaf = ride.deaf & on                -- out of the pause menu: what was pressed there counts only once it has been let go (K)
    on = on & ~ride.deaf; local new = on & ~ride.old; ride.old = on
    local far, way, raw = stick(pad); ride.far, ride.way = far, way
    while ride.turns[1] and ride.t - ride.turns[1][1] > 90.0 do table.remove(ride.turns, 1) end
    if far >= 0.5 then if ride.raw then local d = wrap(raw - ride.raw); if math.abs(d) < 150.0 then ride.turns[#ride.turns + 1] = { ride.t, d } end end; ride.raw = raw else ride.raw = nil end
    ride.held = on & CANE ~= 0 and (ride.held or 0.0) + dt or 0.0
    if new & 8 ~= 0 then ride.taunts = true end
    if new & BOOK ~= 0 then ride.warded, ride.armed = ride.t, true end; ride.wards = on & BOOK ~= 0 and ride.armed                          -- the book's button is free while he rides: the guard of those who have one
    local base = yawOf(quat(ride.e:call("get_rotation"))); if ride.k.locks and on & LOCK ~= 0 and (ride.k.sides or ride.act == "windup" or ride.act == "rush") then local o, at = shared.lockTarget(v); if o and at then local p = ride.e:call("get_position"); base = math.deg(math.atan(at.x - p.x, at.z - p.z)) end end      -- in the dash with lock-on a direction is one towards or away from the one it is on, for there he looks where he runs (K, v0.55.0: "pressing and not getting it")
    if ride.k.joint and new & 4 ~= 0 then                -- the button for jumping; on the Behemoth the state asks for it. With lock-on and a direction it is the dodge, as V's own (K): for those who can, to the sides and back
        local rel = wrap(way - yawOf(quat(ride.e:call("get_rotation")))); if ride.k.evades and on & LOCK ~= 0 and far >= 0.5 and math.abs(rel) > SIDE then ride.dodge = { math.abs(rel) > BEHIND and "B" or rel < 0.0 and "R" or "L", ride.t + BUFFER } else ride.leave = true end
    end
    if ride.k.joint and far >= 0.5 and math.abs(wrap(way - base)) > BEHIND and (not ride.k.locks or on & LOCK ~= 0) then ride.backed = ride.t end
    if new & CANE ~= 0 then
        local rel = far > 0.0 and wrap(way - base) or 0.0; local lock = on & LOCK ~= 0; local what
        local front; if ride.k.locks and not lock then rel = 0.0 end; if ride.k.joint then front = far >= 0.5 and math.abs(rel) < SIDE else front = lock and far > 0.0 and (pad:call("isFrontInput", SIDE) == true or math.abs(rel) < SIDE) end; ride.strikes = false
        if ride.k.locks and (not lock or not ride.k.sides and math.abs(rel) > SIDE and math.abs(rel) <= BEHIND) then what = "strike"      -- to a side he has none of his own any more (K, v0.58.2: they "don't feel very deliberate")
        elseif ride.k.joint then what = front and (ride.t - (ride.backed or -99.0) < BACKFRONT and "charge" or "crouch") or math.abs(rel) > BEHIND and "back" or math.abs(rel) > SIDE and "counter" .. (rel < 0.0 and "R" or "L") or "strike"
        elseif not lock then what = "tongues"            -- a direction needs lock-on here, too (K, 2026-12-30: "let's be consistent")
        elseif circled() then what = "rampage"; ride.turns = {}
        elseif front then what = "pounce"
        elseif math.abs(rel) > BEHIND then what = "back" elseif rel < -SIDE then what = "sweepR" elseif rel > SIDE then what = "sweepL" else what = "tongues" end
        -- the same attack again: only a press in the last `buffer` before it may begin anew. It used to wait from the middle of the lashes on (61 of 196), so a second tap gave two more of them up to 2.2 s later (K, v0.63.0: "doubled lash inputs")
        local now = ACTS[ride.act]; ride.press = not (what == ride.act and ride.f < (now.again or now.free) - (ride.k.buffer or BUFFER)) and { what, ride.k.buffer or BUFFER } or nil; ride.tap = { ride.act, ride.f }; ride.strikes = what == "strike"
    elseif ride.press and ride.press[1] ~= ride.act then ride.press[2] = ride.press[2] - dt; if ride.press[2] <= 0.0 then ride.press = nil end end
end
local function wall(yaw, far)
    local WALL = far or ride.k.wall or WALL; local p = ride.e:call("get_position"); local s, c = math.sin(math.rad(yaw)), math.cos(math.rad(yaw)); if hits(p.x, p.y + CHEST, p.z, p.x + s * WALL, p.y + CHEST, p.z + c * WALL) then return true end
    return not ACTS.fall and not hits(p.x + s * LEDGE, p.y + CHEST, p.z + c * LEDGE, p.x + s * LEDGE, p.y - DEEP, p.z + c * LEDGE)      -- one that can't fall keeps off the edge
end
local function edge(v)                                   -- it ran off one: it falls as at the end of its pounce
    if not ACTS.fall then return false end; local p = ride.e:call("get_position"); if ACTS[ride.act].flies or hits(p.x, p.y + CHEST, p.z, p.x, p.y - DROP, p.z) then return false end
    local yaw = yawOf(quat(ride.e:call("get_rotation"))); local s, c, last = math.sin(math.rad(yaw)), math.cos(math.rad(yaw)), FLIGHT[#FLIGHT]; local far = last[2] - FLIGHT[1][2]
    set("fall", 12.0); ride.air = { x = p.x - s * far, y = p.y - last[1], z = p.z - c * far, yaw = yaw, t = (#FLIGHT - 1) * 4.0, ax = p.x, ay = p.y, az = p.z }; status(v); return true
end
-- Whom she turns to (K: she didn't, and hit nothing): the one V is locked on to, else the nearest within 9 m and 80 degrees of where the stick points, or she looks. Yaw to it and how far
local target; do local AIM, WIDE = 9.0, 80.0
function target(v, ahead)                          -- ahead: whatever the stick says
    local p = ride.e:call("get_position"); local function to(q) local x, z = q.x - p.x, q.z - p.z; return math.deg(math.atan(x, z)), math.sqrt(x * x + z * z) end
    if ride.onto and ride.act == "slam" then return to(ride.onto:call("get_position")) end      -- the one that came into the way of his dash
    local o, at = shared.lockTarget(v); if o and at then return to(at) end
    local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); if not list then return nil end
    local way = not ahead and ride.far > 0.0 and ride.way or yawOf(quat(ride.e:call("get_rotation"))); local yaw, best
    for i = 0, list:call("get_Count") - 1 do
        local e = list:call("get_Item", i); if e and e:get_address() ~= ride.e:get_address() then local y, d = to(e:call("get_position")); if d < (best or AIM) and math.abs(wrap(y - way)) < WIDE then yaw, best = y, d end end
    end
    return yaw, best
end end
local function locked(v)                                 -- the one V is locked on to alone
    local o, at = shared.lockTarget(v); if not o or not at then return nil end; local p = ride.e:call("get_position"); local x, z = at.x - p.x, at.z - p.z; return math.deg(math.atan(x, z)), math.sqrt(x * x + z * z)
end
local function aim(v, dt)                                -- before the motions; in an attack to the side: so that she ends up looking at it, whatever the motion turns
    local a = ACTS[ride.act]; local yaw = yawOf(quat(ride.e:call("get_rotation"))); local lock = (ride.old or 0) & LOCK ~= 0
    if a.aims then
        local shy = ride.k.sides and lock and ride.far > 0.0 and math.abs(wrap(ride.way - (ride.from or yaw))) > BEHIND      -- out of her steps back she strikes at whom she looks at, not behind her
        if ride.f >= a.aims then return end; local y; if a.leaps then y = locked(v) elseif a.steers then y = locked(v) or ride.far > 0.0 and ride.way or target(v) else y = target(v, a.ahead or shy) end; if not y and a.astray then y = ride.from + a.astray end; if not y then if ride.far <= 0.0 or a.side or a.ahead or shy then return end; y = ride.way end      -- never with the stick back: she spun round, and then back was in front (K, v0.46.0)
        local off = wrap(y - yaw); if a.side then off = wrap(y - ride.from - a.side); if math.abs(off) > 120.0 and not a.astray then return end; ride.e:call("set_rotation", toQuat(yawed(yaw + off / a.aims * dt))); return end
        local most = (a.most or 4.0) * dt; ride.e:call("set_rotation", toQuat(yawed(yaw + math.max(-most, math.min(most, off)))))
    elseif lock and ride.far <= 0.0 and a.blend then
        local y = target(v); local off = y and wrap(y - yaw) or 0.0; if math.abs(off) > 4.0 then local most = 1.5 * dt; ride.e:call("set_rotation", toQuat(yawed(yaw + math.max(-most, math.min(most, off))))) end
    end
end
-- Jump and press (K: forward). Her root's height in 20/151 from the frame in which she leaves the ground, then the fall of 20/152 (0.5 m a frame); how far she goes is ours, and half as high (K: "more horizontal distance and less vertical"): on to whom V is locked on to, homing until she is at the top, else a long leap the way the stick points
local AIR = { off = 22.0, fall = 0.5, all = 59.0, far = 16.0, leap = 13.0, high = 6.0, pace = 1.2, top = 12.91, { 22, 0.0 }, { 25, 0.64 }, { 30, 4.3 }, { 35, 7.8 }, { 40, 10.62 }, { 45, 12.44 }, { 50, 12.91 }, { 55, 12.36 }, { 58, 11.6 } }
local function height(f) for i = 1, #AIR - 1 do local a, c = AIR[i], AIR[i + 1]; if f < c[1] then return a[2] + (c[2] - a[2]) * math.max(0.0, f - a[1]) / (c[1] - a[1]) end end; return 11.6 - AIR.fall * (f - 58.0) end
local function clear(ax, ay, az, cx, cy, cz)             -- how much of the way is free
    if not hits(ax, ay, az, cx, cy, cz) then return 1.0 end
    local lo, hi = 0.0, 1.0; for _ = 1, 6 do local m = (lo + hi) / 2.0; if hits(ax, ay, az, ax + (cx - ax) * m, ay + (cy - ay) * m, az + (cz - az) * m) then hi = m else lo = m end end; return lo
end
local function spot(v, w)                                -- where she comes down: her chest on him, no wall in between, and ground under it
    local yaw, d = locked(v); if yaw then      -- as seen from where she is by now; what counts is the way from where she left the ground
        local p = ride.e:call("get_position"); local x, z = p.x + math.sin(math.rad(yaw)) * d - w.x, p.z + math.cos(math.rad(yaw)) * d - w.z; yaw, d = math.deg(math.atan(x, z)), math.max(0.0, math.min(AIR.far, math.sqrt(x * x + z * z) - 1.0))
    else yaw, d = ride.far > 0.0 and ride.way or w.yaw, AIR.leap end
    local s, c = math.sin(math.rad(yaw)), math.cos(math.rad(yaw)); local y = w.y + CHEST; d = math.max(0.0, math.min(d, clear(w.x, y, w.z, w.x + s * (d + WALL), y, w.z + c * (d + WALL)) * (d + WALL) - WALL))
    for _, k in ipairs({ 1.0, 0.75, 0.5, 0.25 }) do local x, z = w.x + s * d * k, w.z + c * d * k; if hits(x, y, z, x, w.y - DEEP * 2.0, z) then return x, z end end; return w.x, w.z
end
function vault(dt, v)
    local e = ride.e; local p, f = e:call("get_position"), layer(e):call("get_Frame"); if ride.act == "spring" and f < AIR.off then return end
    if not ride.air then
        ride.air = { x = p.x, y = p.y, z = p.z, yaw = yawOf(quat(e:call("get_rotation"))), t = 0.0, ay = p.y }
        ride.air.k = math.max(0.1, math.min(AIR.high / AIR.top, (clear(p.x, p.y + CHEST, p.z, p.x, p.y + 19.0, p.z) * (19.0 - CHEST) + CHEST - 5.5) / AIR.top))      -- a ceiling: lower
    end
    local w = ride.air; w.t = w.t + dt * AIR.pace; if w.t < 30.0 or not w.tx then w.tx, w.tz = spot(v, w) end
    local go = math.min(1.0, w.t / AIR.all); go = go * go * (3.0 - 2.0 * go); local x, z, y = w.x + (w.tx - w.x) * go, w.z + (w.tz - w.z) * go, w.y + height(AIR.off + w.t) * w.k
    if w.t > 32.0 and y < w.ay and hits(x, w.ay + CHEST, z, x, y, z) then y = w.ay + CHEST - clear(x, w.ay + CHEST, z, x, y, z) * (w.ay + CHEST - y); set("land", 2.0) elseif w.t > 240.0 then set("land", 2.0) end
    w.ay = y; e:call("set_speedY", 0.0); e:call("set_position", Vector3f.new(x, y, z))
end
-- Both claws: one long stride at 130 to 160 takes her 3.6 m on, and they come down 3.7 m before where she then stands, 8 m from where she began. Whoever was nearer she ran into and pushed aside, and he lay beside her (K, v0.49.0). So the stride is as long as it takes for them to come down on him: shorter, on the spot, even
-- back, or somewhat longer. WAY: how far the motion has taken her by then, every 2 frames; until `settled` she goes by where he is
-- (K's Queen; other demons' attacks have tables of their own)
local stride; do local STRIDE = { from = 130, settled = 150.0, claws = 3.7, least = -0.8, most = 1.4, 0.74, 0.77, 0.81, 0.86, 0.98, 1.08, 1.25, 1.47, 1.8, 2.22, 2.72, 3.25, 3.71, 4.04, 4.23, 4.35 }
local function gone(STRIDE, f) local i = math.max(0.0, math.min((f - STRIDE.from) / 2.0, #STRIDE - 1.001)); local k = math.floor(i); return STRIDE[k + 1] + (STRIDE[k + 2] - STRIDE[k + 1]) * (i - k) end
function stride(v)                                 -- after the motions: the game has moved her by its own length, here comes the difference
    local a, l, e = ACTS[ride.act], layer(ride.e), ride.e; local STRIDE = type(a.strides) == "table" and a.strides or STRIDE; local f = plays(l, a[1], a[2]) and l:call("get_Frame") or 0.0; local was = ride.strode; ride.strode = f; if not was or f <= was or f < STRIDE.from then ride.pace = 1.0; return end
    local yaw, n = yawOf(quat(e:call("get_rotation"))), gone(STRIDE, f) - gone(STRIDE, was)
    if f < STRIDE.settled then
        local y, d = target(v, true); local k = 1.0; if y then k = math.max(STRIDE.least, math.min(STRIDE.most, (d * math.cos(math.rad(wrap(y - yaw))) + n - STRIDE.claws) / (STRIDE[#STRIDE] - gone(STRIDE, was)))) end
        if k > 1.0 and wall(yaw) then k = 1.0 elseif k < 0.0 and wall(yaw + 180.0) then k = 0.0 end; ride.pace = k
    end
    local more = (ride.pace - 1.0) * n; if more ~= 0.0 then local p = e:call("get_position"); e:call("set_position", Vector3f.new(p.x + math.sin(math.rad(yaw)) * more, p.y, p.z + math.cos(math.rad(yaw)) * more)) end
    local on = STRIDE.after; if on and f > on.from then local m = (STRIDE.on - 1.0) * (gone(on, f) - gone(on, was)); local p = e:call("get_position"); e:call("set_position", Vector3f.new(p.x + math.sin(math.rad(yaw)) * m, p.y, p.z + math.cos(math.rad(yaw)) * m)) end
    for _, x in ipairs({ STRIDE.from, STRIDE.settled + 4.0 }) do if was < x and f >= x then local y, d = target(v, true); if y then local o = math.rad(wrap(y - yaw)); L("CHECK %s at %d: he is %.1f m ahead, %.1f to the left; stride %.2f", ride.act, x, d * math.cos(o), d * math.sin(o), ride.pace) end end end
end
end
-- The bite (K: the book's button held, as the Proto Angelo's guard; until v0.62.0 V Attack held). By the game her slam is a grab (capture_attack), and whom she has caught she lifts up, bites and throws. She has it for the four players only, so here a demon is put into the state each of them has for being held (DamageCaught: it stays there until somebody
-- takes it out) and into her claws, by the way V goes there when she has him: his hip as seen from her root, and how far he is tilted (em0103_other: 20, 21, 23). It hangs as in Nero's fist (2/3010, each has it), swaying a little, with a jolt at each bite. The game's own hold (CatchManager) isn't used: she has one place for the other
-- one of a hold, and that is V's. At the end of the throw the demon is in its own slam (DamageSlam).
local GRABS = { ["app.Em0000"] = 1, ["app.Em0001"] = 1, ["app.Em0100"] = 1, ["app.Em0101"] = 1, ["app.Em0102"] = 1, ["app.Em0200"] = 1, ["app.Em0201"] = 1, ["app.Em0202"] = 1, ["app.Em0600"] = 1, ["app.Em0601"] = 1, ["app.Em0700"] = 1, ["app.Em0800"] = 1, ["app.Em0801"] = 1 }
local CLAWS, AROUND = 2.7, 2.6                           -- metres before her root where the claws meet, and how far around it she gets hold of somebody
local DANGLES = { { 2, 3010 }, { 2, 3000 } }            -- the pose in which it is held in a fist (Nero's Buster): it hangs still, and we move it. 2/150, "snatched", is the pull of the Wire Snatch: a metre from one frame to the next (K: "spazzes out")
local function meal() return BAR / (3.0 * ride.k.lasts * (ride.tempo or 1.0)) end      -- DT for a bite that goes home: three a second, as much as the ride costs (K)
local WAYS = {                                           -- every so many frames: x y z of the hip, degrees of tilt
    lift  = { 4.0, { 0.14, 1.04, 3.1, -9 }, { -0.06, 1.01, 2.74, 7 }, { -0.03, 1.03, 2.45, 12 }, { 0.04, 1.05, 2.36, 10 }, { 0.04, 1.09, 2.33, 21 }, { 0.06, 1.26, 2.2, 36 }, { 0.09, 1.5, 2.08, 51 }, { 0.07, 1.81, 2.06, 60 }, { 0.03, 2.14, 2.04, 59 }, { -0.02, 2.41, 2.07, 47 }, { -0.05, 2.45, 2.14, 37 },
              { -0.06, 2.47, 2.2, 30 }, { -0.06, 2.47, 2.28, 23 }, { -0.06, 2.46, 2.33, 15 }, { -0.06, 2.45, 2.38, 8 }, { -0.05, 2.44, 2.41, 3 } },
    bite  = { 12.0, { -0.15, 2.5, 2.2, -22 }, { -0.13, 2.56, 2.11, -14 }, { -0.13, 2.56, 2.07, -11 }, { -0.15, 2.55, 2.09, -10 }, { -0.14, 2.52, 2.2, -18 }, { -0.15, 2.5, 2.2, -22 } },
    fling = { 3.0, { -0.13, 2.48, 2.19, -21 }, { 0.04, 2.35, 2.13, -16 }, { 0.11, 2.31, 2.34, -13 }, { 0.13, 2.99, 2.6, -13 }, { -0.01, 4.33, 2.11, -27 }, { -0.1, 5.25, 1.27, -47 }, { -0.11, 5.64, 0.22, -62 }, { -0.08, 5.91, 0.01, -65 }, { -0.04, 5.88, 0.82, -69 }, { 0.0, 5.07, 2.39, -47 }, { -0.03, 2.81, 3.69, 7 }, { -0.13, 0.9, 4.6, 40 } },
}
local LETS_GO, RIOTS = 32.0, { ["app.Em0200"] = true, ["app.Em0201"] = true, ["app.Em0202"] = true, up = 0.45, off = 0.4 }      -- frame of the throw; the lizards, who hang low: up to her mouth, and off it (metres; K: at 0.25 they were in her head)
-- What is to be heard of it (K, 2026-12-30: it "sounds empty without pain vocalizations from the victim"): the demon's own cries, from its own list. As she seizes it, at her bites, as she throws it. Each is heard to its end, and the first bite after that brings the next (K, v0.76.0: "they cut each other off"; until then there was one at every bite, and the one before broke off for it). Those that share a voice in the game share it here
do
-- They come out of her own voice bank, in events of ours (build/build_ride.py, `cries`): from the demon itself, with the game's volumes, they lay 10 to 12 dB under her chewing. There each is as loud as the next, and every recording has an event of its own, so it is known here which one plays and for how long. Name, then the game's requests: seized, bitten, thrown
local EMPUSA, RIOT, ANGELO, FURY = { "empusa", 2196449577, 2196449577, 2196449577 }, { "riot", 876628192, 876628192, 1067511102 }, { "angelo", 3377757620, 1742110750, 3377757620 }, { "fury", 535159938, 2993015624, 535159938 }      -- SND_MOT_EM0100_VO_DAMAGE; EM0200_VO_DAMAGE, _STUN_SCREAM; EM0601_VO_DAMAGE_BIG, _S; EM0800_VO_DAMAGE_M, _S
local CRIES = { ["app.Em0000"] = { "caina", 2368310708, 1566398829, 1566398829 }, ["app.Em0001"] = { "antenora", 2893348911, 3320238467, 2893348911 }, ["app.Em0100"] = EMPUSA, ["app.Em0101"] = EMPUSA, ["app.Em0102"] = EMPUSA, ["app.Em0200"] = RIOT, ["app.Em0201"] = RIOT, ["app.Em0202"] = { "riot2", 876628192, 876628192, 1067511102 },      -- EM0000_VO_SNATCHED, _DMG; EM0001_VO_DAM_TRANS_A, _S
    ["app.Em0600"] = ANGELO, ["app.Em0601"] = ANGELO, ["app.Em0700"] = { "bat", 1503551775, 3795802251, 3827741914 }, ["app.Em0800"] = FURY, ["app.Em0801"] = FURY }      -- EM0700_VO_DMG_M, _S, _L
tune.cries = nil
-- how long each recording is to be heard, in seconds; the build compares them with the recordings
local LASTS = {
    caina = { [2368310708] = { 0.42, 0.45, 0.43, 0.44 }, [1566398829] = { 0.88, 0.53, 0.44, 0.49, 0.52, 0.46, 1.11, 0.48, 0.94 } },
    antenora = { [2893348911] = { 1.19, 0.98 }, [3320238467] = { 0.67, 0.72, 0.81, 0.64 } },
    empusa = { [2196449577] = { 0.57, 0.69, 0.57, 0.83 } },
    riot = { [876628192] = { 2.12, 1.84, 2.08, 1.97, 1.89 }, [1067511102] = { 3.38 } },
    riot2 = { [876628192] = { 1.51, 1.56, 1.81, 1.49 }, [1067511102] = { 3.25 } },
    angelo = { [3377757620] = { 1.73, 1.50, 1.68, 1.71, 1.53 }, [1742110750] = { 0.81, 0.96, 0.79, 0.67, 0.88, 0.72, 0.75 } },
    bat = { [1503551775] = { 1.68, 1.36, 1.56 }, [3795802251] = { 1.41, 1.30, 0.91, 1.18, 1.44 }, [3827741914] = { 3.44, 2.97, 3.39, 2.15 } },
    fury = { [535159938] = { 1.23, 0.96, 0.81, 0.98, 1.33, 0.72, 0.97, 1.59 }, [2993015624] = { 0.62, 0.47, 0.62, 0.48, 0.72, 0.62, 0.92, 0.85, 0.65, 0.47, 0.61, 0.69 } },
}      -- end of LASTS
function voices.cry(p, when)                             -- none while the last one is still to be heard; true: it is said
    local c = CRIES[p.name]; if not c then return true end; if p.t < (p.quiet or 0.0) then return false end
    local r = c[when + 1]; local l = LASTS[c[1]][r]; local i = math.random(#l); if #l > 1 and p.cried == r and i == p.which then i = i % #l + 1 end; p.cried, p.which, p.quiet = r, i, p.t + l[i] * 60.0
    comp(ride.e, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", shared.number(("blake_warks_cry_%s_%.0f_%d"):format(c[1], r, i))); return true
end
end
-- V, as she has seized one (K's pick of what the game has him say): "So hungry for death." and "Now, consume them!", in turn, and not each time (build/add_lines.py gives both an event of their own)
voices.lines = { 443471624, 2811154155 }
function voices.says(v) if math.random(2) == 1 then return end; voices.n = (voices.n or 0) % 2 + 1; comp(v, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", voices.lines[voices.n]) end
-- V, at a move of the demon's: the game's own orders to his familiars, asked for as the game asks, and the bank throws its dice (how often he says nothing: src/ride_voice.lua). There is no cooldown in the game (K: as with Nightmare)
-- Settled (K, 2026-12-31): Pounce "Crush him", "Demolish" (Shadow's) or "Slam it down" (Nightmare's leap); Inverse Impale Shadow's "Pierce", "Pin him to the wall". STAND-INS until his new lines are recorded (HANDOFF, Next, 4): the rest
voices.moves = { ["app.Em0400"] = { pounce = { 3027391565, 4115616020 }, rampage = { 1799503268 } }, ["app.Em0103"] = { claws = { 1153793146 }, charge = { 428266469 } } }
voices.taken = { ["app.Em0103"] = 3083489563, ["app.Em0601"] = "blake_warks_line_inside_776915667_request" }      -- as he gets on her; as he is in him, after the game's "Keep struggling" outside: out of the armour
function voices.speak(id) comp(getV(), "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", type(id) == "string" and shared.number(id) or id) end
function voices.move(name) local m = voices.moves[ride.k.name]; m = m and m[name]; if m then voices.speak(m[math.random(#m)]) end end
local GOTO = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local function order(p, state, blend) p.e:call(GOTO, sdk.create_managed_string((p.other and "Damage." or "Damages.") .. state), 0, 0.0, blend or 0.0, 1, 0, true, true, false, 0) end
local function hpOf(e) return e:call("get_cachedHitController"):call("get_hitPoint") or -1.0 end
-- Without a hold of the game's the state is over at once, unless it knows what to do once its motion ends (DamageCaught.update looks at caughtReleaseActionName; K, v0.46.0: it fell out after 3 frames, and its landing fought with our motion). The motion never ends here
local function grip(p, blend) p.e:call("set_caughtReleaseActionName", sdk.create_managed_string((p.other and "Damage." or "Damages.") .. "DamageCaughtRelease")); order(p, "DamageCaught", blend) end
local function seize(v)                                  -- the nearest one between her claws
    local p, yaw = ride.e:call("get_position"), math.rad(yawOf(quat(ride.e:call("get_rotation")))); local x, z = p.x + math.sin(yaw) * CLAWS, p.z + math.cos(yaw) * CLAWS
    local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); if not list then return false end; local best, near
    for i = 0, list:call("get_Count") - 1 do
        local e = list:call("get_Item", i); if e and e:get_address() ~= ride.e:get_address() and GRABS[e:get_type_definition():get_full_name()] then
            local q = e:call("get_position"); local d = math.sqrt((q.x - x) ^ 2 + (q.z - z) ^ 2); if d < (near or AROUND) and math.abs(q.y - p.y) < 3.0 then best, near = e, d end
        end
    end
    if not best then return false end
    ride.prey = { e = best:add_ref(), hc = best:call("get_cachedHitController"):get_address(), hip = best:call("get_GameObject"):call("get_Transform"):call("getJointByName", "Hip"), name = best:get_type_definition():get_full_name(), t = 0.0, from = vec(best:call("get_position")), hp = hpOf(best) }
    guarded("cry", voices.cry, ride.prey, 1); guarded("says", voices.says, v); grip(ride.prey, 4.0); L("CHECK seized %s, %.1f m off her claws, %.0f health", ride.prey.name, near, ride.prey.hp); return true
end
function letgo(state)
    local p = ride.prey; ride.prey = nil; p.e:call("set_rotation", toQuat(yawed(yawOf(quat(p.e:call("get_rotation")))))); p.e:call("set_caughtReleaseActionName", nil); order(p, state)
    local l = layer(p.e); l:call("set_Speed", 1.0); L("CHECK let go of %s after %.0f frames: %s, health %.0f > %.0f; moved by others %.2f m in the lift, %.2f in the bite, %.2f in the throw, other motions %d times", p.name, p.t, state, p.hp, hpOf(p.e), p.off and p.off.lift or 0.0, p.off and p.off.bite or 0.0, p.off and p.off.fling or 0.0, p.odd or 0); thrown = { p = p, t = 0.0 }
end
function hold(dt)                                        -- after the motions, every frame
    local p, act = ride.prey, WAYS[ride.act]; if not act then letgo("DamageCaughtRelease"); return end; p.t = p.t + dt
    local f = layer(ride.e):call("get_Frame"); if ride.act == "fling" and f >= LETS_GO then letgo("DamageSlam"); return end
    if ride.act == "fling" and f >= 9.0 and not p.wailed then p.wailed = guarded("cry", voices.cry, p, 3) ~= false end      -- as he goes up
    if ride.act == "bite" then local now = hpOf(p.e); if now < (p.left or now) then local v = getV(); if v then v:call("addDevilTriggerGauge", meal(), 1, false) end end; p.left = now end
    local n = node(p.e); p.last = (p.last or 0.0) + dt
    if p.last > 3.0 and (not n:find("DamageCaught", 1, true) or n:find("Release", 1, true)) then
        p.last = 0.0; p.tries = (p.tries or 0) + 1; if n:sub(1, 8) ~= "Damages." and n:sub(1, 7) ~= "Damage." then p.other = not p.other else p.other = n:sub(1, 7) == "Damage." end      -- two of them have another name for that branch
        grip(p); if p.tries <= 3 then L("CHECK not held: %s; asked for %s", n, p.other and "Damage" or "Damages") end
    end
    if not p.pose then for _, x in ipairs(DANGLES) do if not p.pose and p.e:call("get_cachedMotion"):call("hasMotion", x[1], x[2]) then p.pose = x end end; p.pose = p.pose or { l0 = true }; L("CHECK hangs by %s", tostring(p.pose[2])) end
    local l = layer(p.e); if p.pose[2] then if not plays(l, p.pose[1], p.pose[2]) then p.odd = (p.odd or -1) + 1; l:call("changeMotion", p.pose[1], p.pose[2], 0.0, 0.0, 2, 1) else l:call("set_Frame", 0.0) end end; l:call("set_Speed", 0.01)      -- one frame long with most of them, and at its end he would be let go; the game's own Hold plays it at 0.01, too
    local i = math.max(0.0, math.min(f / act[1], #act - 2.001)); local k = math.floor(i); local a, c = act[k + 2], act[k + 3]; k = i - k; local w = {}; for j = 1, 4 do w[j] = a[j] + (c[j] - a[j]) * k end
    local g, her = vec(ride.e:call("get_position")), yawed(yawOf(quat(ride.e:call("get_rotation"))))
    if ride.act == "fling" and not p.room then local o = turned(her, { 0.0, 0.0, 6.0 }); p.room = clear(g[1], g[2] + CHEST, g[3], g[1] + o[1], g[2] + CHEST, g[3] + o[3]) * 6.0 - 0.7 end; if p.room then w[3] = math.min(w[3], math.max(1.0, p.room)) end      -- not into a wall
    -- The Riots hang folded over their hips, their chests 0.3 m further back and lower than the others': they didn't reach her mouth (K). So they are held higher and further out, from the lift on until she throws (kit hangs.py)
    if RIOTS[p.name] then local on = ride.act == "lift" and math.max(0.0, math.min(1.0, (f - 20.0) / 40.0)) or ride.act == "fling" and math.max(0.0, 1.0 - f / 9.0) or 1.0; w[2], w[3] = w[2] + RIOTS.up * on, w[3] + RIOTS.off * on end
    w[4] = w[4] + 4.0 * math.sin(p.t / 20.0); if ride.act == "bite" then local jolt = math.exp(-(f % 20.0) / 5.0); w[2], w[3], w[4] = w[2] + 0.06 * jolt, w[3] - 0.14 * jolt, w[4] - 11.0 * jolt end      -- she pulls him to her mouth
    local t = math.rad(w[4]) / 2.0; local q = mul(mul(her, { math.sin(t), 0.0, 0.0, math.cos(t) }), { 0.0, 1.0, 0.0, 0.0 })      -- he faces her
    local at, off = vec(p.e:call("get_position")), { 0.0, 1.0, 0.0 }; if p.hip then local h = vec(p.hip:call("get_Position")); off = turned(inverse(quat(p.e:call("get_rotation"))), { h[1] - at[1], h[2] - at[2], h[3] - at[3] }) end
    if math.abs(off[1]) + math.abs(off[2]) + math.abs(off[3]) > 5.0 then off = { 0.0, 1.0, 0.0 } end
    local o, r = turned(her, w), turned(q, off); local s = math.min(1.0, p.t / 12.0); local to = {}; for j = 1, 3 do to[j] = p.from[j] + (g[j] + o[j] - r[j] - p.from[j]) * s end
    if p.put then p.off = p.off or {}; p.off[ride.act] = math.max(p.off[ride.act] or 0.0, math.abs(at[1] - p.put[1]) + math.abs(at[2] - p.put[2]) + math.abs(at[3] - p.put[3])) end; p.put = to      -- CHECK: does anybody else move it in between
    p.e:call("set_speedY", 0.0); p.e:call("set_position", Vector3f.new(to[1], to[2], to[3])); p.e:call("set_rotation", toQuat(q))
end
local function watch()                                   -- CHECK: what becomes of it; and nobody stays in the state of being held
    local x = thrown; x.t = x.t + 1.0; if not x.dead and hpOf(x.p.e) <= 0.0 then x.dead = true; if ride and ride.k.rouse then L("CHECK her bite has killed %s", x.p.name); guarded("rouse", ride.k.rouse, ride.e) end end; local n = node(x.p.e); if x.t == 4.0 or x.t == 45.0 then L("CHECK %s, %.0f frames later: %s, health %.0f", x.p.name, x.t, n, hpOf(x.p.e)) end
    if x.t == 20.0 and n:find("DamageCaught", 1, true) and not n:find("Release", 1, true) then order(x.p, "DamageCaughtRelease") end
    x.p.t = x.p.t + 1.0; if x.p.wailed == false and ride and ride.k == QUEEN then x.p.wailed = guarded("cry", voices.cry, x.p, 3) ~= false end      -- his last cry at the bite was still to be heard as he flew up: now, if it isn't too late
    if x.t > 45.0 then thrown = nil end
end
local function chew()
    local wc = comp(ride.e, "via.wwise.WwiseContainer")
    local c, h = vec(sdk.get_primary_camera():call("get_GameObject"):call("get_Transform"):call("get_Position")), vec(ride.e:call("get_position")); local d = { h[1] - c[1], h[2] + 3.0 - c[2], h[3] - c[3] }; local n = math.max(0.1, math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])); local k = math.min(1.0, EAR / n)
    for _ = 1, CHEWS do wc:call("trigger(System.UInt32, via.vec3)", CHEW, Vector3f.new(c[1] + d[1] * k, c[2] + d[2] * k, c[3] + d[3] * k)) end
end
-- What the table of her acts can't say. True: decided for this frame
local function special(v, a, l, yaw, rel)
    local act = ride.act; local mine = plays(l, a[1], a[2]); local f = mine and l:call("get_Frame") or 0.0; local on, stop = ride.held > 0.0, ride.dry or ride.leave
    if ride.warded and ride.warded ~= ride.eaten and (ride.wards or ride.t - ride.warded < ride.k.buffer) then      -- the book's button: out of the wind-up of a claw, or as soon as she can; once for each press
        if act == "slam" and ride.f < a.aims then ride.act, ride.eaten = "grab", ride.warded elseif (act == "clawR" or act == "clawL" or act == "farR" or act == "farL") and ride.f < a.aims and ride.f >= 0.7 * (ride.lerp or 0.0) or ride.f >= a.free then ride.eaten, ride.press = ride.warded, nil; set("grab", 10.0); return true end
    end
    if ride.press and ride.press[1] == "crouch" and a.plants and not stop and not ride.prey and f >= a.plants[1] and f <= a.plants[2] then ride.press = nil; set("crouch", 8.0); return true end
    if act ~= "bite" then ride.chewed = nil end
    if act == "grab" and f >= 38.0 and f <= 46.0 and not ride.prey and seize(v) then set("lift", 8.0); return true
    elseif act == "lift" and f >= 60.0 then set("bite", 8.0); return true
    elseif act == "bite" and math.floor(f / 20.0) ~= ride.chewed then ride.chewed = math.floor(f / 20.0); guarded("chew", chew); if ride.prey then guarded("cry", voices.cry, ride.prey, 2) end
    elseif act == "bite" and ride.prey and hpOf(ride.prey.e) <= 1.0 then set("fling", 6.0); return true      -- nothing left of him (K)
    elseif act == "bite" and ride.f >= 45.0 and (not ride.wards or stop or ride.f >= 235.0) then set("fling", 4.0); return true
    elseif act == "rake" and (wall(yaw) or f >= 56.0 and (not on or stop or ride.f >= 230.0)) then set("slam", 8.0); return true
    elseif not ride.press and (a.sides or not a.held and ride.f >= math.max(a.free, 0.7 * (ride.lerp or 0.0))) then      -- also right out of an attack: she began to run for one frame first, and out of that the step snapped
        local to = ride.far > 0.0 and (ride.old or 0) & LOCK ~= 0 and (locked(v) or yaw); local d = to and wrap(ride.way - to) or 0.0; local off, was = math.abs(d), a.sides; local still = was and ride.f < 0.7 * (ride.lerp or 0.0)
        local way = to and (off > (was == "B" and 125.0 or was and 145.0 or BEHIND) and "B" or off > (was and was ~= "B" and 35.0 or SIDE) and (d < 0.0 and "R" or "L")) or nil; local blocked = way and wall(way == "B" and yaw + 180.0 or ride.way)
        if way and not blocked and ride.e:call("get_cachedMotion"):call("hasMotion(System.UInt32, System.UInt32)", QUEEN.list.bank, 1) == true then
            local g = QUEEN.gaits[way]; local x = ACTS["step" .. way]; x.speed = g[4]; ACTS["land" .. way].speed = x.speed
            if was ~= way or a[2] ~= g[1] then if still then return true end; x[2] = g[1]; set("step" .. way, 12.0)
            elseif not mine then set(act, 0.0) elseif f >= g[2] then l:call("changeMotion", a[1], a[2], g[3] + f - g[2], 0.0, 2, 1); ride.last = -1.0 end; return true
        elseif was and (way or ride.far <= 0.0) then if not still then set("land" .. was, 6.0) end; return true end
    end
    return false
end
local helps = { set = set, wall = wall, plays = plays, target = target, wrap = wrap, has = function(bank, id) return ride.e:call("get_cachedMotion"):call("hasMotion(System.UInt32, System.UInt32)", bank, id) == true end }      -- for the demons with a file of their own
function helps.inway(yaw, reach, wide)                   -- who is right before him, on his way: so far ahead at most, so far to a side
    local p, a = ride.e:call("get_position"), math.rad(yaw); local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); local best, near = nil, reach
    for i = 0, (list and list:call("get_Count") or 0) - 1 do
        local e = list:call("get_Item", i); if e and e:get_address() ~= ride.e:get_address() then
            local q = e:call("get_position"); local x, z = q.x - p.x, q.z - p.z; local on, off = x * math.sin(a) + z * math.cos(a), x * math.cos(a) - z * math.sin(a); if on > 0.0 and on < near and math.abs(off) < wide and math.abs(q.y - p.y) < 2.5 then best, near = e, on end
        end
    end
    return best
end
function helps.face(to, most) local y = yawOf(quat(ride.e:call("get_rotation"))); most = most * (ride.dt or 1.0); ride.e:call("set_rotation", toQuat(yawed(y + math.max(-most, math.min(most, wrap(to - y)))))) end
-- Backwards, for those who have it (`backs`: how far behind the root a wall stops it, its tail reaches 4.3 m). True: something new has begun; "on": the stick has nothing more to say
function helps.backs(v, a, yaw, early)
    if a.held then return false end; local to = (ride.old or 0) & LOCK ~= 0 and (locked(v) or yaw); local away = to and ride.far > 0.0 and math.abs(wrap(ride.way - to)) > (a.backs and 100.0 or 120.0)
    if away and not wall(yaw + 180.0, ride.k.backs) then
        if a.backs or early then return "on" end; set(a.fast and ride.act ~= "windup" and "stop" or "recoil", a.fast and 8.0 or 14.0); return true      -- out of the rush it brakes first
    elseif a.backs and (away or ride.far <= 0.0 or wall(ride.way)) then if early then return "on" end; set(away and "idle" or "rest", away and 18.0 or 14.0); return true end      -- its way out of it takes it 1.7 m further: not against a wall
    return away and "on" or false      -- its back to the wall: it stands
end
local function choose(v)                                 -- what comes next, once something may
    local a, l = ACTS[ride.act], layer(ride.e); local yaw = yawOf(quat(ride.e:call("get_rotation"))); local rel = ride.far > 0.0 and wrap(ride.way - yaw) or 0.0
    if ride.k.special then if ride.k.special(helps, ride, v, a, l, yaw, rel) then return end; a = ACTS[ride.act] elseif ride.k.joint and special(v, a, l, yaw, rel) then return end
    if ride.f >= a.free then
        local press = ride.press; if press and press[1] == ride.act and a.again and ride.f < a.again then return end      -- it waits, and so does everything else
        if press and not (ride.did and ride.did[1] == press[1] and ride.t < ride.did[2]) then                                   -- nor by way of a step or two
            ride.press = nil; if press[1] == "rampage" or press[1] == "charge" then
                local dt = v:call("get_devilTriggerGauge"); if dt >= RAMPAGE then v:call("addDevilTriggerGauge", -RAMPAGE, 1, false) else shared.refuse(dt, 1); press = nil end
            end
            if press and ride.k.joint then
                local x = press[1]; if ride.k.pick then x = ride.k.pick(helps, ride, v, x) elseif x == "back" then x = ride.k.behind elseif x == "strike" then
                    local no = ride.k.after[ride.act] or 1; local _, d = target(v); x = no == 3 and ride.k.last or (d and d > ride.k.far and ride.k.long or ride.k.near)[no]
                end
                set(x, 10.0); return
            elseif press then set(press[1], 10.0); return end
        end
        local early = ride.k.smooth and ride.f < 0.7 * (ride.lerp or 0.0); if early and not ride.k.walls then a = {} end      -- the stick waits for a blend that is still going on: the game blends out of one motion only, and what was fading before it would be gone at once
        if a.goes and wall(yaw) and not (a.starts and ride.far > 0.0 and not wall(ride.way)) then set(a.fast and ride.act ~= "windup" and "crash" or "halt", 6.0); return end
        local back = ride.k.backs and helps.backs(v, a, yaw, early); if back == true then return end; if early or back then a = {} end; local want = ride.far <= 0.0 and "none" or ride.far >= FULL and "fast" or "slow"
        if want == "none" then
            if a.goes then set(a.fast and ride.act ~= "windup" and "stop" or "halt", 12.0) end
        elseif ride.act == "rush" and ACTS.right and not back and math.abs(rel) > SHARP then set(rel < 0.0 and "right" or "left", 8.0); return
        elseif a[1] and not a.held and ride.f >= (a.walks or 0.0) and not wall(ride.way) then
            if want == "fast" and not a.fast then set("windup", 15.0); return elseif want == "slow" and (not a.goes or a.fast) then set(a.fast and "run" or "walk", 15.0); return end
        end
    end
    a = ACTS[ride.act]; if a.settles and ride.f >= a.settles and not (a.fades and ride.press) then set(a.next, a.ease or 20.0); return end
    local f, e = l:call("get_Frame"), l:call("get_EndFrame")
    if not plays(l, a[1], a[2]) then set(ride.act, 0.0); return end      -- somebody else's
    local done = e > 0.0 and (f >= e - 1.0 or f >= e - 3.0 and f == ride.last); ride.last = f
    if a.round and f >= a.round[2] then l:call("changeMotion", a[1], a[2], a.round[1] + f - a.round[2], 6.0, 2, 1); ride.last = -1.0
    elseif done and a.loops then set(ride.act, 2.0) elseif done and a.next then set(a.next, a.next == "idle" and 15.0 or 4.0) end
end
local function pay(v, dt)
    if ride.t <= 60.0 * ride.k.lasts or ride.ending then return end      -- the bar for getting on lasts as long as any other
    local has, cost = v:call("get_devilTriggerGauge"), dt * BAR / (60.0 * ride.k.lasts)
    if has > cost then
        v:call("addDevilTriggerGauge", -cost, 1, false); ride.dry = false
    elseif ACTS[ride.act].free > 1e6 then ride.dry = true      -- the rush, the bite: they end first
    elseif not ACTS[ride.act].flies and not (ACTS[ride.act].hits and ride.f < ACTS[ride.act].free) then ride.ending = "no DT left" end
end

-- The time since the last step, in frames of 1/60 s. In the first run the ride did nothing for 24 seconds: not told why yet, but nothing but deltaSec can hold it up; where that says nothing goes by, V's own motion tells
local function ticks(v, r)
    local ride = r or ride; local raw = (v:call("get_deltaSec") or 0.0) * 60.0; local now = os.clock(); local real = (now - (ride.clock or now)) * 60.0; ride.clock = now
    local f = layer(v):call("get_Frame"); local moved = f ~= ride.seen; ride.seen = f
    return math.min(raw > 0.0 and raw or moved and real or 0.0, 4.0)
end
local function abide(l)                                  -- V's pose, over and over: at its end the state would let him go
    if not plays(l, OURS, STANDS) then l:call("changeMotion", OURS, STANDS, 0.0, 8.0, 2, 1) elseif l:call("get_Frame") >= 92.0 then l:call("changeMotion", OURS, STANDS, l:call("get_Frame") - 92.0, 0.0, 2, 1); l:call("set_Speed", SLOW) else l:call("set_Speed", SLOW) end
end
-- Before the motions: what it plays, and V's loop under all of it
local function step(v)
    local n, k = node(v), ride.k; local at = k.state or LOOP; if n:sub(1, #at) ~= at then L("CHECK thrown off: %s", n); over(v, n); return end
    local dt = ticks(v); ride.dt = dt; if dt <= 0.0 then return end
    if k.rouse then guarded("fury", function() local on = ride.e:call("get_isPowerUp") == true; if on or ride.fury then if on ~= ride.fury then L("CHECK powered up: %s", tostring(on)) end; ride.fury = on end end) end
    local pace = k.haste or ride.fury and k.fury; local function haste() return pace and not ACTS[ride.act].calm and pace or 1.0 end      -- how much faster he is than his motions; the frames in the table are those of the motions
    ride.t, ride.f = ride.t + dt, ride.f + dt * haste() * (ride.slack or 1.0); truce(v, ride.e); pay(v, dt); status(v)
    local l = layer(v)
    if k.joint then
        if (ride.ending or ride.leave) and not ride.prey and not ACTS[ride.act].flies then L("CHECK off: %s", ride.ending or "the button"); over(v, "off"); return end
        abide(l)
    elseif ride.ending then if n:sub(-7) ~= ".Normal" and plays(l, BANK, HIS) then l:call("set_Frame", l:call("get_EndFrame") - 1.0) end; return
    elseif not plays(l, BANK, HIS) then l:call("changeMotion", BANK, HIS, ride.his, 0.0, 2, 1) end      -- the state wants a swing for the stick to a side
    if ride.bounced then guarded("bounce", helps.bounce, v) end
    input(v, dt); if not edge(v) then choose(v) end; dt = dt * haste(); if k.joint or ACTS[ride.act].aims then aim(v, dt) end; ride.tempo = haste(); if k.haste or ride.fury ~= nil then ride.e:call("get_cachedMotion"):call("set_PlaySpeed", ride.tempo) end
    local rings = ACTS[ride.act].rings; if type(rings) == "function" then rings = rings() end; if rings and plays(layer(ride.e), ACTS[ride.act][1], ACTS[ride.act][2]) then      -- sounds of his own for a motion that isn't: the other demon's aren't loaded
        local f = layer(ride.e):call("get_Frame"); for i, x in ipairs(rings) do if f >= x[1] and (ride.rung or 0) < i then ride.rung = i; guarded("ring", function() local w = comp(x[3] and v or ride.e, "via.wwise.WwiseContainer"); if x[4] then w:call("seekTrigger(System.UInt32, System.Single)", x[2], x[4]) else w:call("trigger(System.UInt32)", x[2]) end end) end end      -- the third: from V's own list; the fourth: from so many ms on
    end
    if ride.k.marks then local a = ACTS[ride.act]; guarded("marks", ride.k.marks, ride, a, plays(layer(ride.e), a[1], a[2]) and layer(ride.e):call("get_Frame") or nil) end
    local a = ACTS[ride.act]; ride.slack = nil
    if a.fades and not ride.press and ride.f > a.fades[1] then ride.slack = 1.0 + (a.fades[2] - 1.0) * math.min(1.0, (ride.f - a.fades[1]) / (a.settles - a.fades[1])); layer(ride.e):call("set_Speed", ride.slack)      -- nobody goes on with it: it runs out
    elseif a.speed then layer(ride.e):call("set_Speed", a.speed) elseif a.speeds then local le = layer(ride.e); local f, sp = le:call("get_Frame"), 1.0; for _, x in ipairs(a.speeds) do if f >= x[1] then sp = x[2] end end; le:call("set_Speed", sp) elseif k.joint then layer(ride.e):call("set_Speed", 1.0) end      -- a layer keeps its speed over a change of motion (K, v0.43.0: V went through the execution at 0.4)
    if a.speeds and a.aims and not (ride.paced or {})[ride.act] and ride.f >= 20.0 and plays(layer(ride.e), a[1], a[2]) then ride.paced = ride.paced or {}; ride.paced[ride.act] = true; local t, x = 0.0, 0.0; while t < ride.f do local s = 1.0; for _, y in ipairs(a.speeds) do if x >= y[1] then s = y[2] end end; x, t = x + s, t + 1.0 end
        guarded("pace", function() L("CHECK pace: %s, frame %.0f after %.0f ticks, by the table %.0f; her rate %.2f", ride.act, layer(ride.e):call("get_Frame"), ride.f, x, ride.e:call("get_cachedWorkRate"):call("get_Rate")) end) end      -- does the game's own pace (track WorkRateSpeed) come on top of ours? Goes once K's log has said it
    if a.faces then local y = target(v, true); if y then local yaw = yawOf(quat(ride.e:call("get_rotation"))); local most = a.faces * dt; ride.e:call("set_rotation", toQuat(yawed(yaw + math.max(-most, math.min(most, wrap(y - yaw)))))) end end
    if a.turns and ride.far > 0.0 and ride.f < (a.till or 1e9) then
        local q = quat(ride.e:call("get_rotation")); local yaw = yawOf(q); local most = a.turns * dt; local way = ride.way; ride.e:call("set_rotation", toQuat(yawed(yaw + math.max(-most, math.min(most, wrap(way - yaw))))))
    end
end
-- After the motions: the pounce along its way, then V on its jaw
local function fly(dt, v)
    local e = ride.e; local p = e:call("get_position"); local f = layer(e):call("get_Frame")
    if ride.act == "pounce" and f < FLIES then return end
    if not ride.air then ride.air = { x = p.x, y = p.y, z = p.z, yaw = yawOf(quat(e:call("get_rotation"))), t = 0.0, ax = p.x, ay = p.y, az = p.z }
        local _, d = locked(v); if d then ride.air.k = math.max(0.25, math.min(1.0, (d - 2.0) / (FLIGHT[#FLIGHT][2] - FLIGHT[1][2]))) end end      -- as far as the one V is locked on to, as the Queen's: its own 13 m went over whoever was nearer. The shock is round a point 2 m before it
    local w = ride.air; w.t = w.t + dt; local i = w.t / 4.0; local n = #FLIGHT; local up, ahead
    if i < n - 1 then local k = math.floor(i); local a, c = FLIGHT[k + 1], FLIGHT[k + 2]; up, ahead = a[1] + (c[1] - a[1]) * (i - k), a[2] + (c[2] - a[2]) * (i - k)
    else local more = i - (n - 1); up, ahead = FLIGHT[n][1] - 1.17 * more, FLIGHT[n][2] + 0.62 * more end
    ahead = (ahead - FLIGHT[1][2]) * (w.k or 1.0); local s, c = math.sin(math.rad(w.yaw)), math.cos(math.rad(w.yaw)); local x, y, z = w.x + s * ahead, w.y + up, w.z + c * ahead
    if w.stopped or hits(w.ax, w.ay + CHEST, w.az, x + s * WALL, y + CHEST, z + c * WALL) then w.stopped = true; x, z = w.ax, w.az end
    if w.t > 28.0 and y < w.ay and hits(x, w.ay + CHEST, z, x, y, z) then
        local lo, hi = y, w.ay + CHEST; for _ = 1, 7 do local m = (lo + hi) / 2.0; if hits(x, w.ay + CHEST, z, x, m, z) then lo = m else hi = m end end; y = lo; set("landing", 4.0)
    elseif w.t > 240.0 then set("landing", 4.0) end
    w.ax, w.ay, w.az = x, y, z; e:call("set_speedY", 0.0); e:call("set_position", Vector3f.new(x, y, z))
end
local function row(t, i)                                 -- between two of a table's: place, rotation
    i = math.max(0.0, math.min(i, #t - 1.001)); local k = math.floor(i); local a, c = t[k + 1], t[k + 2]; k = i - k
    return { a[1] + (c[1] - a[1]) * k, a[2] + (c[2] - a[2]) * k, a[3] + (c[3] - a[3]) * k }, mixed({ a[4], a[5], a[6], a[7] }, { c[4], c[5], c[6], c[7] }, k)
end
local function deckOf(x)                                 -- the point under his feet and how he is turned: it goes with her abdomen and leans half as far
    local jp, jq = vec(x.jaw:call("get_Position")), quat(x.jaw:call("get_Rotation")); local d = x.k.deck; local o = turned(jq, d)
    return { jp[1] + o[1], jp[2] + o[2], jp[3] + o[3] }, mixed(yawed(yawOf(quat(x.e:call("get_rotation")))), mul(jq, { d[4], d[5], d[6], d[7] }), LEAN)
end
local function feet(f) local i = math.max(0.0, math.min((f - 80.0) / 2.0, #FEET - 1.001)); local k = math.floor(i); local a, c = FEET[k + 1], FEET[k + 2]; k = i - k; return { a[1] + (c[1] - a[1]) * k, a[2] + (c[2] - a[2]) * k, a[3] + (c[3] - a[3]) * k } end
local function put(x, v, rp, rq)                          -- V so that his joint root is there
    local lq, lp = quat(x.root:call("get_LocalRotation")), vec(x.root:call("get_LocalPosition")); local gq = mul(rq, inverse(lq)); local d = turned(gq, lp); x.at, x.q = { rp[1] - d[1], rp[2] - d[2], rp[3] - d[3] }, gq
    v:call("set_position", Vector3f.new(x.at[1], x.at[2], x.at[3])); v:call("set_rotation", toQuat(gq))
end
local function pin(x, rp, rq)                             -- the demon so that his joint root is there: a motion of a finish has him metres off his own place, others don't, and between two of them that place goes over from the one to the other
    local lq, lp = quat(x.base:call("get_LocalRotation")), vec(x.base:call("get_LocalPosition")); local gq = mul(rq, inverse(lq)); local d = turned(gq, lp); x.e:call("set_position", Vector3f.new(rp[1] - d[1], rp[2] - d[2], rp[3] - d[3])); x.e:call("set_rotation", toQuat(gq))
end
local function inside(x, v) v:call("set_position", x.e:call("get_position")); v:call("set_rotation", toQuat(yawed(yawOf(quat(x.e:call("get_rotation")))))) end      -- V, unseen, where the demon is
local function stand(x, v, f) local p, q = deckOf(x); local o = turned(q, feet(f)); put(x, v, { p[1] - o[1], p[2] - o[2], p[3] - o[3] }, q) end
local function seat(v)
    if ride.k.takes then inside(ride, v); return elseif ride.k.joint then stand(ride, v, 120.0); return end
    local l = layer(v); if not plays(l, BANK, HIS) then return end; ride.his = l:call("get_Frame")
    local p, q = row(SEAT, ride.his / 2.0); local jp, jq = vec(ride.jaw:call("get_Position")), quat(ride.jaw:call("get_Rotation"))
    local o = turned(jq, p); local rq, rp = mul(jq, q), { jp[1] + o[1], jp[2] + o[2], jp[3] + o[3] }      -- where his joint root belongs
    local lq, lp = quat(ride.root:call("get_LocalRotation")), vec(ride.root:call("get_LocalPosition"))      -- and what it is off himself
    local gq = mul(rq, inverse(lq)); local d = turned(gq, lp); local at = { rp[1] - d[1], rp[2] - d[2], rp[3] - d[3] }
    ride.w = math.max(0.0, math.min(1.0, ride.w + (ride.act == "idle" and -1.0 / 15.0 or 1.0 / 6.0) * (ride.dt or 0.0))); if ride.w <= 0.0 then ride.at = nil; return end      -- while it thrashes the game has him right
    local k2, g, h = ride.w, vec(v:call("get_position")), quat(v:call("get_rotation")); for i = 1, 3 do at[i] = g[i] + (at[i] - g[i]) * k2 end; gq = mixed(h, gq, k2)
    ride.at, ride.q = at, gq; v:call("set_position", Vector3f.new(at[1], at[2], at[3])); v:call("set_rotation", toQuat(gq))
end
-- Up on another demon: V is in the game's own finish of that demon all the time (its state plays 4000/1000), and our motions stand in for it until the end. She bows, he leaps on her back, and she rises with him.
-- From afar the game lets him vanish and come up at her (WarpToFinish): then he appears where the leap is right, on the side he comes from, though not before her, where her head is
local WAIT, UP, THERE = 40, 42.0, 76.0                   -- frames the state may take to begin; between these of the leap he goes over from his way to hers
local REACH, ASIDE = 2.6, 75.0                           -- metres from her back at which he appears; at least so many degrees off her nose
local function shown(v, on) v:call("get_GameObject"):call("set_DrawSelf", on) end
-- Into one of them (K: V's finish on Vergil, in which he takes him in his arms and runs the cane through both, only that it is V who dissolves). All of the game's finish on an Angelo until he is on his knees; from there V's part is ours. Then V is gone, with his cane and book (set_drawSelf, as the game does it), and the demon gets up
-- The look of V's teleport is that of his finish on Cavaliere Angelo (K; em5501_todome 1000): gone at 160, a lavender shape of him stays for 35 frames, and nothing else. Sounds: that finish's (numbers: murmur3 of the names SND_MOT_PL0200_..., all in the list he always has)
local fx = {}; do local SOUNDS = { stick = 3557869419, particles = 2180278118, stab = 3512579513, warpin = 806712295, trickin = 1698129498, warpout = 3027756685, trickout = 1954977333 }      -- FINISH_STICK_EFF, SUMMON_PARTICLES2, FINISH_OFF_KUROKISHI_SASARERU, .._WARPIN_SP, AIRTRICK_IN, .._WARPOUT_SP, AIRTRICK_OUT
fx.heard = { { 42.0, "stick" }, { 50.0, "particles" }, { 79.0, "stab" }, { 85.0, "warpin" }, { 88.0, "trickin" } }      -- frames of ours; the first three where Vergil's finish has them (its own stab and vanishing are in a list that is only there in his fight)
function fx.sound(v, n) comp(v, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", SOUNDS[n]) end
-- The shape (app.AfterImageShell, Pl0200) is a body of its own: it is given V's motion and frame once, as it is made, stands still in it and fades evenly. The game makes it with the one shared bank it knows of (PlayerV.createAfterImage), not with ours: so in our motions we make it and give it ours, right after the motion, as the game does
-- Its own look is a pale grey-blue rim, a ghost (K); what makes it lavender in that finish isn't found (none of his tracks and effects there; `AstralChange` and his astral materials are left over from a move that was cut, his meshes have no such variable any more). So the rim gets V's violet
function fx.meshes(s)
    local all = {}; local function walk(t) while t do local m = t:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.render.Mesh")); if m then all[#all + 1] = m end; walk(t:call("get_Child")); t = t:call("get_Next") end end
    local t = s:call("get_GameObject"):call("get_Transform"); local m = t:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.render.Mesh")); if m then all[1] = m end; walk(t:call("get_Child")); return all
end
function fx.glow(s)
    local function c(f) return Vector4f.new(0.69 * f, 0.47 * f, f, 0.0) end      -- K's pick (2026-12-29): lavender, and as bright as the slider went
    local to = { LimColor_Low = c(0.48), LimColor_High = c(1.8) }
    for _, m in ipairs(fx.meshes(s)) do for i = 0, m:call("get_MaterialNum") - 1 do for k = 0, m:call("getMaterialVariableNum", i) - 1 do local n = tostring(m:call("getMaterialVariableName", i, k)); if to[n] then m:call("setMaterialFloat4", i, k, to[n]) end end end end
end
function fx.shade(v)
    local l = layer(v); local id, f, own = l:call("get_MotionID"), l:call("get_Frame"), l:call("get_MotionBankID"); local bank
    if own == OURS then bank = shared.bank() else bank = sdk.create_instance("via.motion.DynamicMotionBank"):add_ref(); bank:call("set_MotionBank", v:call("get_cachedDynamicMotionBank")) end
    local s = v:call("get_afterImageTrack"):call("createShell(app.character.Character, via.motion.TreeLayer, System.Single)", v, l, own == OURS and 60.0 or 35.0) or error("no afterimage")      -- 35 in his finish; as he goes in there is smoke before it
    local m = s:add_ref():call("get_cachedMotion"); local n = math.max(m:call("getDynamicMotionBankCount"), 1); m:call("setDynamicMotionBankCount", n + 1); m:call("setDynamicMotionBank", n, bank)
    local x = m:call("getLayer", 0); if not plays(x, own, id) then x:call("changeMotion", own, id, f, 0.0, 2, 1) end
    fx.left = { s = s, n = 0 }
end
function fx.pose() local x = fx.left; x.n = x.n + 1; if x.n > 3 then fx.left = nil else fx.glow(x.s) end end      -- its first frames: it sets its materials up a little later
local puffs = {}
local function effect(kind, name) puffs[name] = puffs[name] or sdk.find_type_definition(kind):get_field(name):get_data(nil) or error("no effect " .. name); return puffs[name], comp(getV(), "via.effect.script.ObjectEffectManager") end
-- "Out" for both ways: "In" has a streak of a metre and a half in it, his dash (a mesh and lines; K: a plume off sideways). At his joint root, his own place is metres off
function fx.puff(v, root) local id, oem = effect("app.PlayerV.Effect.AirTrick", "Out"); oem:call("requestEffect(via.effect.script.EffectID, via.vec3, via.Quaternion, via.GameObject, System.String)", id, root:call("get_Position"), v:call("get_rotation"), nil, nil) end
-- On the demon: what a familiar turns into on its way back into V's tattoos, slower (K): at its own pace it is over in a third of a second
function fx.ink(e)
    local id, oem = effect("app.PlayerV.Effect", "TatooReturn"); local c = oem:call("requestEffect(via.effect.script.EffectID, via.GameObject, System.Int32)", id, e:call("get_GameObject"), -1); if c then c:call("setPlaySpeed", 0.4) end
end
end
local function take(v, m, n, l, le)
    if m.k.readies and not m.readied and guarded("readies", m.k.readies, m.e) == true then m.readied = true end
    if not m.on then
        if not plays(l, BANK, 1000) then if m.n > WAIT then L("his finish doesn't begin (%s, %d/%d): left to the game", n, l:call("get_MotionBankID"), l:call("get_MotionID")); mount = nil; war(v, m.e) end; return end
        m.on = true; L("CHECK goes to him at %s", n)
    end
    if not m.holds then
        if not plays(l, BANK, 1000) then error("V's finish is gone") end; if l:call("get_Frame") < TAKE.from then return end
        m.holds, m.last = true, 0.0; l:call("changeMotion", OURS, TAKE.embrace, 0.0, 8.0, 2, 1); local a, c = vec(m.root:call("get_Position")), vec(m.base:call("get_Position")); L("CHECK holds him: %.2f m between their roots (1.04), the demon %.2f off his place (2.26), at %d/%d, frame %.0f", math.sqrt((a[1] - c[1]) ^ 2 + (a[3] - c[3]) ^ 2), vec(m.base:call("get_LocalPosition"))[3], le:call("get_MotionBankID"), le:call("get_MotionID"), le:call("get_Frame"))
    end
    if not plays(l, OURS, TAKE.embrace) then l:call("changeMotion", OURS, TAKE.embrace, m.last, 0.0, 2, 1) end; m.last = l:call("get_Frame"); l:call("set_Speed", TAKE.speed); le:call("set_Speed", le:call("get_Frame") >= TAKE.kneels and 0.0 or TAKE.slow)
    for i, h in ipairs(fx.heard) do if m.last >= h[1] and (m.heard or 0) < i then m.heard = i; guarded("sound", fx.sound, v, h[2]) end end
    if not m.hid and m.last >= TAKE.fades then m.hid = true; guarded("shade", fx.shade, v); guarded("puff", fx.puff, v, m.root); guarded("ink", fx.ink, m.e); if m.k.enters then guarded("enters", m.k.enters, m.e) end; v:call("set_drawSelf", false) end      -- smoke where he goes and where he goes to (K)
    if m.last >= TAKE.his then
        local p, y = vec(m.base:call("get_Position")), yawOf(quat(m.base:call("get_Rotation"))); p[2] = m.e:call("get_position").y; le:call("changeMotion", m.k.bow[1], m.k.bow[2], 0.0, TAKE.up, 2, 1); le:call("set_Speed", 1.0); lead(0)
        local base = m.base; begin(v); ride.base, ride.pin = base, { p = p, q = yawed(y), t = 0.0 }
    end
end
-- What the camera looks at while the two change places. It goes by V's own place, and by a slow average of how far his head is off it (PlayerCameraController.updatePlayerPosition): that place is metres behind his body in the finish, goes to the demon as V is in him, and out before him again, and with each step the camera jumped (K).
-- So from the embrace on it gets a point on a spring: slowly over to V's body, on to the demon's, and on the way out over to V's place, where the game has it in that scene. Soon after the last step it is the game's own again. src/ride_camera.lua puts it in
function fx.look()
    local x = mount and mount.on and mount or leave; local on = x and x.k.takes; if on and not shared.sight then shared.sight = {} end; local s = shared.sight; if not s then return end
    local v = getV(); if not v then shared.sight = nil; return end; local dt = ticks(v, s)
    if on then s.rest = 48.0 elseif not ride or ride.k.takes then s.rest = (s.rest or 48.0) - dt else s.rest = 0.0 end; if s.rest <= 0.0 then shared.sight = nil; return end
    if mount and not mount.holds then s.w, s.x = 0.0, nil; return end
    local q = ride and ride.e:call("get_position") or mount and mount.root:call("get_Position") or leave and not leave.gone and leave.e:call("get_position") or v:call("get_position"); local k = mount and 0.12 or 0.2
    s.w = math.min(1.0, s.rest / 22.0); s.w = s.w * s.w * (3.0 - 2.0 * s.w); if s.x then s.vx, s.vz = s.vx + ((q.x - s.x) * k * k - s.vx * 2.0 * k) * dt, s.vz + ((q.z - s.z) * k * k - s.vz * 2.0 * k) * dt; s.x, s.z = s.x + s.vx * dt, s.z + s.vz * dt end      -- it doesn't swing over, and sets off softly
end
local function unmount() if mount and mount.hid then pcall(function() getV():call("set_drawSelf", true) end) end; if mount and mount.k.takes then lead(1) end; mount = nil end
local function mounting(v)                               -- before the motions
    local m = mount; m.n = m.n + 1; local n = node(v); if n:sub(1, 9) ~= "Checkmate" then L("CHECK not on: %s", n); unmount(); war(v, m.e); return end
    truce(v, m.e); status(v, m.e); local l, le = layer(v), layer(m.e); if m.k.takes then take(v, m, n, l, le); return end
    if not m.on then
        if not plays(l, BANK, 1000) then if m.n > WAIT then L("his finish doesn't begin (%s, %d/%d): left to the game", n, l:call("get_MotionBankID"), l:call("get_MotionID")); mount = nil; war(v, m.e) end; return end
        local warp = n:find("Warp", 1, true) ~= nil; local d = deckOf(m); local from = warp and cap and cap.from or vec(v:call("get_position")); local dir = math.deg(math.atan(from[1] - d[1], from[3] - d[3])); local p = from
        if warp then
            local her = yawOf(quat(m.e:call("get_rotation"))); local off = wrap(dir - her); if math.abs(off) < ASIDE then off = off < 0.0 and -ASIDE or ASIDE end; local y = m.e:call("get_position").y
            local function spot(a) return { d[1] + math.sin(math.rad(a)) * REACH, y, d[3] + math.cos(math.rad(a)) * REACH } end
            p = spot(her + off); if hits(d[1], y + CHEST, d[3], p[1], y + CHEST, p[3]) then local q = spot(her - off); if not hits(d[1], y + CHEST, d[3], q[1], y + CHEST, q[3]) then p, off = q, -off end end; dir = her + off
        end
        local y = warp and dir + 180.0 or yawOf(quat(v:call("get_rotation"))); m.on, m.f, m.p, m.y, m.d = true, warp and 41.0 or 30.0, p, y, wrap(dir + 180.0 - y)
        l:call("changeMotion", OURS, MOUNTS, m.f, warp and 0.0 or 8.0, 2, 1); l:call("set_Speed", 1.0); le:call("changeMotion", m.k.bow[1], m.k.bow[2], 45.0, 12.0, 2, 1); shown(v, true)
        L("CHECK gets on at %s, from %.1f m, %.0f degrees off her nose", n, math.sqrt((p[1] - d[1]) ^ 2 + (p[3] - d[3]) ^ 2), wrap(dir - yawOf(quat(m.e:call("get_rotation"))))); if voices.taken[m.k.name] then guarded("speaks", voices.speak, voices.taken[m.k.name]) end
    end
    if not plays(l, OURS, MOUNTS) then l:call("changeMotion", OURS, MOUNTS, m.last or m.f, 0.0, 2, 1) end; m.last = l:call("get_Frame")
    le:call("set_Speed", 1.3); if m.last >= 112.0 then begin(v) end
end
local function climb(v)                                  -- after them
    local m = mount; local l = layer(v); if m.k.takes then return end; if not m.on or not plays(l, OURS, MOUNTS) then return end; local f = l:call("get_Frame"); if f >= 80.0 then stand(m, v, f); return end
    local function way(x) local i = math.max(0.0, math.min((x - 30.0) / 2.0, #LEAP - 1.001)); local k = math.floor(i); local a, c = LEAP[k + 1], LEAP[k + 2]; k = i - k; return { a[1] + (c[1] - a[1]) * k, a[2] + (c[2] - a[2]) * k, a[3] + (c[3] - a[3]) * k }, a[4] + (c[4] - a[4]) * k end
    local p, y = way(f); local p0, p1 = way(m.f), LEAP[#LEAP]; local o = turned(yawed(m.y + m.d), { p[1] - p0[1], p[2], p[3] - p0[3] }); local g = { m.p[1] + o[1], m.p[2] + o[2], m.p[3] + o[3] }
    local dp, dq = deckOf(m); local ft = turned(dq, feet(80.0)); local h = turned(dq, { -(p[1] - p1[1]), p[2] - p1[2], -(p[3] - p1[3]) }); local w = math.max(0.0, math.min(1.0, (f - UP) / (THERE - UP))); w = w * w * (3.0 - 2.0 * w)      -- in the scene he looks along +z as he leaps, the Behemoth along -z
    local rp = {}; for i = 1, 3 do rp[i] = g[i] + (dp[i] - ft[i] + h[i] - g[i]) * w end
    local her = yawOf(dq); local mine = m.y + m.d * math.min(1.0, (f - m.f) / 8.0); local tilt = mul(yawed(-her), dq)
    put(m, v, rp, mul(yawed(mine + y + wrap(her + 180.0 - m.y - m.d) * w), mixed({ 0.0, 0.0, 0.0, 1.0 }, tilt, w)))      -- his own turn in the air is 180: from before her he comes to look her way; from elsewhere what is missing comes on top
end
-- The end (K): he leaps off her back, and then it is the regular execution. In that he vanishes from 15 to 41 and comes up behind her, while she goes down and her abdomen goes up like a whip: so she begins with it when he is in the air, he with its frame 15
local BACKWARDS, DROPS, GONE, BACK_AT = { 0, 1200, 4.0 }, 16.0, 31.0, 41.0      -- his jump back; frames of time after which she and he begin with the scene; the frame at which he is back
-- Out of one he is in: the demon falls back into his stun, V steps out before him, and it is the regular execution from its beginning. In that one the demon stands 2.4 m before the place both share and looks back at it: so that place goes there, on a side without a wall
local OUT, SETTLES, ROOTS = 18.0, 14.0, { 2.4, 2.3, 2.2, 2.14, 2.11, 2.1, 2.12 }      -- frames he is slumping; frames until his motion has gone over; how far off the demon is in the scene, every 4 frames
local function emerge(v, x, l)                           -- before the motions
    local le = layer(x.e); if node(v):sub(1, 9) ~= "Checkmate" then L("CHECK thrown out of the end: %s", node(v)); v:call("set_drawSelf", true); lead(1); leave = nil; return end
    if not x.on then
        x.on, x.p, x.y = true, vec(x.e:call("get_position")), yawOf(quat(x.e:call("get_rotation"))); x.goal = x.y; local y = x.p[2] + CHEST
        for _, a in ipairs({ 0.0, 60.0, -60.0, 120.0, -120.0, 180.0 }) do local t = math.rad(x.y + a); if not hits(x.p[1], y, x.p[3], x.p[1] + math.sin(t) * 2.8, y, x.p[3] + math.cos(t) * 2.8) and hits(x.p[1] + math.sin(t) * 1.7, y, x.p[3] + math.cos(t) * 1.7, x.p[1] + math.sin(t) * 1.7, x.p[2] - DROP, x.p[3] + math.cos(t) * 1.7) then x.goal = x.y + a; break end end
        le:call("changeMotion", x.k.weak[1], x.k.weak[2], 0.0, 14.0, 2, 1); le:call("set_Speed", 1.0)
    end
    if x.t < OUT then abide(l); x.e:call("set_rotation", toQuat(yawed(x.y + wrap(x.goal - x.y) * x.t / OUT))); return end
    if not x.gone then
        x.gone, x.t0 = true, x.t; local t = math.rad(x.goal); x.o, x.oy = { x.p[1] + math.sin(t) * ROOTS[1], x.p[2], x.p[3] + math.cos(t) * ROOTS[1] }, x.goal + 180.0; lead(1)
        v:call("set_position", Vector3f.new(x.o[1], x.o[2], x.o[3])); v:call("set_rotation", toQuat(yawed(x.oy))); l:call("changeMotion", BANK, 1000, 0.0, 0.0, 2, 1); l:call("set_Speed", 1.0); le:call("changeMotion", BANK, 0, 0.0, 10.0, 2, 1); le:call("set_Speed", 1.0); if cap then cap.done = true end
        guarded("sound", fx.sound, v, "warpout"); return
    end
    if not x.steps then x.steps = true; v:call("set_drawSelf", true); guarded("shade", fx.shade, v); guarded("puff", fx.puff, v, x.root); guarded("ink", fx.ink, x.e); guarded("sound", fx.sound, v, "trickout") end      -- a frame later, when he has his pose. He is there at once: the shape alone before him looked awkward (K)
    if x.t - x.t0 > SETTLES then L("CHECK the execution, at %s, his frame %.0f, the demon's %.0f", node(v), l:call("get_Frame"), le:call("get_Frame")); leave = nil end
end
local function settle(v, x)                              -- after them
    if not x.on then return end; if not x.gone then inside(x, v); return end
    local i = math.min((x.t - x.t0) / 4.0, #ROOTS - 1.001); local k = math.floor(i); local d, t = ROOTS[k + 1] + (ROOTS[k + 2] - ROOTS[k + 1]) * (i - k), math.rad(x.oy); pin(x, { x.o[1] + math.sin(t) * d, x.o[2], x.o[3] + math.cos(t) * d }, yawed(x.oy + 180.0))
end
local function off_her(v, dt)                            -- before the motions
    local x, l = leave, layer(v); x.t = x.t + dt; if x.k.takes then emerge(v, x, l); return end; if node(v):sub(1, 9) ~= "Checkmate" then L("CHECK thrown out of the end: %s", node(v)); shown(v, true); leave = nil; return end
    if not x.on then
        local p, q = deckOf(x); local o = turned(q, feet(120.0)); x.on, x.p, x.y = true, { p[1] - o[1], p[2] - o[2], p[3] - o[3] }, yawOf(q)
        l:call("changeMotion", BACKWARDS[1], BACKWARDS[2], BACKWARDS[3], 6.0, 2, 1); l:call("set_Speed", 1.0); layer(x.e):call("set_Speed", 1.0); if not x.weak then layer(x.e):call("changeMotion", x.k.weak[1], x.k.weak[2], 0.0, 14.0, 2, 1) end
    end
    if x.t >= DROPS and not x.down then x.down = true; layer(x.e):call("changeMotion", BANK, 0, x.t - DROPS, 12.0, 2, 1) end
    if x.t < GONE then return end
    if not x.gone then x.gone = true; l:call("changeMotion", BANK, 1000, layer(x.e):call("get_Frame"), 4.0, 2, 1); l:call("set_Speed", 1.0); shown(v, false); return end      -- from here on the game puts him to his place, as in every execution
    if not plays(l, BANK, 1000) or l:call("get_Frame") >= BACK_AT then shown(v, true); L("CHECK the execution, at %s, his frame %.0f, hers %.0f", node(v), l:call("get_Frame"), layer(x.e):call("get_Frame")); leave = nil; if cap then cap.done = true end end
end
local function sail(v)                                   -- after them: up and back, over her tail
    local x = leave; if x.k.takes then settle(v, x); return end; if not x.on or x.gone then return end; local l = layer(v); if not plays(l, BACKWARDS[1], BACKWARDS[2]) then return end
    local k = math.min(1.0, x.t / GONE); local s, c = math.sin(math.rad(x.y)), math.cos(math.rad(x.y)); local back, up = 2.3 * k, 1.7 * (1.0 - (1.0 - k) ^ 2); put(x, v, { x.p[1] - s * back, x.p[2] + up, x.p[3] - c * back }, yawed(x.y))
end
-- Who has no fall of his own (the Proto Angelo, and since v0.62.0 the Queen, whose claws carry her 4 m on) falls off nothing: a step that would take him over an edge isn't taken. wall() looks ahead for the stick, this is for his attacks, which go on by themselves, up to 8 m
local function brink()
    local BRINK, e = 0.9, ride.e; local p, w = vec(e:call("get_position")), ride.stood; ride.stood = p; if not w then return end
    local dx, dz = p[1] - w[1], p[3] - w[3]; local n = math.sqrt(dx * dx + dz * dz); if n < 0.005 or n > 2.0 then return end; local x, z = p[1] + dx / n * BRINK, p[3] + dz / n * BRINK
    if not hits(x, p[2] + CHEST, z, x, p[2] - DEEP, z) then e:call("set_position", Vector3f.new(w[1], p[2], w[3])); ride.stood = { w[1], p[2], w[3] } end
end
local function after()
    local v = getV(); if not v then if ride then over(nil, "no V") end; off = nil; return end
    if mount then guarded("climb", climb, v); return end
    if leave then guarded("sail", sail, v); return end
    if ride and not ride.ending then
        local dt = ride.dt or 0.0; if ACTS[ride.act].flies and dt > 0.0 then guarded("fly", ride.k.joint and vault or fly, dt * (ride.tempo or 1.0), v) end; if ride.prey then guarded("hold", hold, dt) end; if ACTS[ride.act].strides then guarded("stride", stride, v) else ride.strode = nil end; if ride.pin then guarded("up", function() local p = ride.pin; p.t = p.t + dt; if p.t <= TAKE.up + 2.0 then pin(ride, p.p, p.q) else ride.pin = nil; ride.e:call("set_position", Vector3f.new(p.p[1], p.p[2], p.p[3])); ride.e:call("set_rotation", toQuat(p.q)) end end) elseif ACTS[ride.act].flies then ride.stood = nil elseif not ACTS.fall then guarded("brink", brink) end
        if dt > 0.0 then guarded("ours", ours); local own = ride.k.strikes and ride.ours and ride.k.strikes[ride.act]; local at = own and layer(ride.e):call("get_Frame") or 0.0; for _, h in ipairs(own or {}) do if at >= h[1] and at <= h[2] then guarded("strike", strike, h[3], h[4]) end end
            if ride.wild then local x = ride.act == "rampage" and ride.f >= RAGES.from and 4 or -1; if x ~= ride.throws then ride.throws = x; for _, u in ipairs(ride.wild) do u:set_field("DamageTypeBlown", x); u:set_field("HitBackDir", x == 4 and 0 or RAGES.draws) end end end
            for _, h in ipairs(not ride.k.file and STRIKES[ride.act] or {}) do if ride.f >= h[1] and ride.f <= h[2] then guarded("strike", strike, h[3]) end end end
        guarded("seat", seat, v)
    elseif ride and ride.k.joint then guarded("seat", seat, v)
    elseif off or ride and ride.at then                  -- over to the game's place for him within 10 frames
        off = off or { n = 0.0, at = ride.at, q = ride.q, e = ride.e }; if ride then ride.at = nil end; off.n = off.n + 1.0; local k = off.n / 10.0
        local g, gq = vec(v:call("get_position")), quat(v:call("get_rotation")); if k >= 1.0 then v:call("set_rotation", toQuat(yawed(yawOf(gq)))); off = nil; return end
        v:call("set_position", Vector3f.new(off.at[1] + (g[1] - off.at[1]) * k, off.at[2] + (g[2] - off.at[2]) * k, off.at[3] + (g[3] - off.at[3]) * k)); v:call("set_rotation", toQuat(mixed(off.q, yawed(yawOf(gq)), k)))
    end
end
re.on_pre_application_entry("UpdateBehavior", function()     -- the game's own steps find him upright
    if ride and not ride.ending then guarded("status", function() local v = getV(); if v then status(v) end end) end
    if mount or leave then guarded("held", function() local v, x = getV(), mount or leave; if v then status(v, x.e); if x.at and not x.gone then v:call("set_rotation", toQuat(yawed(yawOf(quat(v:call("get_rotation")))))) end end end) end
    if cap then guarded("cap", function() local v = getV(); cap.n = v and node(v):sub(1, 9) == "Checkmate" and 0 or cap.n + 1; if cap.n > 60 then cap = nil; unmount() end end) end
    if ride and ride.at and not ride.ending then guarded("upright", function() local v = getV(); if v then v:call("set_rotation", toQuat(yawed(yawOf(quat(ride.e:call("get_rotation")))))) end end) end
end)
re.on_pre_application_entry("UpdateMotion", function()
    if mount or leave then
        if guarded("pause", paused) == true then return end; local ok, v = pcall(getV); if not ok or not v then unmount(); mount, leave, cap = nil, nil, nil
        elseif mount then local fine = false; guarded("mounting", function() mounting(v); fine = true end); if not fine then unmount() end
        else status(v, leave.e); local fine = false; guarded("off", function() off_her(v, ticks(v, leave)); fine = true end); if not fine then if leave and leave.k.takes then lead(1); pcall(v.call, v, "set_drawSelf", true) end; leave = nil; pcall(shown, v, true) end end
        return
    end
    if not ride then return end; local ok, v = pcall(getV); if not ok or not v then ride = nil; shared.riding, shared.ridden = false, nil; weaken(); return end
    if guarded("pause", paused) == true then ride.quiet = QUIET; return end
    local fine = false; guarded("step", function() step(v); fine = true end); if not fine and ride then over(v, "an error") end      -- broken: the game's ride goes on
end)
re.on_application_entry("UpdateMotion", function() if shared.sight or mount or leave then guarded("look", fx.look) end; if fx.left and not guarded("shape", function() fx.pose(); return true end) then fx.left = nil end end)
re.on_application_entry("UpdateMotion", function() if thrown and not pcall(watch) then thrown = nil end; if ride or off or mount or leave then guarded("after", after) end end)
re.on_script_reset(function() pcall(weaken); local k = (leave or mount or ride or {}).k; if leave then pcall(function() shown(getV(), true) end) end; if k and k.takes then lead(1); pcall(function() getV():call("set_drawSelf", true) end) end end)

-- Whether V rides at all the game draws by lot: its list (Pl0200CheckmateParameter.Dedicateds) can ask for a chance by the style rank, or for the last enemy alive, and else it is the plain finisher. With ours he always may: those two conditions go, for the Behemoth.
-- And only with the book's button held (K, 2026-12-22): V Attack alone is the plain finisher, which kills it; none of the list's then. Held when V Attack goes down counts: the catch comes 13 to 18 frames later (his swing), later still after his warp to a far one.
-- Offsets in DedicatedInfo: Last1 0x1d, Lottery (Nullable: there or not, then its value from 4 on) 0x3c
local spared, meant, down = {}, false, false             -- meant: the book was held as V Attack went down
re.on_pre_application_entry("UpdateBehavior", function()
    if ride then meant = false; return end
    guarded("meant", function() local v = getV(); local pad = v and v:call("get_padInput"); local on = pad and pad:get_field(b("buttonOnFlags")) or 0; local cane = on & CANE ~= 0; if cane and not down then meant = on & BOOK ~= 0; if meant and able() then shared.ready(v) end end; down = cane end)
end)
-- Another demon: with the book held it is always the finish that belongs to it, whatever the lot says; the ride is put into that
local function prey(e)                                   -- can it be ridden
    local n = e and e:get_type_definition():get_full_name(); if not able() then return nil end
    return n and KINDS[n] or nil
end
-- A capture costs a bar, the Behemoth too (K). Without one V doesn't strike at all, so the demon stays weakened: the game doesn't see the press
local denied = false
sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    if ride or mount or leave or sdk.to_int64(args[4]) & 0xFFFFFFFF ~= CANE then return end
    guarded("poor", function()
        local pi, bit = sdk.to_managed_object(args[2]), sdk.to_int64(args[3]) & 0xFFFFFFFF; local dn = pi:get_field(b("padButtonDown")); if bit == 0 or dn & bit == 0 then denied = false; return end
        if (pi:get_field(b("buttonOnFlags")) or 0) & BOOK == 0 then return end; local v = getV(); if not v or v:call("get_padInput"):get_address() ~= pi:get_address() then return end
        local dt = v:call("get_devilTriggerGauge"); if dt >= BAR then return end
        local near, e = shared.weakenedNear(v); if not near or not prey(e) then return end
        if not denied then denied = true; shared.refuse(dt, 1) end; args[3] = sdk.to_ptr(0)      -- asked about no button at all: nothing to put back, and what the canes have put into the pad stays theirs
    end)
end, function(r) return r end)
local function lots(list, on)
    for i = 0, list:call("get_Count") - 1 do
        local d = list:call("get_Item", i); if num(d:get_field("EnemyID")) == 12 then
            local a = d:get_address(); if not spared[a] then
                spared[a] = { d:read_byte(0x1d), d:read_byte(0x3c) }
            end
            d:write_byte(0x1d, on and 0 or spared[a][1]); d:write_byte(0x3c, on and 0 or spared[a][2])
        end
    end
end
sdk.hook(sdk.find_type_definition("app.player.pl0200.Pl0200CheckmateParameter"):get_method("checkDedicated"), function(args)
    local st = thread.get_hook_storage(); st.plain, st.k, st.pays = false, nil, nil
    guarded("lots", function()
        local e = sdk.to_managed_object(args[4]); local k = e and prey(e)
        if k and k.state then
            local v = getV(); local held = v and v:call("get_padInput"):get_field(b("buttonOnFlags")) or 0; if held & BOOK == 0 and not meant then return end
            local m = shared.ready(v); if not m or not m:call("hasMotion(System.UInt32, System.UInt32)", OURS, k.takes and TAKE.embrace or STANDS) then L("CHECK our motions aren't there yet: left to the game"); return end
            local list = sdk.to_managed_object(args[2]):get_field("Dedicateds"); for i = 0, list:call("get_Count") - 1 do local d = list:call("get_Item", i); if num(d:get_field("EnemyID")) == k.id then st.k, st.e, st.d, st.from = k, e:add_ref(), d, vec(v:call("get_position")); return end end
        end
        if not e or e:get_type_definition():get_full_name() ~= "app.Em0400" then return end
        lots(sdk.to_managed_object(args[2]):get_field("Dedicateds"), able()); if not able() then return end
        local v = getV(); local held = v and v:call("get_padInput"):get_field(b("buttonOnFlags")) or 0; st.plain = held & BOOK == 0 and not meant; st.pays = not st.plain
    end)
end, function(r)
    local st = thread.get_hook_storage(); if st.k then
        cap = { k = st.k, from = st.from, n = 0 }; mount, leave = nil, nil; guarded("price", function() getV():call("addDevilTriggerGauge", -BAR, 1, false) end); L("CHECK captured: %s", st.k.name); st.k = nil; return sdk.to_ptr(st.d:get_address())
    end
    if st.pays and sdk.to_int64(r) ~= 0 then guarded("price", function() getV():call("addDevilTriggerGauge", -BAR, 1, false) end) end
    return st.plain and sdk.to_ptr(0) or r
end)

-- Who is put to whom in a finish: Const 0, V to the demon (Behemoth, Queen), 1, the demon to V (the Angelos): lead() turns it round while V is in one
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0200.VTargetConstraintAction"):get_method("start"), function(args)
    if not cap or not cap.k.takes then return end; guarded("constraint", function() held = sdk.to_managed_object(args[2]):add_ref() end)
end, function(r) return r end)

-- The state asks for the Behemoth's part: the loop begins the ride; what it asks for after that is ours to say, but for the finish
sdk.hook(sdk.find_type_definition("app.character.Character"):get_method("setCaughtTargetMotion"), function(args)
    if not cap and not ride and not able() then return end
    local skip = guarded("asked", function()
        local v = getV(); if not v or sdk.to_int64(args[2]) ~= v:get_address() then return false end
        local bank, id = sdk.to_int64(args[3]) & 0xFFFFFFFF, sdk.to_int64(args[4]) & 0xFFFFFFFF; if bank ~= BANK then return false end
        if cap then
            if cap.done or leave then return false end; local e = v:call("get_catchTarget"); if not e then return true end
            if cap.k.takes and not ride and mount and not mount.holds then return false end      -- until V has him in his arms it is all the game's
            if not mount and not ride then local go = e:call("get_GameObject"):call("get_Transform"); mount = { n = 0, e = e:add_ref(), k = cap.k, hc = e:call("get_cachedHitController"):get_address(), jaw = go:call("getJointByName", cap.k.joint), root = v:call("get_GameObject"):call("get_Transform"):call("getJointByName", "root"), base = cap.k.takes and go:call("getJointByName", "root") or nil }; if cap.k.takes then return false end end
            return true
        end
        if id == ITS and not ride then wanted = true; return false end
        return ride ~= nil and not ride.ending and (id == ITS or SWINGS[id] == true)
    end)
    if skip == true then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
re.on_pre_application_entry("LateUpdateBehavior", function()
    if not wanted then return end; wanted = false
    guarded("begin", function() local v = getV(); if v and not ride and node(v):sub(1, #LOOP) == LOOP then begin(v) end end)
end)
-- Its clock: SetBool of the Loop state turns the ride off after 300 frames. It stands still until ours is over
-- Nightmare called while he rides (K, v0.47.0: it knocked V off): the game sends V into his gesture (updateDevilTrigger: setCommandAction "SummonNightmare"), and that is another state than the finish. So without the gesture, by the two calls it leads to (doLateUpdateCommon, on the motion's track)
do local calls = false
sdk.hook(sdk.find_type_definition("app.Player"):get_method("setCommandAction(System.String, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority, System.Single, via.motion.InterpolationMode)"), function(args)
    if not ride and not mount and not leave then return end
    if guarded("call", function() local v = getV(); return v ~= nil and sdk.to_int64(args[2]) == v:get_address() and sdk.to_managed_object(args[3]):call("ToString()") == "SummonNightmare" end) == true then calls = true; return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
re.on_pre_application_entry("UpdateBehavior", function()
    if not calls then return end; calls = false
    guarded("nightmare", function() local v = getV(); if not v or v:call("get_isDevilTrigger") then return end; v:call("setDevilTrigger", 1, false); v:call("summonsServant", 2, true, -2, false); L("CHECK Nightmare called from her back, V at %s", node(v)) end)
end)
end
-- The finish has a MoveCancel, and his jump back a track that opens it at 18: with the stick pushed he walked out of it, and she died without the execution (K, v0.46.0, out of DT; with the button the stick happened to be at rest)
sdk.hook(sdk.find_type_definition("app.fsm2.player.MoveCancel"):get_method("update"), function(args)
    if not leave and not mount then return end
    if guarded("cancel", function() local v = getV(); local p = sdk.to_managed_object(args[2]):get_field(b("cachedPlayer")); return v ~= nil and p ~= nil and p:get_address() == v:get_address() end) == true then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.fsm2.SetBool"):get_method("update"), function(args)
    if not ride then return end
    guarded("clock", function() local a = sdk.to_managed_object(args[2]); if a:get_field("SetTimer") == FREE and a:get_field("Status") == false then a:call("set_timer", ride.ending and FREE or 0.0) end end)
end, function(r) return r end)
-- Off by the button: not in the middle of the pounce, but remembered
sdk.hook(sdk.find_type_definition("app.fsm2.player.ButtonCheckCondition"):get_method("evaluate"), function(args)
    local st = thread.get_hook_storage(); st.jump = false; if not ride then return end
    guarded("jump", function() local a = sdk.to_managed_object(args[2]); st.jump = num(a:get_field("GameAction")) == JUMPS and num(a:get_field("Type")) == 3 end)
end, function(r)
    if not ride or not thread.get_hook_storage().jump then return r end
    if ride.quiet > 0.0 or ride.deaf & 1 << JUMPS ~= 0 then return sdk.to_ptr(0) end
    if ACTS[ride.act].flies then if sdk.to_int64(r) & 1 == 1 then ride.leave = true end; return sdk.to_ptr(0) end
    return ride.leave and sdk.to_ptr(1) or r
end)
-- The game turns every demon to whom it is after, as fast as its motion's track says (RotateSpeed): the one V rides is after V, who stands on its back. Once our aim was done, some 0.2 s before the claws came down, she turned 13 degrees off her target (K's log, v0.49.1: always the same side)
sdk.hook(sdk.find_type_definition("app.Enemy"):get_method("updateRotateY"), function(args)
    if ride and sdk.to_int64(args[2]) == ride.it then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
-- The box by which a demon's thinking finds somebody in its reach (AtkDetectReqId of a motion's track) is asked for like any other hit. The Scudo's, 44, is the Proto Angelo's super slam, from the first frame of a swing to the last: beside a crate he'd have stopped at each. V does the thinking now, so none. -2: not the controller's own either (-1)
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("requestSeqCollider"), function(args)
    if ride and ride.k.takes and sdk.to_int64(args[2]) == ride.hc then guarded("reach", function() local t = sdk.to_managed_object(args[3]); if t then t:set_field("AtkDetectReqId", -2) end end) end
end, function(r) return r end)
local function dodging() local a = ACTS[ride.act]; return a.ghost ~= nil and ride.f < a.ghost end      -- nothing touches them, nor does it count as parried
-- K's perfect parry: struck while the sword is still coming up, whoever strikes bounces off, and a bar of DT comes back (what counts as that: `open`, ride_angelo.lua). In the hit itself it is only noted; what follows comes in the next step
-- Bouncing off is the game's own where a demon has it: action ParryLose, by its setParryAction (2 = Lose; with the data of the clash, of which only the opponent is read). The others get the big stagger. A shot that the game lets itself be thrown back changes sides (Shell.setReflect: owner, group, target; its own state machine turns it)
(function() local LOSES, SINGULAR = { ["app.Em0001"] = 1, ["app.Em0002"] = 1, ["app.Em0103"] = 1, ["app.Em0200"] = 1, ["app.Em0202"] = 1, ["app.Em0400"] = 1, ["app.Em0500"] = 1, ["app.Em0600"] = 1, ["app.Em0601"] = 1, ["app.Em1000"] = 1 }, { ["app.Em0101"] = 1, ["app.Em0200"] = 1 }
local CLANG = 1948350326                                 -- SND_DF_DMG_GUARD_BREAK_NPC, his own: the brighter and longer of the two there are for a guard
function helps.met(v, from)
    local m = from:call("get_cachedGameModel"); if not m then return end; local t = m:get_type_definition(); local shot = t:is_a("app.Shell")
    if shot then local can = m:call("get_isDamageReflect"); if can then m:call("setReflect", v) end; L("CHECK perfect parry, a shot: %s, thrown back: %s", t:get_full_name(), tostring(can)) end
    ride.bounced = ride.bounced or {}; ride.bounced[#ride.bounced + 1] = { m = m:add_ref(), hc = from:add_ref(), name = t:get_full_name(), shot = shot }
end
local function halt(m, w) m:call("get_cachedWorkRate"):call("setHitStop(app.HitStopData.Work, System.Boolean)", w, true) end
function helps.bounce(v)
    local list = ride.bounced; if not list then return end; ride.bounced = nil
    if not ride.paid then ride.paid = true; v:call("addDevilTriggerGauge", BAR, 1, false); comp(ride.e, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", CLANG) end
    local w; guarded("his stop", function() w = ride.e:call("get_cachedHitController"):call("getHitStopData", 0); if w then halt(ride.e, w) end end)      -- the game's own stop for a parry that is won
    for _, x in ipairs(list) do if not x.shot then
        if LOSES[x.name] or x.name:find("^app%.Em5") or x.name:find("%.em5") then
            local d = sdk.create_instance("app.HitController.ParryData"):add_ref(); d:call("set_opponentHitController", v:call("get_cachedHitController")); guarded("lose", function() x.m:call("setParryAction", 2, d) end)
        else guarded("stagger", function() x.m:call(GOTO, sdk.create_managed_string((SINGULAR[x.name] and "Damage." or "Damages.") .. "DamageStandL"), 0, 0.0, 2.0, 1, 0, true, true, false, 0) end) end
        if w then guarded("its stop", halt, x.m, w) end
    end end
end
-- The armour of one V is in (K): as the game counts it for the demon itself (HitController.calcDamageReaction, checkReactionThresholdPass, Em0601.onCalcDamageEnd). Each blow brings its DmgReactionValue, times what his motion says (getReduceRateReaction, 1 in most), his body and `rate`. Under the limit he only shakes (Character.setJointShake, 0.1 m for ten ticks, what the game does when a hit has no reaction) and is held for the blow's own stop; at 200 he staggers, at 250 he'd be thrown, and it is whole again
-- share: a blow on the guard. That skips the game's own bookkeeping, so the same attack would come again in the next frame: each counts once in its HitDisableTime
function helps.batter(info, share)
    local k, from, u = ride.k.armour, info:call("get_AttackHitController"), info:call("get_AttackUserData"); if not k or not from or not u then return end
    local key, rest = from:get_address() .. ":" .. u:get_address(), math.max(u:get_field("HitDisableTime") or 0.0, 10.0); ride.blows = ride.blows or {}; if ride.t - (ride.blows[key] or -1e9) < rest then return end; ride.blows[key] = ride.t
    local worth, blown, lean = u:get_field("DmgReactionValue") or 0.0, num(u:get_field("DamageTypeBlown")), num(u:get_field("DamageTypeLean")); local r = (share or ride.e:call("getReduceRateReaction") or 1.0) * k.body
    local hc = ride.e:call("get_cachedHitController"); for _, n in ipairs({ "get_baseReactionDamageRate", "get_reactionDamageRate", "get_reaction_damageRate", "get_reaction_baseReactionDamageRate" }) do r = r * (hc:call(n) or 1.0) end      -- his own, as the difficulty may have set them
    ride.poise = ride.poise or { 0.0, 0.0 }; local p, how = ride.poise, nil; p[1], p[2] = p[1] + worth * r * k.rate, p[2] + worth * r * k.rate
    if blown ~= -1 and p[2] >= k.blown then how = "reelL"; p[1], p[2] = 0.0, 0.0
    elseif p[1] >= k.lean then how = lean == 1 and "reelS" or lean ~= -1 and "reelL" or nil; p[1] = 0.0
    else local less = (u:get_field("SubReactionBelowThreshold") or 0.0) * r; p[1], p[2] = math.max(0.0, p[1] - less), math.max(0.0, p[2] - less) end
    local ok, way = pcall(function() local a, c = from:call("get_GameObject"):call("get_Transform"):call("get_Position"), ride.e:call("get_position"); return math.deg(math.atan(a.x - c.x, a.z - c.z)) end); local yaw = yawOf(quat(ride.e:call("get_rotation"))); way = ok and way or yaw
    if how then local behind = math.abs(wrap(way - yaw)) > 90.0; ride.reels = { behind and how .. "B" or how, behind and way + 180.0 or way }; return end
    if share then return end
    local t = ride.e:call("get_GameObject"):call("get_Transform"); ride.e:call("setJointShake", t:call("getJointByName", k.shakes[1]), t:call("getJointByName", k.shakes[2]))      -- what his own body for hits hangs on, as when the enemy is hit. Not where V was hit (v0.59.0): his lower half is the joint `root` alone, and K saw it shake once in 14 blows
    local stop = u:get_field("HitStopTime") or 0.0; if stop > 0.0 then ride.e:call("get_cachedWorkRate"):call("setHitStop(System.Single, System.Single, System.Boolean)", u:get_field("HitStopSpeed") or 0.0, stop, true) end
end
end)()      -- a function of its own: this file is at Lua's limit of 200 locals
local function parried(info)                             -- the guard has taken a hit: an enemy's, not one of V's familiars'
    local v, from = getV(), sdk.to_managed_object(info):call("get_AttackHitController"); if not from then return end; local a = from:get_address(); if a == ride.hc or a == v:call("get_cachedHitController"):get_address() then return end
    for _, n in ipairs({ "shadow", "griffon", "nightmare" }) do local f = v:call("get_" .. n); if f and f:call("get_cachedHitController"):get_address() == a then return end end
    if ride.open and ride.t <= ride.open then if not ride.met[a] then ride.met[a] = true; ride.won = true; guarded("parry", helps.met, v, from) end
    elseif ride.k.armour and ACTS[ride.act].braced then guarded("batter", helps.batter, sdk.to_managed_object(info), ride.k.armour.guard) end      -- the held guard; its counters cost nothing
    local ok, at = pcall(function() local p, q = from:call("get_GameObject"):call("get_Transform"):call("get_Position"), ride.e:call("get_position"); return wrap(math.deg(math.atan(p.x - q.x, p.z - q.z)) - yawOf(quat(ride.e:call("get_rotation")))) end); ride.struck = ok and at or 0.0      -- from where, against where he looks
end
-- V can be hurt, but nobody throws him off (K), and his own beast does him nothing
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    local st = thread.get_hook_storage(); st.none, st.blow, st.felt = false, nil, nil; local x = ride or mount or leave; if not x then return end
    if x.k.joint and sdk.to_int64(args[2]) == x.hc then     -- nobody else's hits do anything to the one he is on (K); his own finish does
        st.none = guarded("hers", function() if ride then if ACTS[ride.act].safe and not dodging() then parried(args[3]) end; return true end; local v = getV(); local from = sdk.to_managed_object(args[3]):call("get_AttackHitController"); return not (v and from and from:get_address() == v:call("get_cachedHitController"):get_address()) end) == true
        if st.none then return sdk.PreHookResult.SKIP_ORIGINAL end
    end
    if not ride then return end
    st.none = guarded("hit", function()
        local v = getV(); if not v then return end; local whom = sdk.to_int64(args[2])
        if whom ~= v:call("get_cachedHitController"):get_address() then
            local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController"); if not from or from:get_address() ~= ride.hc then return end
            for _, n in ipairs({ "shadow", "griffon", "nightmare" }) do                              -- nor does it hurt his familiars (K)
                local f = v:call("get_" .. n); if f and f:call("get_cachedHitController"):get_address() == whom then return true end
            end
            if ride.lashes then local ok, w = pcall(function() return sdk.to_managed_object(args[2]):get_field(b("cachedCharacter")) end); st.felt = ok and w or nil end      -- CHECK
            return
        end
        local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController"); local own = from ~= nil and from:get_address() == ride.hc
        if own or dodging() then return true end; if ACTS[ride.act].safe then parried(args[3]); return true end
        di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0); if ride.k.armour then st.blow = di end
    end) == true
    if st.none then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r)
    local st = thread.get_hook_storage(); if st.none then return sdk.to_ptr(0) end      -- false: as the game says of a hit that did not count
    local w = st.felt; st.felt = nil; if w and ride and sdk.to_int64(r) & 1 == 1 then guarded("felt", function() local p, q = w:call("get_position"), ride.e:call("get_position"); local x, z = p.x - q.x, p.z - q.z      -- CHECK: does each blow draw them in
        L("CHECK %s at %.0f hits %s (%s), %.1f m off, %.0f degrees", ride.act, ride.f, w:get_type_definition():get_full_name(), w:get_address() & 0xFFFF, math.sqrt(x * x + z * z), wrap(math.deg(math.atan(x, z)) - yawOf(quat(ride.e:call("get_rotation"))))) end) end
    local di = st.blow; st.blow = nil; if di and ride and sdk.to_int64(r) & 1 == 1 then guarded("batter", helps.batter, di) end
    return r
end)
-- What flattens (K): whom it can't, staggers; the slam those in Devil Trigger, too. And the one in her claws doesn't react at all. DamageTypeEnum: -1 nothing (the demon's class wants more points), 2 a big stagger, 6 flat on the ground
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("getReactionDamageType"), function(args)
    local st = thread.get_hook_storage(); st.flat = nil; if not ride or not ride.k.flat then return end; local how, p = ride.k.flat[ride.act], ride.prey
    if p and sdk.to_int64(args[2]) == p.hc then st.flat = "held"; return end; if not how then return end
    guarded("flat", function()
        local from = sdk.to_managed_object(args[3]):call("get_AttackHitController"); if not from or from:get_address() ~= ride.hc then return end
        local who = sdk.to_managed_object(args[2]):get_field(b("cachedCharacter")); st.flat = how == "weak" and who and who:get_field(b("systemStatus")):read_qword(0x10) & 0x400 ~= 0 and "devil" or "plain"      -- SystemStatus.DevilTrigger
        st.who = who and who:get_type_definition():get_full_name()
    end)
end, function(r)
    local st = thread.get_hook_storage(); if not st.flat then return r end
    local was = sdk.to_int64(r) & 0xFFFFFFFF; local now = st.flat == "held" and 0xFFFFFFFF or (was == 0xFFFFFFFF or (was == 6 or was == 5) and st.flat == "devil") and 2 or was
    if st.flat ~= "held" then L("CHECK %s on %s, %s: %d > %d", ride and ride.act or "-", tostring(st.who), st.flat, was, now) end
    st.flat = nil; return now == was and r or sdk.to_ptr(now)
end)
-- the reaction itself: Player.setDamageReaction by way of V's own. Left out while he rides, whatever hit him
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("setDamageReaction"), function(args)
    if not ride and not mount and not (leave and not leave.gone) then return end
    if guarded("reaction", function() local v = getV(); return v ~= nil and sdk.to_int64(args[2]) == v:get_address() end) == true then
        return sdk.PreHookResult.SKIP_ORIGINAL
    end
end, function(r) return r end)

return function() if shared.rideHints then shared.rideHints() end end
