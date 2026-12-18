-- Cane combo: V's cane attack on the ground becomes the first two hits of Vergil's Yamato Combo A, mirrored, with the cane as the scabbard.
-- The build puts this file into unlimited_blake_works.lua as one function; it uses getV, state and save from there and returns its menu.
-- Needs pl0200_ubw_cane.motlist/.motbank (build/build_cane_combo.py): bank 190, motions 1 and 2, with the hits and cancel windows in them.
--
-- V's state machine stays as it is. When it starts his cane attack (bank 20, motion 5000), the script puts hit one in its place, or hit two
-- if the attack came out of hit one. Left alone, so that they work as before: the attack with an empty DT bar (it bounces off), and the attack
-- near a weakened enemy (that is the finish).
local BANK, ONE, TWO = 190, 1, 2
local SWING_BANK, SWING = 20, 5000
local PATH = "Animation/Player/pl0200/pl0200_UBW_Cane.motbank"
local NODIE_DYING = 0x4000001                            -- AttackFlag NoDie | DyingEnable: weakens, never kills
local REACH = 4.0                                        -- a weakened enemy this near and in front: V's own attack
-- V's own hits with the cane's shape (his powered-up taunt) lend their colliders; these are the numbers of Vergil's two scabbard hits
local HIT = { [ONE] = { sets = { 80, 85 }, id = 20080, AttackDir = 15, DamageValue = 40.0, StylishPoint = 100.0, DevilTriggerAdd = 32.0, HitDisableTime = 15.0 },
              [TWO] = { sets = { 81, 85 }, id = 20081, AttackDir = 11, DamageValue = 50.0, StylishPoint = 150.0, DevilTriggerAdd = 38.4, HitDisableTime = 10.0 } }
local BOTH = { DmgReactionValue = 50.0, DamageType = -1, DamageTypeLean = 1, DamageTypeBlown = -1, HitStopSpeed = 0.2, HitStopTime = 1.0, HitMarkAngle = 0,
               HitEffType = 6, HitSeType = 3, StylishTime = 300.0, HitBackDir = 0, BlownTransType = 0, SuctionParamID = -1, AttrPhysics = 1, AttackFlag = NODIE_DYING }
local tune = state.combo or {}; state.combo = tune
for k, x in pairs({ enabled = true, blend = 6.0 }) do if type(tune[k]) ~= type(x) then tune[k] = x end end

local function L(fmt, ...) log.info(string.format("[UBW combo] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end

local bank, last, at, active = nil, nil, 0.0, nil       -- our motion bank; V's motion and its frame one frame ago; the hit being played
local function ready(v)                                  -- the bank sits behind the one slot the game uses for shared motions
    local m = v:call("get_cachedMotion"); if not m then return nil end
    if not bank then
        local r = sdk.create_resource("via.motion.MotionBankResource", PATH); if not r then error("file not found: " .. PATH) end
        local h = r:add_ref():create_holder("via.motion.MotionBankResourceHolder"):add_ref()
        bank = sdk.create_instance("via.motion.DynamicMotionBank"):add_ref(); bank:call("set_MotionBank", h)
    end
    if not m:call("hasMotion(System.UInt32, System.UInt32)", BANK, ONE) then
        local n = m:call("getDynamicMotionBankCount"); local slot
        for i = 0, n - 1 do local x = m:call("getDynamicMotionBank", i); if x and x:get_address() == bank:get_address() then slot = i end end
        if not slot then
            slot = math.max(n, 1); m:call("setDynamicMotionBankCount", slot + 1); m:call("setDynamicMotionBank", slot, bank)
            L("bank in slot %d of %d", slot, slot + 1)
        end
        return nil
    end
    return m
end

local changed = {}                                       -- the taunt's own numbers, put back after the hit
local function putBack()
    for i = #changed, 1, -1 do local c = changed[i]; c[1]:set_field(c[2], c[3]) end
    changed = {}
end
local function numbers(v, hit)
    putBack()
    local rsc, h = v:call("get_cachedRequestSetCollider"), HIT[hit]
    local function set(u, k, x)
        local old = u:get_field(k); if type(old) ~= "number" then old = old and old:get_field("value__") end
        if old ~= nil then changed[#changed + 1] = { u, k, old }; u:set_field(k, x) else L("no field %s", k) end
    end
    for _, id in ipairs(h.sets) do
        local u = rsc:call("getRequestSetUserData(System.UInt32)", id); if not u then L("no hit %d", id); return end
        u = u:add_ref()
        for k, x in pairs(BOTH) do set(u, k, x) end
        for _, k in ipairs({ "AttackDir", "DamageValue", "StylishPoint", "DevilTriggerAdd", "HitDisableTime" }) do set(u, k, h[k]) end
        set(u, "GuardDmgValue", h.DamageValue); set(u, "SameAttackID", h.id)
    end
end

local function weakenedNear(v)                           -- an enemy that V's own attack would finish
    local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); if not list then return false end
    local t = v:call("get_GameObject"):call("get_Transform"); local p, z = t:call("get_Position"), t:call("get_AxisZ")
    for i = 0, list:call("get_Count") - 1 do
        local e = list:call("get_Item", i); local hc = e and e:call("get_cachedHitController")
        if hc and hc:call("isStateDying") then
            local q = e:call("get_GameObject"):call("get_Transform"):call("get_Position"); local x, y, w = q.x - p.x, q.y - p.y, q.z - p.z
            local d = math.sqrt(x * x + w * w)
            if d < REACH and math.abs(y) < 3.0 and (d < 1.0 or (x * z.x + w * z.z) / d > 0.3) then return true end
        end
    end
    return false
end

re.on_pre_application_entry("UpdateMotion", function()
    local v = getV(); if not v then last, active = nil, nil; if #changed > 0 then pcall(putBack) end; return end
    guarded("update", function()
        local m = tune.enabled and ready(v); if not m then return end
        local l = m:call("getLayer", 0); local b, id, f = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame")
        if b == SWING_BANK and id == SWING and (last ~= "swing" or f < at) then
            local hit = last == ONE and TWO or ONE
            local dt, near = v:call("get_devilTriggerGauge"), weakenedNear(v)
            L("cane attack at frame %.1f: after %s, DT %.0f, weakened near %s", f, tostring(last), dt, tostring(near))
            if dt > 0.0 and not near then
                l:call("changeMotion", BANK, hit, 0.0, hit == ONE and tune.blend or math.min(tune.blend, 4.0), 2, 1)       -- CrossFade, Smooth
                numbers(v, hit); b, id = l:call("get_MotionBankID"), l:call("get_MotionID"); active = hit
                L("hit %d: now %d/%d", hit, b, id)
            end
        end
        local now = b == BANK and id or b == SWING_BANK and id == SWING and "swing" or "other"
        if now ~= last and active then L("motion %s -> %s (%d/%d)", tostring(last), tostring(now), b, id) end
        last, at = now, f
        if active and type(now) ~= "number" then active = nil; putBack() end
    end)
end)

-- a weakened enemy that gets hit anyway stays weakened
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    if not active then return end
    guarded("hit", function()
        local v = getV(); local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController")
        if not v or not from or from:get_address() ~= v:call("get_cachedHitController"):get_address() then return end
        local dying = sdk.to_managed_object(args[2]):call("isStateDying")
        L("hit %d lands: damage %.1f, reaction %.1f, weakened %s", active, di:get_field("Damage"), di:get_field("DamageReaction"), tostring(dying))
        if dying then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end
    end)
end, function(r) return r end)
re.on_script_reset(function() pcall(putBack) end)

return function()                                        -- the menu
    if not imgui.tree_node("Cane combo") then return end
    local c, x = imgui.checkbox("Cane attack hits like Vergil's scabbard (bounces off with no DT)", tune.enabled); if c then tune.enabled = x; save() end
    c, x = imgui.slider_float("Blend into the first hit (frames)", tune.blend, 0.0, 12.0, "%.0f"); if c then tune.blend = x; save() end
    imgui.tree_pop()
end
