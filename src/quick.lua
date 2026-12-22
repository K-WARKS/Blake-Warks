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
    local waits, last, age, seen, air, came = {}, {}, 0, nil, nil, {}
    local function b(k) return "<" .. k .. ">k__BackingField" end
    local function at(o, layer) local f = o and o:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", layer)) or "?" end
    local function height(v) return v:call("get_groundHeight") end      -- over the ground, as the game measures it
    local function told(v, flag)
        local s = v:call(GET[flag]); local c = s and s:call("get_cachedServantController"); if not c then return "no controller" end
        local o = c:get_field(b("order"))
        return string.format("enabled %s, status %s, at %s, order %s/%s, revive %.1f, wind %.1f, reserve %s, setup %s, ban %.2f; V at %s / %s", tostring(v:get_field(ENABLED[flag])), tostring(c:get_field(b("status"))), at(s, 0),
            o and tostring(o:get_field("Enable")) or "-", o and tostring(o:get_field("Type")) or "-", c:get_field(b("reviveTimer")), c:get_field(b("windRetreatBanSummonsTimer")), tostring(c:get_field(b("isRetreatReserve"))),
            tostring(c:get_field(b("isSetup"))), v:get_field(b("instructionBanTimer")), at(v, 0), at(v, 2))
    end
    local function status(v, flag) local s = v:call(GET[flag]); local c = s and s:call("get_cachedServantController"); return c and c:get_field(b("status")) end
    local dead, told2 = {}, 0
    local function layer0(o) local c = o:call("get_cachedMotion"); return c and c:call("getLayer", 0) end
    local function hers_(v, flag)
        local s = v:call(GET[flag]); local c, l = s:call("get_cachedServantController"), layer0(s); local o, t = c:get_field(b("order")), c:call("getServantTrack", 0)
        local on = {}; for _, k in ipairs({ "NormalAttack", "ComboAttack", "CommandAttack", "All" }) do if t and t:get_field(k .. "Start") then on[#on + 1] = k end end
        return string.format("at %s, motion %d/%d frame %.0f of %.0f, drawn %s, status %s, cancelBlock %s, isCancel %s, reserve %s, mode %s, order '%s' type %s, may %s, %.1f m from V", at(s, 0), l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame"), l:call("get_EndFrame"),
            tostring(s:call("get_drawSelf")), tostring(c:get_field(b("status"))), tostring(c:get_field(b("cancelBlock"))), tostring(c:get_field(b("isCancel"))), tostring(c:get_field(b("cancelReserveBit"))), tostring(c:get_field(b("battleMode"))), tostring(o and o:get_field("Action")), tostring(o and o:get_field("Type")),
            #on > 0 and table.concat(on, "+") or "nothing", math.sqrt(c:call("get_ownerLengthSq")))
    end
    local function hers(v, flag) local ok, x = pcall(hers_, v, flag); return ok and x or "?? " .. tostring(x) end
    local function idle(n) return n == "?" or n:find("^Wait") ~= nil or n:find("^Move") ~= nil or n:find("^WarpReturn") ~= nil end      -- what she does unasked
    local function held(c, k) local ok, x = pcall(function() local h = c:call("get_uv" .. k); return tostring(h:call("get_data")) end); return ok and x or "?" end
    local function follow(v)
        for i = #dead, 1, -1 do local d = dead[i]; d.f = d.f + 1; local now = at(v:call(GET[d.flag]), 0)
            if d.f == 1 then d.saw = v:call("get_padInput"):get_field(b("buttonTriggerFlags")) & d.flag ~= 0 end
            if not idle(now) then table.remove(dead, i)
            elseif d.f >= 40 then table.remove(dead, i); if told2 < 60 then told2 = told2 + 1; local c = v:call(GET[d.flag]):call("get_cachedServantController"); L("CHECK %s pressed at %s, no answer in 40 frames (the game saw it: %s): %s; auto %s, attack flag %s, barred %s; V at %s / %s", NAME[d.flag], d.node, tostring(d.saw), hers(v, d.flag), held(c, "AutoModeStartAction"), held(c, "AttackCancel00"), tostring(v:call(GET[d.flag]):call("isTag", 0xfca25e62, 0)), at(v, 0), at(v, 2)) end end
        end
    end
    -- A press the game leaves unanswered while the familiar is in the tattoos (K: Shadow, now and then; log 2026-12-22 10:51 and 10:58: status 0, V free, no gesture, no summon). How far does it get? One line per frame for the frames after such a press.
    local gate, asks, told3 = {}, {}, 0
    local PV = sdk.find_type_definition("app.PlayerV")
    local function mine(args) return seen ~= nil and sdk.to_int64(args[2]) == seen end
    sdk.hook(PV:get_method("updateCancel"), function(args) thread.get_hook_storage().m = mine(args); if #asks > 0 and mine(args) then guarded("gate", function() gate.run = true; gate.trig = getV():call("get_padInput"):get_field(b("buttonTriggerFlags")) end) end end,
        function(r) if thread.get_hook_storage().m and #asks > 0 then gate.ret = sdk.to_int64(r) & 1 end return r end)
    for name, m in pairs({ griffon = "updateGriffonCommandCancel", order = "updateShadowCancelOrder", attack = "updateShadowAttack" }) do
        sdk.hook(PV:get_method(m), function(args) thread.get_hook_storage().m = mine(args) end, function(r) if thread.get_hook_storage().m and #asks > 0 then gate[name] = sdk.to_int64(r) & 1 end return r end)
    end
    local function gates(v)                              -- every frame, after the behaviours
        if #asks == 0 then gate = {}; return end
        local g = gate; gate = {}
        local line = string.format("%s%s g%s o%s a%s r%s ges%s wind%s", g.run and "run" or "NOT RUN", g.trig and string.format(" trig %x", g.trig) or "", tostring(g.griffon), tostring(g.order), tostring(g.attack), tostring(g.ret), tostring(v:call("get_isInstructionGesture")), tostring(v:call("get_isWind")))
        for i = #asks, 1, -1 do local a = asks[i]; a.f = a.f + 1; if a.f <= 4 then a[#a + 1] = line end
            local n = at(v, 0)
            if a.out and (status(v, a.flag) == 0 or not idle(at(v:call(GET[a.flag]), 0))) or not a.out and (status(v, a.flag) ~= 0 or n:find("^Summon")) then table.remove(asks, i)
            elseif a.f >= 20 then table.remove(asks, i); if told3 < 20 then told3 = told3 + 1; L("CHECK %s's press lost%s, V at %s from %s, command %s: %s", NAME[a.flag], a.out and " (she is out)" or "", n, a.node, tostring(a.cmd), table.concat(a, " | ")) end end
        end
    end
    shared.pressed = function(flag, ours)                -- before the game acts on it
        guarded("press", function() local v = getV(); local st = v and status(v, flag)
            if v and not ours and (st == 1 or st == 2) and #dead < 4 and #asks < 4 then
                local n = at(v:call(GET[flag]), 0); if idle(n) then dead[#dead + 1] = { flag = flag, f = 0, node = n }; asks[#asks + 1] = { flag = flag, f = 0, out = true, node = at(v, 0), cmd = v:call(GET[flag]):call("get_cachedServantController"):get_field(b("commandType")) } end
            end
            if v and not ours and st == 0 and #asks < 4 then asks[#asks + 1] = { flag = flag, f = 0, node = at(v, 0), cmd = v:call(GET[flag]):call("get_cachedServantController"):get_field(b("commandType")) } end
            if v and not ours and #waits < 8 then
            waits[#waits + 1] = { flag = flag, f = 0, st = status(v, flag), air = not v:call("isGround"), h = height(v), node = at(v, 0), at = v:call("get_cachedMotion"):call("getLayer", 0):call("get_Frame"), all = v:call("get_playerTrack"):get_field("AllStart") }
        end end)
    end
    re.on_application_entry("UpdateBehavior", function()
        local ok, v = pcall(getV); if not ok or not v then waits, seen, air = {}, nil, nil; return end
        guarded("check", function()
            if seen ~= v:get_address() then seen, age, last, asks = v:get_address(), 0, {}, {} end; age = age + 1
            if age < 7200 then for flag = 1, 2 do
                local now = tostring(v:get_field(ENABLED[flag])) .. "/" .. tostring(status(v, flag))
                if last[flag] ~= now then last[flag] = now; L("CHECK %.1f s: %s enabled/status %s", age / 60, NAME[flag], now) end
            end end
            guarded("gates", gates, v)
            guarded("her", follow, v)
            for flag = 1, 2 do                           -- how it came: its first states
                local s, st = v:call(GET[flag]), status(v, flag); local c = came[flag]
                if st == 0 or st == 3 then came[flag] = { f = 0 } elseif s and c and c.f < 8 then c.f = c.f + 1; local x = at(s, 0)
                    if x ~= c.n and x ~= "Empty" then c.n = x; L("CHECK   %s comes as %s (appear %s)", NAME[flag], x, tostring(s:get_field(b("appearNo")))) end end
            end
            for i = #waits, 1, -1 do
                local w = waits[i]; w.f = w.f + 1; local st = status(v, w.flag)
                if w.st == 1 or w.st == 2 then table.remove(waits, i)
                elseif w.f == 4 then L("CHECK %s called %s, %.2f m up, from %s frame %.0f (free %s), target %.1f m: status %s, V at %s", NAME[w.flag], w.air and "in the air" or "on the ground", w.h, w.node, w.at, tostring(w.all), v:call("get_targetLengthXZ"), tostring(st), at(v, 0))
                elseif w.f >= 45 then table.remove(waits, i); if st ~= 1 and st ~= 2 then L("CHECK %s pressed, not out after 45 frames (status was %s): %s", NAME[w.flag], tostring(w.st), told(v, w.flag)) end end
            end
            local n = at(v, 0); local is = n:find("^SummonShadow%.Air") or n:find("^SummonGriffon%.Air")
            if is then local h = height(v); air = air or { from = h, low = h }; air.f, air.low = v:call("get_cachedMotion"):call("getLayer", 0):call("get_Frame"), math.min(air.low, h)
            elseif air then L("CHECK air summon from %.2f m (lowest %.2f) left at frame %.0f for %s, %.2f m up, ground %s", air.from, air.low, air.f, n, height(v), tostring(v:call("isGround"))); air = nil end
        end)
    end)
end
