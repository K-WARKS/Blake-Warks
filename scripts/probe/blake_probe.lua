-- Blake-Warks probe: book button timing, V's FSM nodes, and one Lua-triggered voice line. TEMPORARY.
-- v0.5.0-probe
-- Reads only, except: once per book, on the End phase, asks V's WwiseContainer to play request
-- 1947678887 ("The hours of folly are measur'd by the clock...") to prove Lua can pick V's lines.
local TAG = "[BLAKE] "
local function L(s) log.info(TAG .. s) end
local t0 = os.clock()
local function now() return os.clock() - t0 end

local PI = sdk.find_type_definition("app.PadInput")
local DTR = PI:get_field("DTRecovery"):get_data(nil)
local TEST_REQ = 1947678887

local function getV()
    local pm = sdk.get_managed_singleton("app.PlayerManager"); if not pm then return nil end
    local p = pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerV" then return p end
end
local function bindBits(pad, flag)
    local idx = 0; local f = flag
    while f > 1 do f = f // 2; idx = idx + 1 end
    local arr = pad:get_field("<keyAssignArray>k__BackingField"); if not arr then return 0 end
    local ok, v = pcall(arr.get_element, arr, idx)
    if not ok or v == nil then return 0 end
    if type(v) ~= "number" then local ok2, x = pcall(v.get_field, v, "value__"); v = ok2 and x or 0 end
    return v
end
local function comp(v, tname)
    local ok, c = pcall(function() return v:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof(tname)) end)
    return ok and c or nil
end

local loggedParam, held, lastNodes, watch = false, false, "", 0
local tested = {}
local pending_test = false

re.on_frame(function()
    local v = getV(); if not v then return end
    if not loggedParam then
        local ok, at = pcall(function() return v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("DTRecovery"):get_field("ActivetionTime") end)
        L("DTRecovery flag=" .. tostring(DTR) .. " ActivetionTime=" .. tostring(ok and at or "?")); loggedParam = true
    end
    local pad = v:call("get_padInput")
    if pad then
        local bits = bindBits(pad, DTR)
        local h = bits ~= 0 and ((pad:get_field("<padButton>k__BackingField") or 0) & bits) ~= 0
        if h ~= held then held = h; watch = os.clock() + 30
            L(string.format("t=%.2f BOOK BUTTON %s (bits=%d)", now(), h and "DOWN" or "UP", bits)) end
        if held then
            local ok, pc = pcall(function() return v:call("get_dtRecoveryPress") end)
            if ok and pc then
                local tm, mx = pc:get_field("<timer>k__BackingField"), pc:get_field("<maxTimer>k__BackingField")
                if math.floor((tm or 0) * 4) ~= math.floor(((tm or 0) - 1/60) * 4) then
                    L(string.format("t=%.2f   press timer=%.2f max=%.2f", now(), tm or -1, mx or -1)) end
            end
        end
    end
    if os.clock() > watch then return end
    local fsm = comp(v, "via.motion.MotionFsm2")
    if fsm then
        local names = {}
        for tid = 0, 3 do
            local ok, n = pcall(function() return fsm:call("getCurrentNodeName", tid) end)
            names[#names + 1] = ok and tostring(n) or "-"
        end
        local s = table.concat(names, " | ")
        if s ~= lastNodes then lastNodes = s; L(string.format("t=%.2f FSM %s", now(), s)) end
    end
end)

local td = sdk.find_type_definition("app.fsm2.player.pl0200.VBookAction")
local last = {}
sdk.hook(td:get_method("start"), function(args)
    watch = os.clock() + 30; L(string.format("t=%.2f VBookAction start", now()))
end, function(r) return r end)
sdk.hook(td:get_method("update"), function(args)
    local me = sdk.to_managed_object(args[2]); if not me then return end
    local a = me:get_address()
    local ok, ph = pcall(function() return me:call("get_phase") end)
    ph = ok and ph or "-"
    if last[a] ~= ph then last[a] = ph
        L(string.format("t=%.2f VBookAction phase=%s", now(), tostring(ph)))
        if ph == 3 and not tested[a] then tested[a] = true; pending_test = true end
    end
end, function(r) return r end)
sdk.hook(td:get_method("end"), function(args)
    local me = sdk.to_managed_object(args[2]); if me then last[me:get_address()] = nil; tested[me:get_address()] = nil end
    L(string.format("t=%.2f VBookAction end", now()))
end, function(r) return r end)

-- the trigger test runs on the next frame, outside the hook
re.on_frame(function()
    if not pending_test then return end
    pending_test = false
    local v = getV(); if not v then return end
    local wc = comp(v, "via.wwise.WwiseContainer")
    if not wc then L("test: no WwiseContainer on V") return end
    local ok1, ex = pcall(function() return wc:call("exists(System.UInt32)", TEST_REQ) end)
    local ok2, err = pcall(function() wc:call("trigger(System.UInt32)", TEST_REQ) end)
    L(string.format("t=%.2f test trigger req=%d exists=%s call=%s %s", now(), TEST_REQ, tostring(ok1 and ex), tostring(ok2), ok2 and "" or tostring(err)))
end)
L("probe loaded")
