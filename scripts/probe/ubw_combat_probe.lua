-- Unlimited Blake Works combat probe: what makes a hit of V's able to kill, and does a flash shell
-- (shl0200_flash, Royal Fork's cane) work when Lua spawns it.
-- TEMPORARY. Logs [UBWP] lines to re2_framework_log.txt.
-- v0.0.2-probe
--
-- F7: spawn one flash shell in front of V (aimed at the lock-on target if there is one).
--
-- From the exe: HitController.checkNoDieAttack is true when the attack data has AttackFlag.NoDie (bit 0), or the
-- attacking HitController has isAttackNoDie, or the attack data has EnableHitCatchOthers (bit 43) and the target
-- was caught. Each hit line prints those inputs next to the verdict.
local KEY_SPAWN = 0x76                                   -- F7
local FLASH = "shl0200_flash"
local function L(fmt, ...) log.info(string.format("[UBWP] t=%.2f " .. fmt, os.clock(), ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local function goName(go) return tostring(try(function() return go:call("get_Name") end) or "?") end
local function compName(c) return goName(try(function() return c:call("get_GameObject") end)) end
local function isV(name) return name:find("pl02") ~= nil or name:find("shl02") ~= nil or name:find("em580") ~= nil end   -- V, his shells, his familiars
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
local function watchShell(shell)
    if #watch >= 12 then return end
    seen = seen + 1
    local s = { shell = shell:add_ref(), born = os.clock(), n = seen }
    watch[#watch + 1] = s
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

-- 4) F7: one flash shell from Lua
local function getV()
    local pm = sdk.get_managed_singleton("app.PlayerManager"); local p = pm and pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerV" then return p end
end
local CREATE = "createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"
local function spawn()
    local v = getV(); if not v then L("F7: V is not the player"); return end
    local info = v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("Flash")
    local prefab = info:get_field("Shell") or flashPrefab
    if not prefab then L("F7: no flash prefab"); return end
    L("F7: prefab %s standby=%s  Royal Fork: cost=%.0f range=%.1f dummies=%s", tostring(prefab:call("get_Path")),
        tostring(try(function() return prefab:call("get_Standby") end)), num(info:get_field("DTCost")), num(info:get_field("LockOnRange")), tostring(info:get_field("MaxDummyNum")))
    local tr = v:call("get_GameObject"):call("get_Transform")
    local pos, fwd = tr:call("get_Position"), tr:call("get_AxisZ")
    local from = Vector3f.new(pos.x + fwd.x * 1.2, pos.y + 1.3, pos.z + fwd.z * 1.2)
    local rot = tr:call("get_Rotation")
    local work = try(function() return v:call("get_lockOnTarget"):call("get_target") end)
    local at = work and try(function() return work:call("get_LockOnPos") end)
    if at then                                           -- look rotation from the shell to the target (+Z forward)
        local dx, dy, dz = at.x - from.x, at.y - from.y, at.z - from.z
        local yaw, pitch = math.atan(dx, dz), -math.atan(dy, math.sqrt(dx * dx + dz * dz))
        local cy, sy, cp, sp = math.cos(yaw / 2), math.sin(yaw / 2), math.cos(pitch / 2), math.sin(pitch / 2)
        rot = Quaternion.new(cy * cp, cy * sp, sy * cp, -sy * sp)
    end
    local sh = sdk.get_managed_singleton("app.ShellManager"):call(CREATE, prefab, from, rot, v, 0, 0, nil)
    L("F7: spawned at %s target=%s -> %s", vec(from), at and vec(at) or "none", sh and "shell" or "nil")
end

local down = false
re.on_application_entry("UpdateBehavior", function()
    local d = reframework:is_key_down(KEY_SPAWN)
    if d and not down then
        local ok, e = pcall(spawn); if not ok then L("F7 failed: %s", tostring(e)) end
    end
    down = d
    for i = #watch, 1, -1 do
        local s = watch[i]
        local ok, alive = pcall(function()
            local go = s.shell:call("get_GameObject"); if not go or not go:call("get_Valid") then return false end
            local node = tostring(s.shell:call("get_cachedFSM2"):call("getCurrentNodeName", 0))
            local p = go:call("get_Transform"):call("get_Position")
            if node ~= s.node then
                L("shell#%d +%.2fs node=%s pos=%s", s.n, os.clock() - s.born, node, vec(p)); s.node = node
            end
            s.pos = p
            return true
        end)
        if not (ok and alive) or os.clock() - s.born > 10 then
            L("shell#%d gone after %.2fs, last pos %s", s.n, os.clock() - s.born, vec(s.pos)); table.remove(watch, i)
        end
    end
end)
L("combat probe v0.0.2 loaded")
