-- Round Trip: hold B with Mirage Edge out, let go once it glows, and V throws it: it goes ahead, turns on the spot and pulls in whoever is near, and comes back by itself or when B calls it.
-- The thrown blade is Vergil's own shell (shl08_002_roundtrip) with its state machine, in a copy for V (build_mirage_edge.py); what Vergil's weapon class does around it is here. The throw and the call are swings of
-- src/mirage_edge.lua (1 to 4), which asks this file which one is due; shared.edge has what is needed of the blade.
-- As for the summoned canes, only the one call in which the game asks for V's cane button is answered differently: from neutral, B strikes when it is let go. Everywhere else (in a combo, lock-on with a direction, a
-- weakened enemy near, or while the blade is away) it strikes on the press, and as long as Round Trip is not bought, always (K).
-- Held on after such a press it loads, too, as Vergil's does (RoundTripChargeStart in his motions): from a frame of each swing on (FROM), and on through whatever follows; but not in Stinger's dash, Million Stab or a throw.
-- Let go while it glows, the throw takes the place of the swing from the frame on in which Vergil's may (AttackReserve02: the one from which a press for the next swing counts). He loses it when he lets go before that; V has half a second (LOADED).
local CANE_BUTTON, TAP, CHARGE = 0x1000, 3, 45.0         -- frames: how long the late press lasts; until it glows (Vergil's)
local COST, LOADED, SPEED = 1000.0, 0.5, 60.0            -- a bar of DT, when it leaves the hand; seconds a press that was let go waits for the game to take it; frames in a second
local THROW, AIRTHROW, CALL, AIRCALL = 1, 2, 3, 4
local AGAIN = { [CALL] = 35, [AIRCALL] = 40 }            -- out of the call he can hold it for the next one from here on (Vergil's)
local FROM = { [CALL] = 35, [AIRCALL] = 40, [10] = 20, [11] = 20, [12] = 20, [13] = 15, [14] = 12, [15] = 15, [16] = 16, [17] = 11, [44] = 34, [19] = 50, [38] = 35, [47] = 50, [30] = 15, [32] = 5, [33] = 10, [34] = 0, [35] = 0, [36] = 0, [39] = 10, [51] = 10,
               [60] = 20, [61] = 16, [62] = 17, [63] = 27 }      -- Vergil's where the swing is his; V's and Nero's: once the first hit is over
local THROWS = { [CALL] = 20, [AIRCALL] = 20, [10] = 29, [11] = 43, [12] = 63, [13] = 15, [14] = 12, [15] = 18, [16] = 18, [17] = 13, [44] = 44, [19] = 38, [38] = 45, [47] = 52, [33] = 33, [39] = 30, [51] = 25, [60] = 20, [61] = 16, [62] = 17, [63] = 27 }
local PRESS = { [32] = 9, [34] = 0, [35] = 0, [36] = 0 } -- here V isn't in an attack of his for the game: it is told of a press, as from neutral
local IDLE = 0.25                                        -- seconds without a swing after which B, held on, loads: not in the moment between a press and its swing
local TAKEN = 20.0                                       -- frames: a press waits for its swing for 15 at most
local CHEST = "Chest"
-- Vergil's sounds: ready (two), let go; the blade turning
local SND = { ready = { 4001776391, 1444191021 }, released = 1152089220, turning = 4082107210, gone = 160354771 }
local GLOWS, APPEARS = 4, 11                             -- effects of the blade, in its container 1
local TURNING, ENDING, REST = 0, 3, 2                    -- of the thrown one, in its container 0. REST: what isn't blue for Vergil, the same file's group 2 (build_mirage_edge.py)
local IS_AIR = 0xEA3E3F76                                -- a variable of its state machine: in the air it stops after 2 m, not 9
local CREATE = "createShell(via.Prefab, via.vec3, via.Quaternion, app.GameModel, System.Int32, System.Int32, app.ShellManager.DelayParameter)"
local LONGEST = 12.0                                     -- seconds: it can be away for some 8; after this something has gone wrong

local time, playing = 0.0, false
local function L(fmt, ...) log.info(string.format("[UBW trip] t=%.2f " .. fmt, time, ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local function component(c, t) return c:call("getComponent(System.Type)", sdk.typeof(t)) end
local edge = shared.edge
local out = nil                                          -- the thrown one: { shell, go, node, born, hc }
local b = { pad = nil, held = false, t = 0.0, tap = 0, down = false, mode = "raw", loaded = -10.0 }      -- mode: "raw" as it is, "wait" until it is let go, "off" nothing more from this press

-- 1) its prefab, in the blade's colour
local prefabs = {}
local function load(look)
    local path = string.format("Prefab/Character/Player/Shell/ubw_trip%d_roundtrip.pfb", look[1]); local f = prefabs[path]
    if not f then f = sdk.create_instance("via.Prefab"):add_ref(); f:call(".ctor"); f:call("set_Path", path); f:call("set_Standby", true); prefabs[path] = f end
    return f:call("get_Ready") and f or nil
end

-- 2) the thrown blade
local function tell(id, rgb)                             -- one of its own effects
    local key = out.go:get_address(); local was = shared.tinted[key]; shared.tinted[key] = rgb
    local ok, c = pcall(component(out.go, "via.effect.script.ObjectEffectManager").call, component(out.go, "via.effect.script.ObjectEffectManager"), "requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 0, id, -1)
    shared.tinted[key] = was; if not ok then error(c) end
end
local function shellSound(id) component(out.go, "via.wwise.WwiseContainer"):call("trigger(System.UInt32)", id) end
local function hue() local e = edge.blade(); return e and e.hue and e.glow.EmissiveColor_High end
local function throw(v)                                  -- the frame in which it leaves the hand
    local e = edge.blade(); if not e or out then return end
    local prefab = load(e.look); if not prefab then error("the prefab is not loaded") end
    local p, z = v:call("get_GameObject"):call("get_Transform"):call("getJointByName", CHEST):call("get_Position"), v:call("get_GameObject"):call("get_Transform"):call("get_AxisZ")      -- as Vergil's: from the chest, the way he faces
    local half = math.atan(z.x, z.z) / 2; shared.making = hue()
    local ok, s = pcall(function() return sdk.get_managed_singleton("app.ShellManager"):call(CREATE, prefab, p, Quaternion.new(math.cos(half), 0, math.sin(half), 0), v, 0, 0, nil) end); shared.making = nil
    if not ok or not s then error("no shell: " .. tostring(s)) end
    out = { shell = s:add_ref(), go = s:call("get_GameObject"):add_ref(), born = time, node = "" }; out.mesh = component(out.go, "via.render.Mesh")
    s:call("set_initVector", Vector3f.new(z.x, 0.0, z.z))
    local hub = s:call("get_cachedFSM2"):call("findUserVariable(System.UInt32)", 0)
    if v:call("isGround") ~= true then sdk.find_type_definition("app.VariableHubAccessor"):get_method("setBool(via.userdata.UserVariablesHub, System.UInt32, System.Boolean)"):call(nil, hub, IS_AIR, true) end
    v:call("addDevilTriggerGauge", -math.min(COST, v:call("get_devilTriggerGauge")), 1, false)
    edge.hide(true); out.mesh:call("set_DrawDefault", false)      -- its colour comes a frame later, as the blade's
    shared.tinted[out.go:get_address()] = hue()
end
local function dress()                                   -- once its components are awake
    out.dressed = true; shared.tinted[out.go:get_address()] = nil
    guarded("material", edge.material, edge.blade().glow, out.mesh); out.mesh:call("set_DrawDefault", true)
    guarded("turning", tell, TURNING, hue()); if edge.blade().look[1] ~= 0 then guarded("turning, rest", tell, REST) end; guarded("its sound", shellSound, SND.turning)
end
local function here()                                    -- it is back, or gone
    local e = edge.blade(); out = nil; if not e then return end
    if e.leave or getV():call("get_devilTriggerGauge") < COST then edge.sound(SND.gone, true); edge.remove(); return end      -- he has changed to the cane meanwhile, or there is no bar left: it doesn't come back (K)
    edge.hide(false); guarded("appears", edge.effect, APPEARS); guarded("caught", edge.caught, getV())
end
local function away()                                    -- each frame while it is out
    if not try(function() return out.shell:call("get_Valid") end) or try(function() return out.shell:call("get_isDelete") end) ~= false then here(); return end
    if time - out.born > LONGEST then L("it did not come back (%s)", out.node); try(out.shell.call, out.shell, "setAction", "Delete", 0, false); here(); return end
    if not out.dressed then if time > out.born then dress() end; return end
    if not out.hc then local h = out.shell:call("get_cachedHitController"); out.hc = h and h:get_address() end
    local node = tostring(out.shell:call("get_cachedFSM2"):call("getCurrentNodeName", 0)); if node == out.node then return end
    out.node = node
    if node:find("new state") then out.mesh:call("set_DrawDefault", false); guarded("ending", tell, ENDING, hue()) end      -- he has it: what RoundTripDeleteEffect would show for Vergil
end
local function recall(v)
    if not out or out.called then return end
    out.called = true; out.shell:call("setAction", "Return", 0, false)
end
-- its hits: the state machine asks for them by Vergil's concentration, and for nobody else at all. So the same list for the lowest one is asked for here, at the same moment
sdk.hook(sdk.find_type_definition("app.fsm2.shell.SetRequestColliderConcentRateSwitch"):get_method("update"), function(args) thread.get_hook_storage().act = out and args[2] or nil end, function(r)
    local act = thread.get_hook_storage().act; if not act or not out then return r end
    guarded("its hits", function()
        local a = sdk.to_managed_object(act); local s = a:call("get_cachedShell"); if not s or s:get_address() ~= out.shell:get_address() then return end
        local ids = a:get_field("colIndexListLevel0"); for i = 0, ids:call("get_Count") - 1 do s:call("registRequestCollider(System.UInt32)", ids:call("get_Item", i)) end
    end); return r
end)
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)      -- it weakens and never kills, and leaves the weakened alone
    if not out or not out.hc then return end
    guarded("hit", function()
        local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController"); if not from or from:get_address() ~= out.hc then return end
        if sdk.to_managed_object(args[2]):call("isStateDying") then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end
    end)
end, function(r) return r end)

-- 3) the button
local PB, PBD, PBU = "<padButton>k__BackingField", "<padButtonDown>k__BackingField", "<padButtonUp>k__BackingField"
local function active() return playing and shared.mirage and shared.skill("roundtrip") end
local function dark()                                    -- it glows no more
    if not b.glow then return end
    local c = b.glow; b.glow = nil; try(c.call, c, "finishAll"); if edge.blade() then guarded("let go", edge.sound, SND.released) end
end
local function forget() dark(); b.held, b.tap, b.mode, b.fresh, b.ready, b.loads, b.pending = false, 0, "raw", false, false, false, false end
sdk.hook(sdk.find_type_definition("app.PadInput"):get_method("checkButton"), function(args)
    local st = thread.get_hook_storage(); st.trip = nil
    if not active() or (sdk.to_int64(args[4]) & 0xFFFFFFFF) ~= CANE_BUTTON or sdk.to_int64(args[2]) ~= b.pad then return end
    guarded("button", function()
        local pad, bit = sdk.to_managed_object(args[2]), sdk.to_int64(args[3]) & 0xFFFFFFFF
        local on, dn, up = pad:get_field(PB), pad:get_field(PBD), pad:get_field(PBU); local raw = on & bit ~= 0
        if raw and not b.held and shared.his(on) then b.his = true end
        if b.his then b.held, b.tap, b.down, b.his = false, 0, raw, raw; return end
        if raw and not b.held then b.t, b.tap, b.ready, b.loads, b.pending, b.loaded, b.mode, b.fresh = 0.0, 0, false, false, false, -10.0, b.may and "wait" or "raw", true end
        if b.held and not raw then
            if b.ready then b.loaded = time; b.pending = b.mode == "raw" end
            if b.mode == "wait" then b.tap = TAP end; b.ready, b.loads = false, false
        end
        b.held = raw; local now = raw and b.mode == "raw" or b.tap > 0; if b.tap > 0 then b.tap = b.tap - 1 end
        st.trip, st.on, st.dn, st.up = pad, on, dn, up
        pad:set_field(PB, now and on | bit or on & ~bit); pad:set_field(PBD, now and not b.down and dn | bit or dn & ~bit); pad:set_field(PBU, b.down and not now and up | bit or up & ~bit); b.down = now
    end)
end, function(r)
    local st = thread.get_hook_storage(); local pad = st.trip
    if pad then pad:set_field(PB, st.on); pad:set_field(PBD, st.dn); pad:set_field(PBU, st.up); st.trip = nil end
    return r
end)
local function input(v, dt)
    local pad = v:call("get_padInput"); b.pad = pad and pad:get_address(); local e, s = edge.blade(), edge.playing()
    b.may = e ~= nil and not e.going and not e.leave and not out and not v:call("get_isDamage") and (not s or AGAIN[s.id] ~= nil and s.at >= AGAIN[s.id])
    if b.fresh then                                      -- what kind of press it was, a frame after it
        b.fresh = false
        if b.mode == "wait" and (v:call("get_isLockOn") and (pad:call("isFrontInput", 45.0) or pad:call("isBackInput", 45.0)) or shared.drive.asked() or shared.weakenedNear(v)) then b.mode = "raw" end
    end
    b.idle = s and 0.0 or (b.idle or 0.0) + dt
    if b.held and b.mode ~= "off" then
        if v:call("get_isDamage") or not e or e.going or e.leave then b.mode, b.ready = "off", false
        elseif out then b.t, b.loads, b.ready = 0.0, false, false; if b.mode == "wait" then b.mode = "off" end
        elseif not b.ready then
            if s ~= b.swing and s and b.mode == "raw" and b.t < TAKEN and FROM[s.id] ~= 0 then b.t, b.loads = 0.0, false end      -- this press has started it: from its own frame on
            b.loads = b.loads or b.mode == "wait" or (s and FROM[s.id] and s.at >= FROM[s.id] or not s and b.idle > IDLE) or false
            if b.loads then b.t = b.t + dt * SPEED end
            if b.t >= CHARGE then b.ready = true; b.glow = guarded("glows", edge.effect, GLOWS) or nil; for _, x in ipairs(SND.ready) do guarded("ready", edge.sound, x) end end
        end
    end
    b.swing = s
    if b.pending then                                    -- let go out of a swing that is over, or of V's own
        if time - b.loaded >= LOADED then b.pending = false elseif not s or PRESS[s.id] and s.at >= PRESS[s.id] then b.pending = false; b.tap = TAP end
    end
    if b.glow and not b.ready then dark() end
end
-- what src/mirage_edge.lua asks: the swing that V's attack becomes now, if it is one of these, and its blend
local trip = {}; shared.trip = trip
function trip.out() return out ~= nil end
function trip.next(v, air)
    if out then recall(v); return air and AIRCALL or CALL, 5.0 end
    if time - b.loaded < LOADED then b.loaded = -10.0; return air and AIRTHROW or THROW, air and 3.0 or 4.0 end
end
function trip.now(id, f)                                 -- out of a swing
    if out or not THROWS[id] or f < THROWS[id] or time - b.loaded >= LOADED then return end
    b.loaded, b.pending = -10.0, false; return (id == AIRCALL or id > 50) and AIRTHROW or THROW, 8.0
end
function trip.held() return b.held end                 -- B as the player holds it, whatever the game is told of it
function trip.drop() dark(); b.mode, b.ready, b.loads, b.pending, b.loaded, b.tap = "off", false, false, false, -10.0, 0 end      -- the press held now is another move's (Over Drive): nothing more from it
function trip.throw(v) guarded("throw", throw, v) end
function trip.reset()
    forget(); b.loaded = -10.0; local o = out; out = nil
    if o then shared.tinted[o.go:get_address()] = nil; try(o.shell.call, o.shell, "setAction", "Delete", 0, false) end
end
re.on_application_entry("UpdateBehavior", function()
    local v = try(getV); playing = v ~= nil; if not v then if out then trip.reset() end; return end
    if try(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end) == true or try(function() return v:call("get_GameObject"):call("get_UpdateSelf") end) == false then forget(); return end
    local dt = math.min(try(function() return v:call("get_deltaSec") end) or 0.0, 0.05); time = time + dt
    local e = edge.blade(); if not e and out then trip.reset() end
    if e and shared.skill("roundtrip") then guarded("load", load, e.look) end
    if out then guarded("away", away) end
    if active() and not shared.aboard(v) then guarded("input", input, v, dt) elseif b.held or b.glow then forget() end
end)
re.on_script_reset(function() pcall(trip.reset) end)
