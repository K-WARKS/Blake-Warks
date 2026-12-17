-- Blake-Warks probe: logs which sound V's book taunt triggers. TEMPORARY, remove after the test.
-- v0.3.0-probe
-- v0.2 hooked via.wwise.WwiseManager.postEvent at load and read its RequestInfo argument as a managed
-- object; the game then crashed at startup. v0.3 installs no sound hook until V first opens the book
-- (installed on the next frame, never inside another hook) and only reads integer arguments.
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
local hot = 0
local function heat(s) hot = os.clock() + (s or 6.0) end
local function now() return os.clock() - t0 end

local wm = sdk.find_type_definition("via.wwise.WwiseManager")
local mEventOf = wm:get_method("getEventIdByPlayingId")
local pending = {}   -- playing ids seen this frame, resolved on the next frame outside the hook

local soundHooked, wantSoundHooks = false, false
local function installSoundHooks()
    soundHooked = true
    local sp = wm:get_method("setPlayingId")
    local ok = sp and pcall(sdk.hook, sp, function(args)
        if os.clock() >= hot then return end
        local req = sdk.to_int64(args[2]) & 0xFFFFFFFF
        local pid = sdk.to_int64(args[3]) & 0xFFFFFFFF
        pending[#pending + 1] = { t = now(), req = req, pid = pid }
    end, function(r) return r end)
    L("setPlayingId hook " .. (ok and "installed" or "FAILED"))
end

re.on_frame(function()
    if wantSoundHooks and not soundHooked then installSoundHooks() end
    if #pending == 0 then return end
    local list = pending; pending = {}
    for _, p in ipairs(list) do
        local ev = "?"
        if mEventOf then
            local ok, v = pcall(function() return mEventOf:call(nil, p.pid) end)
            if ok and v then ev = tostring(sdk.to_int64(v) & 0xFFFFFFFF) end
        end
        L(string.format("t=%.2f play req=%d playing=%d event=%s (wel req->ev %s)", p.t, p.req, p.pid, ev, tostring(REQ[p.req])))
    end
end)

-- book action: entry, phase changes, exit (each one opens a 6 s logging window)
local td = sdk.find_type_definition("app.fsm2.player.pl0200.VBookAction")
local last = {}
sdk.hook(td:get_method("start"), function(args)
    wantSoundHooks = true; heat()
    L(string.format("t=%.2f VBookAction start", now()))
end, function(r) return r end)
sdk.hook(td:get_method("update"), function(args)
    local me = sdk.to_managed_object(args[2]); if not me then return end
    local a = me:get_address()
    local ok, ph = pcall(function() return me:call("get_phase") end)
    ph = ok and ph or "-"
    if last[a] ~= ph then last[a] = ph; heat() L(string.format("t=%.2f VBookAction phase=%s", now(), tostring(ph))) end
end, function(r) return r end)
sdk.hook(td:get_method("end"), function(args)
    local me = sdk.to_managed_object(args[2]); if me then last[me:get_address()] = nil end
    heat(3) L(string.format("t=%.2f VBookAction end", now()))
end, function(r) return r end)
L("probe loaded")
