-- What the buttons do while V rides the Behemoth, on the screen (K, 2026-12-22): in the game's own two boxes for that, the ones of its first missions (app.ui7002GUI). It opens them for as long as there is something in MenuManager's list of tutorial commands, and takes them away when that is empty again.
-- Two of the game's entries are asked for, with room for two lines each (Area Long), and their texts replaced. While the lock-on is held, they show what goes with it.
local tune = state.ride or {}; state.ride = tune
if tune.hints == nil then tune.hints = true end
local ENTRIES = { 29, 35 }                               -- app.menu.TutorialCommand: AutoMode, DemonDante2
local STICK, CANE, LOCK, JUMP = "<ICON ACT_LS>", "<ICON ACT_BtnR>", "<ICON ACT_RB>", "<ICON ACT_BtnD>"       -- the game's names for them, as in its own texts
local HELD = 0x10                                        -- lock-on, PadInput
local PAGES = {
    free = { { "BEHEMOTH", "Steer with " .. STICK .. ", tilt fully to charge\r\nHold " .. LOCK .. " for more, " .. JUMP .. " to jump off" }, { "ATTACK", CANE .. " alone, or with " .. STICK .. " to the side\r\nor away from where it faces" } },
    lock = { { "POUNCE", LOCK .. "+" .. STICK .. " forward+" .. CANE }, { "RAMPAGE", LOCK .. "+" .. STICK .. " full circle+" .. CANE .. "\r\nUses 1 stock of DT Gauge" } },
}
local on, boxes, shown, leaving = false, {}, nil, 0       -- leaving: frames until they have faded, then the game's place is given back
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; log.info("[UBW ride hints] " .. what .. " error: " .. tostring(e)) end; return ok and e end
local function is(c, kind) return c:get_type_definition():is_a(kind) end
local function walk(c, f) while c do f(c); local k = is(c, "via.gui.TransformObject") and c:call("get_Child"); if k then walk(k, f) end; c = c:call("get_Next") end end
local function menus() return sdk.get_managed_singleton("app.MenuManager") end
-- where they stand: K has something else at the top left. Moved from the game's place by as much as he picks (the screen is 1920 by 1080)
tune.hints_x, tune.hints_y = tune.hints_x or 0.0, tune.hints_y or 0.0
local spot = nil
local function place(ui)
    local p = sdk.to_managed_object(ui):get_field("topPanel"); if not p then return end
    if not spot or spot.p:get_address() ~= p:get_address() then local at = p:call("get_Position"); spot = { p = p:add_ref(), x = at.x, y = at.y, z = at.z } end
    if spot.dx ~= tune.hints_x or spot.dy ~= tune.hints_y then spot.dx, spot.dy = tune.hints_x, tune.hints_y; p:call("set_Position", Vector3f.new(spot.x + spot.dx, spot.y + spot.dy, spot.z)) end
end
local function back() if spot then local s = spot; spot = nil; s.p:call("set_Position", Vector3f.new(s.x, s.y, s.z)) end end
local function ask()                                     -- not while the game has something of its own there
    local m = menus(); local l = m and m:call("get_TutorialList"); if not l or l:call("get_Count") > 0 then return end
    on, boxes, shown = true, {}, nil; for _, x in ipairs(ENTRIES) do m:call("requestTutorialCommand", x) end
end
local function away() on, boxes, shown = false, {}, nil; local m = menus(); if m then for _, x in ipairs(ENTRIES) do m:call("removeTutorialCommand", x) end end; leaving = 90 end
re.on_application_entry("LateUpdateBehavior", function()
    local r = shared.ridden; local want = tune.hints and r ~= nil and not r.ending
    if not on and leaving > 0 then leaving = leaving - 1; if leaving == 0 then guarded("back", back) end end
    if want and not on then guarded("ask", ask) elseif on and not want then guarded("away", away) end
end)
-- the game has filled in a box: find its two texts
sdk.hook(sdk.find_type_definition("app.ui7002GUI"):get_method("setupCommandPanel"), function(args)
    local st = thread.get_hook_storage(); st.ui = nil; if on then st.ui, st.i = args[2], sdk.to_int64(args[3]) & 0xFFFFFFFF end
end, function(r)
    local st = thread.get_hook_storage(); if not st.ui then return r end
    guarded("box", function()
        local l = sdk.to_managed_object(st.ui):get_field("commandPanel"); if st.i >= math.min(l:call("get_Count"), #ENTRIES) then return end
        local box = {}; walk(l:call("get_Item", st.i):call("get_Child"), function(c)
            if not is(c, "via.gui.Text") then return end
            local n = c:call("get_Name"); if n == "m_command" then box.text = c:add_ref() elseif n == "m_command_name" then box.title = c:add_ref() end       -- both are there by the ids of their texts, so get_Message is empty (K's log)
        end)
        boxes[st.i + 1] = box; shown = nil
    end)
    st.ui = nil; return r
end)
sdk.hook(sdk.find_type_definition("app.ui7002GUI"):get_method("doUpdate"), function(args)
    if not on then return end; guarded("place", place, args[2]); local r = shared.ridden; local page = r and (r.old or 0) & HELD ~= 0 and "lock" or "free"; if page == shown or not boxes[1] then return end
    shown = page
    guarded("texts", function()
        for i, x in ipairs(PAGES[page]) do
            local box = boxes[i]; if box and box.title then box.title:call("set_Message", sdk.create_managed_string(x[1])) end; if box and box.text then box.text:call("set_Message", sdk.create_managed_string(x[2])) end
        end
    end)
end, function(r) return r end)
re.on_script_reset(function() if on then pcall(away) end; pcall(back) end)
shared.rideHints = function() local c, x = imgui.checkbox("Show its controls", tune.hints); if c then tune.hints = x; save() end
    for _, s in ipairs({ { "hints_x", "Controls: to the right", 1400.0 }, { "hints_y", "Controls: down", 800.0 } }) do local d, y = imgui.slider_float(s[2], tune[s[1]], 0.0, s[3], "%.0f"); if d then tune[s[1]] = y; save() end end
end
