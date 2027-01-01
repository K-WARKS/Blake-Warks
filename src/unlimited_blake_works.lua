-- Unlimited Blake Works: V reads William Blake from his book. Poem chosen on the press, a bookmark per
-- poem, pages keep turning while the button is held. Holding his cane attack summons Vergil's sword formations as canes.
-- v0.90.2-alpha
--
-- Controls (V's DT Recovery button, LB by default):
--   tap or hold           read the next stanza of Auguries of Innocence
--   DT under one bar      "The Angel that presided o'er my birth" (whatever the stick says)
--   lock-on + forward / back   other poems (slots for later; empty slots read Auguries)
--   lock-on + forward     The Tyger
--   keep holding          V turns the page and reads on until Auguries ends or you let go; after another poem he goes on with Auguries
-- Controls (V's cane attack, B by default; a tap is his own attack):
--   hold                  Spiral Canes; hold again and let go to fire them
--   lock-on + back, hold                  Storm Canes
--   lock-on + forward, hold               Blistering Canes
--   lock-on + back, forward, hold         Heavy Rain Canes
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
--             (1.5 s after the key).
--   Rewinds:  a backward frame jump fires the skipped range's sequence events in reverse (the page-turn
--             sound played at the jump and again at the turn), so during Loop both layers run with
--             SequenceUpdateMode.DisableReverseEvent; their own modes are restored when the book leaves Loop.
--   Pacing:   page keys wait for the line. Before a key (Page2 at 550, or the close at 1280 once the button
--             is released) V's layer 2 and the book are slowed just enough for the key to land "Turn lead"
--             seconds before the line ends (default -0.3: 0.3 s after; never below 0.25x). Holding past
--             Page2, the rewind happens when the line is about to end rather than at a fixed frame, and a line that outlasts the sequence gets a
--             deeper rewind, so the next turn always follows the end of the line.
--             When a poem ends with the button still held, the press timer is kept empty until release,
--             so the game does not re-open the book and start the poem over.
--   Leaving:  a jump, a hit or an attack can take V out of the book at any point; the reading is over then, and a line that waits for
--             its page is dropped. Opening the book again while the old line still runs stops that line.
--   Refusals: V's voice request can be refused while he says something more important. The sound driver tells whether a line started;
--             a refused one, or one cut off by another line, is asked for again and keeps its place in the poem.
--   DT:       the game only gives DT for reading in battle, with an enemy within 20 m (PlayerDevilTriggerRecoveryAction). The option
--             "DT Rhyme Downtime" gives it outside battle too, up to three bars.
--   Bookmarks: next stanza per poem, saved to reframework/data/unlimited_blake_works.json. A stanza counts as read once its line
--             has played to the end. At the end of a poem V closes the book, and the poem starts over next time.

local POEMS = --@@POEMS@@

local CFG_FILE = "unlimited_blake_works.json"
local OLD_CFG = "blake_warks.json"   -- alpha builds before the rename
local state = json.load_file(CFG_FILE) or json.load_file(OLD_CFG) or {}
if type(state.bookmarks) ~= "table" then state.bookmarks = {} end
state.activationFrames = nil   -- v0.1.0/0.1.1 setting, no longer used
if type(state.directionDeg) ~= "number" then state.directionDeg = 60 end
state.turnDelay, state.turnLead = nil, nil
-- What a player can switch off (K, 2026-12-31), all on by default. Off is the game as it was; what is under way ends as it began. Three have their switch with their own settings
if type(state.features) ~= "table" then state.features = {} end
for _, k in ipairs({ "poems", "familiars", "nightmare", "capture" }) do if type(state.features[k]) ~= "boolean" then state.features[k] = true end end
local HOME_OF = { canes = "canes", combo = "combo", blade = "mirage" }
local function enabled(k)
    if k == "gambit" then return enabled("canes") or enabled("blade") end      -- its new input is there because B is theirs (K)
    local own = HOME_OF[k]; if own then return state[own] ~= nil and state[own].enabled == true end
    return state.features[k] == true
end
local TURN_DELAY = 1.5   -- seconds from a page key to the page being turned
local TURN_LEAD = 0.0    -- page key relative to the end of the line (s; negative = after)
state.downtime = state.downtime == true             -- DT for reading outside battle
state.bookSync = nil   -- v0.1.6 setting, no longer used
local function save() json.dump_file(CFG_FILE, state) end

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
local paused, wall, stood = false, os.clock(), 0.0      -- lines stop with the game, so our clock does too
local function clock() return os.clock() - stood end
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
local lastNode = nil          -- FSM tree 2 node seen last frame
-- Without the poems the book is the game's: two passages in turn, one for each page, no faster, no longer. Its own event for them is silent in this mod's bank, so they are asked for here
local plain = { n = 0 }       -- on: such a book is out; due: { req, at }

local function poemFor(slot)
    for i, p in ipairs(POEMS) do if p.slot == slot then return i end end
end

-- The easter egg: lock-on, a full circle of the left stick and read, while V's cane is powered up by his taunt from Bloody Palace
local CIRCLE = { within = 1.5, degrees = 330.0, turns = {} }     -- seconds, the press included; small steps back count against it
local function turnStick(pad)
    local c = CIRCLE; local s, far = pad:get_field("<axisRaw_L>k__BackingField"), pad:get_field("<axisMagnitudeL>k__BackingField")
    while c.turns[1] and clock() - c.turns[1][1] > c.within do table.remove(c.turns, 1) end
    if not s or not far or far < 0.5 then c.last = nil; return end
    local a = math.deg(math.atan(s.x, s.y))
    if c.last then local d = (a - c.last + 180.0) % 360.0 - 180.0; if math.abs(d) < 150.0 then c.turns[#c.turns + 1] = { clock(), d } end end      -- farther in one frame: no way of telling which way round
    c.last = a
end
local function circled(v)
    local sum = 0.0; for _, t in ipairs(CIRCLE.turns) do sum = sum + t[2] end
    if math.abs(sum) < CIRCLE.degrees then return false end
    local p = v:get_field("PhotonSword"); return v:call("get_isLockOn") == true and p ~= nil and p:call("get_enable") == true
end

local function chooseAtPress(v, pad, after)               -- after: the button is still held and this poem has ended
    if not after and poemFor("circle") then local ok, yes = pcall(circled, v); if ok and yes then CIRCLE.turns = {}; return poemFor("circle") end end
    local okg, gauge = pcall(function() return v:call("get_devilTriggerGauge") end)
    if not after and okg and gauge and gauge < 1000.0 and poemFor("dt_empty") then return poemFor("dt_empty") end
    if after and after.slot ~= "dt_empty" then return poemFor("neutral") or 1 end
    local ok, lock = pcall(function() return v:call("get_isLockOn") end)
    if ok and lock then
        if pad:call("isFrontInput", state.directionDeg) and poemFor("forward") then return poemFor("forward") end
        if pad:call("isBackInput", state.directionDeg) and poemFor("back") then return poemFor("back") end
    end
    return poemFor("neutral") or 1
end

local function stanzasLeft()
    return reading and reading.next + (queued and 1 or 0) <= #reading.poem.stanzas
end

-- when the current line (and a waiting one) will have finished, or nil if V is silent
local function speechEnd()
    local now, t = clock(), busyUntil > clock() and busyUntil or nil
    if queued then t = math.max(queued.at, busyUntil, now) + queued.secs + 0.25 end
    return t
end

-- delay: seconds after the page key (0 for Page1, which needs no turn)
local function pageTurned(delay)
    if not reading or queued or not stanzasLeft() or lastNode == "DTRecovery.End" then return end   -- one line waiting at most; silent page when done
    local n = reading.next
    local st = reading.poem.stanzas[n]
    queued = { req = st[1], secs = st[2], poem = reading.poem, n = n, at = clock() + delay }
end

local voice = nil             -- the line asked for last: { req, secs, poem, n, from = first request number, at, id = its request, over }
local driverWorks, endSeen = false, false     -- the sound driver has found one of our lines before, and seen one end
local Driver, Manager = sdk.find_type_definition("via.wwise.WwiseDriver"), sdk.find_type_definition("via.wwise.WwiseManager")
local function requestNumber() local ok, n = pcall(function() return Driver:get_method("get_RequestId"):call(nil) end) return ok and type(n) == "number" and n or nil end
local function isPlaying(id) return Driver:get_method("getPlayingIdfromRequestId"):call(nil, id) ~= 0 end
local function findRequest()
    local now = requestNumber(); if not voice.from or not now then return nil end
    for id = voice.from, math.min(now, voice.from + 300) do
        if Manager:get_method("getTriggerIdByRequestId"):call(nil, id) == voice.req and id ~= voice.last and isPlaying(id) then return id end
    end
end
local function isRead() voice.over = true; state.bookmarks[voice.poem.key] = voice.n + 1; save() end     -- may pass the end: poemNext wraps it
local function sayAgain(cut)
    local w = voice; w.over, busyUntil = true, 0
    if reading and reading.poem == w.poem then
        reading.next = w.n; queued = { req = w.req, secs = w.secs, poem = w.poem, n = w.n, at = clock() + 0.3, cut = cut }
    end
end
local function checkVoice()
    if not voice or voice.over then return end
    local t = clock() - voice.at
    if not voice.id and t < 1.0 then
        local ok, id = pcall(findRequest); if ok and id then voice.id, driverWorks = id, true end
        if driverWorks and not voice.id and t > 0.6 then return sayAgain() end                       -- refused
    end
    if voice.id then
        local ok, on = pcall(isPlaying, voice.id)
        if ok and not on then
            if t > voice.secs - 0.7 then endSeen = true
            elseif voice.paused then busyUntil = clock(); return isRead()                            -- it may have run on in the pause menu
            elseif endSeen and not voice.cut then return sayAgain(true) end    -- cut off; asked for again once
        end
    end
    if t >= voice.secs then isRead() end
end

-- Angel and the poems with a direction are short: held on, the reading goes over to the next poem once their last line has been said
-- (or surely runs). Auguries closes the book at its end.
local function goOn(v, pad)
    if not held or not pad or not reading or queued or reading.next <= #reading.poem.stanzas or reading.poem.slot == "neutral" or reading.poem.slot == "circle" then return end
    if not voice or voice.poem ~= reading.poem or not (voice.over or voice.id and clock() - voice.at > 1.0) then return end
    local p = POEMS[chooseAtPress(v, pad, reading.poem)]; if p == reading.poem then return end
    reading.poem, reading.next = p, poemNext(p)
end

local function playQueued(v)
    if not queued or clock() < queued.at then return end
    if clock() < busyUntil then return end
    local wc = comp(v, "via.wwise.WwiseContainer"); if not wc then return end
    voice = { req = queued.req, secs = queued.secs, poem = queued.poem, n = queued.n, cut = queued.cut, last = voice and voice.id, from = requestNumber(), at = clock() }
    pcall(function() wc:call("trigger(System.UInt32)", queued.req) end)
    busyUntil = clock() + queued.secs + 0.25
    if reading and reading.poem == queued.poem then reading.next = queued.n + 1 end
    queued = nil
end

re.on_frame(function()
    local now = os.clock(); if paused then stood = stood + now - wall end; wall = now
    local ok, p = pcall(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end); paused = ok and p == true
    if paused then if voice then voice.paused = true end; return end
    local v = getV(); if not v then held = false; return end

    local pad = v:call("get_padInput")
    if pad then
        local bits = bindBits(pad, DTR)
        local h = bits ~= 0 and ((pad:get_field("<padButton>k__BackingField") or 0) & bits) ~= 0
        pcall(turnStick, pad)
        if h and not held and not reading and not plain.on and enabled("poems") then
            chosen = chooseAtPress(v, pad)
            pcall(function()     -- tap to read: fill the press timer (only with no book out, or it re-opens the book)
                local pc = v:call("get_dtRecoveryPress")
                pc:set_field("<timer>k__BackingField", pc:get_field("<maxTimer>k__BackingField"))
            end)
        end
        held = h
        if not held then finishedLatch = false end
        if finishedLatch then pcall(function() v:call("get_dtRecoveryPress"):set_field("<timer>k__BackingField", 0.0) end) end
    end

    checkVoice()
    goOn(v, pad)
    playQueued(v)
    if plain.due and clock() >= plain.due.at then
        local req = plain.due.req; plain.due = nil; pcall(function() comp(v, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", req) end)
    end

    local fsm = comp(v, "via.motion.MotionFsm2"); if not fsm then return end
    local ok, node = pcall(function() return fsm:call("getCurrentNodeName", 2) end)
    node = ok and tostring(node) or ""
    if node ~= lastNode then
        if savedModes and node ~= "DTRecovery.Loop" then
            for _, e in ipairs(savedModes) do pcall(function() e[1]:call("set_SequenceUpdateMode", e[2]) end) end
            savedModes = nil
        end
        if paced and node ~= "DTRecovery.Loop" then
            paced = false
            pcall(function()
                comp(v, "via.motion.Motion"):call("getLayer", 2):call("set_Speed", 1.0)
                if reading and reading.book then reading.book:call("get_cachedBookMotion"):call("getLayer", 0):call("set_Speed", 1.0) end
            end)
        end
        lastNode = node
        if node == "DTRecovery.Start" and (reading or enabled("poems")) then     -- the press has been used: clear it so it can't re-open the book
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
            end
            local f, now = layer:call("get_Frame"), clock()
            local T = speechEnd(); if T then T = T - TURN_LEAD end
            local function speed(x)
                local cur = layer:call("get_Speed") or 1
                if math.abs(cur - x) > 0.01 then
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
                pageTurned(TURN_DELAY)
            end
            if f < PAGE2 then
                paceTo(PAGE2)                                   -- Page2 turn, or End when released
            elseif held and stanzasLeft() then
                speed(1.0)
                -- early rewind only once this page's line is playing (not queued, past the turn delay)
                local started = not queued and f >= PAGE2 + TURN_DELAY * 60 + 10
                local due = started and (not T or now >= T - (PAGE2 - REWIND_TO) / 60)
                if f >= REWIND_AT or due then
                    local to = REWIND_TO
                    if T and not due then to = math.max(REWIND_MIN, math.floor(PAGE2 - (T - now) * 60)) end
                    pcall(function() layer:call("set_Frame", to); blayer:call("set_Frame", to) end)
                    rewound = true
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
            if held and not stanzasLeft() then finishedLatch = true end
            queued = nil                                        -- the book closes: a line that waited for its page is for next time
        end
    end
end)

local td = sdk.find_type_definition("app.fsm2.player.pl0200.VBookAction")
local lastPhase = {}
local function phaseOf(me) local ok, ph = pcall(function() return me:call("get_phase") end) return ok and ph or nil end
sdk.hook(td:get_method("start"), function(args)
    local me = sdk.to_managed_object(args[2]); if not me then return end
    lastPhase[me:get_address()] = phaseOf(me)       -- the value left over from the previous reading
    if voice and not voice.over then                  -- V left the book in the middle of a line
        if busyUntil - clock() > 1.0 then             -- it makes way, and is read again when its turn comes
            local v = getV(); local wc = v and comp(v, "via.wwise.WwiseContainer")
            pcall(function() wc:call("stopTriggered(System.UInt32, System.Single)", voice.req, 0.2) end)
            voice.over, busyUntil = true, clock() + 0.2
        else isRead() end
    end
    if not reading and (plain.on or not enabled("poems")) then plain.on = true; return end
    if not reading then local p = POEMS[chosen] or POEMS[1]; reading = { poem = p, node = "", next = poemNext(p) } end
    reading.book = me; rewound = false
end, function(r) return r end)
sdk.hook(td:get_method("update"), function(args)
    local me = sdk.to_managed_object(args[2]); if not me then return end
    local a = me:get_address(); local ph = phaseOf(me)
    if ph ~= lastPhase[a] then
        lastPhase[a] = ph
        if plain.on and (ph == 1 or ph == 2) then
            plain.n = plain.n % 2 + 1; local slot = plain.n == 1 and "dt_empty" or "neutral"      -- the Angel first, then the World in a Grain of Sand, as logged; both are the first stanza of a poem
            plain.due = { req = POEMS[poemFor(slot)].stanzas[1][1], at = clock() + (ph == 2 and TURN_DELAY or 0.0) }
        elseif ph == 1 then pageTurned(0) elseif ph == 2 then pageTurned(TURN_DELAY) end
    end
end, function(r) return r end)
sdk.hook(td:get_method("end"), function(args)
    local me = sdk.to_managed_object(args[2]); if me then lastPhase[me:get_address()] = nil end
    plain.on, plain.due = nil, nil; reading, queued = nil, nil                         -- also when V is taken out of the loop: an old reading would stay silent next time
    rewound = false
end, function(r) return r end)

-- DT for reading: the game's own recovery, with its check answered for it where it says no. It says yes in battle with an enemy within 20 m; farther away V is often
-- still in battle (checkBattle: any enemy in its area, a boss from anywhere), so the battle itself is not asked here.
local DOWNTIME_MAX = 3000.0   -- three bars
sdk.hook(sdk.find_type_definition("app.fsm2.player.PlayerDevilTriggerRecoveryAction"):get_method("checkAddCondition"), function()
    thread.get_hook_storage().ours = state.downtime and reading ~= nil
end, function(r)
    if not thread.get_hook_storage().ours or (sdk.to_int64(r) & 0xFF) ~= 0 then return r end
    local ok, give = pcall(function() local v = getV(); return v and v:call("get_devilTriggerGauge") < DOWNTIME_MAX end)
    return ok and give and sdk.to_ptr(1) or r
end)

local shared = { mirage = false, tinted = {}, on = enabled }           -- between the modules: is Mirage Edge out; colours for the effects of objects
-- V rides Nightmare or the Behemoth: none of our inputs then (K). The canes hid a held B from the game and gave it a tap when it was let go: no Domination, no Critical Position, and Combo B's mashing came late.
function shared.aboard(v)
    if shared.riding then return true end
    local ok, on = pcall(function() v = v or getV(); return v ~= nil and v:call("get_isRide") == true end); return ok and on
end
-- B is the game's: aboard, and already with his button held while he is out, for that is how V mounts him. on: the pad's buttons right now
function shared.his(on)
    if shared.aboard() then return true end; if (shared.night or 0) == 0 or on & shared.night == 0 then return false end
    local ok, out = pcall(function() local n = getV():call("get_nightmare"); return n ~= nil and n:call("get_cachedServantController"):get_field("<status>k__BackingField") == 1 end); return ok and out == true
end
sdk.hook(PI:get_method("checkButton"), function(args)      -- which bit of the pad his button is
    if (sdk.to_int64(args[4]) & 0xFFFFFFFF) == 0x10000 and sdk.to_int64(args[3]) & 0xFFFFFFFF ~= 0 then shared.night = sdk.to_int64(args[3]) & 0xFFFFFFFF end
end, function(r) return r end)
--@@MENU@@
local canesMenu = --@@CANES@@
local comboMenu = --@@COMBO@@
local mirageMenu = --@@MIRAGE@@
local controlsMenu = --@@CONTROLS@@
--@@ANGELO@@
local rideMenu = --@@RIDE@@
--@@RIDECAM@@
--@@RIDEVOICE@@
local spawnMenu = --@@SPAWN@@
local knightfallMenu = --@@KNIGHTFALL@@
--@@RIDEHINTS@@
local nightmareMenu = --@@NIGHTMARE@@
--@@DRIVE@@
--@@TRIP@@
--@@GAMBIT@@
--@@RECALL@@
--@@QUICK@@
--@@ARRIVE@@
--@@SKEWER@@
--@@AIRBOOK@@
--@@LEAP@@
--@@AIR@@
--@@MENUBLADE@@

-- The menu (K, 2026-12-31): a tick box for each feature, its own options under it only while it is on
local function option(label, tip, at, k)
    local c, x = imgui.checkbox(label, at[k]); if c then at[k] = x; save() end
    if tip and imgui.is_item_hovered() then imgui.set_tooltip(tip) end
end
local FEATURES = {
    { "poems", "Expanded Poems", "Tap to read. More of Blake's poems, chosen with lock-on and the stick, with a bookmark for each.\nV reads on while the button is held, and in mid-air.\nOff: the game's two passages.", function()
        option("DT Rhyme Downtime", "Reading away from enemies fills up to three DT bars.", state, "downtime")
        for _, p in ipairs(POEMS) do if p.slot ~= "circle" or state.bookmarks[p.key] then      -- a secret until he has read it
            imgui.text(string.format("%s: stanza %d of %d", p.title, poemNext(p), #p.stanzas))
        end end
        if imgui.button("Reset bookmarks") then state.bookmarks = {}; save() end
    end },
    { "combo", "Cane Combo", "V's cane attack hits like Vergil's scabbard, with three bars of DT or powered up by his taunt.", comboMenu },
    { "canes", "Summoned Canes", "Hold the cane attack: canes in Vergil's sword formations. For sale in Customize.", canesMenu },
    { "blade", "Vorpal Blade", "Change Weapon draws it with three bars of DT. Its moves are in Customize.", function() if not enabled("canes") then canesMenu() end; mirageMenu() end },
    { "familiars", "Familiar Improvements", "Recall Familiar, moves straight out of the tattoos, longer glide, standing on Skewer,\nquicker release after some moves, and a wall kick keeps the double jump.", nil },
    { "nightmare", "Nightmare Improvements", "Better handling, longer leap that hits, Rook Lift, Nightmare Combo C.", nightmareMenu },
    { "capture", "Demon Capture", "Hold the book's button and press the cane attack at a weakened Behemoth, Empusa Queen or Proto Angelo to ride it.", rideMenu },
}
re.on_draw_ui(function()
    if not imgui.tree_node("Unlimited Blake Works") then return end
    imgui.set_next_item_open(true, 4)                    -- the first time
    if imgui.tree_node("Features") then
        for _, f in ipairs(FEATURES) do
            local own = HOME_OF[f[1]]; option(f[2], f[3], own and state[own] or state.features, own and "enabled" or f[1])
            if f[4] and enabled(f[1]) then imgui.indent(24); f[4](); imgui.unindent(24) end
        end
        imgui.tree_pop()
    end
    if imgui.tree_node("Before uninstalling") then controlsMenu(); imgui.tree_pop() end
    if imgui.tree_node("For testing") then shared.kills(); spawnMenu(); knightfallMenu(); imgui.tree_pop() end      -- goes with the release
    imgui.tree_pop()
end)
