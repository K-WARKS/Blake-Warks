-- Summoned canes: Vergil's sword formations for V, run by Vergil's own sword shell, looking like Royal Fork's cane.
-- The build puts this file into unlimited_blake_works.lua as one function; it uses getV, state, save and shared from there and returns its menu.
-- Needs ubw_cane_body/cut.efx (build/build_cane_efx.py) and the recoloured sword effects (build/build_sword_colours.py).
--
-- Spiral: hold V's cane button (B) 0.6 s: seven canes circle V. Hold it again: after 1.2 s they stop; let go: they fly out.
-- Storm:  lock-on + stick away from the enemy + hold B 0.3 s: seven canes circle the enemy, stop, and stab it once B is let go.
-- Blistering: lock-on + stick towards the enemy + hold B 0.3 s: two lines of canes beside V, aimed at the enemy; let go: they go one by one.
--         As Vergil's it needs no enemy: then forward is where V looks, and there they fly. Storm and Heavy Rain need one, his too.
-- Heavy Rain: lock-on + stick away, then towards the enemy + hold B 0.3 s: canes over the enemy; let go: they come down.
-- V's own cane attack comes when the button is let go, and not at all if the hold was used for the canes.
-- The ring weakens but never finishes. A fired cane is a stab: puncture on contact, Royal Fork's finish on a weakened enemy.
--
-- What is Vergil's: the shell (shl08_000_summonedsword: state machine, colliders, trail, aura, hit effects, sounds) and the numbers and
-- steps of PlayerVergilPL.Spiral/Storm/Blistering/HeavyRainSwordsController, rebuilt in section 5. What is ours: the owner (V), the look, the finish.
local VERGIL = "Prefab/Character/Player/Shell/shl08_000_summonedsword.pfb"
local VIOLET = { 0.2, 0.055, 0.682 }                     -- K's
local COLOURS = { { "V's violet", 5 }, { "Vergil's blue" }, { "Deep violet", 4, VIOLET }, { "Custom", 4 } }     -- the set of recoloured files; 5: V's own colours, in the files
local CUSTOM = 4                                         -- set 4 is grey and gets its colour from the script
local DIR = "VFX/EffectEditer/EFD_Player/EFD_pl0200/"
local BODY = { id = 100, path = DIR .. "ubw_cane_body.efx", follow = true }
local CUT = { id = 104, path = DIR .. "ubw_cane_cut.efx" }
local CANE_MESH, CANE_MDF = "Character/Weapon/wp02_000/wp02_000.mesh", "Character/Weapon/wp02_000/wp02_000.mdf2"   -- for the shadow
local HANDLE = -0.2                                      -- the cane's handle relative to the shell, as in ubw_cane_body
local SND = { summon = 0x5ead205f, charged = 0x2f059875, fire = 0x789f88d, over = 0x1e37e31,     -- all in the shell's own sound container
              storm = 0x615eb4ce, stormFire = 0x212a617f,
              blister = 0xc3b874c6, blisterFire = 0x4381f5c1, rain = 0xd9d16828, rainFire = 0x2032f779 }
local RUMBLE = { ring = 0, storm = 0, blister = 3, rain = 3 }          -- his PadShakeIndex: an entry of the shared pad shake presets
local SND_EXECUTE = 3528059392                           -- V's SND_MOT_PL0200_ALL_FINISH_PRE_FX
local CANE_BUTTON = 0x1000                               -- app.PadInput.Special0, B by default
local NODIE_DYING = 0x4000001                            -- AttackFlag NoDie | DyingEnable
local NUM, LEVEL = 7, 1                                  -- canes; Vergil's concentration level, 0-2: 1 is his level 2, for its damage
-- VergilPLParameter.SummonedSwordParameter (pl0800.scn)
local SPIRAL = { create = 0.6, charge = 1.2, cost = 1000.0, radius = 1.0, speed = 360.0, tilt = 2.5, tiltSpeed = 180.0, height = 1.2,
                 size = 0.7, life = 30.0, arm = 1.0, durability = 7, wait = 0.2 }
local FIRE = { SpeedForwardMove = 200.0 / 60, SpeedBackwardMove = 5.0 / 60, FrameBackwardMove = 0.1 * 60, FrameAfterStick = 0.1 * 60 }
local HOLD = 0.3                                         -- the formations with a direction
local STORM = { cost = 1000.0, radius = 1.5, speed = 540.0, tilt = 2.5, tiltSpeed = 180.0, size = 0.7, turn = 0.5, brake = 0.15, wait = 0.1 }
local BLISTER = { cost = 1000.0, size = 0.75, gap = 0.2, interval = 0.05, early = 0.5,       -- two lines, in V's own axes (x = his left)
                  lines = { { from = { 0.5, 2.1, 0.0 }, to = { 0.75, 1.25, 0.25 } }, { from = { -0.5, 2.1, 0.0 }, to = { -0.75, 1.25, 0.25 } } } }
local RAIN = { cost = 1000.0, size = 0.7, wait = 0.5, interval = 0.02, radius = 3.0, gap = 0.3, height = 5.0, slope = 5.0, stick = 5.0, range = 64.0 }
local MAX_RANGE = 32.0
local tune = state.canes or {}; state.canes = tune       -- the settings, saved with the mod's
for k, x in pairs({ enabled = true, size = 1.0, shadow = true, rumble = true, colour = 1, r = VIOLET[1], g = VIOLET[2], b = VIOLET[3],
                    line = 3, rain = 12 }) do            -- canes per Blistering line and in Heavy Rain: Vergil's level 2
    if type(tune[k]) ~= type(x) then tune[k] = x end
end
if tune.palette ~= 2 then tune.palette, tune.colour = 2, 1 end      -- v0.16: the colours are V's own now, and his is the default (K)
if not COLOURS[tune.colour] then tune.colour = 1 end

local time, playing, paused = 0.0, false, false          -- V's own time (follows slow motion); is V the player?
local function L(fmt, ...) log.info(string.format("[UBW canes] t=%.2f " .. fmt, time, ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok
end
local function num(x) return type(x) == "number" and x or 0 end
local function transform(c) return c:call("get_GameObject"):call("get_Transform") end
local function component(c, t) return c:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof(t)) end
local function look(dx, dy, dz)                          -- rotation whose +Z points along the direction
    local yaw, pitch = math.atan(dx, dz), -math.atan(dy, math.sqrt(dx * dx + dz * dz))
    local cy, sy, cp, sp = math.cos(yaw / 2), math.sin(yaw / 2), math.cos(pitch / 2), math.sin(pitch / 2)
    return Quaternion.new(cy * cp, cy * sp, sy * cp, -sy * sp)
end

-- 1) what the shell expects from Vergil: its range check reads his parameters when it wakes up. The script does that check itself.
local range = sdk.find_type_definition("app.fsm2.shell.SummonSwordsRangeCondition")
sdk.hook(range:get_method("awake"), function() if playing then return sdk.PreHookResult.SKIP_ORIGINAL end end, function(r) return r end)
sdk.hook(range:get_method("evaluate"), function()
    thread.get_hook_storage().skip = playing
    if playing then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) if thread.get_hook_storage().skip then return sdk.to_ptr(0) end return r end)

-- 2) our hits: Vergil's damage, but an enemy is weakened instead of killed
local canes, flying, count = {}, {}, 0                   -- live shells; the same by the address of their HitController
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    local st = thread.get_hook_storage(); st.aud = nil
    try(function()
        local di = sdk.to_managed_object(args[3])
        local s = flying[di:call("get_AttackHitController"):get_address()]; if not s then return end
        local t, aud, p = sdk.to_managed_object(args[2]), di:call("get_AttackUserData"), di:call("get_Position")
        local dying = t:call("isStateDying")
        if dying then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end    -- don't knock it out of that state
        st.flag = num(aud:get_field("AttackFlag"))
        aud:set_field("AttackFlag", st.flag | NODIE_DYING); st.aud = aud
        s.hits[#s.hits + 1] = { pos = Vector3f.new(p.x, p.y, p.z), target = t:add_ref(), dying = dying }
    end)
end, function(r)
    local st = thread.get_hook_storage()
    if st.aud then try(function() st.aud:set_field("AttackFlag", st.flag) end) end
    return r
end)

-- 3) effects and sounds
local kept = {}                                          -- resources, loaded once
local function holder(kind, path)
    if not kept[path] then
        local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end
        kept[path] = r:add_ref():create_holder(kind .. "Holder"):add_ref()
    end
    return kept[path]
end
local function oemWith(shell, e)                         -- the shell's effect manager, with our effect in its data
    local oem = component(shell, "via.effect.script.ObjectEffectManager")
    local data = oem and oem:call("getStandardData", 0, -1); if not data then return nil end
    local el = data:call("getElementFromID", e.id)
    if not el then
        local src = data:call("getElementFromID", 0); if not src then return nil end
        el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref()
        el:call(".ctor"); src:call("CopyTo", el)
        el:set_field("ID", e.id); el:call("setResourcesCount", 1); el:call("setResources", 0, holder("via.effect.EffectResource", e.path))
        if e.follow then el:set_field("RelationType", 0); el:set_field("SeparateParentScale", true) end     -- FollowParent, at its own size
        data:get_field("Elements"):call("Add", el)
    end
    if e.follow then el:set_field("Scale", Vector3f.new(tune.size, tune.size, tune.size)) end
    return oem
end
local ownLook = false                                    -- inside our own request: V's cane and puncture are not tinted
local function playAt(shell, e, pos, rot)                -- left where it is, not following the shell
    local oem = oemWith(shell, e); if not oem then return end
    local id = sdk.create_instance("via.effect.script.EffectID"):add_ref(); id:call(".ctor(System.UInt32, System.UInt32)", 0, e.id)
    ownLook = true
    local ok, e = pcall(oem.call, oem, "requestEffect(via.effect.script.EffectID, via.vec3, via.Quaternion, via.GameObject, System.String)", id, pos, rot, nil, nil)
    ownLook = false; if not ok then error(e) end
end
local function sound(s, id, go)                          -- from the shell's container; played on another object when that has to outlive it
    local wc = component(s.shell, "via.wwise.WwiseContainer"); if not wc then L("no sound container"); return end
    if go then wc:call("trigger(via.GameObject, System.UInt32)", go, id) else wc:call("trigger(System.UInt32)", id) end
end

-- 4) one cane
local CREATE = "createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"
local hub = sdk.find_type_definition("app.VariableHubAccessor")
local SET = { boolean = hub:get_method("setBool(via.userdata.UserVariablesHub, System.UInt32, System.Boolean)"),
              float = hub:get_method("setFloat(via.userdata.UserVariablesHub, System.UInt32, System.Single)"),
              uint = hub:get_method("setUint(via.userdata.UserVariablesHub, System.UInt32, System.UInt32)") }
local hashes = sdk.find_type_definition("app.player.SummonedSwordPLShell.VariableHash")
local function set(s, kind, key, value)                  -- one variable of the shell's state machine
    local h = s.shell:call("get_cachedFSM2"):call("findUserVariable(System.UInt32)", 0)
    local ok = SET[kind]:call(nil, h, hashes:get_field(key):get_data(nil), value)
    if ok == false then L("cane#%d: variable %s not set", s.n, key) end
end
local prefabs = {}                                       -- the sword in the chosen colour, loaded once V is the player
local function load()
    local n = COLOURS[tune.colour][2]; local path = n and string.format("Prefab/Character/Player/Shell/ubw_cane%d_summonedsword.pfb", n) or VERGIL
    local f = prefabs[path]
    if not f then
        f = sdk.create_instance("via.Prefab"):add_ref(); f:call(".ctor"); f:call("set_Path", path); f:call("set_Standby", true)
        prefabs[path] = f
    end
    return f:call("get_Ready") and f or nil, path
end
-- Every effect a shell starts gets one CreatedEffectContainer, made by the effect manager for the object it belongs to. With a custom
-- colour, the sword's effects get it there; it multiplies the colours in the file. V's cane and puncture keep their look.
local tinted, making = {}, false                         -- shell objects by address; inside createShell
local function hue() return tune.colour == CUSTOM and { tune.r, tune.g, tune.b } or COLOURS[tune.colour][3] end     -- nil: the files have it
local function tint(c, rgb)
    local colour = ValueType.new(sdk.find_type_definition("via.Color"))
    local function byte(x) return math.floor(math.max(0.0, math.min(1.0, x)) * 255 + 0.5) end
    colour:set_field("rgba", byte(rgb[1]) | byte(rgb[2]) << 8 | byte(rgb[3]) << 16 | 0xFF000000)
    local players = c:call("getAllPlayers")
    for i = 0, players:call("get_Count") - 1 do players:call("get_Item", i):call("set_Color", colour) end      -- at once, for the first particles
    c:call("setRootColor", colour)
end
sdk.hook(sdk.find_type_definition("via.effect.script.CreatedEffectContainer"):get_method(".ctor"), function(args)
    local st = thread.get_hook_storage(); st.c = nil
    if ownLook then return end
    local go = sdk.to_int64(args[3]); st.rgb = shared.tinted[go] or shared.making or (making or tinted[go]) and hue()
    if st.rgb then st.c = args[2] end
end, function(r)
    local st = thread.get_hook_storage()
    if st.c then local c = st.c; st.c = nil; guarded("tint", function() tint(sdk.to_managed_object(c), st.rgb) end) end
    return r
end)
local function create(v, what, pos, rot, kind)
    local custom = hue() ~= nil and kind ~= "finish"; making = custom
    local sh = try(function() return sdk.get_managed_singleton("app.ShellManager"):call(CREATE, what, pos, rot, v, 0, 0, nil) end); making = false
    if not sh then return nil end
    count = count + 1
    local s = { shell = sh:add_ref(), n = count, born = time, v = v, kind = kind, pos = pos, rot = rot, hits = {} }
    if custom then s.go = sh:call("get_GameObject"):get_address(); tinted[s.go] = true end
    canes[#canes + 1] = s
    return s
end
local function shadow(s)                                 -- a real cane that is only drawn into the shadows
    local go = sdk.find_type_definition("via.GameObject"):get_method("create(System.String)"):call(nil, "ubw_cane_shadow"):add_ref()
    s.shadow = go
    local m = go:call("createComponent(System.Type)", sdk.typeof("via.render.Mesh"))
    m:call("setMesh", holder("via.render.MeshResource", CANE_MESH)); m:call("set_Material", holder("via.render.MeshMaterialResource", CANE_MDF))
    m:call("set_DrawDefault", false); m:call("set_DrawShadowCast", true)
    local tr = go:call("get_Transform"); tr:call("set_Parent", transform(s.shell))
    tr:call("set_LocalPosition", Vector3f.new(0, 0, HANDLE / s.size)); tr:call("set_LocalRotation", Quaternion.new(1, 0, 0, 0))
    local k = tune.size / s.size; tr:call("set_LocalScale", Vector3f.new(k, k, k))
end
local function dropLook(s)
    if s.fx then try(function() s.fx:call("killAll") end); s.fx = nil end
    if s.shadow then
        local go = s.shadow; s.shadow = nil
        try(function() if go:call("get_Valid") then sdk.find_type_definition("via.GameObject"):get_method("destroy"):call(nil, go) end end)
    end
end
local function stop(s)                                   -- as Vergil's controller ends a sword
    if s.kind == "over" then return end
    s.kind = "over"; if s.hc then flying[s.hc] = nil end
    if try(function() return s.shell:call("get_Valid") and s.shell:call("get_cachedFSM2") end) then s.shell:call("finish", true) end     -- not if the scene is gone
    dropLook(s)
end
local finishing = {}                                     -- enemies that already have their finish, by address: when
local function execute(s, h)                             -- as Royal Fork does it: its shell, with the enemy as its target
    local key = h.target:get_address()
    if time - (finishing[key] or -10) < 3.0 then return end
    local work = try(function() return h.target:call("get_cachedGameModel"):call("get_cachedLockOnTarget"):call("get_work") end)
    local c = work and try(function() return work:call("get_LockOnPos") end); if not c then return end
    finishing[key] = time
    local info = s.v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("Flash")
    local f = create(s.v, info:get_field("Shell"), Vector3f.new(c.x - s.dir.x, c.y - s.dir.y, c.z - s.dir.z), s.rot, "finish")
    if f then f.shell:call("get_lockonTarget"):call("set_target", work) end
    component(s.v, "via.wwise.WwiseContainer"):call("trigger(System.UInt32, via.vec3)", SND_EXECUTE, c)
end

-- 5) the formations
local ring = nil                                         -- Spiral: { t, turn, state = "turn" | "stopped" | "fire" }
local storm = nil                                        -- Storm: { t, turn, rate, state = "turn" | "brake" | "hold" | "fire", centre, lock }
local blister = nil                                      -- Blistering: { t, state = "hold" | "fire", centre, lock }
local rain = nil                                         -- Heavy Rain: { state = "hold" | "fire" }
local function put(s, x, y, z, dx, dy, dz)
    s.pos, s.dir, s.rot = Vector3f.new(x, y, z), Vector3f.new(dx, dy, dz), look(dx, dy, dz)
    local tr = transform(s.shell); tr:call("set_Position", s.pos); tr:call("set_Rotation", s.rot)
end
local function place(s)                                  -- on a circle around V (pointing out) or the enemy (pointing in), slightly tilted
    if s.kind == "blister" and blister then              -- a fixed place beside V, seen towards the enemy, and aimed at it
        local p, c, o = transform(s.v):call("get_Position"), blister.centre, s.offset
        local yaw = math.atan(c.x - p.x, c.z - p.z); local sy, cy = math.sin(yaw), math.cos(yaw)
        local x, y, z = p.x + o[1] * cy + o[3] * sy, p.y + o[2], p.z - o[1] * sy + o[3] * cy
        local dx, dy, dz = c.x - x, c.y - y, c.z - z; local d = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.001)
        put(s, x, y, z, dx / d, dy / d, dz / d); return
    end
    local f, n = nil, nil
    if s.kind == "ring" then f, n = ring, SPIRAL elseif s.kind == "storm" then f, n = storm, STORM end
    if not f then return end
    local c = f.centre
    if f == ring then local p = transform(s.v):call("get_Position"); c = Vector3f.new(p.x, p.y + SPIRAL.height, p.z) end
    local a, phi = s.angle + math.rad(n.speed) * f.turn, math.rad(n.tiltSpeed) * f.turn
    local x, y, z = math.sin(a), math.tan(math.rad(n.tilt) * f.rate) * math.sin(a - phi), math.cos(a)
    local k = f == ring and 1 or -1
    put(s, c.x + x * n.radius, c.y + y * n.radius, c.z + z * n.radius, x * k, y * k, z * k)
end
local function each(kind, f) for _, s in ipairs(canes) do if s.kind == kind then f(s) end end end
local function summon(v, kind, n, setup, total)                 -- the shells of one formation; the first one, or nil without DT
    local prefab, path = load(); if not prefab then L("%s: %s is not loaded", kind, path); return nil end
    local gauge = num(v:call("get_devilTriggerGauge"))
    if gauge < n.cost then if shared.refuse then shared.refuse(gauge, math.ceil(n.cost / 1000)) end; return nil end
    v:call("addDevilTriggerGauge", -n.cost, 1, false)
    local p = transform(v):call("get_Position"); total = total or NUM
    for i = 1, total do
        local s = create(v, prefab, Vector3f.new(p.x, p.y + SPIRAL.height, p.z), look(0, 0, 1), kind); if not s then error("no shell") end
        s.size, s.angle = n.size, 2 * math.pi * (i - 1) / total
        transform(s.shell):call("set_LocalScale", Vector3f.new(n.size, n.size, n.size))
        set(s, "uint", "SkillLevel", LEVEL); set(s, "float", "MaxRange", n.range or MAX_RANGE); setup(s, i)
    end
    return canes[#canes - total + 1]
end
local function rumble(v, i)                              -- PlayerVergilPL.RequestPadShake
    if not tune.rumble then return end
    local shake = v:get_field("CommonParamter"):call("get_padShakePreset"):get_field("PadShakeDataList"):call("get_Item", i)
    shake:call("requestShake")
end
local function fire(s, snd, stick)                       -- SummonedSwordPLShell.fire: pulled back 5 m/s for 0.1 s, then 200 m/s along its own direction
    guarded("rumble", rumble, s.v, RUMBLE[s.kind])
    s.kind, s.firedAt, s.from, s.hits = "fly", time, s.pos, {}
    s.shell:set_field("IsDamageReflect", true); s.shell:set_field("IsStartMove", true)
    for k, x in pairs(FIRE) do set(s, "float", k, x) end
    if stick then set(s, "float", "FrameAfterStick", stick * 60) end
    set(s, "boolean", "IsPrepareFire", true); sound(s, snd)
end
local function launch(kind, snd) each(kind, function(s) fire(s, snd) end) end
local function launchTimed(kind, dt, snd, stick)         -- each by its own timer; true once all are gone
    local left = 0
    each(kind, function(s) s.timer = s.timer - dt; if s.timer <= 0 then fire(s, snd, stick) else left = left + 1 end end)
    return left == 0
end

-- Spiral: PlayerVergilPL.SpiralSwordsController
local function ringStart(v)
    ring = { t = 0.0, turn = 0.0, rate = 1.0, state = "turn" }
    local first = summon(v, "ring", SPIRAL, function(s)
        s.shell:call("set_swordType", 3); s.shell:call("set_hitCount", SPIRAL.durability)
        s.shell:call("setupSpiral", SPIRAL.arm)          -- IsSpiral, IsSpiralRotate, FrameUntilSpiralAttack
        place(s)
    end)
    if first then sound(first, SND.summon, v:call("get_GameObject")) else ring = nil end
end
local function ringStop(v)                               -- charged: the ring stands still and no longer cuts
    ring.state = "stopped"; local first = nil
    each("ring", function(s) first = first or s; set(s, "boolean", "IsSpiralRotate", false) end)
    if first then sound(first, SND.charged, v:call("get_GameObject")) end
end
local function ringUpdate(v, dt)
    local left = 0; each("ring", function() left = left + 1 end)
    if left == 0 then ring = nil; return end
    if ring.state == "turn" then
        ring.t, ring.turn = ring.t + dt, ring.turn + dt
        if ring.t > SPIRAL.life then
            local first = nil; each("ring", function(s) first = first or s end); sound(first, SND.over, v:call("get_GameObject"))
            each("ring", function(s) stop(s) end); ring = nil
        end
    elseif ring.state == "fire" then
        ring.wait = ring.wait - dt; if ring.wait <= 0 then launch("ring", SND.fire); ring = nil end
    end
end

-- Storm: PlayerVergilPL.StormSwordsController
local function lockTarget(v)                             -- the enemy V is locked on to, if it is in range
    local o = v:call("get_lockOnTarget"); if not o or not o:call("get_isValid") then return nil end
    local a, b = transform(v):call("get_Position"), o:call("get_lockOnPosition"); local x, y, z = a.x - b.x, a.y - b.y, a.z - b.z
    if x * x + y * y + z * z > MAX_RANGE * MAX_RANGE then return nil end
    return o, b
end
shared.lockTarget = lockTarget
local function stormStart(v)
    local lock, centre = lockTarget(v); if not lock then return end
    storm = { t = 0.0, turn = 0.0, rate = 1.0, state = "turn", lock = lock:add_ref(), centre = centre }
    local first = summon(v, "storm", STORM, function(s)
        s.shell:call("set_swordType", 2); s.shell:call("set_homingType", 6); s.shell:call("set_FirstLockOnObject", lock)   -- FirstLockOn
        set(s, "boolean", "IsStorm", true); place(s)
    end)
    if not first then storm = nil; return end
    component(first.shell, "via.wwise.WwiseContainer"):call("trigger(System.UInt32, via.vec3)", SND.storm, centre)
end
local function stormUpdate(v, dt, held)
    local valid = try(function() return storm.lock:call("get_isValid") end)
    if valid then storm.centre = storm.lock:call("get_lockOnPosition") end
    if storm.state == "turn" then
        storm.turn = storm.turn + dt; if storm.turn >= STORM.turn then storm.state = "brake" end
    elseif storm.state == "brake" then                   -- the turning dies down, and the tilt with it
        storm.t = storm.t + dt; storm.rate = math.max(0.0, math.min(1.0, 1.0 - storm.t / STORM.brake)); storm.turn = storm.turn + dt * storm.rate
        if storm.t >= STORM.brake then storm.state = "hold" end
    elseif storm.state == "hold" then
        if not held then storm.state, storm.wait = "fire", STORM.wait end
    else
        storm.wait = storm.wait - dt
        if storm.wait > 0 then return end
        if valid then launch("storm", SND.stormFire)
        else each("storm", function(s) stop(s) end) end
        storm = nil
    end
end

-- Blistering: PlayerVergilPL.BlisteringSwordsController
local function blisterAim(v)                             -- the locked enemy, else the last one, else straight ahead
    local o, c = lockTarget(v)
    if o then blister.lock = o:add_ref() elseif blister.lock and try(function() return blister.lock:call("get_isValid") end) then c = blister.lock:call("get_lockOnPosition") end
    if not c then local p, f = transform(v):call("get_Position"), transform(v):call("get_AxisZ"); c = Vector3f.new(p.x + f.x * 100, p.y + 1.5, p.z + f.z * 100) end
    blister.centre = c
end
local function blisterStart(v)
    blister = { t = HOLD, state = "hold" }; blisterAim(v)
    local first = summon(v, "blister", BLISTER, function(s, i)
        local line, k = BLISTER.lines[(i - 1) % 2 + 1], BLISTER.gap * ((i - 1) // 2)      -- left, right, left, ...
        local a, e = line.from, line.to; local x, y, z = e[1] - a[1], e[2] - a[2], e[3] - a[3]; k = k / math.sqrt(x * x + y * y + z * z)
        s.offset, s.timer, s.through = { a[1] + x * k, a[2] + y * k, a[3] + z * k }, BLISTER.interval * (i - 1), true
        s.shell:call("set_swordType", 1); s.shell:call("set_homingType", 2); s.shell:call("set_isLeftSide", i % 2 == 1)                -- UntilForward
        set(s, "boolean", "IsBlistering", true); set(s, "boolean", "IsPenetrate", true); place(s)
    end, 2 * tune.line)
    if not first then blister = nil; return end
    component(first.shell, "via.wwise.WwiseContainer"):call("trigger(System.UInt32, via.vec3)", SND.blister, transform(v):call("get_Position"))
end
local function blisterUpdate(v, dt, held)
    blister.t = blister.t + dt; blisterAim(v)
    if blister.state == "hold" and not held then
        blister.state = "fire"
        if blister.t <= BLISTER.early then each("blister", function(s) s.timer = s.timer + BLISTER.early end) end
    end
    if blister.state == "fire" and launchTimed("blister", dt, SND.blisterFire) then blister = nil end
end

-- Heavy Rain: PlayerVergilPL.HeavyRainSwordsController
local function clearHeight(x, y, z)                      -- how far up there is room: the 5 m, or less under a ceiling
    local cs = sdk.get_managed_singleton("app.Collision.CollisionSystem")
    local filter = sdk.find_type_definition("app.Collision.CollisionSystem.Filter"):get_field("TerrainCheckEnemy"):get_data(nil)
    local function blocked(h) return cs:call("castRay(via.vec3, via.vec3, via.physics.FilterInfo)", Vector3f.new(x, y, z), Vector3f.new(x, y + h, z), filter) end
    if not blocked(RAIN.height) then return RAIN.height end
    local lo, hi = 0.0, RAIN.height
    for _ = 1, 6 do local m = (lo + hi) / 2; if blocked(m) then hi = m else lo = m end end
    return lo
end
shared.clearHeight = clearHeight                         -- for High Time
local function rainStart(v)
    local _, c = lockTarget(v); if not c then return end
    rain = { state = "hold" }
    local used = {}
    local first = summon(v, "rain", RAIN, function(s, i)
        local x, y, z = nil, nil, nil
        for _ = 1, 5 do                                  -- up to five tries to keep clear of the others
            local r, a = math.random() * RAIN.radius, math.random() * 2 * math.pi
            x, z = c.x + r * math.sin(a), c.z + r * math.cos(a)
            local free = true
            for _, u in ipairs(used) do if (u[1] - x) ^ 2 + (u[2] - z) ^ 2 < RAIN.gap * RAIN.gap then free = false end end
            if free then break end
        end
        used[i] = { x, z }
        local h = try(clearHeight, x, c.y, z); if not h then L("rain: the ceiling check failed"); h = RAIN.height end
        y = c.y + h
        local tilt, a = math.rad(math.random() * RAIN.slope), math.random() * 2 * math.pi
        s.timer, s.through = RAIN.wait + RAIN.interval * (i - 1), true
        s.shell:call("set_swordType", 4)
        set(s, "boolean", "IsHeavyRain", true); set(s, "boolean", "IsPenetrate", true)
        put(s, x, y, z, math.sin(tilt) * math.sin(a), -math.cos(tilt), math.sin(tilt) * math.cos(a))
        sound(s, SND.rain)
    end, tune.rain)
    if not first then rain = nil; return end
end
local function rainUpdate(_, dt, held)
    if rain.state == "hold" and not held then rain.state = "fire" end
    if rain.state == "fire" and launchTimed("rain", dt, SND.rainFire, RAIN.stick) then rain = nil end
end

-- 6) per frame
local function strikes(s)                                -- a fired cane's hits, read before its shell is gone
    local hits = s.hits; s.hits = {}
    if s.kind ~= "fly" then return end
    for _, h in ipairs(hits) do
        guarded("puncture", playAt, s.shell, CUT, h.pos, s.rot)
        if h.dying then execute(s, h); if not s.through then try(stop, s); return end end
    end
end
local function drive(s)
    if s.kind == "over" then return end
    if s.kind == "finish" then                           -- the game's own timing: 0.9 s after the spawn
        if time - s.born > 0.9 and not s.finished then s.finished = true; s.shell:call("setAction", "Finish", 0, false) end
        return
    end
    if not s.hc then
        local h = s.shell:call("get_cachedHitController"); if h then s.hc = h:get_address(); flying[s.hc] = s end
    end
    local node = tostring(s.shell:call("get_cachedFSM2"):call("getCurrentNodeName", 0))
    local mesh = component(s.shell, "via.render.Mesh")   -- Vergil's sword: there for the effects' bones, not to be seen
    if mesh then mesh:call("set_DrawDefault", false); mesh:call("set_DrawShadowCast", false) end
    if not s.looked and node ~= "" and node ~= "nil" then
        s.looked = true
        guarded("look", function()
            local oem = oemWith(s.shell, BODY); if not oem then s.looked = false; return end
            ownLook = true; s.fx = try(oem.call, oem, "requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 0, BODY.id, -1); ownLook = false
            if s.fx then s.fx = s.fx:add_ref() else L("cane#%d: the cane effect did not start", s.n) end
        end)
        if tune.shadow then guarded("shadow", shadow, s) end
    end
    if s.kind == "fly" then
        local p = transform(s.shell):call("get_Position"); local dx, dy, dz = p.x - s.from.x, p.y - s.from.y, p.z - s.from.z
        if dx * dx + dy * dy + dz * dz > MAX_RANGE * MAX_RANGE or time - s.firedAt > 5.0 then stop(s) end
    elseif s.kind == "ring" then
        local n = num(s.shell:call("get_hitCount")); if n == 0 or n > SPIRAL.durability then stop(s) end
    end
end

local function gone(s)                                   -- deleted by itself, or with the scene
    return not try(function() return s.shell:call("get_Valid") end) or try(function() return s.shell:call("get_isDelete") end) ~= false
end

-- 7) input. PadInput.update asks checkButton(button, flag) once per action. For V's cane action that one call gets our version of the
--    button: nothing while it is held, and a short press when it is let go unless the hold was used for the canes.
local PB, PBD, PBU = "<padButton>k__BackingField", "<padButtonDown>k__BackingField", "<padButtonUp>k__BackingField"
local TAP = 3                                            -- frames the late press lasts
local queued = nil
local b = { pad = nil, held = false, t = 0.0, used = false, tap = 0, down = false, back = -10.0 }
local function bought() return shared.skill("rochade") or shared.skill("affogato") or shared.skill("alekhine") or shared.skill("damocles") end      -- without any, B is V's as it was
sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    local st = thread.get_hook_storage(); st.pad = nil
    if not playing or not tune.enabled or shared.mirage or not bought() or (sdk.to_int64(args[4]) & 0xFFFFFFFF) ~= CANE_BUTTON or sdk.to_int64(args[2]) ~= b.pad then return end
    guarded("button", function()
        local pad, bit = sdk.to_managed_object(args[2]), sdk.to_int64(args[3]) & 0xFFFFFFFF
        local on, dn, up = pad:get_field(PB), pad:get_field(PBD), pad:get_field(PBU)
        local raw = on & bit ~= 0
        if raw and not b.held and shared.his(on) then b.his = true end      -- Nightmare's, from this press to its end
        if b.his then b.held, b.tap, b.down, b.his = false, 0, raw, raw; return end
        if raw and not b.held then b.t, b.used, b.ring, b.tap, b.fresh = 0.0, false, ring ~= nil, 0, true end
        if b.held and not raw then b.released = true; if not b.used then b.tap = TAP end end
        b.held = raw
        local now = b.tap > 0; if now then b.tap = b.tap - 1 end
        st.pad, st.on, st.dn, st.up = pad, on, dn, up
        pad:set_field(PB, now and on | bit or on & ~bit)
        pad:set_field(PBD, now and not b.down and dn | bit or dn & ~bit)
        pad:set_field(PBU, b.down and not now and up | bit or up & ~bit)
        b.down = now
    end)
end, function(r)
    local st = thread.get_hook_storage()
    if st.pad then st.pad:set_field(PB, st.on); st.pad:set_field(PBD, st.dn); st.pad:set_field(PBU, st.up); st.pad = nil end
    return r
end)
local function stickSide(v, pad)                         -- lock-on held: "back" or "forward", by the test of the game's own commands (within 45 degrees)
    if not v:call("get_isLockOn") then return nil end
    return pad:call("isFrontInput", 45.0) and "forward" or pad:call("isBackInput", 45.0) and lockTarget(v) and "back" or nil
end
local COMMAND = 0.5                                      -- back, then forward: how long the back still counts when the button goes down
local function input(v, dt)
    local pad = v:call("get_padInput"); b.pad = pad and pad:get_address(); if not pad then return end
    local side = stickSide(v, pad); if side == "back" then b.back = time end
    if b.fresh then b.fresh = false; b.side = side end
    if b.released then
        b.released = false
        if b.used and b.ring and ring and ring.state == "stopped" then queued = "spiral" end
    elseif b.held and not b.used and not b.refused then
        local now = b.t < HOLD; b.t = b.t + dt; now = now and b.t >= HOLD         -- the one moment that decides
        local to = now and (side or b.side) or b.t >= HOLD and side == "back" and "back" or nil
        if to and not shared.skill(to == "back" and "affogato" or time - b.back < COMMAND + b.t and lockTarget(v) and "damocles" or "alekhine") then return      -- not bought: let go, it is V's own attack
        elseif to == "back" and not storm then queued = "storm"
        elseif to == "forward" and time - b.back < COMMAND + b.t and lockTarget(v) then if not rain then queued = "rain" end
        elseif to == "forward" then if not blister then queued = "blister" end
        elseif not b.ring and not ring and b.t >= SPIRAL.create and shared.skill("rochade") then queued = "spiral"
        elseif b.ring and ring and ring.state == "turn" and b.t >= SPIRAL.charge then queued = "spiral" end
    end
    if not b.held then b.refused = false end
end
local function reset() for _, s in ipairs(canes) do try(stop, s); dropLook(s) end; canes, flying, finishing, ring, storm, blister, rain = {}, {}, {}, nil, nil, nil, nil; tinted = {} end
re.on_application_entry("UpdateBehavior", function()
    local v = try(getV); playing = v ~= nil
    if not v then if #canes > 0 then reset() end; return end
    if not tune.enabled or shared.mirage or shared.aboard(v) then         -- B is V's own again
        if #canes > 0 then reset() end
        b.held, b.tap, b.released = false, 0, false; return
    end
    guarded("load", load)
    local p = try(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end) == true
        or try(function() return v:call("get_GameObject"):call("get_UpdateSelf") end) == false
    if p ~= paused then paused = p; if p then b.held, b.tap, b.released = false, 0, false end end
    if paused then return end                            -- V's last frame time would go on counting
    local dt = math.min(num(try(function() return v:call("get_deltaSec") end)), 0.05); time = time + dt
    guarded("input", input, v, dt)
    if queued then
        local what = queued; queued = nil
        if what == "storm" then
            if not guarded("storm start", stormStart, v) then storm = nil; each("storm", stop) end
            if storm then b.used = b.held else b.refused = true end
        elseif what == "blister" then
            if not guarded("blister start", blisterStart, v) then blister = nil; each("blister", stop) end
            if blister then b.used = b.held else b.refused = true end
        elseif what == "rain" then
            if not guarded("rain start", rainStart, v) then rain = nil; each("rain", stop) end
            if rain then b.used = b.held else b.refused = true end
        elseif not ring then
            if not guarded("start", ringStart, v) then ring = nil end
            if ring then b.used = b.held else b.refused = true end       -- no DT: the button stays V's attack
        elseif ring.state == "turn" then guarded("stop", ringStop, v); b.used = b.held
        elseif ring.state == "stopped" then ring.state, ring.wait = "fire", SPIRAL.wait end
    end
    if ring then guarded("ring", ringUpdate, v, dt) end
    if storm then guarded("storm", stormUpdate, v, dt, b.held) end
    if blister then guarded("blister", blisterUpdate, v, dt, b.held) end
    if rain then guarded("rain", rainUpdate, v, dt, b.held) end
    for i = #canes, 1, -1 do
        local s = canes[i]; guarded("strikes", strikes, s)
        if gone(s) then
            if s.hc then flying[s.hc] = nil end
            if s.go then tinted[s.go] = nil end
            dropLook(s); table.remove(canes, i)
        else guarded("drive " .. s.kind, drive, s); guarded("place", place, s) end
    end
end)
re.on_application_entry("LateUpdateBehavior", function() if paused then return end; for _, s in ipairs(canes) do pcall(place, s); guarded("strikes", strikes, s) end end)
re.on_script_reset(function() pcall(reset) end)
return function()                                        -- the menu
    local changed = false
    local function keep(k, c, x) if c then tune[k] = x; changed = true end end
    if not imgui.tree_node("Summoned canes") then return end
    local c, x = imgui.checkbox("Summoned canes on hold", tune.enabled); keep("enabled", c, x)
    local names = {}; for i, e in ipairs(COLOURS) do names[i] = e[1] end
    keep("colour", imgui.combo("Colour", tune.colour, names))
    if tune.colour == CUSTOM then
        c, x = imgui.color_edit3("Custom colour", Vector3f.new(tune.r, tune.g, tune.b))
        if c then tune.r, tune.g, tune.b = x.x, x.y, x.z; changed = true end
    end
    keep("size", imgui.slider_float("Cane size", tune.size, 0.5, 2.0, "%.2f"))
    keep("line", imgui.slider_int("Blistering: canes per line", tune.line, 2, 4))
    keep("rain", imgui.slider_int("Heavy Rain: canes", tune.rain, 6, 24))
    keep("shadow", imgui.checkbox("Cane shadows", tune.shadow))
    keep("rumble", imgui.checkbox("Rumble", tune.rumble))
    imgui.text("Changes show on the next summon.")
    if changed then save() end
    imgui.tree_pop()
end
