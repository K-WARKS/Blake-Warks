-- V rides the Behemoth (K, 2026-12-22): the game's finish on a weakened Behemoth lets him stand on it for five seconds while it thrashes about where it is. Here he steers it, by its own movements, and has its own attacks for his cane's button.
-- The state stays the game's (Checkmate.FinishDedicated.Em0400.Normal.Loop: V holds on, and the Behemoth plays what he gives it, bank 4000). Only what it plays is ours: its own lists are at hand all the time (K's log: hasMotion for all of them), and their hits come in
-- pairs, one for the player and one that Capcom named "for enemies", so they hurt other demons as they are. It ends as the game's: Finish, by the button for jumping or when the time is up.
-- V stands on its upper jaw. The game puts his root to the Behemoth's root, which fits the ride's own motions alone; in them his feet don't move at all as seen from the joint JoeU. So here he is put to that joint, with his place on it read out of those two motions (SEAT).
local tune = state.ride or {}; state.ride = tune
if tune.enabled == nil then tune.enabled = true end
local LOOP = "Checkmate.FinishDedicated.Em0400.Normal.Loop"
local BANK, HIS, ITS, SWINGS = 4000, 1010, 10, { [20] = true, [30] = true }      -- of the ride: V's loop, the Behemoth's, its swings by the stick, which ours take the place of
local CANE, LOCK, BOOK, JUMPS = 0x1000, 0x10, 0x2000, 2                -- PadInput: V's cane, lock-on, the book; GameAction of the button for jumping
local FREE, BAR, HOLD, RAMPAGE = 300.0, 1000.0, 180.0, 1000.0    -- frames that cost nothing (the game's own time); a bar of DT, and the frames it lasts after that; what the rampage costs
local QUIET = 10.0                                       -- frames after the pause menu in which a button may still be down from there
local BUFFER, TILT, FULL = 24.0, 0.25, 0.85              -- frames a press is remembered; the stick: from where it counts, and from where it is all the way
local SIDE, BEHIND, SHARP = 45.0, 135.0, 60.0            -- degrees off its nose: a side, behind; from where it takes the turn in its rush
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
    tongues   = { 20, 10, turns = 1.0, till = 113.0, free = 130.0, again = 196.0, next = "idle", hits = true },
    sweepR    = { 20, 20, free = 115.0, again = 140.0, next = "idle", hits = true },
    sweepL    = { 20, 21, free = 115.0, again = 140.0, next = "idle", hits = true },
    back      = { 20, 30, free = 150.0, again = 212.0, next = "idle", hits = true },
    pounce    = { 20, 40, turns = 1.0, till = 67.0, free = 999.0, next = "fall", hits = true, flies = true },
    fall      = { 20, 41, free = 999.0, loops = true, hits = true, flies = true },
    landing   = { 20, 42, free = 80.0, next = "idle", hits = true },
    rampage   = { 20, 50, free = 480.0, next = "idle", hits = true },
}
-- its way in the pounce (20/40), every 4 frames from 66: up, ahead. It is moved along it, and on down with the same slope, until there is ground
local FLIGHT, FLIES = { { 0.0, 0.29 }, { 0.87, 0.85 }, { 2.61, 2.2 }, { 3.91, 3.53 }, { 4.94, 4.83 }, { 5.66, 6.09 }, { 6.0, 7.35 }, { 5.94, 8.56 }, { 5.49, 9.65 }, { 4.81, 10.62 }, { 3.88, 11.46 }, { 2.68, 12.16 }, { 1.47, 12.81 }, { 0.3, 13.43 } }, 66.0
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
-- What its attacks on demons are worth. The game's own numbers (150 for a lash or a blow, 300 the pounce) are made for demons that hit each other by chance: by K's log 43 damage a second, less than V's cane. DamageValue of its sets "for enemies" while V rides; the rush (41, 500)
-- and the rampage (48, 350) stay. A demon it has hit is safe from the next hit of the same name for HitDisableTime (HitController.isExistHitHistory looks at the name first, then at SameAttackID): 60 frames for the lashes, and the second comes 33 after the first, so it never counted. Hence REST.
-- Its shapes for demons are thinner than what one sees (K): in a side attack only one of the two tongues hits, and not for its whole way; the legs push everybody out of the way of the backwards charge; the pounce has no shock. A copy of its collider file has them as they look (build/build_ride.py: 42 both
-- tongues, 46 the body, 48 both for the rampage, whose own hits stop four times while the tongues sweep on, 49 the ground that breaks), as one more group beside its own, as for Mirage Edge; ours have the names of the game's, so whom one of the two hits is safe from the other
local LASHES, BACK, POUNCE, RAGE, SHOCK, BOTH = { 43, 44 }, 46, 47, 48, 49, 42
local WORTH, REST = { tongues = 250.0, sweep = 300.0, back = 450.0, pounce = 500.0, shock = 300.0 }, { tongues = 20.0, sweep = 45.0, back = 45.0 }
local FILE, SHAPES = "Collision/CharacterCollider/Enemy/em0400_UBW_Ride.rcol", "via.physics.RequestSetColliderResource"
local STRIKES = { tongues = { { 56, 70, BOTH }, { 90, 106, BOTH } }, sweepR = { { 72, 98, BOTH } }, sweepL = { { 72, 98, BOTH } }, back = { { 92, 116, BACK } }, rampage = { { 57, 420, RAGE } }, landing = { { 0, 3, SHOCK } } }      -- from, until, which of ours
local changed, file, group = {}, nil, nil                -- group: the last beast's: { of, index }
local function write(u, k, x) changed[#changed + 1] = { u, k, num(u:get_field(k)) }; u:set_field(k, x) end
local function weaken() for i = #changed, 1, -1 do local c = changed[i]; pcall(c[1].set_field, c[1], c[2], c[3]) end; changed = {} end
local function lash(u) write(u, "DamageValue", WORTH.tongues); write(u, "HitDisableTime", REST.tongues); ride.lashes[#ride.lashes + 1] = u end
local function rear(u) write(u, "DamageValue", WORTH.back); write(u, "HitDisableTime", REST.back) end
local function strengthen(e)
    weaken(); ride.lashes = {}; local r = e:call("get_cachedRequestSetCollider")
    local function of(id) local u = r:call("getRequestSetUserData(System.UInt32)", id); if not u then error("no hit " .. id) end; return u:add_ref() end
    for _, id in ipairs(LASHES) do lash(of(id)) end; rear(of(BACK)); write(of(POUNCE), "DamageValue", WORTH.pounce)
    if not file then
        local x = sdk.create_resource(SHAPES, FILE); if not x then error("file not found: " .. FILE) end
        file = x:add_ref():create_holder(SHAPES .. "Holder"):add_ref()
    end
    local n = r:call("getRequestSetGroupsCount")
    if not group or group.of ~= r:get_address() or n <= group.index then
        group = { of = r:get_address(), index = n }; local g = sdk.create_instance("via.physics.RequestSetCollider.RequestSetGroup"):add_ref(); group.g = g
        g:call("set_Resource", file); r:call("setRequestSetGroupsCount", n + 1); r:call("setRequestSetGroups", n, g)
    end
end
local function ours()                                    -- the group's index, once the engine has it
    if ride.ours or not group or not ride.lashes then return ride.ours end
    local r = ride.e:call("get_cachedRequestSetCollider"); local function of(id) return r:call("getRequestSetUserData(System.UInt32, System.UInt32)", group.index, id) end
    local both, body, rage, shock = of(BOTH), of(BACK), of(RAGE), of(SHOCK); if not both or not body or not rage or not shock then return nil end
    lash(both:add_ref()); rear(body:add_ref()); write(shock:add_ref(), "DamageValue", WORTH.shock); write(shock, "DmgReactionValue", 200.0); ride.ours, ride.mine = group.index, { [both:get_address()] = true, [body:get_address()] = true, [rage:get_address()] = true, [shock:get_address()] = true }; return ride.ours
end
local function strike(id)
    local i = ours(); if not i then error("its colliders are not ready") end
    local hc = ride.e:call("get_cachedHitController"); local own = hc:get_field("ColliderAssetIndex"); hc:set_field("ColliderAssetIndex", i)
    local ok, x = pcall(hc.call, hc, "requestCollider", id, nil); hc:set_field("ColliderAssetIndex", own); if not ok then error(x) end
end

local function begin(v)
    failed = {}
    local e = v:call("get_catchTarget"); if e and e:get_type_definition():get_full_name() ~= "app.Em0400" then e = nil end
    if not e then error("no Behemoth in his hands") end
    ride = { e = e:add_ref(), act = "idle", f = 0.0, t = 0.0, press = nil, turns = {}, hc = e:call("get_cachedHitController"):get_address(), jaw = e:call("get_GameObject"):call("get_Transform"):call("getJointByName", "JoeU"),
             root = v:call("get_GameObject"):call("get_Transform"):call("getJointByName", "root"), his = 0.0, old = 0, w = 0.0, quiet = 0.0, deaf = 0 }
    if not ride.jaw or not ride.root then error("no jaw or no root") end
    if num(e:get_field("Armor")) == 0 then e:call("setAllBreakCore"); e:call("setAllBreakPartsControlOnly") end      -- V frees it (K); as its own state does it (Em0400ArmorDestruction)
    shared.riding, shared.ridden = true, ride; guarded("strengthen", strengthen, e)
end
-- Its hits for the player would throw him off (K's run of v0.28.1: each of its attacks did, in the very frame of its first hit). The game has a list for that, each HitController its own: whom it leaves alone. TypeEnum: 1 as the one who hits, 2 as the one who is hit,
-- 4 pushing apart. There is one entry for each other, and a new one takes the old one's place: the hold itself (StandardCatch) has put in the 4, and v0.28.2 lost it with a 1 and a 2; so they pushed each other over the floor, and it slid all over the place. All three, then.
local ALONE = 7
local function truce(v)
    for _, x in ipairs({ { v, ride.e }, { ride.e, v } }) do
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
local NOFALL, FLY, NOLOCK = 0x1000000000, 0x2, 0x80000000
local function flag(x, field, bits) local t = x:get_field(b(field)); t:write_qword(0x10, t:read_qword(0x10) | bits) end
local function status(v) flag(v, "playerStatusTmp", NOFALL); flag(ride.e, "tempStatus", ACTS[ride.act].flies and (FLY | NOLOCK) or NOLOCK) end
local function over(v, why)
    if v and ride.at then off = { n = 0.0, at = ride.at, q = ride.q, e = ride.e } end; local e = ride.e; ride = nil; shared.riding, shared.ridden = false, nil; weaken()
    if v then if why:find("Finish", 1, true) then guarded("spare", spare, v, e) else guarded("war", war, v, e) end end
end

local function set(name, lerp)
    local a = ACTS[name]; local l = layer(ride.e); local p, y = ride.e:call("get_position"), yawOf(quat(ride.e:call("get_rotation")))
    if name ~= ride.act or not a.loops and a.again then  -- the same attack again counts anew, too (until v0.28.3 it didn't, and so cut itself off at any frame)
        local was = ACTS[ride.act]; if name ~= ride.act and was.again and ride.f < was.again then ride.did = { ride.act, ride.t + 15.0 } end
        local kind = name == "tongues" and name or (name == "sweepL" or name == "sweepR") and "sweep"
        if kind and ride.lashes then for _, u in ipairs(ride.lashes) do u:set_field("DamageValue", WORTH[kind]); u:set_field("HitDisableTime", REST[kind]) end end
        ride.act, ride.f = name, 0.0; if not a.flies then ride.air = nil end
    end
    l:call("changeMotion", a[1], a[2], name == "idle" and ride.his or 0.0, lerp or 10.0, 2, 1); ride.last = -1.0      -- the thrashing goes with V's own loop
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
    if new & CANE ~= 0 then
        local rel = far > 0.0 and wrap(way - yawOf(quat(ride.e:call("get_rotation")))) or 0.0; local lock = on & LOCK ~= 0; local what
        if lock and circled() then what = "rampage"; ride.turns = {}
        elseif lock and far > 0.0 and (pad:call("isFrontInput", SIDE) or math.abs(rel) < SIDE) then what = "pounce"
        elseif math.abs(rel) > BEHIND then what = "back" elseif rel < -SIDE then what = "sweepR" elseif rel > SIDE then what = "sweepL" else what = "tongues" end
        ride.press = { what, BUFFER }
    elseif ride.press and not (ride.press[1] == ride.act and ride.f >= (ACTS[ride.act].free - BUFFER)) then ride.press[2] = ride.press[2] - dt; if ride.press[2] <= 0.0 then ride.press = nil end end
end
local function wall(yaw)
    local p = ride.e:call("get_position"); local s, c = math.sin(math.rad(yaw)), math.cos(math.rad(yaw)); return hits(p.x, p.y + CHEST, p.z, p.x + s * WALL, p.y + CHEST, p.z + c * WALL)
end
local function edge(v)                                   -- it ran off one: it falls as at the end of its pounce
    local p = ride.e:call("get_position"); if ACTS[ride.act].flies or hits(p.x, p.y + CHEST, p.z, p.x, p.y - DROP, p.z) then return false end
    local yaw = yawOf(quat(ride.e:call("get_rotation"))); local s, c, last = math.sin(math.rad(yaw)), math.cos(math.rad(yaw)), FLIGHT[#FLIGHT]; local far = last[2] - FLIGHT[1][2]
    set("fall", 12.0); ride.air = { x = p.x - s * far, y = p.y - last[1], z = p.z - c * far, yaw = yaw, t = (#FLIGHT - 1) * 4.0, ax = p.x, ay = p.y, az = p.z }; status(v); return true
end
local function choose(v)                                 -- what comes next, once something may
    local a, l = ACTS[ride.act], layer(ride.e); local yaw = yawOf(quat(ride.e:call("get_rotation"))); local rel = ride.far > 0.0 and wrap(ride.way - yaw) or 0.0
    if ride.f >= a.free then
        local press = ride.press; if press and press[1] == ride.act and a.again and ride.f < a.again then return end      -- it waits, and so does everything else
        if press and not (ride.did and ride.did[1] == press[1] and ride.t < ride.did[2]) then                                   -- nor by way of a step or two
            ride.press = nil; if press[1] == "rampage" then
                local dt = v:call("get_devilTriggerGauge"); if dt >= RAMPAGE then v:call("addDevilTriggerGauge", -RAMPAGE, 1, false) else shared.refuse(dt, 1); press = nil end
            end
            if press then set(press[1], 10.0); return end
        end
        if a.goes and wall(yaw) and not (a.starts and ride.far > 0.0 and not wall(ride.way)) then set(a.fast and ride.act ~= "windup" and "crash" or "halt", 6.0); return end
        local want = ride.far <= 0.0 and "none" or ride.far >= FULL and "fast" or "slow"
        if want == "none" then
            if a.goes then set(a.fast and ride.act ~= "windup" and "stop" or "halt", 12.0) end
        elseif ride.act == "rush" and math.abs(rel) > SHARP then set(rel < 0.0 and "right" or "left", 8.0); return
        elseif not a.held and not wall(ride.way) then
            if want == "fast" and not a.fast then set("windup", 15.0); return elseif want == "slow" and (not a.goes or a.fast) then set(a.fast and "run" or "walk", 15.0); return end
        end
    end
    a = ACTS[ride.act]; local f, e = l:call("get_Frame"), l:call("get_EndFrame")
    if not plays(l, a[1], a[2]) then set(ride.act, 0.0); return end      -- somebody else's
    local done = e > 0.0 and (f >= e - 1.0 or f >= e - 3.0 and f == ride.last); ride.last = f
    if done and a.loops then set(ride.act, 2.0) elseif done and a.next then set(a.next, a.next == "idle" and 15.0 or 4.0) end
end
local function pay(v, dt)
    if ride.t <= FREE or ride.ending then return end
    local has, cost = v:call("get_devilTriggerGauge"), dt * BAR / HOLD
    if has > cost then
        v:call("addDevilTriggerGauge", -cost, 1, false)
    elseif not ACTS[ride.act].flies and not (ACTS[ride.act].hits and ride.f < ACTS[ride.act].free) then ride.ending = "no DT left" end
end

-- The time since the last step, in frames of 1/60 s. In the first run the ride did nothing for 24 seconds: not told why yet, but nothing but deltaSec can hold it up; where that says nothing goes by, V's own motion tells
local function ticks(v)
    local raw = (v:call("get_deltaSec") or 0.0) * 60.0; local now = os.clock(); local real = (now - (ride.clock or now)) * 60.0; ride.clock = now
    local f = layer(v):call("get_Frame"); local moved = f ~= ride.seen; ride.seen = f
    return math.min(raw > 0.0 and raw or moved and real or 0.0, 4.0)
end
-- Before the motions: what it plays, and V's loop under all of it
local function step(v)
    local n = node(v); if n:sub(1, #LOOP) ~= LOOP then over(v, n); return end
    local dt = ticks(v); ride.dt = dt; if dt <= 0.0 then return end
    ride.t, ride.f = ride.t + dt, ride.f + dt; truce(v); pay(v, dt); status(v)
    local l = layer(v)
    if ride.ending then if n:sub(-7) ~= ".Normal" and plays(l, BANK, HIS) then l:call("set_Frame", l:call("get_EndFrame") - 1.0) end; return end
    if not plays(l, BANK, HIS) then l:call("changeMotion", BANK, HIS, ride.his, 0.0, 2, 1) end      -- the state wants a swing for the stick to a side
    input(v, dt); if not edge(v) then choose(v) end
    local a = ACTS[ride.act]; if a.speed then layer(ride.e):call("set_Speed", a.speed) end
    if a.turns and ride.far > 0.0 and ride.f < (a.till or 1e9) then
        local q = quat(ride.e:call("get_rotation")); local yaw = yawOf(q); local most = a.turns * dt; ride.e:call("set_rotation", toQuat(yawed(yaw + math.max(-most, math.min(most, wrap(ride.way - yaw))))))
    end
end
-- After the motions: the pounce along its way, then V on its jaw
local function fly(dt)
    local e = ride.e; local p = e:call("get_position"); local f = layer(e):call("get_Frame")
    if ride.act == "pounce" and f < FLIES then return end
    if not ride.air then ride.air = { x = p.x, y = p.y, z = p.z, yaw = yawOf(quat(e:call("get_rotation"))), t = 0.0, ax = p.x, ay = p.y, az = p.z } end
    local w = ride.air; w.t = w.t + dt; local i = w.t / 4.0; local n = #FLIGHT; local up, ahead
    if i < n - 1 then local k = math.floor(i); local a, c = FLIGHT[k + 1], FLIGHT[k + 2]; up, ahead = a[1] + (c[1] - a[1]) * (i - k), a[2] + (c[2] - a[2]) * (i - k)
    else local more = i - (n - 1); up, ahead = FLIGHT[n][1] - 1.17 * more, FLIGHT[n][2] + 0.62 * more end
    ahead = ahead - FLIGHT[1][2]; local s, c = math.sin(math.rad(w.yaw)), math.cos(math.rad(w.yaw)); local x, y, z = w.x + s * ahead, w.y + up, w.z + c * ahead
    if w.stopped or hits(w.ax, w.ay + CHEST, w.az, x + s * WALL, y + CHEST, z + c * WALL) then w.stopped = true; x, z = w.ax, w.az end
    if w.t > 28.0 and y < w.ay and hits(x, w.ay + CHEST, z, x, y, z) then
        local lo, hi = y, w.ay + CHEST; for _ = 1, 7 do local m = (lo + hi) / 2.0; if hits(x, w.ay + CHEST, z, x, m, z) then lo = m else hi = m end end; y = lo; set("landing", 4.0)
    elseif w.t > 240.0 then set("landing", 4.0) end
    w.ax, w.ay, w.az = x, y, z; e:call("set_speedY", 0.0); e:call("set_position", Vector3f.new(x, y, z))
end
local function seat(v)
    local l = layer(v); if not plays(l, BANK, HIS) then return end; ride.his = l:call("get_Frame")
    local i = math.min(ride.his / 2.0, #SEAT - 1.001); local k = math.floor(i); local a, c = SEAT[k + 1], SEAT[k + 2]; k = i - k
    local p = { a[1] + (c[1] - a[1]) * k, a[2] + (c[2] - a[2]) * k, a[3] + (c[3] - a[3]) * k }; local q = mixed({ a[4], a[5], a[6], a[7] }, { c[4], c[5], c[6], c[7] }, k)
    local jp, jq = vec(ride.jaw:call("get_Position")), quat(ride.jaw:call("get_Rotation"))
    local o = turned(jq, p); local rq, rp = mul(jq, q), { jp[1] + o[1], jp[2] + o[2], jp[3] + o[3] }      -- where his joint root belongs
    local lq, lp = quat(ride.root:call("get_LocalRotation")), vec(ride.root:call("get_LocalPosition"))      -- and what it is off himself
    local gq = mul(rq, inverse(lq)); local d = turned(gq, lp); local at = { rp[1] - d[1], rp[2] - d[2], rp[3] - d[3] }
    ride.w = math.max(0.0, math.min(1.0, ride.w + (ride.act == "idle" and -1.0 / 15.0 or 1.0 / 6.0) * (ride.dt or 0.0))); if ride.w <= 0.0 then ride.at = nil; return end      -- while it thrashes the game has him right
    local k2, g, h = ride.w, vec(v:call("get_position")), quat(v:call("get_rotation")); for i = 1, 3 do at[i] = g[i] + (at[i] - g[i]) * k2 end; gq = mixed(h, gq, k2)
    ride.at, ride.q = at, gq; v:call("set_position", Vector3f.new(at[1], at[2], at[3])); v:call("set_rotation", toQuat(gq))
end
local function after()
    local v = getV(); if not v then if ride then over(nil, "no V") end; off = nil; return end
    if ride and not ride.ending then
        local dt = ride.dt or 0.0; if ACTS[ride.act].flies and dt > 0.0 then guarded("fly", fly, dt) end
        if dt > 0.0 then guarded("ours", ours); for _, h in ipairs(STRIKES[ride.act] or {}) do if ride.f >= h[1] and ride.f <= h[2] then guarded("strike", strike, h[3]) end end end
        guarded("seat", seat, v)
    elseif off or ride and ride.at then                  -- over to the game's place for him within 10 frames
        off = off or { n = 0.0, at = ride.at, q = ride.q, e = ride.e }; if ride then ride.at = nil end; off.n = off.n + 1.0; local k = off.n / 10.0
        local g, gq = vec(v:call("get_position")), quat(v:call("get_rotation")); if k >= 1.0 then v:call("set_rotation", toQuat(yawed(yawOf(gq)))); off = nil; return end
        v:call("set_position", Vector3f.new(off.at[1] + (g[1] - off.at[1]) * k, off.at[2] + (g[2] - off.at[2]) * k, off.at[3] + (g[3] - off.at[3]) * k)); v:call("set_rotation", toQuat(mixed(off.q, yawed(yawOf(gq)), k)))
    end
end
re.on_pre_application_entry("UpdateBehavior", function()     -- the game's own steps find him upright
    if ride and not ride.ending then guarded("status", function() local v = getV(); if v then status(v) end end) end
    if ride and ride.at and not ride.ending then guarded("upright", function() local v = getV(); if v then v:call("set_rotation", toQuat(yawed(yawOf(quat(ride.e:call("get_rotation")))))) end end) end
end)
re.on_pre_application_entry("UpdateMotion", function()
    if not ride then return end; local ok, v = pcall(getV); if not ok or not v then ride = nil; shared.riding, shared.ridden = false, nil; weaken(); return end
    if guarded("pause", paused) == true then ride.quiet = QUIET; return end
    local fine = false; guarded("step", function() step(v); fine = true end); if not fine and ride then over(v, "an error") end      -- broken: the game's ride goes on
end)
re.on_application_entry("UpdateMotion", function() if ride or off then guarded("after", after) end end)
re.on_script_reset(function() pcall(weaken) end)

-- Whether V rides at all the game draws by lot: its list (Pl0200CheckmateParameter.Dedicateds) can ask for a chance by the style rank, or for the last enemy alive, and else it is the plain finisher. With ours he always may: those two conditions go, for the Behemoth.
-- And only with the book's button held (K, 2026-12-22): V Attack alone is the plain finisher, which kills it; none of the list's then.
-- Offsets in DedicatedInfo: Last1 0x1d, Lottery (Nullable: there or not, then its value from 4 on) 0x3c
local spared = {}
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
    local st = thread.get_hook_storage(); st.plain = false
    guarded("lots", function()
        local e = sdk.to_managed_object(args[4]); if not e or e:get_type_definition():get_full_name() ~= "app.Em0400" then return end
        lots(sdk.to_managed_object(args[2]):get_field("Dedicateds"), tune.enabled); if not tune.enabled then return end
        local v = getV(); local held = v and v:call("get_padInput"):get_field(b("buttonOnFlags")) or 0; st.plain = held & BOOK == 0
    end)
end, function(r) return thread.get_hook_storage().plain and sdk.to_ptr(0) or r end)

-- The state asks for the Behemoth's part: the loop begins the ride; what it asks for after that is ours to say, but for the finish
sdk.hook(sdk.find_type_definition("app.character.Character"):get_method("setCaughtTargetMotion"), function(args)
    if not tune.enabled then return end
    local skip = guarded("asked", function()
        local v = getV(); if not v or sdk.to_int64(args[2]) ~= v:get_address() then return false end
        local bank, id = sdk.to_int64(args[3]) & 0xFFFFFFFF, sdk.to_int64(args[4]) & 0xFFFFFFFF; if bank ~= BANK then return false end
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
-- V can be hurt, but nobody throws him off (K), and his own beast does him nothing
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    local st = thread.get_hook_storage(); st.none, st.seen = false, nil; if not ride then return end
    st.none = guarded("hit", function()
        local v = getV(); if not v then return end; local whom = sdk.to_int64(args[2])
        if whom ~= v:call("get_cachedHitController"):get_address() then
            local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController"); if not from or from:get_address() ~= ride.hc then return end
            for _, n in ipairs({ "shadow", "griffon", "nightmare" }) do                              -- nor does it hurt his familiars (K)
                local f = v:call("get_" .. n); if f and f:call("get_cachedHitController"):get_address() == whom then return true end
            end
            if (ride.told or 0) < 80 then ride.told = (ride.told or 0) + 1; local hc = sdk.to_managed_object(args[2]); st.seen = { hc = hc, di = di, by = ride.mine and ride.mine[di:call("get_AttackUserData"):get_address()] and "ours" or "its own", hp = hc:call("get_hitPoint"), act = ride.act, f = layer(ride.e):call("get_Frame") } end       -- CHECK: what its hits do
            return
        end
        local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController"); local own = from ~= nil and from:get_address() == ride.hc
        if own then return true end
        di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0)
    end) == true
    if st.none then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r)
    local st = thread.get_hook_storage(); local x = st.seen; st.seen = nil
    if x then guarded("seen", function() L("CHECK %s at %.0f (%s) hits %s: %.0f damage, health %.0f to %.0f of %.0f", x.act, x.f, x.by, x.hc:call("get_GameObject"):call("get_Name"), x.di:get_field("Damage"), x.hp, x.hc:call("get_hitPoint"), x.hc:call("get_maxHitPoint")) end) end
    return st.none and sdk.to_ptr(0) or r
end)       -- false: as the game says of a hit that did not count
-- the reaction itself: Player.setDamageReaction by way of V's own. Left out while he rides, whatever hit him
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("setDamageReaction"), function(args)
    if not ride then return end
    if guarded("reaction", function() local v = getV(); return v ~= nil and sdk.to_int64(args[2]) == v:get_address() end) == true then
        return sdk.PreHookResult.SKIP_ORIGINAL
    end
end, function(r) return r end)

return function()
    if not imgui.tree_node("Behemoth ride") then return end
    local c, x = imgui.checkbox("V steers the Behemoth (off: the game's ride)", tune.enabled); if c then tune.enabled = x; save() end
    if shared.rideHints then shared.rideHints() end
    imgui.tree_pop()
end
