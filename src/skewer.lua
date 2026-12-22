-- V on Shadow's Skewer (K, 2026-12-22): it stays out for as long as he stands on it, and is a little easier to jump on. The drill can be stood on as the game has it: its weapon part (WeaponEm5801CannonShell) has a floor of boxes,
-- 1 m wide, from its joint Head to whip13 (WeaponEm5801_12_02, only in the loop of the move, 60 frames), solid while V is in a sensor above it. While he stands there her timer runs at RideTimeSpeedRate, half as fast; here not at all.
-- The game sets it back to 1 itself when he leaves the sensor (onSeparate), so she ends the move as ever then.
local RATE = 0x380                                       -- RideTimeSpeedRate, a via.Float2: normal, in Devil Trigger
local WIDE, PULL, UNDER, LIFT, ABOVE = 1.2, 0.06, 0.6, 0.1, 2.5  -- metres from the middle; per frame; under it, from where he is still caught; per frame; above it
local function b(k) return "<" .. k .. ">k__BackingField" end
local function L(fmt, ...) log.info(string.format("[UBW skewer] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end end
local drill = nil                                        -- { act, a, z: its joints, y, side: V's height and distance in the last frame }
local function out(act)
    local shell = act:get_field("cachedCannonShell"); local v = getV(); local s = v and v:call("get_shadow"); local owner = shell and shell:get_field(b("cachedEm5801"))
    if not s or not owner or owner:get_address() ~= s:get_address() then return end      -- a hostile Shadow has one, too
    shell:write_float(RATE, 0.0); shell:write_float(RATE + 4, 0.0)
    local t = shell:call("get_GameObject"):call("get_Transform"); drill = { act = act:get_address(), me = act, shell = shell, a = t:call("getJointByName", "Head"), z = t:call("getJointByName", "whip13"), f = 0 }
    if not drill.a or not drill.z then drill = nil end
end
local td = sdk.find_type_definition("app.fsm2.enemy.em5801.weapon.WeaponEm5801_12_02")
sdk.hook(td:get_method("start"), function(args) thread.get_hook_storage().me = sdk.to_managed_object(args[2]) end, function(r) local me = thread.get_hook_storage().me; if me then guarded("start", out, me) end return r end)
sdk.hook(td:get_method("end"), function(args) if drill and sdk.to_int64(args[2]) == drill.act then L("CHECK out for %d frames", drill.f); drill = nil end end, function(r) return r end)
-- Stinger goes off it (leap.lua): from then on neither floor nor walls, which would hold him back at its sides, and her timer runs out at once: she ends the move and is free.
sdk.hook(td:get_method("update"), function() end, function(r) if drill and drill.gone then guarded("walls", function() drill.me:call("setTerrainCollidersEnabled", false) end) end return r end)
local function leave() drill.gone, drill.on = true, false; drill.me:call("setTerrainCollidersEnabled", false) end
local OVER = 60.0                                        -- so many times as fast: the loop is 60 frames long
local function hurry() local s = drill.shell; s:write_float(RATE, OVER); s:write_float(RATE + 4, OVER); s:call("set_timeSpeedRate", OVER) end
-- where V stands on it: its direction, how far along, how long it is, how far beside the middle (as in catch)
local function where(v)
    local d = drill; if not d or d.gone then return end
    local p, a, z = v:call("get_position"), d.a:call("get_Position"), d.z:call("get_Position"); local x, w = z.x - a.x, z.z - a.z; local far = math.sqrt(x * x + w * w); if far < 1.0 then return end; x, w = x / far, w / far
    return { x = x, z = w, far = far, along = (p.x - a.x) * x + (p.z - a.z) * w, side = (p.x - a.x) * -w + (p.z - a.z) * x }
end
shared.drill = { on = function() return drill ~= nil and drill.on == true end, where = where, leave = leave }
local function node(o) local f = o:get_field(b("cachedMotionFSM2")); return f and tostring(f:call("getCurrentNodeName", 0)) or "" end
-- He comes down beside it or a little too low: he is led to its middle, and up onto it. Only in a jump or a fall, on his way down, and not if he moves away from it himself.
local function catch(v)
    local d = drill; d.f = d.f + 1; local p, a, z = v:call("get_position"), d.a:call("get_Position"), d.z:call("get_Position")
    local x, w = z.x - a.x, z.z - a.z; local far = math.sqrt(x * x + w * w); if far < 1.0 then return end; x, w = x / far, w / far      -- not shot out yet
    local along, side = (p.x - a.x) * x + (p.z - a.z) * w, (p.x - a.x) * -w + (p.z - a.z) * x; local h = p.y - (a.y + (z.y - a.y) * along / far)
    local was, y = d.side, d.y; d.side, d.y = side, p.y
    if v:call("isGround") then
        local on = along > 0.0 and along < far and math.abs(side) < 0.8 and h > -0.3 and h < 0.8
        if on ~= d.on then d.on = on; L("CHECK %s it: %.1f of %.1f m along, %.2f from the middle, %.2f over the joints, frame %d", on and "on" or "off", along, far, side, h, d.f) end
        return
    end
    local n = node(v); if n:sub(1, 13) ~= "BaseMove.Jump" and n:sub(1, 13) ~= "BaseMove.Fall" then return end
    if not y or p.y >= y or along < 0.0 or along > far or math.abs(side) > WIDE or h < -UNDER or h > ABOVE then return end
    if was and math.abs(side) - math.abs(was) > 0.02 then return end
    local pull = math.min(PULL, math.abs(side)); if side < 0.0 then pull = -pull end
    local up = h < 0.0 and math.abs(side) < 0.5 and math.min(LIFT, -h) or 0.0
    if not d.led then d.led = true; L("CHECK led from %.2f beside, %.2f over the joints", side, h) end
    v:call("set_position", Vector3f.new(p.x + w * pull, p.y + up, p.z - x * pull)); d.side, d.y = side - pull, p.y + up
end
re.on_application_entry("UpdateBehavior", function()
    if not drill then return end
    local ok, v = pcall(getV); if not ok or not v then drill = nil; return end
    if drill.gone then guarded("hurry", hurry) else guarded("catch", catch, v) end
end)
