-- Unlimited Blake Works combat probe: Spiral Canes, Vergil's Spiral Swords with Royal Fork's cane (shl0200_flash).
-- TEMPORARY. Logs [UBWP] lines to re2_framework_log.txt. Needs ubw_cane_00/aura/hit/cut.efx (build/build_cane_efx.py).
-- v0.1.0-probe
--
-- Hold V's cane button (B): the canes circle V. Hold it again for 1.2 s and release: they fly outwards.
-- D-pad right does either at once (test trigger). D-pad up refills the DT gauge by 3000 (test only).
-- Healthy enemy: damage that weakens but can't kill. Weakened enemy: the cane that touches it does Royal Fork's finish.
--
-- Numbers are Vergil's (pl0800.scn, shl08_000_summonedsword.rcol), damage at 75 %.
-- Notes. The shell draws nothing in flight, so the script plays the cane effects on it, and it moves the shell itself.
-- The hit collider is the shell's own request set 3 (a 1 m sphere 0.5 m ahead of the shell), registered every frame; the
-- enemy's hit history lets the same shell hit again after 15 frames. While our hit is processed, its attack data carries
-- the numbers below plus NoDie + DyingEnable.
local DIR = "VFX/EffectEditer/EFD_Player/EFD_pl0200/"
local BACK = 0.35                                        -- the shell sits this far behind the handle, so its sphere covers the cane
local TIP = 1.017 + BACK                                 -- from the shell to the cane's tip, which is the origin of 00 and aura
local CANE = { id = 100, path = DIR .. "ubw_cane_00.efx", z = TIP }
local AURA = { id = 103, path = DIR .. "ubw_cane_aura.efx", z = TIP }
local HIT  = { id = 102, path = DIR .. "ubw_cane_hit.efx" }              -- puncture + stuck cane
local CUT  = { id = 104, path = DIR .. "ubw_cane_cut.efx" }              -- puncture only
local LOOK = { CANE, AURA }
local SND = { execute = 3528059392,                      -- SND_MOT_PL0200_ALL_FINISH_PRE_FX: the long one, only for the finish
              summon  = 3344017981,                      -- SND_MOT_PL0200_ALL_FINISH_SHELL_LAUNCH_AROUND
              launch  = 2364553944,                      -- SND_MOT_PL0200_ALL_FINISH_SHELL_LAUNCH
              hit     = 2788081891 }                     -- SND_DF_PL0200_ALL_FINISH_SHELL_HIT
local CANE_BUTTON = 0x1000                               -- PadInput.buttonOnFlags: GameAction Special0, B by default
local PAD = { [8] = "spiral", [1] = "dt" }               -- via.hid.GamePadButton LRight, LUp
local COLLIDER, RATE = 3, 0.75
local NODIE_DYING = 0x4000001                            -- AttackFlag NoDie | DyingEnable
local SPIRAL = { create = 0.6, charge = 1.2, cost = 1000.0, speed = 360.0, tilt = 2.5, tiltSpeed = 180.0, height = 1.2,
                 life = 30.0, arm = 1.0, durability = 7, wait = 0.2, flight = 60.0, range = 0.6, stuck = 0.6 }
local function orbit(v) return { DamageValue = v * RATE, DmgReactionValue = 1.0, SubReactionBelowThreshold = 0.0, DamageTypeLean = 0,
    DamageTypeBlown = -1, StylishPoint = 10.0, StylishTime = 300.0, AttackFlag = 0x80100000000 | NODIE_DYING } end
local function fired(v, react, sub) return { DamageValue = v * RATE, DmgReactionValue = react, SubReactionBelowThreshold = sub, DamageTypeLean = 4,
    DamageTypeBlown = 4, StylishPoint = 100.0, StylishTime = 150.0, AttackFlag = 0x11000000 | NODIE_DYING } end
local LEVEL = { { num = 4, orbit = orbit(7.5),  fire = fired(50.0, 50.0, 0.0) },
                { num = 6, orbit = orbit(8.5),  fire = fired(100.0, 200.0, 150.0) },
                { num = 8, orbit = orbit(8.15), fire = fired(150.0, 400.0, 350.0) } }
local tune = { level = 3, radius = 0.85 }                -- radius: V to the cane's handle (Vergil: 1.0, with shorter swords)

local time = 0.0                                         -- V's own time: stops in pause, follows slow motion
local function L(fmt, ...) log.info(string.format("[UBWP] t=%.2f " .. fmt, time, ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local function goName(go) return tostring(try(function() return go:call("get_Name") end) or "?") end
local function compName(c) return goName(try(function() return c:call("get_GameObject") end)) end
local function num(x) return type(x) == "number" and x or 0 end
local function vec(p) return p and string.format("(%.2f %.2f %.2f)", p.x, p.y, p.z) or "?" end

-- 1) shells: every live one of ours, and those that can hit right now by the address of their HitController
local canes, flying, count = {}, {}, 0
local flashPrefab, blocked = nil, false
for _, m in ipairs(sdk.find_type_definition("app.ShellManager"):get_methods()) do
    local np = m:get_num_params()
    if m:get_name() == "createShell" and np >= 6 and not flashPrefab then    -- only a fallback: the prefab comes from V's skill data
        sdk.hook(m, function(args)
            if flashPrefab then return end
            try(function()
                local p = sdk.to_managed_object(args[3])
                if tostring(p:call("get_Path")):find("shl0200_flash", 1, true) then flashPrefab = p:add_ref() end
            end)
        end, function(r) return r end)
    end
end
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("actionRoyalFork"), function() blocked = true; L("Royal Fork") end, function(r) return r end)

-- 2) our hits
local hc = sdk.find_type_definition("app.HitController")
local function hp(t) return num(try(function() return t:call("get_hitPoint") end)) end
sdk.hook(hc:get_method("damageProc"), function(args)
    local st = thread.get_hook_storage(); st.aud, st.old, st.s = nil, nil, nil
    try(function()
        local di = sdk.to_managed_object(args[3])
        local s = flying[di:call("get_AttackHitController"):get_address()]; if not s then return end
        local t, aud, p = sdk.to_managed_object(args[2]), di:call("get_AttackUserData"), di:call("get_Position")
        local old = {}
        for k in pairs(s.attack) do old[k] = aud:get_field(k) end
        st.s, st.t, st.di, st.aud, st.old, st.hp = s, t, di, aud, old, hp(t)
        for k, v in pairs(s.attack) do aud:set_field(k, v) end
        local dying = t:call("isStateDying")
        if dying then aud:set_field("DamageValue", 0.0); aud:set_field("DmgReactionValue", 0.0) end      -- leave it to the finish
        s.hits[#s.hits + 1] = { pos = Vector3f.new(p.x, p.y, p.z), target = t:add_ref(), dying = dying }
    end)
end, function(r)
    local st = thread.get_hook_storage()
    if st.old then
        for k, v in pairs(st.old) do try(function() st.aud:set_field(k, v) end) end
        L("cane#%d (%s) hit %s: damage %.1f, hp %.0f -> %.0f, weakened=%s", st.s.n, st.s.kind, compName(st.t), num(st.di:get_field("Damage")),
            st.hp, hp(st.t), tostring(try(function() return st.t:call("isStateDying") end)))
    end
    return r
end)

-- 3) helpers: player, geometry, effects, sounds
local function getV()
    local pm = sdk.get_managed_singleton("app.PlayerManager"); local p = pm and pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerV" then return p end
end
local CREATE = "createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"
local OEM = sdk.typeof("via.effect.script.ObjectEffectManager")
local function transform(c) return c:call("get_GameObject"):call("get_Transform") end
local function at3(p, d, k) return Vector3f.new(p.x + d.x * k, p.y + d.y * k, p.z + d.z * k) end
local function look(dx, dy, dz)                          -- rotation whose +Z points along the direction
    local yaw, pitch = math.atan(dx, dz), -math.atan(dy, math.sqrt(dx * dx + dz * dz))
    local cy, sy, cp, sp = math.cos(yaw / 2), math.sin(yaw / 2), math.cos(pitch / 2), math.sin(pitch / 2)
    return Quaternion.new(cy * cp, cy * sp, sy * cp, -sy * sp)
end
local function holder(e)
    if not e.holder then
        local r = sdk.create_resource("via.effect.EffectResource", e.path); if not r then error("effect file not found: " .. e.path) end
        e.resource = r:add_ref(); e.holder = e.resource:create_holder("via.effect.EffectResourceHolder"):add_ref()
    end
    return e.holder
end
local function oemWith(shell, e)                         -- the shell's effect manager, with our effect in its data
    local oem = shell:call("get_GameObject"):call("getComponent(System.Type)", OEM)
    local data = oem and oem:call("getStandardData", 0, -1); if not data then return nil end
    if not data:call("getElementFromID", e.id) then
        local src = data:call("getElementFromID", 0); if not src then return nil end
        local el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref()
        el:call(".ctor"); src:call("CopyTo", el)
        el:set_field("ID", e.id); el:call("setResourcesCount", 1); el:call("setResources", 0, holder(e))
        if e.z then el:set_field("Offset", Vector3f.new(0, 0, e.z)) end
        data:get_field("Elements"):call("Add", el)
    end
    return oem
end
local function play(shell, e)
    local oem = oemWith(shell, e)
    return oem ~= nil and oem:call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 0, e.id, -1) ~= nil
end
local function playAt(shell, e, pos, rot)                -- left where it is, not following the shell
    local oem = oemWith(shell, e); if not oem then return end
    local id = sdk.create_instance("via.effect.script.EffectID"):add_ref()
    id:call(".ctor(System.UInt32, System.UInt32)", 0, e.id)
    oem:call("requestEffect(via.effect.script.EffectID, via.vec3, via.Quaternion, via.GameObject, System.String)", id, pos, rot, nil, nil)
end
local function stopFx(s)
    local oem = s.shell:call("get_GameObject"):call("getComponent(System.Type)", OEM)
    for _, e in ipairs(LOOK) do oem:call("killEffectFromFsm(System.UInt32, System.UInt32)", 0, e.id) end
end
local lastHit = -1
local function sound(v, id, pos)
    if id == SND.hit then if time - lastHit < 0.08 then return end; lastHit = time end
    local wc = v:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.wwise.WwiseContainer"))
    if wc then wc:call("trigger(System.UInt32, via.vec3)", id, pos) end
end

-- 4) one cane
local function create(v, pos, rot, kind)
    local info = v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("Flash")
    local sh = sdk.get_managed_singleton("app.ShellManager"):call(CREATE, info:get_field("Shell") or flashPrefab, pos, rot, v, 0, 0, nil)
    if not sh then return nil end
    count = count + 1
    local s = { shell = sh:add_ref(), n = count, born = time, v = v, kind = kind, pos = pos, rot = rot, tries = 0, moved = 0, hits = {} }
    canes[#canes + 1] = s
    return s
end
local function harmless(s) if s.hc then flying[s.hc] = nil; s.hc = nil end end
local function remove(s)
    harmless(s); s.kind = "over"; try(stopFx, s); try(function() s.shell:call("setAction", "Delete", 0, false) end)
end
local function workOf(t) return try(function() return t:call("get_cachedGameModel"):call("get_cachedLockOnTarget"):call("get_work") end) end
local function centreOf(w) return w and try(function() return w:call("get_LockOnPos") end) end
local finishing = {}                                     -- enemies that already have their finish, by address: when
local function strike(s, h)                              -- one hit of one cane; true when the cane is used up
    local key = h.target:get_address()
    local work = h.dying and workOf(h.target)
    local centre = centreOf(work)
    if centre then
        if time - (finishing[key] or -10) < 3.0 then return false end        -- another cane is on it
        finishing[key] = time
        local f = create(s.v, at3(centre, s.dir, -1.0), s.rot, "finish")     -- as the game does it: a shell with the enemy as its target
        if f then f.shell:call("get_lockonTarget"):call("set_target", work); sound(s.v, SND.execute, centre) end
        L("cane#%d finishes %s", s.n, compName(h.target))
        return true
    end
    sound(s.v, SND.hit, h.pos)
    if s.kind == "ring" then
        s.left = s.left - 1
        playAt(s.shell, CUT, h.pos, s.rot)
        if s.left <= 0 then L("cane#%d worn out", s.n) end
        return s.left <= 0
    end
    s.kind, s.hitAt, s.pos = "stuck", time, h.pos; harmless(s); stopFx(s)
    local w = workOf(h.target); local c = centreOf(w)
    if c then s.work, s.offset = w:add_ref(), Vector3f.new(h.pos.x - c.x, h.pos.y - c.y, h.pos.z - c.z) end
    transform(s.shell):call("set_Position", s.pos); play(s.shell, HIT)
    return false
end
local function arm(s, attack)
    s.attack = attack
    if not s.hc then s.hc = s.shell:call("get_cachedHitController"):get_address(); flying[s.hc] = s end
    s.shell:call("registRequestCollider", COLLIDER)
end

-- 5) the ring
local ring = nil                                         -- { canes, level, t, state = "turn" | "fire" }
local function ringPlace(s)                              -- handle radius + 1.2 m up, the whole circle tilted by 2.5 degrees
    local p = transform(s.v):call("get_Position")
    local a, phi = s.angle + math.rad(SPIRAL.speed) * ring.t, math.rad(SPIRAL.tiltSpeed) * ring.t
    local r, y = tune.radius - BACK, math.tan(math.rad(SPIRAL.tilt)) * math.sin(a - phi)
    s.dir = Vector3f.new(math.sin(a), y, math.cos(a))
    s.pos, s.rot = Vector3f.new(p.x + s.dir.x * r, p.y + SPIRAL.height + y * r, p.z + s.dir.z * r), look(s.dir.x, y, s.dir.z)
end
local function ringStart(v)
    local gauge = num(v:call("get_devilTriggerGauge"))
    if gauge < SPIRAL.cost then L("Spiral: DT %.0f is not enough", gauge); return end
    v:call("addDevilTriggerGauge", -SPIRAL.cost, 1, false)
    local level = LEVEL[tune.level]; ring = { t = 0.0, level = level, state = "turn" }
    local p = transform(v):call("get_Position")
    for i = 1, level.num do
        local s = create(v, Vector3f.new(p.x, p.y + SPIRAL.height, p.z), look(0, 0, 1), "ring")
        if s then s.angle, s.left = 2 * math.pi * (i - 1) / level.num, SPIRAL.durability; ringPlace(s) end
    end
    sound(v, SND.summon, p)
    L("Spiral: %d canes, DT %.0f -> %.0f", level.num, gauge, num(v:call("get_devilTriggerGauge")))
end
local function ringFire(v)
    ring.state, ring.fireAt = "fire", ring.t + SPIRAL.wait; L("Spiral: fire")
end
local function ringUpdate(v, dt)
    ring.t = ring.t + dt
    local left = 0
    for _, s in ipairs(canes) do if s.kind == "ring" then left = left + 1 end end
    if left == 0 then L("Spiral: no canes left after %.1f s", ring.t); ring = nil; return end
    if ring.t > SPIRAL.life then
        L("Spiral: over after %.0f s, %d canes left", ring.t, left)
        for _, s in ipairs(canes) do if s.kind == "ring" then remove(s) end end
        ring = nil
    elseif ring.state == "fire" and ring.t >= ring.fireAt then
        for _, s in ipairs(canes) do
            if s.kind == "ring" then s.kind, s.firedAt, s.attack, s.hits = "fly", time, ring.level.fire, {} end
        end
        sound(v, SND.launch, transform(v):call("get_Position")); ring = nil
    end
end

-- 6) per frame
local function drive(s, dt)
    local node = tostring(s.shell:call("get_cachedFSM2"):call("getCurrentNodeName", 0))
    if node == "" or node == "nil" or s.kind == "over" then return end       -- not awake yet / being deleted
    local age = time - s.born
    if s.kind == "finish" then                           -- the game's own timing: 0.9 s after the spawn
        if age > 0.9 and not s.finished then s.finished = true; s.shell:call("setAction", "Finish", 0, false) end
        return
    end
    if not s.fx and s.tries < 10 then
        s.tries, s.fx = s.tries + 1, true
        for _, e in ipairs(LOOK) do s.fx = play(s.shell, e) and s.fx end
        if not s.fx and s.tries == 10 then L("cane#%d: effects did not start", s.n) end
    end
    local hits = s.hits; s.hits = {}
    for _, h in ipairs(hits) do
        if s.kind == "ring" or s.kind == "fly" then if strike(s, h) then remove(s); return end end
    end
    if s.kind == "ring" and ring then
        ringPlace(s)
        if age > SPIRAL.arm then arm(s, ring.level.orbit) end
    elseif s.kind == "fly" then
        if node:find("Dummy.Action", 1, true) then harmless(s); stopFx(s); s.kind = "ground"; return end     -- the FSM stuck it in the ground
        s.pos = at3(s.pos, s.dir, SPIRAL.flight * dt); arm(s, s.attack)
        if time - s.firedAt > SPIRAL.range then remove(s); return end
    elseif s.kind == "stuck" then
        local c = centreOf(s.work); if c then s.pos = at3(c, s.offset, 1) end
        if time - s.hitAt > SPIRAL.stuck then remove(s); return end
    end
    if s.kind ~= "ground" and (time - s.moved > 0.8 or (s.kind == "ring" and node:find("Dummy.Action", 1, true))) then
        s.moved = time; s.shell:call("setAction", "Move", 0, false)          -- keep the FSM out of its 60-frame end
    end
end
local function place(s)                                  -- after the shell's own movement
    if s.kind == "ring" and ring then ringPlace(s) end
    if s.kind == "ring" or s.kind == "fly" or s.kind == "stuck" then
        local tr = transform(s.shell); tr:call("set_Position", s.pos); tr:call("set_Rotation", s.rot)
    end
end

local lastPad, lastRaw, shown, queued, press = 0, 0, 0, nil, nil
local function input(v, dt)
    local pad = v:call("get_padInput"); if not pad then return end
    local raw = num(pad:get_field("<padButton>k__BackingField")); local dpad = raw & 15
    if raw ~= lastRaw and raw & 0x80 ~= 0 and shown < 6 then
        shown = shown + 1; L("B pressed: pad=0x%x action flags=0x%x", raw, num(pad:get_field("<buttonOnFlags>k__BackingField")))
    end
    lastRaw = raw
    for b, what in pairs(PAD) do if dpad & ~lastPad & b ~= 0 then queued = what end end
    lastPad = dpad
    if num(pad:get_field("<buttonOnFlags>k__BackingField")) & CANE_BUTTON ~= 0 then
        if not press then press = { t = 0.0, ring = ring ~= nil }; blocked = false end
        press.t = press.t + dt
        if blocked then press.done = true end            -- rotate the stick + B is Royal Fork
        if press.done then return end
        if not press.ring and press.t >= SPIRAL.create then press.done = true; queued = "spiral" end
        if press.ring and press.t >= SPIRAL.charge and not press.charged then press.charged = true; L("Spiral: charged, release to fire") end
    elseif press then
        if press.charged and ring and ring.state == "turn" then queued = "spiral" end
        press = nil
    end
end
local function reset() for _, s in ipairs(canes) do remove(s) end; canes, flying, finishing, ring, press = {}, {}, {}, nil, nil end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok
end
re.on_application_entry("UpdateBehavior", function()
    local v = try(getV)
    if not v then if #canes > 0 then reset() end; return end
    local dt = math.min(num(try(function() return v:call("get_deltaSec") end)), 0.05); time = time + dt
    guarded("input", input, v, dt)
    if queued then
        local what = queued; queued = nil
        if what == "dt" then guarded("dt", function() v:call("addDevilTriggerGauge", 3000.0, 1, true) end)
        elseif not ring then guarded("start", ringStart, v)
        elseif ring.state == "turn" then ringFire(v) end
    end
    if ring then guarded("ring", ringUpdate, v, dt) end
    for i = #canes, 1, -1 do
        local s = canes[i]
        if try(function() return s.shell:call("get_isDelete") end) ~= false or time - s.born > SPIRAL.life + 5 then
            harmless(s); table.remove(canes, i)
        elseif guarded("drive " .. s.kind, drive, s, dt) then guarded("place", place, s) end
    end
end)
re.on_application_entry("LateUpdateBehavior", function() for _, s in ipairs(canes) do pcall(place, s) end end)
re.on_script_reset(function() pcall(reset) end)
re.on_draw_ui(function()
    if imgui.tree_node("UBW combat probe") then
        imgui.text(string.format("Spiral: %s, %d canes alive", ring and ring.state or "none", #canes))
        if imgui.button(ring and "Fire" or "Summon Spiral") then queued = "spiral" end
        if imgui.button("DT +3000") then queued = "dt" end
        local c
        c, tune.level = imgui.slider_int("Vergil's level (4/6/8 canes)", tune.level, 1, 3)
        c, tune.radius = imgui.slider_float("Ring radius to the handle (m)", tune.radius, 0.4, 2.0)
        imgui.tree_pop()
    end
end)
L("combat probe v0.1.0 loaded")
