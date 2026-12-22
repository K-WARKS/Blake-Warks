-- TEMPORARY, for working on the Behemoth ride (K, 2026-12-22): a button that puts a Behemoth before V with one point of health left, so that the next hit of a familiar weakens it, as any does. Goes when the ride is done.
-- The game's own list of enemies (EnemyManager.PrefabManager) loads it if the mission hasn't.
local ID, AWAY, PATIENCE = 12, 6.0, 1200                 -- EnemyID.Em0400; metres before V; frames to wait for it
local function L(fmt, ...) log.info(string.format("[UBW behemoth] " .. fmt, ...)) end
local job, said = nil, "none yet"                        -- { f, go: it is there, but not hurt yet }
local function prefabs() return sdk.get_managed_singleton("app.EnemyManager"):get_field("PrefabManager") end
local function work()
    local v = getV(); if not v then job = nil; return end; job.f = job.f + 1
    if job.f > PATIENCE then said = job.go and "it is there, but its health can't be found" or "it doesn't load here"; L("CHECK %s", said); job = nil; return end
    if not job.go then
        local p = prefabs():call("getPrefab", ID); if not p or not p:call("get_Ready") then return end
        local t = v:call("get_GameObject"):call("get_Transform"); local a, z = t:call("get_Position"), t:call("get_AxisZ")
        job.go = p:call("instantiate(via.vec3)", Vector3f.new(a.x + z.x * AWAY, a.y + 0.2, a.z + z.z * AWAY)); if not job.go then error("nothing came of it") end
        job.go = job.go:add_ref(); job.at = job.f; said = "waking up"; L("CHECK there after %d frames", job.f); return
    end
    if job.f < job.at + 30 then return end
    local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); if not list then return end
    for i = 0, list:call("get_Count") - 1 do
        local e = list:call("get_Item", i)
        if e and e:call("get_GameObject"):get_address() == job.go:get_address() then
            local hc = e:call("get_cachedHitController"); local hp = hc and hc:call("get_hitPoint") or 0.0; if hp <= 0.0 then return end
            if hp > 1.0 then hc:call("addHp", 1.0 - hp, true); return end      -- while it wakes up nothing is taken from it: again
            if not job.free then job.free = true; e:call("setAllBreakCore"); e:call("setAllBreakPartsControlOnly"); return end      -- its chains and armour off, as the game does it (Em0400ArmorDestruction)
            said = string.format("ready: %.0f of %.0f health", hc:call("get_hitPoint"), hc:call("get_maxHitPoint")); L("CHECK %s, armour %s", said, tostring(e:get_field("Armor"))); job = nil; return
        end
    end
end
re.on_pre_application_entry("UpdateBehavior", function()
    if not job then return end; local ok, e = pcall(work); if not ok then L("error: %s", tostring(e)); said, job = "error, see the log", nil end
end)
return function()
    if imgui.button("For testing: a Behemoth without its chains, nearly weakened") and not job then
        local ok, e = pcall(function() prefabs():call("requestLoad", ID, false) end)
        if ok then job, said = { f = 0 }, "loading" else L("error: %s", tostring(e)); said = "error, see the log" end
    end
    imgui.same_line(); imgui.text(said)
end
