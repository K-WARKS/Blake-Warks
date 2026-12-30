-- Mirage Edge: a second weapon for V, made from Vergil's Force Edge form. So far: the blade, switching, Combo A, Helm Breaker, High Time, Stinger, on the ground and in the air, Million Stab.
-- The build puts this file into unlimited_blake_works.lua as one function; it uses getV, state, save and shared from there and returns its menu.
-- Needs the output of build/build_motions.py (bank 191) and build/build_mirage_edge.py (colliders, one prefab per colour).
--
-- Change Weapon (V's Controls screen, LT by default; src/controls.lua) changes between it and the cane (three bars of DT needed to draw it, nothing is spent); the cane is ready at once, the blade goes as soon as the swing
-- has no more hits. Below one bar it fades after the current move. Blade on V's back, in his left hand only during the attacks; the neutral poses are his own. While it is out there are no
-- summoned canes and no cane combo (shared.mirage tells the two modules), and B swings on press.
-- Like the cane combo, this leaves V's state machine alone: when it starts his cane attack (bank 20, motion 5000), the next swing goes in its
-- place. Near a weakened enemy V's own attack stays: that is the finish. The hits are Vergil's own request sets in a second collider file.
-- Helm Breaker (lock-on + back + B in the air) the same way, in three parts: for his cane attack in the air, for the fall after it, and for
-- the landing. In the first two he falls freely, and the script gives him the speed of Vergil's rise and drop.
-- High Time (lock-on + back + B on the ground): the slash always. With B still held when it strikes he goes up: Griffon is ordered as for V's double
-- jump and carries him, in the two motions of that jump; with full DT he goes up alone instead, with white hair. Neither: he stays, and the bars say no.
-- Stinger (lock-on + forward + B on the ground): wind-up, dash, stab. The dash needs Shadow, who is the wave under his feet as in V's side dodge (he is in that state then, with our
-- motion), or full DT (white hair). Neither: the stab on the spot, and the bars say no. It ends at an enemy, at a wall, or after 4.2 m.
-- Million Stab, once bought: B still held when Stinger is about to strike, or tapped quickly in the second swing of Combo B. One bar of DT. Three rounds of two stabs, more as long as he taps B, then the last blow; see MILLION.
-- Aerial Combo and Roulette Spin: plain B in the air, once bought, from Nero's motions, hits and effects; see NERO.
-- Stinger in the air (the same input there, once Stinger 2 is bought; once per jump, landing and an enemy step give it back): Griffon tows him by the cane for 4 m and lets go at the stab; with full DT he
-- goes alone. Neither: the stab on the spot. It stays in the state of V's cane attack in the air; the script moves him and Griffon.
local BANK, AWAY = 191, 10                               -- motion + AWAY: the rest of that swing with the left arm alone
local ARM, EMPTY, EARLY = 2, 0xFFFFFFFF, 2               -- V's motion layer for one arm (it overwrites; layer 1 adds to what is below); no motion; frames it starts before he can walk
local SWING_BANK, SWING, AIR = 20, 5000, 6000            -- his cane attack, on the ground and in the air
local FALL, LANDING = 1010, 1020                         -- in bank 0
local DRAW, KEEP = 3000.0, 1000.0                        -- DT: to draw it, to keep it
local CHANGE = 0x100                                    -- the flag of Change Weapon (GameAction 8 in V's list, src/controls.lua)
local SND = { low = 3438663417, low2 = 3664727337, short = 3913863968, short2 = 4167079872, long = 4294718180, thrust = 3217489169, back = 3569142403,
              helm = 3596298276, ground = 270035326, high = 3076249663, rush = 3316306376, stab = 2434065436, flurry = 455029363, flurry2 = 1827720080 }  -- his SND_WHS_*, HOLD_TO_BACK
local SND_NO = "SND_DF_UI_CMN_ERROR"                     -- the menus' "not enough"
-- Frames of Vergil's motions at his level 1, where every slash hits once: the blade's way to the hand and back, the request sets with their
-- windows (the 12000s are boxes before him that help near hits), the trail, the sounds. all: from here on he can walk out.
local SWINGS = {
    [10] = { next = 11, till = 119, hand = 2, back = 119, all = 66, stop = 134, trail = { { 7, 14 }, { 30, 36 } },
             hits = { { 14, 19, 402 }, { 15, 19, 12001 }, { 30, 33, 403 }, { 31, 33, 12002 } }, sounds = { { 10, SND.low }, { 27, SND.low2 }, { 85, SND.back } } },
    [11] = { next = 12, till = 112, holds = true, hand = 0, back = 112, all = 85, stop = 131, trail = { { 4, 9 }, { 17, 28 }, { 37, 42 } },
             hits = { { 5, 12, 404 }, { 7, 11, 12003 }, { 18, 25, 405 }, { 37, 45, 406 }, { 39, 45, 12005 } },
             sounds = { { 8, SND.short }, { 21, SND.short2 }, { 32, SND.long }, { 93, SND.back } } },
    [12] = { next = 13, voice = { 8, 1415886990 }, hand = 0, back = 86, all = 76, stop = 106, trail = { { 21, 34 }, { 59, 65 } }, hits = { { 23, 25, 407, 12006 } },
             sounds = { { 9, SND.thrust }, { 59, SND.back } }, fx = { { 18, "wind" }, { 25, "thrust" } } },
    -- Helm Breaker: full = what he says with full DT, "Slam it down" (build/add_lines.py); speed = of the motion; air = nothing to put away. high: the stronger landing after HIGH metres.
    [30] = { air = true, speed = 1.3, voice = { 2, 1415886990 }, full = { 459941015, 2356818523 }, hand = 1, back = 999, trail = { { 7, 99 } }, hits = { { 12, 99, 454 }, { 13, 99, 12061 } }, sounds = { { 1, SND.helm } } },
    [31] = { air = true, hand = 0, back = 999, trail = { { 0, 999 } }, hits = { { 0, 999, 455, 12062 } }, sounds = {} },
    [32] = { hand = 0, back = 50, all = 30, stop = 60, trail = {}, hits = { { 3, 5, 456 } }, high = { { 3, 5, 853 } }, sounds = { { 1, SND.ground }, { 36, SND.back } },
             fx = { { 1, "cut" }, { 1, "dust" } } },
    -- High Time: speed only for the first frames (quick). rise: from here on he goes up if B is still held. Then the hop, the lift, and alone.
    [33] = { speed = 1.3, quick = 4, rise = 21, hand = 4, back = 49, all = 55, stop = 79, trail = { { 7, 30 } }, hits = { { 21, 24, 450, 12051 } }, sounds = { { 10, SND.high }, { 49, SND.back } },
             fx = { { 21, "gash" } }, voice = { 7, 1715987554 } },
    [34] = { air = true, hand = 0, back = 42, trail = { { 0, 12 } }, hits = { { 0, 9, 450, 12051 } }, sounds = {}, fx = { { 0, "dust" } } },
    [35] = { air = true, hand = 0, back = 43, trail = { { 0, 9 } }, hits = { { 0, 6, 450, 12051 } }, sounds = {} },      -- he is caught 3 frames into the hop, so the rest of the slash is in here
    [36] = { air = true, hand = 0, back = 42, trail = { { 0, 12 } }, hits = { { 0, 9, 450, 12051 } }, sounds = {}, fx = { { 0, "dust" } } },
}
-- till: after this frame an attack starts from the top: the Yamato's 83 and 53, the Scudo's as long as the blade is still in the hand. Vergil's Mirage Edge lets a combo go on to the very end, with the blade on his back already; here only until it is there (K).
-- Combo A (K): two hits of the cane, then four of the Scudo Angelo's one-handed swings (build/build_motions.py, GROUND: why his): One, two! One, two! And through and through. A pause after the cane, and it is Combo B instead: the three above. cane: which of the two; their hits are in
-- the motion, with the numbers of src/cane_combo.lua. The blade stays on the back, or goes there from the hand, on the way that the motion's joint makes.
SWINGS[13] = { cane = 1, next = 14, till = 83, hand = 999, back = 8, trail = {}, hits = {}, sounds = {} }
SWINGS[14] = { cane = 2, next = 15, till = 53, hand = 999, back = 8, trail = {}, hits = {}, sounds = {} }
-- pace: fast between the blows and 1.2 through them, so that they fall as in Nero's combo with the pause: 24, 21, 34 frames from one to the next (kit tempo.py). go: from when on the next one comes; pressed later the pose is farther off, so the blend is longer.
-- nero: the hits are sets of his collider file, with damage of their own (build/build_mirage_edge.py, SWUNG)
SWINGS[15] = { nero = 1, black = true, next = 16, go = 46, till = 62, pace = { { 0, 1.74 }, { 22, 1.2 }, { 29, 1.93 }, { 46, 1.0 } }, hand = 2, back = 77, all = 62, stop = 92, trail = { { 17, 37 } }, hits = { { 25, 30, 32 }, { 26, 30, 33 } }, sounds = { { 17, SND.low }, { 60, SND.back } } }
SWINGS[16] = { nero = 1, black = true, next = 17, go = 34, till = 50, pace = { { 0, 1.93 }, { 18, 1.2 }, { 25, 1.32 }, { 34, 1.0 } }, hand = 0, back = 59, all = 48, stop = 74, trail = { { 13, 31 } }, hits = { { 21, 26, 34 }, { 22, 26, 35 } }, sounds = { { 14, SND.low2 }, { 43, SND.back } } }
SWINGS[17] = { nero = 1, black = true, next = 44, go = 31, till = 47, pace = { { 0, 1.32 }, { 10, 1.2 }, { 17, 2.02 }, { 31, 1.0 } }, hand = 0, back = 58, all = 46, stop = 73, trail = { { 7, 24 } }, hits = { { 13, 18, 30 }, { 14, 18, 31 } }, sounds = { { 7, SND.low }, { 41, SND.back } } }
SWINGS[44] = { nero = 1, black = true, next = 13, voice = { 34, 1415886990 }, pace = { { 0, 2.02 }, { 42, 1.2 }, { 49, 1.15 }, { 64, 1.0 } }, hand = 0, back = 89, all = 84, stop = 104, trail = { { 40, 62 } }, hits = { { 45, 50, 36 }, { 46, 50, 37 } }, sounds = { { 25, SND.high }, { 72, SND.back } } }
-- The second hit of the cane ends with the free hand at the hilt; 15 and 10 begin there, and the blade is on the back until the hand has it (hand).
local PAUSE = 34                                         -- frames of the second hit of the cane, from which on it is Combo B: 27 after the strike, as in Mirage Edge's own pause; Nero's are 24 and 28 after it, the Yamato's 32 (K: felt too long)
-- Stinger. pace: speeds of the motion, each from a frame on (Vergil's). The dash is in the first motion from frame 10 on.
SWINGS[37] = { holds = true, air = true, pace = { { 0, 1.8 }, { 10, 1.0 } }, hand = 3, back = 999, trail = { { 4, 99 } }, hits = { { 10, 99, 440, 441, 12042 } }, better = { { 10, 99, 440, 841, 12045 } }, sounds = { { 5, SND.rush }, { 11, SND.rush } },
               fx = { { 0, "wave" }, { 10, "leap" }, { 10, "rush" }, { 10, "path" }, { 14, "path" }, { 18, "rush" }, { 18, "path" }, { 22, "path" } }, voice = { 1, 1715987554 } }
SWINGS[40] = { holds = true, air = true, pace = SWINGS[37].pace, hand = 3, back = 999, trail = { { 4, 99 } }, hits = {}, sounds = { { 5, SND.rush } }, voice = SWINGS[37].voice }
SWINGS[39] = { pace = { { 0, 1.55 }, { 8, 1.0 }, { 17, 1.55 }, { 27, 1.0 } }, hand = 0, back = 60, all = 55, stop = 90, trail = { { 0, 8 } }, hits = { { 3, 8, 442, 12043 } }, better = { { 3, 8, 842, 12046 } },
               sounds = { { 0, SND.stab }, { 39, SND.back } }, fx = { { 4, "thrust" }, { 7, "dust" } } }
local RUSH, STAB, SPOT, SIDE = 37, 39, 40, 2420           -- SIDE: V's side dodge with Shadow, in bank 0
-- Million Stab: in the place of the stab that Stinger ends with, if B is held until just before it strikes; and out of Combo B as out of Vergil's combo (BarrageCombo): by tapping B in its second swing, from its first frame
-- until the next swing would begin (58). He has to press seven times, V six (K: five came by itself while he was only tapping); so holding B is free for Round Trip. Not before the last hit of that swing is over (after).
-- Motion 18 is Vergil's beginning (two stabs, `begins` frames) and then his loop (two each, `round` frames) over and over; left for 19, the last blow, when a round is over. Vergil plays three rounds after his combo, and after
-- Stinger as many as he taps for (a press within 15 frames, at most 17 rounds). V: three, then as long as he taps, at most 14 and 7 (K). sure: frame of Stinger from which on a held button is no longer a tap, when the enemy
-- is right before him.
local MILLION = { id = 18, last = 19, begins = 24, round = 16, few = 3, most = { [37] = 14, [40] = 14, [11] = 7 }, tap = 17, cost = 1000.0, sure = 13.5, combo = 11, taps = 6, after = 46,
                  early = 8, lines = { 32037752, 3841313966 } }
-- lines: "Get thee gone", "Get thee hence" (K's, add_lines.py), in turn, as Vergil has two. Vergil says his in the last blow, at 11; in these the last word is 0.6 s in and belongs on the hit (K), 27 frames into the last blow: so it is
-- settled `early` frames before the end of a round whether there is another, and the line begins there.
SWINGS[18] = { million = true, air = true, hand = 0, back = 999, trail = {}, hits = { { 10, 11.9, 482, 12081 }, { 21, 22.9, 482, 12081 } }, sounds = { { 9, SND.flurry }, { 17, SND.flurry2 } },
               fx = { { 0, "stones" }, { 0, "stones2" }, { 11, "stones" }, { 11, "stones2" }, { 12, "flurry" } } }
for i = 0, 14 do
    local s, f = SWINGS[18], MILLION.begins + MILLION.round * i
    for _, a in ipairs({ 3, 12 }) do s.hits[#s.hits + 1] = { f + a, f + a + 1.9, 482, 12081 } end
    for _, a in ipairs({ 0, 8 }) do s.sounds[#s.sounds + 1] = { f + a, SND.flurry2 } end
    for _, a in ipairs({ 0, 10 }) do s.fx[#s.fx + 1] = { f + a, "stones" }; s.fx[#s.fx + 1] = { f + a, "stones2" } end
    s.fx[#s.fx + 1] = { f, "flurry" }
end
SWINGS[19] = { pace = { { 0, 1.8 }, { 12, 1.0 } }, hand = 0, back = 93, all = 85, stop = 123, trail = { { 67, 72 } }, hits = { { 3, 8.9, 482, 12081 }, { 32, 35, 483, 12082 } }, sounds = { { 0, SND.flurry2 }, { 36, SND.stab }, { 73, SND.back } },
               fx = { { 32, "wind" }, { 33, "thrust" }, { 34, "dust" }, { 40, "stones" }, { 40, "stones2" } } }
-- Round Trip (src/round_trip.lua): thrown and called back, on the ground and in the air. throws: the frame in which the blade leaves the hand. hover: he stays up until this frame, then he falls; drops: less by so many
-- metres from one frame to another; recoil: so many metres back. All Vergil's. The called blade comes onto the back, as his.
SWINGS[1] = { air = true, pace = { { 0, 1.5 }, { 31, 1.0 } }, hand = 11, back = 999, trail = {}, hits = {}, throws = 54, sounds = { { 16, 391654599 } }, fx = { { 6, "gather" }, { 51, "gust" } }, voice = { 10, { 1140152613, 3060238766 } } }
SWINGS[2] = { air = true, pace = { { 0, 1.5 }, { 9, 1.0 } }, hand = 3, back = 999, trail = {}, hits = {}, throws = 19, sounds = { { 15, 391654599 } }, voice = { 10, 0 }, hover = 49, recoil = { 22, 36, 0.6 } }
SWINGS[2].voice[2] = SWINGS[1].voice[2]                   -- "Dance for me" and "Tie you down" in turn (K's, add_lines.py), as Vergil has two
-- 41: the arm alone, when it is back: caught, turned and put on the back, Vergil's 3010 (PutAwayForceedge), whatever else he does. puts: its sound
SWINGS[41] = { hand = 0, back = 44, stop = 58, puts = 15, trail = {}, hits = {}, sounds = {} }
SWINGS[3] = { air = true, hand = 999, back = 0, trail = {}, hits = {}, sounds = {} }
SWINGS[4] = { air = true, hand = 999, back = 0, trail = {}, hits = {}, sounds = {}, hover = 50, drops = { 30, 55, 0.35 } }
-- Drive (src/drive.lua). waves: the frames in which a slash throws one. Everything Vergil's; his voice is at 1, too ("Go to hell"). His arcs of light on the right and on the left change places, as he does.
SWINGS[38] = { pace = { { 0, 1.0 }, { 20, 1.8 }, { 52, 1.0 } }, hand = 4, back = 121, all = 118, stop = 136, trail = { { 18, 26 }, { 42, 50 } }, hits = { { 22, 25, 489 } }, waves = { 25, 47 }, sounds = { { 23, 1678330133 }, { 41, 1678330133 }, { 104, SND.back } },
               fx = { { 16, "slash" }, { 38, "slash2" } }, voice = { 1, 2968520537 } }
-- Over Drive (src/drive.lua): left in the charge (a jump), the blade goes straight to his back. His start, his loop while B is held, his release with its wave at 27, his blade's safety hit before him (12093, 60) and his line ("This is the end") at 8. Speeds his.
SWINGS[45] = { charge = true, pace = { { 0, 1.0 }, { 3, 2.3 }, { 76, 1.0 } }, hand = 0, back = 999, trail = {}, hits = {}, sounds = { { 44, 391654599 } } }
SWINGS[46] = { charge = true, pace = { { 0, 1.5 } }, hand = 0, back = 999, trail = {}, hits = {}, sounds = {} }
SWINGS[47] = { pace = { { 0, 1.35 }, { 36, 1.0 }, { 50, 0.6 }, { 63, 1.0 } }, hand = 0, back = 102, all = 102, stop = 117, trail = { { 12, 25 } }, hits = { { 19, 23.9, 12093 } }, waves = { 27 },
               sounds = { { 17, 1678330133 }, { 90, SND.back } }, fx = { { 16, "slash3" } }, voice = { 8, 1527027396 } }
-- In the air. Vergil's level 2 from the start (K: it comes with Stinger 2). Hits as on the ground; no dust, stones or leap there, and effects of its own (docs/MIRAGE_EDGE.md).
SWINGS[50] = { air = true, pace = SWINGS[37].pace, hand = 3, back = 999, trail = { { 4, 99 } }, hits = { { 10, 99, 440, 841, 12045 } }, sounds = { { 3, SND.rush } }, fx = { { 10, "air" }, { 18, "air" } }, voice = SWINGS[37].voice }
SWINGS[52] = { air = true, pace = SWINGS[37].pace, hand = 3, back = 999, trail = { { 4, 99 } }, hits = {}, sounds = { { 3, SND.rush } }, voice = SWINGS[37].voice }
SWINGS[51] = { air = true, pace = { { 0, 1.5 }, { 15, 0.5 } }, hand = 0, back = 36, trail = { { 0, 8 } }, hits = { { 3, 8, 842, 12046 } }, sounds = { { 1, SND.stab }, { 28, SND.back } }, fx = { { 4, "pierce" } } }
local AIRRUSH, AIRSTAB, AIRSPOT = 50, 51, 52
-- How Vergil goes on in them, from his jump data (pl0800: 302 "air stinger, loop", 610 "air stinger, end"), metres per frame. The wind-up and the dash have no inertia; the stab keeps a quarter of the dash's
-- speed, and the game allows 0.1 at most. The stick, over half way, pushes as well, a little less each frame: so much within 90 degrees of ahead; from there (0) to behind (1) only a part, from one value at one
-- place to another. On the spot: K, "a tiny bit".
local GOES = { kept = 0.1, nudge = 0.04, hop = 0.35, reach = 4.0, less = 0.0003 }      -- hop: on the spot the stab rises by this part of Vergil's (K: without it, it feels like falling)
local STICK = { [50] = { 0.0255, 0.545, 1.0, 1.0, 0.794 }, [51] = { 0.065, 0.0, 0.2, 0.2, 0.0 } }
local CLIMBS, FALLING = { [50] = { 0.8, 10 }, [51] = { 1.0, 19 }, [52] = { 0.0, 10 } }, 9      -- Vergil's height in them: so many metres over so many frames; in the stab the fall takes over at this frame
-- Nero's Aerial Combo and Roulette Spin (docs/MIRAGE_EDGE.md, "Nero in the air"): plain B in the air. His frames; hits from his own collider file; nothing is mirrored, he has the sword in the left hand.
-- Full DT buys the airtime (K): with it V stays up as Nero does. Without it the first swing of a jump holds his height, and every later one sinks by `sink` per frame more: as Nero in his third round.
-- Roulette: B again after a pause (`pause`: frames of the second swing), once per jump, only with full DT.
local NERO = { first = 60, second = 61, third = 62, roulette = 63, again = { [60] = 40, [61] = 51 }, pause = 30, sink = 6 * 0.0065, count = 0, spun = false, own = 0.75,
    kept = { [60] = 0.25, [61] = 0.25, [62] = 0.25, [63] = 0.155 },      -- how much of the speed he had goes on (jump data 100-103); V's own attack there keeps `own`
    up = { [60] = { 38, { 0, 0 }, { 6, 0.055 }, { 12, -0.075 }, { 16, -0.1446 }, { 21, 0.02 }, { 35, 0.015 }, { 39, -0.1387 } }, [61] = { 44, { 0, 0 }, { 12, -0.2325 }, { 17, -0.035 }, { 30, -0.04 }, { 45, -0.6375 } },
           [62] = { 43, { 0, 0 }, { 16, -0.26 }, { 21, -0.0718 }, { 40, -0.0718 }, { 44, -0.2232 } }, [63] = { 59, { 0, 0 }, { 6, -0.5 }, { 13, 0.9654 }, { 30, 2.0 }, { 50, 1.0272 }, { 60, -0.0426 } } },      -- he falls from the first number on; his height: frame, metres
    rcol = "Collision/CharacterCollider/Player/pl0200_UBW_Nero.rcol",
    fx = { arc1 = { id = 941, file = "efd_03_pl0000_000_00", at = { 0.0, 1.7, 0.25 }, turn = { 0.0, 50.0, 140.0 } }, arc2 = { id = 942, file = "efd_03_pl0000_000_00", at = { 0.0, 1.8, 0.0 }, turn = { -10.0, -10.0, -130.0 } },
           arc3 = { id = 943, file = "efd_03_pl0000_000_00", at = { 0.25, 1.5, -0.2 }, turn = { 40.0, 0.0, 20.0 }, scale = 0.8 }, whirl = { id = 944, file = "efd_wp00_001_004_00", at = { 0.0, 0.0, 0.0 } } },
    full = { [65] = 112, [66] = 113, [67] = 114 },       -- the same hits with all of Nero's DT instead of half: once Roulette is bought (K)
    lift = 0.5 }                                         -- metres he rises in a swing straight out of Roulette
do
    local grunt = 2124597612                             -- SND_AUTO_PL0200_V_ATK_M, as in Combo A
    SWINGS[60] = { air = true, nero = 1, hand = 3, back = 47, trail = { { 8, 23 } }, hits = { { 16, 19, 65 }, { 18, 19, 64 } }, sounds = { { 8, SND.low }, { 45, SND.back } }, fx = { { 11, "arc1" } }, voice = { 8, grunt } }
    SWINGS[61] = { air = true, nero = 2, hand = 0, back = 51, trail = { { 6, 17 } }, hits = { { 12, 15, 66 }, { 14, 15, 68 } }, sounds = { { 5, SND.low2 }, { 50, SND.back } }, fx = { { 9, "arc2" } } }
    SWINGS[62] = { air = true, nero = 3, hand = 0, back = 54, trail = { { 10, 21 } }, hits = { { 13, 16, 67 }, { 15, 16, 72 } }, sounds = { { 4, SND.high }, { 50, SND.back } }, fx = { { 10, "arc3" } }, voice = { 7, grunt } }
    SWINGS[63] = { air = true, nero = 4, hand = 0, back = 51, trail = { { 8, 34 } }, hits = { { 10, 12, 69 }, { 17, 19, 70 }, { 24, 26, 71 } }, sounds = { { 1, SND.helm }, { 45, SND.back } }, fx = { { 8, "whirl" } }, voice = { 2, 1415886990 } }
    STICK[60], STICK[61], STICK[62], STICK[63] = { 0.02, 0.0, 0.2, 0.2, 0.0 }, { 0.0175, 0.0, 0.2088, 0.194, 0.0 }, { 0.015, 0.0, 0.1088, 0.198, 0.0 }, { 0.0125, 0.0, 1.0, 1.0, 1.0 }
end
NERO.kept[2], NERO.kept[4], STICK[2], STICK[4] = 0.3, 0.3, { 0.045, 0.0, 0.2, 0.2, 0.0 }, { 0.03, 0.0, 0.2, 0.2, 0.0 }      -- Round Trip's: his jump data 300 and 611
NERO.fx.gather = { id = 961, file = "efd_03_pl0800_004_100", joint = "L_WeaponHand", at = { 0.0, 0.0, 0.0 }, life = 0.5 }
-- Out of Roulette he is on his way down and the enemy whom its last hit threw is above him: the next swing carries him up a little, before it strikes
function NERO.eased(f) local x = math.max(0.0, math.min(1.0, f / 14)); return x * x * (3 - 2 * x) end
function NERO.height(id, f)                              -- a smooth curve through his keys that nowhere goes beyond them
    local k = NERO.up[id]; local n = #k
    if f <= 0 then return 0.0 elseif f >= k[n][1] then return k[n][2] end
    local function flat(i) return (k[i + 1][2] - k[i][2]) / (k[i + 1][1] - k[i][1]) end
    local function slope(i)
        if i == 2 then return 0.0 elseif i == n then return flat(n - 1) end
        local a, e = flat(i - 1), flat(i); return a * e <= 0 and 0.0 or 2 * a * e / (a + e)
    end
    local i = 2; while f > k[i + 1][1] do i = i + 1 end
    local a, e, d = k[i], k[i + 1], k[i + 1][1] - k[i][1]; local t = (f - a[1]) / d
    return (2 * t ^ 3 - 3 * t ^ 2 + 1) * a[2] + (t ^ 3 - 2 * t ^ 2 + t) * d * slope(i) + (3 * t ^ 2 - 2 * t ^ 3) * e[2] + (t ^ 3 - t ^ 2) * d * slope(i + 1)
end
local READY, STEP, REACH, FARTHER = 10, 0.48, 4.2, 5.64                 -- RUSH: the dash begins at this frame; metres per frame in it (DASH in build_motions.py); metres of it at level 1 and 2: with the wind-up some 5 and 6.9 (K). better: the hits of Vergil's level 2
local UPWARD, HOP, LIFT, ALONE = 33, 34, 35, 36
local THROW = 9000                                       -- Gambit's throw in bank 0, 100 more in the air: the blade is on his back at once
local MISS, CAUGHT = 1070, 1060                          -- V's double jump in bank 0: Griffon is not there yet; hanging from him
local CANE_BUTTON = 0x1000                               -- app.PadInput.Special0, B by default
local HELM, DROP, LAND = 30, 31, 32
-- his height over the wind-up (frame, metres), then metres per frame: at first, more each frame, at most (Vergil's has no limit)
local RISE, FALLS, HIGH = { { 0, 0.0 }, { 11, 0.487 }, { 18, 0.045 } }, { 0.5, 0.15, 1.5 }, 6.0
local GRAVITY = 0.008                                    -- what the game takes off each frame; given back
local FIRST, ONTO, PAUSED = 13, 15, 10                    -- of a combo; after the cane: Nero's, or Vergil's
-- where the blade is: Vergil's own offset on the chest, mirrored, and a little closer (K). The motions have the same place in them.
local BACK = { x = 0.145, y = 0.229, z = -0.125, q = { 0.088, -0.096, -0.731, 0.67 } }
local RCOL = "Collision/CharacterCollider/Player/pl0200_UBW_Mirage.rcol"
local SLASH = "VFX/EffectEditer/EFD_Player/%s/efd_03_pl0800_004_%s.efx"
local AURA, APPEAR, PLAIN, LEVEL0 = 0, 11, 4, 11     -- effects in container 1 of the weapon; PLAIN has no emitter groups, LEVEL0 asks for that of concentration 0
local TRAIL = 100                                        -- ours, added to the weapon's; the others are added to V's own
local THRUST = { thrust = { id = 901, file = "20", at = { 0.0, 0.9, 2.4 } }, wind = { id = 902, file = "102", at = { 0.2, 0.2, 1.2 } }, rush = { id = 907, file = "24", at = { 0.2, 0.0, 0.0 } },
                 air = { id = 931, file = "101", at = { 0.2, 0.0, 0.0 }, group = "人_集中0_空中", rest = "人_集中2_空中" }, flurry = { id = 933, file = "40", at = { 0.0, 0.0, 0.0 }, root = true }, pierce = { id = 932, file = "20", at = { 0.0, 1.4, 2.4 }, relation = 1 },
                 slash = { id = 934, file = "62", at = { 0.0, 1.0, 0.0 }, turn = { -8.0, 0.0, 60.0 }, scale = 1.2, life = 0.5 }, slash2 = { id = 935, file = "62", at = { 0.0, 1.0, 0.0 }, turn = { -8.0, 0.0, 120.0 }, scale = 1.2, life = 0.5 },
                 slash3 = { id = 936, file = "63", at = { 0.0, 1.0, 0.0 }, life = 0.5 } }      -- in the air: Vergil's 4-208 and 4-203
local PLAINLY, LEVEL2 = 20, 13                           -- in our files, what isn't blue for Vergil is a group of its own (build_mirage_edge.py): asked for by id + this, not coloured
local GROUND = { cut = { id = 903, path = "VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_003_06.efx", joint = "Null_Offset", at = { 0.18, 0.0, 1.35 }, relation = 1, floor = 1.5 },      -- as they are: no blue in them
                 dust = { id = 904, path = "VFX/EffectEditer/EFD_Common/EFD_Move/efd_03_move_004_01.efx", at = { 0.0, 0.0, 0.0 }, floor = 1.5 },
                 gash = { id = 906, path = "VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_003_04.efx", joint = "Null_Offset", at = { 0.8, 0.0, 1.1 }, turn = { 0.0, -8.0, 0.0 }, relation = 1, floor = 1.5 },
                 path = { id = 911, path = "VFX/EffectEditer/EFD_Common/EFD_Move/efd_03_move_003_01.efx", at = { 0.0, 0.0, 0.0 }, relation = 1, floor = 1.5 },      -- dust and little stones, again and again along Vergil's dash
                 stones = { id = 949, path = "VFX/EffectEditer/EFD_Common/EFD_Move/efd_03_move_004_10.efx", at = { 0.6, 0.0, 1.5 }, relation = 1, floor = 0.5, scale = { 0.7, 0.8, 0.7 } },      -- Million Stab's, two at a time
                 stones2 = { id = 950, path = "VFX/EffectEditer/EFD_Common/EFD_Move/efd_03_move_004_10.efx", at = { 0.0, 0.0, 1.5 }, turn = { 0.0, 180.0, 0.0 }, relation = 1, floor = 0.5, scale = { 0.7, 0.8, 0.7 } },
                 gust = { id = 962, path = "", at = { 0.0, 0.0, 0.0 }, relation = 1 },      -- Round Trip's; coloured in the file, so it depends on the blade's
                 leap = { id = 910, path = "VFX/EffectEditer/EFD_Common/EFD_Move/efd_03_move_001_01.efx", at = { 0.0, 0.0, 0.0 }, relation = 1, floor = 1.5 } }     -- floor: put on the ground, sought this far up and down
-- Shadow as a wave: hers of V's dodge to the right, turned ahead and made as long as the dash of level 1 and 2 (build_mirage_edge.py)
local WAVES, SHADOW_SOUND = {}, 1071587432                -- SND_MOT_PL0200_SHADOW_SUPPORT_DODGE
for i = 1, 2 do WAVES[i] = { id = 912 + i, path = "VFX/EffectEditer/EFD_Player/UBW_colou4/efd_03_pl0200_100_01_" .. i .. ".efx", at = { 0.0, 0.0, 0.0 } } end
local COME, SHINE, RED = 908, 0.88, 0.48                          -- when it appears and when it goes: "Becoming Vergil: aura", that bright
local CALLED, GONE = 3005048639, 160354771              -- in V's own sounds: two of those for calling a familiar, for appearing and going
-- by the colour setting of the canes: prefab, trail folder, the two colours of the glow in the blade's material
local LOOKS = { { 5, "UBW_colou5", { 0.133, 0.036, 0.514 }, { 0.42, 0.3, 1.0 } },      -- V's: his lit cane's 4212ff, the high end paler (to be K's pick)
                { 0, "UBW_colou0", { 0.0, 0.188, 0.514 }, { 0.196, 0.792, 0.988 } }, { 4, "UBW_colou4", rgb = { 0.2, 0.055, 0.682 } },
                { 4, "UBW_colou4" } }      -- deep violet and custom: grey files, coloured here
local CUSTOM = 4

local tune = state.mirage or {}; state.mirage = tune
for _, k in ipairs({ "version", "come", "shine", "go", "comeSound", "goSound", "line", "glow", "red", "trail", "reach", "wave", "puddle", "flash", "flashes", "airSounds", "airLine", "spinLine", "spinLift", "last", "bright", "blend", "x", "y", "z" }) do tune[k] = nil end        -- of older versions: K's picks are fixed now
if type(tune.enabled) ~= "boolean" then tune.enabled = true end
local INTO = 6.0                                         -- frames into the first swing

local time = 0.0
local function L(fmt, ...) log.info(string.format("[UBW mirage] t=%.2f " .. fmt, time, ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local function component(c, t) return c:call("getComponent(System.Type)", sdk.typeof(t)) end
local kept = {}
local function holder(kind, path)                        -- resources, loaded once
    if not kept[path] then
        local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end
        kept[path] = r:add_ref():create_holder(kind .. "Holder"):add_ref()
    end
    return kept[path]
end

-- 1) the blade
local blade, asked = nil, nil                            -- the blade while it exists; "draw"/"cane" from Change Weapon
local prefabs = {}
local function load(look)
    local path = string.format("Prefab/Character/Player/Weapon/ubw_mir%d_forceedge.pfb", look[1]); local f = prefabs[path]
    if not f then
        f = sdk.create_instance("via.Prefab"):add_ref(); f:call(".ctor"); f:call("set_Path", path); f:call("set_Standby", true); prefabs[path] = f
    end
    return f:call("get_Ready") and f or nil
end
local function place(where)                              -- "back" or "hand"
    local t = blade.tr; blade.place = where
    if where == "hand" then
        t:call("set_ParentJoint", "L_WeaponHand"); t:call("set_LocalPosition", Vector3f.new(0, 0, 0)); t:call("set_LocalRotation", Quaternion.new(1, 0, 0, 0))
    else
        t:call("set_ParentJoint", "Chest"); t:call("set_LocalPosition", Vector3f.new(BACK.x, BACK.y, BACK.z))
        t:call("set_LocalRotation", Quaternion.new(table.unpack(BACK.q)))
    end
end
local function material(values, of)                      -- by variable name: a number or { r, g, b }; of: another mesh than the blade's
    local m = of or blade.mesh
    for i = 0, m:call("get_MaterialNum") - 1 do
        for k = 0, m:call("getMaterialVariableNum", i) - 1 do
            local x = values[tostring(m:call("getMaterialVariableName", i, k))]
            if type(x) == "table" then m:call("setMaterialFloat4", i, k, Vector4f.new(x[1], x[2], x[3], 1.0)) elseif x then m:call("setMaterialFloat", i, k, x) end
        end
    end
end
local function solid()                                   -- how opaque the blade is now: what it fades from
    local m, out = blade.mesh, {}
    for i = 0, m:call("get_MaterialNum") - 1 do for k = 0, m:call("getMaterialVariableNum", i) - 1 do
        local name = tostring(m:call("getMaterialVariableName", i, k)); if name == "DissolveTransparent" or name == "AlphaValue" then out[name] = m:call("getMaterialFloat", i, k) end
    end end
    return out
end
local function request(oem, go, id, rgb)                 -- container 1 of either object; rgb colours it (shared.tinted is read while it is made)
    local key = go:get_address(); local was = shared.tinted[key]; shared.tinted[key] = rgb or was
    local ok, c = pcall(oem.call, oem, "requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 1, id, -1); shared.tinted[key] = was
    if not ok then error(c) end
    if not c then error("effect " .. id .. " did not start") end
    return c:add_ref()
end
local function effect(id) return request(blade.oem, blade.go, id) end
local function text(x) return sdk.create_managed_string(x) end
local function add(to, like, id, path, e)                -- one more entry in an object's own effects, as a copy of one of the weapon's
    local data = to:call("getStandardData", 1, -1); if not data then error("no effect data") end
    local old = data:call("getElementFromID", id); local el = old
    if not el then
        local src = blade.oem:call("getStandardData", 1, -1):call("getElementFromID", like); if not src then error("no effect " .. like) end
        el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref(); el:call(".ctor"); src:call("CopyTo", el)
        el:set_field("ID", id); el:call("setResourcesCount", 1); el:set_field("RelationType", 0); el:set_field("ParentDegree", 0); el:set_field("RelationChildId", -1)
        if e.group then                                  -- another emitter group than the copy's. The list is the copy's own, what is in it isn't (CopyTo)
            local p = sdk.create_instance("via.effect.script.GroupNameParameter"):add_ref(); p:call(".ctor"); p:set_field("Enable", true); p:set_field("GroupName", text(e.group))
            el:get_field("GroupNameParameters"):call("set_Item", 0, p)
        end
    end
    el:call("setResources", 0, holder("via.effect.EffectResource", path))
    el:set_field("JointName", text(e.joint or "")); el:set_field("Offset", Vector3f.new(table.unpack(e.at)))
    if e.relation then el:set_field("RelationType", e.relation) end
    if e.floor then el:set_field("IsLanding", true); el:set_field("SearchTerrainDistance", e.floor) end
    if e.scale then local x = type(e.scale) == "table" and e.scale or { e.scale, e.scale, e.scale }; el:set_field("Scale", Vector3f.new(table.unpack(x))) end
    if e.turn then el:set_field("Rotation", Vector3f.new(table.unpack(e.turn))); el:set_field("RotationOrder", 2) end
    if not old then data:get_field("Elements"):call("Add", el) end
end
local function grey(id, name, feet) add(blade.body, PLAIN, id, string.format("VFX/EffectEditer/EFD_Player/UBW_colou4/efd_03_%s.efx", name), { joint = not feet and "Chest" or nil, at = { 0.0, 0.0, 0.0 } }) end
local function addEffects()                              -- Vergil's attack motions name these; they live in his own effects
    add(blade.oem, LEVEL0, TRAIL, string.format(SLASH, blade.look[2], "10"), { at = { -0.04, 0.0, 0.0 }, turn = { 0.0, 3.7, 0.0 } })
    for _, e in pairs(THRUST) do
        local path = string.format(SLASH, blade.look[2], e.file)
        local function where(group) return { joint = not e.root and "Null_Offset" or nil, at = e.at, relation = e.relation, turn = e.turn, scale = e.scale, group = group } end
        add(blade.body, LEVEL0, e.id, path, where(e.group)); add(blade.body, LEVEL2, e.id + PLAINLY, path, where(e.rest))
    end
    for _, e in ipairs({ GROUND.cut, GROUND.dust, GROUND.gash, GROUND.path, GROUND.stones, GROUND.stones2, GROUND.leap }) do add(blade.body, PLAIN, e.id, e.path, e) end
    add(blade.body, PLAIN, GROUND.gust.id, string.format("VFX/EffectEditer/EFD_Player/%s/efd_03_pl800_300_00.efx", blade.look[2]), GROUND.gust)
    for _, e in ipairs(WAVES) do add(blade.body, PLAIN, e.id, e.path, e) end
    for _, e in pairs(NERO.fx) do add(blade.body, PLAIN, e.id, string.format("VFX/EffectEditer/EFD_Player/%s/%s.efx", blade.look[2], e.file), e) end
    grey(COME, "pl0200_600_00", true)
    add(blade.body, PLAIN, NERO.GLEAMS[1].id, NERO.GLEAMS[1].path, { at = { 0.0, 0.0, 0.0 } }); add(blade.oem, PLAIN, NERO.GLEAMS[2].id, NERO.GLEAMS[2].path, { at = { 0.0, 0.0, 0.0 } })
end
local running = {}                                       -- some of them loop: told to end after a while
local function onV(id, life, rgb) local c = request(blade.body, blade.vgo, id, rgb); running[#running + 1] = { c, time + life }; return c end
local function sound(id, own)                            -- own: from V's container, else the weapon's
    local wc = component(own and blade.vgo or blade.go, "via.wwise.WwiseContainer"); if wc then wc:call("trigger(System.UInt32)", id) else error("no sound container") end
end
local function full(v) return v:call("get_devilTriggerGauge") >= v:call("get_maxDevilTriggerGauge") - 1.0 end
-- The flash that says "the pause is over, press now", as at Nightmare's eye and on the Proto Angelo's sword (K, 2026-12-30): at the hilt, where a pause leads somewhere else: Combo B, and Roulette Spin if he may. Two of the game's to pick from: the Proto Angelo's glint for his command to the Scudos, whose layers
-- hang on L_WeaponHand by themselves, V's joint for the blade, on his back too; and Vergil's "Just Judgement Cut, ready", which hangs on the root of who has it: the blade. The sound is that of Nightmare's eye, at V's place; it swells, so it begins sooner
NERO.GLEAMS = { { id = 965, path = "VFX/EffectEditer/EFD_Enemy/EFD_em0601/efd_03_em0601_001_00.efx" }, { id = 966, path = "VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_003_20.efx" }, sound = 0xE2E66129, ahead = 4 }
tune.gleam, tune.tempo = tune.gleam or 1, tune.tempo or 1.0
function NERO.gleam(v, id, from, f)
    local at = id == 14 and PAUSE or id == NERO.second and NERO.pause; if not at or f < at - NERO.GLEAMS.ahead or from >= at then return end
    if id == 14 then if not shared.skill("comboB") then return end elseif not shared.skill("roulette") or NERO.spun or not full(v) then return end
    if from < at - NERO.GLEAMS.ahead then guarded("its sound", function() local n = v:call("get_nightmare"); local wc = n and component(n:call("get_GameObject"), "via.wwise.WwiseContainer"); if wc then wc:call("trigger(System.UInt32, via.vec3)", NERO.GLEAMS.sound, v:call("get_position")) end end) end
    if f >= at then local g = NERO.GLEAMS[tune.gleam]; if tune.gleam == 1 then guarded("gleam", onV, g.id, 2.0) else guarded("gleam", request, blade.oem, blade.go, g.id, blade.hue and blade.glow.EmissiveColor_High) end end
end
local function trail(on)
    if not blade then return end
    if on and not blade.trail then blade.trail = effect(TRAIL)
    elseif not on and blade.trail then blade.trail:call("finishAll"); blade.trail = nil end
end
local function coloured(life)                        -- bright violet drifts to pink where the game cuts it off at blue (all its pictures are grey): less red here
    local c = blade.glow.EmissiveColor_High; local red = blade.hue and c[3] > c[1] and RED or 1.0
    if running.come then try(running.come.call, running.come, "killAll") end              -- two at once flicker: of its colour shift circles the game shows one per frame, now this, now that
    for i = #running, 1, -1 do if running[i][1] == running.come then table.remove(running, i) end end
    running.come = nil; running.come = onV(COME, life, { c[1] * SHINE * red, c[2] * SHINE, c[3] * SHINE })
end
local letGo
local function remove()
    if not blade then return end
    if blade.away then try(function() letGo(getV(), 4.0) end) end                                           -- or his arm would stay where it is
    if blade.hue then shared.tinted[blade.hue] = nil end
    local go = blade.go; blade = nil; shared.mirage = false
    guarded("destroy", function() sdk.find_type_definition("via.GameObject"):get_method("destroy(via.GameObject)"):call(nil, go) end)
end
local function draw(v)
    local look = LOOKS[state.canes.colour] or LOOKS[1]; local prefab = load(look); if not prefab then L("the prefab is not loaded yet"); return end
    local body = v:call("get_GameObject"):call("get_Transform"); local go = prefab:call("instantiate(via.vec3)", body:call("get_Position")); if not go then error("no blade") end
    go = go:add_ref(); blade = { go = go, tr = go:call("get_Transform"), look = look, v = v:get_address(), vgo = v:call("get_GameObject"), born = time }
    local c = state.canes; local rgb = c.colour == CUSTOM and { c.r, c.g, c.b } or look.rgb
    if rgb then
        blade.hue = go:get_address(); shared.tinted[blade.hue] = rgb
        look = { look[1], look[2], { rgb[1] * 0.514, rgb[2] * 0.514, rgb[3] * 0.514 }, rgb }
    end
    blade.mesh, blade.oem = component(go, "via.render.Mesh"), component(go, "via.effect.script.ObjectEffectManager")
    blade.body = component(blade.vgo, "via.effect.script.ObjectEffectManager")
    blade.mesh:call("set_DrawDefault", false)            -- its colour comes a frame later: until then it would be seen in Vergil's blue
    blade.tr:call("set_Parent", body); place("back"); shared.mirage = true
    blade.glow = { EmissiveColor_Low = look[3], EmissiveColor_High = look[4] }
end
local function dressUp()                                 -- once its components are awake, a frame after it was made
    guarded("material", material, blade.glow); guarded("effect data", addEffects)
    guarded("aura", function() blade.aura = effect(AURA) end)
    guarded("appear flash", effect, APPEAR)
    guarded("appear", coloured, 0.6); guarded("sound", sound, CALLED, true)
end
local FADE, LINGER = 0.15, 1.2                           -- the mesh is gone after one, its effects after the other
local function vanish()
    if blade.going then return end
    blade.going = time; shared.mirage = false; blade.solid = guarded("solid", solid) or {}
    if blade.away then guarded("arm", letGo, getV(), 8.0) end
    guarded("trail", trail, false); if blade.aura then guarded("aura", blade.aura.call, blade.aura, "finishAll"); blade.aura = nil end
    guarded("vanish", coloured, 0.6); guarded("sound", sound, GONE, true)
end

-- 2) no: the missing bars of the DT gauge light up red, twice, with the menu's "no" sound. The inside of a bar is drawn by its state STAGE,
-- frame 0 to 100 = how full (that is how the game fills the one in progress); an empty bar is filled like that, coloured, and emptied again. It stays
-- in STAGE: its other state, DEFAULT, sets nothing, so the bar would stay full and grey.
-- A ColorScale over 1 glows. It must be set this late in the frame: earlier, the game sets its own again.
local hud, refused, lit = nil, nil, nil
local PULSE, GLOW = 0.45, 8.0                            -- seconds; how bright
local function fill(b, frame) b.n:call("set_PlayState", "STAGE"); b.n:call("set_PlayFrame", frame); b.n:call("set_Play", false) end
local function copy(c) local w = try(function() return c.w end); return w and Vector4f.new(c.x, c.y, c.z, w) or Vector3f.new(c.x, c.y, c.z) end
local function bars(red, over)
    if not lit then
        lit = {}
        for i = refused.from, refused.to do
            local o, n = hud.g:get_field("c_DT_gauge"):call("get_Item", i), hud.g:get_field("c_gauge_in"):call("get_Item", i)
            lit[#lit + 1] = { i = i, o = o, n = n, scale = copy(o:call("get_ColorScale")), offset = copy(o:call("get_ColorOffset")), inner = copy(n:call("get_ColorScale")) }
        end
    end
    for _, b in ipairs(lit) do
        local s, off, a = b.scale, b.offset, b.inner
        if over then
            b.o:call("set_ColorScale", s); b.o:call("set_ColorOffset", off); b.n:call("set_ColorScale", a)
            local dt = getV():call("get_devilTriggerGauge") - b.i * 1000
            if dt < 1000 then fill(b, math.max(dt, 0) / 10) end                      -- one that got full meanwhile stays so
        else                                             -- red over what is really in it, and nothing of a full bar's purple: what is in it turns red
            -- first, and only then the red fills the rest. Never transparent: frame 0 is the dark grey of an empty bar, and without it there is a hole
            local is = math.max(0, math.min(100, (getV():call("get_devilTriggerGauge") - b.i * 1000) / 10)); local first = math.min(red / 0.3, 1.0)
            fill(b, is + (100 - is) * math.max(0, math.min(1, (red - 0.3) / 0.6)))
            b.n:call("set_ColorScale", Vector4f.new(a.x + (GLOW - a.x) * first, a.y * (1 - first), a.z * (1 - first), a.w))
            b.o:call("set_ColorScale", Vector4f.new(s.x + (GLOW - s.x) * red, s.y * (1 - red), s.z * (1 - red), s.w))
            b.o:call("set_ColorOffset", try(function() return off.w end) and Vector4f.new(off.x + red * 0.9, off.y, off.z, off.w) or Vector3f.new(off.x + red * 0.9, off.y, off.z))
        end
    end
    if over then lit = nil end
end
sdk.hook(sdk.find_type_definition("app.ui1016GUI"):get_method("doUpdate"), function(args)                   -- which HUD there is
    local at = sdk.to_int64(args[2]); if hud and hud.at == at then return end
    guarded("gauge", function() hud = { at = at, g = sdk.to_managed_object(args[2]):add_ref() }; lit = nil end)
end, function(r) return r end)
re.on_pre_application_entry("LateUpdateBehavior", function()
    if not refused or not hud then return end
    local age = time - refused.at; local over = age > 2 * PULSE
    if not guarded("bars", function() bars(math.sin(math.pi * age / PULSE) ^ 2, over); return true end) or over then refused, lit = nil, nil end
end)
local function refuse(dt, need)                          -- need: how many bars it takes
    if lit then guarded("bars", bars, 0, true) end       -- pressed again meanwhile: from the start
    refused = { at = time, from = math.floor(dt / 1000), to = (need or DRAW / 1000) - 1 }
    sdk.find_type_definition("app.MenuSound"):get_method("triggerSystem(System.String)"):call(nil, SND_NO)
end
shared.refuse = refuse                                   -- for the cane when it bounces off

-- 3) the hits: Vergil's collider file as one more group of V's
local group = nil
local function colliders(v)                              -- the group's index, once the engine has it; Nero's is the one after it
    local rsc = v:call("get_cachedRequestSetCollider"); if not rsc then return nil end
    if not group or group.rsc ~= rsc:get_address() then
        group = { rsc = rsc:get_address(), index = 1 }
        for i, path in ipairs({ RCOL, NERO.rcol }) do
            if rsc:call("getRequestSetGroupsCount") <= i then                                              -- after a script reset ours are still there
                local g = sdk.create_instance("via.physics.RequestSetCollider.RequestSetGroup"):add_ref(); group[i] = g
                g:call("set_Resource", holder("via.physics.RequestSetColliderResource", path)); rsc:call("setRequestSetGroupsCount", i + 1); rsc:call("setRequestSetGroups", i, g)
            end
        end
    end
    local function there(i, id) return try(rsc.call, rsc, "getRequestSetUserData(System.UInt32, System.UInt32)", i, id) end
    if not group.ready and there(1, 408) and there(2, 65) then group.ready = true end
    return group.ready and group.index or nil
end
local function strike(v, ids, nero)
    local index = colliders(v); if not index then error("the colliders are not ready") end
    local hc = v:call("get_cachedHitController"); local own = hc:get_field("ColliderAssetIndex")
    hc:set_field("ColliderAssetIndex", nero and index + 1 or index)
    local ok, e = pcall(function() for i = 3, #ids do hc:call("requestCollider", nero and shared.skill("roulette") and NERO.full[ids[i]] or ids[i], nil) end end)
    hc:set_field("ColliderAssetIndex", own); if not ok then error(e) end
end
local playing = nil                                      -- the swing: { id, at = last frame, hits }
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    if not playing then return end
    guarded("hit", function()
        local v = getV(); local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController")
        if not v or not from or from:get_address() ~= v:call("get_cachedHitController"):get_address() then return end
        local dying = sdk.to_managed_object(args[2]):call("isStateDying")
        if dying then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end
    end)
end, function(r) return r end)

-- Stinger's dash ends where Vergil's does: at the first one whom set 440 touches, a box that does no damage and reaches 1.45 m. The hits of the dash reach 3.5 m.
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("callbackAttackCheckHit"), function(args)
    if playing then guarded("check", function()
        local v = getV(); if v and v:call("get_cachedHitController"):get_address() == sdk.to_managed_object(args[2]):get_address() then playing.met = true end
    end) end
end, function(r) return r end)

-- 4) the swings
local function layer(v, i) return v:call("get_cachedMotion"):call("getLayer", i) end
local function arm(v)                                    -- the arm's layer, and whose motion is on it: "ours", "free", or nil for V's own (the book, a landing)
    local l = layer(v, ARM); local b, id = l:call("get_MotionBankID"), l:call("get_MotionID")
    return l, b == BANK and id > AWAY * 2 - 1 and "ours" or id == EMPTY and "free" or nil
end
local function away(v, swing, f)                         -- the left arm goes on with this swing on its own, if its layer is free
    local l, whose = arm(v); if not whose then return end
    local s = SWINGS[swing]; local from = s.all - EARLY
    l:call("changeMotion", BANK, swing + AWAY, math.max(f, from), f < from and 8.0 or 0.0, 2, 1); blade.away = swing
end
letGo = function(v, frames)
    local l, whose = arm(v); if whose == "ours" then l:call("changeMotion", 0, EMPTY, 0.0, frames, 2, 1) end
    blade.away = nil
end
local last, at = nil, 0.0                                -- V's motion and its frame one frame ago
local function height(v) return v:call("get_GameObject"):call("get_Transform"):call("get_Position").y end
local lift
local dash = nil                                         -- Stinger's dash: { shadow, griffon or alone, ask = the familiar has to be called yet, two = level 2, air, x, z, f, stuck }
local DASHING = { [18] = true, [37] = true, [39] = true, [50] = true, [51] = true }
local spent = false                                      -- the one in the air, until he lands or steps on an enemy (K)
local tow = nil                                          -- Griffon with him in it: { on, at, joint, told }
-- V's dodge runs for one frame before ours takes its place, and that is enough for its motion to start its own wave, beside him. The game's switch for the effects in motions
-- is set by its field: the setter would also kill what is playing.
local muted = nil
local function mute(oem) if muted then try(muted.set_field, muted, "disableVFXTriggerTrack", false) end; muted = oem; if oem then oem:set_field("disableVFXTriggerTrack", true) end end
local climb, white = nil, false                            -- on the way up: { at, alone }; white hair, until he is on the ground again
local SHADOW, GRIFFON = { get = "get_shadow", enabled = "<isEm5801Enable>k__BackingField" }, { get = "get_griffon", enabled = "<isEm5800Enable>k__BackingField" }
local TOW = { get = GRIFFON.get, enabled = GRIFFON.enabled, servant = 1, order = "GlideSupport", summon = 12 }      -- as for V's glide
local function familiar(v, who)                          -- its controller and status, if it can help: it drops what it is doing; only a dead one can't
    local s = v:call(who.get); if not s or not v:get_field(who.enabled) then return end
    local c = s:call("get_cachedServantController"); if not c or not c:call("get_isSupport") then return end
    local status = c:get_field("<status>k__BackingField"); if status == 1 or status == 2 or status == 0 or status == 5 then return c, status end      -- with him, on his own, in the tattoos, taunting
end
local function helper(v) return shared.drill and shared.drill.on() and "drill" or full(v) and "alone" or familiar(v, SHADOW) and "shadow" or nil end      -- what carries Stinger
local function airHelper(v) return full(v) and "alone" or familiar(v, TOW) and "griffon" or nil end
local function next(v, was, b, id, f)                    -- the motion to put in the place of V's, its blend, and the frame to begin at
    if not blade or blade.going then return end
    if dash and b == 0 and id == SIDE and was == RUSH then return RUSH, 0.0, playing and math.max(playing.at, 0.0) or 0.0 end
    if climb and b == 0 and id == MISS then return climb.alone and ALONE or HOP, 0.0 elseif climb and b == 0 and id == CAUGHT then return LIFT, 5.0 end
    if was == HELM or was == DROP then                   -- these two go on whatever he has pressed since
        if b == 0 and id == FALL then return DROP, 2.0 elseif b == 0 and id == LANDING then return LAND, 2.0 end
    end
    if b ~= SWING_BANK or not (id == SWING and (was ~= "swing" or f < at) or id == AIR and (was ~= "air" or f < at)) then return end
    if not blade.leave and shared.ready(v) then local new, blend = shared.trip.next(v, id == AIR); if new then return new, blend end end      -- Round Trip: thrown or called, whatever else B could be
    if blade.leave or v:call("get_devilTriggerGauge") < KEEP or not shared.ready(v) then return end
    if id == AIR then
        if v:call("get_isLockOn") then
            if v:call("get_padInput"):call("isBackInput", 45.0) then return HELM, 3.0 end
            if not spent and shared.skill("stinger2") and v:call("get_padInput"):call("isFrontInput", 45.0) then return airHelper(v) and AIRRUSH or AIRSPOT, 3.0 end
        end
        if not shared.skill("aerial") or shared.weakenedNear(v) then return end
        local f_ = at + 1.0                              -- the frame of the last swing in which this one was let in: `at` is one behind
        if was == NERO.first and f_ < NERO.again[was] then return NERO.second, 0.0 end
        if was ~= NERO.second or f_ >= NERO.again[was] then return NERO.first, 3.0 end
        if f_ >= NERO.pause and shared.skill("roulette") and not NERO.spun then if full(v) then return NERO.roulette, 5.0 end; NERO.no = true end
        return NERO.third, 0.0
    end
    if shared.drive.asked() then shared.drive.take(); return 38, 4.0 end                                      -- asked before the others, as Vergil's. He has the bar for it: with less there is no blade (KEEP)
    if v:call("get_isLockOn") and v:call("get_padInput"):call("isBackInput", 45.0) then return UPWARD, 4.0 end
    if v:call("get_isLockOn") and v:call("get_padInput"):call("isFrontInput", 45.0) then return helper(v) and RUSH or SPOT, 4.0 end
    if shared.weakenedNear(v) then return end
    local s = SWINGS[was]; local new = s and s.next and at + 1.0 <= (s.till or 999) and s.next or FIRST
    if new > ONTO and s.go then return new, math.min(12.0, 5.0 + math.max(0.0, at - s.go) * 0.5) end
    if new == ONTO then                                  -- out of the cane: the blade is drawn while he is on his way into the swing
        if at + 1.0 >= PAUSE and shared.skill("comboB") then new = PAUSED end; return new, 7.0
    end
    -- pressed late, the cane's arm has long moved on: 2 frames made it jump by half a metre (K's clip)
    return new, new == 12 and 8.0 or new == FIRST and INTO or 4.0
end
local function dashEnd() return dash.drill and 999 or READY + (dash.air and GOES.reach or dash.two and FARTHER or REACH) / STEP end
-- Vergil's light and black smoke of the dash: in his motion they begin anew every 8 frames, and end with it. With Shadow only the light: her wave is dark enough (K)
local lights = {}
local function rush(on, what)                             -- what: "rush", "air" or Million Stab's "flurry", which also begins anew with each round
    for _, c in ipairs(lights) do try(c.call, c, "finishAll") end; lights = {}
    if not on then return end
    lights[1] = request(blade.body, blade.vgo, THRUST[what].id, blade.hue and blade.glow.EmissiveColor_High)
    if what == "flurry" or not dash.shadow and not dash.drill then lights[2] = request(blade.body, blade.vgo, THRUST[what].id + PLAINLY) end
end
local function arrived(v, id, f)                         -- is it time for the stab?
    if id == SPOT or id == AIRSPOT then return f >= READY elseif id ~= RUSH and id ~= AIRRUSH or not dash or shared.leap and shared.leap.going() then return false end
    local p = v:call("get_GameObject"):call("get_Transform"):call("get_Position"); local d = dash
    if d.f and f - d.f > 0.5 and d.f > READY then          -- hardly moving: a wall, or someone who can't be hit
        local x, z = p.x - d.x, p.z - d.z; d.stuck = x * x + z * z < (0.12 * (f - d.f)) ^ 2 and (d.stuck or 0) + 1 or 0
    end
    d.x, d.z, d.f = p.x, p.z, f
    local why = f >= dashEnd() and "all the way" or playing.met and f >= READY and "someone" or (d.stuck or 0) >= 2 and "stuck" or nil
    return why ~= nil
end
function MILLION.paid(v)                                 -- a bar, once per swing; the bars say so if there is none
    playing.asked = true; local dt = v:call("get_devilTriggerGauge"); if dt < MILLION.cost then refuse(dt, 1); return end
    v:call("addDevilTriggerGauge", -MILLION.cost, 1, false); return MILLION.id
end
function MILLION.tapped(v) if playing and playing.id == MILLION.combo and (playing.taps or 0) >= MILLION.taps and not playing.asked and shared.skill("millionstab") then return MILLION.paid(v) end end
-- is it time for Million Stab, or for its end? The motion to go on with, or nil. wait: the dash goes on for a moment, as it isn't known yet whether B is only tapped
local function million(v, id, f, thrust)
    local m = MILLION
    if id == m.id then
        if not playing.ends then playing.ends = m.begins + m.round * m.few end
        if not playing.over then
            local now = playing.ends - 1.0 - m.early; if f < now then return end
            if (playing.ends - m.begins) / m.round < playing.most and playing.tapped and playing.tapped > now - m.tap then playing.ends = playing.ends + m.round; return end
            playing.over = true; guarded("line", sound, m.lines[m.turn or 1], true); m.turn = (m.turn or 1) % 2 + 1
        end
        return f >= playing.ends - 1.0 and m.last or nil        -- one before it, where the next round would begin; its last frame is the first of the last blow
    end
    if not thrust or not m.most[id] or not playing.held or playing.asked or not shared.skill("millionstab") then return end
    if f < m.sure then return nil, true end
    return m.paid(v)
end
-- Her way out with the stab is that of the dodge: she melts up out of a puddle and leaps. The puddle (her part MeltJump) is 3 m wide, too much here (K): for our Stinger it begins smaller and has its own
-- size again by the time it has drawn together into her body. It is one baked animation of 48 pictures; the game's value for how far it is runs from 0 to 1.
local MELTJUMP, SMALL, GATHERED = 20, 0.4, 0.67
local HER = { hears = 12, lands = 30 }                    -- Shadow around the Stinger: hidden = told not to be drawn; up = since when she leaps out of the puddle
local leap, shrunk = -1.0, nil
local function size(x) shrunk:call("set_LocalScale", Vector3f.new(x, 1.0, x)) end
local function grown() if shrunk then try(size, 1.0); shrunk = nil end end
do
    local melting = sdk.find_type_definition("app.fsm2.enemy.em5801.Em5801MeltAnimationAction")
    sdk.hook(melting:get_method("update"), function(args) thread.get_hook_storage().melting = time < leap and args[2] or nil end, function(r)
        local m = thread.get_hook_storage().melting; if not m then return r end
        guarded("puddle", function()
            local a = sdk.to_managed_object(m); local part = a:get_field("BlendParts") == MELTJUMP and a:get_field("<cachedMelt>k__BackingField"); if not part then return end
            local x = math.min(1.0, part:get_field("<animationRateMatCtrl>k__BackingField"):call("get_ValueF") / GATHERED)
            shrunk = shrunk or part:call("get_GameObject"):call("get_Transform"):add_ref(); size(SMALL + (1.0 - SMALL) * x * x * (3.0 - 2.0 * x))
        end); return r
    end)
    sdk.hook(melting:get_method("end"), function() end, function(r) grown(); if time < leap then HER.up = time end; return r end)
end
local function start(v, l, b, id, f)                     -- before the motion update: is V starting one of the motions that ours replace?
    local was = last; local new, blend, frame = next(v, was, b, id, f)
    if not new and playing and blade and b == BANK and id == playing.id then new, blend = shared.drive.over(v, id, f) end      -- Over Drive, out of Drive and on
    if new == 12 and MILLION.tapped(v) then new, blend = MILLION.id, 4.0 end
    if not new and playing and blade and b == BANK and id == playing.id then
        local thrust = arrived(v, id, f); local many, wait = million(v, id, f, thrust)
        if many then new, blend = many, many == MILLION.id and 4.0 or 2.0
        elseif thrust and not wait then new, blend = (id == AIRRUSH or id == AIRSPOT) and AIRSTAB or STAB, 0.0
        elseif not blade.leave and shared.ready(v) then
            if id == MILLION.combo and f >= MILLION.after and f <= 58.0 then new = MILLION.tapped(v); blend = new and 4.0 end
            if not new then new, blend = shared.trip.now(id, f) end                                          -- let go while it glows: thrown out of the swing
        end
    end
    if new and playing and playing.id == 47 and b ~= BANK then new, blend, frame = shared.drive.keep(new, blend, frame) end      -- the game's attack from a press Drive's window kept (src/drive.lua)
    if not new and dash and dash.drill and playing and b == BANK and id == RUSH and f >= 26.0 then new, blend, frame = RUSH, 0.0, f - 16.0; playing.at = frame - 0.01 end      -- the drill is longer than the motion: two of its rounds again (8 frames each), with the light and the whoosh
    if (new == STAB or new == MILLION.id) and dash and dash.shadow then leap = time + 1.5 end
    if new == STAB or new == AIRSTAB or new == MILLION.id or new == MILLION.last then rush(false) end
    if new then
        l:call("changeMotion", BANK, new, frame or 0.0, blend, 2, 1)
        local id_ = id; b, id = l:call("get_MotionBankID"), l:call("get_MotionID")
        if not frame then playing = { id = new, at = -1.0, held = true, rises = new == AIRRUSH or new == AIRSTAB and playing ~= nil and playing.id == AIRRUSH, most = MILLION.most[id_] or MILLION.most[MILLION.combo] } end
        if new >= NERO.first then
            climb = nil; playing.lifts = was == NERO.roulette and NERO.lift; NERO.count = NERO.count + 1; local up = full(v); playing.sinks = not up and NERO.count > 1; white = white or up; NERO.spun = NERO.spun or new == NERO.roulette
            v:call("set_jumpAttackCount", math.max(1.0, v:call("get_jumpAttackCount") - 3.0))                -- Nero's count as one each, too; the game takes care of their sinking
            if NERO.no then NERO.no = nil; refuse(v:call("get_devilTriggerGauge"), math.floor(v:call("get_maxDevilTriggerGauge") / 1000)) end
        end
        if new == 2 or new == 4 then climb = nil; v:call("set_jumpAttackCount", math.max(1.0, v:call("get_jumpAttackCount") + (id_ == AIR and -3.0 or 1.0))) end      -- one attack, as Vergil's; V's own has counted as four
        if new == AIRRUSH or new == AIRSPOT then
            spent = true; climb = nil                    -- V's own attack there counts as four (every later one sinks faster), Vergil's Stinger as one
            v:call("set_jumpAttackCount", math.max(1.0, v:call("get_jumpAttackCount") - 3.0))
        end
        if new == AIRRUSH then local how = airHelper(v); dash = { [how] = true, ask = how == "griffon", air = true } end
        if new == RUSH and not frame then local how = helper(v); dash = { [how] = true, ask = how == "shadow", two = shared.skill("stinger2") }
        elseif new == SPOT or new == AIRSPOT then refuse(v:call("get_devilTriggerGauge"), math.floor(v:call("get_maxDevilTriggerGauge") / 1000)) end
        if new == HELM then blade.from = height(v) elseif new == LAND then playing.high = blade.from - height(v) >= HIGH end
        if blade.away then if blade.away == 41 then place("back") end; guarded("arm", letGo, v, blend) end
        if SWINGS[new].cane then shared.cane(v, SWINGS[new].cane) elseif SWINGS[was] and not SWINGS[was].cane then place("hand") end
        guarded("trail", trail, false)
    end
    last = b == BANK and id or b == SWING_BANK and (id == SWING and "swing" or id == AIR and "air") or "other"; at = f
end
local function rise(f)                                   -- his height at a frame of the wind-up
    for i = 2, #RISE do
        local a, e = RISE[i - 1], RISE[i]
        if f <= e[1] then local x = (f - a[1]) / (e[1] - a[1]); return a[2] + (e[2] - a[2]) * x * x * (3 - 2 * x) end
    end
    return RISE[#RISE][2]
end
local function climbed(id, f) local c = CLIMBS[id]; local x = math.max(0.0, math.min(1.0, f / c[2])); return c[1] * x * x * (3 - 2 * x) end
local function fly(v, id, f, speed)                      -- his speed in metres per frame, up is positive
    local s = SWINGS[id]
    if s.hover then                                      -- level, or down by a little, until he falls
        local function down(x) local d = s.drops; if not d then return 0.0 end; x = math.max(0.0, math.min(1.0, (x - d[1]) / (d[2] - d[1]))); return d[3] * x * x end
        if f < s.hover then v:call("set_speedY", down(f) - down(f + speed) + GRAVITY) end; return
    end
    if id >= NERO.first then
        if f < NERO.up[id][1] then v:call("set_speedY", NERO.height(id, f + speed) - NERO.height(id, f) + (playing.lifts and playing.lifts * (NERO.eased(f + speed) - NERO.eased(f)) or 0.0) - (playing.sinks and NERO.sink or 0.0) + GRAVITY) end; return
    end
    if id == AIRRUSH or id == AIRSPOT or id == AIRSTAB and f < FALLING then                                 -- on the spot he stays up in the wind-up, as in V's own attack there
        v:call("set_speedY", ((playing.rises and 1.0 or id == AIRSTAB and GOES.hop or 0.0) * (climbed(id, f + speed) - climbed(id, f))) + GRAVITY); return
    end
    local up = id == HELM and rise(f + SWINGS[HELM].speed) - rise(f) or id == DROP and -math.min(FALLS[1] + FALLS[2] * f, FALLS[3]) or nil
    if not up then return end
    v:call("set_speedY", up + GRAVITY); v:call("set_inertiaVector", Vector3f.new(0, 0, 0))                  -- straight down, not on with the jump
end
-- High Time's way up. Griffon: what PlayerV.checkAirHike does when V jumps a second time; it would want him in the air first.
local ORDER = "setOrder(System.String, System.UInt32, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, app.ServantController.OrderInfo.OrderType)"
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local DOUBLE_JUMP, DODGE, SUPPORT = 2, 20, 4
GRIFFON.servant, GRIFFON.order, GRIFFON.summon = 1, "JumpSupport", 11
SHADOW.servant, SHADOW.order, SHADOW.summon = 0, "AvoidanceSupport", 6
local LEVER = "<moveInputMagnitude>k__BackingField"       -- how far the stick is pushed
local function callFor(v, who)                           -- true if it comes
    local c, status = familiar(v, who); if not c then return false end
    if status == 1 or status == 2 then c:call(ORDER, text(who.order), 0, 10.0, 1, 0, SUPPORT) else v:call("summonsServant", who.servant, false, who.summon, false) end
    return true
end
-- Stinger in the air: the game ignores how far a motion goes by itself there (NullTransOff), for Vergil, too, whose dash is moved by an action. So this moves V, as the game does it (set_position), and
-- Griffon with him: his foot, the one V holds on to in his glide, is at the hand with the cane. He comes from behind and above during the wind-up. In his state GlideSupport nothing moves him, and he stays in it
-- as long as V's motion says Support.Griffon.Glide; ours has no such track, so it is said to him before he looks. Once it isn't, he flies off by himself.
TOW.foot, TOW.hand, TOW.peel = "R_Toe", "R_Hand", 0.4
local function moved(g, x, y, z) local p = g:call("get_GameObject"):call("get_Transform"):call("get_Position"); g:call("set_position", Vector3f.new(p.x + x, p.y + y, p.z + z)) end
local function ahead(v, id, from, f, speed)              -- both, for the frames since the last time
    local tr = v:call("get_GameObject"):call("get_Transform"); local z = tr:call("get_AxisZ"); from = math.max(from, 0.0); local frames = math.max(0.0, f - from) / speed      -- frames of the game: slower in a hit stop, too
    local on = NERO.kept[id]
    if on then                                           -- as much as Nero keeps of what he had, a little less each frame
        if not playing.had then local p = v:call("get_inertiaVectorReserved"); playing.had = { p.x * on / NERO.own, p.z * on / NERO.own } end
        playing.slower = (playing.slower or 0.0) + GOES.less * frames; local a = playing.had; local long = math.sqrt(a[1] ^ 2 + a[2] ^ 2); local part = long > 0 and math.max(0.0, 1.0 - playing.slower / long) or 0.0
        v:call("set_inertiaVectorReserved", Vector3f.new(a[1] * part, 0, a[2] * part))
    else v:call("set_inertiaVectorReserved", Vector3f.new(0, 0, 0)) end                                              -- V's own attack goes on with 75 % of what he had before it, wherever that went: he drifted sideways
    local way = 0.0
    if id == AIRRUSH and dash then way = STEP * math.max(0.0, math.min(f, dashEnd()) - math.max(from, READY))
    elseif id == AIRSTAB then playing.ahead = playing.ahead or z; z = playing.ahead; way = (playing.rises and GOES.kept or GOES.nudge) * frames end
    local back = SWINGS[id].recoil; if back then local function gone(x) x = math.max(0.0, math.min(1.0, (x - back[1]) / (back[2] - back[1]))); return back[3] * x * x * (3 - 2 * x) end; way = gone(from) - gone(f) end
    local x, y = z.x * way, z.z * way; local s = STICK[id]
    if s and (playing.rises or on) and v:call("get_padInput"):get_field("<axisMagnitudeL>k__BackingField") >= 0.5 then
        local off, a = math.abs(v:call("get_inputAngleDiff")) / math.pi, v:get_field("<inputAngle>k__BackingField")
        playing.time = (playing.time or 0.0) + frames
        local part = math.max(0.0, math.min(1.0, ((off - 0.5) * 2 - s[2]) / (s[4] - s[2])))
        local push = math.max(0.0, s[1] - GOES.less * playing.time) * (off <= 0.5 and 1.0 or s[3] + (s[5] - s[3]) * part) * frames
        x, y = x + math.sin(a) * push, y + math.cos(a) * push
    end
    local hand = tr:call("getJointByName", TOW.hand):call("get_Position")                                    -- before he is moved: whether joints go along at once isn't known
    if x ~= 0 or y ~= 0 then moved(v, x, 0.0, y) end
    if id ~= AIRRUSH or not tow or not tow.on then return end
    local g = v:call("get_griffon"); tow.joint = tow.joint or g:call("get_GameObject"):call("get_Transform"):call("getJointByName", TOW.foot)
    g:call("set_rotation", tr:call("get_Rotation"))
    local foot, off = tow.joint:call("get_Position"), (1.0 - math.min(1.0, f / READY)) ^ 2
    moved(g, hand.x + x - z.x * off - foot.x, hand.y + 0.05 + off - foot.y, hand.z + y - z.z * off - foot.z)
    if tow.poof then                                     -- the one he comes with to V's double jump ("warp effect"); his glide has none, as he is there already
        tow.poof = nil; local go = g:call("get_GameObject"); local c = component(go, "via.effect.script.ObjectEffectManager"):call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 3, 1, -1)
        if c then running[#running + 1] = { c:add_ref(), time + 0.9 } end                                   -- as long as his state there lasts
    end
end
local function letFly(v)                                 -- he lets go: on ahead and up, until he flies on his own
    if tow.on then tow.on = false; tow.at = time end
    local s = (time - tow.at) / TOW.peel; if s >= 1.0 then tow = nil; return end
    local z = v:call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); moved(v:call("get_griffon"), z.x * 0.15 * (1 - s), 0.12 * math.sin(math.pi * math.min(1.0, s + 0.25)), z.z * 0.15 * (1 - s))
end
sdk.hook(sdk.find_type_definition("app.fsm2.enemy.em5800.Em5800GlideSupportAction"):get_method("update"), function()
    if not tow or tow.told and not tow.on then return end
    guarded("glide", function() getV():call("get_playerTrack"):get_field("Support"):get_field("Griffon"):set_field("Glide", tow.on); tow.told = not tow.on end)
end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.Player"):get_method("enemyStep"), function(args)
    if spent or NERO.count > 0 then guarded("enemy step", function() local v = getV(); if v and sdk.to_managed_object(args[2]):get_address() == v:get_address() then spent, NERO.count, NERO.spun = false, 0, false end end) end
end, function(r) return r end)

local function withShadow(v)                             -- V's side dodge with her; our motion takes the place of its own in the next frame
    local _, status = familiar(v, SHADOW)
    if callFor(v, SHADOW) then if status == 0 or status == 5 then HER.hidden = true; HER.hide() end; mute(blade.body); v:call(ACTION, DODGE, 0, 0.0, 0.0, 2, 0, true, true) end
end
local function goUp(v)
    local dt, most = v:call("get_devilTriggerGauge"), v:call("get_maxDevilTriggerGauge"); local alone = full(v)
    if not alone and not callFor(v, GRIFFON) then refuse(dt, math.floor(most / 1000)); return end
    climb = { at = time, alone = alone, from = height(v), top = height(v) }; white = white or alone
    v:call(ACTION, DOUBLE_JUMP, 0, 0.0, 3.0, 2, 0, true, true)
    if not alone then v:call("set_jumpCount", 2) end     -- he has carried him: no double jump after it
end
-- the state of the jump looks for the ground at once, and he is still on it
sdk.hook(sdk.find_type_definition("app.fsm2.player.GroundCheckCondition"):get_method("evaluate"), function() end, function(r) return climb and time < climb.at + 0.2 and sdk.to_ptr(0) or r end)
-- and nobody steers on the way up, as with Vergil: V's double jump lets the stick push him (a little each frame in the jump, and Griffon carries him off in
-- the direction it has when he catches him, turning him there)
local free = nil
sdk.hook(sdk.find_type_definition("app.Player"):get_method("setFreePadAddPos"), function() if climb then return sdk.PreHookResult.SKIP_ORIGINAL end end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0200.JumpAction"):get_method("start"), function()
    if climb then guarded("stick", function() local v = getV(); free = { v, v:get_field(LEVER) }; v:set_field(LEVER, 0.0) end) end
end, function(r) if free then local f = free; free = nil; guarded("stick back", function() f[1]:set_field(LEVER, f[2]) end) end; return r end)
-- The way up with Griffon. In the game V hangs on Griffon's joint Null_Offset and Griffon's own motion lifts them, from half a metre under V and slowly at first: a sag, a jolt,
-- and not high enough. So Griffon is moved instead, each frame, such that V goes on along Vergil's curve from where the hop has brought him: no seam in height or speed.
local CURVE, TOP, SINK = { { 0, 0.0, 0.42 }, { 9, 2.9, 0.16 }, { 24, 3.9, 0.0 } }, 24, 0.004      -- VERGILS in build_motions.py: frame, metres, slope; then he sinks as if he fell
local function risen(f)
    if f >= TOP then return CURVE[3][2] - SINK * (f - TOP) ^ 2 end
    local a, e = CURVE[1], CURVE[2]; if f > e[1] then a, e = e, CURVE[3] end
    local d = e[1] - a[1]; local t = (f - a[1]) / d
    return (2 * t ^ 3 - 3 * t ^ 2 + 1) * a[2] + (t ^ 3 - 2 * t ^ 2 + t) * d * a[3] + (3 * t ^ 2 - 2 * t ^ 3) * e[2] + (t ^ 3 - t ^ 2) * d * e[3]
end
lift = function(v, f)
    local g, p = v:call("get_griffon"), v:call("get_GameObject"):call("get_Transform"):call("get_Position"); local c = climb.held
    if not c then
        local y = math.max(p.y, climb.top); local s = 0.0; while s < TOP and risen(s) < y - climb.from do s = s + 0.1 end      -- where on the curve he is
        local room = shared.clearHeight(p.x, climb.from + 1.0, p.z) - 1.0                                                    -- for his feet, under a ceiling
        c = { x = p.x, z = p.z, first = f, s = s, most = math.max(climb.from + room, y), joint = g:call("get_GameObject"):call("get_Transform"):call("getJointByName", "Null_Offset") }
        climb.held = c
    end
    c.y = math.min(climb.from + risen(c.s + f - c.first + 1), c.most)
    local n, at_ = c.joint:call("get_Position"), g:call("get_GameObject"):call("get_Transform"):call("get_Position")
    g:call("set_position", Vector3f.new(at_.x + c.x - n.x, at_.y + c.y - n.y, at_.z + c.z - n.z))
    local hold = v:get_field("<cachedConstraintParent>k__BackingField")                                                       -- on him at once: what it would blend away is gone
    hold:set_field("<blendTimer>k__BackingField", hold:get_field("<maxBlendTime>k__BackingField")); hold:set_field("blendRate", 1.0)
end
local hair = nil                                         -- white from going up alone until he lands: { mesh, material, variable, was, now }
local function whiten(v, on)
    if not on and not hair then return end
    if not hair then
        local mesh = component(v:call("get_cachedHairObj"), "via.render.Mesh"); if not mesh then error("no hair") end
        for i = 0, mesh:call("get_MaterialNum") - 1 do for k = 0, mesh:call("getMaterialVariableNum", i) - 1 do
            if tostring(mesh:call("getMaterialVariableName", i, k)) == "TransParam" then hair = { mesh = mesh, i = i, k = k, was = mesh:call("getMaterialFloat", i, k), now = 0.0 } end
        end end
        if not hair then error("no TransParam in the hair") end
    end
    hair.now = math.max(0.0, math.min(1.0, hair.now + (on and 0.2 or -0.04)))
    hair.mesh:call("setMaterialFloat", hair.i, hair.k, math.max(hair.was, hair.now)); if not on and hair.now <= 0 then hair = nil end
end
local function follow(v)                                 -- after it: everything that goes by the frame
    local l = layer(v, 0); local b, id, f = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame")
    if dash and b == 0 and id == SIDE and playing and playing.id == RUSH then return end      -- his dodge has just begun; ours takes its place in the next frame
    if playing and (b ~= BANK or id ~= playing.id) then  -- cancelled, or over
        local old, caught = playing, blade and blade.away == 41; playing = nil;
        guarded("trail", trail, false); if SWINGS[old.id].million then rush(false) end
        local air, speed = SWINGS[old.id].air, SWINGS[old.id].speed; if SWINGS[old.id].pace then l:call("set_Speed", 1.0) end
        if speed and math.abs(l:call("get_Speed") - speed) < 0.01 then l:call("set_Speed", 1.0) end
        if caught then                                       -- the arm goes on putting it away
        elseif blade and (air or SWINGS[old.id].cane or SWINGS[old.id].charge or v:call("get_isDamage") or last == "swing" or b == 0 and (id == THROW or id == THROW + 100)) then
            if blade.away then guarded("arm", letGo, v, 4.0) end
            place("back")
        elseif blade and blade.place == "hand" and not blade.away then
            guarded("arm", away, v, old.id, old.at); if not blade.away then place("back") end
        end
    end
    if playing and blade then
        local s, from = SWINGS[id], playing.at; playing.at = f
        local speed = s.speed or 1.0
        if s.pace then for _, p in ipairs(s.pace) do if f >= p[1] then speed = p[2] end end; if s.black then speed = speed * tune.tempo end; l:call("set_Speed", speed) end
        if dash and dash.ask then
            dash.ask = nil; if dash.air then local _, status = familiar(v, TOW); if guarded("griffon", callFor, v, TOW) then tow = { on = true, at = time, poof = status ~= 0 } end else dash.call = true end
        end
        if s.speed then l:call("set_Speed", s.quick and f >= s.quick and 1.0 or s.speed) end
        if s.rise or s.holds or s.million then
            local on = v:call("get_padInput"):call("isButtonOn", CANE_BUTTON); if not on then playing.held = false elseif playing.up then playing.tapped = f; playing.taps = (playing.taps or 0) + 1 end; playing.up = not on
        end
        if s.rise then
            if playing.held and f >= s.rise then playing.held = false; guarded("up", goUp, v) end
        end
        if climb and not climb.alone then
            if id == HOP then climb.top = math.max(climb.top, height(v)) elseif id == LIFT then guarded("lift", lift, v, f) end
        end
        if s.air then guarded("fly", fly, v, id, f, speed) end
        if s.waves then for i, w in ipairs(s.waves) do if from < w and f >= w then shared.drive.wave(v, i, id) end end end
        if s.throws and from < s.throws and f >= s.throws then shared.trip.throw(v) end
        if id >= AIRRUSH or s.hover then guarded("ahead", ahead, v, id, from, f, speed) end
        if blade.away == 41 then
        elseif f >= s.back then if blade.place == "hand" then place("back") end elseif f >= s.hand and blade.place == "back" then place("hand") end
        local on = false; for _, t in ipairs(s.trail) do on = on or f >= t[1] and f <= t[2] end; guarded("trail", trail, on)
        for _, x in ipairs(s.fx or {}) do if from < x[1] and f >= x[1] then
            if x[2] == "rush" or x[2] == "air" then if dash and f + 3 < dashEnd() then guarded("rush", rush, true, x[2]) end
            elseif x[2] == "flurry" then guarded("flurry", rush, true, x[2])
            elseif THRUST[x[2]] then guarded(x[2], onV, THRUST[x[2]].id, THRUST[x[2]].life or 0.2, blade.hue and blade.glow.EmissiveColor_High)
                guarded(x[2] .. ", plain", onV, THRUST[x[2]].id + PLAINLY, THRUST[x[2]].life or 0.2)
            elseif NERO.fx[x[2]] then guarded(x[2], onV, NERO.fx[x[2]].id, NERO.fx[x[2]].life or 1.0, blade.hue and blade.glow.EmissiveColor_High)
            elseif x[2] == "wave" then if dash and dash.shadow then dash.wave = guarded("wave", onV, WAVES[dash.two and 2 or 1].id, 10.0); guarded("shadow's sound", sound, SHADOW_SOUND, true) end
            elseif x[2] == "leap" then if dash and dash.alone then guarded("leap", onV, GROUND.leap.id, 10.0) end
            elseif not (dash and dash.drill) then guarded(x[2], onV, GROUND[x[2]].id, 10.0) end
        end end
        NERO.gleam(v, id, from, f)
        if s.voice and from < s.voice[1] and f >= s.voice[1] then
            local said = s.full and full(v) and s.full or s.voice[2]
            if type(said) == "table" then said.turn = (said.turn or 0) % #said + 1; said = said[said.turn] end      -- several lines: in turn
            guarded("voice", sound, said, true)
        end
        for _, x in ipairs(s.sounds) do if from < x[1] and f >= x[1] then guarded("sound", sound, x[2]) end end
        for _, h in ipairs(playing.high and s.high or s.better and shared.skill("stinger2") and s.better or s.hits) do if f >= h[1] and f <= h[2] then guarded("strike", strike, v, h, s.nero) end end
        if s.all and f >= s.all - EARLY and f < s.back and not blade.away and not blade.going then guarded("arm", away, v, id, f) end      -- the same pose on both layers: nothing to see when he walks
    end
    if blade and blade.away and (not playing or blade.away == 41) then
        local s, a, whose = SWINGS[blade.away], arm(v)
        if whose ~= "ours" or v:call("get_isDamage") then letGo(v, 4.0); place("back")                      -- V needs the arm himself
        else
            local g = a:call("get_Frame")
            if s.puts and not blade.told and g >= s.puts then blade.told = true; guarded("sound", sound, SND.back) end
            if g >= s.back and blade.place == "hand" then place("back") end
            if g >= s.stop then letGo(v, 10.0) end
        end
    end
end

-- 5) V's own that has to wait: in the wind-up of Helm Breaker the finish that his cane attack in the air goes over to near a weakened enemy.
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0200.VFinishAttackCondition"):get_method("evaluate"), function() end, function(r) return playing and (playing.id == HELM or playing.id >= AIRRUSH or SWINGS[playing.id].hover) and sdk.to_ptr(0) or r end)

-- for testing: a familiar dies as the game kills one itself (Enemy.setForceDie), and comes back as always
local STATUS = { [0] = "in V's tattoos", "with V", "on his own", "going back", "dead", "taunting" }
local doomed = {}
local function servant(v, name) local s = v:call("get_" .. name); return s, s and s:call("get_cachedServantController") end
local function statusOf(name) return try(function() local _, c = servant(getV(), name); return c:get_field("<status>k__BackingField") end) end
local function kill(v, name)
    local s, c = servant(v, name); local status = c and c:get_field("<status>k__BackingField"); if status ~= 1 and status ~= 2 then return end
    local hc = s:call("get_cachedHitController"); hc:call("addHp", -hc:call("get_hitPoint"), false); s:call("setForceDie")
end

local function struck()                                   -- has the swing made its last hit?
    if climb or dash and playing.id ~= STAB and playing.id ~= AIRSTAB then return false end
    local h, w = SWINGS[playing.id].hits, SWINGS[playing.id].waves; if w then return playing.at > w[#w] end
    return SWINGS[playing.id].cane ~= nil or #h > 0 and h[#h][2] < 99 and playing.at > h[#h][2]
end

-- V's own moves that need DT: without enough the game does nothing at all. The bars and the sound say so now, at the same buttons and under the same conditions.
local NIGHTMARE, AUTO, MELEE, SHOT = 0x10000, 0x4000, 1, 2          -- in PadInput's flags: his DT button; held for "on their own"; Shadow's attack, Griffon's
local NIGHTMARE_DT, AUTO_DT, FORK = 3000.0, 1000.0, 0x100000000000  -- the game's; CommandType.LeverRoll: Royal Fork
local said = -10.0
local function missing(dt, need) if dt < need and time - said > 0.5 then said = time; refuse(dt, math.ceil(need / 1000)) end end
local function ownMoves(v, pad, dt)
    if not pad or v:call("get_isDevilTrigger") then return end
    local now, held = pad:get_field("<buttonTriggerFlags>k__BackingField"), pad:get_field("<buttonOnFlags>k__BackingField")
    if not now or not held then return end
    if now & NIGHTMARE ~= 0 and v:get_field("<isEm5802Enable>k__BackingField") and not v:get_field("_IsSummon") then
        local n = v:call("get_nightmare"); local c = n and n:call("get_cachedServantController"); local status = c and c:get_field("<status>k__BackingField")
        if status == 0 or status == 5 then missing(dt, NIGHTMARE_DT) end
    end
    if held & AUTO ~= 0 and (now & MELEE ~= 0 and v:get_field(SHADOW.enabled) or now & SHOT ~= 0 and v:get_field(GRIFFON.enabled)) then missing(dt, AUTO_DT) end
end
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("checkCommand"), function() end, function(r)
    if sdk.to_int64(r) & 1 == 0 then guarded("royal fork", function()
        local v = getV(); if not v or v:get_field("<commandType>k__BackingField") ~= FORK then return end
        missing(v:call("get_devilTriggerGauge"), v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("Flash"):get_field("DTCost"))
    end) end
    return r
end)

-- 6) per frame
local pressed = 0
local function reset() remove(); mute(nil); grown(); playing, asked, last, group, climb, hair, dash, tow, white, spent = nil, nil, nil, nil, nil, nil, nil, nil, false, false; NERO.count, NERO.spun = 0, false end
re.on_application_entry("UpdateBehavior", function()
    local v = try(getV); if not v then if blade or group then reset() end; return end
    if blade and blade.v ~= v:get_address() then reset() end
    if blade and not try(function() return blade.go:call("get_Valid") end) then blade = nil; shared.mirage = false; reset() end
    if try(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end) == true
        or try(function() return v:call("get_GameObject"):call("get_UpdateSelf") end) == false then return end
    time = time + math.min(try(function() return v:call("get_deltaSec") end) or 0.0, 0.05)
    for i = #running, 1, -1 do if time > running[i][2] then local r = table.remove(running, i); try(r[1].call, r[1], r[3] or "finishAll") end end
    if not tune.enabled then if blade then remove() end; return end
    guarded("load", load, LOOKS[state.canes.colour] or LOOKS[1]); guarded("colliders", colliders, v); guarded("bank", shared.ready, v)
    local pad = v:call("get_padInput"); local now = pad and pad:get_field("<buttonOnFlags>k__BackingField") or 0; local new = now & ~pressed; pressed = now
    guarded("own moves", ownMoves, v, pad, v:call("get_devilTriggerGauge"))
    for name in pairs(doomed) do doomed[name] = nil; guarded("kill " .. name, kill, v, name) end
    local dt = v:call("get_devilTriggerGauge")
    if new & CHANGE ~= 0 and not shared.aboard(v) then
        if blade and not blade.going then blade.leave = not blade.leave; shared.mirage = not blade.leave      -- the cane is ready at once, also in the middle of a swing
        elseif dt < DRAW then guarded("refuse", refuse, dt)
        else if blade then remove() end; guarded("draw", draw, v) end
    end
    if (spent or NERO.count > 0) and v:call("isGround") then spent, NERO.count, NERO.spun = false, 0, false end
    if not blade then return end
    if not blade.dressed then if time > blade.born then blade.dressed = true; dressUp() end; return end
    if not blade.shown then blade.shown = true; blade.mesh:call("set_DrawDefault", true) end
    if blade.going then
        local age = time - blade.going
        if age < FADE then local now_ = {}; for k, x in pairs(blade.solid) do now_[k] = x * (1 - age / FADE) end; guarded("fade", material, now_) else blade.mesh:call("set_DrawDefault", false) end
        if age > LINGER then remove() end
    elseif shared.trip.out() then return                 -- it is away: what becomes of it is settled when it is back
    elseif blade.leave and (not playing or struck()) or dt < KEEP and not playing and not blade.away then vanish() end
end)
-- Shadow is called before the next update, not at once: her state, which hides her, only begins with the motions. Called after them, as it was, she was drawn for one frame as she stands, next to V.
-- For both of them everything else happens in the same order as before.
re.on_pre_application_entry("UpdateBehavior", function()
    if not dash or not dash.call then return end
    dash.call = nil; local v = try(getV); if v and playing and playing.id == RUSH then guarded("shadow", withShadow, v) end
end)
-- Out of the tattoos she was still drawn for a frame, as she stands: her state turns that off itself (GameModelEnableAction, DrawSelf), but a moment late. So the same is said to her until it does.
HER.hide = function()
    if not HER.hidden then return end
    if not (dash and dash.shadow and playing and playing.id == RUSH and playing.at < READY) then HER.hidden = nil; return end
    local s = getV():call("get_shadow"); if s:call("get_drawSelf") then s:call("set_drawSelf", false) end
end
re.on_application_entry("UpdateMotion", function() guarded("hide", HER.hide) end)
re.on_pre_application_entry("LateUpdateBehavior", function() guarded("hide", HER.hide) end)
-- After the stab she melts up, leaps and lands (motion 10/2, down at 30). The game lets her attack from 40 and forgets what was pressed before 35: here from where she lands, remembering from 12 on (K)
re.on_pre_application_entry("UpdateBehavior", function()
    if not HER.up then return end
    guarded("her attack", function()
        local v = getV(); local c = v and v:call("get_shadow"):call("get_cachedServantController"); local l = c and c:call("get_cachedMotion"):call("getLayer", 0)
        if not l or time > HER.up + 1.5 or l:call("get_MotionBankID") ~= 10 or l:call("get_MotionID") ~= 2 then HER.up = (time < HER.up + 0.1) and HER.up or nil; return end
        local f, t = l:call("get_Frame"), c:call("getServantTrack", 0); if not t or f < HER.hears or f >= 40 then return end
        for _, k in ipairs({ "NormalAttack", "ComboAttack", "CommandAttack" }) do t:set_field(k .. "Reserve", f < HER.lands); t:set_field(k .. "Start", f >= HER.lands) end
    end)
end)
re.on_pre_application_entry("UpdateMotion", function()
    local v = try(getV); if not v then last = nil; return end
    guarded("start", function() local l = layer(v, 0); start(v, l, l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame")) end)
end)
re.on_application_entry("UpdateMotion", function()
    local v = (blade or playing or climb or hair or white or tow) and try(getV); if not v then return end
    guarded("follow", follow, v)
    if climb and time > climb.at + 0.3 then
        local id = playing and playing.id
        if white and v:call("isGround") then white = false end
        if not (id == HOP or id == LIFT or id == ALONE) then climb = nil end
    elseif white and not climb and v:call("isGround") then white = false end
    if dash and not (playing and DASHING[playing.id]) then dash = nil; rush(false) end
    if tow and not (dash and playing.id == AIRRUSH) then guarded("let go", letFly, v) end
    if muted and not (dash and playing.id == RUSH) then mute(nil) end
    guarded("hair", whiten, v, white or dash ~= nil and dash.alone and (playing.id == RUSH or playing.id == AIRRUSH or playing.at < 27))
end)
re.on_script_reset(function() pcall(remove); mute(nil); grown() end)

-- for src/round_trip.lua
shared.edge = { look = function()                            -- for src/menu_blade.lua: its place on his back and its glow in the colour of now; nil: Mirage Edge is off
        if not tune.enabled then return nil end
        local look, c = LOOKS[state.canes.colour] or LOOKS[1], state.canes; local rgb = c.colour == CUSTOM and { c.r, c.g, c.b } or look.rgb
        return BACK, { EmissiveColor_Low = rgb and { rgb[1] * 0.514, rgb[2] * 0.514, rgb[3] * 0.514 } or look[3], EmissiveColor_High = rgb or look[4] }
    end, blade = function() return blade end, playing = function() return playing end, dash = function() return dash end, 
    leaves = function()                                  -- V leaps: her wave is under his feet no longer (K); it ends, and what is left of it a moment later. Whether she is with him, for src/leap.lua
        if not (dash and dash.shadow) then return false end
        leap = time + 1.5; if dash.wave then for _, r in ipairs(running) do if r[1] == dash.wave then try(r[1].call, r[1], "finishAll"); r[2], r[3] = time + 0.1, "killAll" end end end
        return true
    end, effect = function(id) return effect(id) end, sound = sound, material = material, place = place, remove = remove,
    caught = function(v)                                 -- it is back: V puts it away, if his arm is free; no taunt, no book
        local l, whose = arm(v); if not whose or v:call("get_isDamage") then place("back"); sound(SND.back); return end
        place("hand"); l:call("changeMotion", BANK, 41, 0.0, 15.0, 2, 1); blade.away, blade.told = 41, nil
    end,
    hide = function(on)                                  -- while it is away there is none on him, nor its aura
        blade.mesh:call("set_DrawDefault", not on)
        if on and blade.aura then try(blade.aura.call, blade.aura, "finishAll"); blade.aura = nil elseif not on and not blade.aura then blade.aura = guarded("aura", effect, AURA) or nil end
    end }

return function()                                        -- the menu
    if not imgui.tree_node("Vorpal Blade") then return end
    local changed = false
    local c, x = imgui.checkbox("Vorpal Blade on (Change Weapon draws it with three bars of DT)", tune.enabled); if c then tune.enabled = x; changed = true end
    imgui.text("Its colour is that of the summoned canes, from the next draw on.")
    c, x = imgui.slider_float("Combo A: pace", tune.tempo, 0.7, 1.4, "%.2f"); if c then tune.tempo = x; changed = true end
    c, x = imgui.combo("Flash when a pause is over", tune.gleam, { "The Proto Angelo's glint", "Vergil's 'ready'" }); if c then tune.gleam = x; changed = true end
    if changed then save() end
    imgui.text("For testing:")
    for _, name in ipairs({ "griffon", "shadow" }) do
        local label = name:gsub("^.", string.upper)
        if imgui.button("Kill " .. label) then doomed[name] = true end
        imgui.same_line(); imgui.text(label .. " is " .. (STATUS[statusOf(name)] or "not there"))
    end
    imgui.tree_pop()
end
