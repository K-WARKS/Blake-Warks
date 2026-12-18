-- Unlimited Blake Works combat probe: one summoned cane from Lua, built on Royal Fork's shell (shl0200_flash):
-- does it look like a cane, fly, hit and kill.
-- TEMPORARY. Logs [UBWP] lines to re2_framework_log.txt.
-- v0.0.4-probe
--
-- D-pad up:    a cane flies at the lock-on target (straight ahead without one) and hits on arrival
-- D-pad right: a cane hangs in front of V with the shell's effect 0 (the stuck cane)
-- D-pad left:  the same with effect 1 (the cane breaking up)
-- The same three as buttons in the REFramework menu (Script Generated UI).
--
-- The shell draws nothing by itself in flight: its FSM starts the cane effect only on a stab or a ground hit, so
-- the script requests it. Without a lockonTarget the FSM takes its leftover branch, which flies straight (1 m per
-- frame, 60 frames). Its "Attack" node is a plain hit (150, no flags: it can kill) on the lockonTarget only.
local PAD = { [1] = "fly", [8] = "hover0", [4] = "hover1" }   -- via.hid.GamePadButton LUp, LRight, LLeft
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
local function vars(shell)                               -- the shell FSM's user variables
    local hub = shell:call("get_cachedFSM2"):call("findUserVariable()")
    local out = {}
    for _, n in ipairs({ "Hit", "Finish", "Timer", "Vmode" }) do out[n] = try(function() return hub:call("findVariable(System.String)", n) end) end
    return out
end
local function varText(shell)
    local v = try(vars, shell); if not v then return "vars=?" end
    local function b(n) return v[n] and tostring(try(function() return v[n]:call("get_Bool") end)) or "?" end
    return string.format("Hit=%s Finish=%s Vmode=%s Timer=%s", b("Hit"), b("Finish"), b("Vmode"), v.Timer and string.format("%.2f", num(try(function() return v.Timer:call("get_F32") end))) or "?")
end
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
    local st = thread.get_hook_storage(); st.t = nil
    try(function()
        local di = sdk.to_managed_object(args[3])
        if isV(goName(di:call("get_AttackOwnerObject"))) then st.t = sdk.to_managed_object(args[2]) end
    end)
end, function(r)
    local st = thread.get_hook_storage()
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
local function spawn(kind)
    local v = getV(); if not v then L("spawn: V is not the player"); return end
    local info = v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("Flash")
    local prefab = info:get_field("Shell") or flashPrefab
    local tr = v:call("get_GameObject"):call("get_Transform")
    local pos, fwd = tr:call("get_Position"), tr:call("get_AxisZ")
    local from = Vector3f.new(pos.x + fwd.x * 1.2, pos.y + 1.3, pos.z + fwd.z * 1.2)
    local rot = tr:call("get_Rotation")
    local work = kind == "fly" and try(function() return v:call("get_lockOnTarget"):call("get_target") end) or nil
    local at = work and try(function() return work:call("get_LockOnPos") end)
    if at then                                           -- look rotation from the shell to the target (+Z forward)
        local dx, dy, dz = at.x - from.x, at.y - from.y, at.z - from.z
        local yaw, pitch = math.atan(dx, dz), -math.atan(dy, math.sqrt(dx * dx + dz * dz))
        local cy, sy, cp, sp = math.cos(yaw / 2), math.sin(yaw / 2), math.cos(pitch / 2), math.sin(pitch / 2)
        rot = Quaternion.new(cy * cp, cy * sp, sy * cp, -sy * sp)
    end
    local sh = sdk.get_managed_singleton("app.ShellManager"):call(CREATE, prefab, from, rot, v, 0, 0, nil)
    L("spawn: %s at %s target=%s -> %s", kind, vec(from), at and vec(at) or "none", sh and "shell" or "nil")
    local s = watch.last                                 -- the createShell hook has just put it there
    if sh and s and s.shell:get_address() == sh:get_address() then
        s.ours, s.kind, s.from, s.tries = true, kind, from, 0
        s.element = kind == "hover1" and 1 or 0
        if at then s.work, s.stop = work:add_ref(), num(info:get_field("TargetDistance")) end
    end
end

-- per frame, for a cane of ours: the effect, the hover, the arrival
local function drive(s, node)
    if node == "" or node == "nil" then return end       -- not awake yet
    if not s.fx and s.tries < 10 then
        s.tries = s.tries + 1
        local oem = s.shell:call("get_GameObject"):call("getComponent(System.Type)", OEM)
        s.fx = oem and oem:call("requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 0, s.element, -1)
        if s.fx or s.tries == 10 then L("shell#%d effect %d: %s after %d tries", s.n, s.element, s.fx and "started" or "NOT started", s.tries) end
    end
    local tr = transform(s.shell)
    if s.kind ~= "fly" then tr:call("set_Position", s.from); return end
    if not s.work or s.arrived then return end
    local at = s.work:call("get_LockOnPos"); local p = tr:call("get_Position")
    local dx, dy, dz = at.x - p.x, at.y - p.y, at.z - p.z
    local f = tr:call("get_AxisZ")
    if dx * f.x + dy * f.y + dz * f.z > s.stop + 0.5 then return end   -- distance left along the flight
    s.arrived = true
    tr:call("set_Position", Vector3f.new(at.x - f.x * s.stop, at.y - f.y * s.stop, at.z - f.z * s.stop))
    s.shell:call("get_lockonTarget"):call("set_target", s.work)
    s.shell:call("setAction", "Attack", 0, false)
    L("shell#%d ARRIVED from %s, target %s -> Attack", s.n, vec(p), vec(at))
end

local lastPad, queued = 0, nil
re.on_application_entry("UpdateBehavior", function()
    local v = getV(); local pad = v and try(function() return v:call("get_padInput") end)
    local bits = pad and num(pad:get_field("<padButton>k__BackingField")) or 0
    local dpad = bits & 15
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
        local age = os.clock() - s.born
        local ok, alive = pcall(function()
            if s.node == "Delete" or s.shell:call("get_isDelete") then return false end
            local node = tostring(s.shell:call("get_cachedFSM2"):call("getCurrentNodeName", 0))
            if s.ours then
                local ok2, e = pcall(drive, s, node)
                if not ok2 and not s.failed then s.failed = true; L("shell#%d drive error: %s", s.n, tostring(e)) end
            end
            local p = transform(s.shell):call("get_Position")
            if node ~= s.node then
                L("shell#%d%s +%.2fs node=%s pos=%s %s", s.n, s.ours and " OURS" or "", age, node, vec(p), varText(s.shell)); s.node = node
            end
            s.pos = p
            return true
        end)
        if not (ok and alive) or age > 10 then
            if not ok then L("shell#%d read error: %s", s.n, tostring(alive)) end
            L("shell#%d gone after %.2fs, last pos %s", s.n, age, vec(s.pos))
            table.remove(watch, i)
        end
    end
end)
re.on_draw_ui(function()
    if imgui.tree_node("UBW combat probe") then
        if imgui.button("Cane: fly at target") then queued = "fly" end
        if imgui.button("Cane: hang, effect 0") then queued = "hover0" end
        if imgui.button("Cane: hang, effect 1") then queued = "hover1" end
        imgui.tree_pop()
    end
end)
L("combat probe v0.0.4 loaded")
