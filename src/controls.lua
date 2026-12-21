-- V's Controls screen with the actions of this mod (K, 2026-12-21). The game's own button menu does it all: rows, rebinding, the warning for two actions on one button,
-- the default button. What it shows is V's list in the save (app.config.KeyAssign, one per character; KeyboardAssign for keys and mouse); the pad follows that list
-- (GameManager.updatePlayerPadInput: keyAssignArray[GameAction] = button, and a GameAction's flag is 1 << GameAction). Nothing new is invented here: V's list gets
-- K's order, Auto Attack a new default, and two links on Dante's D-pad actions, which V's list never had: Change Weapon (8, flag 0x100) and Recall Familiar (9, 0x200).
-- The game's KeyAssign.init makes the defaults (new save, the menu's default button): after it, V's list is put in order. An old save is put in order once, when its list
-- has no Recall Familiar yet: its own buttons stay, Auto Attack moves only from its old default, a new action takes its button only if no other action has it.
-- Facts: docs/MIRAGE_EDGE.md, Button menu.
local V = 2                                              -- app.PlayerID
local CHANGE, RECALL, AUTO = 8, 9, 14                    -- GameActions
local PAD = {
    field = "Button", kind = "app.config.Link", get = "getKeyAssignArray", class = "app.config.KeyAssign",
    order = { 0, 1, 2, 12, 16, 13, 4, 5, 15, AUTO, RECALL, CHANGE },     -- Shadow, Griffon, Jump, V Attack, Nightmare, Read Book, Lock-On, Change Target, Reset Camera, ...
    oldAuto = 0x200, auto = 0x1,                         -- via.hid.GamePadButton: LT; D-pad Up
    new = { [RECALL] = { id = 30, button = 0x2 }, [CHANGE] = { id = 17, button = 0x200 } },      -- D-pad Down; LT. Row names: Link.ActionID DoppelSummon, ChangeSword
}
local KEYS = {
    field = "Key", kind = "app.config.KeyLink", get = "getKeyBoardAssignArray", class = "app.config.KeyboardAssign",
    order = { 0, 1, 2, 12, 16, 13, 4, 5, 15, AUTO, RECALL, CHANGE, 3 },  -- then Taunt; movement and camera after, as the game has them
    oldAuto = 81, auto = 6,                              -- via.hid.KeyboardKey: Q; mouse 5
    new = { [RECALL] = { id = 38, button = 5 }, [CHANGE] = { id = 17, button = 81 } },          -- mouse 4; Q. KeyLink.ActionID has its own numbers: 38 is Vergil's summon
}

local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; log.info("[UBW controls] " .. what .. " error: " .. tostring(e)) end
    return ok and e
end

local function arrange(ka, s)                            -- true if anything changed
    local list = ka:get_field("LinkList"); if not list then return false end
    local links, by = {}, {}
    for i = 0, list:call("get_Count") - 1 do local l = list:call("get_Item", i); if l then links[#links + 1] = l; by[l:get_field("GameAction")] = l end end
    if #links == 0 or by[RECALL] then return false end   -- nothing yet, or done before: what is there now is the player's
    local function free(b) for _, l in ipairs(links) do if l:get_field(s.field) == b then return false end end return true end
    local auto = by[AUTO]
    if auto then auto:set_field("Default", s.auto); if auto:get_field(s.field) == s.oldAuto and free(s.auto) then auto:set_field(s.field, s.auto) end end
    for _, ga in ipairs({ RECALL, CHANGE }) do           -- Recall first: Change Weapon takes Auto Attack's old button only once Auto Attack has left it
        local n = s.new[ga]; local l = sdk.create_instance(s.kind):add_ref()
        l:set_field("ID", n.id); l:set_field("GameAction", ga); l:set_field("Default", n.button); l:set_field(s.field, free(n.button) and n.button or 0)
        links[#links + 1] = l; by[ga] = l
    end
    local done, sorted = {}, {}
    for _, ga in ipairs(s.order) do if by[ga] then sorted[#sorted + 1] = by[ga]; done[by[ga]] = true end end
    for _, l in ipairs(links) do if not done[l] then sorted[#sorted + 1] = l end end
    list:call("Clear"); for _, l in ipairs(sorted) do list:call("Add", l) end
    return true
end

-- 1) the defaults: after the game's own, for V
local vanilla = false                                    -- "Restore V's vanilla controls": the game's defaults as they are
for _, s in ipairs({ PAD, KEYS }) do
    sdk.hook(sdk.find_type_definition(s.class):get_method("init"), function(args) thread.get_hook_storage().ka = args[2] end, function(r)
        local ka = sdk.to_managed_object(thread.get_hook_storage().ka)
        if not vanilla and ka and ka:get_field("TargetID") == V then
            local done = guarded("defaults", arrange, ka, s); log.info("[UBW controls] CHECK init " .. s.class .. " " .. tostring(done) .. " n" .. tostring(ka:get_field("LinkList"):call("get_Count")))      -- TEMPORARY
        end
        return r
    end)
end

-- 2) the save: once per list, and the pad told at once
local restored, next_ = false, 0
local function lists()
    local m = sdk.get_managed_singleton("app.SaveDataManager"); if not m then return nil end
    return m:call(PAD.get, V), m:call(KEYS.get, V)
end
local function pad() local g = sdk.get_managed_singleton("app.GameManager"); if g then g:call("updatePlayerPadInput") end end
re.on_application_entry("UpdateBehavior", function()
    if restored or os.clock() < next_ then return end; next_ = os.clock() + 1.0
    guarded("save", function()
        local p, k = lists(); local changed = false
        if p and arrange(p, PAD) then changed = true end
        if k and arrange(k, KEYS) then changed = true end
        if changed then pad(); log.info("[UBW controls] V's lists put in order") end
    end)
end)

-- 3) the rows' names. The screen names row i with the i-th text after V's first one in the message file (MenuBase.setMessageId(text, Options_menu_6000, i)), so the names
-- stayed where V's own list had them. Here each row gets the text of the action that is on it now (V's list from the save; keyboard and pad share their beginning).
local FIRST = "2defb578-0fb9-4906-9a2c-02ef2c8d8216"     -- Options_menu_6000, SHADOW
local TEXT = { [0] = 0, [1] = 1, [16] = 2, [2] = 3, [5] = 4, [4] = 5, [12] = 6, [13] = 7, [14] = 8, [15] = 9, [3] = 10 }     -- GameAction: its text after the first
for ga = 18, 25 do TEXT[ga] = ga - 7 end                  -- movement and camera
local OURS = { [RECALL] = "RECALL FAMILIAR", [CHANGE] = "CHANGE WEAPON" }      -- placeholders until K's text audit
local ROWS = { 0, 1, 2, 12, 16, 13, 4, 5, 15, AUTO, RECALL, CHANGE, 3, 18, 19, 20, 21, 22, 23, 24, 25 }
local function rowAction(i)
    local _, k = lists(); local l = k and k:get_field("LinkList"); local x = l and i < l:call("get_Count") and l:call("get_Item", i)
    return x and x:get_field("GameAction") or ROWS[i + 1]
end
local open = 0                                           -- while the options menu is open (os.clock): only then are names looked at
sdk.hook(sdk.find_type_definition("app.ui4000GUI"):get_method("doOnOpen"), function() open = math.huge end, function(r) return r end)
sdk.hook(sdk.find_type_definition("app.ui4000GUI"):get_method("doOnClose"), function() open = 0 end, function(r) return r end)
local seen = 0                                           -- TEMPORARY: what the screen asks for
local function same(g) return g and (g:call("ToString"):lower():gsub("[{}]", "")) == FIRST end
-- MenuBase.setMessageId has two forms: (text, id, offset) and (control, path, id, offset); args from 3 on
for _, f in ipairs({ { "setMessageId(via.gui.Text, System.Guid, System.Int32)", 4, 5, function(a) return a[3] end },
                     { "setMessageId(via.gui.Control, System.String, System.Guid, System.Int32)", 5, 6,
                       function(a) return sdk.to_managed_object(a[3]):call("getObject(System.String)", sdk.to_managed_object(a[4])) end } }) do
    local method, gi, oi, text = f[1], f[2], f[3], f[4]
    sdk.hook(sdk.find_type_definition("app.MenuBase"):get_method(method), function(args)
        local st = thread.get_hook_storage(); st.say = nil
        if os.clock() > open then return end
        guarded("names", function()
            local g = sdk.to_valuetype(args[gi], "System.Guid"); local i = sdk.to_int64(args[oi]) & 0xFFFFFFFF
            if seen < 80 then seen = seen + 1; log.info("[UBW controls] CHECK name " .. gi .. " " .. tostring(g and g:call("ToString")) .. " +" .. i) end
            if not same(g) then return end
            local ga = rowAction(i)
            if OURS[ga] then st.say, st.args = OURS[ga], { [3] = args[3], [4] = args[4] } elseif TEXT[ga] then args[oi] = sdk.to_ptr(TEXT[ga]) end
            st.text = text
        end)
    end, function(r)
        local st = thread.get_hook_storage()
        if st.say then guarded("our names", function() local t = st.text(st.args); if type(t) ~= "table" then t = sdk.to_managed_object(t) end; t:call("set_Message", st.say) end) end
        return r
    end)
end
-- TEMPORARY (v0.17.1): which of V's lists the Controls screen counts its rows from (in the pause menu it showed 10 of 12)
local function dump(label, list)
    local out = {}
    for i = 0, (list and list:call("get_Count") or 0) - 1 do
        local x = list:call("get_Item", i); local l = x and x:get_field("LinkList")
        out[#out + 1] = i .. ":" .. (x and string.format("%x", x:get_address()) .. "/T" .. tostring(x:get_field("TargetID")) .. "/n" .. tostring(l and l:call("get_Count")) or "nil")
    end
    log.info("[UBW controls] CHECK " .. label .. " " .. table.concat(out, " "))
end
for _, name in ipairs({ "setupKeyConfigList", "setupKeyboardConfigList" }) do
    sdk.hook(sdk.find_type_definition("app.ui4000GUI"):get_method(name), function(args)
        thread.get_hook_storage().ui = args[2]; open = math.huge
        guarded("menu lists", function()      -- the screen counts its rows from its own copy, made before the save's is put in (pause menu: only that one)
            local ui = sdk.to_managed_object(args[2])
            for _, x in ipairs({ { "KeyAssignList", PAD }, { "KeyboardAssignList", KEYS } }) do
                local l = ui:get_field(x[1])
                for i = 0, (l and l:call("get_Count") or 0) - 1 do local ka = l:call("get_Item", i); if ka and ka:get_field("TargetID") == V then arrange(ka, x[2]) end end
            end
        end)
    end, function(r)
        guarded("check", function()
            local ui = sdk.to_managed_object(thread.get_hook_storage().ui); seen = 0
            local ids, t = ui:get_field("targetIDList"), {}
            for i = 0, (ids and ids:call("get_Count") or 0) - 1 do t[#t + 1] = tostring(ids:call("get_Item", i)) end
            log.info("[UBW controls] CHECK " .. name .. " target " .. tostring(ui:call("get_TargetPlayerID")) .. " playerID " .. tostring(ui:get_field("playerID")) .. " playerIndex " .. tostring(ui:get_field("playerIndex"))
                .. " listIndex " .. tostring(ui:get_field("listIndex")) .. " targetIDList " .. table.concat(t, ","))
            dump("KeyAssignList", ui:get_field("KeyAssignList")); dump("KeyboardAssignList", ui:get_field("KeyboardAssignList"))
            local m = sdk.get_managed_singleton("app.SaveDataManager"); local out = {}
            for i = 0, 4 do for _, get in ipairs({ PAD.get, KEYS.get }) do
                local ok, x = pcall(m.call, m, get, i); out[#out + 1] = get:sub(4, 6) .. i .. "=" .. (ok and x and string.format("%x", x:get_address()) or "nil")
            end end
            log.info("[UBW controls] CHECK save " .. table.concat(out, " "))
            for _, f in ipairs({ "gameData", "appendData" }) do
                local d = ui:get_field(f); out = {}
                if d then for _, get in ipairs({ "getKeyAssignArray", "getKeyBoardAssignArray" }) do local ok, a = pcall(d.call, d, get .. "()")
                    for i = 0, (ok and a and a:get_size() or 0) - 1 do local x = a:get_element(i); out[#out + 1] = get:sub(4, 6) .. i .. "=" .. (x and string.format("%x/n%d", x:get_address(), x:get_field("LinkList"):call("get_Count")) or "nil") end
                end end
                log.info("[UBW controls] CHECK " .. f .. " " .. (d and string.format("%x ", d:get_address()) or "nil ") .. table.concat(out, " "))
            end
            local list = ui:get_field("controlList"); local o = {}
            for _, mm in ipairs({ "get_ItemCount", "get_ItemMax" }) do local ok, x = pcall(list.call, list, mm); if ok then o[#o + 1] = mm .. "=" .. tostring(x) end end
            log.info("[UBW controls] CHECK list " .. table.concat(o, " "))
        end)
        return r
    end)
end

return function()                                        -- the menu
    if not imgui.tree_node("V's controls") then return end
    imgui.text("Auto Attack, Recall Familiar and Change Weapon are in the game's Controls screen for V.")
    if imgui.button("Restore V's vanilla controls") then
        guarded("restore", function()
            vanilla = true; local p, k = lists(); if p then p:call("init") end; if k then k:call("init") end; vanilla = false
            restored = true; pad(); log.info("[UBW controls] V's vanilla controls restored")
        end)
        vanilla = false
    end
    imgui.text("Before uninstalling: also undoes your own bindings for V. They stay vanilla until the scripts are reset.")
    imgui.tree_pop()
end
