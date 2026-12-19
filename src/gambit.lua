-- Gambit on lock-on + forward + jump instead of lock-on + B, on the ground and in the air, with the cane and with Mirage Edge (the blade is on his back then).
-- The game's commands are data: a CommandHolder with a type and a row of conditions, in the player's CommandManger. Gambit's is "lock-on held, B pressed"; here it becomes "lock-on held,
-- stick forward, jump pressed". The start of the move stays the game's. Commands come before jumps there:
-- where Gambit isn't possible (the cane still flies, thrown often enough in this jump) he jumps as before. Only enemy step and wall kick have to be let through first.
-- In the list of skills it goes from Cane to Abilities. Its input there is the text of "lock-on, forward, Griffon", in the game's language, with the other button.
local GAMBIT, FORWARD = 0x800000000000, 0x200
local JUMP = 0x4                                         -- one of the game's own buttons: it follows the button menu
local ABILITIES, CANE = 0, 27                            -- app.menu.SkillCategory
local INPUT, LIKE = "851c5b1c-1a1a-4117-9b8e-50f100e42358", "45911be5-6efb-4bcb-84b2-3f5ace0832e5"       -- ReportSkill_V_com_0510, _1040

local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; log.info("[UBW gambit] " .. what .. " error: " .. tostring(e)) end
    return ok and e
end

-- 1) the command. Nothing new is made: sdk.create_instance has nothing for classes without an empty constructor. The old one is cut back to its first condition (lock-on), and the game's
-- own AddCommand puts the stick and the old button, now jump, behind it. The button has to come last, or a stick pushed later would set it off. The stick's condition is the one of
-- type 0x200 itself, not a copy: the two are never looked at together (that one is for riding Nightmare), and it keeps nothing.
local done = nil
local function install(v)
    local m = v:call("get_commandManager"); if not m then return end
    local list, own, like = m:get_field("commandList"), nil, nil
    for i = 0, m:get_field("commandCount") - 1 do
        local h = list:get_element(i); local kind = h and h:call("get_type")
        if kind == GAMBIT then own = h elseif kind == FORWARD then like = h end
    end
    if not own or not like then return end               -- not there yet
    if own:get_field("commandCount") == 2 then
        local press, stick = own:get_field("commandList"):get_element(1):add_ref(), like:get_field("commandList"):get_element(1)
        if press:get_type_definition():get_full_name() ~= "app.ButtonCommand" or stick:get_type_definition():get_full_name() ~= "app.LeverCommand" then error("not the commands expected") end
        own:set_field("commandCount", 1); own:call("AddCommand", stick); press:call("set_buttonBit", JUMP); own:call("AddCommand", press)
        own:call("reset")
    end
    done = v:get_address()
    local parts = own:get_field("commandList"); log.info(string.format("[UBW gambit] input: %d conditions, last %s 0x%x", own:get_field("commandCount"), parts:get_element(2):get_type_definition():get_full_name(),
        parts:get_element(2):call("get_buttonBit")))     -- to be taken out
end
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then done = nil; return end
    if done ~= v:get_address() then guarded("command", install, v) end
end)
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("initCommand"), function() end, function(r) done = nil; return r end)      -- his commands are made anew
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("checkCommand"), function(args)
    local st = thread.get_hook_storage(); st.jump = nil
    guarded("jump first", function()
        local v = sdk.to_managed_object(args[2]); if v:get_field("<commandType>k__BackingField") ~= GAMBIT then return end
        st.jump = not v:call("isGround()") and (v:call("checkEnemyStep") or v:call("checkWallJump", 2))
    end)
    if st.jump then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return thread.get_hook_storage().jump and sdk.to_ptr(0) or r end)

-- if the exchange ever fails, Gambit is still on B: then at least not with the blade out (the switch of his tutorial in mission 4)
sdk.hook(sdk.find_type_definition("app.PlayerV.UserVariablesM04"):get_method("get_tutorialAirTrickDisable"), function() end, function(r) return not done and shared.mirage and sdk.to_ptr(1) or r end)

-- 2) the list of skills in the pause menu. It is made anew each time, out of copies.
local function guid(x) return x:call("ToString()") end
local function isGambit(s) return s and guid(s:get_field("CommandID")) == INPUT end
local function move(ui)
    local from, to; local all = ui:get_field("categoryData")
    for i = 0, all:call("get_Count") - 1 do local c = all:call("get_Item", i); local k = c:get_field("Category"); if k == CANE then from = c elseif k == ABILITIES then to = c end end
    if not from or not to then return end
    local a, b = from:get_field("DataList"), to:get_field("DataList")
    for i = 0, a:call("get_Count") - 1 do
        local s = a:call("get_Item", i)
        if isGambit(s) then
            b:call("Add", s); a:call("RemoveAt", i)
            for _, n in ipairs({ "PossessNum", "TotalNum" }) do from:set_field(n, from:get_field(n) - 1); to:set_field(n, to:get_field(n) + 1) end
            return
        end
    end
end
local function texts(c, f)                               -- every text under a panel
    while c do
        if c:get_type_definition():is_a("via.gui.Text") then f(c) end
        local k = c:get_type_definition():is_a("via.gui.TransformObject") and c:call("get_Child"); if k then texts(k, f) end
        c = c:call("get_Next")
    end
end
local function describe(ui)
    local l, i = ui:get_field("listData"), ui:get_field("listIndex"); if not l or i < 0 or i >= l:call("get_Count") or not isGambit(l:call("get_Item", i)) then return end
    local like = ValueType.new(sdk.find_type_definition("System.Guid")); like:call(".ctor(System.String)", LIKE)
    local x = sdk.find_type_definition("via.gui.message"):get_method("get(System.Guid)"):call(nil, like); if not x then error("no text") end
    x = x:gsub("ACT_BtnL", "ACT_BtnD")
    texts(ui:get_field("descPanel"):call("get_Child"), function(t) if guid(t:call("get_MessageId")) == INPUT then t:call("set_Message", sdk.create_managed_string(x)) end end)
end
for name, f in pairs({ setupSkillData = move, updateMemo = describe }) do
    sdk.hook(sdk.find_type_definition("app.ui3110GUI"):get_method(name), function(args) thread.get_hook_storage().ui = args[2] end,
        function(r) local ui = thread.get_hook_storage().ui; guarded(name, function() f(sdk.to_managed_object(ui)) end); return r end)
end
-- its clip: the page of the Abilities gets our prefab, which has it (build/build_menu.py)
local PAGE, CLIPS = 22, "Prefab/Menu/Thumbnail/V/UBW_SkillMovieHolder_V_Abilities.pfb"      -- app.SkillMovieManager._MoviePrefabList.V_Abilities
sdk.hook(sdk.find_type_definition("app.SkillMovieManager"):get_method("requestReadyPrefab"), function(args)
    guarded("clip", function()
        local l = sdk.to_managed_object(args[2]):get_field("MovieResoucePrefabList"); if not l or l:call("get_Count") <= PAGE or l:call("get_Item", PAGE):call("get_Path") == CLIPS then return end
        local p = sdk.create_instance("via.Prefab"):add_ref(); p:call(".ctor"); p:call("set_Path", CLIPS); l:call("set_Item", PAGE, p)
    end)
end, function(r) return r end)
