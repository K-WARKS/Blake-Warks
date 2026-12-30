-- A Proto Angelo with V in him (K, 2026-12-28): V takes him in his arms as he does Vergil, runs the cane through them both, dissolves into him, and it is he who fights from then on. On his shoulder, the first design, V was thrown about like a ragdoll. What src/ride.lua needs to know of him: motions, hits, what follows what.
-- How it was found: docs/IDEAS.md, "Proto Angelo, second design"; how well two motions fit: kit links.py. The attacks are still those of the first version but for the second of the combo; K goes through them next.
-- He is as fast as the game makes him under a fifth of his health (its "desperate mode", 1.3; K: weakened by definition, it would be dumb for him to be slow), and has its glow. The frames below are those of his motions; only the way off his knees goes at its own (`calm`).
-- How far a motion has carried him, every 2 frames (kit links.py), and where the blade then comes down before him: ride.lua makes the way as long as it takes
local SLASHWAY = { from = 22, settled = 56.0, claws = 1.7, least = 0.0, most = 2.2, 0.08, 0.12, 0.17, 0.23, 0.28, 0.35, 0.41, 0.48, 0.54, 0.61, 0.68, 0.74, 0.83, 0.94, 1.06, 1.17, 1.31, 1.4, 1.46, 1.5, 1.54 }
local UPWAY = { from = 24, settled = 76.0, claws = 2.0, least = -0.2, most = 1.5, 0.13, 0.19, 0.26, 0.33, 0.42, 0.52, 0.64, 0.77, 0.89, 0.98, 1.05, 1.11, 1.17, 1.22, 1.27, 1.33, 1.4, 1.49, 1.57, 1.67, 1.77, 1.87, 1.98, 2.08, 2.19, 2.28, 2.37, 2.45, 2.52, 2.58, 2.64, 2.67 }
local DOWNWAY = { from = 0, settled = 46.0, claws = 2.0, least = -0.2, most = 1.4, 0.0, 0.23, 0.44, 0.66, 0.9, 1.17, 1.44, 1.69, 1.9, 2.08, 2.24, 2.36, 2.47, 2.57, 2.67, 2.76, 2.85, 2.94, 3.02, 3.09, 3.16, 3.24, 3.3, 3.37, 3.44, 3.51, 3.58, 3.65, 3.73 }
local DASHWAY = { from = 24, settled = 46.0, claws = 2.0, least = -0.2, most = 2.0, table.unpack(DOWNWAY, 13) }
-- A hit of ours: number of the set, damage, points (from 50 on it flattens the small ones, 400 all but the biggest), what it does (-1: they stagger; 5: up; 6: flat on the ground). His own numbers are for the player, 700 to 1600. Damage by Nightmare's measure: see WORTH in ride.lua
local function hit(damage, points, blown, more) local x = { DamageValue = damage, DmgReactionValue = points, DamageTypeBlown = blown, DamageTypeLean = 2, GuardDmgValue = 0.0 }; for k, y in pairs(more or {}) do x[k] = y end; return x end
local HIGH = { BlownTransType = 1 }                      -- how high the launchers throw: his own is S, 2.4 m, and down again after 58 frames; the sweep comes 72 after it (K: he lands before it). M: 3.8 m, and a metre up at that moment; L would be 8.4
local HELD, SIDE, ROUND = 20.0, 45.0, 110.0             -- frames V Attack is held for the overhead; degrees: from there on the stick is to a side; a blow comes from behind
local NEAR, STRIKES, BEHIND = 6.0, 4.6, 135.0           -- metres: up to there forward is the slam at once, else the dash first; from there on he slams out of the dash; degrees
-- The punch's way, from 42 to the hit, and what comes after it: there he'd run on for four metres, away from the one he has thrown up
local PUNCHWAY = { from = 42, settled = 55.0, claws = 1.0, least = 0.0, most = 2.0, 0.0, 0.18, 0.35, 0.53, 0.77, 1.02, 1.27, 1.51, on = 0.35, after = { from = 56, 0.0, 0.24, 0.48, 0.73, 0.95, 1.17, 1.38, 1.55, 1.7, 1.84, 1.98, 2.11, 2.23, 2.32, 2.45, 2.57, 2.7, 2.83, 2.96, 3.11, 3.24, 3.35, 3.42, 3.48, 3.53, 3.56 } }
-- The way of the flurry's third and fourth swing (metres, every 2 frames): the fourth is a long step, 1.2 m before it hits
local THIRD = { from = 0, settled = 12.0, claws = 2.0, least = 0.0, most = 2.5, 0.0, 0.03, 0.06, 0.11, 0.17, 0.24, 0.29, 0.32, 0.34, 0.37 }
local FOURTH = { from = 24, settled = 44.0, claws = 2.0, least = 0.0, most = 1.4, -0.13, -0.1, -0.03, 0.1, 0.27, 0.46, 0.64, 0.78, 0.84, 0.92, 1.05, 1.18, 1.26, 1.3, 1.32 }
local SCUDO, BLOWS, MOVES = "Animation/Enemy/em0601/em0601_UBW_Scudo.motbank", 193, 194      -- the Scudo Angelo's motions fit him, joint by joint (K: "it looks sick"); a bank of ours names the game's own lists: 193 its attacks, 194 its moves (build/build_ride.py)
-- The dodge's sounds: V's own trick (AIRTRICK_IN: it is he who moves him; K's pick of three), a step off and a heavy one down
local STEPL, STEPR, LANDS, TRICK, SIDEL, SIDER = 2849736287, 2339720599, 1291335748, 1698129498, 3425561341, 141571131      -- SND_MOT_EM0601_MT_RUN_L, _MT_RUN_R, _MT_LAND; SND_MOT_PL0200_AIRTRICK_IN; SND_MOT_EM0601_MT_SIDE_WALK_L, _R
local CHARGE, SWELL = 3455029547, 3997670912             -- SND_MOT_EM0601_VO_ATTACK_CHARGE, "Charge!", his own word for this attack, and _FX_STRONGWSH_PRE: Arc of Remembrance from afar begins with a dash and looked like nothing had been pressed (K)
local OWN = 1.0 / 1.3                                    -- a motion at its own speed, not at his pace
local WINDOW, SHUT = 23.0, 30.0                          -- ticks: the sword's way up into the guard (30 frames of it at 1.3), in which it is a perfect parry; how long there is none after one that caught nothing (K)
local LOCK, FULL = 0x10, 0.85                            -- PadInput: lock-on; from where the stick is all the way
local LAPS = 240.0                                       -- the longest charge, four laps nearly
local WHOOSH, TIPS, SHOUT, YELL, SHEER, STEP = 3113803639, 2104489163, 1508670323, 168337316, 1582144564, 1171093649      -- SND_MOT_EM0601_FX_WOOSH3, _FX_WOOSH_TIPS, _VO_ATTACK_MID, _VO_ATTACK_BIG, _FX_ATT_SWORD_AFTER2, _MT_STEP_L
local CHAIN = { slash = "sweep", cut = "sweep", launch = "sweep", upcut = "sweep", heave = "sweep", sweep = "overhead", mend = "overhead", mend1 = "overhead", sweepB = "overhead", sweepF = "overhead", punch = "slash", swing1 = "swing2", swing2 = "swing3", swing3 = "swing4", swing4 = "sweepF", wane = "sweep" }
-- V Attack after the slash's pause: the flurry. The pause is in the slash itself: the sword goes up over his shoulder after the hit and stands still from 88 of the motion on, a third of a second after it (K). Before that V Attack is the sweep, as ever, and it begins at 88, too; until 0.87 s after the hit it is the flurry (frames of the act)
local PAUSE = { slash = { 72.0, 114.0 }, cut = { 34.0, 76.0 } }
-- Back + V Attack in the middle of his combo, or after a launcher: the launcher from its last wind-up on, 0.3 s to the hit; from the stand it is 1.0. Until which frame of each: later he stands too far from that pose
local QUICK = { slash = 130.0, cut = 92.0, sweep = 90.0, sweepB = 70.0, sweepF = 78.0, mend = 54.0, mend1 = 50.0, ebb = 70.0, ebb3 = 48.0, wane = 40.0, swing1 = 1e9, swing2 = 1e9, swing3 = 1e9, swing4 = 1e9, launch = 180.0, upcut = 110.0, heave = 126.0, punch = 75.0 }

shared.mounts = shared.mounts or {}
shared.mounts["app.Em0601"] = { name = "app.Em0601", state = "Checkmate.FinishDedicated.Em0601", id = 15, lasts = 5.5, takes = true, locks = true, evades = true, haste = 1.3, smooth = true, buffer = 45.0, joint = "Chest", bow = { 2, 701 }, weak = { 2, 700 }, wall = 1.8,
    -- the camera is the game's, free, only further off and higher: V is where he is, and he is taller. Behind him, as with the others, it turned with every turn of his, and the stick goes by the camera: he walked in circles (K)
    -- `locks`: the attacks with a direction need lock-on held, as everybody's in DMC. He goes where the stick points, so without it forward was always held and there was no combo out of a walk
    -- `buffer`: his swings are long, so a press is remembered for longer
    free = 1.35, lift = 0.55, acts = {
    idle      = { 0, 0, free = 0.0, loops = true, blend = 14.0 },
    rise      = { 2, 701, calm = true, speed = 1.8, free = 20.0, settles = 20.0, next = "sworn", ease = 12.0 },      -- off his knees, by the way out of his stun (stun_revive); if K leaves him alone, the sword goes up before his face at once
    sworn     = { 0, 11, free = 0.0, next = "dismiss" },      -- up to the flash (90, his sign to the Scudos), and on as he does it: the sword comes down in a wide sweep into his guard, and out of that he stands up. The four meet to the centimetre (kit links.py); broken off anywhere before it had no weight (K)
    dismiss   = { 0, 13, free = 0.0, settles = 100.0, next = "lower", ease = 6.0 },
    walk      = { 1, 0, turns = 4.0, free = 0.0, next = "run", goes = true, starts = true },
    run       = { 1, 1, turns = 4.0, free = 0.0, loops = true, goes = true },
    halt      = { 1, 2, free = 0.0, next = "idle" },
    windup    = { 20, 30, runs = true, from = 88.0, turns = 4.0, free = 0.0, next = "rush", goes = true, fast = true, starts = true, soft = 14.0 },      -- the dash of his slam: he has no run. From where it gets going
    rush      = { 20, 31, from = 20.0, round = { 28.0, 64.0 }, turns = 3.0, free = 0.0, loops = true, goes = true, fast = true },      -- the start-up's last frame is its 20th to the millimetre; its end doesn't fit its beginning (a hand's breadth, a quarter of the speed), 64 fits 28 (kit dash.py)
    stop      = { 1, 2, free = 0.0, next = "idle", soft = 18.0 },
    crash     = { 0, 0, free = 0.0, loops = true, blend = 14.0, soft = 14.0 },
    -- lock-on held: he keeps his eyes on the one it is on (`faces`: degrees a frame) and walks round him. The game has all four ways, but his own to the sides do 0.9 m/s (K: "super slow"); the Scudo's do 1.7, begin a hand's breadth from them, and are as fast as his march at this pace. Their steps are the Scudo's, whose sounds aren't loaded: `rings`, anew in each round
    march     = { 1, 1, faces = 3.0, free = 0.0, loops = true, soft = 12.0 },
    retreat   = { 1, 21, speed = 1.2, faces = 3.0, free = 0.0, loops = true, soft = 12.0 },
    sideR     = { MOVES, 4, speed = 1.3, faces = 3.0, free = 0.0, loops = true, soft = 12.0, rings = { { 16, SIDEL }, { 62, SIDER }, { 108, SIDEL }, { 150, SIDER } } },
    sideL     = { MOVES, 7, speed = 1.3, faces = 3.0, free = 0.0, loops = true, soft = 12.0, rings = { { 26, SIDER }, { 68, SIDEL }, { 112, SIDER }, { 154, SIDEL } } },
    -- His combo, as his state machine has it (Kesa, Swipe, SwordSlam) and K saw it: slash or launcher, sweep, overhead. The poses meet to the millimetre at 100 of the slash, 130 of the launcher and 38 of the sweep (IsCancelAttack; kit links.py); the first two go on a little earlier, a hand's breadth off
    -- The first slash without the slow beginning of its wind-up: it hits 0.6 s after the press (it was a second)
    -- `settles`: his own way back into the stand, to where he is a hand's breadth from it (kit fit.py). Cut off in the middle he snapped into it, over a metre and with the sword over three (K, v0.55.0); whoever wants something else needn't wait for it
    slash     = { 20, 0, from = 16.0, aims = 34.0, strides = SLASHWAY, free = 72.0, links = 114.0, settles = 254.0, next = "idle", hits = true, ease = 24.0 },
    -- The sweep's arc runs on until 50 or so, long after the overhead may follow: the stick waits for it (`walks`; K, v0.54.0: walking back cut it short)
    sweep     = { 20, 10, aims = 26.0, free = 38.0, walks = 56.0, links = 120.0, settles = 148.0, next = "idle", hits = true },
    -- `fits`: he goes into it out of the way back of the sweep, and that goes the way of its own wind-up: the frame of the one that is the pose of the other (kit fit.py). From its first frame at any time the tip of the sword leapt back by up to 2.2 m (K: "stutter")
    overhead  = { 20, 15, fits = { [10] = { { 38, 0 }, { 40, 3 }, { 44, 6 }, { 48, 8 }, { 54, 10 }, { 62, 12 }, { 70, 13 }, { 78, 18 }, { 82, 5 }, { 90, 0 } } }, aims = 80.0, free = 140.0, settles = 208.0, next = "idle", hits = true },
    -- The flurry: slash, pause, then a swing for each tap (K). The Scudo's "Berserker" combo, which he goes into as if it were his own; each runs to where the next begins, to the centimetre. After the fourth the sweep and the overhead
    -- Whoever stops tapping: out of the first swing into the way back of his sweep (`mend1`), where a tap is the overhead, whose pose he has then. The second and third are cut out of a combo that runs on, their swords are at full speed at the last frame: left there, he froze and jerked into the next pose (K). So with no tap waiting they lose their pace towards the end (`fades`: from which frame, to what), to where the sword has nearly come to rest (31, 30), and go over into those of his own ways back that take it up most calmly (kit calm.py): the second into the slash's, the sword over his shoulder (`ebb`), the third into the sweep's (`ebb3`); a sound for the sword and a step. Out of them a tap is the slash, no overhead (K)
    -- `trail`: from when to when the sword draws it, as in the Scudo's track (HIM.marks)
    swing1    = { BLOWS, 105, aims = 22.0, free = 48.0, walks = 1e9, settles = 48.0, next = "mend1", hits = true, soft = 12.0, ease = 10.0, trail = { 20, 35 }, rings = { { 19, WHOOSH }, { 19, TIPS }, { 19, SHOUT } } },
    swing2    = { BLOWS, 106, aims = 16.0, free = 34.0, walks = 1e9, fades = { 27.0, 0.35 }, settles = 31.0, next = "ebb", hits = true, soft = 4.0, ease = 18.0, trail = { 15, 25 }, rings = { { 15, WHOOSH }, { 15, TIPS } } },
    swing3    = { BLOWS, 107, aims = 10.0, strides = THIRD, free = 31.0, walks = 1e9, fades = { 22.0, 0.4 }, settles = 30.0, next = "ebb3", hits = true, soft = 4.0, ease = 18.0, trail = { 10, 20 }, rings = { { 7, WHOOSH }, { 7, TIPS }, { 7, SHOUT } } },
    swing4    = { BLOWS, 108, aims = 42.0, strides = FOURTH, free = 59.0, walks = 1e9, settles = 68.0, next = "wane", hits = true, soft = 4.0, ease = 14.0, trail = { 43, 57 }, rings = { { 39, WHOOSH }, { 39, TIPS }, { 39, YELL } } },
    mend1     = { 20, 10, from = 40.0, free = 13.0, walks = 20.0, links = 80.0, settles = 108.0, next = "idle", soft = 10.0 },      -- a tap waits until he has come over from the swing: the game blends out of one motion only
    ebb       = { 20, 0, from = 76.0, free = 24.0, walks = 24.0, settles = 178.0, next = "idle", soft = 18.0, ease = 24.0, rings = { { 77, SHEER }, { 92, STEP } } },
    ebb3      = { 20, 10, from = 42.0, free = 24.0, walks = 24.0, settles = 106.0, next = "idle", soft = 18.0, rings = { { 43, SHEER }, { 58, STEP } } },
    wane      = { 20, 0, from = 142.0, free = 4.0, walks = 18.0, links = 40.0, settles = 112.0, next = "idle", soft = 14.0, ease = 24.0 },
    sweepF    = { 20, 10, from = 12.0, aims = 14.0, free = 26.0, walks = 44.0, links = 108.0, settles = 136.0, next = "idle", hits = true, soft = 12.0 },
    heave     = { 20, 5, from = 54.0, aims = 20.0, ahead = true, strides = UPWAY, free = 68.0, links = 151.0, settles = 254.0, next = "idle", hits = true, soft = 14.0, ease = 24.0 },
    -- V Attack held: the overhead at once. 20 frames into the slash its wind-up is where the overhead's is at 58 (kit fit.py); down after 0.7 s
    hammer    = { 20, 15, from = 58.0, aims = 24.0, free = 82.0, settles = 150.0, next = "idle", hits = true },
    -- Whoever is up is down again 76 ticks after the hit, whatever his own pace: the sweep catches them pressed 40 to 54 ticks after it, as they begin to fall; pressed at once it goes under them. K wants that timing to be the player's (v0.56.0 waited by itself: "sluggish")
    -- `links`: how long V Attack goes on in the combo; then it is the first slash again
    launch    = { 20, 5, aims = 74.0, ahead = true, strides = UPWAY, free = 122.0, links = 205.0, settles = 308.0, next = "idle", hits = true, ease = 24.0 },
    cut       = { 20, 0, from = 54.0, aims = 8.0, free = 34.0, links = 76.0, settles = 216.0, next = "idle", hits = true },
    -- out of the dash: the Scudo's blow with the shield, on him an uppercut with the fist (K: "I quite like the scudo's punch launcher"). Its first half is a run, and he is running already, so it begins behind that and hits 0.2 s after the press. Not before 41: at 40 the motion calls its effect 0-1, and on him that is the burst of his slam
    punch     = { BLOWS, 10, from = 41.0, aims = 12.0, most = 4.0, ahead = true, strides = PUNCHWAY, free = 59.0, walks = 75.0, settles = 110.0, next = "idle", hits = true, ease = 24.0, rings = { { 42, 168337316 }, { 45, 3113803639 } } },      -- SND_MOT_EM0601_VO_ATTACK_BIG, _FX_WOOSH3
    -- lock-on and forward: the slam, near by from its start, out of the dash from where the sword is up
    lunge     = { 20, 30, runs = true, speed = 1.4, from = 88.0, aims = 1e9, most = 4.0, steers = true, free = 1e9, next = "home", hits = true, soft = 14.0 },
    home      = { 20, 31, speed = 1.4, from = 20.0, round = { 28.0, 64.0 }, aims = 1e9, most = 3.0, steers = true, free = 1e9, loops = true, hits = true },
    slam      = { 20, 32, from = 24.0, aims = 20.0, strides = DASHWAY, free = 146.0, settles = 176.0, next = "idle", hits = true, ease = 24.0 },
    -- the blade stays in the ground: he is free as he pulls it out (170 of the motion), 1.5 s after the hit (K: at 104 "spammable, little to no recovery", at 150 "could even be longer"). The dodge gets him out of it at any time
    smite     = { 20, 32, aims = 40.0, strides = DOWNWAY, free = 170.0, settles = 200.0, next = "idle", hits = true, soft = 8.0, ease = 24.0 },
    -- back to front, a bar: the charge with the sword before him, for as long as V Attack is held; the stick back turns him round once (his skid, faster: K wanted it to flow); the sweep ends it. goadS, goadR: into it out of the slash and out of the sweep, as he does it
    goad      = { 20, 40, speed = 1.4, aims = 1e9, most = 3.0, steers = true, free = 1e9, next = "tackle", hits = true },
    goadS     = { 20, 92, aims = 1e9, most = 3.0, steers = true, free = 1e9, next = "tackle", hits = true },
    goadR     = { 20, 46, aims = 1e9, most = 3.0, steers = true, free = 1e9, next = "tackle", hits = true },
    tackle    = { 20, 41, aims = 1e9, most = 2.0, steers = true, free = 1e9, loops = true, hits = true },
    skid      = { 20, 44, speed = 1.8, free = 1e9, next = "idle", hits = true },
    reap      = { 20, 42, aims = 56.0, free = 1e9, next = "mend", hits = true },
    mend      = { 20, 10, from = 36.0, free = 6.0, walks = 20.0, links = 84.0, settles = 112.0, next = "idle", soft = 12.0 },
    -- The book's button held: the guard, from the frame of the press on (K). Nothing hurts either of them (`safe`), and whoever strikes gets the flick and the slash behind it, with the stick back the spin and the rising slash
    ward      = { 20, 80, free = 1e9, next = "guard", safe = true, braced = true },
    guard     = { 20, 81, aims = 1e9, most = 1.5, ahead = true, free = 1e9, loops = true, safe = true, braced = true },
    slide     = { 1, 203, free = 1e9, next = "guard", safe = true, braced = true },
    lower     = { 20, 83, from = 16.0, speed = 1.7, free = 8.0, walks = 40.0, next = "idle", ease = 10.0 },      -- the sword sweeps round and down; only then he walks (`walks`: what the stick alone may do), else it snapped from one place to the other (K, v0.53.0)
    parry     = { 20, 82, free = 1e9, next = "riposte", hits = true, safe = true },
    riposte   = { 20, 90, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "cut", hits = true, safe = true },
    whirl     = { 20, 91, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "upcut", hits = true, safe = true },
    -- Lock-on, a direction and the button for jumping: the dodge. To the sides the Scudo's run, he has none; back his own slide, into the guard's pose, and V Attack out of it is his spin into the sweep. As V's own dodge has it: nothing touches him for 45 frames of time (`ghost`), another move from 30 on, another dodge from 25 (`slips`)
    -- To the sides at the run's own speed (K, v0.58.2: it "looks dumb"; it ran at twice that, his pace on top of ours). The first third of its start, a lean on the spot, is left out for that. Untouchable for the same 45 ticks, and just then he is free again
    evadeR    = { MOVES, 60, from = 22.0, speed = OWN, faces = 6.0, ghost = 1e9, free = 1e9, next = "slipR", rings = { { 22, TRICK, true }, { 27, STEPR } } },
    evadeL    = { MOVES, 63, from = 28.0, speed = OWN, faces = 6.0, ghost = 1e9, free = 1e9, next = "slipL", rings = { { 28, TRICK, true }, { 34, STEPL } } },
    slipR     = { MOVES, 62, speed = OWN, faces = 6.0, ghost = 18.0, slips = 8.0, free = 18.0, settles = 48.0, next = "idle", ease = 20.0, rings = { { 9, LANDS } } },
    slipL     = { MOVES, 65, speed = OWN, faces = 6.0, ghost = 18.0, slips = 8.0, free = 16.0, settles = 45.0, next = "idle", ease = 20.0, rings = { { 9, LANDS } } },
    evadeB    = { 1, 203, speed = 1.15, faces = 6.0, ghost = 58.0, slips = 33.0, free = 40.0, walks = 1e9, settles = 58.0, next = "lower", ease = 12.0 },
    spin      = { 20, 93, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "sweep", hits = true },
    -- more answers out of the guard, his own as well: the stick to a side, the spin into the sweep; struck from behind, he turns into it (his state machine: ParryWinToSwipe, BackAttack_FromSwordParryLoop)
    veer      = { 20, 93, aims = 40.0, most = 5.0, ahead = true, free = 1e9, next = "sweep", hits = true, safe = true },
    about     = { 20, 96, aims = 20.0, side = 180.0, astray = 180.0, free = 1e9, next = "sweepB", hits = true, safe = true },
    sweepB    = { 20, 10, from = 20.0, aims = 6.0, free = 18.0, walks = 36.0, links = 100.0, settles = 128.0, next = "idle", hits = true },
    upcut     = { 20, 5, from = 70.0, free = 52.0, links = 135.0, settles = 238.0, next = "idle", hits = true, ease = 24.0 },      -- the launcher from its last wind-up on, which is where the spin ends; so it goes on into the sweep, too
    -- the taunt: his command to the Scudos
    salute    = { 0, 11, free = 30.0, next = "dismiss" },
    -- with lock-on: the sword up and down again (em0601_menace_01). "Human... Exterminate...", he says in it, from 19 on; K wants the second word alone. There is no recording of it, so we begin behind the call and start the line itself 1.42 s in, where it falls in the game: as the sword comes down
    -- The armour is broken: his own staggers, small and big, from the front and from behind. Free from where the game lets him raise his sword again (IsSwordParryReadyAble in their tracks), on foot once he stands. Being thrown (from 250 points on) is the big one here: he has V in him, and flights are the state machine's
    reelS     = { 2, 0, free = 65.0, walks = 96.0, settles = 122.0, next = "idle", ease = 20.0 },
    reelSB    = { 2, 1, free = 70.0, walks = 120.0, settles = 142.0, next = "idle", ease = 20.0 },
    reelL     = { 2, 4, free = 100.0, walks = 166.0, settles = 212.0, next = "idle", ease = 20.0 },
    reelLB    = { 2, 5, free = 82.0, walks = 190.0, settles = 220.0, next = "idle", ease = 20.0 },
    threat    = { 0, 10, from = 20.0, free = 20.0, walks = 130.0, settles = 180.0, next = "idle", rings = { { 100, 921327597, false, 1420.0 } } } },
    -- His armour, the game's own numbers for him (CharCommonParam, class 12): 200 points of DmgReactionValue make him stagger, 250 throw him; his body takes 0.9 of them (RegionParam.ReduceRateReaction), under a fifth of his health 0.7 of that (`rate`, Em0601Parameter.ReactionRate). They don't go back with time (ReactionRecover 0), only by breaking. What his motions add (slash, sweep, overhead, launcher 1.2; the charge 0.1; the spin 0.5) ride.lua asks him for
    -- `guard`: what a blow on the held guard still counts (K); a perfect parry costs nothing
    armour = { lean = 200.0, blown = 250.0, body = 0.9, rate = 0.7, guard = 0.5, shakes = { "Chest", "Hip" } },
    behind = "launch", tame = {}, flat = { overhead = "weak", hammer = "weak", slam = "all", smite = "all", reap = "all", launch = "all", heave = "all", upcut = "all", punch = "all" },
    file = "Collision/CharacterCollider/Enemy/em0601_UBW_Ride.rcol", strikes = {
        slash    = { { 62, 67, 16, hit(155.0, 50.0, -1) } }, cut = { { 62, 67, 16, hit(165.0, 50.0, -1) } },
        upcut    = { { 79, 84, 37, hit(165.0, 200.0, 5, HIGH) } }, launch = { { 79, 84, 37, hit(220.0, 200.0, 5, HIGH) } }, heave = { { 79, 84, 37, hit(130.0, 200.0, 5, HIGH) } },
        -- the slash's blade: what the Scudo's motions ask for (41) is the first hit of a team attack here
        swing1   = { { 25, 30, 16, hit(115.0, 50.0, -1) } }, swing2 = { { 21, 25, 16, hit(115.0, 50.0, -1) } }, swing3 = { { 13, 19, 16, hit(115.0, 50.0, -1) } }, swing4 = { { 45, 50, 16, hit(115.0, 50.0, -1) } },
        punch    = { { 52, 60, 46, hit(175.0, 200.0, 5, HIGH) } },      -- 46: the post before him, half a metre thick, that goes with his launcher; the fist is in it from 52 on
        sweep    = { { 29, 33, 26, hit(135.0, 50.0, -1) } }, overhead = { { 89, 94, 31, hit(185.0, 60.0, 6) } }, sweepB = { { 29, 33, 26, hit(135.0, 50.0, -1) } }, sweepF = { { 29, 33, 26, hit(135.0, 50.0, -1) } }, hammer = { { 89, 94, 31, hit(185.0, 60.0, 6) } },
        slam     = { { 49, 53, 42, hit(320.0, 400.0, 6) } }, smite = { { 49, 53, 42, hit(320.0, 400.0, 6) } },
        tackle   = { { 0, 64, 11, hit(90.0, 50.0, -1, { HitStopTime = 0.0, HitDisableTime = 24.0 }) } }, reap = { { 63, 72, 38, hit(400.0, 400.0, 6) } } },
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
-- A sign that V is in him: the fire the game has for his sword (Em0601.setSwordAuraEffect), which it only lights when he leads his Scudos
-- Not by that call: doLateUpdate looks in every frame whether he may have it (TempProtoStatus.EnableSwordAura) and puts it out again (v0.53.0: K saw none). So the flag, in every frame, as his own states set it
-- With it comes a hiss for as long as it burns (one event, 0xb56cac1d: the lighting, 1.2 s, and a loop over it), "annoying" (K): it fades once the fire is lit
local FIRE = 0xb56cac1d
function HIM.status(e, ride)
    local t = e:get_field("<tempProtoStatus>k__BackingField"); if not t then return end; t:write_qword(0x10, t:read_qword(0x10) | 0x400)
    if not e:get_field("EffectSwordAura") then ride.lit = nil elseif not ride.lit then ride.lit = ride.t elseif ride.lit >= 0.0 and ride.t - ride.lit > 45.0 then ride.lit = -1.0; comp(e, "via.wwise.WwiseContainer"):call("stopTriggered(System.UInt32, System.Single)", FIRE, 0.4) end
end
-- What a motion doesn't bring along, or brings along wrong (every frame, after what he does next is decided; f: its frame).
-- The glint he has for his command to the Scudos (effect 1-1, at his left hand, which is at the hilt then), with its sound: the slash's pause is over (K: "awesome").
-- The trail of his sword. The game has two, 0-0 (magenta) and in his desperate mode 0-5 (orange), both of them only a fifth to a quarter opaque (K: "barely there", and orange doesn't suit him). So theirs is left out and ours drawn over the same frames: 0-0 in a colour of ours, several times over. For the Scudo's motions, whose tracks ask by another way, `disableVFXTriggerTrack`: the field alone, its setter ends all effects he has, the fire on his sword among them
local tune = state.ride or {}; state.ride = tune; tune.sign, tune.trail, tune.layers = nil, nil, nil      -- choices of older versions: K's picks are fixed now
local GLINT, REQUEST = 2439359924, "requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)"      -- SND_MOT_EM0601_FX_SIGNAL_SEND
local TRAILS = { [0] = { 58, 70 }, [5] = { 73, 87 }, [10] = { 20, 40 }, [15] = { 80, 95 }, [32] = { 40, 53 }, [42] = { 55, 75 } }      -- his own motions, by their tracks
local HUE, LAYERS = { 0.65, 0.45, 0.9 }, 6               -- what 0-0 is multiplied by: violet, like the glint; how many on top of each other (K's picks of four and of ten)
local his, ours = nil, false                             -- his effect manager; inside our own request
function HIM.marks(ride, a, f)
    local t = a.trail or a[1] == 20 and TRAILS[a[2]] or nil; local oem = comp(ride.e, "via.effect.script.ObjectEffectManager"); his = oem:get_address()
    local mute = a.trail ~= nil; if (ride.mute or false) ~= mute then ride.mute = mute; oem:set_field("disableVFXTriggerTrack", mute) end
    local own = ride.trail; if own and (own.of ~= ride.since or f and f >= own.till) then ride.trail = nil; for _, c in ipairs(own) do c:call("finishAll") end end
    if t and f and f >= t[1] and f < t[2] and ride.trailed ~= ride.since then
        ride.trailed = ride.since; local key = ride.e:call("get_GameObject"):get_address(); local new, was = { of = ride.since, till = t[2] }, shared.tinted[key]; ours, shared.tinted[key] = true, HUE
        local ok, e = pcall(function() for _ = 1, LAYERS do local c = oem:call(REQUEST, 0, 0, -1); if c then new[#new + 1] = c:add_ref() end end end); ours, shared.tinted[key] = false, was; ride.trail = new; if not ok then error(e) end
    end
    local p = PAUSE[ride.act]; if p and ride.f >= p[1] and ride.f < p[2] and ride.signed ~= ride.since then ride.signed = ride.since; oem:call(REQUEST, 1, 1, -1); comp(ride.e, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", GLINT) end
end
sdk.hook(sdk.find_type_definition("via.effect.script.ObjectEffectManager"):get_method("requestEffectFromFsmOrSequence"), function(args)      -- the game's own trail; who asks for it doesn't look at what it gets (VFXLevelTriggerController.processSequenceLevel)
    local st = thread.get_hook_storage(); st.trail = false; if not his or ours or sdk.to_int64(args[2]) ~= his or sdk.to_int64(args[3]) & 0xFFFFFFFF ~= 0 then return end
    local n = sdk.to_int64(args[4]) & 0xFFFFFFFF; if n == 0 or n == 5 then st.trail = true; return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) local st = thread.get_hook_storage(); if st.trail then st.trail = false; return sdk.to_ptr(0) end; return r end)
function HIM.ends(e) his = nil; pcall(function() comp(e, "via.effect.script.ObjectEffectManager"):set_field("disableVFXTriggerTrack", false) end); local m = e:call("get_cachedMotion"); if m then m:call("set_PlaySpeed", 1.0) end end      -- the execution runs in step with V's
-- What V Attack goes on with: the next of the combo, as long as it lasts (`links`); after a launcher also for one who has gone a step or two to stand right under them
local ONFOOT = { idle = true, walk = true, run = true, halt = true, windup = true, stop = true, march = true, retreat = true, sideR = true, sideL = true }
local function follows(ride, h)
    local act, l = ride.act, ride.linked; local p, t = PAUSE[act], ride.tap
    if p and t and t[1] == act and t[2] >= p[1] and t[2] <= p[2] and h.has(BLOWS, 105) then return "swing1" end
    if CHAIN[act] then return ride.f <= (HIM.acts[act].links or 1e9) and CHAIN[act] or "slash" end
    return l and ONFOOT[act] and ride.t <= l[2] and CHAIN[l[1]] or "slash"
end
-- which of them a press is: x, by where the stick points
function HIM.pick(h, ride, v, x)
    local act = ride.act; if x == "charge" then ride.turned = nil; return (act == "slash" or act == "cut" or act == "ebb") and "goadS" or (act == "reap" or act == "mend" or act == "mend1" or act == "ebb3") and "goadR" or "goad" end
    if (x == "strike" or x == "back") and (act == "evadeB" or act == "lower" and ride.slid) or x == "strike" and (act == "guard" or act == "ward") then return "spin" end      -- the stick is still back from the dodge: that isn't the launcher (K)
    if x == "back" then return ride.f <= (QUICK[act] or -1.0) and "heave" or "launch" end
    local fresh = act == "windup" and ride.f < 12.0      -- the stick pushed for this press: he has hardly set off
    if x == "strike" and (act == "rush" or act == "windup" and not fresh) and h.has(BLOWS, 10) then return "punch" end; if x == "strike" then return follows(ride, h) end
    if x == "crouch" or act == "rush" or act == "windup" then
        local _, d = h.target(v); ride.cries = true; if act == "rush" or act == "windup" and not fresh then return d and d > STRIKES and (act == "rush" and "home" or "lunge") or "slam" end      -- in the dash: on to him, or down with it
        return d and d <= NEAR and "smite" or "lunge"
    end
    return follows(ride, h)
end
local SHIELD = { ward = true, guard = true, slide = true, parry = true, riposte = true, whirl = true, veer = true, about = true, evadeB = true, evadeR = true, evadeL = true, rise = true }      -- the guard's own, and what it can't break off
local PAID = { goad = true, goadS = true, goadR = true, tackle = true, skid = true, reap = true }      -- a bar went into it
-- What the table can't say. True: decided for this frame
function HIM.special(h, ride, v, a, l, yaw, rel)
    local act, set = ride.act, h.set; local f = h.plays(l, a[1], a[2]) and l:call("get_Frame") or 0.0; local on, stop = ride.held > 0.0, ride.dry or ride.leave; local back = ride.far >= 0.5 and math.abs(rel) > BEHIND
    if ride.cries then ride.cries = nil; if act == "lunge" or act == "home" then for _, n in ipairs({ CHARGE, SWELL }) do comp(ride.e, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", n) end end end
    if ride.open and (ride.t > ride.open or not SHIELD[act]) then if not ride.won then ride.shut = ride.t + SHUT end; ride.open = nil end
    if ride.reels then      -- it goes through everything, and the button still held is no guard until it is pressed again, as after a counter
        local x = ride.reels; ride.reels, ride.press, ride.struck, ride.strikes, ride.dodge, ride.linked, ride.armed, ride.wards = nil, nil, nil, false, nil, nil, false, false; ride.act, ride.was = "idle", nil; set(x[1], 4.0); ride.facing = x[2]; return true
    elseif ride.facing then if act:sub(1, 4) == "reel" and ride.f < 14.0 then h.face(ride.facing, 15.0) else ride.facing = nil end end      -- the game turns him so that he goes straight away from the blow
    local wards = ride.wards and not stop; local own = HIM.strikes[act]; local blow = own and not a.loops and f >= own[1][1] - 14.0 and f <= own[#own][2] + 3.0      -- in the middle of a blow nothing breaks him off
    if ride.dodge and ride.t > ride.dodge[2] then ride.dodge = nil
    elseif ride.dodge and not stop and not blow and ride.f >= (a.slips or act == "rise" and a.free or 0.0) and act ~= "evadeR" and act ~= "evadeL" then
        local to = "evade" .. ride.dodge[1]; ride.dodge = nil; if to == "evadeB" or h.has(MOVES, 60) then ride.press, ride.struck = nil, nil; set(to, 9.0); return true end
    end
    if act == "evadeB" and wards and f >= 60.0 then if back then ride.act, ride.f, ride.since = "slide", 0.0, ride.t else set("guard", 12.0) end; return true      -- the same motion, on
    elseif wards and not SHIELD[act] and (ride.f >= a.free or a.hits and (ride.warded or 0.0) > (ride.since or 0.0) and not PAID[act] and not blow and (not own or f < own[1][1])) then ride.press = nil; ride.met, ride.won, ride.paid = {}, nil, nil; ride.open = ride.t >= (ride.shut or 0.0) and ride.t + WINDOW or nil; set("ward", 10.0); return true end
    if not on then ride.strikes = false elseif ride.strikes and act == "slash" and ride.held >= HELD and f >= 40.0 and f <= 54.0 then ride.strikes, ride.press = false, nil; set("hammer", 8.0); return true end
    if (act == "launch" or act == "upcut" or act == "heave") and ride.f >= a.free then ride.linked = { act, ride.t + (a.links - ride.f) / HIM.haste } end; if act ~= "slam" then ride.onto = nil end
    if act ~= "evadeB" and act ~= "lower" then ride.slid = nil elseif act == "evadeB" then ride.slid = true end
    if ride.struck then
        local from = ride.struck; ride.struck = nil
        if act == "ward" or act == "guard" or act == "slide" then
            if math.abs(from) > ROUND then set("about", 5.0); return true end; ride.answer = back and "whirl" or ride.far >= 0.5 and math.abs(rel) > SIDE and "veer" or "riposte"; set("parry", 5.0); return true
        end
    end
    if (act == "guard" and ride.f >= 0.6 * (ride.lerp or 0.0) or act == "ward" and f >= 24.0) and ride.press and ride.press[1] ~= "charge" then local x = HIM.pick(h, ride, v, ride.press[1]); ride.press = nil; set(x, 8.0); return true end
    if act == "parry" then if f >= (ride.answer == "veer" and 9.0 or 22.0) then set(ride.answer or "riposte", ride.answer == "veer" and 6.0 or 3.0); return true end
    elseif act == "ward" then if f >= 24.0 and not wards then set("lower", 12.0); return true end
    elseif act == "guard" then if not wards then set("lower", 8.0); return true elseif back and ride.f >= 0.6 * (ride.lerp or 0.0) and not h.wall(yaw + 180.0) then set("slide", 10.0); return true end
    elseif act == "slide" then if f >= 130.0 then set(wards and "guard" or "lower", 12.0); return true end
    elseif act == "lunge" or act == "home" then
        local _, d = h.target(v); local by = (act == "home" or f >= 96.0) and h.inway(yaw, 4.2, 1.2); if by then ride.onto = by end      -- whoever gets in the way gets it
        if stop or by or h.wall(yaw) or d and d <= STRIKES and (act == "home" or f >= 96.0) or act == "home" and ride.f >= (d and 150.0 or 40.0) then set("slam", 6.0); return true end
    elseif act == "goad" or act == "goadS" or act == "goadR" then if f >= 55.0 and h.wall(yaw) then set("reap", 8.0); return true end
    elseif act == "tackle" then
        if h.wall(yaw) then set("reap", 6.0); return true
        elseif on and back and not stop and not ride.turned then ride.turned = true; set("skid", 6.0); return true
        elseif (f >= 14.0 and f <= 20.0 or f >= 44.0 and f <= 52.0) and (not on or stop or ride.f >= LAPS) then set("reap", 3.0); return true end      -- where the sweep fits on to it
    elseif act == "skid" then if f >= 118.0 then set("tackle", 10.0); return true end
    elseif ride.taunts and not ride.press and ride.far <= 0.0 and ride.f >= a.free and act ~= "salute" and act ~= "threat" then ride.taunts = nil; set((ride.old or 0) & LOCK ~= 0 and "threat" or "salute", 12.0); return true
    elseif not ride.press and ride.f >= math.max(a.free, a.walks or 0.0) and (act ~= "sworn" or ride.far > 0.0) then      -- lock-on: round him, at once: by way of the dash, for a single frame, his sword snapped (v0.53.0: the game can only blend out of one motion). A full tilt towards him is the dash all the same
        if (ride.old or 0) & LOCK ~= 0 and ride.far > 0.0 then
            local d = h.wrap(ride.way - (h.target(v, true) or yaw)); local to = math.abs(d) <= 50.0 and "march" or math.abs(d) >= 130.0 and "retreat" or d < 0.0 and "sideR" or "sideL"
            if to ~= "march" or ride.far < FULL then
                if h.wall(ride.way) or to:sub(1, 4) == "side" and not h.has(MOVES, 4) then to = "idle" end; if act ~= to and ride.f < 0.7 * (ride.lerp or 0.0) then return true end; if act ~= to then set(to, 12.0) elseif a.loops and f >= l:call("get_EndFrame") - 1.0 then set(to, 2.0) end; return true
            end
        elseif a.faces and a.loops and ride.far <= 0.0 then set("idle", 14.0); return true end
    end
    ride.taunts = nil; return false
end
