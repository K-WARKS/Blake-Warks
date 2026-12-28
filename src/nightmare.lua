-- Nightmare's handling (K, 2026-12-22): he may be heavy, not deaf. What was measured and what is settled: docs/NIGHTMARE.md. No file of the game's is replaced.
--   Ridden: a press counts from the moment his attack lands until he can act, and the newest one is done (the game remembers a press for 5 to 30 frames only and throws away the rest);
--           a hit no longer slows his time to 0.3 for 25 frames.
--           Turning on the spot goes faster, and so do the steps that belong to it (they are at 0.9 m/s, his walk at 1.46), so that he doesn't creep out of it.
--           Without lock-on he strikes where the stick points, with it at his target (the game: always at whatever it takes for his target), and turns to either as quickly. A jump forward goes further, with lock-on no further than to the target.
--           The two punches out of a turn end where he aims. The game's go 60 to 170 degrees past it: the motion swings him round by 180, and the game turns him to his target on top of that.
--           B after the second punch: before 90 the third one, from 90 to 150 Combo B, one press (K). A flash at his eye says from when on, the game's own with its sound. The game has Combo B from 105 to 134 only, between two punches.
--           Nightmare Combo C (K, 2026-12-28): the same after the first punch, and after Rook Lift, a charge with his shoulder.
--           Rook Lift (K, 2026-12-27): lock-on + back + B, the uppercut of Combo A at once. The game has no command for back + B, it would begin the combo. So the press goes the game's way, with its windows and its memory, and the combo it begins is swapped for the uppercut.
--   Always: in a leap his body knocks over whom it touches (K), but for demons in Devil Trigger: a hit of our own, build/build_leap.py. The game's jump only hits where he lands.
--           Combo B's arms also hit what stands under them, and his fists hit on their way down in Desperado (K): two more hits of our own in that file.
--           As he arrives he takes orders as soon as he stands, one is remembered before that; the game waits until he has straightened up.
--   Unsummoned by hand (K): his blow still lands, or the beam ends, then he goes, without the recovery; the game makes him wait for that. With the DT used up he finishes as ever. His moves cost a fifth less DT, Domination keeps its three bars.
--   Always: he turns faster while he walks (the game's: 0.45 degrees a frame, 0.25 in the first steps), and walks faster, the whole motion, so that his feet don't slide.
--   A special arrival (through a wall, from the ceiling, as a meteorite ...) goes before a plain one wherever V stands in the area of one: the game lets most of them out only every second or third time.
local tune = state.nightmare or {}; state.nightmare = tune
tune.turn, tune.spot, tune.walk, tune.way, tune.throw = nil, nil, nil, nil, nil      -- settled (K)
local TURN, SPOT, WALK = 1.0, 1.6, 1.25                  -- degrees a frame while he walks (the game's: 0.45, 0.25 in the first steps); turning on the spot and walking, times the game's
if type(tune.jump) ~= "number" then tune.jump = 7.5 end      -- metres
if type(tune.charge) ~= "number" then tune.charge = 2 end    -- Combo C's sound (K picks)
local function b(k) return "<" .. k .. ">k__BackingField" end
local C, M, N, J = "ComboAttackReserve", "CommandAttackReserve", "NormalAttackReserve", "JumpReserve"
local HEARS = {                                          -- bank, motion: lands, may act (the game's own), and what may follow there
    [20] = { [0] = { 69, 126, C, M, J }, [1] = { 93, 160, C, M, J }, [2] = { 95, 165, C, M, J },             -- Combo A 1, and out of a turn
             [10] = { 56, 90, C, M, J }, [20] = { 89, 165, M, N, J }, [52] = { 55, 165, M, N, J },           -- Combo A 2 and 3, Combo B's end
             [120] = { 7, 192, M, N, J }, [1000] = { 55, 100, M, N, J }, [1010] = { 55, 100, M, N, J },      -- Desperado; Strongpoint, Critical Position: the bursts, 30 behind the beam
             [1050] = { 65, 105, C, M, N, J }, [2020] = { 0, 234, M, N, J } },                               -- Domination, once it is over
    [0] = { [1000] = { 40, 60, M, N, J }, [1100] = { 45, 60, M, N, J }, [1020] = { 0, 85, C, M, N, J }, [1120] = { 0, 85, C, M, N, J },      -- off the ground, landing
            [9060] = { 30, 80, M, N, J }, [9150] = { 40, 75, M, N, J } },                                    -- Illegal Move
    [10] = { [0] = { 129, 350, M, N, J }, [10] = { 314, 330, M, N, J }, [20] = { 74, 210, M, N, J }, [102] = { 0, 200, M, N, J }, [202] = { 0, 75, M, N, J }, [250] = { 0, 80, M, N, J } } }      -- arrivals: from mounting on; out of the ground, two walls, out of the air, portal, meteorite
local AIMS = { [10] = 1.5, [20] = 1.5, [1000] = 3.0, [1010] = 3.0, [1050] = 3.0 }      -- bank 20: degrees a frame after the stick, where the game's own turning (0.5; beams about 15 degrees in all) is not enough
local OWN = {                                            -- bank 20: how far the punches out of a turn have swung him round by themselves, every 10 frames (his left is positive)
    [1] = { 0, 0, 0, 0, 0, 33, 70, 107, 143, 177, 180 }, [2] = { 0, 0, -7, -30, -52, -75, -98, -121, -143, -166, -180 } }
local LIFT = {                                           -- Combo A 3 (20/20) by itself
    from = 22.0, blend = 20.0, strikes = 89, till = 85.0, turn = 1.45, most = 3.0,     -- begun as the fist goes back: strikes after 1.1 s, not 1.5, about as his first punch (K; from 40, 0.8 s, was too quick, and jerky: his fist had 5 m to go in 12 frames). Turns to the target until the fist comes up: 90 degrees at this speed, faster only for one further round (K's log: 126 to 145 off, struck 58 to 95 off), as fast as in his beams
    free = 104,                                          -- from here on he may do anything but walk (the game: 165)
    again = 165, normal = 1,                             -- anything but itself: that waits for the game's own recovery (K: no infinite). Its bit among what the game remembers: a B that begins a combo
    hit = 32, worth = { DamageValue = 250.0, GuardDmgValue = 250.0, BlownTransType = 1 },      -- damage and price of his first punch; size M: a Hell Caina goes 3.7 m up (the combo's third hit: 550, L, 8.3 m)
    price = 250.0,
    left = 26.0, leftBlend = 12.0,                       -- B after it: the left punch (Combo A 2) from this frame on, where his left is as the uppercut leaves it: strikes after 0.5 s, the demon is at its highest 0.7 s after the blow, back down at 1.2
    leftTill = 50.0,                                     -- it turns to the target until here (strikes at 56). The game's turning ends at 29 of this motion, so begun at 26 he had none
    ground = { 1, 11 } }                                 -- the effect left out (K): what bursts out of the ground ("launch, ground"); the fist's trail (1-10) is that of his first punch
local SPLIT = { from = 90.0, till = 150.0 }              -- the second punch (20/10): a B before is the third punch, from here on Combo B (K; the game: third punch to 104, Combo B 105 to 134, then the first punch anew)
local WINDUP, SWINGS = 90.0, 1.5                         -- Combo B's start (20/50, strikes at 95): turns until here, degrees a frame. The game has it aim at the target as well, and gives it no speed to do so
local CHARGE = {                                         -- Nightmare Combo C (K): B, pause, B after the first punch, for sale. His arrival through a wall (10/20), which begins about as the first punch ends; it runs in the state of the second punch
    bank = 10, id = 20, start = 2.0, blend = 14.0,       -- from 2: at 1 the wall breaks, for the ear
    after = { [0] = { 126, 186, 135 }, [1] = { 160, 220, 180 }, [2] = { 165, 225, 168 } },      -- the first punch, and out of a turn: B counts from here (the game's second punch), until, and the charge begins here at the earliest: by then his pose is within 1.0 to 1.5 m (at 126 still 1.45)
    lift = { 124, 184, 128 }, slow = 20.0,               -- after Rook Lift (K): a B before 124 is the left punch, as in Combo A, from there on the charge. It meets the enemy on his way down (thrown up at 89, 3.7 m at 129, on the ground at about 169; the charge hits from 146). His fist is still up, so a longer blend
    till = 18.0,                                         -- turns to the target until he is off (hits from 20 to 39)
    hit = 87, worth = { DamageValue = 250.0, GuardDmgValue = 350.0, StylishPoint = 350.0, BlownTransType = 1 },      -- damage of the second punch (K); thrown away from him, size M (the arrival: 600, L)
    hears = { 39, 80, M, N, J }, walks = 110,            -- the windows: he recovers in about the time he takes after his first punch. The arrival's own come at 210
    -- The motion has the crash of the wall and a roar that takes 77 frames to be heard, nothing that goes with a blow (K: no sound at all). So by the script: frame, sound. The whooshes of his punches begin 24 and 28 frames before those land and are loud from 8 and 11 on;
    -- his short cry (as in the uppercut) is loud after 17 to 21, the shout is that of his tackle out of a wall in the air. At 18 his left foot kicks off, at 48 his right one lands
    sounds = { { { 2, 0x8bee9ad9 }, { 2, 0xf798b079 } }, { { 2, 0x8bee9ad9 }, { 2, 0xf798b079 }, { 17, 0xd1db828d }, { 47, 0x923404cf } }, { { 2, 0x950d54bd }, { 2, 0xeaea774d }, { 17, 0xd1db828d } } },      -- ATK_WSH2_LH, V_ATK_L_SHORT; and GND_HIT_DEBRIADD, JUMP_LANDING; ATK_WSH1_RH, V_SHOUT_01, GND_HIT_DEBRIADD
    names = { "Punch", "Punch, heavier", "Shout" }, roar = 0x44704b9f,      -- SND_AUTO_EM5802_V_ROAR_L1, at 6
    solid = 25, hush = 80 }                              -- the arrival has his shapes for being hit and for pushing from here on only; and where his eye lights up in it, with sound: that would say "now"
local COMBO_B = 339                                      -- app.menu.Skill: without it the second punch is as the game has it
local EYE = { path = "VFX/EffectEditer/EFD_Enemy/UBW_Eye/efd_03_ubw_eye_own.efx", kind = "via.effect.EffectResource", like = 12, id = 91,      -- the flash that says "from here on": that of "his eye lights up" (element 12 of his effects) without the glow that stays: build/build_eye.py
    sound = 0xE2E66129, ahead = 8.0 }                    -- SND_AUTO_EM5802_NIGHTMERE_NIGHT_EYELIGHT, which the game always plays with it: swells for 0.2 s, so it begins 7 to 10 frames sooner
local ATTACK, BACK = 0x1000, 45.0                        -- PadInput: V's B; the stick's angle, as the game's own commands take it
local LOCKON, ALWAYS, TARGET = 0x10, 2, 1                -- PadInput; ServantCommonAction.HomingType: Always follows the stick aboard
local FILE, SHAPES, TACKLE = "Collision/CharacterCollider/Enemy/em5802_UBW_Leap.rcol", "via.physics.RequestSetColliderResource", 88      -- his body in a leap: along both legs from foot to chest, 1.3 m thick, and a ball at the chest
-- 300 points (K): small demons fall at 50, middle ones at 150, strong ones at 200, Proto Angelo at 250; Nobody (400) and bosses stand. Half the damage of his landing. Once in a leap.
-- Thrown short (K, of three): size S and 0.4 of the way (102, an entry of the game's table, made for Nero's Helm Breaker): a Hell Caina is down after 2 m and slides 4 more, in its own landing
local ARMS, SHOCK = 33, 71                               -- in the same file: Combo B's arms once more, 1.3 m over the ground, where nothing hit (the game's turn at 4.3 m); a ball around both fists in Desperado, which came down without a hit (K). Both have the name of the game's own hit, and by that the game knows whom it has hit: nobody gets both
local WORTH = { [TACKLE] = { DamageValue = 60.0, GuardDmgValue = 60.0, DmgReactionValue = 300.0, DamageTypeLean = 2, DamageTypeBlown = 4, BlownTransType = 0, CustomTransScaleParamID = 102, HitStopTime = 3.0, HitEffType = 7, HitSeType = 4, StylishPoint = 300.0, HitDisableTime = 120.0 },
    [SHOCK] = { DamageTypeBlown = 6, BlownTransType = 1, HitDisableTime = 30.0 } }      -- the shock's 350 damage, but down to the ground, as his fall itself does it (70)
local OURS = {                                           -- bank, motion: set, from, until
    [0] = { [1000] = { TACKLE, 47 }, [1010] = { TACKLE, 0 }, [1100] = { TACKLE, 47 } },      -- jump up, its fall, jump forward: off the ground from there on
    [20] = { [50] = { ARMS, 105 }, [51] = { ARMS, 0 }, [52] = { ARMS, 0, 25 },      -- from when the arms are out (they hit from 95, still low there) until they stop
        [120] = { SHOCK, 0, 3 } } }                      -- 6 to 3.5 m up. Lower down it is the shock's, from 7 on: who stands there is thrown away as ever
local OFF, LANDS, PACE, REST = 47, 109, 0.0609, 0.66     -- jump forward (0/1100): off the ground, down, metres a frame meanwhile, and what he has covered before
local LANDED = {                                         -- bank, motion: from here on the blow has landed (or the beam is over). In a motion of these banks that is missing here he doesn't leave: a wind-up, a fall, a beam
    [20] = { [0] = 90, [1] = 121, [2] = 125, [10] = 80, [20] = 98, [52] = 60, [120] = 12, [1000] = 52, [1010] = 52, [1050] = 67, [2020] = 5 }, [10] = { [20] = 44 },      -- 10: Combo C; an arrival is left alone
    [0] = { [1020] = 5, [1120] = 5, [9010] = 50, [9060] = 45, [9150] = 45 } }      -- landings; Illegal Move
-- How he goes (K, 2026-12-23): the game's melt is a model of its own, baked from the idle pose on (em5802_10: AnimationRate), so out of any other pose it jumps. So the recovery runs quicker, idle is blended in, and then he melts.
local QUICK, BLEND = 2.5, 20                             -- times; frames
local CLOSE = { [20] = { [0] = 150, [1] = 215, [2] = 180, [10] = 140, [20] = 205, [52] = 155, [120] = 160, [2020] = 60 }, [0] = { [1020] = 60, [1120] = 60, [9010] = 80, [9060] = 80, [9150] = 100 }, [10] = { [20] = 90 } }      -- near enough to idle to blend
local WALKS = { [0] = true, [10] = true, [20] = true }       -- bank 1
local SLOW = 0.3                                         -- ServantParameter.Damage.HitSlow.Rate
local PLAIN, JUMPS_IN = { [0] = true, [1] = true }, 5        -- AppearType: Portal and Ground; Jump
local TURNED, STEPS = 72, 1.5                            -- the turn on the spot is done by this frame; the steps after it, times his walk
local CHEAPER, ALL = 0.8, 3000.0                         -- the price of his moves; Domination's
local RETREAT, GOING = 5, 3                              -- OrderInfo.OrderType, ServantController.Status: setOrder sets both at once
local ACT = "setAction(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local FULL = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local VIEW, NEAR = 90.0, 8.0                             -- the camera turns to him as he arrives if he is this near to its view (degrees; the game's 45) and at least this far off (metres; 12.5 to 18)
local him, slowed = {}, nil
local file, body = nil, nil                              -- our hits; the last Nightmare's: { of, index, hit }
local failed, told = {}, 0
local function L(fmt, ...) log.info(string.format("[UBW nightmare] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end

local function hitSlow(rate) if him.c and slowed ~= rate then him.c:get_field("CharacteristicParameter"):get_field("Damage"):get_field("HitSlow"):set_field("Rate", rate); slowed = rate end end
local function pace()
    local l, want = him.layer, nil
    if him.bank == 1 then if WALKS[him.id] then want = WALK elseif him.id >= 8000 then want = him.f < TURNED and SPOT or WALK * STEPS end end
    if want then if math.abs(l:call("get_Speed") - want) > 0.001 then l:call("set_Speed", want) end; him.fast = want
    elseif him.fast then if math.abs(l:call("get_Speed") - him.fast) < 0.001 then l:call("set_Speed", 1.0) end; him.fast = nil end
end
local function nodeOf(n) local m = n:get_field(b("cachedMotionFSM2")); return m and tostring(m:call("getCurrentNodeName", 0)) or "" end
local function going(n, at, st)                          -- on his way out, frame by frame
    local g = him.go; g.f = g.f + 1
    if st ~= GOING or at:find("^Damage") or at:find("^Retreat") or at == "Empty" then him.go = nil; return end
    if not g.blend then
        local near = (CLOSE[g.bank] or {})[g.id] or 0
        if him.id ~= g.id or him.f >= near then him.layer:call("set_Speed", 1.0); him.layer:call("changeMotion", 0, 0, 0.0, BLEND + 0.0, 2, 1); g.blend = g.f
        elseif math.abs(him.layer:call("get_Speed") - QUICK) > 0.001 then him.layer:call("set_Speed", QUICK) end
    elseif g.f >= g.blend + BLEND then n:call(ACT, sdk.create_managed_string("Retreat"), 0, 0.0, 0.0, 1, 0, true, true, false, 0) end
end
local function leave(v)                                  -- V has taken him back: setOrder puts his status to 3 and leaves the action "Retreat" with him (its field Enable is never used), which waits for the end of the recovery
    local c, n = him.c, v:call("get_nightmare"); local o = c and c:get_field(b("order")); if not o then return end
    local st, todo = c:get_field(b("status")), o:get_field("Action"); todo = todo and tostring(todo) or ""
    if st ~= GOING then him.spent = nil; if him.go then going(n, nodeOf(n), st) end; return end
    if him.spent == nil then him.spent = v:call("get_devilTriggerGauge") < 10.0 end      -- by hand or with the DT used up: only now to be told apart, it fills again at once
    if him.go then going(n, nodeOf(n), st); return end
    if him.spent or todo == "" or o:get_field("Type") ~= RETREAT then return end
    local at = nodeOf(n); if at == "" or at == "Empty" or at:find("^Appear") or at:find("^Retreat") or at:find("^Damage") or at:find("^Provoke") then return end
    if him.bank == 0 and WALKS[him.id] then return end       -- idle: the game melts him at once, and well
    local from = him.bank == 1 and 0 or (LANDED[him.bank] or {})[him.id]; if not from or him.f < from then return end
    o:call("reset"); him.go = { f = 0, bank = him.bank, id = him.id }
end
local function off(yaw)                                  -- how far his nose is off a direction, in degrees; his left is positive
    local z = him.n:call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); return (math.deg(yaw - math.atan(z.x, z.z)) + 180.0) % 360.0 - 180.0
end
local function goal() return not (him.bank == 20 and (him.lift and him.id == 20 or him.follow and him.id == 10)) and him.aim or him.c:call("get_targetAngle") end      -- where he shall strike: the stick (not in Rook Lift and the punch after it: there it is still held back), else his target (with lock-on the game gives him V's; without any it says where he looks)
local function aim(v)                                    -- him.aim: the stick's direction, without lock-on; kept for the whole move, or he would swing back to his target when it is let go
    local key = him.bank * 10000 + him.id; him.lock = v:call("get_padInput"):get_field(b("buttonOnFlags")) & LOCKON ~= 0
    if him.lock then him.aim = nil
    elseif v:get_field(b("moveInputMagnitude")) > 0.3 then him.aim = v:get_field(b("inputAngle"))
    elseif key ~= him.key or him.bank ~= 20 and not (him.charge and him.charge.on) then him.aim = nil end
    him.key = key
end
local function round(to, till, least, most)              -- what to turn him in this frame (degrees) to be there in time
    if him.f >= till then return 0.0 end; local d = off(to); local step = math.min(math.max(math.abs(d) / math.max(till - him.f, 1.0), least), most) * him.df
    return math.max(-step, math.min(step, d))
end
local function swing(to)                                 -- a punch out of a turn: what to turn him in this frame (degrees) so that the motion's own swing ends at the goal; none after that
    local own = OWN[him.id]; local function at(f) local k = math.min(math.max(f, 0.0) / 10.0, 9.999); local i = math.floor(k); return own[i + 1] + (own[i + 2] - own[i + 1]) * (k - i) end
    local side = own[11] > 0 and 1 or -1; local rest, step = (own[11] - at(him.f)) * side, (at(him.f + him.df) - at(him.f)) * side; if rest < 1.0 then return nil end
    local left = off(to) * side; if left < -60.0 then left = left + 360.0 end      -- behind him: on round, not back
    return side * step * (math.min(math.max(left / rest, 0.0), 1.5) - 1.0)
end
local function leap(v)
    if him.bank ~= 0 or him.id ~= 1100 or not him.ride then him.leap = nil; return end
    local j = him.leap or { f = him.f }; him.leap = j; local p = him.n:call("get_position"); if not j.x then j.x, j.z, j.far = p.x, p.z, tune.jump end
    if him.f < OFF then return end
    if not j.k then
        local o = v:call("get_padInput"):get_field(b("buttonOnFlags")) & LOCKON ~= 0 and v:call("get_lockOnTarget"); local t = o and o:call("get_isValid") and o:call("get_position")
        if t then local d = math.sqrt((t.x - p.x) ^ 2 + (t.z - p.z) ^ 2); if math.abs(off(math.atan(t.x - p.x, t.z - p.z))) < 30.0 then j.far = math.min(j.far, REST + math.max(d - 1.0, 0.0)) end end
        j.k, j.f = math.max(j.far - REST, 0.3) / ((LANDS - OFF) * PACE) - 1.0, him.f
    end
    local step = math.min(math.max(him.f - j.f, 0.0), 4.0) * PACE * j.k; j.f = him.f
    local z = him.n:call("get_GameObject"):call("get_Transform"):call("get_AxisZ"); him.n:call("setFreeAddPos", Vector3f.new(z.x * step, 0.0, z.z * step))      -- goes the way of his own steps, so walls stop him
end
-- Rook Lift. him.back: the last B was pressed with lock-on and back; him.lift: the uppercut runs, or is about to
local function worth(l, id, what)                         -- a hit of the game's gets other numbers while a move of ours runs
    local hc = him.n:call("get_cachedHitController"); local u = him.n:call("get_cachedRequestSetCollider"):call("getRequestSetUserData(System.UInt32, System.UInt32)", hc:get_field("ColliderAssetIndex"), id); if not u then error("no hit " .. id) end
    l.hit, l.old = u:add_ref(), {}; for k, x in pairs(what) do local o = u:get_field(k); l.old[k] = type(o) == "number" and o or o:get_field("value__"); u:set_field(k, x) end
end
local function unworth(l) if l and l.old then for k, x in pairs(l.old) do pcall(l.hit.set_field, l.hit, k, x) end; l.old = nil end end
local function unlift() local l = him.lift; him.lift = nil; unworth(l) end
local function swap(state, from, blend) him.n:call(FULL, sdk.create_managed_string(state), 0, from, blend, 1, 0, true, true, false, 0); him.paid, him.awaits, him.node = 5, 5, state end      -- what it takes the place of has been paid for already; it may take a few frames until he is there
local function lift()
    unlift(); local l = { age = 0 }; him.lift = l; swap("Combo.A-03", LIFT.from, LIFT.blend); worth(l, LIFT.hit, LIFT.worth)
end
local function pressed(v)                                -- before the game acts on it, and after
    local pad = v:call("get_padInput"); local on = pad:get_field(b("buttonOnFlags")); local down = on & ATTACK ~= 0
    if down and not him.b then him.back = him.ride and on & LOCKON ~= 0 and pad:call("isBackInput", BACK) == true end; him.b = down
end
local STARTS = { "^Combo%.A%-01", "^Combo%.A%-02$", "^Combo%.A%-03$", "^Combo%.B%-01%.Start$" }      -- what a B can begin
local function combo(v)                                  -- once the game has begun what the press asked for
    pressed(v); local at = nodeOf(him.n)
    if him.awaits then if at ~= him.node and him.awaits > 1 then him.awaits = him.awaits - 1; return end; him.awaits = nil end
    local new = him.node ~= nil and at ~= him.node; him.node = at; if not new or not him.ride then return end
    local begun = false; for _, x in ipairs(STARTS) do if at:find(x) then begun = true end end; if not begun then return end
    local l = him.lift; local early = l and l.seen and (l.f or 0.0) < LIFT.again      -- back + B in its own recovery that the hook below didn't get: a B
    if him.back and not early then him.back = false; lift()
    elseif l and at:find(STARTS[1]) then unlift(); swap("Combo.A-02", LIFT.left, LIFT.leftBlend); him.follow = 90 end
end
local function open()                                    -- the game's own windows, which its commands and the thinking behind him read
    local l = him.lift; if l and l.seen and him.bank == 20 and him.id == 20 and him.f >= LIFT.free then local t = him.c:call("getServantTrack", 0); if t then for _, k in ipairs({ "NormalAttackStart", "CommandAttackStart", "JumpStart" }) do t:set_field(k, true) end end end
end
local function lifting()                                 -- each frame, before the game
    if him.paid then him.paid = him.paid > 1 and him.paid - 1 or nil end; if him.follow then him.follow = him.follow > 1 and him.follow - 1 or nil end
    local l = him.lift; if not l then return end; l.age = l.age + 1
    if him.bank == 20 and him.id == 20 then
        if him.f < LIFT.strikes then l.seen = true end; l.f = him.f; open()
        if l.waits and him.f >= LIFT.again then l.waits = nil; him.c:call("set_cancelReserveBit", him.c:get_field(b("cancelReserveBit")) | LIFT.normal) end      -- as if the game had remembered it
    elseif l.seen or l.age > 10 then unlift() end
end
local function sound(id, stop)
    local wc = him.n:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.wwise.WwiseContainer")); if not wc then error("no sound container") end
    if stop then wc:call("stopTriggered(System.UInt32, System.Single)", id, 0.1) else wc:call("trigger(System.UInt32)", id) end
end
local function ring(on) sound(EYE.sound, not on) end
local function chargeable() if him.bank ~= 20 then return end; if him.id == 20 then return him.lift and him.lift.seen and CHARGE.lift or nil end; return CHARGE.after[him.id] end      -- the first punch, or Rook Lift in its place
-- Combo C. him.charge: a B waits for it (waits), or it is on its way, or runs (on)
local function discharge() local c = him.charge; him.charge = nil; unworth(c)
    if c and c.on and told < 60 then told = told + 1; local p = him.n:call("get_position"); L("CHECK Combo C out of 20/%d frame %.0f: went %.1f m, %.0f degrees off at the hit; left at frame %.0f for %d/%d", c.from, c.f0, math.sqrt((p.x - c.x) ^ 2 + (p.z - c.z) ^ 2), c.off or 999, c.f, him.bank, him.id) end
end
local function recover()                                 -- its windows, which the motion doesn't have that early
    local c = him.charge; if not c or not c.on or him.f < CHARGE.hears[2] then return end; local t = him.c:call("getServantTrack", 0); if not t then return end
    for _, k in ipairs({ "NormalAttackStart", "CommandAttackStart", "JumpStart" }) do t:set_field(k, true) end; if him.f >= CHARGE.walks then t:set_field("AllStart", true) end
end
local function charging()                                -- each frame, before the game
    local c = him.charge; if not c then return end
    if c.waits then
        local m = chargeable(); if not m or not him.ride then him.charge = nil; return end; if him.f < m[3] then return end      -- something else came of it
        c.waits, c.age, c.from, c.f0, c.blend, c.heard = nil, 0, him.id, him.f, m == CHARGE.lift and CHARGE.slow or CHARGE.blend, {}; unlift(); him.back = false
        him.n:call(FULL, sdk.create_managed_string("Combo.A-02"), 0, 0.0, c.blend, 1, 0, true, true, false, 0); him.awaits, him.node = 5, "Combo.A-02"; return      -- the state takes its price
    end
    c.age = c.age + 1
    if him.bank == CHARGE.bank and him.id == CHARGE.id then
        if not c.on then c.on = true; local p = him.n:call("get_position"); c.x, c.z = p.x, p.z end; c.f = him.f; recover()
        if not c.off and him.f >= 20 then c.off = off(goal()) end      -- CHECK
        for i, x in ipairs(CHARGE.sounds[tune.charge] or {}) do if him.f >= x[1] and not c.heard[i] then c.heard[i] = true; guarded("sound", sound, x[2]) end end
        if him.f >= 6.0 and him.f < 12.0 then guarded("hush", sound, CHARGE.roar, true) elseif him.f >= CHARGE.hush and him.f < CHARGE.hush + 6 then guarded("hush", ring, false) end
    elseif c.on or c.age > 10 then discharge()
    elseif him.bank == 20 and him.id == 10 then him.layer:call("changeMotion", CHARGE.bank, CHARGE.id, CHARGE.start, c.blend, 2, 1); if not c.old then worth(c, CHARGE.hit, CHARGE.worth) end end
end
local function solid()                                   -- he can be hit, and pushes, from the start
    local c = him.charge; if not c or not c.on or him.f >= CHARGE.solid then return end
    local hc = him.n:call("get_cachedHitController"); hc:call("requestCollider", 5, nil); hc:call("requestCollider", 11, nil)
end
local function tackle()                                  -- hits of our own
    local m = OURS[him.bank]; m = m and m[him.id]; if not m or failed.tackle then return end
    local r = him.n:call("get_cachedRequestSetCollider"); local n = r:call("getRequestSetGroupsCount")
    if not body or body.of ~= r:get_address() or n <= body.index then      -- put beside his own as the motion begins; the engine has it by the time they are needed. Desperado comes out of a jump, so it is there already
        if not file then
            local x = sdk.create_resource(SHAPES, FILE); if not x then error("file not found: " .. FILE) end
            file = x:add_ref():create_holder(SHAPES .. "Holder"):add_ref()
        end
        body = { of = r:get_address(), index = n, g = sdk.create_instance("via.physics.RequestSetCollider.RequestSetGroup"):add_ref(), hits = {} }
        body.g:call("set_Resource", file); r:call("setRequestSetGroupsCount", n + 1); r:call("setRequestSetGroups", n, body.g); return
    end
    if him.f < m[2] or him.f >= (m[3] or 1e9) then return end
    local set = m[1]
    if not body.hits[set] then
        local u = r:call("getRequestSetUserData(System.UInt32, System.UInt32)", body.index, set); if not u then return end
        for k, x in pairs(WORTH[set] or {}) do u:set_field(k, x) end; body.hits[set] = u:add_ref()
    end
    local hc = him.n:call("get_cachedHitController"); local own = hc:get_field("ColliderAssetIndex"); hc:set_field("ColliderAssetIndex", body.index)
    local ok, x = pcall(hc.call, hc, "requestCollider", set, nil); hc:set_field("ColliderAssetIndex", own); if not ok then error(x) end
end
local eye                                                -- the flash's file
local function light()                                   -- put among his own effects, once
    local data = him.n:call("get_cachedEffect"):call("getStandardData", 1, -1); if not data then error("no effect data") end
    if data:call("getElementFromID", EYE.id) then return end
    if not eye then local r = sdk.create_resource(EYE.kind, EYE.path); if not r then error("file not found") end; eye = r:add_ref():create_holder(EYE.kind .. "Holder"):add_ref() end
    local src = data:call("getElementFromID", EYE.like); if not src then error("no effect " .. EYE.like) end
    local el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref(); el:call(".ctor"); src:call("CopyTo", el)
    el:set_field("ID", EYE.id); el:call("setResourcesCount", 1); el:call("setResources", 0, eye); data:get_field("Elements"):call("Add", el)
end
local function flash()
    if failed.light then return end
    if not him.n:call("get_cachedEffect"):call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 1, EYE.id, -1) then error("did not start") end
end
local function split()                                   -- after hear(), before the game looks at the press: what a B leads to after the first and the second punch
    local m = chargeable(); local from, till = m and m[1] or SPLIT.from, m and m[2] or SPLIT.till
    if him.bank ~= 20 or not m and him.id ~= 10 or him.f < from - EYE.ahead then him.cue = nil; return end; if him.f >= till then return end
    local q = him.cue; if not q then q = { from = from, till = till, charge = m ~= nil }; him.cue = q
        if q.charge then q.his = shared.skill ~= nil and shared.skill("comboC") == true else q.his = sdk.find_type_definition("app.UserCapabilityManager"):get_method("isCheckSkillMemory"):call(nil, 3, COMBO_B) == true end end
    if not q.his then return end
    local goes = (him.kept and him.was or him.c:get_field(b("cancelReserveBit"))) ~= 0      -- a press from before leads on: no flash
    if not q.heard then q.heard = true; if not goes then q.rings = true; guarded("ring", ring, true) end
    elseif goes and q.rings then q.rings = nil; guarded("ring", ring, false) end
    if him.f < from then return end
    if not q.lit then q.lit = true; if not goes then guarded("flash", flash) end end
    if q.charge then return end                          -- the hook of the button does it
    local t = him.c:call("getServantTrack", 0); if not t then return end      -- the game asks for Combo B before it asks for the third punch, so a press remembered from before is still that
    t:set_field("DelayAttackStart", true); t:set_field("NormalAttackStart", false); t:set_field("NormalAttackReserve", false)
end
local function hear()                                    -- what is remembered already is put aside, so that a new press shows
    local t, kinds = him.c:call("getServantTrack", 0), nil; if not t then return end
    if him.bank == 1 and him.id >= 8000 then if not t:get_field("AllStart") then kinds = { 0, 0, M } end          -- turning on the spot: punch and jump he takes at once, the rest once he may walk on
    else local m = HEARS[him.bank]; m = him.charge and him.charge.on and CHARGE.hears or m and m[him.id]; if m and him.f >= m[1] and him.f < (him.lift and him.id == 20 and him.bank == 20 and LIFT.free or m[2]) then kinds = m end end
    if him.bank == 10 and HEARS[10][him.id] and him.f >= HEARS[10][him.id][2] then t:set_field("AllStart", true) end      -- he stands: orders, and the stick
    if not kinds then return end
    for i = 3, #kinds do t:set_field(kinds[i], true) end
    him.was = him.c:get_field(b("cancelReserveBit")); if him.was ~= 0 then him.c:call("set_cancelReserveBit", 0) end; him.kept = true
end
re.on_pre_application_entry("UpdateBehavior", function()
    him.kept = nil; local ok, v = pcall(getV); if not ok or not v then him = {}; slowed = nil; return end
    guarded("him", function()
        local n = v:call("get_nightmare"); local c = n and n:call("get_cachedServantController"); if not c then him = {}; slowed = nil; return end
        local a = c:get_address(); if him.addr ~= a then him = { addr = a, new = true }; slowed = nil end; him.c, him.n = c, n; if him.new then him.new = nil; guarded("light", light) end
        local l = c:call("get_cachedMotion"); l = l and l:call("getLayer", 0); him.layer = l; if not l then return end
        local id, f = l:call("get_MotionID"), l:call("get_Frame"); him.df = id == him.id and math.min(math.max(f - (him.f or f), 0.0), 2.0) or 1.0      -- frames since the last look
        him.bank, him.id, him.f, him.ride = l:call("get_MotionBankID"), id, f, v:call("get_isRide") == true
        hitSlow(him.ride and 1.0 or SLOW); if not him.go then pace() end; combo(v); lifting(); charging(); if him.ride then hear(); split(); aim(v) else him.aim, him.lock = nil, nil end
    end)
end)
re.on_application_entry("UpdateMotion", function() if him.lift then guarded("open", open) end; if him.charge then guarded("recover", recover) end end)      -- the motion has just written its own
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if ok and v and him.c then guarded("lift", combo, v); guarded("leave", leave, v); guarded("leap", leap, v); guarded("tackle", tackle); guarded("solid", solid) end
    if not him.kept then return end; him.kept = nil
    guarded("remember", function()
        local now = him.c:get_field(b("cancelReserveBit"))
        if now == 0 and him.was ~= 0 then him.c:call("set_cancelReserveBit", him.was) end
    end)
end)
sdk.hook(sdk.find_type_definition("app.fsm2.servant.ServantDevilTriggerCostAction"):get_method("start"), function(args)      -- only he has them
    local st = thread.get_hook_storage(); st.a = nil
    guarded("price", function() local a = sdk.to_managed_object(args[2]); local own = a:get_field("Cost"); if own >= ALL then return end
        st.a, st.cost = a, own; a:set_field("Cost", him.paid and 0.0 or (him.back and (own == 450.0 or own == 550.0) and LIFT.price or own) * CHEAPER); him.paid = nil end)
end, function(r) local st = thread.get_hook_storage(); if st.a then st.a:set_field("Cost", st.cost); st.a = nil end; return r end)
-- turning: the game reads the speed right here, from the track of the motion (which has an end: 35 of the first punches, 29 of the second, 49 of the third; after it the speed is 0, so the swing out of a turn needs its own), and with "Always" the stick from V. Aboard his attacks get their goal and their speed here
sdk.hook(sdk.find_type_definition("app.fsm2.servant.ServantCommonAction"):get_method("updateHoming"), function(args)
    local st = thread.get_hook_storage(); st.t, st.a = nil, nil; local hits = him.ride and (him.bank == 20 or him.charge ~= nil and him.charge.on); if him.bank ~= 1 and not hits then return end
    guarded("turn", function()
        local a = sdk.to_managed_object(args[2]); local c = a:get_field(b("cachedServantController")); if not c or c:get_address() ~= him.addr then return end
        local t, speed, exact = c:call("getServantTrack", 0), TURN, false
        if hits then
            if a:get_field("TargetHoming") ~= TARGET then return end
            local to, step = goal(), nil
            if him.bank ~= 20 then if not him.aim and not him.lock then return end; step = round(to, CHARGE.till, SWINGS, LIFT.most)
            elseif him.lift and him.id == 20 then step = round(to, LIFT.till, LIFT.turn, LIFT.most)
            elseif him.follow and him.id == 10 then step = round(to, LIFT.leftTill, SWINGS, LIFT.most)
            elseif him.id == 50 and (him.aim or him.lock) then step = round(to, WINDUP, SWINGS, SWINGS)
            elseif OWN[him.id] then step = swing(to) elseif not him.aim and not him.lock then return end
            speed = AIMS[him.id] or 0.0; if step then to, speed, exact = to - math.rad(off(to) - step), 10.0, true end
            local v = c:get_field(b("owner")); st.a, st.v, st.angle, st.push = a, v, v:get_field(b("inputAngle")), v:get_field(b("moveInputMagnitude"))
            a:set_field("TargetHoming", ALWAYS); v:set_field(b("inputAngle"), to); v:set_field(b("moveInputMagnitude"), 1.0)      -- also when the stick has been let go
        end
        local own = t and t:get_field("RotationSpeed"); if own and (exact or own > 0.0 and own < speed) then st.t, st.own = t, own; t:set_field("RotationSpeed", speed) end
    end)
end, function(r)
    local st = thread.get_hook_storage(); if st.a then st.a:set_field("TargetHoming", TARGET); st.v:set_field(b("inputAngle"), st.angle); st.v:set_field(b("moveInputMagnitude"), st.push); st.a = nil end
    if st.t then st.t:set_field("RotationSpeed", st.own); st.t = nil end; return r
end)

-- the first punch turns round for a target more than 75 degrees off (20/1 left, 20/2 right): after what he will strike at, stick or target. Left to itself the game now and then took one of them with the target straight ahead, for whatever other target (K's log: 28 degrees off, struck 46 off).
-- These two are the only ones of these conditions he has
sdk.hook(sdk.find_type_definition("app.servant.ServantCheckStateBaseCondition"):get_method("evaluate"), function(args)
    local st = thread.get_hook_storage(); st.c = nil; if him.ride then st.c = sdk.to_managed_object(args[2]) end
end, function(r)
    local st = thread.get_hook_storage(); local c = st.c; st.c = nil; if not c then return r end
    local out; guarded("side", function()
        local who = c:get_field(b("cachedEnemy")); if not who or who:get_address() ~= him.n:get_address() then return end
        local pad = c:get_field(b("cachedEnemy")) and getV():call("get_padInput"); local locked = pad:get_field(b("buttonOnFlags")) & LOCKON ~= 0      -- also when it was pressed together with B
        local d = off(locked and him.c:call("get_targetAngle") or goal()); local x = c:get_field("Angle"):get_field("param").x; out = x > 0.0 and d >= 75.0 or x < 0.0 and d <= -75.0
    end)
    if type(out) == "boolean" then return sdk.to_ptr(out and 1 or 0) end; return r
end)

sdk.hook(sdk.find_type_definition("via.effect.script.ObjectEffectManager"):get_method("requestEffectFromFsmOrSequence"), function(args)      -- also what a motion's track asks for; the game copes with one that doesn't start
    local st = thread.get_hook_storage(); st.none = false; local c = him.charge and him.charge.on and him.bank == CHARGE.bank; if not c and (not him.lift or him.bank ~= 20 or him.id ~= 20) then return end
    if sdk.to_int64(args[3]) & 0xFFFFFFFF ~= 1 or sdk.to_int64(args[4]) & 0xFFFFFFFF ~= (c and EYE.like or LIFT.ground[2]) then return end
    st.none = guarded("ground", function() return him.n:call("get_cachedEffect"):get_address() == sdk.to_int64(args[2]) end) == true; if st.none then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) local st = thread.get_hook_storage(); if st.none then st.none = false; return sdk.to_ptr(0) end; return r end)
-- Back + B while Rook Lift recovers from itself: the game doesn't see the press (it would begin a combo at once); it is done once he has recovered, unless something else is pressed after it
sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    local st = thread.get_hook_storage(); st.night = nil; if him.bank ~= 20 or sdk.to_int64(args[4]) & 0xFFFFFFFF ~= ATTACK then return end
    local l, q = him.lift, him.cue; local lifts = l and him.id == 20; local charge = q and q.charge and q.his and him.ride and chargeable() and him.f >= q.from and him.f < q.till; if not lifts and not charge then return end
    guarded("wait", function()
        local pi, bit = sdk.to_managed_object(args[2]), sdk.to_int64(args[3]) & 0xFFFFFFFF; local dn = pi:get_field(b("padButtonDown")); if bit == 0 or dn & bit == 0 then return end
        local v = getV(); if not v or v:call("get_padInput"):get_address() ~= pi:get_address() then return end
        local on = pi:get_field(b("buttonOnFlags")) & LOCKON ~= 0; if lifts then l.waits = nil end
        if lifts and on and him.f < LIFT.again and pi:call("isBackInput", BACK) == true then      -- Rook Lift into itself
            if him.charge and him.charge.waits then him.charge = nil end
            if him.f >= LIFT.strikes then l.waits, him.back = true, true; him.was = 0; him.c:call("set_cancelReserveBit", 0) end
        elseif not charge then return
        elseif on and v:get_field(b("moveInputMagnitude")) > 0.3 then if him.charge and him.charge.waits then him.charge = nil end; return      -- Rook Lift and the beams
        elseif not him.charge or him.charge.waits then him.charge = { waits = true }; him.was = 0; him.c:call("set_cancelReserveBit", 0) end
        st.night, st.dn = pi, dn; pi:set_field(b("padButtonDown"), dn & ~bit)
    end)
end, function(r) local st = thread.get_hook_storage(); if st.night then st.night:set_field(b("padButtonDown"), st.dn); st.night = nil end; return r end)
-- the leap: demons in Devil Trigger stay on their feet (K). The game takes 0.3 of a hit's points for them, and that would still fell the small ones
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("calcDamageReaction"), function(args)
    if not him.n then return end
    guarded("devil", function()
        local info = sdk.to_managed_object(args[3]); local u = info:call("get_AttackUserData"); if not u then return end; local a = u:get_address()
        local who = sdk.to_managed_object(args[2]):get_field(b("cachedCharacter")); if not who then return end
        if told < 60 and him.charge and him.charge.on then guarded("told", function()      -- CHECK: whom Combo C hits
            local p, q = who:call("get_position"), him.n:call("get_position"); told = told + 1
            L("CHECK Combo C hits %s at frame %.0f: %.0f damage, %.1f m from him", who:get_type_definition():get_name(), him.f, u:get_field("DamageValue"), math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2))
        end) end
        local leapt = body and body.hits[TACKLE]; if not leapt or a ~= leapt:get_address() then return end
        if who:get_field(b("systemStatus")):read_qword(0x10) & 0x400 ~= 0 then info:set_field("DamageRateReaction", 0.0) end      -- SystemStatus.DevilTrigger
    end)
end, function(r) return r end)

-- Special arrivals. The table gives each kind its priority (kinds of the same one are drawn), its timer and how many summonings it sits out after use; a place can have its own
local function each(list, f) for i = 0, list:call("get_Count") - 1 do local x = list:call("get_Item", i); if x then f(x) end end end
sdk.hook(sdk.find_type_definition("app.NightmareSpecialAppearManager"):get_method("getAppearInfo"), function(args)
    guarded("arrivals", function()
        local m = sdk.to_managed_object(args[2])
        each(m:get_field("appearCalcDataList"), function(x) if not PLAIN[x:get_field("Type")] then x:set_field("IntervalTimer", 0.0); x:set_field("IntervalCount", 0) end end)
    end)
end, function(r) return r end)
local tabled = nil
re.on_application_entry("UpdateBehavior", function()     -- the priorities are read when a level brings its places
    guarded("table", function()
        local m = sdk.get_managed_singleton("app.NightmareSpecialAppearManager"); local u = m and m:get_field("appearUserData"); if not u or u:get_address() == tabled then return end
        each(u:get_field("RoutineData"), function(x) if x:get_field("ActionType") == JUMPS_IN and x:get_field("Priority") == 3 then x:set_field("Priority", 4) end end); tabled = u:get_address()
    end)
end)
-- the camera at his arrival: its rule stands in a list of the camera's, read right after this
local seen = nil
sdk.hook(sdk.find_type_definition("app.PlayerCameraController"):get_method("RequestNightmareAppearCamera"), function(args)
    guarded("camera", function()
        local l = sdk.to_managed_object(args[2]):get_field("_NightmareAppearParameterList"); if not l or l:get_address() == seen then return end
        each(l:get_field("CameraParameterList"), function(x) for _, k in ipairs({ "GroundParameter", "AirParameter" }) do local p = x:get_field(k); if p then p:set_field("PermissionAngle", VIEW); p:set_field("PermissionDistanceMin", NEAR) end end end); seen = l:get_address()
    end)
end, function(r) return r end)
re.on_script_reset(function() pcall(hitSlow, SLOW); pcall(unlift); pcall(discharge); if him.go then pcall(function() him.layer:call("set_Speed", 1.0) end) end; if him.fast then pcall(function() him.layer:call("set_Speed", 1.0) end) end end)

return function()
    if not imgui.tree_node("Nightmare") then return end
    local c, x = imgui.slider_float("Jump (metres, the game's: 4.4)", tune.jump, 4.4, 10.0, "%.1f"); if c then tune.jump = x; save() end
    c, x = imgui.combo("Sound of Combo C", tune.charge, CHARGE.names); if c then tune.charge = x; save() end
    imgui.tree_pop()
end
