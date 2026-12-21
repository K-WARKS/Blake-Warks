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
        if not vanilla and ka and ka:get_field("TargetID") == V then guarded("defaults", arrange, ka, s) end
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

-- TEMPORARY (v0.17.0): what the Controls screen shows for V, to learn the cap on its rows and where a row's name comes from
local function texts(c, out)
    while c do
        local td = c:get_type_definition()
        if td:is_a("via.gui.Text") then out[#out + 1] = tostring(c:call("get_MessageId"):call("ToString")) .. " = " .. tostring(c:call("get_Message")) end
        if td:is_a("via.gui.TransformObject") then texts(c:call("get_Child"), out) end
        c = c:call("get_Next")
    end
end
for _, name in ipairs({ "setupKeyConfigList", "setupKeyboardConfigList" }) do
    sdk.hook(sdk.find_type_definition("app.ui4000GUI"):get_method(name), function(args) thread.get_hook_storage().ui = args[2] end, function(r)
        guarded("check", function()
            local ui = sdk.to_managed_object(thread.get_hook_storage().ui); local id = ui:call("get_TargetPlayerID"); if id ~= V then return end
            local ka = ui:get_field(name == "setupKeyConfigList" and "KeyAssignList" or "KeyboardAssignList"); local mine
            for i = 0, ka:call("get_Count") - 1 do local x = ka:call("get_Item", i); if x and x:get_field("TargetID") == V then mine = x end end
            local links = mine and mine:get_field("LinkList"); local row = {}
            for i = 0, (links and links:call("get_Count") or 0) - 1 do local l = links:call("get_Item", i); row[#row + 1] = l:get_field("ID") .. "/" .. l:get_field("GameAction") .. "/" .. l:get_field(name == "setupKeyConfigList" and "Button" or "Key") end
            log.info("[UBW controls] CHECK " .. name .. " links " .. table.concat(row, " "))
            local list = ui:get_field("controlList"); local out = {}
            for _, m in ipairs({ "get_ItemNum", "get_ItemCount", "get_ItemMax", "get_SelectedIndex" }) do local ok, x = pcall(list.call, list, m); if ok then out[#out + 1] = m .. "=" .. tostring(x) end end
            log.info("[UBW controls] CHECK list " .. table.concat(out, " "))
            out = {}; texts(list:call("get_Child"), out)
            for i, t in ipairs(out) do log.info("[UBW controls] CHECK text " .. i .. " " .. t) end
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
