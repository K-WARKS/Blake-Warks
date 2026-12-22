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
-- CHECK: what is there during the game's ride, to build ours on: its own motions (bank 20 its attacks, 1 its walking), the clock of its weakness, V's place on its jaw
local ride = nil
local function look()
    local v = getV(); local f = v and v:get_field("<cachedMotionFSM2>k__BackingField"); local n = f and tostring(f:call("getCurrentNodeName", 0)) or ""
    if not n:find("Em0400.", 1, true) then if ride then L("CHECK ride over after %d frames, for %s", ride.f, n); ride = nil end; return end
    if not ride then
        ride = { f = 0 }; local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); local p, best = v:call("get_position"), 1e9
        for i = 0, list:call("get_Count") - 1 do local e = list:call("get_Item", i)
            if e and e:get_type_definition():get_full_name() == "app.Em0400" then local q = e:call("get_position"); local d = (q.x - p.x) ^ 2 + (q.z - p.z) ^ 2; if d < best then best, ride.e = d, e end end end
        if not ride.e then L("CHECK ride: no Behemoth in the list"); return end
        local m, has = ride.e:call("get_cachedMotion"), {}
        for _, x in ipairs({ { 20, 10 }, { 20, 20 }, { 20, 30 }, { 20, 40 }, { 20, 50 }, { 20, 111 }, { 1, 51 }, { 0, 5 }, { 4000, 10 } }) do has[#has + 1] = string.format("%d/%d %s", x[1], x[2], tostring(m:call("hasMotion(System.UInt32, System.UInt32)", x[1], x[2]))) end
        L("CHECK ride: %s; armour %s; motions %s", n, tostring(ride.e:get_field("Armor")), table.concat(has, ", ")); ride.jaw = ride.e:call("get_GameObject"):call("get_Transform"):call("getJointByName", "JoeU")
    end
    ride.f = ride.f + 1; if ride.f % 60 ~= 1 or not ride.e then return end
    local l, hc, p, q = ride.e:call("get_cachedMotion"):call("getLayer", 0), ride.e:call("get_cachedHitController"), v:call("get_position"), ride.e:call("get_position"); local j = ride.jaw and ride.jaw:call("get_Position") or q
    L("CHECK ride %d: %s, it plays %d/%d at %.0f, weak for %.0f of %.0f, V from its root %.2f %.2f %.2f, its jaw %.2f %.2f %.2f", ride.f, n, l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame"), hc:call("getDyingTimer"), hc:call("getMaxDyingTime"),
        p.x - q.x, p.y - q.y, p.z - q.z, j.x - q.x, j.y - q.y, j.z - q.z)
end
local told = false
re.on_application_entry("UpdateMotion", function() local ok, e = pcall(look); if not ok and not told then told = true; L("look error: %s", tostring(e)) end end)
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
