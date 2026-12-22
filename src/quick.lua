-- Moves that let go of V and Shadow sooner (K, 2026-12-21: more responsiveness). The game keeps in each motion's track from which frame something may follow; here the same switches are set earlier while that
-- motion plays, and remembered for the five frames before, as the game does. No file of the game's is replaced. The game's own frames: docs/IDEAS.md.
local V_KEYS, HER_KEYS = { "Command", "Jump", "Provoke", "All" }, { "NormalAttack", "CommandAttack" }
local SOONER = {                                         -- bank, motion: from, the game's own, why there
    V = { [0] = { [2510] = { 45, 65 } },                 -- Griffon's back dodge: the fast pull is over at 44; his dodge on foot lets go at 50
          [20] = { [1100] = { 24, 45 }, [2100] = { 30, 45 } } },     -- Shadow and Griffon called in the air: once their tattoos have left him (they are out by 15 and 20)
    Shadow = { [20] = { [11] = { 116, 140 } } },         -- Combo B's second part: the last bite is over at 92, and Combo A's finisher lets her go 24 frames after its last hit
}
local BEFORE = 5
local failed = {}
local function L(fmt, ...) log.info(string.format("[UBW quick] " .. fmt, ...)) end
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local function sooner(moves, keys, layer, track)
    local ids = moves[layer:call("get_MotionBankID")]; local m = ids and ids[layer:call("get_MotionID")]; if not m then return end
    local f = layer:call("get_Frame"); if f < m[1] - BEFORE or f >= m[2] then return end
    local t = track(); if not t then return end
    for _, k in ipairs(keys) do t:set_field(k .. "Reserve", f < m[1]); t:set_field(k .. "Start", f >= m[1]) end
end
re.on_pre_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then return end
    guarded("V", function() sooner(SOONER.V, V_KEYS, v:call("get_cachedMotion"):call("getLayer", 0), function() return v:call("get_playerTrack") end) end)
    guarded("Shadow", function()
        local s = v:call("get_shadow"); local c = s and s:call("get_cachedServantController"); local l = c and c:call("get_cachedMotion"):call("getLayer", 0)
        if l then sooner(SOONER.Shadow, HER_KEYS, l, function() return c:call("getServantTrack", 0) end) end
    end)
end)

-- CHECK (to be taken out): a familiar that does not come when called, and summons in the air near the ground
do
    local NAME, GET, ENABLED = { [1] = "Shadow", [2] = "Griffon" }, { [1] = "get_shadow", [2] = "get_griffon" }, { [1] = "<isEm5801Enable>k__BackingField", [2] = "<isEm5800Enable>k__BackingField" }
    local waits, last, age, seen, air = {}, {}, 0, nil, nil
    local function b(k) return "<" .. k .. ">k__BackingField" end
    local function at(o, layer) local f = o:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", layer)) or "?" end
    local floor = 0.0; local function height(v) local y = v:call("get_position").y; if v:call("isGround") then floor = y end; return y - floor end      -- over where he last stood
    local function told(v, flag)
        local s = v:call(GET[flag]); local c = s and s:call("get_cachedServantController"); if not c then return "no controller" end
        local o = c:get_field(b("order"))
        return string.format("enabled %s, status %s, at %s, order %s/%s, revive %.1f, wind %.1f, reserve %s, setup %s, ban %.2f; V at %s / %s", tostring(v:get_field(ENABLED[flag])), tostring(c:get_field(b("status"))), at(s, 0),
            o and tostring(o:get_field("Enable")) or "-", o and tostring(o:get_field("Type")) or "-", c:get_field(b("reviveTimer")), c:get_field(b("windRetreatBanSummonsTimer")), tostring(c:get_field(b("isRetreatReserve"))),
            tostring(c:get_field(b("isSetup"))), v:get_field(b("instructionBanTimer")), at(v, 0), at(v, 2))
    end
    local function status(v, flag) local s = v:call(GET[flag]); local c = s and s:call("get_cachedServantController"); return c and c:get_field(b("status")) end
    shared.pressed = function(flag, ours)                -- before the game acts on it
        guarded("press", function() local v = getV(); if v and not ours and #waits < 8 then
            waits[#waits + 1] = { flag = flag, f = 0, st = status(v, flag), air = not v:call("isGround"), h = height(v), node = at(v, 0), at = v:call("get_cachedMotion"):call("getLayer", 0):call("get_Frame"), all = v:call("get_playerTrack"):get_field("AllStart") }
        end end)
    end
    local told_ = false                                  -- when the game lets a familiar appear in which way, once
    local function conditions(v)
        local list = v:get_field("CharacteristicParameter"):get_field("ServantAppear"):get_field("Shadow"):get_field("ConditionsList")
        for i = 0, list:call("get_Count") - 1 do local x = list:call("get_Item", i); local d = x:get_field("TargetDistance"); local h = x:get_field("MyHeight")
            L("CHECK Shadow appears %s (action %s): status %s, distance %.1f to %.1f, angle %.0f, height %.1f to %.1f", tostring(x:get_field("Appear")), tostring(x:get_field("Action")), tostring(x:get_field("CheckStatus")), d.s, d.r, x:get_field("TargetAngleRange"), h.s, h.r) end
    end
    re.on_application_entry("UpdateBehavior", function()
        local ok, v = pcall(getV); if not ok or not v then waits, seen, air = {}, nil, nil; return end
        guarded("check", function()
            if not told_ then told_ = true; guarded("conditions", conditions, v) end
            if seen ~= v:get_address() then seen, age, last = v:get_address(), 0, {} end; age = age + 1; height(v)
            if age < 7200 then for flag = 1, 2 do
                local now = tostring(v:get_field(ENABLED[flag])) .. "/" .. tostring(status(v, flag))
                if last[flag] ~= now then last[flag] = now; L("CHECK %.1f s: %s enabled/status %s", age / 60, NAME[flag], now) end
            end end
            for i = #waits, 1, -1 do
                local w = waits[i]; w.f = w.f + 1; local st = status(v, w.flag)
                if w.st == 1 or w.st == 2 then table.remove(waits, i)
                elseif w.f == 4 then L("CHECK %s called %s, %.2f m up, from %s frame %.0f (free %s): status %s, V at %s", NAME[w.flag], w.air and "in the air" or "on the ground", w.h, w.node, w.at, tostring(w.all), tostring(st), at(v, 0))
                elseif w.f >= 45 then table.remove(waits, i); if st ~= 1 and st ~= 2 then L("CHECK %s pressed, not out after 45 frames (status was %s): %s", NAME[w.flag], tostring(w.st), told(v, w.flag)) end end
            end
            local n = at(v, 0); local is = n:find("^SummonShadow%.Air") or n:find("^SummonGriffon%.Air")
            if is then local h = height(v); air = air or { from = h, low = h }; air.f, air.low = v:call("get_cachedMotion"):call("getLayer", 0):call("get_Frame"), math.min(air.low, h)
            elseif air then L("CHECK air summon from %.2f m (lowest %.2f) left at frame %.0f for %s, %.2f m up, ground %s", air.from, air.low, air.f, n, height(v), tostring(v:call("isGround"))); air = nil end
        end)
    end)
end
