-- Drive: lock-on, back, forward + B with Mirage Edge: two slashes, and each throws a wave that flies 12.5 m at most and ends at a wall.
-- The waves are Vergil's own shell (shl08_003_drive) in a copy for V (build_mirage_edge.py): its state machine moves it, plays its sounds and ends it. What Vergil's weapon does around it is here: where it starts, its roll, that it
-- is aimed up or down at who is locked on, its effect, its hits. The swing itself is 38 of src/mirage_edge.lua.
-- The input is the game's own command (CommandManger, LeverBackFrontWS in PlayerVergilPL.initCommand), which is asked before the one for Stinger: the stick has to be pushed back anew (from the middle), forward within 10 frames, the
-- button within 10 more. So who holds back for High Time and then goes forward gets Stinger.
-- Over Drive, after it (3): B pressed anew in 45 to 75 of Drive, acted on from 55 (Vergil's AttackReserve02 and AttackStart02): his start, then his loop as long as B is held, then the release, whose wave leaves at 27.
-- The charge counts from the loop on, as his OverDriveCharge: level 1 at once, 2 after 120 frames, 3 after 240, each with its glow on the blade (container 1, element 1 to 3). The wave is told the level (DriveShell.setChargeLevel,
-- as his weapon does through setup): slower, longer and with more hits the higher it is (120, 145, 210 frames, as Vergil outside Sin Devil Trigger, which makes them 150, 180, 270; 10.8, 8.7, 6.3 m; 10 every 12 frames, 5 every 8, 5 every 5), and its explosion 50, 75, 100. A bar when it leaves; without one at the press
-- the bars flash and Drive goes on (K).
local CANE_BUTTON, COST = 0x1000, 1000.0                 -- app.PadInput.Special0; a bar of DT, when the first wave leaves the blade
local ANGLE, WINDOW, TRIGGER = 70.0, 10.0, 1             -- degrees, frames: Vergil's; LeverStatus.Trigger
local ROLL, PITCH = { -20.0, 20.0 }, 15.0                -- Vergil's 20 and -20, mirrored; how far it is aimed up or down
local OVER = { drive = 38, press = 45, from = 55, till = 75, start = 45, loop = 46, release = 47, ends = { [45] = 80.0, [46] = 79.0 }, levels = { 120.0, 240.0 }, roll = -90.0 }      -- Vergil's 90, mirrored
local HAND = "L_WeaponHand"                             -- where the waves leave: his weapon hand (the track's PassJointName), V's left
local CHARGING, CHARGED = 1535384810, 407841494     -- Vergil's sounds of the charge: when it begins and when it ends, let go or not (OverDriveCharge.start and .end)
local STAGE = 4001776391                                -- his has no sound at 2 and 3, only the glow changes (all of OverDriveCharge, the states and the motions looked through). K missed one there: Round Trip's, as it is loaded, the same blade's "ready" (K: "sounds great, keep it")
local FLIES = 0                                          -- its effect, in its container 1
local CREATE = "createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"

local time = 0.0
local function L(fmt, ...) log.info(string.format("[UBW drive] t=%.2f " .. fmt, time, ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local edge, drive = shared.edge, {}; shared.drive = drive
local waves, paid = {}, false                            -- those in the air: by address of the shell { shell, go, hc }

-- 1) the command
local bit, held = nil, false                             -- which bit of the pad the cane's button is; asked of the pad itself, as src/round_trip.lua answers the game differently
sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args) if (sdk.to_int64(args[4]) & 0xFFFFFFFF) == CANE_BUTTON then bit = sdk.to_int64(args[3]) & 0xFFFFFFFF end end, function(r) return r end)
local step, left, asked = 0, 0.0, false
local function input(v, frames)
    local pad = v:call("get_padInput"); if not pad then return end
    if not v:call("get_isLockOn") then step = 0
    elseif step > 0 then left = left - frames; if left <= 0 then step = 0 end end
    if step == 0 and v:call("get_isLockOn") and pad:get_field("<leverStatusL>k__BackingField") == TRIGGER and pad:call("isBackInput", ANGLE) then step, left = 1, WINDOW
    elseif step == 1 and pad:call("isFrontInput", ANGLE) then step, left = 2, WINDOW end
    local now = bit ~= nil and pad:get_field("<padButton>k__BackingField") & bit ~= 0
    if now and not held then asked = step == 2; step = 0 end
    held = now
end
function drive.asked() return asked end                  -- was the last press this command?
function drive.take() asked = false end

-- 2) the waves
local prefabs = {}
local function load(look, what)
    local path = string.format("Prefab/Character/Player/Shell/ubw_trip%d_%s.pfb", look[1], what or "drive"); local f = prefabs[path]
    if not f then f = sdk.create_instance("via.Prefab"):add_ref(); f:call(".ctor"); f:call("set_Path", path); f:call("set_Standby", true); prefabs[path] = f end
    return f:call("get_Ready") and f or nil
end
local function times(a, b)                               -- quaternions { w, x, y, z }
    return { a[1] * b[1] - a[2] * b[2] - a[3] * b[3] - a[4] * b[4], a[1] * b[2] + a[2] * b[1] + a[3] * b[4] - a[4] * b[3], a[1] * b[3] - a[2] * b[4] + a[3] * b[1] + a[4] * b[2], a[1] * b[4] + a[2] * b[3] - a[3] * b[2] + a[4] * b[1] }
end
local function shown(w, id, rgb)                         -- one of its own effects; true once it has begun
    local oem = w.go:call("getComponent(System.Type)", sdk.typeof("via.effect.script.ObjectEffectManager")); local key = w.go:get_address(); local was = shared.tinted[key]; shared.tinted[key] = rgb
    local ok, c = pcall(oem.call, oem, "requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 1, id, -1); shared.tinted[key] = was; if not ok then error(c) end
    return c ~= nil
end
local function dress(w)
    if w.dressed then return end
    local e = edge.blade(); local rgb = e and e.hue and e.glow.EmissiveColor_High
    w.dressed = shown(w, w.fx or FLIES, rgb)             -- in one piece: its lights and its impact have V's colour in the file
end
local od, pressed, glow = nil, false, nil               -- Over Drive: { time, level } from the press on; B held at the last look; the blade's glow of its level
local function glowing(level)
    if glow then try(glow.call, glow, "finishAll"); glow = nil end
    if level then glow = edge.effect(level) end
end
function drive.over(v, id, f)                            -- in mirage_edge.lua's start(): the motion to go on with, and its blend
    local on = shared.trip.held(); local fresh = on and not pressed; pressed = on      -- not the game's isButtonOn: once the press is Over Drive's, the game is told nothing of it
    if id == OVER.drive then
        if fresh and f >= OVER.press and f < OVER.till then od = { want = true } end
        if not (od and od.want and f >= OVER.from) then return end
        od = nil; if not shared.skill("overdrive") then return end
        local dt = v:call("get_devilTriggerGauge"); if dt < COST then shared.refuse(dt, 1); return end
        od = { time = 0.0, level = 0 }; shared.trip.drop(); return OVER.start, 4.0      -- this press is Over Drive's: Round Trip neither loads from it nor gives it to the game when it is let go (K saw a swing after the wave)
    end
    if not od then return end
    if id == OVER.start and f >= OVER.ends[id] then return OVER.loop, 0.0 end
    if id == OVER.loop then
        if not on then guarded("glow", glowing, nil); return OVER.release, 2.0 end
        if f >= OVER.ends[id] then return OVER.loop, 0.0 end      -- held on: the loop again
    end
end
function drive.keep(new, blend, frame)                 -- the press that starts Over Drive falls in Drive's attack window (45-75): the game keeps it and starts V's attack at the release's next window (62). Not without a new press
    local p = edge.playing()
    if od and p and p.id == OVER.release and not od.again then return OVER.release, 0.0, p.at end
    return new, blend, frame
end
function drive.wave(v, n, swing)                         -- the frame in which a slash throws it
    guarded("wave", function()
        local e = edge.blade(); if not e then return end
        local big = swing == OVER.release
        local prefab = load(e.look, big and "overdrive"); if not prefab then error("its prefab is not loaded") end      -- before the bar is paid
        if big then
            paid = v:call("get_devilTriggerGauge") >= COST; if paid then v:call("addDevilTriggerGauge", -COST, 1, false) else shared.refuse(v:call("get_devilTriggerGauge"), 1) end
        elseif n == 1 then
            paid = v:call("get_devilTriggerGauge") >= COST; if paid then v:call("addDevilTriggerGauge", -COST, 1, false) end
        end
        if not paid then return end
        local tr = v:call("get_GameObject"):call("get_Transform"); local p, z = tr:call("getJointByName", HAND):call("get_Position"), tr:call("get_AxisZ"); local yaw, pitch = math.atan(z.x, z.z), 0.0
        local _, at = shared.lockTarget(v); if at then local j = v:call("get_LShoulder") or tr:call("getJointByName", "L_Shoulder"); local c = j:call("get_Position"); local x, y = at.x - c.x, at.z - c.z; pitch = math.atan(at.y - c.y, math.max(0.1, math.sqrt(x * x + y * y))) end      -- as his: the angle from the player's LShoulder joint to the lock-on point (Player.get_targetAngleV), within VerticalAngle (WeaponForceEdge.createShell); Over Drive's is never aimed
        if big then pitch = 0.0 end                      -- Over Drive's goes level, whoever is locked on (K)
        pitch = math.max(-math.rad(PITCH), math.min(math.rad(PITCH), pitch)); local roll = math.rad(big and OVER.roll or ROLL[n])
        local q = times(times({ math.cos(yaw / 2), 0, math.sin(yaw / 2), 0 }, { math.cos(pitch / 2), -math.sin(pitch / 2), 0, 0 }), { math.cos(roll / 2), 0, 0, math.sin(roll / 2) })      -- about x, up is negative
        shared.making = e.hue and e.glow.EmissiveColor_High
        local ok, s = pcall(function() return sdk.get_managed_singleton("app.ShellManager"):call(CREATE, prefab, p, Quaternion.new(q[1], q[2], q[3], q[4]), v, n - 1, 0, nil) end); shared.making = nil
        if not ok or not s then error("no shell: " .. tostring(s)) end
        local w = { shell = s:add_ref(), go = s:call("get_GameObject"):add_ref() }; waves[s:get_address()] = w
        if big then local level = od and math.max(1, od.level) or 1; s:call("setChargeLevel", false, level); w.fx = 3 * level end      -- its effect: concentration 0 at that level (epvs_shl08_001_drive_prg: 3, 6, 9)
        try(dress, w)                                    -- at once if it can: it lives for 10 frames
    end)
end
-- the explosion at the end of Over Drive's wave: the wave makes it (DriveShell.createShell), with the wave's level. It is taken in with the waves for its hits
local bang = false
sdk.hook(sdk.find_type_definition("app.player.pl0800.wp08_003.shell.DriveShell"):get_method("createShell"), function(args) bang = next(waves) ~= nil and waves[sdk.to_managed_object(args[2]):get_address()] ~= nil end, function(r) bang = false; return r end)
sdk.hook(sdk.find_type_definition("app.ShellManager"):get_method(CREATE), function() end, function(r)
    if not bang then return r end
    guarded("explosion", function() local s = sdk.to_managed_object(r); if s then waves[s:get_address()] = { shell = s:add_ref(), dressed = true } end end); return r
end)
-- its hits: the state machine asks for them by Vergil's concentration, and for nobody else at all. So the same list for the lowest one is asked for here, at the same moment
sdk.hook(sdk.find_type_definition("app.fsm2.shell.SetRequestColliderConcentRateSwitch"):get_method("update"), function(args) thread.get_hook_storage().wave = next(waves) and args[2] or nil end, function(r)
    local act = thread.get_hook_storage().wave; if not act then return r end
    guarded("its hits", function()
        local a = sdk.to_managed_object(act); local s = a:call("get_cachedShell"); if not s or not waves[s:get_address()] then return end
        local ids = a:get_field("colIndexListLevel0"); for i = 0, ids:call("get_Count") - 1 do s:call("registRequestCollider(System.UInt32)", ids:call("get_Item", i)) end
    end); return r
end)
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)      -- it weakens and never kills, and leaves the weakened alone
    if not next(waves) then return end
    guarded("hit", function()
        local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController"); if not from then return end
        for _, w in pairs(waves) do
            if not w.hc then local h = w.shell:call("get_cachedHitController"); w.hc = h and h:get_address() end
            if w.hc == from:get_address() and sdk.to_managed_object(args[2]):call("isStateDying") then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end
        end
    end)
end, function(r) return r end)

re.on_application_entry("UpdateBehavior", function()
    local v = try(getV); if not v then waves, step, asked, od = {}, 0, false, nil; return end
    if try(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end) == true or try(function() return v:call("get_GameObject"):call("get_UpdateSelf") end) == false then step = 0; return end
    local dt = math.min(try(function() return v:call("get_deltaSec") end) or 0.0, 0.05); time = time + dt
    for key, w in pairs(waves) do
        if not try(function() return w.shell:call("get_Valid") end) or try(function() return w.shell:call("get_isDelete") end) ~= false then waves[key] = nil else guarded("dress", dress, w) end
    end
    if od then                                           -- Over Drive: its charge, or it was left (a jump, a hit)
        local p = edge.playing(); local id = p and p.id
        if od.sound and id ~= OVER.loop then od.sound = false; guarded("sound", edge.sound, CHARGED) end
        if id ~= OVER.drive and id ~= OVER.start and id ~= OVER.loop and id ~= OVER.release then od = nil; guarded("glow", glowing, nil)
        elseif id == OVER.release then local h = shared.trip.held(); if h and od.h == false then od.again = true end; od.h = h      -- a new press after the release may lead on, as his
        elseif id == OVER.loop then
            if not od.sound and od.level == 0 then od.sound = true; guarded("sound", edge.sound, CHARGING) end
            od.time = od.time + dt * 60.0; local level = 1; for _, t in ipairs(OVER.levels) do if od.time >= t then level = level + 1 end end
            if level ~= od.level then od.level = level; guarded("glow", glowing, level); if level > 1 then guarded("sound", edge.sound, STAGE) end end
        end
    end
    if not shared.mirage or shared.aboard(v) or not shared.skill("drive") then step, asked = 0, false; return end
    local e = edge.blade(); if e then guarded("load", load, e.look); if shared.skill("overdrive") then guarded("load", load, e.look, "overdrive") end end      -- at hand before it is needed: the first one had none (K's log)
    guarded("input", input, v, dt * 60.0)
end)
