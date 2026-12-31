-- The new moves in the game's own menus: for sale in Customize (with V's red orbs), and in the pause menu's list of skills, where the clips play now as well.
-- A skill of ours has an id of its own (900 on). Whether it is there or switched on is asked of app.UserCapabilityManager by everybody; for our ids the answer comes from our own file, so a
-- save never holds anything of them. Prices, order, flags and clips are those of Vergil's same moves; names and texts are ours. Gambit is moved from Cane to Abilities.
local FILE = "unlimited_blake_works_skills.json"
local V, VERGIL, ABILITIES, NIGHTMARE, CANE, EDGE, BLADES = 2, 3, 0, 24, 27, 30, 31      -- app.PlayerID; app.menu.SkillCategory
local POSSESS, EQUIP = 2, 3                              -- app.menu.SkillMemory.Access; 1: looked at (no longer "new")
local DT = "\r\nConsumes DT Gauge when performed."
-- name, memo, input: the ids of Vergil's texts for the same move; sold: its id in his shop. Names by K, after chess: castling, smothered mate, Alekhine's gun, mate of Damocles
local SKILLS = {
    { id = 900, key = "rochade", page = CANE, sold = 37, name = "afb86ae9-cb50-48e8-94fa-d91ee15e563e", "CANES ROCHADE",
      "Canes close ranks around V and\r\ncut down demons who come near." .. DT },
    { id = 901, key = "affogato", page = CANE, sold = 38, name = "f072e01c-6cb0-43ff-b172-38d2db4e467a", "CANES AFFOGATO",
      "Canes crowd an enemy from all sides,\r\nleave no quarter and strike at once." .. DT },
    { id = 902, key = "alekhine", page = CANE, sold = 39, name = "094b8fb5-fec3-4d84-bcbc-0ce69da87479", "CANES ALEKHINE",
      "Canes line up in forward formation\r\nand fire down the line, one by one." .. DT },
    { id = 903, key = "damocles", page = CANE, sold = 40, name = "de4dcc77-73a7-4974-82ae-b4781b8811e2", "CANES DAMOCLES",
      "Canes hang over an enemy's head, then\r\nfall and pin it in place." .. DT },
    { id = 910, key = "comboA", page = EDGE, name = "f303603b-2f5e-45da-84dd-45732c84a964", "VORPAL BLADE COMBO A",
      "Two strikes of the cane, then V draws\r\nVorpal Blade for four more.", "While Vorpal Blade is out, press\r\n<ICON ACT_BtnR><ICON ACT_BtnR><ICON ACT_BtnR><ICON ACT_BtnR><ICON ACT_BtnR><ICON ACT_BtnR>" },
    { id = 914, key = "comboB", page = EDGE, sold = 27, name = "a87d13e7-422d-4d6c-8cc7-5247844779a0", "VORPAL BLADE COMBO B",
      "Two cane strikes, pause, Vorpal Blade\r\nfollows with a flourish and a thrust.", "While Vorpal Blade is out, press <ICON ACT_BtnR><ICON ACT_BtnR>\r\npause, <ICON ACT_BtnR><ICON ACT_BtnR><ICON ACT_BtnR>" },
    { id = 911, key = "helm", page = EDGE, name = "73f3dbf2-24a3-4fbd-89a6-5323e07816e2", "PAWN SPLITTER",
      "A devastating overhead attack powerful\r\nenough to split apart demonic pawns.", "In mid-air, press <ICON ACT_RB>+<ICON ACT_LS>\r\nback +<ICON ACT_BtnR>" },
    { id = 912, key = "stinger", page = EDGE, name = "a9612678-87c7-48c8-8d5a-1006fd3449cf", "EN PASSANT",
      "Shadow carries V forward as a wave,\r\nand he runs the enemy through.\r\nWith a full DT Gauge, V needs no help." },
    { id = 904, key = "stinger2", page = EDGE, sold = 30, name = "31799167-b850-481d-9968-5943372e564b", "EN PASSANT 2",
      "Go farther, and do it in the air, once\r\nper jump: Griffon pulls V along.\r\nWith a full DT Gauge, V needs no help." },
    { id = 907, key = "millionstab", page = EDGE, sold = 31, name = "72f11b32-1fc7-4027-9877-d5fc4ca7ee47", "BLITZ",
      "A storm of thrusts that grows the more\r\n<ICON ACT_BtnR> is tapped, most after En Passant." .. DT, "Hold <ICON ACT_BtnR> in En Passant, or tap quickly\r\nduring Combo B's second blade swing" },
    { id = 915, key = "drive", page = EDGE, sold = 32, name = "2b95f114-1c60-49e2-a28e-83ba8c43d312", "LOAD",
      "Two slashes, each sends a wave of\r\ndemonic power at V's enemies." .. DT, "While locked on, press <ICON ACT_LS> back,\r\nthen forward +<ICON ACT_BtnR>" },
    { id = 916, key = "overdrive", page = EDGE, sold = 33, needs = 915, name = "9432e24e-d1bd-40dc-979f-567fd63c9cfe", "OVER LOAD",
      "After Load, hold to gather power and\r\nrelease one great wave. The longer the\r\nhold, the stronger it is." .. DT, "After Load, press and hold <ICON ACT_BtnR>,\r\nthen release" },
    { id = 908, key = "roundtrip", page = EDGE, sold = 28, name = "2b7ebac6-f546-4232-b3a1-1343421cf83a", "WINDMILL",
      "Throw Vorpal Blade out and let it spin,\r\npulling enemies in, locking them down,\r\nand return the blade when <ICON ACT_BtnR> is pressed." .. DT, "Hold <ICON ACT_BtnR>, then release when\r\nVorpal Blade glows" },
    { id = 913, key = "hightime", page = EDGE, name = "fe5b396b-8415-4ffc-b00b-471495b53ae5", "HIGH STRUNG",
      "Launches an enemy skyward. Hold <ICON ACT_BtnR>\r\nto follow: Griffon lifts V up.\r\nWith a full DT Gauge, V needs no help." },
    { id = 917, key = "rooklift", page = NIGHTMARE, behind = "cd565195-f05c-4471-982f-537327e5b869", name = "fc18d64f-db77-42ab-8a1e-6a9cce139500", "ROOK LIFT",      -- Vergil's Beast Uppercut; behind Nightmare Combo B. There from the start (K)
      "Nightmare delivers a quick uppercut,\r\nlaunching enemies into the air.", "During Promotion:\r\nWhile on the ground, press <ICON ACT_RB>+\r\n<ICON ACT_LS> back +<ICON ACT_BtnR>" },
    { id = 918, key = "comboC", page = NIGHTMARE, behind = "cd565195-f05c-4471-982f-537327e5b869", sold = 18, price = 9000, name = "6eb341eb-5ec8-4ada-8724-4b4ad98af2df", "NIGHTMARE COMBO C",      -- Vergil's Beowulf Combo B; behind Nightmare Combo B, at its price (K)
      "A new combo for Nightmare, ending in a\r\nshoulder charge that knocks enemies back.", "During Promotion:\r\nOn the ground, press <ICON ACT_BtnR> (or Rook Lift),\r\nthen <ICON ACT_BtnR> once his eye flashes" },
    -- Demon capture (src/ride.lua); it takes the place of Vergil's last skill with Beowulf. Its clip is Promotion's for now. The texts are K's; every new demon gets a line of its own at the end. The game's longest have eight lines (Vergil's Devil Clone), ours seven: for more, the box must be made taller or the list wider
    -- free: his from the start, for nothing (K, 2026-12-30: "built in"), but in Customize like what one has bought, so it can be switched off there
    -- before: the Gainers (K), Green, or White without it
    { id = 919, key = "capture", page = ABILITIES, before = { ["288fc62f-751b-4a6a-8dce-8f37c8b55128"] = true, ["72bdda87-db55-45f1-98f0-82d72341804f"] = true }, sold = 26, price = 0, free = true, name = "71bda40f-0b26-47ac-aefc-517fd72256d4", "CAPTURE",
      "V bends a weakened demon to his will\r\nand takes control of it." .. DT .. "\r\nCapture works on:\r\nBehemoth\r\nEmpusa Queen\r\nProto Angelo", "Near a weakened demon, hold <ICON ACT_RT>\r\nand press <ICON ACT_BtnR>" },
}
-- Nero's, with his names and clips. He has Aerial Combo from the start: its entry for the shop is made from that of Roulette. needs: what must be owned before it is for sale, as Million Stab needs Stinger for Dante
for _, s in ipairs({
    { id = 905, key = "aerial", page = EDGE, sold = 120, nero = true, price = 5000, name = "b689f80d-7414-4562-ac08-234123d41e81", "AERIAL COMBO",
      "Vorpal Blade swung in mid-air. V sinks\r\nwith each swing. With a full DT Gauge,\r\nV stays aloft." },
    { id = 906, key = "roulette", page = EDGE, sold = 120, nero = true, price = 7000, needs = 905, name = "bed6513b-54cc-4072-a72b-b6732b7d9d98", "SWALLOW'S TAIL",
      "V whirls upward, once per jump, with a\r\nfull DT Gauge. Aerial Combo also fills\r\nthe gauge twice as fast from now on." },
}) do SKILLS[#SKILLS + 1] = s end
-- memo and input of those, as Vergil's entries name them
local TEXTS = {
    rochade = { "a6985c96-6506-4a10-bfa2-a079fb0e6e61", "a6b660a2-7c0f-4cfe-86fb-521855391dff" },
    affogato = { "876b93eb-ac4c-4d05-8ce6-6bb7aca8f6f9", "87d7aaba-839b-4bba-bf4e-f89b52c4cd0c" },
    alekhine = { "904966e8-801a-4422-a7b4-3b022bab7ae0", "dae4f749-c73d-4b8a-9b0f-a664d991c507" },
    damocles = { "5d54c42a-6afd-4a57-b9d1-8f7113936b43", "e0fd1cb9-c639-4286-b329-abf78be0bcfe" },
    comboA = { "887e9463-2f4b-4a20-a562-29bad807d6a7", "f617bc2e-e4b1-4d4f-a01e-b9613ba683c9" },
    comboB = { "e91e489f-5171-442e-9a62-f5ea024ee769", "2da1aca6-8b0f-4706-8c72-b7ac110df79f" },
    helm = { "3d069633-30b1-4ac5-aa43-ed57312fa5f3", "acddde9d-2020-44b4-aee7-96c6e16d00a2" },
    stinger = { "928cc101-221b-493b-9df4-737331d15d8a", "08805405-d5b5-4a9c-8229-8d6d1e358fd7" },
    stinger2 = { "8d7ff686-772c-4f22-b46d-5a02d4772d0d", "35d66a11-e25f-4d1d-bc6d-8f499e54e0f2" },
    millionstab = { "e1e3c9f2-da13-40f9-b638-0341e74275b1", "87f7a829-2325-4b4b-a710-bf2112d5a095" },
    drive = { "ce854c01-2485-49ee-9563-f62c31bdecfa", "887eab99-3245-4c56-8e75-a8f1cd64a641" },
    overdrive = { "9fc7fdca-1259-46e7-bf89-f24052f344af", "35803848-3f03-47a9-a833-8e61fd73135d" },
    roundtrip = { "11dc8c5b-8342-4969-92e7-4afd7f99283d", "44a85427-fbce-46e5-8256-8823d6348c6b" },
    aerial = { "6ed5b450-3f53-47ba-bc4a-243688966fed", "a0c216b9-8212-4f8f-ad85-55e26aeded85" },
    roulette = { "8a048c5e-caf1-41c4-94c9-e9c9ddb2b801", "2378b82c-5ebe-4d82-be0f-484984371a9e" },
    rooklift = { "f8b0af7d-60ce-43d0-8b51-cbaa679bed59", "7ace6b69-b3ef-42c3-a4c2-86e54c7b0151" },
    comboC = { "33b3e0dd-1137-48bc-baed-a7a036a03fac", "590afc3d-ace2-405d-8407-3f8fc64d4f4a" },
    capture = { "ecd5a6c0-a2e3-4175-a4c8-f381d5839c8d", "73de8d6f-ebff-40f2-bcd0-8859739bf6aa" },
    hightime = { "048273b3-8a29-46d4-b196-a6d759890313", "a6fd374e-4091-474f-8067-cdaa0d6fa917" },
}
local GAMBIT, LIKE = "851c5b1c-1a1a-4117-9b8e-50f100e42358", "45911be5-6efb-4bcb-84b2-3f5ace0832e5"      -- ReportSkill_V_com_0510: its input. _1040: "lock-on, forward, Griffon", with another button
local NIGHT_B = "573f00cf-41a5-47a0-8d58-d4140dde832a"        -- ReportSkill_V_com_2010, the input of Nightmare Combo B: the game says "tap repeatedly", which gives Combo A
local KICK_JUMP = "96cb64cc-9eb1-49e0-8fa1-43b3f80c40e2"      -- its name: Gambit goes above it, under Jump (K)
local byId = {}; for _, s in ipairs(SKILLS) do byId[s.id] = s end
local PART = { [CANE] = "canes", [EDGE] = "blade", [NIGHTMARE] = "nightmare", [ABILITIES] = "capture" }      -- the feature a page of ours belongs to: switched off, its skills are not listed and not his to use, but stay bought
local function live(s) return shared.on(PART[s.page]) end

local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; log.info("[UBW menu] " .. what .. " error: " .. tostring(e)) end
    return ok and e
end
local function guid(x) return x:call("ToString()") end
local function each(list, f) if list then for i = 0, list:call("get_Count") - 1 do local r = f(list:call("get_Item", i), i); if r ~= nil then return r end end end end
local function page(list, category) return each(list, function(c) if c:get_field("Category") == category then return c end end) end

-- 1) what he has
local has = json.load_file(FILE) or {}
local pretend = false                                    -- a moment in which everything is his: for the game's own lists, and its trophy for owning all
local function access(s, a) local x = has[s.key]; if s.free then return a ~= EQUIP or x == nil or x[tostring(EQUIP)] ~= false end; return not s.sold or x ~= nil and x[tostring(a)] == true end
function shared.skill(key) for _, s in ipairs(SKILLS) do if s.key == key then if not live(s) then return false elseif s.free then return access(s, EQUIP) end end end; local x = has[key]; return x ~= nil and x[tostring(POSSESS)] == true and x[tostring(EQUIP)] == true end
local function change(to) return function(args)
    local s = byId[sdk.to_int64(args[3]) & 0xFFFFFFFF]; if not s then return end
    if s.sold then local x = has[s.key] or {}; has[s.key] = x; x[tostring(sdk.to_int64(args[2]) & 0xFFFFFFFF)] = to; json.dump_file(FILE, has) end
    return sdk.PreHookResult.SKIP_ORIGINAL
end end
local manager = sdk.find_type_definition("app.UserCapabilityManager"); local function same(r) return r end
sdk.hook(manager:get_method("checkSkillMemory"), change(true), same)
sdk.hook(manager:get_method("resetSkillMemory"), change(false), same)
sdk.hook(manager:get_method("isCheckSkillMemory"), function(args)
    local st = thread.get_hook_storage(); local s = byId[sdk.to_int64(args[3]) & 0xFFFFFFFF]; st.answer = nil
    if pretend == "ours" and s or pretend == true then st.answer = 1 elseif s then st.answer = access(s, sdk.to_int64(args[2]) & 0xFFFFFFFF) and 1 or 0 end
    if st.answer then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) local a = thread.get_hook_storage().answer; return a and sdk.to_ptr(a) or r end)

-- 2) entries: new ones with the numbers of Vergil's (nothing in them but numbers and ids)
local function copy(kind, from, size)
    local o = sdk.create_instance(kind):add_ref(); for at = 0x10, size - 4, 4 do o:write_dword(at, from:read_dword(at)) end
    return o
end
local function put(o, at, id)                            -- the id of a text, written as it lies in memory
    local h = id:gsub("-", ""); local b = {}; for i = 1, 32, 2 do b[#b + 1] = tonumber(h:sub(i, i + 1), 16) end
    local function word(p, q, r, s) return b[p] | b[q] << 8 | b[r] << 16 | b[s] << 24 end
    o:write_dword(at, word(4, 3, 2, 1)); o:write_dword(at + 4, word(6, 5, 8, 7)); o:write_dword(at + 8, word(9, 10, 11, 12)); o:write_dword(at + 12, word(13, 14, 15, 16))
end
local function place(s, l)                              -- where in a list of the game's ours belongs, counted from 0; nil: at its end
    return each(l, function(x, k) local n = guid(x:get_field("NameID")); if s.before and s.before[n] then return k elseif n == s.behind then return k + 1 end end)
end
local function offer(ui)                                 -- Customize
    if ui:get_field("playerID") ~= V then return end
    local all = ui:get_field("SellSkillData"); if not all or all:call("get_Count") <= VERGIL then return end
    local mine, his = all:call("get_Item", V):get_field("CategoryList"), all:call("get_Item", VERGIL):get_field("CategoryList"); local neros = all:call("get_Item", 0):get_field("CategoryList")
    for _, s in ipairs(SKILLS) do if s.sold and not live(s) then      -- the shop keeps its lists: what an earlier visit put there goes
        local to = page(mine, s.page); local goods = to and to:get_field("PriceList"); local at = each(goods, function(p, k) if p:get_field("SkillID") == s.id then return k end end); if at then goods:call("RemoveAt", at) end
        if to and s.page == EDGE then mine:call("RemoveAt", each(mine, function(c, k) if c:get_field("Category") == EDGE then return k end end)) end
    elseif s.sold then
        local to = page(mine, s.page)
        if not to then
            local like = page(his, s.page); to = sdk.create_instance("app.SkillPriceCategory"):add_ref(); to:call(".ctor")
            for at = 0x30, 0x64, 4 do to:write_dword(at, like:read_dword(at)) end              -- category, the ids of its names
            mine:call("Add", to)
        end
        local goods = to:get_field("PriceList"); if not goods then error("no list of goods") end
        if not each(goods, function(p) if p:get_field("SkillID") == s.id then return true end end) then
            local from = each(s.nero and neros or his, function(c) return each(c:get_field("PriceList"), function(p) if p:get_field("SkillID") == s.sold then return p end end) end); if not from then error("nobody sells " .. s.sold) end
            local p = copy("app.SkillPriceParameter", from, 0x60); p:set_field("SkillID", s.id); p:set_field("IsCanTry", false); p:set_field("IsLevelize", false); p:set_field("SuperiorID", -1); if s.needs then p:set_field("UnlockID", s.needs) end
            if s.nero then p:set_field("Price", s.price); p:set_field("UnlockID", s.needs or -1); for k, t in ipairs({ s.name, TEXTS[s.key][1], TEXTS[s.key][2] }) do put(p, 0x20 + 0x10 * k, t) end elseif s.price then p:set_field("Price", s.price) end
            local at = place(s, goods); if at then goods:call("Insert", at, p) else goods:call("Add", p) end
        end
    end end
end
local function count(c, total, his) c:set_field("TotalNum", c:get_field("TotalNum") + total); c:set_field("PossessNum", c:get_field("PossessNum") + his) end
local function fill(ui)                                  -- the pause menu's list, made anew each time out of copies
    if ui:get_field("playerID") ~= V then return end
    local pages = ui:get_field("categoryData"); local cane, abilities = page(pages, CANE), page(pages, ABILITIES)
    if cane and abilities and shared.on("gambit") then
        local from = cane:get_field("DataList")
        each(from, function(s, i) if guid(s:get_field("CommandID")) == GAMBIT then 
            local to = abilities:get_field("DataList"); to:call("Insert", each(to, function(x, k) if guid(x:get_field("NameID")) == KICK_JUMP then return k end end) or to:call("get_Count"), s)
            from:call("RemoveAt", i); count(cane, -1, -1); count(abilities, 1, 1); return true end end)
    end
    local all = ui:get_field("SkillData"); if not all or all:call("get_Count") <= VERGIL then return end
    local his, neros = all:call("get_Item", VERGIL):get_field("CategoryList"), all:call("get_Item", 0):get_field("CategoryList")
    if shared.on("blade") and not page(pages, EDGE) then                        -- the game makes the page itself, as for Vergil; then ours go in
        pretend = true; local ok, e = pcall(ui.call, ui, "registerCategoryData", page(his, EDGE)); pretend = false; if not ok then error(e) end
        local c = page(pages, EDGE); if c then c:get_field("DataList"):call("Clear"); c:set_field("TotalNum", 0); c:set_field("PossessNum", 0) end
    end
    for _, s in ipairs(SKILLS) do if live(s) then
        local to = page(pages, s.page)
        local from = to and each(s.nero and neros or his, function(c) return each(c:get_field("DataList"), function(x) if guid(x:get_field("NameID")) == s.name then return x end end) end)
        if from then
            local got = access(s, POSSESS); count(to, 1, got and 1 or 0)
            if got then local x = copy("app.SkillInfo", from, 0x50); x:set_field("SkillID", s.id); local l = to:get_field("DataList")
                local at = place(s, l); if at then l:call("Insert", at, x) else l:call("Add", x) end end
        end
    end end
end

-- 3) names and texts: the entries have the ids of Vergil's, and what the game has written for them is replaced
local words = { [GAMBIT] = function(say) if not shared.on("gambit") then return say(GAMBIT) end return (say(LIKE):gsub("ACT_BtnL", "ACT_BtnD")) end,
    [NIGHT_B] = function(say) if not shared.on("nightmare") then return say(NIGHT_B) end return "During Promotion:\r\nWhile on the ground, press <ICON ACT_BtnR><ICON ACT_BtnR>,\r\nthen <ICON ACT_BtnR> once his eye flashes" end }
for _, s in ipairs(SKILLS) do
    local t = TEXTS[s.key]; words[s.name] = s[1]; words[t[1]] = s[2]
    words[t[2]] = s[3] or function(say) return (say(t[2]):gsub("ACT_Btn[LU]", "ACT_BtnR")) end                -- his buttons for blades and Force Edge: V's for the cane
end
local function say(id)
    local g = ValueType.new(sdk.find_type_definition("System.Guid")); g:call(".ctor(System.String)", id)
    return sdk.find_type_definition("via.gui.message"):get_method("get(System.Guid)"):call(nil, g) or error("no text " .. id)
end
local function is(c, kind) return c:get_type_definition():is_a(kind) end
local function walk(c, f)                                -- everything under a panel
    while c do f(c); local k = is(c, "via.gui.TransformObject") and c:call("get_Child"); if k then walk(k, f) end; c = c:call("get_Next") end
end
local function write(c)
    if not is(c, "via.gui.Text") then return end
    local x = words[guid(c:call("get_MessageId"))]; if x then c:call("set_Message", sdk.create_managed_string(type(x) == "function" and x(say) or x)) end
end
local function under(panel) local k = panel and panel:call("get_Child"); if k then walk(k, write) end end
local function after(kind, name, f, all)                    -- f(menu, first argument) when one of its methods is done
    sdk.hook(sdk.find_type_definition(kind):get_method(name), function(args) local st = thread.get_hook_storage(); st.ui, st.x, st.y = args[2], args[3], args[4] end, function(r)
        local st = thread.get_hook_storage(); guarded(name, function() local ui = sdk.to_managed_object(st.ui); if all or ui:get_field("playerID") == V then f(ui, st.x, st.y) end end); return r
    end)
end
local SHOP, LIST = "app.ui2027GUI", "app.ui3110GUI"
for _, kind in ipairs({ SHOP, LIST }) do
    after(kind, "setupSkillInfo", function(_, item) under(sdk.to_managed_object(item)) end)
    after(kind, "updateMemo", function(ui) under(ui:get_field("descPanel")); if kind == SHOP then under(ui:get_field("memoPanel")) end end)
end
after(SHOP, "updateSkillCommandMemo", function(ui) under(ui:get_field("descPanel")); under(ui:get_field("memoPanel")) end)
after(LIST, "setupSkillData", fill)
-- Its page is Vergil's, with the name of his blade. V's is Vorpal Blade (K, 2026-12-30): out of Jabberwocky, in a book that is a game of chess behind a mirror, as his moves are Vergil's in one
for kind, m in pairs({ [SHOP] = "setupCategoryInfo(via.gui.SelectItem, app.SkillPriceCategory)", [LIST] = "setupCategoryInfo" }) do
    after(kind, m, function(_, item, category) local c = sdk.to_managed_object(category); if c:get_field("Category") == EDGE then words[guid(c:get_field("NameID"))] = "VORPAL BLADE"; under(sdk.to_managed_object(item)) end end)
end
sdk.hook(sdk.find_type_definition(SHOP):get_method("updateSkillCategoryList"), function(args) guarded("shop", function() offer(sdk.to_managed_object(args[2])) end) end, same)
sdk.hook(sdk.find_type_definition(SHOP):get_method("checkSkillAchievement"), function() pretend = "ours" end, function(r) pretend = false; return r end)

-- 4) clips. A page's clips are in a prefab: four of ours have more in them (build/build_menu.py).
local CLIPS = { [22] = "Abilities", [23] = "Cane", [25] = "Nightmare", [30] = "Edge" }      -- app.SkillMovieManager._MoviePrefabList: V_Abilities, Cane, Nightmare, Vergil's MirageEdge
sdk.hook(sdk.find_type_definition("app.SkillMovieManager"):get_method("requestReadyPrefab"), function(args)
    guarded("clips", function()
        local l = sdk.to_managed_object(args[2]):get_field("MovieResoucePrefabList"); if not l or l:call("get_Count") < 31 then return end
        for i, name in pairs(CLIPS) do
            local path = "Prefab/Menu/Thumbnail/V/UBW_SkillMovieHolder_V_" .. name .. ".pfb"
            if l:call("get_Item", i):call("get_Path") ~= path then local p = sdk.create_instance("via.Prefab"):add_ref(); p:call(".ctor"); p:call("set_Path", path); l:call("set_Item", i, p) end
        end
    end)
end, same)
-- The pause menu only shows pictures. Its rows are those of Customize (ui2015.gui), with a play state for the clip, but its layout takes the texture the clip is drawn into out of the
-- row (an empty `UVSequence`, which shows as a white rectangle): it is put back, with the part of it that Customize shows. The game
-- puts the pictures into all rows again in every frame: not while a clip plays. On another row it does so by itself.
local WAIT, WIDE, HIGH = 0.5, 320, 170                   -- seconds; as in ui2015.gui
local film = nil                                         -- { row, since, asked, shown }
local function named(c, kind, name) return is(c, kind) and c:call("get_Name") == name end
local function rowOf(ui) return ui:get_field("categoryIndex") .. ":" .. ui:get_field("listIndex") end
local function play(ui)
    local movies = sdk.get_managed_singleton("app.SkillMovieManager"); local l, i = ui:get_field("listData"), ui:get_field("listIndex"); if not movies or not l then return end
    local row = rowOf(ui)
    if not film or film.row ~= row then
        if film and film.screen then film.screen:call("set_Visible", false) end
        film = { row = row, since = os.clock() }
    elseif not film.asked then
        if os.clock() - film.since > WAIT and movies:get_field("MovieHolderList") and i >= 0 and i < l:call("get_Count") then film.asked = true; movies:call("requestMoviePlay", l:call("get_Item", i):get_field("NameID")) end
    elseif not film.shown and movies:call("isMoviePlay") then
        film.shown = true; local screen = movies:get_field("MoviePlayer"):call("get_MovieTextureResource"); if not screen then error("the clip has no texture") end
        local item = ui:get_field("skillList"):call("get_SelectedItem")
        if item then walk(item:call("get_Child"), function(c)
            if named(c, "via.gui.Texture", "t_movie") then film.screen = c:add_ref(); c:call("setTexture", screen); c:call("set_U0", 0); c:call("set_V0", 0); c:call("set_U1", WIDE); c:call("set_V1", HIGH); c:call("set_Visible", true)
            elseif named(c, "via.gui.Control", "c_movie") then ui:call("setPlayState", c, sdk.create_managed_string("MOVIE"), 0) end
        end) end
    end
end
after(LIST, "doUpdate", play, true)                     -- for everybody: Nero, Dante and Vergil have their clips here now, too
sdk.hook(sdk.find_type_definition(LIST):get_method("setupSkillThumbnail_Texture"), function(args)
    if film and film.shown and guarded("pictures", function() return rowOf(sdk.to_managed_object(args[2])) == film.row end) then return sdk.PreHookResult.SKIP_ORIGINAL end
end, same)
sdk.hook(sdk.find_type_definition(LIST):get_method("doOnClose"), function() film = nil end, same)      -- the manager goes with the menu
