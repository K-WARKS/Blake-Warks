-- Blake-Warks: V reads William Blake from his book. Poem chosen on the press, a bookmark per poem,
-- pages keep turning while the button is held.
-- v0.1.7-alpha (temporary debug logging on: [BLAKE] lines in re2_framework_log.txt)
--
-- Controls (V's DT Recovery button, LB by default):
--   tap or hold           read the next stanza of Auguries of Innocence
--   lock-on + forward     the second poem      lock-on + back     the third poem
--   keep holding          V turns the page and reads on until the poem ends or you let go
--
-- How it works
--   Tap:      the book opens once V's DT Recovery press timer (PlayerV.dtRecoveryPress, frames held)
--             reaches its maximum (Pl0200DTRecoveryParameter.ActivetionTime, 30). On the press the script
--             fills the timer, so the book opens at once, and clears it when the book starts: the timer is
--             not reset on release, and a stale full timer re-opens the book when it closes.
--             Letting go reads one page and closes it (vanilla).
--   Voice:    the vanilla book event is silent in this mod's bank; on each page (VBookAction phase 1 or 2,
--             the moment the vanilla line would play) the script triggers the poem's next stanza through
--             V's WwiseContainer. A stanza never starts over the previous one: it waits for it to finish.
--   Pages:    V's book layer runs FSM tree 2: DTRecovery.Start -> Loop -> End. In Loop, V's motion layer 2
--             plays the reading sequence (bank 20, motion 902, 1280 frames: Page2 at 550, End at 1280) and
--             the book plays its own 1280-frame Loop motion in step. While the button is held and the poem
--             has stanzas left, both are set back to frame 540 just before the End key, so the game turns
--             the page again at 550 and the script reads the next stanza once the page has turned
--             (Page-turn delay after the key, set in the menu).
--   Rewinds:  a backward frame jump fires the skipped range's sequence events in reverse (the page-turn
--             sound played at the jump and again at the turn), so during Loop both layers run with
--             SequenceUpdateMode.DisableReverseEvent; their own modes are restored when the book leaves Loop.
--   Pacing:   page keys wait for the line. Before a key (Page2 at 550, or the close at 1280 once the button
--             is released) V's layer 2 and the book are slowed just enough for the key to land "Turn lead"
--             seconds before the line ends (default -0.3: 0.3 s after; never below 0.25x). Holding past Page2, the rewind happens when the line is
--             about to end rather than at a fixed frame, and a line that outlasts the sequence gets a
--             deeper rewind, so the next turn always follows the end of the line.
--             When a poem ends with the button still held, the press timer is kept empty until release,
--             so the game does not re-open the book and start the poem over.
--   Bookmarks: next stanza per poem, saved to reframework/data/blake_warks.json. Finishing a poem resets
--             its bookmark, and V closes the book.

local POEMS = --@@POEMS@@

local CFG_FILE = "blake_warks.json"
local state = json.load_file(CFG_FILE) or {}
if type(state.bookmarks) ~= "table" then state.bookmarks = {} end
state.activationFrames = nil   -- v0.1.0/0.1.1 setting, no longer used
if type(state.directionDeg) ~= "number" then state.directionDeg = 60 end
if type(state.turnDelay) ~= "number" then state.turnDelay = 1.5 end   -- seconds from a page key to the page being turned
if type(state.turnLead) ~= "number" then state.turnLead = -0.3 end   -- page key relative to the end of the line (s; negative = after)
state.bookSync = nil   -- v0.1.6 setting, no longer used
local function save() json.dump_file(CFG_FILE, state) end

-- TEMPORARY debug logging (remove once the v0.1.0 bugs are understood)
local DEBUG = true
local t0 = os.clock()
local function D(fmt, ...) if DEBUG then log.info(string.format("[BLAKE] t=%.2f " .. fmt, os.clock() - t0, ...)) end end

local PI = sdk.find_type_definition("app.PadInput")
local DTR = PI:get_field("DTRecovery"):get_data(nil)

local function getV()
    local pm = sdk.get_managed_singleton("app.PlayerManager"); if not pm then return nil end
    local p = pm:call("get_manualPlayer")
    if p and p:get_type_definition():get_full_name() == "app.PlayerV" then return p end
end
local function bindBits(pad, flag)
    local idx = 0; local f = flag
    while f > 1 do f = f // 2; idx = idx + 1 end
    local arr = pad:get_field("<keyAssignArray>k__BackingField"); if not arr then return 0 end
    local ok, v = pcall(arr.get_element, arr, idx)
    if not ok or v == nil then return 0 end
    if type(v) ~= "number" then local ok2, x = pcall(v.get_field, v, "value__"); v = ok2 and x or 0 end
    return v
end
local function comp(v, tname)
    local ok, c = pcall(function() return v:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof(tname)) end)
    return ok and c or nil
end

-- next stanza for a new reading (a finished poem starts over)
local function poemNext(p)
    local n = state.bookmarks[p.key]
    if type(n) ~= "number" or n < 1 or n > #p.stanzas then n = 1 end
    return n
end

-- per-reading state
local held = false
local chosen = 1              -- poem picked at the last press
local reading = nil           -- { poem = POEMS[i], node = FSM tree 2 node, book = VBookAction } while the book is out
local queued = nil            -- { req, secs } waiting for the previous stanza to finish
local busyUntil = 0
local READ_BANK, READ_MOTION = 20, 902
local REWIND_AT, REWIND_TO, PAGE2, SEQ_END = 1260, 540, 550, 1280
local REWIND_MIN = 100        -- never rewind into the book's opening frames
local MIN_SPEED = 0.25
local paced = false           -- layer speeds changed this reading
-- A backward set_Frame plays the skipped range in reverse and fires its sequence events (the page-turn
-- sound at ~550 played at the jump and again at the real turn). While reading, both layers run with
-- via.motion.SequenceUpdateMode.DisableReverseEvent; their own modes come back when the book leaves Loop.
local SEQ_NO_REVERSE = 2
local savedModes = nil        -- { {layer, mode}, ... } while the guard is on
local rewound = false         -- set back this page; read the stanza once the page turns
local finishedLatch = false   -- poem ended while held: keep the press timer empty until release
local dbgNode, dbgBook, dbgBookMot = nil, nil, nil
local BOOKMOT = {}
pcall(function()
    local bm = sdk.find_type_definition("app.fsm2.player.pl0200.VBookAction.BookMotion")
    for _, n in ipairs({ "Open", "Loop", "Close_Page1", "Close_Page2" }) do BOOKMOT[bm:get_field(n):get_data(nil)] = n end
end)

local function chooseAtPress(v, pad)
    local ok, lock = pcall(function() return v:call("get_isLockOn") end)
    if ok and lock then
        if pad:call("isFrontInput", state.directionDeg) and POEMS[2] then return 2 end
        if pad:call("isBackInput", state.directionDeg) and POEMS[3] then return 3 end
    end
    return 1
end

local function stanzasLeft()
    return reading and reading.next + (queued and 1 or 0) <= #reading.poem.stanzas
end

-- when the current line (and a waiting one) will have finished, or nil if V is silent
local function speechEnd()
    local now, t = os.clock(), busyUntil > os.clock() and busyUntil or nil
    if queued then t = math.max(queued.at, busyUntil, now) + queued.secs + 0.25 end
    return t
end

-- delay: seconds after the page key (0 for Page1, which needs no turn)
local function pageTurned(delay)
    if not reading or queued or not stanzasLeft() then return end   -- one line waiting at most; silent page when done
    local n = reading.next
    local st = reading.poem.stanzas[n]
    queued = { req = st[1], secs = st[2], poem = reading.poem, n = n, at = os.clock() + delay }
end

local function playQueued(v)
    if not queued or os.clock() < queued.at then return end
    if os.clock() < busyUntil then
        if not queued.waitLogged then queued.waitLogged = true; D("stanza %s #%d waits %.2fs for the previous one", queued.poem.key, queued.n, busyUntil - os.clock()) end
        return
    end
    local wc = comp(v, "via.wwise.WwiseContainer"); if not wc then return end
    local ok = pcall(function() wc:call("trigger(System.UInt32)", queued.req) end)
    D("stanza %s #%d req=%d (%.1fs) trigger=%s", queued.poem.key, queued.n, queued.req, queued.secs, tostring(ok))
    busyUntil = os.clock() + queued.secs + 0.25
    state.bookmarks[queued.poem.key] = queued.n + 1; save()   -- may pass the end: poemNext wraps it for the next reading
    if reading and reading.poem == queued.poem then reading.next = queued.n + 1 end
    queued = nil
end

re.on_frame(function()
    local v = getV(); if not v then held = false; return end

    -- undo v0.1.0/0.1.1's lowered threshold if this game session still has it
    pcall(function()
        local prm = v:get_field("CharacteristicParameter"):get_field("Skill"):get_field("DTRecovery")
        if prm:get_field("ActivetionTime") < 30 then prm:set_field("ActivetionTime", 30.0) end
        local pc = v:call("get_dtRecoveryPress")
        if pc and pc:get_field("<maxTimer>k__BackingField") < 30 then pc:set_field("<maxTimer>k__BackingField", 30.0) end
    end)

    local pad = v:call("get_padInput")
    if pad then
        local bits = bindBits(pad, DTR)
        local h = bits ~= 0 and ((pad:get_field("<padButton>k__BackingField") or 0) & bits) ~= 0
        if h and not held and not reading then
            chosen = chooseAtPress(v, pad)
            pcall(function()     -- tap to read: fill the press timer (only with no book out, or it re-opens the book)
                local pc = v:call("get_dtRecoveryPress")
                pc:set_field("<timer>k__BackingField", pc:get_field("<maxTimer>k__BackingField"))
            end)
        end
        if h ~= held then
            local pc = v:call("get_dtRecoveryPress")
            D("button %s  poem=%s  press timer=%s max=%s", h and "DOWN" or "UP", POEMS[chosen].key,
              tostring(pc and pc:get_field("<timer>k__BackingField")), tostring(pc and pc:get_field("<maxTimer>k__BackingField")))
        end
        held = h
        if not held then finishedLatch = false end
        if finishedLatch then pcall(function() v:call("get_dtRecoveryPress"):set_field("<timer>k__BackingField", 0.0) end) end
    end

    playQueued(v)

    local fsm = comp(v, "via.motion.MotionFsm2"); if not fsm then return end
    local ok, node = pcall(function() return fsm:call("getCurrentNodeName", 2) end)
    node = ok and tostring(node) or ""
    if node ~= dbgNode then
        if savedModes and node ~= "DTRecovery.Loop" then
            for _, e in ipairs(savedModes) do pcall(function() e[1]:call("set_SequenceUpdateMode", e[2]) end) end
            D("sequence guard off (%d layers restored)", #savedModes)
            savedModes = nil
        end
        if paced and node ~= "DTRecovery.Loop" then
            paced = false
            pcall(function()
                comp(v, "via.motion.Motion"):call("getLayer", 2):call("set_Speed", 1.0)
                if reading and reading.book then reading.book:call("get_cachedBookMotion"):call("getLayer", 0):call("set_Speed", 1.0) end
            end)
        end
        dbgNode = node
        D("FSM2 %s  held=%s reading=%s", node, tostring(held), reading and reading.poem.key or "nil")
        if node == "DTRecovery.Start" then     -- the press has been used: clear it so it can't re-open the book
            pcall(function() v:call("get_dtRecoveryPress"):set_field("<timer>k__BackingField", 0.0) end)
        end
    end
    if reading and node == "DTRecovery.Loop" and reading.book then
        local okl, layer = pcall(function() return comp(v, "via.motion.Motion"):call("getLayer", 2) end)
        local okb, blayer = pcall(function() return reading.book:call("get_cachedBookMotion"):call("getLayer", 0) end)
        if okl and layer and okb and blayer and layer:call("get_MotionBankID") == READ_BANK and layer:call("get_MotionID") == READ_MOTION then
            if not savedModes then
                savedModes = {}
                for _, l in ipairs({ layer, blayer }) do
                    local okm, m = pcall(function() return l:call("get_SequenceUpdateMode") end)
                    if okm and m ~= SEQ_NO_REVERSE then
                        savedModes[#savedModes + 1] = { l, m }
                        pcall(function() l:call("set_SequenceUpdateMode", SEQ_NO_REVERSE) end)
                    end
                end
                D("sequence guard on (%d layers changed)", #savedModes)
            end
            local f, now = layer:call("get_Frame"), os.clock()
            local T = speechEnd(); if T then T = T - state.turnLead end
            local function speed(x)
                local cur = layer:call("get_Speed") or 1
                if math.abs(cur - x) > 0.01 then
                    if math.abs(cur - x) > 0.05 then D("pace: speed %.2f -> %.2f at frame %.0f", cur, x, f) end
                    layer:call("set_Speed", x); blayer:call("set_Speed", x); paced = x ~= 1.0
                end
            end
            -- how fast to go so the next key (page turn or close) lands just after the line ends
            local function paceTo(key)
                if not T or T <= now then speed(1.0) return end
                speed(math.max(MIN_SPEED, math.min(1.0, (key - f) / ((T - now) * 60))))
            end
            if rewound and f >= PAGE2 and f < REWIND_AT then
                rewound = false
                pageTurned(state.turnDelay)
            end
            if f < PAGE2 then
                paceTo(PAGE2)                                   -- Page2 turn, or End when released
            elseif held and stanzasLeft() then
                speed(1.0)
                -- early rewind only once this page's line is playing (not queued, past the turn delay)
                local started = not queued and f >= PAGE2 + state.turnDelay * 60 + 10
                local due = started and (not T or now >= T - (PAGE2 - REWIND_TO) / 60)
                if f >= REWIND_AT or due then
                    local to = REWIND_TO
                    if T and not due then to = math.max(REWIND_MIN, math.floor(PAGE2 - (T - now) * 60)) end
                    pcall(function() layer:call("set_Frame", to); blayer:call("set_Frame", to) end)
                    rewound = true
                    D("rewind: %.0f -> %d (line ends in %.1fs)", f, to, T and (T - now) or 0)
                end
            else
                paceTo(SEQ_END)                                 -- released or poem done: close after the line
            end
        end
    end
    if not reading then return end
    if node ~= reading.node then
        reading.node = node
        if node == "DTRecovery.End" then
            local p = reading.poem
            local left = stanzasLeft()
            if not left then
                state.bookmarks[p.key] = 1; save()
                if held then finishedLatch = true end
            end
            D("End: poem %s left=%s held=%s", p.key, tostring(left), tostring(held))
        end
    end
end)

local td = sdk.find_type_definition("app.fsm2.player.pl0200.VBookAction")
local lastPhase = {}
local function phaseOf(me) local ok, ph = pcall(function() return me:call("get_phase") end) return ok and ph or nil end
sdk.hook(td:get_method("start"), function(args)
    local me = sdk.to_managed_object(args[2]); if not me then return end
    lastPhase[me:get_address()] = phaseOf(me)       -- the value left over from the previous reading
    dbgBook = me; dbgBookMot = nil
    D("VBookAction start (stale phase %s), reading=%s", tostring(lastPhase[me:get_address()]), reading and reading.poem.key or "nil")
    if not reading then local p = POEMS[chosen] or POEMS[1]; reading = { poem = p, node = "", next = poemNext(p) } end
    reading.book = me; rewound = false
end, function(r) return r end)
sdk.hook(td:get_method("update"), function(args)
    local me = sdk.to_managed_object(args[2]); if not me then return end
    local a = me:get_address(); local ph = phaseOf(me)
    if ph ~= lastPhase[a] then
        lastPhase[a] = ph
        D("VBookAction phase %s", tostring(ph))
        if ph == 1 then pageTurned(0) elseif ph == 2 then pageTurned(state.turnDelay) end
    end
end, function(r) return r end)
sdk.hook(td:get_method("end"), function(args)
    local me = sdk.to_managed_object(args[2]); if me then lastPhase[me:get_address()] = nil end
    D("VBookAction end, node=%s", reading and reading.node or "-")
    if dbgBook == me then dbgBook = nil end
    if reading and reading.node ~= "DTRecovery.Loop" then reading = nil end
    rewound = false
end, function(r) return r end)

re.on_draw_ui(function()
    if not imgui.tree_node("Blake-Warks") then return end
    local c, d = imgui.slider_float("Page-turn delay (s)", state.turnDelay, 0.0, 3.0, "%.2f")
    if c then state.turnDelay = d; save() end
    c, d = imgui.slider_float("Turn lead (s, + = turn before the line ends)", state.turnLead, -1.5, 2.0, "%.2f")
    if c then state.turnLead = d; save() end
    for _, p in ipairs(POEMS) do
        imgui.text(string.format("%s: stanza %d of %d", p.title, poemNext(p), #p.stanzas))
    end
    if imgui.button("Reset bookmarks") then state.bookmarks = {}; save() end
    imgui.tree_pop()
end)
