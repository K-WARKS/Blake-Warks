-- Cane combo: V's cane attack on the ground becomes the first two hits of Vergil's Yamato Combo A, mirrored, with the cane as the scabbard.
-- The build puts this file into unlimited_blake_works.lua as one function; it uses getV, state, save and shared from there and returns its menu.
-- Needs pl0200_ubw_cane.motlist/.motbank (build/build_motions.py): bank 190, motions 1 and 2, with the hits and cancel windows in them.
--
-- V's state machine stays as it is. When it starts his cane attack (bank 20, motion 5000), the script puts hit one in its place, or hit two
-- if the attack came out of hit one. Left alone, so that they work as before: the attack with less than three bars of DT (it bounces off), unless
-- the cane is powered up by his taunt from Bloody Palace, and the attack near a weakened enemy (that is the finish). After hit two V waits as long as after his own attack when it meets nothing; that is in the motion.
local BANK, ONE, TWO = 190, 1, 2
local SWING_BANK, SWING = 20, 5000
local EDGE, AGAIN = 191, { [13] = ONE, [14] = TWO }       -- the same two hits as the beginning of the combos with Mirage Edge out: started there, numbers from here
local PATH = "Animation/Player/pl0200/pl0200_UBW_Cane.motbank"
local BOUNCE, BOUNCE_AIR = 5020, 6020                     -- in bank 20: the cane bounces off
local MIN_DT = 3000.0                                    -- three bars
local NODIE_DYING = 0x4000001                            -- AttackFlag NoDie | DyingEnable: weakens, never kills
local REACH = 4.0                                        -- a weakened enemy this near and in front: V's own attack
-- V's own hits with the cane's shape (his powered-up taunt) lend their colliders; these are the numbers of Vergil's two scabbard hits,
-- with half of his DT and 90 % of his damage, or 115 % while the cane is powered up (K)
local DAMAGE, POWERED = 0.9, 1.15
local HIT = { [ONE] = { sets = { 80, 85 }, id = 20080, AttackDir = 15, damage = 40.0, StylishPoint = 100.0, DevilTriggerAdd = 16.0, HitDisableTime = 15.0 },
              [TWO] = { sets = { 81, 85 }, id = 20081, AttackDir = 11, damage = 50.0, StylishPoint = 150.0, DevilTriggerAdd = 19.2, HitDisableTime = 10.0 } }
local BOTH = { DmgReactionValue = 50.0, DamageType = -1, DamageTypeLean = 1, DamageTypeBlown = -1, HitStopSpeed = 0.2, HitStopTime = 1.0, HitMarkAngle = 0,
               HitEffType = 6, HitSeType = 3, StylishTime = 300.0, HitBackDir = 0, BlownTransType = 0, SuctionParamID = -1, AttrPhysics = 1, AttackFlag = NODIE_DYING }
-- His attack in the air (20/6000) goes through as well (K): the state bounces off when the one he hit isn't weakened (VFinishAttackCondition, FinishCheck 1 << JudgmentType.Repaired), and that one answer is no. It has its own hits,
-- of 70 (100 powered up), and they move nobody, since the game lets them bounce off: they get the reaction of the ones on the ground.
local AIR, AIRHITS, REPAIRED, CHECK = 6000, { 51, 55, 56, 57, 58 }, 16, 0x48
local through = false                                    -- that attack, and it goes through
local tune = state.combo or {}; state.combo = tune
if type(tune.enabled) ~= "boolean" then tune.enabled = true end; tune.blend = nil
local BLEND = 6.0                                        -- frames into the first hit

local function L(fmt, ...) log.info(string.format("[UBW combo] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end

local why = "no swing"                                   -- CHECK: V's own attack was left alone because of
local bank, last, at, active = nil, nil, 0.0, nil       -- our motion bank; V's motion and its frame one frame ago; the hit being played
local function made()                                    -- our list as a bank, a new one for each body
    local r = sdk.create_resource("via.motion.MotionBankResource", PATH); if not r then error("file not found: " .. PATH) end
    local h = r:add_ref():create_holder("via.motion.MotionBankResourceHolder"):add_ref()
    local x = sdk.create_instance("via.motion.DynamicMotionBank"):add_ref(); x:call("set_MotionBank", h); return x
end
shared.bank = made
local function ready(v)                                  -- the bank sits behind the one slot the game uses for shared motions
    local m = v:call("get_cachedMotion"); if not m then return nil end
    bank = bank or made()
    if not m:call("hasMotion(System.UInt32, System.UInt32)", BANK, ONE) then
        local n = m:call("getDynamicMotionBankCount"); local slot
        for i = 0, n - 1 do local x = m:call("getDynamicMotionBank", i); if x and x:get_address() == bank:get_address() then slot = i end end
        if not slot then
            slot = math.max(n, 1); m:call("setDynamicMotionBankCount", slot + 1); m:call("setDynamicMotionBank", slot, bank)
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
local function powered(v) local p = v:get_field("PhotonSword"); return p ~= nil and p:call("get_enable") == true end        -- the timer that taunt starts
local function set(u, k, x)
    local old = u:get_field(k); if type(old) ~= "number" then old = old and old:get_field("value__") end
    if old ~= nil then changed[#changed + 1] = { u, k, old }; u:set_field(k, x) else error("no field " .. k) end
end
local function setOf(v, id) local u = v:call("get_cachedRequestSetCollider"):call("getRequestSetUserData(System.UInt32)", id); if not u then error("no hit " .. id) end return u:add_ref() end
local function airNumbers(v)
    putBack(); for _, id in ipairs(AIRHITS) do local u = setOf(v, id); for _, k in ipairs({ "DmgReactionValue", "DamageTypeLean", "DamageTypeBlown" }) do set(u, k, BOTH[k]) end end
end
local function numbers(v, hit)
    putBack(); local damage, h = HIT[hit].damage * (powered(v) and POWERED or DAMAGE), HIT[hit]
    for _, id in ipairs(h.sets) do
        local u = setOf(v, id)
        for k, x in pairs(BOTH) do set(u, k, x) end
        for _, k in ipairs({ "AttackDir", "StylishPoint", "DevilTriggerAdd", "HitDisableTime" }) do set(u, k, h[k]) end
        set(u, "DamageValue", damage); set(u, "GuardDmgValue", damage); set(u, "SameAttackID", h.id)
    end
end

-- Measured to its skin as well as to its root: V's catch reaches 2.25 m, and its flesh is up to 0.9 m thick around the hip; a Behemoth's hip is 1.5 m behind its root, its tail 2.5 to 4.3 m. By the root alone nobody was near when V stood at its rear,
-- and he did the combo, which catches nothing (K, v0.32.1: neither the ride nor the finish).
local BODY, SKIN = { "Hip", "Chest", "Head", "Tail01", "Tail03", "Tail06", "L_Foot", "R_Foot" }, 3.2
local function weakenedNear(v)                           -- an enemy that V's own attack would finish
    local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); if not list then return false end
    local t = v:call("get_GameObject"):call("get_Transform"); local p, z = t:call("get_Position"), t:call("get_AxisZ")
    local function near(q, reach)
        local x, y, w = q.x - p.x, q.y - p.y, q.z - p.z; local d = math.sqrt(x * x + w * w)
        return d < reach and math.abs(y) < 3.0 and (d < 1.0 or (x * z.x + w * z.z) / d > 0.3)
    end
    for i = 0, list:call("get_Count") - 1 do
        local e = list:call("get_Item", i); local hc = e and e:call("get_cachedHitController")
        if hc and hc:call("isStateDying") then
            local its = e:call("get_GameObject"):call("get_Transform"); if near(its:call("get_Position"), REACH) then return true, e end
            for _, n in ipairs(BODY) do local j = its:call("getJointByName", n); if j and near(j:call("get_Position"), SKIN) then return true, e end end
        end
    end
    return false
end

shared.ready, shared.weakenedNear = ready, weakenedNear  -- for Mirage Edge
function shared.cane(v, hit) numbers(v, hit); active = hit end

re.on_pre_application_entry("UpdateMotion", function()
    local v = getV(); if not v then last, active, through = nil, nil, false; if #changed > 0 then pcall(putBack) end; return end
    guarded("update", function()
        local m = (tune.enabled or active) and ready(v); if not m then return end
        local l = m:call("getLayer", 0); local b, id, f = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame")
        if b == SWING_BANK and id == AIR then
            if last ~= "air" or f < at then
                if through then putBack() end
                through = tune.enabled and not shared.mirage and (v:call("get_devilTriggerGauge") >= MIN_DT or powered(v))
                if through and not weakenedNear(v) then guarded("air numbers", airNumbers, v) end      -- near a weakened one it may be the finish: nothing changed
            end
        elseif last == "air" and through then through = false; putBack() end
        if b == SWING_BANK and id == SWING and (last ~= "swing" or f < at) then
            local hit = last == ONE and TWO or ONE
            why = string.format("DT %.0f, powered %s, weakened enemy near %s, Mirage Edge %s, on %s", v:call("get_devilTriggerGauge"), tostring(powered(v)), tostring(weakenedNear(v)), tostring(shared.mirage ~= nil and shared.mirage ~= false), tostring(tune.enabled))
            if tune.enabled and not shared.mirage and (v:call("get_devilTriggerGauge") >= MIN_DT or powered(v)) and not weakenedNear(v) then
                l:call("changeMotion", BANK, hit, 0.0, hit == ONE and BLEND or 4.0, 2, 1)       -- CrossFade, Smooth
                numbers(v, hit); b, id = l:call("get_MotionBankID"), l:call("get_MotionID"); active = hit
            end
        end
        local now = b == BANK and id or b == EDGE and AGAIN[id] or b == SWING_BANK and (id == SWING and "swing" or id == AIR and "air" or (id == BOUNCE or id == BOUNCE_AIR) and "bounce") or "other"
        if now == "bounce" and last ~= "bounce" then L("CHECK bounced off (%d) with %.0f DT; the last swing: %s", id, v:call("get_devilTriggerGauge"), why); why = "none since" end
        if now == "bounce" and last ~= "bounce" and shared.refuse and v:call("get_devilTriggerGauge") < MIN_DT and not powered(v) then shared.refuse(v:call("get_devilTriggerGauge")) end      -- why it bounces off
        last, at = now, f
        if active and type(now) ~= "number" then active = nil; putBack() end
    end)
end)

sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0200.VFinishAttackCondition"):get_method("evaluate"), function(args)
    local no = false; if through then guarded("through", function() no = sdk.to_managed_object(args[2]):read_dword(CHECK) == REPAIRED end) end
    thread.get_hook_storage().no = no
end, function(r) return thread.get_hook_storage().no and sdk.to_ptr(0) or r end)

-- a weakened enemy that gets hit anyway stays weakened
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    if not active then return end
    guarded("hit", function()
        local v = getV(); local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController")
        if not v or not from or from:get_address() ~= v:call("get_cachedHitController"):get_address() then return end
        if sdk.to_managed_object(args[2]):call("isStateDying") then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end
    end)
end, function(r) return r end)
re.on_script_reset(function() pcall(putBack) end)

return function()                                        -- the menu
    if not imgui.tree_node("Cane combo") then return end
    local c, x = imgui.checkbox("Cane attack hits like Vergil's scabbard, in the air V's own goes through (three bars of DT, or powered up by his taunt; else it bounces off)", tune.enabled); if c then tune.enabled = x; save() end
    imgui.tree_pop()
end
