-- KNIGHTFALL (K's idea, 2026-12-31; design and his verdicts: docs/KNIGHTFALL.md; what the files say: docs/IDEAS.md, "Geryon Rider"): V's head on the body of the Elder Geryon Knight, on Geryon's back. First playable version, under "For testing": stick, leap, four attacks; no price, no entrance, no sounds of its own yet.
-- Horse and knight are objects of our own, by the recipe of the gallery's em5500_viewer.scn: no demons, no thinking. V is there all the same, unseen, in the game's own empty state (Event.IdleMode: no action, no way out of it): he stands where the horse is, so walls, ground, falling, lock-on, camera and the demons' aim are the game's,
-- and the blows are his own attacks (build/build_knightfall.py): his unseen hands are put to the knight's weapon and the horse's neck, where those hits hang.
local tune = state.knightfall or {}; state.knightfall = tune
for k, x in pairs({ call = true, file = true, pace = 1.25, sway = 1.0, blows = 1.0, turns = 1.3, away = 1.0, up = 0.84, high = 2.0, far = 1.2, reins = 1.5, bow = 1 }) do if tune[k] == nil then tune[k] = x end end
local HORSE, KNIGHT, HEAD, CHAINS = "Character/Enemy/em5500/em5500", "Character/Enemy/em5501/em5501", "Character/Player/pl0200_V/", "Prefab/Menu/Gallery/Viewer/Chain/"
local PREFAB = "Prefab/Character/Player/UBW_Knightfall.pfb"      -- all of them as the gallery has them (build/build_knightfall_prefab.py): cloth, constraints, helper joints, stirrups, the variables of the blend trees, V's face and hair
local PARTS = { knight = "em5501_angelo_gabriello", lance = "wpem5501_00", mantle = "em5501_01", reins = "em5500_00", stirrups = "em5501_10", face = "UBW_V_face", hair = "UBW_V_hair" }
local FIRE = "VFX/EffectProvider/EPV_UI/EPV_Menu/EPV_Gallary/Viewer/Enemy/epv_em5500_gallery.pfb"                        -- "always on: mane, hooves"; starts by itself
local R = "via.render.MeshResource"; local M = "via.render.MeshMaterialResource"
local FILES = { horse = { R, HORSE .. ".mesh" }, horseSkin = { M, HORSE .. ".mdf2" }, horseMoves = { "via.motion.MotionBankResource", "Animation/Enemy/em5500/UBW_Geryon.motbank" }, helpers = { "via.motion.JointConstraintsResource", HORSE .. "_subjoint.jcns" }, tail = { "via.motion.ChainResource", CHAINS .. "em5500_Viewer.chain" },
    knight = { R, KNIGHT .. ".mesh" }, knightSkin = { M, KNIGHT .. ".mdf2" }, knightMoves = { "via.motion.MotionBankResource", "Animation/Enemy/em5500/em5501/UBW_Geryon_knight.motbank" }, mantle = { R, KNIGHT .. "_01.mesh" }, mantleSkin = { M, KNIGHT .. "_01.mdf2" }, mantleCloth = { "via.motion.ChainResource", CHAINS .. "em5501_01_Ride_Viewer.chain" },
    face = { R, HEAD .. "pl0200_01_head/pl0200_01.mesh" }, faceSkin = { M, HEAD .. "pl0200_01_head/pl0200_01.mdf2" }, hair = { R, HEAD .. "pl0200_03_hair/pl0200_03.mesh" }, hairSkin = { M, HEAD .. "pl0200_03_hair/pl0200_03.mdf2" }, lance = { R, "Character/Enemy/wpem5501_00/wpem5501_00.mesh" }, lanceSkin = { M, "Character/Enemy/wpem5501_00/wpem5501_00.mdf2" }, lanceMoves = { "via.motion.MotionBankResource", "Animation/Enemy/em5500/em5501_Weapon/UBW_Geryon_weapon.motbank" },
    reins = { R, HORSE .. "_00.mesh" }, reinsSkin = { M, HORSE .. "_00.mdf2" } }
local FULL = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local AWAY, BACK_TO, STILL = "Event.IdleMode", "BaseMove.Fall", { 20, 0 }      -- V's state while he rides, and the one he comes back in; what he plays meanwhile: that state has no motion of its own, so his last one went on, and called out of a walk it carried him and the horse away (recorded, v0.88.1)
local CANE, LOCK, BOOK, JUMP, NIGHT = 0x1000, 0x10, 0x2000, 4, 0x10000      -- PadInput's flags: V Attack, lock-on, the book, jump, Nightmare
local SIZE, DOWN, BACK = 0.50, 0.045, 0.015              -- K's (v0.84.0): V's head with his hair as big as the knight's with helmet and horns; it sits that much deeper and further back in the collar
local SEAT = { 0.0, 0.411, 0.0 }                         -- the rider's root on the horse's Stomach: where the boss's own prefab has him. Their idles against each other give 0.6055, and there he hovers 0.15 over the horse's back (ger_butt.py)
local PIVOT, NECK = 1.3 * SIZE, 1.7467                   -- he turns about a point this far behind his root, between the hind hooves; V's joint Head in his mesh
local WAIT, AGAIN, TRIES, SLOW = 45, 20, 30, 600         -- frames for the files to load, the first time; for the objects; how often it is tried; frames after which the prefab is given up and he is put together by hand
local TILT, HALF, BRIM, EASE, STEADY, GALLOP, BUFFER, CENTRE = 0.25, 0.5, 0.92, 0.3, 4.0, 60.0, 30.0, 4.0        -- the stick: from where it counts, from where he canters, from where it is all the way (and how far it may slip back from there once he gallops); ticks it has to stay there; ticks at full tilt until he gallops (K: a second); ticks a press is remembered; ticks it has to be back in its centre until it counts
local SNAP = 0.65                                        -- how far it has to be pushed the other way to count at once
local NOSE, CHEST = 1.55, 1.0                            -- metres before his root at which a wall stops him; height of the ray
local OUT = 30.0                                         -- degrees his sword arm is swung outward in the slashes (K, v0.86.0)
local SADDLE = 1.8                                       -- metres up from which V comes down again
-- The horse. Motions: bank, motion, frames. They go together as Capcom cut them (ger_links.py, ger_seams.py). starts: by how far he has to turn (degrees, left is plus), and at which frame of the loop each comes out; `tight`: the radius the bent loops are made for (full size)
local STAND = { 0, 1, 269 }
local GAITS = {
    walk = { loop = { 1, 1000, 169 }, left = { 1, 1001, 169 }, right = { 1, 1002, 169 }, stop = { 1, 1006, 83 }, tight = 5.7, starts = { { 0, { 1, 1003, 86 }, 0 }, { 90, { 1, 1004, 160 }, 0 }, { -90, { 1, 1005, 160 }, 0 } }, way = 0.052 },
    canter = { loop = { 1, 1010, 144 }, left = { 1, 1011, 144 }, right = { 1, 1012, 144 }, stop = { 1, 1018, 87 }, tight = 9.2, starts = { { 0, { 1, 1013, 95 }, 0 }, { 90, { 1, 1014, 95 }, 0 }, { -90, { 1, 1016, 95 }, 0 }, { 180, { 1, 1015, 95 }, 108 }, { -180, { 1, 1017, 95 }, 124 } }, way = 0.195 },
    gallop = { loop = { 20, 22, 63 }, left = { 20, 23, 63 }, right = { 20, 24, 63 }, stop = { 1, 1018, 87 }, tight = 15.0, way = 0.36, cycle = 28.0 } }
-- way: metres a frame (full size). The gallop and the charge lose two fifths of their speed towards the end of each loop and start the next with a jerk, and the gallop's pose jumps there too (ger_seams.py; K: "a super minor hitch when it loops"): so his speed is this, always; and of its 63 frames the first 28 are a whole stride, without a seam
local OWED = { 5.0, 55.0 }                               -- frames of a start in which he turns (ger_seams.py); what its motion doesn't turn is added there
-- What he does as a whole, and the knight with him in the same frames. speed: { from frame, how fast }, the boss's own (WorkRateSpeed of their tracks) times the pace; free: from there on the stick, or the next one, may take over; aims: until then he turns to the target or the stick (steers: always the stick), so many degrees a tick; comes: into which frame of the canter
local ACTS = {
    leap = { { 1, 300, 97 }, speed = { { 0, 1.25 }, { 54, 1.0 } }, free = 80, aims = { 24, 4.0 }, steers = true, comes = 39, flies = true },
    stab = { { 20, 20, 98 }, { 20, 20, 98 }, speed = { { 0, 1.25 }, { 54, 1.0 } }, free = 76, aims = { 40, 2.5 }, comes = 39, flies = true },
    -- The launcher's horse, finished motions of our own list (build/knightfall_moves.py). rear: on the spot, he gathers himself and rises with the lance; reelL, reelR: further round, on his hind legs; brake: out of a canter or gallop, a last bound, down on his haunches and sliding as the boss ends his charge, and up. None turns by itself: owes, in which frames he is turned by what it takes, eased; tracks: degrees a tick with which he keeps it there until the blow; pivot: how far behind his root; closes: in which frames he comes up to the one he is locked on to, and how near; leaps: from there on he may be made to leap; tied: at the pace of the attacks; gash: where the lance goes through the ground (build_knightfall_effects.py), one for each thrust; lands: the front hooves strike the ground (hit stop; the boss's stomp and shake are in the motion). Every move in which he comes down out of a rearing has it (K)
    rear = { { 40, 130, 154 }, free = 83, lands = 81.0, goes = 87.0, owes = { 1.0, 16.0 }, tracks = 1.5, blow = 36.0, closes = { 0.0, 16.0, 2.3 }, pivot = 0.45, spot = true, tied = true, leaps = 46, gash = 40 }, brake = { { 40, 140, 151 }, free = 79, lands = 77.0, goes = 87.0, owes = { 1.0, 26.0 }, tracks = 3.2, blow = 31.0, pivot = 0.45, spot = true, tied = true, leaps = 41, gash = 45 },
    reelL = { { 40, 132, 80 }, free = 56, lands = 54.0, goes = 0.0, owes = { 4.0, 36.0 }, pivot = 0.45, spot = true, tied = true, leaps = 46, gash = 50 }, reelR = { { 40, 131, 80 }, free = 56, lands = 54.0, goes = 0.0, owes = { 4.0, 36.0 }, pivot = 0.45, spot = true, tied = true, leaps = 46, gash = 47 },
    -- The gallop that goes on (finished motions, build/knightfall_moves.py). start: out of a canter into it (K's pick of two); bursts: where he shoots off; joins: blend into the loop, and its frame. wheelL, wheelR: the stick thrown round: a skid, round on his hind legs, off again. haltL, haltR: let go of: a skid aside to a stand. slides: how long he goes on as fast as he was, and how long he then takes to stand; runs: his speed is kept in mind
    start = { { 40, 151, 29 }, free = 0, aims = { 99, 2.5 }, steers = true, tied = true, runs = true, bursts = 13.0, joins = { 8.0, 24.0 } },
    wheelL = { { 40, 154, 61 }, free = 37, aims = { 99, 2.5 }, steers = true, owes = { 6.0, 36.0 }, pivot = 0.45, eased = true, tied = true, runs = true, slides = { 4.0, 20.0 }, joins = { 8.0, 24.0 }, lands = 48.0 }, wheelR = { { 40, 153, 61 }, free = 37, aims = { 99, 2.5 }, steers = true, owes = { 6.0, 36.0 }, pivot = 0.45, eased = true, tied = true, runs = true, slides = { 4.0, 20.0 }, joins = { 8.0, 24.0 }, lands = 48.0 },
    haltL = { { 40, 155, 72 }, free = 0, owes = { 5.0, 40.0 }, pivot = 0.45, eased = true, tied = true, runs = true, slides = { 4.0, 24.0 } }, haltR = { { 40, 156, 72 }, free = 0, owes = { 5.0, 40.0 }, pivot = 0.45, eased = true, tied = true, runs = true, slides = { 4.0, 24.0 } },
    settleL = { { 40, 158, 35 }, free = 9, lands = 7.0, goes = 0.0, tied = true }, settleR = { { 40, 157, 35 }, free = 9, lands = 7.0, goes = 0.0, tied = true },      -- let go of in the wheel: down, and to a stand, as the boss ends it
    charge = { { 40, 152, 55 }, { 40, 160, 81 }, tied = true, free = 999, aims = { 133, 3.0 }, lands = 47.0 },      -- out of the stand or the walk: he rears and is off (the boss's start into the gallop); and throws the lance out to its full length, as the boss does before every charge, which goes on for a while in the gallop (out of it, too: THROW)
    rush = { { 20, 51, 63 }, { 20, 51, 62 }, loops = true, free = 999, aims = { 999, 1.0 } },
    skid = { { 20, 57, 187 }, { 20, 54, 187 }, speed = { { 0, 1.0 }, { 52, 1.1 }, { 133, 1.1 } }, free = 38, turned = 136 } }      -- the boss's end of it, about turn: with the stick held back; else he runs on through (BLOWS.thrust)
-- The combo's end on the spot (K's pick, build/knightfall_moves.py): he bows, and springs with the thrust (GO.thrust, GO.springs). Two to choose from, by how long he bows. off: the tick at which he springs; on: the spring's last, from which the gallop goes on by itself, as the boss's does; keeps: until then he is off again out of the skid without a start; stones: where the lance meets the ground, one for each of the three thrusts
for i, off in ipairs({ 23.0, 29.0 }) do ACTS["lunge" .. i] = { { 40, 159 + i, 81.0 + off }, free = off + 26.0, owes = { 1.0, 17.0 }, tracks = 1.5, blow = off, pivot = 0.45, spot = true, tied = true, runs = true, springs = true, off = off, on = off + 9.0, keeps = off + 39.0, leaps = off + 16.0, stones = 55 } end
-- The leap is made to clear a man, by a horse of twice the size: at ours his belly rises by half a metre (K: "tiny and wimpy"). But from 24 to 54 no hoof is on the ground, so there nothing slides, whatever he does: he goes up and on by our sums, as fast as he ran, and the motion is stretched over that time
local FLIGHT, SLOWEST, FASTEST, DIVE, DOWNS = { 24.0, 54.0 }, 0.09, 0.205, 0.34, 48.0      -- its frames; metres a tick at least, out of the stand, at most out of the gallop (the length K found good, v0.88.0), and at most in a dive; at which of its frames the lance meets the ground: that is when he lands
local STOP, JOLT, ON = 5.0, 3.0, { 14.0, 7.0 }           -- the hit stop as the hooves come down, ticks, after the leap and after the launcher (K: "default was good", both); a leap out of the gallop goes on in it right after (K: "the leap shouldn't interrupt your gallop at all"): blend, and the frame of the gallop at which both front hooves stand, as they do there (kit leapgallop.py)
local LANE, NEAR, WIDE = 1.6, 10.0, 0.7                  -- riding past: so far to his left of a target he goes, for the sword is on his right; from how far he minds it, and how far off the stick (radians)
local GO = { aside = 45.0, fresh = 33.0, quick = 18.0, spring = 14.0, keeps = 30.0, skids = 0.15, stride = { 26.0, 35.0 } }      -- fresh: ticks after he has set out in which he still counts as standing (a charge begins with the rearing); quick: ticks in which he turns on the spot and gathers speed faster. The gallop that goes on: degrees he stands aside after the skid; the spring of the start, from this tick of it on; ticks for which a gallop given up may be taken up again without a start; metres a tick he has to have for a skid; the canter's stride of 36 frames and where in it the start fits best (kit ger_seams.py)
local SHUN = 9.0                                         -- ticks he goes on as he was when the stick turns away from the one he is locked on to: time for the back input (K: "the horse just turns around")
local THROW, REACH = { ACTS.charge[2], 0.0 }, 5.3        -- out of the gallop he does so as he rides (K); metres before anybody at which he thrusts, done with it or not. He charges as long as the button is held (K)
local BLOW, SETOFF = 36.0, 31.0                          -- the launcher: ticks from the press to the blow on the spot, and out of the skid
local CLOSER, SWIFT = 1.6, 0.25                          -- metres he comes nearer by at most as he gathers himself, and a tick
-- The knight alone, at any gait: his parts, each { bank, motion, frames }, its speeds (times tune.blows), from which frame on he may strike again; w: the weapon's motion, where it has none by that number
local BLOWS = {
    front = { { { 20, 1095, 85 }, speed = { { 0, 0.85 }, { 12, 1.7 }, { 28, 0.35 }, { 33, 0.9 } }, free = 40, w = { { 20, 43, 98 }, 11 } } },
    back = { { { 20, 41, 77 }, speed = { { 0, 0.7 }, { 9, 1.7 }, { 25, 0.35 }, { 30, 0.9 } }, free = 33 } },
    draw = { { { 20, 80, 35 }, speed = { { 0, 1.3 } }, free = 999, stop = 34 }, { { 20, 81, 72 }, free = 999, stop = 999, loops = true } },
    thrust = { { { 20, 54, 187 }, speed = { { 0, 1.1 }, { 20, 1.4 }, { 27, 0.4 }, { 31, 1.0 } }, free = 50, stop = 84 }, holds = 40.0 } }      -- stop: where he goes back into the seat; holds: until then the horse runs straight on
for k = 0, 4 do      -- stays: until then the horse doesn't set out again; trail: at which frame the boss's program has the trail drawn, and which; cuts: from where on the lance is seen to cut the ground (build_knightfall_effects.py)
    BLOWS["launch" .. k + 1] = { { { 40, 130 + k, 87 }, free = 50, stop = 80, w = { { 40, 130, 87 }, 0.0 }, trail = { 37.0, 20 + k }, cuts = { 31.0, k } }, stays = 56.0, leaps = 46.0 }; BLOWS["up" .. k + 1] = { { { 40, 140 + k, 82 }, free = 45, stop = 75, w = { { 40, 140, 82 }, 0.0 }, trail = { 32.0, 20 + k }, cuts = { 26.0, k } }, stays = 51.0, leaps = 41.0 }
end
for i = 1, 2 do local off, n = ACTS["lunge" .. i].off, 3 * i + 147; for k = 0, 2 do BLOWS["lunge" .. i .. k] = { { { 40, n + k, off + 111.0 }, free = off + 30.0, stop = off + 73.0, w = { { 40, n, off + 111.0 }, 0.0 }, cuts = { off + 4.0, k }, jolts = off }, holds = off + 12.0, leaps = off + 16.0 } end end      -- jolts: shake and rumble
local AFTER = { front = "back", back = "front" }; for k = 1, 5 do AFTER["launch" .. k], AFTER["up" .. k] = "back", "back" end      -- on the spot the third is the thrust (asks)
local SIT, REST = { 0, 0, 190 }, { 20, 9999, 30 }
local ITS = {}; for _, i in ipairs({ 0, 1, 2, 6, 12, 13, 14, 15, 20, 21, 40, 41, 42, 43, 50, 51, 54, 80, 81, 82, 92 }) do ITS[i] = true end      -- the weapon has motions of its own, by the numbers of the knight's; else it is at rest
-- The hits: in which frames of whose motion which of the sets in our file, and what they do (the boss's windows; the numbers: tools/dps.py, docs/KNIGHTFALL.md). DamageTypeBlown -1 staggers, 4 throws away, 5 up (BlownTransType 1: 3.8 m, down after 76 frames), 6 to the ground
local HITS, RAM = { [1095] = { 20, 28, 407 }, [41] = { 13, 25, 413 }, [20] = { 47, 60, 139 }, [54] = { 20, 35, 132 }, own = {} }, { [51] = { 0, 63, 483 }, [22] = { 0, 63, 487 }, move = { [1010] = { 0, 144, 487 } }, own = { [151] = { 12, 29, 487 }, [153] = { 0, 26, 333 }, [154] = { 0, 26, 333 }, [155] = { 0, 30, 333 }, [156] = { 0, 30, 333 } } }; for i = 1, 2 do local off = ACTS["lunge" .. i].off; for k = 147 + 3 * i, 149 + 3 * i do HITS.own[k] = { off, off + 8.0, 118 } end end; for k = 0, 4 do HITS.own[130 + k], HITS.own[140 + k] = { BLOW, BLOW + 6.0, 125 }, { SETOFF, SETOFF + 6.0, 125 } end      -- the knight's; the horse's: in the charge, whoever he rides into at a canter or gallop (487), and in a skid, sideways (333)
local WORTH = { [407] = { DamageValue = 110.0, DmgReactionValue = 100.0, DamageTypeBlown = -1, HitStopTime = 5.0, HitDisableTime = 30.0 }, [413] = { DamageValue = 110.0, DmgReactionValue = 100.0, DamageTypeBlown = -1, HitStopTime = 5.0, HitDisableTime = 30.0 },
    [125] = { DamageValue = 250.0, DmgReactionValue = 150.0, DamageTypeBlown = 5, BlownTransType = 1, HitStopTime = 8.0, HitDisableTime = 40.0 }, [139] = { DamageValue = 300.0, DmgReactionValue = 200.0, HitStopTime = 8.0, HitDisableTime = 60.0 },
    -- Ridden into: no wall, but a bump (K). Away from him, as the boss's own ramming (16); a stagger for the weak, points against the super armour of the strong; once a second. In the skid thrown over, by the shortest way there is (CustomTransScaleParamID 102: 0.4 of S, as Nightmare's tackle)
    [487] = { DamageValue = 30.0, GuardDmgValue = 30.0, DmgReactionValue = 100.0, DamageTypeLean = 2, DamageTypeBlown = -1, HitBackDir = 7, HitEffType = 6, HitSeType = 3, HitStopTime = 0.0, HitDisableTime = 60.0, StylishPoint = 50.0 }, [87] = { DamageValue = 30.0, GuardDmgValue = 30.0, DmgReactionValue = 50.0, DamageTypeLean = 1, DamageTypeBlown = -1, HitBackDir = 7, HitEffType = 6, HitSeType = 3, HitStopTime = 0.0, HitDisableTime = 60.0, StylishPoint = 50.0 },      -- jumped through: the small flinch, no step back, so that he is still there for the stab
    [333] = { DamageValue = 60.0, GuardDmgValue = 60.0, DmgReactionValue = 150.0, DamageTypeLean = 2, DamageTypeBlown = 4, BlownTransType = 0, CustomTransScaleParamID = 102, HitBackDir = 7, HitEffType = 7, HitSeType = 4, HitStopTime = 3.0, HitDisableTime = 60.0, StylishPoint = 100.0 },
    [118] = { DamageValue = 300.0, DmgReactionValue = 300.0, DamageTypeBlown = 4, BlownTransType = 1, HitBackDir = 7, DamageTypeLean = 2, HitStopTime = 8.0, HitDisableTime = 60.0 }, [483] = { DamageValue = 60.0, DmgReactionValue = 100.0, DamageTypeBlown = -1, HitEffType = 7, HitSeType = 4, HitStopTime = 0.0, HitDisableTime = 40.0 }, [132] = { DamageValue = 250.0, DmgReactionValue = 200.0, HitStopTime = 8.0, HitDisableTime = 40.0 } }
local RCOL, GROUP, SHAPES = "Collision/CharacterCollider/Player/pl0200_UBW_Knightfall.rcol", 3, "via.physics.RequestSetColliderResource"      -- V's groups: his own, Mirage Edge's two, this one
-- In each frame: the ground goes without "he takes off" (NoAutoFall), none of V's own moves or orders (DisableActionCancel: Player.doCharacterUpdateCommon then leaves out updateCancel); nobody is pushed by him (PressOff)
local NOFALL, NOACT, NOPRESS, FLY = 0x1000000000, 0x200000, 0x20, 0x2      -- Fly: no gravity of the game's, in our own flight
local held, ride, old, said, fire, warm, told, night = {}, nil, 0, "", nil, false, 0, {}
local failed = {}; local mould, broken                  -- the prefab, and whether it can't be had
local function L(fmt, ...) log.info(string.format("[UBW knightfall] " .. fmt, ...)) end
local function soft(what, f, ...) local ok, x = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(x)) end; return ok and x end
local function b(k) return "<" .. k .. ">k__BackingField" end
local function node(v, tree) local f = v:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", tree or 0)) or "" end
local function act(v, name, tree) v:call(FULL, sdk.create_managed_string(name), tree or 0, 0.0, 0.0, 1, 0, true, true, false, 0) end
local function holder(i)
    if not held[i] then local kind, path = FILES[i][1], FILES[i][2]; local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end; held[i] = r:add_ref():create_holder(kind .. "Holder"):add_ref() end
    return held[i]
end
local function valid(go) local ok, x = pcall(go.call, go, "get_Valid"); return ok and x == true end
local function destroy(go) if go and valid(go) then sdk.find_type_definition("via.GameObject"):get_method("destroy(via.GameObject)"):call(nil, go) end end
local function drop(r) if r and r.man then for i = #r.man.all, 1, -1 do pcall(destroy, r.man.all[i].go) end end; if r and r.horse then pcall(destroy, r.horse.go) end end
local function vec(x, y, z) return Vector3f.new(x, y, z) end
local function component(go, name) local c = go:call("createComponent(System.Type)", sdk.typeof(name)); if not c then error("no " .. name) end; return c:add_ref() end
local function body(name, mesh)                          -- an object with a mesh, not shown yet
    local go = sdk.find_type_definition("via.GameObject"):get_method("create(System.String)"):call(nil, sdk.create_managed_string(name)); if not go then error("no object") end; go = go:add_ref()
    local m = component(go, "via.render.Mesh"); m:call("set_DrawDefault", false); m:call("setMesh", holder(mesh)); m:call("set_Material", holder(mesh .. "Skin")); return { go = go, mesh = m, tr = go:call("get_Transform"):add_ref() }
end
local function moving(x, bank, layers, root)             -- and motions; setLayerCount makes empty places only
    local m = component(x.go, "via.motion.Motion"); x.motion, x.layers = m, {}; m:call("set_MotionBankAsset", holder(bank)); m:call("setLayerCount", layers)
    for i = 1, layers do local l = m:call("getLayer", i - 1); if not l then l = sdk.create_instance("via.motion.TreeLayer"):add_ref(); m:call("setLayer", i - 1, l) end; x.layers[i] = l end
    m:call("set_RootMotion", root); x.root = root        -- 2: the engine takes the way out of the motion, at our scale and through every blend (measured, v0.81.0); 0: no way, no height
end
local function cloth(x, chain)                            -- timing 4 (Last): as the gallery has it, after a script's last word on the joints
    soft("cloth", function() local c = component(x.go, "via.motion.Chain"); c:call("set_UpdateTiming", 4); c:call("set_ChainAsset", holder(chain)); x.cloth = c end)
end
local function settle(x) if x.cloth then soft("settle", x.cloth.call, x.cloth, "restart") end end
local function quat(a) return Quaternion.new(math.cos(a / 2), 0.0, math.sin(a / 2), 0.0) end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function clamp(x, m) return math.max(-m, math.min(m, x)) end
local function pace(speeds, f) local x = 1.0; for _, s in ipairs(speeds or {}) do if f >= s[1] then x = s[2] end end; return x end
local function change(l, m, blend, at, loop) l:call("changeMotion", m[1], m[2], at or 0.0, blend, 2, 1); l:call("set_WrapMode", loop and 2 or 1) end
-- A motion just changed: the engine names the new one at once, but its frame is the *old* one's until the motions have run (K's run of v0.85.0: a third of the hits fell in the first frame of a blow, and a start turned him all at once)
local function frame(x) if x.set == ride.age then return x.at end; return x.layers[1]:call("get_Frame") end
local function still(v) local l = v:call("get_cachedMotion"):call("getLayer", 0); if l:call("get_MotionBankID") ~= STILL[1] or l:call("get_MotionID") ~= STILL[2] then change(l, STILL, 0.0, 0.0, true) end end
local function plays(l, m) return l:call("get_MotionBankID") == m[1] and l:call("get_MotionID") == m[2] end
local function child(x, parent, name, p, s) x.tr:call("set_Parent", parent); x.tr:call("set_ParentJoint", name); x.tr:call("set_LocalPosition", vec(p[1], p[2], p[3])); x.tr:call("set_LocalRotation", Quaternion.new(1.0, 0.0, 0.0, 0.0)); x.tr:call("set_LocalScale", vec(s, s, s)) end
-- His fire, the lightning on the weapon and the mantle's are one container on the horse; the last two go to the objects below him with these numbers (without them: to the ground under him, K, v0.83.0)
local function marked(x, id) soft("mark", function() component(x.go, "via.relib.effect.behavior.ReLibEPVStandardChild"):set_field("RelationChildId", id) end) end
local function make()                                    -- both, unseen
    local x = body("UBW_Geryon", "horse"); ride.horse = x; moving(x, "horseMoves", 2, 2); x.layers[2]:call("set_BlendMode", 0); x.layers[2]:call("set_BlendRate", 0.0)
    soft("helper joints", function()
        local c = component(x.go, "via.motion.JointConstraints"); c:call("setLayerCount", 1); local y = c:call("getLayer", 0); if not y then y = sdk.create_instance("via.motion.JointConstraintsLayer"):add_ref(); c:call("setLayer", 0, y) end; y:call("set_JointConstraintsAsset", holder("helpers"))
    end)
    cloth(x, "tail"); x.tr:call("set_LocalScale", vec(SIZE, SIZE, SIZE))
    local m = body("UBW_Knight", "knight"); m.all = { m }; ride.man = m; moving(m, "knightMoves", 1, 0); child(m, x.tr, "Stomach", SEAT, 1.0)      -- his own root is always in the saddle (root motion 0), whatever height his motion gives it
    local function more(key, f) local c = soft(key, function() local c = body("UBW_Knight_" .. key, key); m.all[#m.all + 1] = c; f(c); return c end); m[key] = c or nil end
    more("mantle", function(c) component(c.go, "via.motion.Motion"); c.tr:call("set_Parent", m.tr); c.tr:call("set_SameJointsConstraint", true); cloth(c, "mantleCloth"); marked(c, 1) end)
    more("lance", function(c) moving(c, "lanceMoves", 1, 0); child(c, m.tr, "R_WeaponHand", { 0.0, 0.0, 0.0 }, 1.0); marked(c, 0) end)
    more("reins", function(c) component(c.go, "via.motion.Motion"); c.tr:call("set_Parent", m.tr) end)      -- hung by us (rope), not by the game's cloth
    more("face", function() end); more("hair", function() end)
end
local function cast(v)                                   -- the same out of the prefab, into V's own folder: what the game's pause switches off, or an end of the mission takes away, takes him along
    local d = v:call("get_GameObject"):call("get_Folder"); local p = v:call("get_position"); local go = mould:call("instantiate(via.vec3, via.Folder)", vec(p.x, p.y, p.z), d); if not go then error("nothing came of the prefab") end; go = go:add_ref(); go:call("set_DrawSelf", false)
    local function part(g) local function has(t) local c = g:call("getComponent(System.Type)", sdk.typeof(t)); return c and c:add_ref() end
        local x = { go = g, tr = g:call("get_Transform"):add_ref(), mesh = has("via.render.Mesh"), motion = has("via.motion.Motion"), cloth = has("via.motion.Chain"), fx = has("via.effect.script.ObjectEffectManager"), layers = {} }; if x.motion then x.root = x.motion:call("get_RootMotion") end; return x end
    local x, found = part(go), {}; local function look(t) local c = t:call("get_Child"); while c do local g = c:call("get_GameObject"); found[tostring(g:call("get_Name"))] = g:add_ref(); look(c); c = c:call("get_Next") end end; look(x.tr)
    ride.horse, ride.file = x, true
    local m = found[PARTS.knight] and part(found[PARTS.knight]); if not m then error("no knight in the prefab") end; m.all = { m }; ride.man = m; for k, n in pairs(PARTS) do if k ~= "knight" then if not found[n] then error("not in the prefab: " .. n) end; m[k] = part(found[n]); m.all[#m.all + 1] = m[k] end end
    L("CHECK out of the prefab, in %s", d and tostring(d:call("get_Path")) or "no folder")
end
local function whole()                                   -- has all of it come?
    if ride.file then local h, m = ride.horse, ride.man       -- out of the prefab: its motions have their first layer once it has woken up; the horse gets the one for bending on top
        for _, x in ipairs({ h, m, m.lance }) do local l = x.layers[1] or x.motion:call("getLayer", 0); if not l then return false end; x.layers[1] = l
            if l:call("get_Resource") then l:call("clearMotionResource") end      -- it would play that one for ever, whatever changeMotion says (v0.89.0)
        end
        if not h.layers[2] then h.motion:call("setLayerCount", 2); local two = sdk.create_instance("via.motion.TreeLayer"):add_ref(); h.motion:call("setLayer", 1, two); two:call("set_BlendMode", 0); two:call("set_BlendRate", 0.0); h.layers[2] = two end
    end
    local full = ride.horse.mesh:call("get_MaterialNum") > 0 and ride.horse.motion:call("hasMotion(System.UInt32, System.UInt32)", 1, 1010) and ride.man.motion:call("hasMotion(System.UInt32, System.UInt32)", 20, 40)
    for _, c in ipairs(ride.man.all) do full = full and c.mesh:call("get_MaterialNum") > 0 end; return full
end
local function burn()
    if not fire then fire = sdk.create_instance("via.Prefab"):add_ref(); fire:call(".ctor"); fire:call("set_Path", FIRE); fire:call("set_Standby", true) end
    ride.fires = component(ride.horse.go, "via.effect.script.ObjectEffectManager"); ride.fires:set_field("DataContainer", fire)
end

-- His motions ask for their sounds and effects themselves (the prefab has the boss's containers on horse, knight and weapon). What is added at a gallop and in the rush: the boss's own bow wave (Em5501.updateRushWindPressureEffect: the knight's 2-0, and 2-1 when it ends) and the players' sprint together (K); at each hoof that comes down Stinger's dust, smaller at a canter. 300 is ours: build_knightfall_effects.py
-- Into the gallop (K's picks, v0.90.3): his own smoke as when he warps (30) and the sprint's beginning, three times a man's size (32); the boss's kick-off and his snort as he sets out to rush (h:45, h:50), and the gust with which Dante and Nero break into their sprint (DashEffectController; snd_pl_cmn_action, on the horse: from V, who isn't to be seen, nothing was heard, v0.90.1)
local KICKOFF, SNORT, GUST = 0x404FDC98, 0x612AC762, 0xC36DFAD9      -- SND_MOT_EM5500_MT_FT_RUSHSTART, .._VO_RUSH_START
-- His voice (K: "vocalizing any time its head is moving sharply"): most of his motions ask for it themselves. Here where they don't (kit cries.py: how fast the head turns, and what is asked for), or where we begin behind it. The whinny, a snort, a longer one, his breath at a run (.._VO_INANAKI, _IDLE_02, _IDLE_03, _RUNBREATH)
local VOICE = { kick = { KICKOFF, 0.0 }, neigh = { 0xB5CFBEB8, 20.0 }, snort = { 0x10F07C0E, 20.0 }, toss = { SNORT, 20.0 }, blows = { 0x60876AC0, 40.0 }, breath = { 0x9999373B, 66.0 } }      -- and how many ticks after the last one at the earliest
local HOOVES = { [22] = { 28, { 2, "breath" }, { 4, 10 }, { 6, 11 }, { 23, 12 }, { 25, 13 } }, [51] = { 63, { 1, "breath" }, { 3, 10 }, { 9, 11 }, { 26, 12 }, { 28, 13 }, { 31, 10 }, { 36, 11 }, { 56, 12 }, { 59, 13 } },
    [130] = { 999, { 81, 10 }, { 82, 11 } }, [140] = { 999, { 8, 12 }, { 9, 13 }, { 10, 10 }, { 12, 11 }, { 17, 12 }, { 22, 13 }, { 77, 11 }, { 78, 10 } },      -- the launcher's: as he slides, and as he comes down (the boss's own clouds are too big for that, K)
    [151] = { 999, { 2, "toss" }, { 13, 12 }, { 14, 13 }, { 20, 10 }, { 21, 11 } }, [152] = { 999, { 39, 13 }, { 45, "kick" }, { 47, 12 }, { 47, 10 }, { 50, 11 } },
    [153] = { 999, { 5, 10 }, { 5, 11 }, { 7, 12 }, { 10, 13 }, { 14, 12 }, { 18, 13 }, { 48, 11 }, { 48, 12 }, { 50, 13 }, { 50, 10 } }, [154] = { 999, { 5, 11 }, { 5, 10 }, { 7, 13 }, { 10, 12 }, { 14, 13 }, { 18, 12 }, { 48, 10 }, { 48, 13 }, { 50, 12 }, { 50, 11 } },
    [155] = { 999, { 4, 12 }, { 5, 10 }, { 5, 11 }, { 6, 13 }, { 11, 12 }, { 15, 13 } }, [156] = { 999, { 4, 13 }, { 5, 11 }, { 5, 10 }, { 6, 12 }, { 11, 13 }, { 15, 12 } }, [157] = { 999, { 7, 11 }, { 11, 10 } }, [158] = { 999, { 7, 10 }, { 11, 11 } },
    [131] = { 999, { 28, "neigh" }, { 54, 11 }, { 57, 10 } }, [132] = { 999, { 28, "neigh" }, { 54, 10 }, { 57, 11 } }, [1013] = { 999, { 46, "snort" } }, [1014] = { 999, { 5, "toss" } }, [1016] = { 999, { 5, "toss" } }, [1018] = { 999, { 12, "snort" } },
    [300] = { 999, { 58, "snort" } }, [20] = { 999, { 57, "blows" } }, [50] = { 999, { 21, "toss" }, { 58, "blows" } },
    [1010] = { 144, { 5, 20 }, { 21, 23 }, { 29, 21 }, { 29, 22 }, { 42, 20 }, { 56, 23 }, { 64, 22 }, { 71, 21 }, { 77, 20 }, { 92, 23 }, { 100, 22 }, { 102, 21 }, { 115, 20 }, { 127, 23 }, { 135, 22 }, { 137, 21 } } }      -- by motion: its round; at which frame which hoof comes down (kit ger_hooves.py)
for i = 1, 2 do local off = ACTS["lunge" .. i].off; local on = off + 9.0; HOOVES[159 + i] = { 999, { off - 5.0, "toss" }, { off + 1.0, 12 }, { off + 4.0, 13 }, { on + 4.0, 13 }, { on + 5.0, 11 }, { on + 5.0, 10 }, { on + 6.0, 12 }, { on + 11.0, 13 }, { on + 15.0, 12 } } end      -- the thrust's: off with the hind hooves, and into the skid
local function effect(x, set, id, keep) local c = soft("effect", function() return x.fx:call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", set, id, -1) end); if c and keep then ride.wind[#ride.wind + 1] = c:add_ref() end; return c end
local function calm() if not ride.wind then return end; for _, c in ipairs(ride.wind) do soft("wind", c.call, c, "finishAll") end; ride.wind = nil; effect(ride.man, 2, 1) end
GO.slips = { haltL = { 4, 17, 4, 27 }, wheelL = { 4, 14, 4, 16 }, brake = { 7, 27, 8, 31 }, lunge1 = { 36, 46, 34, 46 }, lunge2 = { 42, 52, 40, 52 } }; GO.slips.haltR, GO.slips.wheelR = GO.slips.haltL, GO.slips.wheelL      -- from when to when the front hooves slide over the ground, and the hind ones
GO.scorches = function(h)                                -- burnt ground where they do, as under Cavaliere's wheels (K's idea): a line for each hoof (K's pick of two), painted every 0.35 m
    local s = h.kind == "act" and GO.slips[h.act]; if not s or not plays(h.layers[1], h.now) then ride.scorched = nil; return end; local f, l = frame(h), ride.scorched
    if f < math.min(s[1], s[3]) or f > math.max(s[2], s[4]) or l and (ride.x - l[1]) ^ 2 + (ride.z - l[2]) ^ 2 < 0.35 ^ 2 then return end; ride.scorched = { ride.x, ride.z }
    for i = 0, 3 do local k = i < 2 and 1 or 3; if f >= s[k] and f <= s[k + 1] then effect(h, 300, 60 + i) end end
end
GO.blast = function(h)                                   -- as he shoots off: his smoke, the sprint's beginning, the gust
    if not ride.file then return end; effect(h, 300, 30); effect(h, 300, 32); soft("gust", function() local c = h.go:call("getComponent(System.Type)", sdk.typeof("via.wwise.WwiseContainer")); for _, id in ipairs({ KICKOFF, GUST }) do c:call("trigger(System.UInt32)", id) end end)
end
local function wind(v)
    local h, m = ride.horse, ride.man; if not ride.file then return end; local on = h.kind == "loop" and h.gait == "gallop" or h.kind == "act" and (h.act == "rush" or h.act == "leap" and h.gallops or ACTS[h.act].bursts and plays(h.layers[1], h.now) and frame(h) >= ACTS[h.act].bursts or ACTS[h.act].springs and h.burst)
    if not on then calm() elseif not ride.wind then
        ride.wind = {}; effect(m, 2, 0, true); effect(h, 300, 2, true); effect(h, 300, 3, true)
    end
    if on and h.kind == "act" and ACTS[h.act].bursts and not h.burst then h.burst = true; if not ride.runs then GO.blast(h) end end      -- only out of something slower: at every change of direction it was too much (K)
    local dust = on and h.act ~= "leap"; if dust and not ride.dust then local c = effect(h, 300, 5); ride.dust = { c and c:add_ref() } elseif not dust and ride.dust then local c = ride.dust[1]; if c then soft("dust", c.call, c, "finishAll") end; ride.dust = nil end
    soft("scorches", GO.scorches, h)
    ride.cried = (ride.cried or 99.0) + (ride.dt or 0.0); local t = HOOVES[h.now[2]]; if not t or not plays(h.layers[1], h.now) then h.hoof = nil; return end; local f = frame(h) % t[1]; local was = h.hoof or f; h.hoof = f
    for i = 2, #t do local k = t[i][1]; if was <= f and was < k and k <= f or was > f and (was < k or k <= f) then local x = VOICE[t[i][2]]; if not x then effect(h, 300, t[i][2]); if t[i][2] < 20 then effect(h, 300, t[i][2] + 60) end elseif ride.cried >= x[2] then ride.cried = 0.0; soft("voice", function() h.go:call("getComponent(System.Type)", sdk.typeof("via.wwise.WwiseContainer")):call("trigger(System.UInt32)", x[1]) end) end end end
end

-- THE HITS
local function hits(v)                                   -- our file as V's fourth group; true once the engine has it. Mirage Edge counts on being the second and third, so those come first
    if ride.armed then return true end; if not shared.colliders or not shared.colliders(v) then return false end
    local r = v:call("get_cachedRequestSetCollider")
    if r:call("getRequestSetGroupsCount") <= GROUP then
        local file = sdk.create_resource(SHAPES, RCOL); if not file then error("file not found: " .. RCOL) end
        local g = sdk.create_instance("via.physics.RequestSetCollider.RequestSetGroup"):add_ref(); g:call("set_Resource", file:add_ref():create_holder(SHAPES .. "Holder"):add_ref()); r:call("setRequestSetGroupsCount", GROUP + 1); r:call("setRequestSetGroups", GROUP, g); return false
    end
    local function of(id) return r:call("getRequestSetUserData(System.UInt32, System.UInt32)", GROUP, id) end
    for id in pairs(WORTH) do if not of(id) then return false end end
    for id, x in pairs(WORTH) do local u = of(id); for k, y in pairs(x) do u:set_field(k, y) end end; ride.armed = true; L("CHECK the hits are there"); return true
end
local function strike(v, id)
    if not hits(v) then return end; local hc = v:call("get_cachedHitController"); local own = hc:get_field("ColliderAssetIndex"); hc:set_field("ColliderAssetIndex", GROUP)
    local ok, e = pcall(hc.call, hc, "requestCollider", id, nil); hc:set_field("ColliderAssetIndex", own); if not ok then error(e) end
end
-- His body, for the game's own pushing (AdjustPress: whoever overlaps is moved apart, each by the other's share of their weights; HitController.ManualWeight, set anew in each frame from the character's parameters). The shape: set 22 of our file. While PressOff is on, requestCollider lets no shape for pushing through: so V's own stays out, and it is off for this one call.
-- SOLID: how heavy: a Behemoth, or one of the Queens (160); Caina 4, Empusa 3, Scudo Angelo 7, Riot and Judecca 100, Nobody 140, Nightmare and Geryon 1000, the great ones 10000 and not to be moved. Not in his attacks, which go through or to a place beside their target, and not in the air
GO.solid, GO.body = 160, { start = true, wheelL = true, wheelR = true, haltL = true, haltR = true, settleL = true, settleR = true, lunge1 = 46.0, lunge2 = 52.0 }      -- a number: from that frame on
GO.press = function(v)
    local h = ride.horse; local from = GO.body[h.act]; if ride.air or h.kind == "act" and not (from == true or from and frame(h) >= from) then return end; local t = v:get_field(b("tempStatus")); if not t then return end
    local was = t:read_qword(0x10); t:write_qword(0x10, was & ~NOPRESS); local ok, e = pcall(strike, v, 22); t:write_qword(0x10, was); if not ok then error(e) end
end
-- The leap (K: the same impact, but not at the cost of the stab out of it): who is in his way in the air flinches where he stands; who is under him as he comes down is thrown, as in the skid. With V Attack neither: then the lance is what hits
GO.tramples = function(v, dt)
    local h = ride.horse; if h.act ~= "leap" then ride.tramples = nil; return end
    if ride.air then strike(v, 87); ride.tramples = 4.0 elseif h.landed == 1 and (ride.tramples or 0.0) > 0.0 then ride.tramples = ride.tramples - dt; strike(v, 333) end
end
GO.weigh = function(v) v:call("get_cachedHitController"):set_field("ManualWeight", GO.solid) end
local function swings(v, x, list)                        -- x: horse or knight with what he plays; in each frame of its window, and once if a frame jumps over it
    if not plays(x.layers[1], x.now) or x.set == ride.age then return end; local f, h = frame(x), (x.now[1] == 20 and list or x.now[1] == 40 and list.own or x.now[1] == 1 and list.move or {})[x.now[2]]; if h and f >= h[1] and (x.last or 0.0) < h[2] then strike(v, h[3]) end; x.last = f
end

-- THE HORSE
local function play(x, m, blend, at, loop) x.now, x.last, x.set, x.at = m, at or 0.0, ride.age, at or 0.0; change(x.layers[1], m, blend, at, loop) end
local function stand(blend) local h = ride.horse; ride.runs = nil; h.kind, h.gait, h.act = "stand", nil, nil; play(h, STAND, blend or 14.0, 0.0, true) end
local function going(name, blend, at) local h = ride.horse; h.kind, h.gait, h.act, h.side, h.calm = "loop", name, nil, nil, math.max(blend or 20.0, 12.0); h.went = nil; if name == "gallop" then ride.runs, ride.slow = true, 0.0 end; play(h, GAITS[name].loop, blend or 20.0, at, true) end      -- calm: no other gait before the blend is over (the game blends out of one motion only)
local function halt(blend) local h = ride.horse; ride.runs = nil; local g = h.gait or "canter"; local just = h.went and h.went < GO.fresh; h.kind, h.act, h.went = "stop", nil, nil; play(h, GAITS[g].stop, blend or 14.0, just and g ~= "walk" and 34.0 or 0.0) end      -- hardly off: only the end of it
local function depart(name, rel, blend)                  -- out of the stand: the start that turns him nearest to where the stick points, the rest of it on top
    local h = ride.horse; if h.kind == "act" and not ACTS[h.act].runs then ride.pace = 0.05 end
    if name == "canter" and math.abs(rel) < 1.9 then going(name, blend or 10.0, 0.0); h.went = 0.0; return end      -- into the canter itself, whose first frame is 11 degrees from the stand, and turned as he goes: the boss's starts rock back and creep for 40 frames (K: "a full dead second .. looks and feels horrible"). From behind him still that
    local best; for _, s in ipairs(GAITS[name].starts) do local off = math.abs(wrap(rel - math.rad(s[1]))); if not best or off < best[1] - 1e-6 then best = { off, s } end end
    local s = best[2]; h.kind, h.gait, h.act, h.out, h.paid = "start", name, nil, s[3], nil; h.owed = wrap(rel - math.rad(s[1])); play(h, s[2], blend or 8.0)
end
local function weapon(m, at, blend, w)                   -- the knight's weapon goes along
    local c = ride.man.lance; if not c then return end; local own = w and w[1] or (m[1] == 20 and ITS[m[2]] or m[1] == 40 and m[2] == 160) and m; if own or c.now ~= REST then c.now = own or REST; change(c.layers[1], c.now, blend, own and at + (w and w[2] or 0.0) or 0.0, not own) end
end
local function sit(blend) local m = ride.man; ride.mark = nil; m.kind, m.blow, m.part = "sit", nil, nil; play(m, SIT, blend or 12.0, 0.0, true); weapon(SIT, 0.0, blend or 12.0) end      -- and the weapon: its glow is a track of its motions, at the end of the dive's there is none (K: "the weapon loses its particles")
local function blow(name, part, blend, at)
    local m = ride.man; local p = BLOWS[name][part]; m.kind, m.blow, m.part, m.trail, m.cuts, m.jolts = "blow", name, part, p.trail, p.cuts, p.jolts; play(m, p[1], blend, at, p.loops); weapon(p[1], at or 0.0, blend, p.w)
    if part == 1 then L("CHECK %s, he at %s %s; slowest since the last blow %.2f", name, ride.horse.kind, ride.horse.act or ride.horse.gait or "", ride.low or 1.0); ride.low = nil end
end
local function perform(name, blend, from, his)           -- what both do together; his: what the knight does first instead, { motion, from frame }
    local h, m, a = ride.horse, ride.man, ACTS[name]; local at = from or 0.0; if name ~= "stab" then ride.air, h.landed = nil, nil end; h.gallops = name == "leap" and (h.kind == "loop" and h.gait == "gallop" or h.kind == "act" and (h.act == "rush" or ACTS[h.act].joins ~= nil)); h.owed, h.paid, h.off, h.turns, h.near, h.gone, h.spends, h.struck, h.burst, ride.up = nil, nil, nil, 0.0, nil, nil, nil, nil, nil, nil; if not a.gash then ride.mark = nil else ride.runs = nil end; h.kind, h.act, h.t, h.raised = "act", name, 0.0, his and his ~= true and his[1]; play(h, a[1], blend, at, a.loops); L("CHECK %s, out of %s", name, h.gait or "the stand")
    if his == true then h.raised = m.now elseif a[2] then m.kind, m.blow = "act", nil; local k, f = his and his[1] or a[2], his and his[2] or at; play(m, k, blend, f, a.loops and not his); weapon(k, f, blend) end      -- true: what he does goes on
end
local function target(v)                                 -- the one he is locked on to; with the launcher under way the one it was meant for, lock-on let go or not (K's run of v0.92.0: twice he braked far off)
    local o, at = shared.lockTarget(v); if o then return o, at end; o = ride.mark; if not o then return end; local ok, a = pcall(function() return o:call("get_isValid") and o:call("get_lockOnPosition") end); if ok and a then return o, a end; ride.mark = nil
end
local function aimed(v)                                  -- the one he is locked on to, as a way in the world, and how far; else the stick
    local o, at = target(v); if o and at then local x, z = at.x - ride.x, at.z - ride.z; return math.atan(x, z), math.sqrt(x * x + z * z) end; return ride.way, nil
end
local function prey(way, far, wide, v)                   -- the one he is locked on to (if v is given), else the nearest, if it is there: as a way, how far, and the place
    local function at(p) local x, z = p.x - ride.x, p.z - ride.z; local to, d = math.atan(x, z), math.sqrt(x * x + z * z); if d < far and math.abs(wrap(to - way)) < wide and math.abs(p.y - ride.y) < 3.0 then return to, d, p end end
    local _, lock = nil, nil; if v then _, lock = shared.lockTarget(v) end; if lock then return at(lock) end; local to, near, where
    local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); for i = 0, (list and list:call("get_Count") or 0) - 1 do local e = list:call("get_Item", i); local p = e and e:call("get_position"); if p then local a, d, q = at(p); if d and d < (near or far) then to, near, where = a, d, q end end end
    return to, near, where
end
-- THE LAUNCHER
local launch, ridesUp, beside, braked, closes; do
-- The launcher (K, 2027-01-01): the boss's thrust up, in five motions for a target so many degrees to his right, and the horse rises with it. BEARS: the middle of whom each hits at two to three metres (kit aim2.py). Riding, as the boss does it: he makes for a place beside the one he is locked on to, lance drawn back, and brakes there, on his haunches, and up
local BEARS, LEFT, RIGHT = { rear = { 23.0, 40.0, 60.0, 75.0, 91.0 }, brake = { 27.0, 48.0, 68.0, 84.0, 99.0 } }, 33.0, 82.0      -- LEFT, RIGHT: round on his hind legs, with the first thrust or the last
local AHEAD, HOLDS, NARROW, ASIDE, SLOW = 1.3, 99.0, 1.2, 0.6, 0.07      -- how far before him the target is at the blow (LANE to his right); ticks he rides with the lance drawn at most; radians off his way: further aside he does it where he is; and no skid if it is that far aside and close, or if he is slower than that
local LUNGE, HOP, SKID, DRIFT = 0.1, 8.0, { 8.0, 30.0, 48.0 }, 20.0      -- the skid: metres the motion itself goes until the blow; ticks of the bound before it, at full speed; ticks he slides until he stands, at least, as a rule, at most; degrees he rather turns to the target than thrusts to his side: he slides past it sideways
local function bearing(v) local o, at = target(v); if not o or not at then return end; local x, z, sn, cs = at.x - ride.x, at.z - ride.z, math.sin(ride.a), math.cos(ride.a); return x * sn + z * cs, z * sn - x * cs, at end      -- metres ahead, and to his right
local function nearest(B, b) local k = 1; for i = 2, 5 do if math.abs(B[i] - b) < math.abs(B[k] - b) then k = i end end; return k end
local function slid(f, lasts) local g = math.max(0.0, math.min(f - HOP, lasts)); return math.min(f, HOP) + g - g * g / (2.0 * lasts) end      -- in ticks of his speed: the bound, then slower and slower, as anything that slides
local function skids(go, way) local n, all = math.max(0.0, way - LUNGE) / go - HOP, SETOFF - HOP; return n <= 0.0 and 0.0 or n <= all / 2.0 and 2.0 * n or n < all and all * all / (2.0 * (all - n)) or 999.0 end      -- how long he has to slide to be so far at the blow
local function brake(v, go, lasts, k, why)
    perform("brake", 8.0); local h = ride.horse; h.rode, h.lasts, h.slid, h.along, h.off = go, math.max(SKID[1], math.min(SKID[3], lasts)), 0.0, ride.a, math.rad(BEARS.brake[k]); blow("up" .. k, 1, 8.0); L("CHECK launcher, he brakes %s: %.2f a tick, for %.0f ticks, thrust %d", why, go, h.lasts, k)
end
braked = function(v, h, dt)                              -- his way in this frame, on top of the motion's (which has not begun in the first one): he slides on to the place beside it, whichever way he turns meanwhile
    if (bearing(v) or 0.0) > 1.5 then h.along = h.along + clamp(wrap(beside(v) - h.along), math.rad(2.5) * dt) end
    if h.set >= ride.age - 1 then return h.rode * (ride.rate or 1.0) * dt end; local x = slid(frame(h), h.lasts); local was = h.slid; h.slid = x; return math.max(0.0, x - was) * h.rode
end
closes = function(v, h, a, dt)                           -- while his hooves step anyway he comes up to the one he is locked on to, less if it is beside him: each combo took him a metre back, until nothing reached it (K)
    local w, way, far = a.closes, aimed(v); local f = w and frame(h) or 0.0; if not far or f <= w[1] or (h.near or 0.0) >= 1.0 then return 0.0, 0.0 end
    local x = math.min(1.0, (f - w[1]) / (w[2] - w[1])); x = x * x * (3.0 - 2.0 * x); local was = h.near or 0.0; h.near = x; local most = CLOSER * (0.5 + 0.5 * math.max(0.0, math.cos(way - ride.a))) - (h.gone or 0.0)
    local d = math.min(math.max(0.0, math.min(far - w[3], most)) * (x - was) / (1.0 - was), SWIFT * dt); h.gone = (h.gone or 0.0) + d; return math.sin(way) * d, math.cos(way) * d
end
local function round(B, on, right, o)                    -- by how much he has to turn, on a place o behind his root, to have it at B then: to his left, in degrees
    if not on then return 0.0 end; local x = math.rad(B); return math.deg(x - math.asin(math.max(-1.0, math.min(1.0, o * math.sin(x) / math.max(0.5, math.sqrt((on + o) ^ 2 + right * right))))) - math.atan(right, on + o))
end
local function here(v, go)                               -- the lance reaches from ahead to his right by itself; what it doesn't the horse turns, the shorter way. go: he comes at that speed
    local h, on, right = ride.horse, bearing(v); local b, far = on and math.atan(right, on) or 0.0, on and math.sqrt(on * on + right * right) or 99.0; local spends = not ride.blocked and h.kind ~= "stand" and (go or ride.pace) or 0.0; local from = ride.a      -- what he has of speed is spent on the first ticks: on the way to it, or if it is behind him hardly any
    local slides, lasts = spends >= SLOW and b >= -ASIDE and b <= 1.5 * ASIDE, SKID[2]; if slides then go = spends; if on then local way = math.max(0.0, math.abs(right) < 1.5 and on - 1.8 or on); go = math.min(go, math.max(0.5 * go, (way - LUNGE) / slid(SETOFF, SKID[1]))); lasts = math.min(lasts, skids(go, way)); slides = lasts >= SKID[1] - 0.01 end end      -- out of any canter or gallop, be it just begun or ending; close by he lands shorter
    if slides and on then local x = on - go * slid(SETOFF, lasts) - LUNGE; local d = math.deg(math.atan(right, x)); slides = math.abs(BEARS.brake[nearest(BEARS.brake, d)] - d) <= 40.0; if slides then on = x end end      -- not if it then lies where he would have to turn round for it
    if not slides and on then
        if math.abs(b) < 1.3 then from = ride.a - b; spends = math.min(spends, math.max(0.0, far - 2.2) / 7.9); local k = 1.0 - spends * 7.9 / far; on, right = on * k, right * k else spends = math.min(spends, 0.1); on = on - spends * 7.9 end
    end
    local B = BEARS[slides and "brake" or "rear"]; b = on and math.deg(math.atan(right, on)) or B[1]; local k = nearest(B, b); local o, t, name = ACTS.rear.pivot, B[k] - b, "rear"
    if math.abs(t) > 46.0 then local l, r = round(LEFT, on, right, o) % 360.0, -round(RIGHT, on, right, o) % 360.0; if l <= r then name, k, t = "reelL", 1, l else name, k, t = "reelR", 5, -r end end
    if slides and name == "rear" then brake(v, go, lasts, k, "where he is"); h.owed = math.rad(t) else perform(name, 8.0); h.owed, h.off, h.spends, h.from = math.rad(t), name == "rear" and math.rad(BEARS.rear[k]) or nil, spends, from; blow("launch" .. k, 1, 8.0) end
    L("CHECK launcher on the spot, %s: %.1f ahead, %.1f to his right, thrust %d, he turns by %.0f", h.act, on or -1.0, right or 0.0, k, t)
end
local function left(on, right) return math.sqrt(math.max(0.0, on * on + right * right - LANE * LANE)) - AHEAD end      -- metres to go: straight past it to its left, that far short of it
local function soon(v, way)                              -- which thrust it will be, that far on: where he is then, and how far he can have turned
    local _, _, at = bearing(v); if not at then return 1 end; local e = clamp(wrap(beside(v) - ride.a), 1.2); local mean = ride.a + e / 2.0; local x, z, a = at.x - ride.x - math.sin(mean) * way, at.z - ride.z - math.cos(mean) * way, ride.a + e
    return nearest(BEARS.brake, math.deg(math.atan(z * math.sin(a) - x * math.cos(a), x * math.sin(a) + z * math.cos(a))) - DRIFT)
end
launch = function(v)
    local o = shared.lockTarget(v); ride.mark = o and o:add_ref() or nil
    local h, on, right = ride.horse, bearing(v); local moves = h.gait and h.gait ~= "walk" and (h.kind == "loop" and (h.went or 99.0) > GO.fresh or h.kind == "start" and frame(h) > 50.0 or h.kind == "act" and ACTS[h.act].bursts) and not ride.blocked; local go = moves and math.max(ride.go or ride.pace or 0.1, 0.05) or nil
    if not go or not on or math.abs(math.atan(right, on)) > NARROW or skids(go, left(on, right)) < (math.abs(math.atan(right, on)) > ASIDE and SKID[2] or SKID[1]) then here(v, go); return end
    ride.up = { t = 0.0 }; L("CHECK launcher riding: %.1f ahead, %.1f to his right, %.1f to go at %.2f a tick", on, right, left(on, right), go); ridesUp(v, 0.0, h, ride.man)
end
ridesUp = function(v, dt, h, m, over)                    -- up to the target, and when to brake. The lance is drawn back if there are ten ticks for it: its blend has to end
    local u = ride.up; u.t = u.t + dt; local on, right = bearing(v); local go = math.max(ride.go or ride.pace or 0.1, 0.05); local d = on and left(on, right) or 0.0; local lasts = skids(go, d)
    if lasts <= (on and math.abs(wrap(beside(v) - ride.a)) > 0.5 and 20.0 or u.drawn and SKID[2] or SKID[3]) or ride.blocked or u.t > HOLDS then lasts = on and math.min(lasts, SKID[3]) or SKID[2]; brake(v, go, lasts, soon(v, d), string.format("after %.0f ticks with %.1f to go", u.t, d))
    elseif not u.drawn and (d - LUNGE) / go - slid(SETOFF, SKID[2]) > 10.0 then u.drawn = true; blow("draw", 1, 10.0)
    elseif h.kind == "start" and over then going(h.gait, 4.0, h.out) end
end
beside = function(v) local on, right, at = bearing(v); if not on or on < 1.5 then return ride.a end; local to = math.atan(at.x - ride.x, at.z - ride.z); return math.atan(at.x + math.cos(to) * LANE - ride.x, at.z - math.sin(to) * LANE - ride.z) end      -- the way to the place to its left
end
GO.coasts = function(h, a, dt)                          -- his way in this frame, on top of the motion's: as fast as he was, then slower and slower; whichever way he turns meanwhile
    if h.set >= ride.age - 1 then return h.rode * (ride.rate or 1.0) * dt end; local hop, lasts = a.slides[1], a.slides[2]; local f = frame(h) - (h.since or 0.0); local g = math.max(0.0, math.min(f - hop, lasts)); local x = math.min(f, hop) + g - g * g / (2.0 * lasts); local was = h.slid; h.slid = x; return math.max(0.0, x - was) * h.rode
end
GO.slide = function(name, turns, blend, from)           -- into a skid at the speed he has
    local h = ride.horse; local go = ride.go or ride.pace or 0.1; perform(name, blend, from); h.rode, h.slid, h.along, h.since, h.owed = go, 0.0, ride.a, from or 0.0, turns
end
GO.wheel = function(rel, from) local left = rel > 0.0 and rel < 2.9; GO.slide(left and "wheelL" or "wheelR", (left or rel < 0.0) and rel or rel - 2.0 * math.pi, 8.0, from) end      -- straight behind: to the right
GO.halts = function() local left = (ride.curve or 0.0) >= 0.0; GO.slide(left and "haltL" or "haltR", math.rad(left and GO.aside or -GO.aside), 8.0) end      -- to the side to which he was turning
GO.flows = function() ride.pace = math.max(ride.pace or 0.0, GAITS.gallop.way * SIZE * tune.pace) end      -- these motions end at the gallop's own speed: on at it
GO.burst = function(blend, from) perform("start", blend or 10.0, from) end      -- from: its spring alone
-- THE COMBO'S END (K, 2027-01-02): out of the back slash on the spot he bows, and the thrust with the lance shooting out goes with his spring. SPEARS: how far to his right each of the three goes (the middle of the lance at two to three metres, kit lunge_see.py); the nearest is taken, the rest he turns himself, hooves planted
local SPEARS, GAP = { 16.0, 26.0, 38.0 }, 2.4      -- and how near he comes to whoever is still before him
GO.thrust = function(v)
    local o, at = shared.lockTarget(v); local to; if o and at then to = math.atan(at.x - ride.x, at.z - ride.z) else to = prey(ride.a, 5.0, 1.2) end
    local b = to and -math.deg(wrap(to - ride.a)) or SPEARS[1]; local k = b < 21.0 and 1 or b < 32.0 and 2 or 3; local i = tune.bow == 2 and 2 or 1; perform("lunge" .. i, 12.0); local h = ride.horse; h.owed, h.off, h.slid = math.rad(clamp(SPEARS[k] - b, 95.0)), o and math.rad(SPEARS[k]) or nil, 0.0; blow("lunge" .. i .. k - 1, 1, 16.0)
    L("CHECK thrust %d: %.0f to his right, he turns by %.0f", k, b, SPEARS[k] - b)
end
-- his speed, metres a tick at our size, by ticks since he springs: his own in that motion, to which his hooves push, and a moment faster than the gallop; and the skid after it
GO.leaves = { { 0.0, 0.0 }, { 0.5, 0.036 }, { 1.5, 0.166 }, { 2.5, 0.30 }, { 5.0, 0.312 }, { 7.0, 0.276 }, { 9.0, 0.252 }, { 23.0, 0.0 } }
GO.sprung = function(u) local way = 0.0; for i = 2, #GO.leaves do local a, e = GO.leaves[i - 1], GO.leaves[i]; if u <= a[1] then break end; local x = math.min(u, e[1]) - a[1]; way = way + a[2] * x + (e[2] - a[2]) * x * x / (2.0 * (e[1] - a[1])) end; return way end
GO.springs = function(h, dt, mx, mz)                    -- his way in this frame, on top of the motion's own (mx, mz: the steps to a stand): nobody who stands there is run over, however often; who was thrown is gone
    local f, off = frame(h), ACTS[h.act].off; if h.set >= ride.age - 1 or f < off then return 0.0 end; local x = GO.sprung(f - off); local w = math.max(0.0, x - h.slid); h.slid = x; local own = mx * math.sin(ride.a) + mz * math.cos(ride.a); if own + w <= 0.0 then return w end
    local sn, cs, room = math.sin(ride.a), math.cos(ride.a), 99.0; local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList")
    for i = 0, (list and list:call("get_Count") or 0) - 1 do local e = list:call("get_Item", i); local p = e and e:call("get_position"); if p and math.abs(p.y - ride.y) < 3.0 then local dx, dz = p.x - ride.x, p.z - ride.z; local on = dx * sn + dz * cs; if on > 0.0 and math.abs(dz * sn - dx * cs) < 1.3 then room = math.min(room, on) end end end
    return math.min(own + w, math.max(0.0, room - GAP) * 0.35 * dt) - own
end
GO.jolt = function()                                    -- as the last blow of Vergil's combo: camera "medium" (2 of V's own list), and rumble 4 (both asked for as the tracks of a player's motion do)
    local v = getV(); v:call("requestCameraShake(System.Int32, System.Boolean, via.vec3, System.Single)", 2, false, vec(ride.x, ride.y, ride.z), 1.0)
    v:get_field("CommonParamter"):call("get_padShakePreset"):get_field("PadShakeDataList"):call("get_Item", 4):call("requestShake")
end
local function wish(dt)                                  -- the gait the stick asks for: walk, canter, and all the way, held, the gallop. All the way counts at once, anything less when it has stayed there for a moment (a quick push, or letting go, passes through the others)
    local raw = ride.far >= ((ride.runs or (ride.full or 0.0) >= GALLOP) and BRIM - EASE or BRIM) and "gallop" or ride.far >= HALF and "canter" or ride.far >= TILT and "walk" or nil; if raw == ride.raw then ride.since = (ride.since or 0.0) + dt else ride.raw, ride.since = raw, 0.0 end
    local full = raw == "gallop"; if full or ride.since >= STEADY then ride.want = full and "canter" or raw end
    ride.full = (full or raw and ride.since < STEADY and (ride.full or 0.0) > 0.0) and (ride.full or 0.0) + dt or 0.0; if ride.runs and full then ride.full = math.max(ride.full, GALLOP) end; return ride.want and ride.full >= GALLOP and "gallop" or ride.want      -- once he gallops he does until the stick is let go or eased, whichever way it points: as Elden Ring's horse
end
local function asks(v, dt, h, m, a, f, free)             -- a button pressed: true if the horse goes along
    local p = ride.press; if not p then return end; p[2] = p[2] - dt; if p[2] <= 0.0 then ride.press = nil; return end
    if h.lands and h.kind == "loop" and h.calm > 0.0 then free = false end      -- just down and into the gallop: that blend first
    if ride.up and p[1] ~= "leap" then return end
    if h.act == "leap" and not h.landed and p[1] ~= "leap" then ride.press = nil; perform("stab", 8.0, f); if ride.air then ride.air.up = math.min(ride.air.up, 10.0 * ride.air.g) end; return true      -- in the leap V Attack is the lance down, whatever the stick says and however late (K: "super inconsistent": with the stick at the target it waited for the ground, to charge)
    elseif p[1] == "leap" then if (free or a and a.leaps and f >= a.leaps) and not (m.kind == "blow" and frame(m) < (BLOWS[m.blow].leaps or 0.0)) then ride.press = nil; if m.kind == "act" or m.blow == "draw" then sit(10.0) end; perform("leap", 10.0, a and a.gash and 22.0 or nil); return true end
    elseif p[1] == "charge" then
        if free then ride.press = nil; if h.gait and h.gait ~= "walk" and (h.kind == "loop" and (h.went or 99.0) > GO.fresh or h.kind == "start" and f > 50.0 or a and (a.joins or (a.slides or a.springs) and ride.runs)) then perform("rush", 12.0, 0.0, THROW) else perform("charge", 10.0) end; h.held = true; return true end
    elseif not a or not a[2] or free then
        local way = m.kind == "blow" and BLOWS[m.blow][m.part]; if way and frame(m) < way.free then return end
        if p[1] == "launch" then if not free then return end; ride.press = nil; launch(v); return true end
        local spot = h.kind == "stand" or h.kind == "stop" or h.gait == "walk" or a ~= nil and a.spot
        if m.kind == "blow" and m.blow == "back" and spot then if a and a.spot and f < a.free and not over then return end; ride.press = nil; GO.thrust(v); return true end
        ride.press = nil; blow(m.kind == "blow" and AFTER[m.blow] or "front", 1, m.kind == "sit" and 8.0 or 10.0)
    end
end
local function decide(v, dt)                             -- what he does next
    local h, m = ride.horse, ride.man; local want = wish(dt); local l = h.layers[1]; if not plays(l, h.now) then return end; local f = frame(h); local over = f >= h.now[3] - 1.0
    local rel = ride.way and wrap(ride.way - ride.a) or 0.0; local a = h.kind == "act" and ACTS[h.act] or nil; if not ride.way then want = nil end; if asks(v, dt, h, m, a, f, not a or f >= a.free or over) then return end
    local stays = m.kind == "blow" and frame(m) < (BLOWS[m.blow].stays or 0.0)
    if a then
        h.t = h.t + dt
        if h.gallops and h.landed == 1 and want ~= "gallop" then h.gallops = nil end
        if h.gallops and h.landed == 1 then if ride.age >= h.touched + 2 and ride.rate > 0.5 then going("gallop", ON[1], ON[2]); h.lands = true end      -- two frames on his time shows the hit stop
        elseif h.act == "charge" then if over then GO.flows(); perform("rush", 6.0, 14.0, true); h.held = ride.holds end
        elseif a.bursts then h.turns = want and not ride.up and math.abs(rel) > 2.2 and (h.turns or 0.0) + dt or 0.0; if h.turns >= 3.0 and f > 3.0 then GO.wheel(rel) elseif over then h.gait = "gallop"; ride.runs = true; GO.flows(); going("gallop", a.joins[1], a.joins[2]) elseif not want and not ride.up and f > 4.0 then h.gait = "gallop"; if (ride.pace or 0.0) > GO.skids then GO.halts() else h.gait = "canter"; halt(12.0) end end
        elseif h.act == "wheelL" or h.act == "wheelR" then
            if over then if want == "gallop" then GO.flows(); going("gallop", a.joins[1], a.joins[2]) elseif want then ride.runs = nil; going(want, 14.0) else GO.halts() end
            elseif not want and f >= 40.0 and f < 46.0 then ride.runs = nil; perform(h.act == "wheelL" and "settleL" or "settleR", 8.0) end
        elseif h.act == "haltL" or h.act == "haltR" then      -- taken up again he goes on from there: round, or off with a spring; once he stands he sets out anew
            if f >= GO.keeps then ride.runs = nil end
            if want and f >= 2.0 then if ride.runs and math.abs(rel) > 2.2 then GO.wheel(rel, math.max(0.0, math.min(f - 2.0, 12.0))) elseif ride.runs then GO.burst(12.0, GO.spring) else depart(want == "walk" and "walk" or "canter", rel, 14.0) end elseif over then stand(6.0) end
        elseif a.goes and want and want ~= "walk" and f >= a.free and not over and math.abs(rel) < 1.2 and not stays then      -- off right out of the landing (K: "he could ride off earlier even"): the start out of a stand creeps for its first 40 frames
            ride.pace = 0.05; if want == "gallop" then GO.burst(12.0, GO.spring) else going("canter", 12.0, a.goes) end
        elseif a.springs then      -- with the stick he rides on out of the spring, without one he skids to a stand; whatever is asked for cuts that short
            if f >= a.off then ride.runs = f < a.keeps or nil; h.gait = ride.runs and "gallop" or nil end
            if want and want ~= "walk" and f >= a.off and f < a.keeps then
                local first = f < a.on + 3.0; if first and not h.burst then h.burst = true; GO.blast(h) end      -- he sets off out of the stand: with all that belongs to it
                if f < a.on then elseif math.abs(rel) > 2.2 then GO.wheel(rel) elseif first then GO.flows(); going("gallop", 5.0, 0.0); ride.full = GALLOP else GO.burst(12.0, GO.spring) end
            elseif want and (f >= a.keeps or over) then depart(want == "walk" and "walk" or "canter", rel, 14.0) elseif over then stand(6.0) end
        elseif a.spot or a.goes then if want and (f >= a.free or over) and not stays then depart(want == "walk" and "walk" or "canter", rel, 14.0) elseif over then stand(10.0) end
        elseif h.act == "rush" then
            if h.raised and frame(m) >= h.raised[3] - 1.0 then h.raised = nil; play(m, a[2], 6.0, 0.0, true); weapon(a[2], 0.0, 6.0) end
            if not ride.holds then h.held = false end      -- until he lets go, a wall, or somebody is before the lance
            if ride.blocked or h.t >= 15.0 and not h.held or prey(ride.a, REACH, 0.5) then
                local b = h.raised and 8.0 or 5.0; if want and math.abs(rel) > 2.0 then perform("skid", 6.0) elseif ride.blocked then h.gait = "gallop"; halt(10.0); blow("thrust", 1, b)      -- a wall
                else going("gallop", 10.0); ride.want, ride.full = "canter", GALLOP; blow("thrust", 1, b) end
            end
        elseif want and f >= a.free and (h.act ~= "skid" or math.abs(rel) < 1.0 or f >= a.turned) then if m.kind == "act" then sit(16.0) end; going("canter", h.act == "leap" and 8.0 or 20.0, a.comes or 36.0)
        elseif over then if m.kind == "act" then sit(14.0) end; if h.act == "skid" then stand(14.0) else h.gait = "canter"; halt(14.0) end end
    elseif ride.up then ridesUp(v, dt, h, m, over)
    elseif h.kind == "stand" then if want and not stays then depart(want == "walk" and "walk" or "canter", rel) end
    elseif h.kind == "start" then
        if over then if not want then halt() elseif want == h.gait then going(want, 4.0, h.out) elseif want == "gallop" then GO.burst() else going(want, 16.0) end
        elseif not want then if f > 20.0 then halt(18.0) end elseif h.gait == "walk" and want ~= "walk" then depart("canter", rel, 12.0) end
    elseif h.kind == "loop" then h.went = h.went and h.went + dt; ride.slow = h.gait == "gallop" and 0.0 or (ride.slow or 0.0) + dt; if ride.slow >= GO.keeps then ride.runs = nil end; h.calm = math.max(0.0, (h.calm or 0.0) - dt); if h.calm <= 0.0 then h.lands = nil end
        if h.calm > 0.0 or m.kind == "blow" and frame(m) < (BLOWS[m.blow].holds or 0.0) then return end; h.turns = want and h.gait ~= "walk" and math.abs(rel) > 2.2 and (h.turns or 0.0) + dt or 0.0; if h.turns >= 3.0 then GO.wheel(rel) elseif not want then if h.gait == "gallop" then GO.halts() else halt() end elseif h.gait == "gallop" and want == "walk" then going("canter"); h.calm = 30.0 elseif h.gait == "canter" and not ride.runs and ride.full >= GALLOP - 14.0 then local p = f % 36.0; if p >= GO.stride[1] and p <= GO.stride[2] or ride.full >= GALLOP + 16.0 then GO.burst() end elseif want ~= h.gait then going(h.gait == "walk" and want == "gallop" and "canter" or want) end      -- out of the gallop not straight into the walk
    elseif h.kind == "stop" then
        if want and f > 6.0 then if f < 30.0 and math.abs(rel) < 1.2 then going(want == "gallop" and "canter" or want, 14.0) else depart(want == "walk" and "walk" or "canter", rel, 14.0) end elseif over then stand(6.0) end
    end
end
local function outward(dt)                               -- while he slashes, in and out again within a dozen ticks
    local m = ride.man; local on = m.kind == "blow" and (m.blow == "front" or m.blow == "back") and frame(m) < 45.0; ride.out = math.max(0.0, math.min(1.0, (ride.out or 0.0) + (on and 1.0 or -0.6) * dt / 12.0))
end
local function knight()                                  -- the parts of a blow, and back into the seat
    local m = ride.man; if m.kind ~= "blow" then return end; local l = m.layers[1]; if m.trail and plays(l, m.now) and frame(m) >= m.trail[1] then if ride.file then effect(m, 2, m.trail[2]) end; m.trail = nil end; if m.cuts and plays(l, m.now) and frame(m) >= m.cuts[1] then local a = ride.horse.kind == "act" and ACTS[ride.horse.act]; if ride.file and a and (a.gash or a.stones) then effect(ride.horse, 300, (a.gash or a.stones) + m.cuts[2]) end; m.cuts = nil end; if m.jolts and plays(l, m.now) and frame(m) >= m.jolts then m.jolts = nil; soft("jolt", GO.jolt) end; if not plays(l, m.now) or frame(m) < (BLOWS[m.blow][m.part].stop or m.now[3] - 1.0) then return end
    if BLOWS[m.blow][m.part + 1] then blow(m.blow, m.part + 1, 4.0) else sit() end
end
local function lane(v, way)                              -- after a press of V Attack past the one he is locked on to, or the nearest there, so that it comes to his right, in reach; a little off the stick at most, and only if that points about there
    if ride.struck > 45.0 then return way end; local to, far, at = prey(way, NEAR, WIDE, v); if not at or far < 1.0 then return way end; local x, z = at.x - ride.x, at.z - ride.z
    return way + clamp(wrap(math.atan(x + math.cos(to) * LANE, z - math.sin(to) * LANE) - way), 0.45)
end
local function turning(v, d, dt)                         -- how far he turns in this frame
    local h = ride.horse; local f = frame(h); local a = h.kind == "act" and ACTS[h.act]; local bent = 0.0; local off = ride.way and math.abs(wrap(ride.way - ride.a)) or 0.0; local most = h.gait and tune.turns * (1.0 + math.max(0.0, off - 0.6) * 0.6) / (GAITS[h.gait].tight * SIZE) or 0.0;      -- the further round, the tighter
    local by = 0.0
    if a then ride.curve = 0.0; if a.aims and f < a.aims[1] and not h.owed then local way = a.steers and (ride.up and a.bursts and beside(v) or ride.way) or not a.steers and aimed(v); if way then by = clamp(wrap(way + (h.off or 0.0) - ride.a), math.rad(a.aims[2]) * dt) end end end
    local owes = a and a.owes or h.kind == "start" and OWED
    if a and not owes then
    elseif h.kind == "stand" and ride.man.kind == "blow" and frame(ride.man) < 20.0 then local to = prey(ride.a, 5.0, 1.2, v); if to then by = clamp(wrap(to + 0.35 - ride.a), math.rad(3.0) * dt) end      -- on the spot: so that the sword meets it
    elseif owes and h.owed and f >= owes[1] then local was = h.paid or 0.0; local x = math.min(1.0, (f - owes[1]) / (owes[2] - owes[1])); h.paid = a and (a.spot or a.eased) and x * x * (3.0 - 2.0 * x) or x; by = h.owed * (h.paid - was); if x >= 1.0 then h.owed = nil end
    elseif a and a.spot then if h.off and not h.owed and f < a.blow - 2.0 then local way, far = aimed(v); if far then by = clamp(wrap(way + h.off - ride.a), math.rad(a.tracks) * dt) end end      -- it may have moved
    elseif (h.kind == "loop" or h.kind == "start") and (ride.way or ride.up) and not (ride.man.kind == "blow" and frame(ride.man) < (BLOWS[ride.man.blow].holds or 0.0)) then
        if h.kind == "loop" and h.went and h.went < GO.quick and ride.way and not ride.up then ride.curve = 0.0; return clamp(wrap(ride.way - ride.a) * 0.25 * dt, math.rad(6.0) * dt), 0.0 end      -- as he sets out
        if ride.up then most = most * 1.7 end; local k = clamp(wrap((ride.up and beside(v) or h.kind == "loop" and h.gait ~= "walk" and lane(v, ride.way) or ride.way) - ride.a) * 1.25, most); ride.curve = (ride.curve or 0.0) + (k - (ride.curve or 0.0)) * math.min(1.0, d / (1.5 * SIZE)); by = ride.curve * d; bent = ride.curve * GAITS[h.gait].tight * SIZE
    else ride.curve = 0.0 end
    if not h.owed then h.paid = nil end; return by, h.kind == "loop" and bent or 0.0
end
local function flight(v, dt, at)                         -- up and down by our own gravity, until there is ground under him; gives his way in this frame, or nothing if the motion carries him
    local h = ride.horse; local a = h.kind == "act" and ACTS[h.act]; if not a or not a.flies or h.landed then ride.air = nil; return end; local x = ride.air
    if not x then if frame(h) < FLIGHT[1] then return end; local t = 50.0 * math.sqrt(math.max(0.3, tune.high) / 2.5); x = { lasts = t, up = 4.0 * tune.high / t, g = 8.0 * tune.high / (t * t), y = at.y, from = at.y, goes = math.max(math.min(ride.pace or 0.0, FASTEST), SLOWEST) * tune.far }; ride.air = x end
    local g = x.g; if h.act == "stab" then                -- a dive: up no longer than ten ticks more (asks), down twice as fast as up, and onto the one he is locked on to, two metres short of it, where the lance is
        local top = x.y + math.max(x.up, 0.0) ^ 2 / (2.0 * g) - x.from; local down = math.min(x.up, 0.0); if x.up < 0.0 then g = 2.0 * g end
        local way, far = aimed(v); if far and math.abs(wrap(way - ride.a)) < 0.7 then local left = math.max(x.up, 0.0) / x.g + (down + math.sqrt(down * down + 4.0 * x.g * math.max(0.02, top))) / (2.0 * x.g); x.goes = math.max(0.0, math.min(DIVE, (far - 2.0) / math.max(1.0, left))) end; x.left = math.max(0.0, x.up) / x.g + (down + math.sqrt(down * down + 4.0 * x.g * math.max(0.02, top))) / (2.0 * x.g)
    end
    local y = x.y + x.up * dt - g * dt * dt / 2.0; if x.up > 0.0 and shared.hits(at.x, at.y + CHEST, at.z, at.x, y + 3.4, at.z) then x.up, y = 0.0, x.y end; x.up = x.up - g * dt
    if x.up < 0.0 and shared.hits(at.x, x.y + CHEST, at.z, at.x, y, at.z) then                     -- the ground: where
        local lo, hi = y, x.y + CHEST; for _ = 1, 8 do local m = (lo + hi) / 2.0; if shared.hits(at.x, x.y + CHEST, at.z, at.x, m, at.z) then lo = m else hi = m end end; y = lo; h.landed = true; ride.air = nil
    end
    x.y = y; return math.sin(ride.a) * x.goes * dt, math.cos(ride.a) * x.goes * dt, y
end
local QUIET = 40                                         -- their bank in our own list: the same motions without tracks, for the straight one below has the hooves and the dust already (build_knightfall_motions.py)
local function bend(w)                                   -- layer 2: the bent sister of the gait, as strong as the turn is sharp
    local h = ride.horse; local l, two = h.layers[1], h.layers[2]; h.w = h.w or 0.0; local to = 0.0
    if h.kind == "loop" then
        local side = w < 0.0 and "right" or "left"; if h.side ~= side and (h.side == nil or h.w < 0.05) then h.side, h.bent = side, ride.age; local g = GAITS[h.gait][side]; change(two, ride.file and { QUIET, g[2], g[3] } or g, h.w > 0.05 and 14.0 or 0.0, frame(h), true) end; if h.side == side then to = math.min(1.0, math.abs(w)) end
        local x, y, n = frame(h), two:call("get_Frame"), h.now[3]; if h.side and h.set ~= ride.age and h.bent ~= ride.age and plays(l, h.now) and math.abs((x - y + n / 2) % n - n / 2) > 0.6 then two:call("set_Frame", x) end
    end
    h.w = math.max(0.0, math.min(1.0, h.w + clamp(to - h.w, 0.05))); two:call("set_BlendRate", h.w)
end
local function speeds(v)                                 -- all of them at V's own time: it stands still in the pause menu and nearly in a hit stop
    local h, m = ride.horse, ride.man; local rate = ride.still and 0.0 or soft("rate", function() return v:call("get_cachedWorkRate"):call("get_Rate") end) or 1.0; ride.rate = rate; if not ride.still then ride.low = math.min(ride.low or 1.0, rate) end
    local f = frame(h); local a = h.kind == "act" and ACTS[h.act]
    if h.act == "leap" and h.landed == true and f >= FLIGHT[2] then h.landed, h.touched = 1, ride.age; soft("landing", function() v:call("get_cachedWorkRate"):call("setHitStop(System.Single, System.Single, System.Boolean)", 0.1, STOP, true) end) end      -- K: "a slight bit of hitstop" as the hooves come down; the game's own, on V: horse and knight go by his time
    if a and a.lands and not h.struck and h.set ~= ride.age and f >= a.lands then h.struck = true; if rate > 0.5 then soft("landing", function() v:call("get_cachedWorkRate"):call("setHitStop(System.Single, System.Single, System.Boolean)", 0.1, JOLT, true) end) end end      -- and as he comes down on his front hooves, a tiny one (K); not into that of a hit
    local s = (a and a.tied and tune.blows or tune.pace) * rate * (a and pace(a.speed, f) or h.kind == "start" and (h.gait == "canter" and f < OWED[2] and 1.6 or 1.2) or 1.0); if a and a.flies then s = ride.air and (f < FLIGHT[2] - 2.0 and (FLIGHT[2] - FLIGHT[1]) / ride.air.lasts * rate or 0.0) or h.landed and f < FLIGHT[2] and 2.5 * rate or s; if h.act == "stab" and ride.air and ride.air.left then s = math.max(0.3, (DOWNS - f) / math.max(1.0, ride.air.left)) * rate end end; h.layers[1]:call("set_Speed", s); h.layers[2]:call("set_Speed", s)
    local t = s; if m.kind == "blow" then t = tune.blows * rate * pace(BLOWS[m.blow][m.part].speed, frame(m)) elseif m.kind == "sit" then t = tune.pace * rate elseif h.raised and m.now == h.raised then t = tune.blows * rate end; m.layers[1]:call("set_Speed", t); if m.lance then m.lance.layers[1]:call("set_Speed", m.kind == "sit" and rate or t) end
end

-- V
local function flag(x, field, bits) local t = x:get_field(b(field)); if t then t:write_qword(0x10, t:read_qword(0x10) | bits) end end
local function status(v) flag(v, "playerStatusTmp", NOFALL | NOACT); flag(v, "tempStatus", ride.air and NOPRESS | FLY or NOPRESS) end
local function stick(pad)                                -- as a way in the world, from the camera
    local far, s = pad:get_field(b("axisMagnitudeL")), pad:get_field(b("axisRaw_L")); if not far or far < TILT or not s then return 0.0, nil end
    local z = sdk.get_primary_camera():call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); local n = math.sqrt(z.x * z.x + z.z * z.z); if n < 1e-3 then return 0.0, nil end
    local ax, az = -z.x / n, -z.z / n; return far, math.atan(ax * s.y - az * s.x, az * s.y + ax * s.x)      -- a camera looks along its -Z
end
local function listen(v, on, new, dt)
    ride.far, ride.way = stick(v:call("get_padInput")); ride.holds = on & CANE ~= 0
    if new & JUMP ~= 0 then ride.press = { "leap", BUFFER } end
    ride.struck = (ride.struck or 99.0) + dt; local to, near = aimed(v); if not near then to = ride.a end; local away = on & LOCK ~= 0 and ride.way and ride.far >= 0.5 and math.abs(wrap(ride.way - to)) > 2.1
    if new & CANE ~= 0 then ride.struck = 0.0            -- a direction only with lock-on (K): towards the target the lance, away from it the launcher
        local what = "slash"; if on & LOCK ~= 0 and ride.way and ride.far >= 0.5 then local rel = math.abs(wrap(ride.way - to)); what = rel < 0.79 and "charge" or rel > 2.1 and "launch" or "slash" end
        ride.press = { what, BUFFER }
    end
    ride.shun = away and (ride.shun or 0.0) + dt or 0.0; if away and ride.shun < SHUN then local k = ride.horse.kind; if k == "loop" or k == "start" then ride.way = ride.a else ride.far, ride.way = 0.0, nil end end
    -- let go of it springs back past its centre, for a moment as far as half way: that is no turn about (K's run of v0.95.0: five wheels nobody had asked for, each followed by "let go"). Less than that the other way counts for nothing, unless it stays
    local z, waits = ride.lean, false; if z and z.way and ride.way and ride.horse.kind ~= "stand" and ride.horse.kind ~= "stop" and ride.far < SNAP and math.abs(wrap(ride.way - z.way)) > 1.4 and (z.other or 0.0) < 2.0 * CENTRE then z.other, waits = (z.other or 0.0) + dt, true; ride.far, ride.way = 0.0, nil elseif z and ride.way then z.other = 0.0 end
    -- thrown to the other side it passes through its centre, and he braked for that (K's run of v0.88.0: not one wheel at a gallop): while he moves, the way and how far it was pushed hold for a moment
    local s, k = ride.lean or { far = 0.0, old = 0.0, rest = 99.0 }, ride.horse.kind; ride.lean = s
    if ride.way then if s.rest > 0.0 then s.old = 0.0 end; s.way, s.rest = ride.way, 0.0 elseif not waits then s.rest = s.rest + dt end; if ride.far >= s.far then s.far, s.old = ride.far, 0.0 elseif ride.way or s.rest >= CENTRE then s.old = s.old + dt; if s.old >= 1.5 * CENTRE then s.far, s.old = ride.far, 0.0 end end
    if k ~= "stand" and k ~= "stop" and s.rest < CENTRE and s.way then ride.way, ride.far = ride.way or s.way, math.max(ride.far, s.far) end
end
local function back(v, why)                              -- V again; asked: out of the saddle, else where he is. The empty state has no way out of its own, so he is taken out of it unless the game has already done so
    L("CHECK over (%s), V at %s", why, v and node(v) or "-"); local r = ride; ride = nil; said = ""; if r.on then shared.riding, shared.ridden = false, nil end; drop(r); if not v or not r.on then return end
    soft("back", function()
        v:call("set_drawSelf", true); if node(v) ~= AWAY then return end; local p = v:call("get_position")
        if why == "asked" and not shared.hits(p.x, p.y + CHEST, p.z, p.x, p.y + SADDLE + 1.8, p.z) then v:call("set_position", vec(p.x, p.y + SADDLE, p.z)) end; act(v, BACK_TO)
    end)
end
local function white()                                   -- V's hair, as when Nightmare is out (K): the black is what the horse is made of. The value with which the game turns it (TransParam), on this head's own mesh
    local n = 0; for _, x in ipairs({ ride.man.hair, ride.man.face }) do for i = 0, x.mesh:call("get_MaterialNum") - 1 do for k = 0, x.mesh:call("getMaterialVariableNum", i) - 1 do if tostring(x.mesh:call("getMaterialVariableName", i, k)) == "TransParam" then x.mesh:call("setMaterialFloat", i, k, 1.0); n = n + 1 end end end end; if n == 0 then error("no TransParam") end
end
local function begin(v)                                  -- all of it is there: V goes, they come
    local p, q = v:call("get_position"), v:call("get_rotation"); ride.on, ride.x, ride.y, ride.z, ride.a, ride.age = true, p.x, p.y, p.z, 2 * math.atan(q.y, q.w), 0.0
    ride.cam = { name = "Knightfall", free = tune.away, lift = tune.up }; shared.riding, shared.ridden = true, { k = ride.cam }; if node(v, 2):sub(1, 10) == "DTRecovery" then act(v, "None", 2) end; act(v, AWAY); v:call("set_drawSelf", false); status(v)
    local h = ride.horse; h.tr:call("set_Position", vec(ride.x, ride.y, ride.z)); h.tr:call("set_Rotation", quat(ride.a)); stand(0.0); sit(0.0); weapon(SIT, 0.0, 0.0); if ride.man.lance then ride.man.lance.now = REST; change(ride.man.lance.layers[1], REST, 0.0, 0.0, true) end
    if ride.file then h.go:call("set_DrawSelf", true) else h.mesh:call("set_DrawDefault", true) end; settle(h); for _, c in ipairs(ride.man.all) do if not ride.file then c.mesh:call("set_DrawDefault", true) end; settle(c) end; if not ride.file then soft("fire", burn) end; soft("white hair", white); soft("hits", hits, v); L("CHECK he rides, try %d", ride.tries)
end
local function asleep(on) if not ride.file and ride.horse and valid(ride.horse.go) then ride.horse.go:call("set_UpdateSelf", not on) end end      -- the game's pause switches the folders of its characters off, ours are in none. Off as they are: all below him go with him, his fire, too (a speed of 0 on the effects is written over by their manager, v0.88.1)
local function gone(v) if not v then return true end; local ok, go = pcall(v.call, v, "get_GameObject"); return not ok or not go or not valid(go) end
local function dead(v) return (v:call("get_cachedHitController"):call("get_hitPoint") or 1.0) <= 0.0 end
local function event(v) return (v:get_field(b("systemStatus")):read_qword(0x10) & 0x10) ~= 0 end      -- SystemStatus.Event
local function riding(v, on, new)
    local h = ride.horse; if not valid(h.go) then ride.horse = nil; back(v, "gone"); return end; ride.age = ride.age + 1; if not ride.armed then soft("hits", hits, v) end
    ride.dying = dead(v) and (ride.dying or 0) + 1 or 0; local why = ride.dying > 5 and "dead" or event(v) and "event" or ride.age > 5 and node(v) ~= AWAY and "state"; if why then back(v, why); return end      -- state: caught, or whatever else the game has done with him
    local paused = sdk.get_managed_singleton("app.GameManager"):call("get_isPause") == true; if paused ~= (ride.still or false) then soft("pause", asleep, paused) end; ride.still = paused; status(v); soft("still", still, v); if ride.still then ride.dt = nil; speeds(v); return end
    if night.new then night.new = false; back(v, "asked"); return end
    local dt = math.min((v:call("get_deltaSec") or 0.0) * 60.0, 4.0); ride.dt = dt; listen(v, on, new, dt); decide(v, dt); knight(); outward(dt); wind(v)
    -- where the engine has moved him with his motion, and what the ground and the walls have made of V, who was put there in the last frame
    local p, q, at = h.tr:call("get_Position"), h.tr:call("get_Rotation"), v:call("get_position"); local mx, mz = p.x - ride.x, p.z - ride.z; if mx * mx + mz * mz > 4.0 then mx, mz = 0.0, 0.0 end
    ride.a = 2 * math.atan(q.y, q.w); local fx, fz, fy = flight(v, dt, at); local ex, ez = mx, mz; if fx then mx, mz = fx, fz end; local d = math.sqrt(mx * mx + mz * mz); ride.blocked = false      -- ex: the engine's last step, with the motion
    local way = h.kind == "loop" and GAITS[h.gait].way or h.act == "rush" and GAITS.gallop.way; if way and not fx then way = way * SIZE * tune.pace; ride.go = (ride.go or ride.pace or way) + (way - (ride.go or ride.pace or way)) * math.min(1.0, (h.went and h.went < GO.quick and 0.2 or 0.12) * dt); d = ride.go * (ride.rate or 1.0) * dt; mx, mz = math.sin(ride.a) * d, math.cos(ride.a) * d      -- one speed
    else ride.go = nil end; if h.kind ~= "act" and dt > 0.0 then ride.pace = (ride.pace or 0.0) + (d / dt - (ride.pace or 0.0)) * 0.2 end; local own = fx or ride.go
    local act = h.kind == "act" and ACTS[h.act]; if act and act.closes then local x, z = closes(v, h, act, dt); mx, mz = mx + x, mz + z end
    if act and act.spot then local w, to = 0.0, ride.a; if h.act == "brake" then w, to = braked(v, h, dt), h.along elseif (h.spends or 0.0) > 0.005 then h.spends = h.spends * 0.88 ^ dt; w, to = h.spends * (ride.rate or 1.0) * dt, h.from end; mx, mz = mx + math.sin(to) * w, mz + math.cos(to) * w end; if act then d = math.sqrt(mx * mx + mz * mz) end      -- what was left of his speed
    if act and act.springs then local w = GO.springs(h, dt, mx, mz); mx, mz = mx + math.sin(ride.a) * w, mz + math.cos(ride.a) * w; d = math.sqrt(mx * mx + mz * mz) end
    if act and act.slides then local w = GO.coasts(h, act, dt); mx, mz = mx + math.sin(h.along) * w, mz + math.cos(h.along) * w; d = math.sqrt(mx * mx + mz * mz) end; if act and act.runs and dt > 0.0 then ride.pace = (ride.pace or 0.0) + (d / dt - (ride.pace or 0.0)) * 0.2 end
    -- Only one of us moves him. Where his way is ours the engine takes none out of the motion (0), else it adds its own after ours: recorded in v0.88.1, 4.9 m backwards for a frame each time the gallop was set back to its beginning, for two in a turn (the bent layer a frame later)
    if own then mx, mz = mx + ex, mz + ez; d = math.sqrt(mx * mx + mz * mz) end; local root = own and 0 or 2; if h.root ~= root then h.root = root; h.motion:call("set_RootMotion", root) end
    if d > 1e-4 and shared.hits(at.x, at.y + CHEST, at.z, at.x + mx / d * NOSE, at.y + CHEST, at.z + mz / d * NOSE) then mx, mz = 0.0, 0.0; ride.blocked = true end
    local x, z = at.x + mx, at.z + mz; local by, w = turning(v, d, dt); if by ~= 0.0 then local o = h.kind == "act" and ACTS[h.act].pivot or PIVOT; local px, pz = x - o * math.sin(ride.a), z - o * math.cos(ride.a); ride.a = ride.a + by; x, z = px + o * math.sin(ride.a), pz + o * math.cos(ride.a) end; bend(w)
    ride.x, ride.z = x, z; ride.y = fy or ride.y + (at.y - ride.y) * math.min(1.0, 0.4 * dt); v:call("set_position", vec(x, fy or at.y, z)); v:call("set_rotation", quat(ride.a)); h.tr:call("set_Position", vec(x, ride.y, z)); h.tr:call("set_Rotation", quat(ride.a)); speeds(v)
    local c = h.kind == "loop" and GAITS[h.gait].cycle; if c and frame(h) >= c + 1.0 and plays(h.layers[1], h.now) then h.layers[1]:call("set_Frame", frame(h) - c) end
    soft("swings", swings, v, ride.man, HITS); soft("swings", swings, v, h, RAM); soft("press", GO.press, v); soft("tramples", GO.tramples, v, dt)
end
local function loading(v)
    ride.f = ride.f + 1
    if tune.file and not broken and not ride.tried then
        if not mould then mould = sdk.create_instance("via.Prefab"):add_ref(); mould:call(".ctor"); mould:call("set_Path", PREFAB); mould:call("set_Standby", true) end
        if not ride.horse then if mould:call("get_Ready") then ride.age, ride.tries = 0, 1; if soft("prefab", function() cast(v); return true end) then return end elseif ride.f < SLOW then return end; broken, ride.tried = true, true; drop(ride); ride.horse, ride.man, ride.file, ride.f = nil, nil, nil, 1; L("CHECK the prefab can't be had: put together by hand")
        else ride.age = ride.age + 1; if whole() then begin(v); return elseif ride.age < 120 then return end; broken, ride.tried = true, true; drop(ride); ride.horse, ride.man, ride.file, ride.f = nil, nil, nil, 1; L("CHECK the prefab stays empty: put together by hand") end
    end
    if ride.f == 1 and not warm then for i in pairs(FILES) do soft(i, holder, i) end end; if ride.f < (warm and 1 or WAIT) then return end
    if not ride.horse then ride.tries = ride.tries + 1; ride.age = 0; make(); return end
    ride.age = ride.age + 1; if ride.age < AGAIN then return end; if whole() then warm = true; begin(v); return end
    if ride.tries >= TRIES then L("CHECK he doesn't load"); said = "he doesn't load, see the log"; drop(ride); ride = nil; return end; drop(ride); ride.horse, ride.man = nil, nil
end
local function call(v)                                   -- may he? on the ground, in his own hands, Nightmare not out (K: never both)
    if ride or shared.aboard(v) or dead(v) or event(v) or not v:call("isGround") then return end; local n = v:call("get_nightmare"); local c = n and n:call("get_cachedServantController"); if c and c:get_field(b("status")) == 1 then return end
    ride = { f = 0, tries = 0 }; said = "he comes"
end
-- Nightmare's button: PadInput.update asks checkButton(button of the pad, flag) once a frame for each. While he rides, or with the book held, the game doesn't get to see it (it is asked about button 0)
sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    if (sdk.to_int64(args[4]) & 0xFFFFFFFF) ~= NIGHT or sdk.to_int64(args[2]) ~= night.pad then return end
    soft("button", function()
        local pad = sdk.to_managed_object(args[2]); local on = (pad:get_field(b("padButton")) & sdk.to_int64(args[3]) & 0xFFFFFFFF) ~= 0; if on and not night.on then night.new = true end; night.on = on
        if ride or tune.call and (pad:get_field(b("buttonOnFlags")) or 0) & BOOK ~= 0 then args[3] = sdk.to_ptr(0) end
    end)
end, function(r) return r end)
re.on_pre_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or gone(v) then if ride then back(nil, "no V") end; old = 0; return end
    local fine, e = pcall(function()
        night.pad = v:call("get_padInput"):get_address(); local on = v:call("get_padInput"):get_field(b("buttonOnFlags")) or 0; local new = on & ~old; old = on
        if ride and ride.on then riding(v, on, new) elseif ride then loading(v) elseif tune.call and night.new and on & BOOK ~= 0 and sdk.get_managed_singleton("app.GameManager"):call("get_isPause") ~= true then call(v); if ride then flag(v, "playerStatusTmp", NOACT) end end; night.new = false
    end)
    if not fine then L("error: %s", tostring(e)); said = "error, see the log"; if ride then back(v, "error") end end
end)
local function head()                                    -- V's head on the knight's neck: his own shrinks away into the collar
    local x = ride.man; local j = x.tr:call("getJointByName", "Head"); if not j then return end; local p, q = j:call("get_Position"), j:call("get_Rotation"); j:call("set_LocalScale", vec(0.001, 0.001, 0.001))
    local y, z = -(NECK + DOWN), 0.0025 - BACK; local at = vec(p.x + 2 * (q.x * q.y - q.w * q.z) * y + 2 * (q.x * q.z + q.w * q.y) * z, p.y + (1 - 2 * (q.x * q.x + q.z * q.z)) * y + 2 * (q.y * q.z - q.w * q.x) * z, p.z + 2 * (q.y * q.z + q.w * q.x) * y + (1 - 2 * (q.x * q.x + q.y * q.y)) * z)
    for _, b in ipairs({ x.face, x.hair }) do b.tr:call("set_Position", at); b.tr:call("set_Rotation", q) end
end
local function mul(p, q) return { p[4] * q[1] + p[1] * q[4] + p[2] * q[3] - p[3] * q[2], p[4] * q[2] - p[1] * q[3] + p[2] * q[4] + p[3] * q[1], p[4] * q[3] + p[1] * q[2] - p[2] * q[1] + p[3] * q[4], p[4] * q[4] - p[1] * q[1] - p[2] * q[2] - p[3] * q[3] } end
local function same(q, l) return l ~= nil and 1.0 - math.abs(q.x * l.x + q.y * l.y + q.z * l.z + q.w * l.w) < 1e-6 end      -- the pose we wrote ourselves? In the joint's own terms: the gallery's component turns the chest after us, and seen from the world every pose was new (v0.89.0: swung out twice)
local function spin(j, x, z, w)                          -- a joint and all below it, about a level way in the world
    local q = j:call("get_Rotation"); local h = math.sin(w / 2.0); local n = mul({ x * h, 0.0, z * h, math.cos(w / 2.0) }, { q.x, q.y, q.z, q.w }); j:call("set_Rotation", Quaternion.new(n[4], n[1], n[2], n[3]))
end
-- THE RIDER'S GIVE. In the boss's fight he sits his idle through every gait, held upright (steadyWitch): a statue (K). His upper body hangs on a spring here, driven by what the saddle really does: it sinks when the horse comes up under him, rises when he falls away, a little behind him; forward with the speed, back when he is pulled along, forward when he brakes, into the turn. The head stays level. Only in the saddle: in a blow or a leap he has the boss's own motion
local SPRING, LOSS, FOLD, LEAN, BRACE, TURN = 0.18, 0.45, math.rad(90.0), math.rad(15.0), math.rad(70.0), 0.22      -- the spring, by tick; how far he folds for a metre, leans at a full gallop, and braces for a change of a metre a tick; how much of the slant he would need he takes
local SPINE = { { "Waist", 0.35 }, { "Stomach", 0.35 }, { "Chest", 0.30 }, { "Neck", -0.35 }, { "Head", -0.40 }, { "L_UpperArm", -0.35 }, { "R_UpperArm", -0.50 } }      -- who takes what share, from below; the head and the arms give most of it back
local function sway()
    local m, dt = ride.man, ride.dt; local g = ride.give; if not g then g = { u = 0.0, v = 0.0, pitch = 0.0, roll = 0.0, k = 0.0, joints = {} }; ride.give = g end
    if dt and dt > 0.0 and g.age ~= ride.age then
        g.age = ride.age; local y = ride.horse.tr:call("getJointByName", "Stomach"):call("get_Position").y; local vy = g.y and (y - g.y) / dt or 0.0
        g.v = g.v - clamp(g.vy and vy - g.vy or 0.0, 0.03); g.y, g.vy = y, vy; local n = math.ceil(dt); for _ = 1, n do g.v = g.v - (2.0 * LOSS * SPRING * g.v + SPRING * SPRING * g.u) * dt / n; g.u = clamp(g.u + g.v * dt / n, 0.17) end
        local s = g.x and math.min(0.4, math.sqrt((ride.x - g.x) ^ 2 + (ride.z - g.z) ^ 2) / dt) or 0.0; g.x, g.z = ride.x, ride.z; g.slow = (g.slow or s) + (s - (g.slow or s)) * math.min(1.0, dt / 20.0)
        local w = g.a and clamp(wrap(ride.a - g.a) / dt, 0.1) or 0.0; g.a = ride.a; local soon = math.min(1.0, 0.12 * dt)
        g.pitch = g.pitch + (LEAN * math.min(1.1, s / 0.225) ^ 1.5 + clamp(BRACE * (g.slow - s), 0.24) - g.pitch) * soon; g.roll = g.roll + (clamp(TURN * w * s / 0.00272, 0.2) - g.roll) * soon; g.k = math.max(0.0, math.min(1.0, g.k + (m.kind == "sit" and dt / 14.0 or -dt / 6.0)))
    end
    local k = g.k * tune.sway; if k < 0.01 then return end; local p, r = (g.pitch - FOLD * g.u) * k, -g.roll * k; local sn, cs = math.sin(ride.a), math.cos(ride.a)
    for _, x in ipairs(SPINE) do local j = m.tr:call("getJointByName", x[1]); if j and not (x[1] == "R_UpperArm" and (ride.out or 0.0) > 0.0) then
        local own = g.joints[x[1]]; local l = j:call("get_LocalRotation"); if own and same(l, own[2]) then l = own[1]; j:call("set_LocalRotation", l) end      -- nobody has written it anew (the game stands still): out of ours, not on top of it
        spin(j, cs, -sn, p * x[2]); spin(j, sn, cs, r * x[2]); g.joints[x[1]] = { l, j:call("get_LocalRotation") }
    end end
end
local function arm()                                     -- His slashes are made for a man at the flank of a horse twice as big: at ours the blade passes a metre beside him (ger_slash.py). So the sword arm is swung outward from the shoulder, about the way he rides: 30 degrees reach 2.5 m, at the height of a chest. Once for each pose: whoever has written it anew in between gets it again
    local w = ride.out or 0.0; if w < 0.005 then ride.swung = nil; return end; local j = ride.man.tr:call("getJointByName", "R_UpperArm"); if not j then return end; if same(j:call("get_LocalRotation"), ride.swung) then return end
    spin(j, math.sin(ride.a), math.cos(ride.a), -math.rad(OUT) * w); ride.swung = j:call("get_LocalRotation")
end
local function grip()                                    -- Most motions of the weapon have a place left over in its first joint, up to 27 m from the hand (the files; 40, 43 and the rest have it in the root, which doesn't count): in his hand it is at nought
    local c = ride.man.lance; local j = c and c.tr:call("getJointByName", "_000"); if j then j:call("set_LocalPosition", vec(0.0, 0.0, 0.0)); j:call("set_LocalRotation", Quaternion.new(1.0, 0.0, 0.0, 0.0)) end
end
-- THE REINS. The game's cloth whirled them round the line from bit to hand like a skipping rope (K, v0.85.0), why isn't known. Each is a hanging curve now, kept out of the neck (ger_rope.py has the same sums and the pictures)
local NODES, ALONG = { "00_const", "00", "01", "02", "03", "04", "05", "06", "07_end", "07_const" }, { 0.0, 0.0, 0.141, 0.282, 0.423, 0.564, 0.705, 0.847, 1.0, 1.0 }      -- the joints, and where on the rein
local SKIN = { { "Chest", "Neck1", 0.29 }, { "L_Shoulder", "L_UpperArm", 0.20 }, { "R_Shoulder", "R_UpperArm", 0.20 }, { "Neck1", "Neck2", 0.27 }, { "Neck2", "Neck3", 0.21 }, { "Neck3", "Neck4", 0.17 }, { "Neck4", "Neck5", 0.15 }, { "Neck5", "Head", 0.14 }, { "Head", "Jaw", 0.11 } }      -- how thick he is from joint to joint, metres (measured on his mesh: ger_clip.py)
local function at(x, name) local j = x.tr:call("getJointByName", name); local p = j and j:call("get_Position"); return p and { p.x, p.y, p.z } end
local function rope()
    local h, c = ride.horse, ride.man.reins; local skin = {}; for _, x in ipairs(SKIN) do local a, e = at(h, x[1]), at(h, x[2]); if a and e then skin[#skin + 1] = { a, e, x[3] } end end; local rx, rz = math.cos(ride.a), -math.sin(ride.a)      -- to his left
    for side, name in pairs({ [1] = "L", [-1] = "R" }) do
        local p, q = at(h, name .. "_Rein_00_const"), at(ride.man, name .. "_Rein_07_const"); if p and q then
            local d = math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2 + (q[3] - p[3]) ^ 2); local sag = math.sqrt(math.max(0.0, 0.375 * d * (tune.reins - d))); local line = {}
            for i, u in ipairs(ALONG) do
                local k = 4.0 * u * (1.0 - u); local x = { p[1] + (q[1] - p[1]) * u + rx * side * 0.1 * k, p[2] + (q[2] - p[2]) * u - sag * k, p[3] + (q[3] - p[3]) * u + rz * side * 0.1 * k }
                if k > 0.0 then for _ = 1, 2 do for _, c in ipairs(skin) do local a, e, r = c[1], c[2], c[3]
                    local ex, ey, ez = e[1] - a[1], e[2] - a[2], e[3] - a[3]; local t = math.max(0.0, math.min(1.0, ((x[1] - a[1]) * ex + (x[2] - a[2]) * ey + (x[3] - a[3]) * ez) / math.max(1e-6, ex * ex + ey * ey + ez * ez)))
                    local cx, cy, cz = a[1] + ex * t, a[2] + ey * t, a[3] + ez * t; local vx, vy, vz = x[1] - cx, x[2] - cy, x[3] - cz
                    if vx * vx + vy * vy + vz * vz < r * r then      -- out of him, and to the side this rein is on
                        local push = math.max(0.0, (u < 0.8 and 0.10 or 0.02) - (vx * rx + vz * rz) * side) * side; vx, vz = vx + rx * push, vz + rz * push; local l = r / math.max(1e-6, math.sqrt(vx * vx + vy * vy + vz * vz)); x = { cx + vx * l, cy + vy * l, cz + vz * l }
                    end
                end end end
                line[i] = x
            end
            for i, node in ipairs(NODES) do local j = c.tr:call("getJointByName", name .. "_Rein_" .. node); if j then
                local a, e = line[math.max(1, math.min(i, 8))], line[math.max(3, math.min(i + 1, 9))]; if i > 8 then a, e = line[8], line[9] end      -- its own axis points back along the rein
                local zx, zy, zz = a[1] - e[1], a[2] - e[2], a[3] - e[3]; local l = math.max(1e-6, math.sqrt(zx * zx + zy * zy + zz * zz)); zx, zy, zz = zx / l, zy / l, zz / l; local flat = math.max(1e-6, math.sqrt(zx * zx + zz * zz))
                local yaw, pitch = math.atan(zx, zz) / 2.0, -math.atan(zy, flat) / 2.0; local cy_, sy_, cp, sp = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch)
                j:call("set_Position", vec(line[i][1], line[i][2], line[i][3])); j:call("set_Rotation", Quaternion.new(cy_ * cp, cy_ * sp, sy_ * cp, -sy_ * sp))
            end end
        end
    end
end
local function pin()                                      -- The game's cloth on the reins. The gallery's component puts the near ends to the bit; the far ends are put to the hand as the boss does it (Em5501.doLateUpdate): without that they whirled (K, v0.85.0)
    for _, s in ipairs({ "L", "R" }) do local j, to = ride.man.reins.tr:call("getJointByName", s .. "_Rein_07_end"), ride.man.tr:call("getJointByName", s .. "_Rein_07_const"); if j and to then j:call("set_Position", to:call("get_Position")); j:call("set_Rotation", to:call("get_Rotation")) end end
end
local function hands(v)                                   -- V's unseen hands: the right one on the knight's weapon, the left one on the horse's neck
    local t = v:call("get_GameObject"):call("get_Transform"); for _, x in ipairs({ { "R_WeaponHand", ride.man.tr, "R_WeaponHand" }, { "L_WeaponHand", ride.horse.tr, "Neck1" } }) do local j, to = t:call("getJointByName", x[1]), x[2]:call("getJointByName", x[3]); if j and to then j:call("set_Position", to:call("get_Position")); j:call("set_Rotation", to:call("get_Rotation")) end end
end
local function late()
    local ok, v = pcall(getV); if not ok or gone(v) or not ride or not ride.on then return end; soft("arm", arm); soft("grip", grip); soft("hands", hands, v)
end
-- The flags are wiped within UpdateBehavior, and whether V takes off is asked after it, of the new ones alone (Player.checkTakeoffEnabled): so a second time (K's run of v0.86.0: every leap ended the ride)
re.on_pre_application_entry("UpdateMotion", function() if ride and ride.on then soft("flags", function() local v = getV(); if v then status(v); GO.weigh(v) end end) end end)
re.on_application_entry("UpdateMotion", function() if ride and ride.on then late() end end)
re.on_application_entry("LateUpdateBehavior", function()
    if not ride or not ride.on or not ride.man or not valid(ride.man.go) then return end
    if tune.sway > 0.0 then soft("sway", sway) end; late(); if ride.man.reins then soft("rope", ride.file and pin or rope) end; if ride.man.face and ride.man.hair then soft("head", head) end
end)
-- V can be hurt, but nobody throws him off (as on the captured demons); and like Nightmare's, his blows never kill
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    if not ride or not ride.on then return end
    soft("damage", function()
        local v = getV(); local mine = v:call("get_cachedHitController"):get_address(); local di = sdk.to_managed_object(args[3]); if sdk.to_int64(args[2]) == mine then di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0); return end
        local from = di:call("get_AttackHitController"); if not from or from:get_address() ~= mine then return end; local who = sdk.to_managed_object(args[2]); if who:call("isStateDying") then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end
        if told < 60 then told = told + 1; local c = who:get_field(b("cachedCharacter")); L("CHECK hit %s: knight %d at %.0f, horse %d at %.0f, damage %.0f", c and c:get_type_definition():get_full_name() or "?", ride.man.now[2], frame(ride.man), ride.horse.now[2], frame(ride.horse), di:get_field("Damage") or -1.0) end
    end)
end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("setDamageReaction"), function(args)
    if ride and ride.on and soft("reaction", function() local v = getV(); return sdk.to_int64(args[2]) == v:get_address() and not dead(v) end) == true then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return r end)
re.on_script_reset(function() if ride then local ok, v = pcall(getV); pcall(back, ok and v or nil, "reset") end end)
return function()
    if not imgui.tree_node("Knightfall (test)") then return end
    local c, x = imgui.checkbox("Call: hold the book's button, press Nightmare's (the same button ends it)", tune.call); if c then tune.call = x; save() end
    c, x = imgui.checkbox("Out of Capcom's own setup (prefab); off: put together by the script, as before", tune.file); if c then tune.file = x; broken = nil; save() end
    if imgui.button(ride and "End" or "Ride") then local v = getV(); if ride then back(v, "asked") elseif v then call(v) end end; imgui.same_line(); imgui.text(said)
    for _, s in ipairs({ { "sway", "Rider: how much he gives", 0.0, 2.0 }, { "pace", "Horse: pace", 0.8, 2.0 }, { "turns", "Horse: how tight he turns", 0.8, 3.0 }, { "blows", "Attacks: pace", 0.6, 1.8 }, { "high", "Leap: metres up", 0.5, 5.0 }, { "far", "Leap: length", 0.7, 2.0 }, { "reins", "Reins: length", 1.0, 2.2 }, { "away", "Camera: distance", 1.0, 3.0 }, { "up", "Camera: height", 0.0, 2.5 } }) do
        c, x = imgui.slider_float(s[2], tune[s[1]], s[3], s[4], "%.2f"); if c then tune[s[1]] = x; if ride and ride.cam then ride.cam.free, ride.cam.lift = tune.away, tune.up end; save() end
    end
    c, x = imgui.combo("Combo's end: how long he bows before the thrust", tune.bow, { "0.4 s", "0.5 s" }); if c then tune.bow = x; save() end
    imgui.tree_pop()
end
