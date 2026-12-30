-- V's voice while he is in the Proto Angelo (K, 2026-12-30): what he says to the familiars comes out of the Angelo, deeper and with a second voice under it (K's pick, brought closer to the Angelo's own sound: tools/angelovoice.py, E). The recordings are V's own, put through it by build/add_lines.py, which reads the numbers of this table.
-- The game says the orders with words by app.PlayerV.triggerVoice, by name or number (Griffon speaks first, V's answer comes by onMediaIdResult), and that keeps quiet while V isn't drawn, as he is not in there; by triggerSE only the familiars called back.
-- All else is in the motions of his gestures: his lines as he summons one, his "Hm." at every order. He makes no gestures in there, so here the summon and the order themselves say them (in v0.66.0 they were missing, and most orders have no words: K heard nothing). Each line has an event of its own: V's list has them (his place is the Angelo's).
local function b(k) return "<" .. k .. ">k__BackingField" end
local BEGINS = "SND_AUTO_PL0200_V_"
-- the name after that; its number; of a hundred times, how often he says nothing; the recordings it takes turns with: all as in the game's bank
local SAYS = {
    ORDER_BACK = { 377730114, 0, 965134327, 876514057, 31710979 },
    ORDER_GO = { 253038723, 0, 781704896, 179027998, 889117835 },
    ORDER_GRI_THUNDER = { 1884727814, 70, 327248441, 553238948, 686312594 },
    ORDER_GRI_THUNDER_AROUND = { 1238538915, 20, 576847932, 597742442 },
    ORDER_GRI_THUNDER_SAND = { 712725259, 25, 507759185, 528440873, 187518477 },
    ORDER_GRI_TURN_ATK = { 44954500, 70, 347231157 },
    ORDER_GRI_UPLIFT_ATK = { 3508672240, 70, 1068925151, 126882961 },
    ORDER_NIGHT_BIGLAZER = { 1799503268, 0, 257950991, 593098929 },
    ORDER_NIGHT_COMBO = { 2094382591, 70, 494764233, 779238074 },
    ORDER_NIGHT_COMBOB = { 2550145455, 50, 546852759, 621151005 },
    ORDER_NIGHT_JUMPATK = { 4115616020, 70, 1066378109 },
    ORDER_NIGHT_LAZER = { 2132641937, 70, 970174450, 995803415, 708568506 },
    ORDER_S = { 2158002379, 0, 508008510, 1026221497, 467011514 },
    ORDER_SHA_CARVE = { 82336773, 33, 234278752, 80802641 },
    ORDER_SHA_COMBO = { 2972212672, 70, 890999574, 680261706, 279391500 },
    ORDER_SHA_JOE_ATK = { 3027391565, 50, 730340588, 389212624 },
    ORDER_SHA_NECK_WHIP = { 2330088108, 0, 653270075 },
    ORDER_SHA_PIERCE = { 1153793146, 70, 23012610, 71020339, 71342657 },
    ORDER_SHA_RETURN = { 2978788893, 44, 876514057, 31710979 },
    ORDER_SHA_SMASH = { 3483640189, 50, 249812743, 981626976 },
    ORDER_SHA_STINGER = { 835200125, 60, 324299586, 108642241 },
    ORDER_SHA_SUMMERSAULT = { 2178124684, 50, 302862516 },
    ORDER_SHA_UNI = { 3240108363, 70, 23012610, 71020339, 71342657 },
    ORDER_SUPPORT_GRI = { 1302355015, 24, 965134327, 1054228098, 78496670 },
    ORDER_SUPPORT_SHA = { 1725306005, 24, 889117835, 808866101, 314541621 },
    ORDER_TRINITY_ATK = { 428266469, 0, 511309621, 697692096 },
    SERVANT_CORE = { 2838633275, 0, 524609241, 403871696 },
    SUMMON_GRI = { 576811329, 0, 889117835, 591578723 },
    SUMMON_NIGHTMARE = { 3083489563, 0, 884942738, 453302208, 776915667, 708754754, 343738676 },
    SUMMON_SHADOW = { 344867709, 0, 31710979, 175904191, 928105689 },
    TRIPLE_BOMB = { 2814567182, 0, 844401036 },
    AUTOMODE_OUT = { 3533567030, 0, 820626815, 867742600, 343233350, 237473438, 626735510, 864485561 },
}
function shared.number(name)                             -- the number of an event or a request of ours by its name (FNV-1, as Wwise's own); src/ride.lua asks for the cries by it
    local h = 0x811C9DC5; for c in name:gmatch(".") do h = (h * 0x01000193) & 0xFFFFFFFF ~ c:byte() end; return h
end
local function request(name) return shared.number("blake_warks_line_" .. name .. "_request") end      -- as build/add_lines.py makes it
local OWN = {}; for id, name in pairs({ [4135230116] = "seek_thy_nest", [792093675] = "fold_thy_wings", [2708749076] = "sheathe_thy_claws", [2179358147] = "quit_thy_form" }) do OWN[id] = request("inside_" .. name) end      -- K's four, as a familiar is sent into the tattoos (src/recall.lua)
local byNumber = {}; for name, s in pairs(SAYS) do byNumber[s[1]] = name end
local function inside() local r = shared.ridden; return r ~= nil and r.k.takes == true end
function shared.spoken(id) return inside() and OWN[id] or id end                                            -- a line of ours, as it sounds where he is now
local last, failed, tick, spoke = {}, {}, 0, -999      -- frames; when he last said something in there
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; log.info("[UBW voice] " .. what .. " error: " .. tostring(e)) end; return ok and e end
local function say(v, name)                              -- true: it is ours to say
    local s = SAYS[name]; if not s then return false end; if math.random(100) <= s[2] then return true end
    local n = #s - 2; local i = math.random(n); if n > 1 and i == last[name] then i = i % n + 1 end; last[name] = i; comp(v, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", request("inside_" .. s[i + 2])); spoke = tick; return true
end
local function ours(this) local v = getV(); return v ~= nil and sdk.to_int64(this) == v:get_address() and v or nil end
local function named(args) local v = ours(args[2]); if not v or sdk.to_int64(args[3]) == 0 then return false end; local n = sdk.to_managed_object(args[3]):call("ToString()"); return n:sub(1, #BEGINS) == BEGINS and say(v, n:sub(#BEGINS + 1)) end
for _, m in ipairs({ { "app.PlayerV", "triggerVoice(System.String)", named }, { "app.GameModel", "triggerSE(System.String)", named },
    { "app.PlayerV", "triggerVoice(System.UInt32)", function(args) local v = ours(args[2]); local n = v and byNumber[sdk.to_int64(args[3]) & 0xFFFFFFFF]; return n ~= nil and say(v, n) end } }) do
    sdk.hook(sdk.find_type_definition(m[1]):get_method(m[2]), function(args) if inside() and guarded(m[2], m[3], args) == true then return sdk.PreHookResult.SKIP_ORIGINAL end end, function(r) return r end)
end
-- summoned: 0, 1, 2 as summonsServant counts them; only one who was in the tattoos (ServantController.Status 0)
local WHO, HM = { [0] = { "SUMMON_SHADOW", "get_shadow" }, { "SUMMON_GRI", "get_griffon" }, { "SUMMON_NIGHTMARE", "get_nightmare" } }, { wait = 4, rest = 40, at = nil }      -- frames: so long the "Hm." waits for words; so long after anything he said there is none
local function home(v, who) local s = v:call(who[2]); local c = s and s:call("get_cachedServantController"); return c and c:get_field(b("status")) == 0 end
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("summonsServant"), function(args)
    local st = thread.get_hook_storage(); st.who = nil; if not inside() then return end
    guarded("summon", function() local v, who = ours(args[2]), WHO[sdk.to_int64(args[3]) & 0xFF]; if v and who and home(v, who) then st.v, st.who = v, who end end)
end, function(r) local st = thread.get_hook_storage(); if st.who then guarded("summoned", function() if not home(st.v, st.who) then say(st.v, st.who[1]) end end) end; return r end)
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("setInstructionAction"), function(args)      -- the gesture of an order; none with an order that was given before
    if inside() then guarded("order", function() if ours(args[2]) and not sdk.to_managed_object(args[3]):get_field(b("isInstruction")) then HM.at = tick end end) end
end, function(r) return r end)
re.on_pre_application_entry("UpdateBehavior", function()
    tick = tick + 1; if not HM.at or tick < HM.at + HM.wait then return end; HM.at = nil
    if inside() and tick >= spoke + HM.rest then guarded("hm", function() say(getV(), "ORDER_S") end) end
end)
