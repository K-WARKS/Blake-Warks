-- Drive: lock-on, back, forward + B with Mirage Edge: two slashes, and each throws a wave that flies 12.5 m at most and ends at a wall.
-- The waves are Vergil's own shell (shl08_003_drive) in a copy for V (build_mirage_edge.py): its state machine moves it, plays its sounds and ends it. What Vergil's weapon does around it is here: where it starts, its roll, that it
-- is aimed up or down at who is locked on, its effect, its hits. The swing itself is 38 of src/mirage_edge.lua.
-- The input is the game's own command (CommandManger, LeverBackFrontWS in PlayerVergilPL.initCommand), which is asked before the one for Stinger: the stick has to be pushed back anew (from the middle), forward within 10 frames, the
-- button within 10 more. So who holds back for High Time and then goes forward gets Stinger.
local CANE_BUTTON, COST = 0x1000, 1000.0                 -- app.PadInput.Special0; a bar of DT, when the first wave leaves the blade
local ANGLE, WINDOW, TRIGGER = 70.0, 10.0, 1             -- degrees, frames: Vergil's; LeverStatus.Trigger
local ROLL, PITCH = { -20.0, 20.0 }, 15.0                -- Vergil's 20 and -20, mirrored; how far it is aimed up or down
local FLIES, REST = 0, 2                                 -- its effects, in its container 1; REST: what isn't blue for Vergil (build_mirage_edge.py)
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
local version, VERSIONS = 1, { "1: as before, in two pieces", "2: one piece, tinted", "3: one piece, violet in the file", "4: Vergil's own, blue" }      -- TEST (v0.14.1): which wave is whole? build_mirage_edge.py
function drive.menu() local c, x = imgui.combo("Drive's wave", version, VERSIONS); if c then version = x end end
local function load(look)
    local path = string.format("Prefab/Character/Player/Shell/ubw_trip%d_drive.pfb", version > 1 and version + 4 or look[1]); local f = prefabs[path]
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
    if w.version > 1 then w.dressed = shown(w, FLIES, w.version == 2 and rgb or nil); return end
    if shown(w, FLIES, rgb) then w.dressed = true; if not e or e.look[1] ~= 0 then shown(w, REST) end end      -- Vergil's own blue isn't taken apart
end
function drive.wave(v, n)                                -- the frame in which a slash throws it
    guarded("wave", function()
        local e = edge.blade(); if not e then return end
        if n == 1 then
            paid = v:call("get_devilTriggerGauge") >= COST; if paid then v:call("addDevilTriggerGauge", -COST, 1, false) end
        end
        if not paid then return end
        local prefab = load(e.look); if not prefab then error("its prefab is not loaded") end
        local tr = v:call("get_GameObject"):call("get_Transform"); local p, z = tr:call("getJointByName", "Chest"):call("get_Position"), tr:call("get_AxisZ"); local yaw, pitch = math.atan(z.x, z.z), 0.0
        local _, at = shared.lockTarget(v); if at then local x, y = at.x - p.x, at.z - p.z; pitch = math.atan(at.y - p.y, math.max(0.1, math.sqrt(x * x + y * y))) end
        pitch = math.max(-math.rad(PITCH), math.min(math.rad(PITCH), pitch)); local roll = math.rad(ROLL[n])
        local q = times(times({ math.cos(yaw / 2), 0, math.sin(yaw / 2), 0 }, { math.cos(pitch / 2), -math.sin(pitch / 2), 0, 0 }), { math.cos(roll / 2), 0, 0, math.sin(roll / 2) })      -- about x, up is negative
        shared.making = version < 3 and e.hue and e.glow.EmissiveColor_High
        local ok, s = pcall(function() return sdk.get_managed_singleton("app.ShellManager"):call(CREATE, prefab, p, Quaternion.new(q[1], q[2], q[3], q[4]), v, n - 1, 0, nil) end); shared.making = nil
        if not ok or not s then error("no shell: " .. tostring(s)) end
        local w = { shell = s:add_ref(), go = s:call("get_GameObject"):add_ref(), version = version }; waves[s:get_address()] = w
        try(dress, w)                                    -- at once if it can: it lives for 10 frames
    end)
end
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
    local v = try(getV); if not v then waves, step, asked = {}, 0, false; return end
    if try(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end) == true or try(function() return v:call("get_GameObject"):call("get_UpdateSelf") end) == false then step = 0; return end
    local dt = math.min(try(function() return v:call("get_deltaSec") end) or 0.0, 0.05); time = time + dt
    for key, w in pairs(waves) do
        if not try(function() return w.shell:call("get_Valid") end) or try(function() return w.shell:call("get_isDelete") end) ~= false then waves[key] = nil else guarded("dress", dress, w) end
    end
    if not shared.mirage or not shared.skill("drive") then step, asked = 0, false; return end
    local e = edge.blade(); if e then guarded("load", load, e.look) end
    guarded("input", input, v, dt * 60.0)
end)
