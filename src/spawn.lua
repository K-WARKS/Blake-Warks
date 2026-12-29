-- TEMPORARY, for working on the demon capture (K, 2026-12-28): buttons that put a demon before V, already weakened, and one that weakens every demon near him; keys too. Goes when the capture is done.
-- The game's own list of enemies (EnemyManager.PrefabManager) loads one if the mission hasn't. Weakened as the game does it (HitController.setForceDying), once it has woken up; where that does nothing, one point of health is left and the next hit of a familiar does it.
local KINDS = { { id = 6, name = "Empusa Queen", away = 7.0 }, { id = 15, name = "Proto Angelo", away = 7.0 }, { id = 12, name = "Behemoth", away = 9.0, chains = true } }
-- Others to fight, awake and unhurt, up to four at once (K, 2026-12-29: two strikers at a time can't be had in the Void). EnemyID, name; no bosses
local FOES = { { 0, "Hell Caina" }, { 1, "Hell Antenora" }, { 2, "Hell Judecca" }, { 3, "Empusa" }, { 4, "Green Empusa" }, { 5, "Red Empusa" }, { 6, "Empusa Queen" }, { 7, "Riot" }, { 8, "Chaos" }, { 9, "Fury" }, { 10, "Baphomet" }, { 11, "Lusachia" }, { 12, "Behemoth" }, { 13, "Nobody" }, { 14, "Scudo Angelo" }, { 15, "Proto Angelo" }, { 16, "Death Scissors" }, { 17, "Bat (em0800)" }, { 18, "Bat, breathes fire (em0801)" } }
local LIST = {}; for i, x in ipairs(FOES) do LIST[i] = x[2] end; local foe, many = 1, 2
local PATIENCE, NEAR, KEY, WHICH = 1200, 25.0, 117, "F6"       -- frames to wait for one; metres; the key that weakens all of them (via.hid.KeyboardKey)
local function L(fmt, ...) log.info(string.format("[UBW spawn] " .. fmt, ...)) end
local NONE, KEYS = Vector4f.new(0.0, 0.0, 0.0, 0.0), sdk.find_type_definition("via.hid.Keyboard")      -- "no time given" (a Nullable, 8 bytes of nothing): the game reads it through a pointer, with a plain 0 it failed each time (v0.44.0)
local job, said = nil, ""                                -- { f, k, go: it is there }
local function prefabs() return sdk.get_managed_singleton("app.EnemyManager"):get_field("PrefabManager") end
local function each(f)
    local list = sdk.get_managed_singleton("app.EnemyManager"):call("getAliveEnemyList"); if not list then return end
    for i = 0, list:call("get_Count") - 1 do local e = list:call("get_Item", i); if e and f(e) then return end end
end
local function weaken(e)                                 -- true once there is nothing left to do
    local hc = e:call("get_cachedHitController"); local hp = hc and hc:call("get_hitPoint") or 0.0; if hp <= 0.0 then return false end; if hc:call("isStateDying") then return true end
    if hp > 1.0 then hc:call("addHp", 1.0 - hp, true); return false end      -- while it wakes up nothing is taken from it: again
    local ok, x = pcall(hc.call, hc, "setForceDying", false, true, NONE); L("CHECK %s: weakened %s", e:get_type_definition():get_full_name(), ok and tostring(hc:call("isStateDying")) or tostring(x)); return true
end
local function work()
    local v = getV(); if not v then job = nil; return end; job.f = job.f + 1; local k = job.k
    if job.f > PATIENCE then said = job.go and "it is there, but can't be weakened" or "it doesn't load here"; L("CHECK %s", said); job = nil; return end
    if not job.go then
        local p = prefabs():call("getPrefab", k.id); if not p or not p:call("get_Ready") then return end
        local t = v:call("get_GameObject"):call("get_Transform"); local a, z = t:call("get_Position"), t:call("get_AxisZ")
        if k.n then                                      -- in a fan before him
            for i = 1, k.n do local s = math.rad((i - (k.n + 1) / 2) * 30.0); local x, y = z.x * math.cos(s) + z.z * math.sin(s), z.z * math.cos(s) - z.x * math.sin(s); if not p:call("instantiate(via.vec3)", Vector3f.new(a.x + x * k.away, a.y + 0.2, a.z + y * k.away)) then error("nothing came of it") end end
            said = k.n .. " x " .. k.name; L("CHECK %s", said); job = nil; return
        end
        job.go = p:call("instantiate(via.vec3)", Vector3f.new(a.x + z.x * k.away, a.y + 0.2, a.z + z.z * k.away)); if not job.go then error("nothing came of it") end
        job.go = job.go:add_ref(); job.at = job.f; said = "waking up"; return
    end
    if job.f < job.at + 60 then return end
    each(function(e)
        if e:call("get_GameObject"):get_address() ~= job.go:get_address() then return end
        if k.chains and not job.free then job.free = true; e:call("setAllBreakCore"); e:call("setAllBreakPartsControlOnly"); return true end      -- its chains and armour off, as the game does it (Em0400ArmorDestruction)
        if weaken(e) then said = k.name .. " is ready"; job = nil end; return true
    end)
end
local all = 0                                            -- frames left in which all near are being weakened
local function everybody()
    all = all - 1; local v = getV(); if not v then return end; local p = v:call("get_position")
    each(function(e) local q = e:call("get_position"); if (q.x - p.x) ^ 2 + (q.z - p.z) ^ 2 < NEAR * NEAR then weaken(e) end end)
end
local function pressed()                                 -- from the game's own keyboard: REFramework's is_key_down gets nothing here (F6 in v0.44.0, F7 before)
    local s = sdk.get_native_singleton("via.hid.Keyboard"); local dev = s and sdk.call_native_func(s, KEYS, "get_MergedDevice"); return dev ~= nil and dev:call("isTrigger", KEY) == true
end
local dead = false
re.on_pre_application_entry("UpdateBehavior", function()
    if not dead then local ok, x = pcall(pressed); if not ok then dead = true; L("no keyboard: %s", tostring(x)) elseif x then all = 5; said = "weakened all near"; L("CHECK %s", WHICH) end end
    if job then local ok, e = pcall(work); if not ok then L("error: %s", tostring(e)); said, job = "error, see the log", nil end end
    if all > 0 then local ok, e = pcall(everybody); if not ok then L("error: %s", tostring(e)); said, all = "error, see the log", 0 end end
end)
return function()
    if not imgui.tree_node("For testing: demons") then return end
    for _, k in ipairs(KINDS) do
        if imgui.button("Weakened " .. k.name) and not job then
            local ok, e = pcall(function() prefabs():call("requestLoad", k.id, false) end); if ok then job, said = { f = 0, k = k }, "loading" else L("error: %s", tostring(e)); said = "error, see the log" end
        end
        imgui.same_line()
    end
    if imgui.button("Weaken all demons near (" .. WHICH .. ")") then all = 5; said = "weakened all near" end
    local c, x = imgui.combo("To fight", foe, LIST); if c then foe = x end; c, x = imgui.slider_int("How many", many, 1, 4); if c then many = x end
    if imgui.button("Spawn them") and not job then
        local ok, e = pcall(function() prefabs():call("requestLoad", FOES[foe][1], false) end); if ok then job, said = { f = 0, k = { id = FOES[foe][1], name = FOES[foe][2], n = many, away = 6.0 } }, "loading" else L("error: %s", tostring(e)); said = "error, see the log" end
    end
    imgui.text(said); imgui.tree_pop()
end
