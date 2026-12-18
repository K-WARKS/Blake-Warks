-- Unlimited Blake Works combat probe: Vergil's sword formations for V, run by Vergil's own sword shell, looking like Royal Fork's cane.
-- TEMPORARY. Logs [UBWP] lines to re2_framework_log.txt. Needs ubw_cane_body/cut.efx (build/build_cane_efx.py).
-- v0.3.0-probe
--
-- Spiral: hold V's cane button (B) 0.6 s: seven canes circle V. Hold it again: after 1.2 s they stop; let go: they fly out.
-- Storm:  lock-on + stick away from the enemy + hold B 0.3 s: seven canes circle the enemy, stop, and stab it once B is let go.
-- V's own cane attack comes when the button is let go, and not at all if the hold was used for the canes.
-- D-pad right: Spiral without the holding (summon, stop, fire). D-pad up: DT +3000 (test only).
-- The ring weakens but never finishes. A fired cane is a stab: puncture on contact, Royal Fork's finish on a weakened enemy.
--
-- What is Vergil's: the shell (shl08_000_summonedsword: state machine, colliders, trail, aura, hit effects, sounds) and the numbers and
-- steps of PlayerVergilPL.SpiralSwordsController / StormSwordsController, rebuilt in section 5. What is ours: the owner (V), the look, the damage, the finish.
local SWORD = "Prefab/Character/Player/Shell/shl08_000_summonedsword.pfb"
local DIR = "VFX/EffectEditer/EFD_Player/EFD_pl0200/"
local BODY = { id = 100, path = DIR .. "ubw_cane_body.efx", follow = true }
local CUT  = { id = 104, path = DIR .. "ubw_cane_cut.efx" }
local CANE_MESH, CANE_MDF = "Character/Weapon/wp02_000/wp02_000.mesh", "Character/Weapon/wp02_000/wp02_000.mdf2"   -- for the shadow
local HANDLE = -0.2                                      -- the cane's handle relative to the shell, as in ubw_cane_body
local SND = { summon = 0x5ead205f, charged = 0x2f059875, fire = 0x789f88d, over = 0x1e37e31,     -- all in the shell's own sound container
              storm = 0x615eb4ce, stormFire = 0x212a617f }
local SND_EXECUTE = 3528059392                           -- V's SND_MOT_PL0200_ALL_FINISH_PRE_FX
local CANE_BUTTON = 0x1000                               -- app.PadInput.Special0, B by default
local PAD = { [8] = "step", [1] = "dt" }                 -- via.hid.GamePadButton LRight, LUp
local NODIE_DYING = 0x4000001                            -- AttackFlag NoDie | DyingEnable
local NUM, LEVEL = 7, 2                                  -- canes; Vergil's concentration level, 0-2
-- VergilPLParameter.SummonedSwordParameter (pl0800.scn)
local SPIRAL = { create = 0.6, charge = 1.2, cost = 1000.0, radius = 1.0, speed = 360.0, tilt = 2.5, tiltSpeed = 180.0, height = 1.2,
                 size = 0.7, life = 30.0, arm = 1.0, durability = 7, wait = 0.2 }
local FIRE = { SpeedForwardMove = 200.0 / 60, SpeedBackwardMove = 5.0 / 60, FrameBackwardMove = 0.1 * 60, FrameAfterStick = 0.1 * 60 }
local STORM = { create = 0.3, cost = 1000.0, radius = 1.5, speed = 540.0, tilt = 2.5, tiltSpeed = 180.0, size = 0.7, turn = 0.5, brake = 0.15, wait = 0.1 }
local MAX_RANGE = 32.0
local RATE = { ring = 1.14, fly = 0.5 }                  -- damage against Vergil's
local tune = { size = 1.0, shadow = true }

local time, playing, paused = 0.0, false, false          -- V's own time (follows slow motion); is V the player?
local function L(fmt, ...) log.info(string.format("[UBWP] t=%.2f " .. fmt, time, ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok
end
local function name(c) return tostring(try(function() return c:call("get_GameObject"):call("get_Name") end) or "?") end
local function num(x) return type(x) == "number" and x or 0 end
local function vec(p) return p and string.format("(%.2f %.2f %.2f)", p.x, p.y, p.z) or "?" end
local function getV()
    local pm = sdk.get_managed_singleton("app.PlayerManager"); local p = pm and pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerV" then return p end
end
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

-- 2) our hits: half of Vergil's damage, and an enemy is weakened instead of killed
local canes, flying, count = {}, {}, 0                   -- live shells; the same by the address of their HitController
local function hp(t) return num(try(function() return t:call("get_hitPoint") end)) end
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    local st = thread.get_hook_storage(); st.s, st.aud = nil, nil
    try(function()
        local di = sdk.to_managed_object(args[3])
        local s = flying[di:call("get_AttackHitController"):get_address()]; if not s then return end
        local t, aud, p = sdk.to_managed_object(args[2]), di:call("get_AttackUserData"), di:call("get_Position")
        local dying, raw = t:call("isStateDying"), num(di:get_field("Damage"))
        di:set_field("Damage", dying and 0.0 or raw * (RATE[s.kind] or 0.5))
        if dying then di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end    -- don't knock it out of that state
        st.s, st.t, st.di, st.raw, st.hp, st.flag = s, t, di, raw, hp(t), num(aud:get_field("AttackFlag"))
        aud:set_field("AttackFlag", st.flag | NODIE_DYING); st.aud = aud
        s.hits[#s.hits + 1] = { pos = Vector3f.new(p.x, p.y, p.z), target = t:add_ref(), dying = dying }
    end)
end, function(r)
    local st = thread.get_hook_storage()
    if st.aud then
        try(function() st.aud:set_field("AttackFlag", st.flag) end)
        L("cane#%d (%s) hit %s: Vergil's %.1f, damage %.1f, hp %.0f -> %.0f, weakened=%s", st.s.n, st.s.kind, name(st.t), st.raw,
            num(st.di:get_field("Damage")), st.hp, hp(st.t), tostring(try(function() return st.t:call("isStateDying") end)))
    end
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
local function playAt(shell, e, pos, rot)                -- left where it is, not following the shell
    local oem = oemWith(shell, e); if not oem then return end
    local id = sdk.create_instance("via.effect.script.EffectID"):add_ref(); id:call(".ctor(System.UInt32, System.UInt32)", 0, e.id)
    oem:call("requestEffect(via.effect.script.EffectID, via.vec3, via.Quaternion, via.GameObject, System.String)", id, pos, rot, nil, nil)
end
local soundsChecked = false
local function sound(s, id, go)                          -- from the shell's container; played on another object when that has to outlive it
    local wc = component(s.shell, "via.wwise.WwiseContainer"); if not wc then L("no sound container"); return end
    if not soundsChecked then soundsChecked = true
        for n, i in pairs(SND) do L("sound %s exists=%s", n, tostring(try(function() return wc:call("exists(System.UInt32)", i) end))) end
    end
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
local prefab = nil                                       -- Vergil's sword, loaded once V is the player
local function load()
    if not prefab then
        prefab = sdk.create_instance("via.Prefab"):add_ref(); prefab:call(".ctor"); prefab:call("set_Path", SWORD); prefab:call("set_Standby", true)
        L("loading %s", SWORD)
    end
    return prefab:call("get_Ready")
end
local function create(v, what, pos, rot, kind)
    local sh = sdk.get_managed_singleton("app.ShellManager"):call(CREATE, what, pos, rot, v, 0, 0, nil); if not sh then return nil end
    count = count + 1
    local s = { shell = sh:add_ref(), n = count, born = time, v = v, kind = kind, pos = pos, rot = rot, hits = {} }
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
    tr:call("set_LocalPosition", Vector3f.new(0, 0, HANDLE / SPIRAL.size)); tr:call("set_LocalRotation", Quaternion.new(1, 0, 0, 0))
    local k = tune.size / SPIRAL.size; tr:call("set_LocalScale", Vector3f.new(k, k, k))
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
    s.shell:call("finish", true); dropLook(s)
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
    L("cane#%d finishes %s", s.n, name(h.target))
end

-- 5) the formations
local ring = nil                                         -- Spiral: { t, turn, state = "turn" | "stopped" | "fire" }
local storm = nil                                        -- Storm: { t, turn, rate, state = "turn" | "brake" | "hold" | "fire", centre, lock }
local function place(s)                                  -- on a circle around V (pointing out) or the enemy (pointing in), slightly tilted
    local f, n = nil, nil
    if s.kind == "ring" then f, n = ring, SPIRAL elseif s.kind == "storm" then f, n = storm, STORM end
    if not f then return end
    local c = f.centre
    if f == ring then local p = transform(s.v):call("get_Position"); c = Vector3f.new(p.x, p.y + SPIRAL.height, p.z) end
    local a, phi = s.angle + math.rad(n.speed) * f.turn, math.rad(n.tiltSpeed) * f.turn
    local x, y, z = math.sin(a), math.tan(math.rad(n.tilt) * f.rate) * math.sin(a - phi), math.cos(a)
    local k = f == ring and 1 or -1
    s.dir = Vector3f.new(x * k, y * k, z * k); s.rot = look(x * k, y * k, z * k)
    s.pos = Vector3f.new(c.x + x * n.radius, c.y + y * n.radius, c.z + z * n.radius)
    local tr = transform(s.shell); tr:call("set_Position", s.pos); tr:call("set_Rotation", s.rot)
end
local function each(kind, f) for _, s in ipairs(canes) do if s.kind == kind then f(s) end end end
local function summon(v, kind, n, setup)                 -- the shells of one formation; the first one, or nil without DT
    if not load() then L("%s: the sword shell is still loading", kind); return nil end
    local gauge = num(v:call("get_devilTriggerGauge"))
    if gauge < n.cost then L("%s: DT %.0f is not enough", kind, gauge); return nil end
    v:call("addDevilTriggerGauge", -n.cost, 1, false)
    local p = transform(v):call("get_Position")
    for i = 1, NUM do
        local s = create(v, prefab, Vector3f.new(p.x, p.y + SPIRAL.height, p.z), look(0, 0, 1), kind); if not s then error("no shell") end
        s.angle = 2 * math.pi * (i - 1) / NUM
        transform(s.shell):call("set_LocalScale", Vector3f.new(n.size, n.size, n.size))
        set(s, "uint", "SkillLevel", LEVEL); set(s, "float", "MaxRange", MAX_RANGE); setup(s)
    end
    L("%s: %d canes, DT %.0f -> %.0f", kind, NUM, gauge, num(v:call("get_devilTriggerGauge")))
    return canes[#canes - NUM + 1]
end
local function launch(kind, snd)                         -- SummonedSwordPLShell.fire: pulled back 5 m/s for 0.1 s, then 200 m/s along its own direction
    each(kind, function(s)
        s.kind, s.firedAt, s.from, s.hits = "fly", time, s.pos, {}
        s.shell:set_field("IsDamageReflect", true); s.shell:set_field("IsStartMove", true)
        for k, x in pairs(FIRE) do set(s, "float", k, x) end
        set(s, "boolean", "IsPrepareFire", true); sound(s, snd)
    end)
    L("%s: fired", kind)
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
    L("Spiral: stopped, let go to fire")
end
local function ringUpdate(v, dt)
    local left = 0; each("ring", function() left = left + 1 end)
    if left == 0 then L("Spiral: no canes left after %.1f s", ring.t); ring = nil; return end
    if ring.state == "turn" then
        ring.t, ring.turn = ring.t + dt, ring.turn + dt
        if ring.t > SPIRAL.life then
            L("Spiral: over, %d canes left", left)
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
        else L("Storm: the enemy is gone"); each("storm", function(s) stop(s) end) end
        storm = nil
    end
end

-- 6) per frame
local function strikes(s)                                -- a fired cane's hits, read before its shell is gone
    local hits = s.hits; s.hits = {}
    if s.kind ~= "fly" then return end
    for _, h in ipairs(hits) do
        guarded("puncture", playAt, s.shell, CUT, h.pos, s.rot)
        if h.dying then execute(s, h); try(stop, s); return end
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
    if node ~= s.node then
        s.node = node; if s.storm or s.kind == "storm" then s.storm = true; L("cane#%d (%s) node %s at %s", s.n, s.kind, node, vec(transform(s.shell):call("get_Position"))) end
    end
    local mesh = component(s.shell, "via.render.Mesh")   -- Vergil's sword: there for the effects' bones, not to be seen
    if mesh then mesh:call("set_DrawDefault", false); mesh:call("set_DrawShadowCast", false) end
    if not s.looked and node ~= "" and node ~= "nil" then
        s.looked = true
        guarded("look", function()
            local oem = oemWith(s.shell, BODY); if not oem then s.looked = false; return end
            s.fx = oem:call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 0, BODY.id, -1)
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
local lastPad, queued = 0, nil
local b = { pad = nil, held = false, t = 0.0, used = false, tap = 0, down = false }
sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    local st = thread.get_hook_storage(); st.pad = nil
    if not playing or (sdk.to_int64(args[4]) & 0xFFFFFFFF) ~= CANE_BUTTON or sdk.to_int64(args[2]) ~= b.pad then return end
    guarded("button", function()
        local pad, bit = sdk.to_managed_object(args[2]), sdk.to_int64(args[3]) & 0xFFFFFFFF
        local on, dn, up = pad:get_field(PB), pad:get_field(PBD), pad:get_field(PBU)
        local raw = on & bit ~= 0
        if raw and not b.held then b.t, b.used, b.ring, b.tap = 0.0, false, ring ~= nil, 0 end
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
local function stickBack(v, pad)                         -- lock-on held and the stick away from the enemy, as seen on the screen
    if not v:call("get_isLockOn") then return false end
    local lock, e = lockTarget(v); if not lock then return false end
    local ax = pad:get_field("<axisRaw_L>k__BackingField"); if ax.x * ax.x + ax.y * ax.y < 0.25 then return false end
    local cam = transform(sdk.get_primary_camera()); local z, x = cam:call("get_AxisZ"), cam:call("get_AxisX")     -- it looks along -Z
    local wx, wz = x.x * ax.x - z.x * ax.y, x.z * ax.x - z.z * ax.y
    local p = transform(v):call("get_Position"); local ex, ez = e.x - p.x, e.z - p.z
    local c = (wx * ex + wz * ez) / math.max(math.sqrt((wx * wx + wz * wz) * (ex * ex + ez * ez)), 0.0001)
    return c < -0.7, c                                   -- within 45 degrees of straight back
end
local function input(v, dt)
    local pad = v:call("get_padInput"); b.pad = pad and pad:get_address(); if not pad then return end
    local dpad = num(pad:get_field(PB)) & 15
    for bit, what in pairs(PAD) do if dpad & ~lastPad & bit ~= 0 then queued = what end end
    lastPad = dpad
    if b.released then
        b.released = false
        if b.used and b.ring and ring and ring.state == "stopped" then queued = "step" end
    elseif b.held and not b.used then
        b.t = b.t + dt
        local back, c = false, nil
        if not storm and not b.refused and b.t >= STORM.create then back, c = stickBack(v, pad) end
        if back then
            queued = "storm"; L("Storm input: cosine %.2f, command type 0x%x", c, num(v:call("get_commandType")))
        elseif not b.ring and not ring and not b.refused and b.t >= SPIRAL.create then queued = "step"
        elseif b.ring and ring and ring.state == "turn" and b.t >= SPIRAL.charge then queued = "step" end
    end
    if not b.held then b.refused = false end
end
local function reset() for _, s in ipairs(canes) do try(stop, s); dropLook(s) end; canes, flying, finishing, ring, storm = {}, {}, {}, nil, nil end
re.on_application_entry("UpdateBehavior", function()
    local v = try(getV); playing = v ~= nil
    if not v then if #canes > 0 then reset() end; return end
    guarded("load", load)
    local p = try(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end) == true
        or try(function() return v:call("get_GameObject"):call("get_UpdateSelf") end) == false
    if p ~= paused then paused = p; L("pause %s", tostring(p)); if p then b.held, b.tap, b.released = false, 0, false end end
    if paused then return end                            -- V's last frame time would go on counting
    local dt = math.min(num(try(function() return v:call("get_deltaSec") end)), 0.05); time = time + dt
    guarded("input", input, v, dt)
    if queued then
        local what = queued; queued = nil
        if what == "dt" then guarded("dt", function() v:call("addDevilTriggerGauge", 3000.0, 1, true) end)
        elseif what == "storm" then
            if not guarded("storm start", stormStart, v) then storm = nil end
            if storm then b.used = b.held else b.refused = true end
        elseif not ring then
            if not guarded("start", ringStart, v) then ring = nil end
            if ring then b.used = b.held else b.refused = true end       -- no DT: the button stays V's attack
        elseif ring.state == "turn" then guarded("stop", ringStop, v); b.used = b.held
        elseif ring.state == "stopped" then ring.state, ring.wait = "fire", SPIRAL.wait end
    end
    if ring then guarded("ring", ringUpdate, v, dt) end
    if storm then guarded("storm", stormUpdate, v, dt, b.held) end
    for i = #canes, 1, -1 do
        local s = canes[i]; guarded("strikes", strikes, s)
        if gone(s) then
            if s.hc then flying[s.hc] = nil end
            dropLook(s); table.remove(canes, i)
        else guarded("drive " .. s.kind, drive, s); guarded("place", place, s) end
    end
end)
re.on_application_entry("LateUpdateBehavior", function() if paused then return end; for _, s in ipairs(canes) do pcall(place, s); guarded("strikes", strikes, s) end end)
re.on_script_reset(function() pcall(reset) end)
re.on_draw_ui(function()
    if imgui.tree_node("UBW combat probe") then
        imgui.text(string.format("Spiral: %s, Storm: %s, %d shells", ring and ring.state or "none", storm and storm.state or "none", #canes))
        if imgui.button("Summon / stop / fire") then queued = "step" end
        if imgui.button("DT +3000") then queued = "dt" end
        local c
        c, tune.size = imgui.slider_float("Cane size (next summon)", tune.size, 0.5, 2.0)
        c, tune.shadow = imgui.checkbox("Cane shadows (next summon)", tune.shadow)
        imgui.tree_pop()
    end
end)
L("combat probe v0.3.0 loaded")
