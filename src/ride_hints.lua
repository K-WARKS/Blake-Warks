-- What the buttons do while V rides a captured demon, on the screen (K, 2026-12-22): in the game's own two boxes for that, the ones of its first missions (app.ui7002GUI). It opens them for as long as there is something in MenuManager's list of tutorial commands, and takes them away when that is empty again.
-- Two of the game's entries are asked for, with room for two lines each (Area Long), and their texts replaced. While the lock-on is held, they show what goes with it.
local tune = state.ride or {}; state.ride = tune
if tune.hints == nil then tune.hints = true end
tune.hints_x, tune.hints_y = nil, nil
local ENTRIES = { 29, 35 }                               -- app.menu.TutorialCommand: AutoMode, DemonDante2
local STICK, CANE, LOCK, JUMP, BOOK = "<ICON ACT_LS>", "<ICON ACT_BtnR>", "<ICON ACT_RB>", "<ICON ACT_BtnD>", "<ICON ACT_RT>"       -- the game's names for them, as in its own texts
local HELD = 0x10                                        -- lock-on, PadInput
-- The Queen's are K's own words (2026-12-28), and the pattern for all others: "<DEMON> <what became of it>", how to steer and to end it; ATTACK; with lock-on the special ones, "<input>: <name>"; spaces around the "+"; no full stops, as in all the game's hints
local MORE, COST = "\r\nHold " .. LOCK .. " for additional attack options", "\r\nConsumes 1 stock of DT Gauge when performed"
local PAGES = { ["app.Em0400"] = {                       -- after K's pattern, read by him
    free = { { "BEHEMOTH BONDAGE", "Steer with " .. STICK .. ", press " .. JUMP .. " to finish it" .. MORE }, { "ATTACK", CANE .. " to attack, with " .. LOCK .. " also to the sides" } },
    lock = { { "SPECIAL ATTACKS", STICK .. " forward + " .. CANE .. ": Pounce\r\n" .. STICK .. " back + " .. CANE .. ": Backblast" }, { "RAMPAGE", STICK .. " full circle + " .. CANE .. COST } },
}, ["app.Em0103"] = {                                    -- since v0.64.0 hers need lock-on, too (K); so the sides are named with it
    free = { { "EMPUSA QUEEN DETHRONED", "Steer with " .. STICK .. ", press " .. JUMP .. " to finish her" .. MORE }, { "ATTACK", CANE .. " to attack, with " .. LOCK .. " also to the sides\r\nHold " .. BOOK .. " to grab and devour a demon" } },
    lock = { { "SPECIAL ATTACKS", STICK .. " forward + " .. CANE .. ": Queen's Leap\r\n" .. STICK .. " back + " .. CANE .. ": Inverse Impale" }, { "ROYAL RUSHDOWN", STICK .. " back to forward + " .. CANE .. ", hold to extend" .. COST } },
}, ["app.Em0601"] = {                                    -- names and texts: K, 2026-12-29
    free = { { "PROTO ANGELO BROKEN", "Steer with " .. STICK .. ", press " .. JUMP .. " to finish him" .. MORE }, { "ATTACK", "Press " .. CANE .. " to attack and perform combos\r\nHold " .. BOOK .. " to guard and counter" } },
    lock = { { "SPECIAL ATTACKS", STICK .. " forward + " .. CANE .. ": Arc of Remembrance\r\n" .. STICK .. " back + " .. CANE .. ": High Treason" }, { "DEATH MARCH", STICK .. " back to forward + " .. CANE .. ", hold to extend" .. COST } },
} }
local function pagesOf(r) return PAGES[r.k.name or "app.Em0400"] end
local on, boxes, shown = false, {}, nil
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; log.info("[UBW ride hints] " .. what .. " error: " .. tostring(e)) end; return ok and e end
local function is(c, kind) return c:get_type_definition():is_a(kind) end
local function walk(c, f) while c do f(c); local k = is(c, "via.gui.TransformObject") and c:call("get_Child"); if k then walk(k, f) end; c = c:call("get_Next") end end
local function menus() return sdk.get_managed_singleton("app.MenuManager") end
local function ask()                                     -- not while the game has something of its own there
    local m = menus(); local l = m and m:call("get_TutorialList"); if not l or l:call("get_Count") > 0 then return end
    on, boxes, shown = true, {}, nil; for _, x in ipairs(ENTRIES) do m:call("requestTutorialCommand", x) end
end
local function away() on, boxes, shown = false, {}, nil; local m = menus(); if m then for _, x in ipairs(ENTRIES) do m:call("removeTutorialCommand", x) end end
end
re.on_application_entry("LateUpdateBehavior", function()
    local r = shared.ridden; local want = tune.hints and r ~= nil and not r.ending and pagesOf(r) ~= nil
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
sdk.hook(sdk.find_type_definition("app.ui7002GUI"):get_method("doUpdate"), function()
    if not on then return end; local r = shared.ridden; local pages = r and pagesOf(r); if not pages then return end; local page = (r.old or 0) & HELD ~= 0 and "lock" or "free"; if page == shown or not boxes[1] then return end
    shown = page
    guarded("texts", function()
        for i, x in ipairs(pages[page]) do
            local box = boxes[i]; if box and box.title then box.title:call("set_Message", sdk.create_managed_string(x[1])) end; if box and box.text then box.text:call("set_Message", sdk.create_managed_string(x[2])) end
        end
    end)
end, function(r) return r end)
re.on_script_reset(function() if on then pcall(away) end end)
shared.rideHints = function() local c, x = imgui.checkbox("Show its controls while riding", tune.hints); if c then tune.hints = x; save() end end
