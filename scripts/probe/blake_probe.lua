-- Blake-Warks probe: logs which sound V's book taunt triggers. TEMPORARY, remove after the test.
-- v0.1.0-probe
local TAG = "[BLAKE] "
local function L(s) log.info(TAG .. s) end

-- snd_pl0200_v.wel: game request id -> Wwise event id (pl0200_v.bnk)
local REQ = {
  [2541537] = 3062464706,
  [44954500] = 4236099644,
  [82336773] = 788726497,
  [91644935] = 3364018319,
  [133134609] = 4283875116,
  [137327889] = 2948471183,
  [210978380] = 1005035501,
  [253038723] = 436937259,
  [254077966] = 2887108733,
  [307927702] = 2677129183,
  [344111003] = 2257134368,
  [344867709] = 2317627970,
  [377730114] = 2527368556,
  [380615779] = 2693906872,
  [404658505] = 4033868382,
  [428266469] = 3918192501,
  [436663507] = 2677129182,
  [476654429] = 2693906870,
  [576811329] = 1378004378,
  [712725259] = 2057854585,
  [831446368] = 1904600023,
  [835200125] = 1289399096,
  [981119826] = 3274916781,
  [1029301137] = 2969440638,
  [1117272623] = 2969440609,
  [1150369818] = 3843939620,
  [1153793146] = 4029851936,
  [1165536672] = 3785754320,
  [1191586957] = 2511752155,
  [1207765364] = 1518643378,
  [1215186369] = 2332043285,
  [1219505638] = 349665328,
  [1225439925] = 2677129174,
  [1238538915] = 2279937116,
  [1278129495] = 1997676615,
  [1301213130] = 2677129178,
  [1302355015] = 2148913195,
  [1413408305] = 4200170105,
  [1415886990] = 1386477455,
  [1443756099] = 2004465646,
  [1444186820] = 3315716174,
  [1458380107] = 2759025262,
  [1545370321] = 4283875122,
  [1557041373] = 2660351595,
  [1619328297] = 2693906873,
  [1644030490] = 2693906866,
  [1715987554] = 2759025265,
  [1725306005] = 1848784481,
  [1799503268] = 2607908222,
  [1828051927] = 4132875522,
  [1841335093] = 2004746594,
  [1884727814] = 112875392,
  [1947678887] = 2315136824,
  [2018415240] = 3999034040,
  [2022880256] = 502630698,
  [2094382591] = 1840298046,
  [2095366049] = 1576105306,
  [2124597612] = 2759025264,
  [2132641937] = 2331613072,
  [2133204356] = 757260280,
  [2138005246] = 2677129175,
  [2158002379] = 2940718904,
  [2178124684] = 3357197912,
  [2330088108] = 983537218,
  [2431960552] = 2458404241,
  [2509697461] = 439014531,
  [2550145455] = 3945925112,
  [2558903053] = 2677129180,
  [2579334884] = 2949040668,
  [2586414268] = 2693906864,
  [2600295760] = 1806248676,
  [2657149293] = 4190077224,
  [2727322166] = 536029225,
  [2809682350] = 1120609074,
  [2814567182] = 4133049213,
  [2838633275] = 1194440733,
  [2961872198] = 1105838093,
  [2972212672] = 2864818046,
  [2978788893] = 3227073534,
  [3027391565] = 1326098845,
  [3083489563] = 761711613,
  [3227107846] = 3364018316,
  [3231627856] = 22556691,
  [3240108363] = 4029851936,
  [3289451127] = 1468035198,
  [3368926416] = 863493572,
  [3468920591] = 229313099,
  [3483640189] = 782189536,
  [3508672240] = 3932940577,
  [3533567030] = 4041659367,
  [3587256662] = 4019182797,
  [3759484204] = 4183607578,
  [3822718317] = 4283875123,
  [3850425133] = 3924139190,
  [3881170297] = 2537735353,
  [3899117543] = 3220343296,
  [3911691315] = 563016247,
  [3951967216] = 536029226,
  [4047792471] = 1904600023,
  [4047792471] = 3072534208,
  [4078947174] = 1427284745,
  [4115616020] = 983906814,
  [4199528489] = 117597951,
  [4291363838] = 680459557
}

local t0 = os.clock()
local hot = 0          -- os.clock() until which every trigger is logged
local function heat(s) hot = os.clock() + (s or 4.0) end

local function goName(obj)
    local ok, n = pcall(function() return obj:call("get_GameObject"):call("get_Name") end)
    return ok and tostring(n) or "?"
end

local function str(p)
    local ok, s = pcall(function() return sdk.to_managed_object(p):call("ToString") end)
    return ok and tostring(s) or "?"
end

-- 1) every via.wwise.WwiseContainer.trigger* overload, id read from its own parameter slot
local wc = sdk.find_type_definition("via.wwise.WwiseContainer")
local nHooks = 0
for _, m in ipairs(wc:get_methods()) do
    local n = m:get_name()
    if n == "trigger" or n == "triggerByFsm" then
        local slot, kind = nil, nil
        for i, pt in ipairs(m:get_param_types() or {}) do
            local tn = pt:get_full_name()
            if tn == "System.UInt32" then slot, kind = i, "u32" break end
            if tn == "System.String" then slot, kind = i, "str" break end
        end
        if slot then
            local idx = 2 + slot
            local sig = n .. "/" .. tostring(m:get_num_params())
            local ok = pcall(sdk.hook, m, function(args)
                if kind == "u32" then
                    local id = sdk.to_int64(args[idx]) & 0xFFFFFFFF
                    local ev = REQ[id]
                    if ev or os.clock() < hot then
                        L(string.format("t=%.2f %s req=%d ev=%s obj=%s", os.clock() - t0, sig, id, tostring(ev), goName(sdk.to_managed_object(args[2]))))
                    end
                elseif os.clock() < hot then
                    L(string.format("t=%.2f %s name=%s obj=%s", os.clock() - t0, sig, str(args[idx]), goName(sdk.to_managed_object(args[2]))))
                end
            end, function(r) return r end)
            if ok then nHooks = nHooks + 1 end
        end
    end
end
L("hooked " .. nHooks .. " WwiseContainer trigger overloads")

-- 2) PlayerV.triggerVoice(uint / string)
local pv = sdk.find_type_definition("app.PlayerV")
for _, m in ipairs(pv:get_methods()) do
    if m:get_name() == "triggerVoice" then
        local tn = m:get_param_types()[1]:get_full_name()
        sdk.hook(m, function(args)
            if tn == "System.UInt32" then
                local id = sdk.to_int64(args[3]) & 0xFFFFFFFF
                L(string.format("t=%.2f PlayerV.triggerVoice req=%d ev=%s", os.clock() - t0, id, tostring(REQ[id])))
            else
                L(string.format("t=%.2f PlayerV.triggerVoice name=%s", os.clock() - t0, str(args[3])))
            end
        end, function(r) return r end)
    end
end
local m = pv:get_method("calcServantProvokeNo")
if m then sdk.hook(m, nil, function(r) L(string.format("t=%.2f calcServantProvokeNo -> %d", os.clock() - t0, sdk.to_int64(r) & 0xFFFFFFFF)) return r end) end

-- 3) the book action and the power-up taunt action: log entry, phase changes, exit
local function hookAction(tname, label)
    local td = sdk.find_type_definition(tname)
    if not td then L("missing " .. tname) return end
    local last = {}
    local s = td:get_method("start")
    if s then sdk.hook(s, function(args) heat(6) L(string.format("t=%.2f %s start", os.clock() - t0, label)) end, function(r) return r end) end
    local u = td:get_method("update")
    if u then sdk.hook(u, function(args)
        local me = sdk.to_managed_object(args[2]); if not me then return end
        local a = me:get_address()
        local ok, ph = pcall(function() return me:call("get_phase") end)
        ph = ok and ph or "-"
        if last[a] ~= ph then
            last[a] = ph; heat(6)
            local extra = ""
            pcall(function() extra = " filter=" .. tostring(me:get_field("SequenceFilter")) end)
            L(string.format("t=%.2f %s phase=%s%s", os.clock() - t0, label, tostring(ph), extra))
        end
    end, function(r) return r end) end
    local e = td:get_method("end")
    if e then sdk.hook(e, function(args)
        local me = sdk.to_managed_object(args[2]); if me then last[me:get_address()] = nil end
        L(string.format("t=%.2f %s end", os.clock() - t0, label))
    end, function(r) return r end) end
end
hookAction("app.fsm2.player.pl0200.VBookAction", "VBookAction")
hookAction("app.fsm2.player.pl0200.VPowerUpProvokeAction", "VPowerUpProvoke")
hookAction("app.fsm2.player.pl0200.VServantProvokeAction", "VServantProvoke")
L("probe loaded")
