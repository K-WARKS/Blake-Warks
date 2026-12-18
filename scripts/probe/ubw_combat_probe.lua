-- Unlimited Blake Works combat probe: one summoned cane from Lua, built on Royal Fork's shell (shl0200_flash).
-- TEMPORARY. Logs [UBWP] lines to re2_framework_log.txt. Needs ubw_cane_00/01/hit.efx (build/build_cane_efx.py).
-- v0.0.6-probe
--
-- D-pad up:    a cane is summoned in front of V, waits a moment, then flies (at the lock-on target if there is one)
--              and hits whatever it touches. Healthy enemy: weakens, can't kill. Weakened enemy: Royal Fork's finish.
-- D-pad right: a cane hangs in front of V for 3 s, with the current look.   D-pad left: next look, same test.
-- Buttons and sliders are in the REFramework menu (Script Generated UI).
--
-- Notes. The shell draws nothing in flight, so the script plays the cane effects on it, and it moves the shell itself.
-- Without a lockonTarget the FSM sits in Dummy.Move for 60 frames (restarted here for longer). The hit collider is the
-- shell's own "Attack" set (4: 150 damage, no flags), registered every frame in flight; while such a hit is processed
-- its attack data gets NoDie + DyingEnable.
local PAD = { [1] = "fly", [8] = "hang", [4] = "next" }  -- via.hid.GamePadButton LUp, LRight, LLeft
local DIR = "VFX/EffectEditer/EFD_Player/"
local CANE  = { id = 100, path = DIR .. "EFD_pl0200/ubw_cane_00.efx" }
local GLOW  = { id = 101, path = DIR .. "EFD_pl0200/ubw_cane_01.efx" }
local HIT   = { id = 102, path = DIR .. "EFD_pl0200/ubw_cane_hit.efx" }
local AURA  = { id = 103, path = DIR .. "EFD_weapon/EFD_wp08_000/efd_wp08_000_000_01.efx", z = -1.017 }  -- vanilla: Vergil's swords
local LOOKS = { { "Royal Fork hover", CANE }, { "Royal Fork hover + glow", GLOW }, { "Royal Fork hover + Vergil's sword aura", CANE, AURA } }
local SND = { summon = 3528059392, launch = 2364553944, hit = 2788081891 }  -- SND_MOT_PL0200_ALL_FINISH_PRE_FX,
                                                         -- ..._SHELL_LAUNCH, SND_DF_PL0200_ALL_FINISH_SHELL_HIT
local tune = { speed = 30.0, wait = 0.20, look = 1, stuck = 0.6 }
local NODIE_DYING, COLLIDER = 0x4000001, 4               -- AttackFlag NoDie | DyingEnable; the shell's "Attack" request set
local FLASH = "shl0200_flash"
local function L(fmt, ...) log.info(string.format("[UBWP] t=%.2f " .. fmt, os.clock(), ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local function goName(go) return tostring(try(function() return go:call("get_Name") end) or "?") end
local function compName(c) return goName(try(function() return c:call("get_GameObject") end)) end
local function isV(name) return name:find("pl02") ~= nil or name:find("shl02") ~= nil end   -- V and his shells
local function num(x) return type(x) == "number" and x or 0 end
local function bool(x) return x and "Y" or "n" end
local function vec(p) return p and string.format("(%.2f %.2f %.2f)", p.x, p.y, p.z) or "?" end
local function enumNames(tname)
    local out, td = {}, sdk.find_type_definition(tname)
    for _, f in ipairs(td:get_fields()) do
        if f:is_static() then local v = try(function() return f:get_data(nil) end); if v then out[v] = f:get_name() end end
    end
    return out
end
local ATTACK_ID = enumNames("app.AttackUserData.AttackIdEnum")
local DAMAGE_TYPE = enumNames("app.AttackUserData.DamageTypeEnum")
local FLAGS = {}                                         -- single-bit names of AttackFlagEnum
for v, n in pairs(enumNames("app.AttackUserData.AttackFlagEnum")) do if v ~= 0 then FLAGS[#FLAGS + 1] = { v, n } end end
table.sort(FLAGS, function(a, b) return a[1] < b[1] end)
local function flagNames(x)
    local t = {}
    for _, f in ipairs(FLAGS) do if x & f[1] ~= 0 then t[#t + 1] = f[2] end end
    return #t > 0 and table.concat(t, "|") or "-"
end

-- 1) shells V creates: prefab, class, where, and what happens to them (FSM node, travel)
local watch, seen, flashPrefab = {}, 0, nil
local flying = {}                                        -- HitController address -> its cane, while it can hit
local function watchShell(shell)
    if #watch >= 12 then return end
    seen = seen + 1
    local s = { shell = shell:add_ref(), born = os.clock(), n = seen }
    watch[#watch + 1] = s; watch.last = s
    L("shell#%d class=%s life=%s", s.n, shell:get_type_definition():get_full_name(), tostring(try(function() return shell:call("get_lifeTime") end)))
end
for _, m in ipairs(sdk.find_type_definition("app.ShellManager"):get_methods()) do
    local np = m:get_num_params()
    if m:get_name() == "createShell" and np >= 6 then    -- the one-parameter overload is not what V's shells use
        sdk.hook(m, function(args)
            local st = thread.get_hook_storage(); st.msg = nil
            try(function()
                local b = np == 7 and 1 or 0
                local prefab = sdk.to_managed_object(args[3]); local path = tostring(prefab:call("get_Path"))
                local on = compName(sdk.to_managed_object(args[5 + b]))
                if not isV(on) then return end
                local d = sdk.to_managed_object(args[8 + b])
                if path:find(FLASH, 1, true) and not flashPrefab then flashPrefab = prefab:add_ref() end
                st.flash = path:find(FLASH, 1, true) ~= nil
                st.msg = string.format("%s owner=%s delay=%s", path, on, d and string.format("%.1f", num(d:get_field("Frame"))) or "nil")
            end)
        end, function(r)
            local st = thread.get_hook_storage()
            if st.msg then
                local sh = try(sdk.to_managed_object, r)
                L("createShell/%d %s returned=%s", np, st.msg, sh and "shell" or "nil")
                if sh and st.flash then try(watchShell, sh) end
            end
            return r
        end)
    end
end
sdk.hook(sdk.find_type_definition("app.Shell"):get_method("setAction"), function(args)
    try(function()
        local sh = sdk.to_managed_object(args[2]); local n = compName(sh)
        if isV(n) then L("Shell.setAction %s -> %s", n, tostring(sdk.to_managed_object(args[3]):call("ToString"))) end
    end)
end, function(r) return r end)

-- 2) Royal Fork
for _, n in ipairs({ "actionRoyalFork", "onFlashAttackHit", "onFinishFlashAttackHit" }) do
    local m = sdk.find_type_definition("app.PlayerV"):get_method(n)
    if m then sdk.hook(m, function() L("PlayerV.%s", n) end, function(r) return r end) end
end

-- 3) every hit from V, his familiars or his shells: the inputs of the kill rule, the verdict, and the target after it
local hc = sdk.find_type_definition("app.HitController")
local function targetState(t)
    return string.format("hp=%.0f dying=%s vcheckmate=%s", num(try(function() return t:call("get_hitPoint") end)),
        bool(try(function() return t:call("isStateDying") end)), bool(try(function() return t:call("isEnableVCheckMate") end)))
end
sdk.hook(hc:get_method("checkNoDieAttack"), function(args)
    local st = thread.get_hook_storage(); st.hit = nil
    try(function()
        local di = sdk.to_managed_object(args[3])
        local owner = goName(di:call("get_AttackOwnerObject")); if not isV(owner) then return end
        local ah, aud = di:call("get_AttackHitController"), di:call("get_AttackUserData")
        local f = num(aud:get_field("AttackFlag")); local id, ty = aud:get_field("AttackID"), aud:get_field("DamageType")
        st.hit = string.format("hit %s [%s] <- %s via %s  id=%s(%s) type=%s value=%.0f dmg=%.0f  NoDieBit=%s hcNoDie=%s flags=0x%x %s  info=0x%x",
            compName(sdk.to_managed_object(args[2])), targetState(sdk.to_managed_object(args[2])), owner, compName(ah),
            tostring(ATTACK_ID[id]), tostring(id), tostring(DAMAGE_TYPE[ty] or ty), num(aud:get_field("DamageValue")), num(di:get_field("Damage")),
            bool(f & 1 ~= 0), bool(ah:call("get_isAttackNoDie")), f, flagNames(f), num(di:get_field("Flag")))
    end)
end, function(r)
    local st = thread.get_hook_storage()
    if st.hit then L("%s  => noDie=%s", st.hit, bool((sdk.to_int64(r) & 1) == 1)) end
    return r
end)
sdk.hook(hc:get_method("damageProc"), function(args)
    local st = thread.get_hook_storage(); st.t, st.aud = nil, nil
    try(function()
        local di = sdk.to_managed_object(args[3])
        local s = flying[di:call("get_AttackHitController"):get_address()]
        if s then
            local t = sdk.to_managed_object(args[2])
            st.aud = di:call("get_AttackUserData"); st.flag = st.aud:get_field("AttackFlag")
            st.aud:set_field("AttackFlag", NODIE_DYING)
            if not s.contact then
                local p = di:call("get_Position")
                s.contact = { pos = Vector3f.new(p.x, p.y, p.z), target = t:add_ref(), dying = t:call("isStateDying") }
            end
        end
        if isV(goName(di:call("get_AttackOwnerObject"))) then st.t = sdk.to_managed_object(args[2]) end
    end)
end, function(r)
    local st = thread.get_hook_storage()
    if st.aud then try(function() st.aud:set_field("AttackFlag", st.flag) end) end
    if st.t then L("  after: %s [%s]", compName(st.t), targetState(st.t)) end
    return r
end)
sdk.hook(hc:get_method("setDying"), function(args)
    try(function() L("setDying %s", compName(sdk.to_managed_object(args[2]))) end)
end, function(r) return r end)

-- 4) one flash shell from Lua
local function getV()
    local pm = sdk.get_managed_singleton("app.PlayerManager"); local p = pm and pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerV" then return p end
end
local CREATE = "createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"
local OEM = sdk.typeof("via.effect.script.ObjectEffectManager")
local function transform(shell) return shell:call("get_GameObject"):call("get_Transform") end
local function at3(p, d, k) return Vector3f.new(p.x + d.x * k, p.y + d.y * k, p.z + d.z * k) end
local function aim(from, to)                             -- unit direction, distance, look rotation (+Z forward)
    local dx, dy, dz = to.x - from.x, to.y - from.y, to.z - from.z
    local len = math.max(math.sqrt(dx * dx + dy * dy + dz * dz), 0.001)
    local yaw, pitch = math.atan(dx, dz), -math.atan(dy, math.sqrt(dx * dx + dz * dz))
    local cy, sy, cp, sp = math.cos(yaw / 2), math.sin(yaw / 2), math.cos(pitch / 2), math.sin(pitch / 2)
    return Vector3f.new(dx / len, dy / len, dz / len), len, Quaternion.new(cy * cp, cy * sp, sy * cp, -sy * sp)
end

-- our effects, added as extra elements to the shell's own effect data
local function holder(e)
    if not e.holder then
        e.resource = sdk.create_resource("via.effect.EffectResource", e.path)
        if not e.resource then error("effect file not found: " .. e.path) end
        e.resource = e.resource:add_ref()
        e.holder = e.resource:create_holder("via.effect.EffectResourceHolder"):add_ref()
        L("loaded %s", e.path)
    end
    return e.holder
end
local function oemOf(shell) return shell:call("get_GameObject"):call("getComponent(System.Type)", OEM) end
local function play(shell, e)
    local oem = oemOf(shell)
    local data = oem and oem:call("getStandardData", 0, -1); if not data then return false end
    if not data:call("getElementFromID", e.id) then
        local src = data:call("getElementFromID", 0); if not src then return false end
        local el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref()
        el:call(".ctor"); src:call("CopyTo", el)
        el:set_field("ID", e.id); el:call("setResourcesCount", 1); el:call("setResources", 0, holder(e))
        if e.z then el:set_field("Offset", Vector3f.new(0, 0, e.z)) end
        data:get_field("Elements"):call("Add", el)
        L("effect element %d added", e.id)
    end
    return oem:call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 0, e.id, -1) ~= nil
end
local function stopFx(s)                                 -- the flight look (element 1, "cane pulled out", is never wanted)
    local oem = oemOf(s.shell)
    for i = 2, #(s.look or {}) do oem:call("killEffectFromFsm(System.UInt32, System.UInt32)", 0, s.look[i].id) end
end
local soundChecked = false
local function sound(v, id, pos)
    local wc = v:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.wwise.WwiseContainer"))
    if not wc then L("no sound container"); return end
    if not soundChecked then soundChecked = true
        for n, i in pairs(SND) do L("sound %s exists=%s", n, tostring(wc:call("exists(System.UInt32)", i))) end
    end
    wc:call("trigger(System.UInt32, via.vec3)", id, pos)
end

local function create(v, pos, rot)
    local info = v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("Flash")
    local sh = sdk.get_managed_singleton("app.ShellManager"):call(CREATE, info:get_field("Shell") or flashPrefab, pos, rot, v, 0, 0, nil)
    local s = watch.last                                 -- the createShell hook has just put it there
    if not (sh and s and s.shell:get_address() == sh:get_address()) then return nil end
    s.ours, s.v, s.tries, s.stage = true, v, 0, 0
    return s
end
local function spawn(kind)
    local v = getV(); if not v then L("spawn: V is not the player"); return end
    if kind == "next" then tune.look = tune.look % #LOOKS + 1; kind = "hang" end
    local tr = v:call("get_GameObject"):call("get_Transform")
    local pos, fwd, rot = tr:call("get_Position"), tr:call("get_AxisZ"), tr:call("get_Rotation")
    local from = Vector3f.new(pos.x + fwd.x * 1.4, pos.y + 1.5, pos.z + fwd.z * 1.4)
    local work = kind == "fly" and try(function() return v:call("get_lockOnTarget"):call("get_target") end) or nil
    local dir = Vector3f.new(fwd.x, fwd.y, fwd.z)
    if work then dir, _, rot = aim(from, work:call("get_LockOnPos")) end
    local s = create(v, from, rot); if not s then L("spawn: %s failed", kind); return end
    s.kind, s.pos3, s.dir, s.rot, s.look = kind, from, dir, rot, LOOKS[tune.look]
    s.work = work and work:add_ref() or nil
    sound(v, SND.summon, from)
    L("spawn: %s look=%s target=%s speed=%.0f wait=%.2f", kind, s.look[1], work and vec(work:call("get_LockOnPos")) or "none", tune.speed, tune.wait)
end

-- the enemy's LockOnTargetWork: Royal Fork's finish needs it as the shell's target
local function workOf(hc)
    return try(function() return hc:call("get_cachedGameModel"):call("get_cachedLockOnTarget"):call("get_work") end)
end
local function lockPos(s) local w = s.contact.work; return w and try(function() return w:call("get_LockOnPos") end) end
local function onContact(s, now)
    local c = s.contact
    c.work = workOf(c.target); if c.work then c.work = c.work:add_ref() end
    s.kind, s.hitAt = "stuck", now
    if s.hc then flying[s.hc] = nil end
    stopFx(s)
    local centre = lockPos(s)
    L("shell#%d CONTACT at %s, shell at %s, target centre %s, dying=%s", s.n, vec(c.pos), vec(s.pos3), vec(centre), bool(c.dying))
    if c.dying and c.work then                           -- as the game does it: a shell with the enemy as its target
        local f = create(s.v, at3(centre, s.dir, -1.0), s.rot)
        if f then f.kind = "finish"; f.shell:call("get_lockonTarget"):call("set_target", c.work) end
        s.kind = "over"; s.shell:call("setAction", "Delete", 0, false)
        return
    end
    s.pos3 = c.pos
    if centre then s.offset = Vector3f.new(c.pos.x - centre.x, c.pos.y - centre.y, c.pos.z - centre.z) end
    transform(s.shell):call("set_Position", s.pos3)
    play(s.shell, HIT); sound(s.v, SND.hit, c.pos)
end
local function drive(s, node, now, dt)
    local age = now - s.born
    if node == "" or node == "nil" or s.kind == "over" then return end   -- not awake yet / being deleted
    if s.kind == "finish" then                           -- the game's own timing: 0.9 s after the spawn
        if age > 0.9 and not s.finished then s.finished = true; s.shell:call("setAction", "Finish", 0, false) end
        return
    end
    if node:find("Dummy.Action", 1, true) and s.kind == "fly" then       -- the FSM stuck it in the ground by itself
        L("shell#%d hit the ground at %s", s.n, vec(s.pos3)); stopFx(s); s.kind = "ground"; s.pos3 = nil
        if s.hc then flying[s.hc] = nil end
        return
    end
    if s.kind == "ground" then return end
    if not s.fx and s.tries < 10 then
        s.tries = s.tries + 1; s.fx = true
        for i = 2, #s.look do s.fx = play(s.shell, s.look[i]) and s.fx end
        if s.fx or s.tries == 10 then L("shell#%d look '%s': %s after %d tries", s.n, s.look[1], s.fx and "started" or "NOT started", s.tries) end
    end
    if s.contact and s.kind == "fly" then onContact(s, now); return end
    local life = s.kind == "hang" and 3.0 or nil
    if s.kind == "stuck" then
        local centre = s.offset and lockPos(s)
        if centre then s.pos3 = at3(centre, s.offset, 1) end
        if now - s.hitAt > tune.stuck then s.kind = "over"; s.shell:call("setAction", "Delete", 0, false); return end
    elseif s.kind == "fly" and age >= tune.wait then
        if not s.launched then
            s.launched = true; sound(s.v, SND.launch, s.pos3)
            s.hc = s.shell:call("get_cachedHitController"):get_address(); flying[s.hc] = s
        end
        local left = math.huge
        if s.work then
            local d, l, r = aim(s.pos3, s.work:call("get_LockOnPos"))
            if l > 1.0 then s.dir, s.rot, left = d, r, l end             -- no more turning once it is on top of the enemy
        end
        s.pos3 = at3(s.pos3, s.dir, tune.speed * dt)
        s.shell:call("registRequestCollider", COLLIDER)
        if age > tune.wait + 1.5 then life = 0 end
    end
    if life and age > life then
        L("shell#%d ends after %.2fs", s.n, age); stopFx(s); s.kind = "over"; s.shell:call("setAction", "Delete", 0, false); return
    end
    if age - s.stage * 0.8 > 0.8 then                    -- keep the FSM out of its 60-frame end
        s.stage = s.stage + 1; s.shell:call("setAction", "Move", 0, false)
    end
end
local function place(s)                                  -- after the shell's own movement
    if s.ours and s.pos3 and s.kind ~= "finish" and s.kind ~= "over" then
        local tr = transform(s.shell); tr:call("set_Position", s.pos3); tr:call("set_Rotation", s.rot)
    end
end

local lastPad, queued, lastClock = 0, nil, os.clock()
re.on_application_entry("UpdateBehavior", function()
    local now = os.clock(); local dt = math.min(now - lastClock, 0.05); lastClock = now
    local v = getV(); local pad = v and try(function() return v:call("get_padInput") end)
    local dpad = (pad and num(pad:get_field("<padButton>k__BackingField")) or 0) & 15
    if dpad ~= lastPad then
        for b, kind in pairs(PAD) do if dpad & ~lastPad & b ~= 0 then queued = kind end end
        lastPad = dpad
    end
    if queued then
        local kind = queued; queued = nil
        local ok, e = pcall(spawn, kind); if not ok then L("spawn failed: %s", tostring(e)) end
    end
    for i = #watch, 1, -1 do
        local s = watch[i]
        local age = now - s.born
        local ok, alive = pcall(function()
            if s.node == "Delete" or s.shell:call("get_isDelete") then return false end
            local node = tostring(s.shell:call("get_cachedFSM2"):call("getCurrentNodeName", 0))
            if node ~= s.node then
                L("shell#%d%s +%.2fs node=%s pos=%s", s.n, s.ours and " OURS" or "", age, node, vec(transform(s.shell):call("get_Position"))); s.node = node
            end
            if s.ours then
                local ok2, e = pcall(drive, s, node, now, dt)
                if not ok2 and not s.failed then s.failed = true; L("shell#%d drive error: %s", s.n, tostring(e)) end
                place(s)
            end
            return true
        end)
        if not (ok and alive) or age > 10 then
            if not ok then L("shell#%d read error: %s", s.n, tostring(alive)) end
            L("shell#%d gone after %.2fs", s.n, age)
            if s.hc then flying[s.hc] = nil end
            table.remove(watch, i)
        end
    end
end)
re.on_application_entry("LateUpdateBehavior", function()
    for _, s in ipairs(watch) do if s.node ~= "Delete" then pcall(place, s) end end
end)
re.on_draw_ui(function()
    if imgui.tree_node("UBW combat probe") then
        imgui.text("Look: " .. LOOKS[tune.look][1])
        if imgui.button("Cane: summon and fly") then queued = "fly" end
        if imgui.button("Cane: hang for 3 s") then queued = "hang" end
        if imgui.button("Next look") then queued = "next" end
        local c
        c, tune.speed = imgui.slider_float("Flight speed (m/s)", tune.speed, 10.0, 80.0)
        c, tune.wait = imgui.slider_float("Wait before flying (s)", tune.wait, 0.0, 1.0)
        c, tune.stuck = imgui.slider_float("Stuck in the enemy (s)", tune.stuck, 0.1, 2.0)
        imgui.tree_pop()
    end
end)
L("combat probe v0.0.6 loaded")
