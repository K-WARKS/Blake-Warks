-- Unlimited Blake Works combat probe: which shell is V's spectral cane, and what lets Royal Fork kill.
-- TEMPORARY. Logs [UBWP] lines to re2_framework_log.txt.
-- v0.0.1-probe
local function L(fmt, ...) log.info(string.format("[UBWP] t=%.2f " .. fmt, os.clock(), ...)) end
local function goName(go) local ok, n = pcall(function() return go:call("get_Name") end) return ok and tostring(n) or "?" end
local function compName(c) local ok, n = pcall(function() return c:call("get_GameObject"):call("get_Name") end) return ok and tostring(n) or "?" end
local function isV(name) return name:find("pl02") ~= nil end   -- V and his familiars

-- 1) every shell created: prefab path and owner
local sm = sdk.find_type_definition("app.ShellManager")
for _, m in ipairs(sm:get_methods()) do
    if m:get_name() == "createShell" then
        local np = m:get_num_params()
        sdk.hook(m, function(args)
            local base = 3                                   -- instance method: args[2] = ShellManager
            local first = sdk.to_managed_object(args[2])
            if not (first and first:get_type_definition():get_full_name() == "app.ShellManager") then base = 2 end
            local ok, msg = pcall(function()
                local prefab, owner, level, id
                if np == 1 then
                    local p = sdk.to_managed_object(args[base])
                    prefab, owner, level, id = p:get_field("ShellPrefab"), p:get_field("Owner"), p:get_field("Level"), p:get_field("Id")
                else
                    prefab = sdk.to_managed_object(args[base])
                    owner = sdk.to_managed_object(args[base + (np == 6 and 2 or 3)])
                    level = sdk.to_int64(args[base + (np == 6 and 3 or 4)]) & 0xFFFFFFFF
                    id = sdk.to_int64(args[base + (np == 6 and 4 or 5)]) & 0xFFFFFFFF
                end
                local path = prefab and prefab:call("get_Path") or "?"
                local on = owner and compName(owner) or "?"
                if isV(on) then return string.format("shell %s owner=%s level=%s id=%s (createShell/%d)", tostring(path), on, tostring(level), tostring(id), np) end
            end)
            if ok and msg then L("%s", msg) elseif not ok then L("createShell/%d read error: %s", np, tostring(msg)) end
        end, function(r) return r end)
    end
end

-- 2) Royal Fork and afterimages
local pv = sdk.find_type_definition("app.PlayerV")
for _, n in ipairs({ "actionRoyalFork", "createAfterImage" }) do
    local m = pv:get_method(n)
    if m then sdk.hook(m, function(args) L("PlayerV.%s", n) end, function(r) return r end) end
end

-- 3) hits on enemies from V or his familiars: can the hit kill?
local hc = sdk.find_type_definition("app.HitController")
local pending = nil
sdk.hook(hc:get_method("checkNoDieAttack"), function(args)
    pending = nil
    local ok = pcall(function()
        local me = sdk.to_managed_object(args[2]); local di = sdk.to_managed_object(args[3])
        local atk = di:call("get_AttackOwnerObject"); local an = atk and goName(atk) or "?"
        if not isV(an) then return end
        local aud = di:call("get_AttackUserData")
        local audName = "?"
        pcall(function() audName = tostring(aud:call("ToString")) end)
        pending = { target = compName(me), attacker = an, aud = audName, flag = di:get_field("Flag"), dmg = di:get_field("Damage") }
    end)
end, function(r)
    if pending then
        L("hit %s <- %s  attack=%s  flag=0x%x dmg=%.1f  noDie=%s", pending.target, pending.attacker, pending.aud,
          pending.flag or 0, pending.dmg or 0, tostring((sdk.to_int64(r) & 1) == 1))
        pending = nil
    end
    return r
end)
sdk.hook(hc:get_method("setDying"), function(args)
    local me = sdk.to_managed_object(args[2])
    L("setDying %s on=%s", me and compName(me) or "?", tostring((sdk.to_int64(args[3]) & 1) == 1))
end, function(r) return r end)
L("combat probe loaded")
