-- Blake-Warks probe: times V's book taunt against the taunt button and his animation. TEMPORARY.
-- v0.4.0-probe
-- Read-only: polls once per frame, hooks only VBookAction (the same hooks v0.1/v0.3 ran safely).
local TAG = "[BLAKE] "
local function L(s) log.info(TAG .. s) end
local t0 = os.clock()
local function now() return os.clock() - t0 end

local PI = sdk.find_type_definition("app.PadInput")
local PROVOKE = PI:get_field("Provoke"):get_data(nil)

local function getV()
    local pm = sdk.get_managed_singleton("app.PlayerManager"); if not pm then return nil end
    local p = pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerV" then return p end
end

local function tauntBits(pad)
    local idx = 0; local f = PROVOKE
    while f > 1 do f = f // 2; idx = idx + 1 end
    local arr = pad:get_field("<keyAssignArray>k__BackingField"); if not arr then return 0 end
    local ok, v = pcall(arr.get_element, arr, idx)
    if not ok or v == nil then return 0 end
    if type(v) ~= "number" then local ok2, x = pcall(v.get_field, v, "value__"); v = ok2 and x or 0 end
    return v
end

local function layer0(v)
    local ok, r = pcall(function()
        local m = v:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("via.motion.Motion"))
        local l = m:call("getLayer", 0)
        return { bank = l:call("get_MotionBankID"), id = l:call("get_MotionID"), f = l:call("get_Frame"),
                 e = l:call("get_EndFrame"), s = l:call("get_Speed") }
    end)
    return ok and r or nil
end
local function fmt(m) return m and string.format("bank=%d mot=%d f=%.1f/%.1f spd=%.2f", m.bank, m.id, m.f, m.e, m.s) or "motion=?" end

local held, lastMot, watch, nextTick = false, nil, 0, 0
local book = nil

re.on_frame(function()
    local v = getV(); if not v then return end
    local pad = v:call("get_padInput")
    if pad then
        local bits = tauntBits(pad)
        local btn = pad:get_field("<padButton>k__BackingField") or 0
        local h = bits ~= 0 and (btn & bits) ~= 0
        if h ~= held then held = h; watch = os.clock() + 25
            L(string.format("t=%.2f TAUNT %s  %s", now(), h and "DOWN" or "UP", fmt(layer0(v)))) end
    end
    if os.clock() > watch and not book then return end
    local m = layer0(v); if not m then return end
    local key = m.bank .. ":" .. m.id
    if key ~= lastMot then lastMot = key; L(string.format("t=%.2f MOTION %s", now(), fmt(m))) end
    if os.clock() >= nextTick then nextTick = os.clock() + 0.25
        local tr = ""
        if book then pcall(function()
            local tt = book:call("get_trgTrack")
            tr = string.format(" trg=%d prev=%.1f next=%.1f", tt:get_field("Index"), tt:get_field("<prevFrame>k__BackingField"), tt:get_field("<nextFrame>k__BackingField"))
        end) end
        L(string.format("t=%.2f tick %s%s", now(), fmt(m), tr))
    end
end)

local td = sdk.find_type_definition("app.fsm2.player.pl0200.VBookAction")
local last = {}
sdk.hook(td:get_method("start"), function(args)
    book = sdk.to_managed_object(args[2]); watch = os.clock() + 25
    local v = getV(); L(string.format("t=%.2f VBookAction start  %s", now(), v and fmt(layer0(v)) or ""))
end, function(r) return r end)
sdk.hook(td:get_method("update"), function(args)
    local me = sdk.to_managed_object(args[2]); if not me then return end
    local a = me:get_address()
    local ok, ph = pcall(function() return me:call("get_phase") end)
    ph = ok and ph or "-"
    if last[a] ~= ph then last[a] = ph
        local v = getV(); L(string.format("t=%.2f VBookAction phase=%s  %s", now(), tostring(ph), v and fmt(layer0(v)) or "")) end
end, function(r) return r end)
sdk.hook(td:get_method("end"), function(args)
    local me = sdk.to_managed_object(args[2]); if me then last[me:get_address()] = nil end
    book = nil; L(string.format("t=%.2f VBookAction end", now()))
end, function(r) return r end)
L("probe loaded, Provoke flag=" .. tostring(PROVOKE))
