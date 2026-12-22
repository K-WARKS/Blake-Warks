-- Reading in a jump (K, 2026-12-22; settled with K): the book can be opened in the air, a jump and a landing leave it open, he falls as ever. The double jump, Griffon's glide, dodges, attacks and hits close it; an enemy step is a jump like
-- any other. The book is on V's upper layer (2), over his legs, and a jump doesn't touch that layer; what closes the book is one check in its state machine (pl0200_override, DTRecoveryEnd): layer 0 has the tag Jump.
local JUMP, UPPER, READ = 928932554, 2, 18               -- app.character.ActionTag.Jump; the layer; PlayerV.Actions.DTRecovery
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local FULL = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local FSM = "<cachedMotionFSM2>k__BackingField"
local function L(fmt, ...) log.info(string.format("[UBW airbook] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end return ok and e end
local function on(v, layer) local f = v:get_field(FSM); return f and tostring(f:call("getCurrentNodeName", layer)) or "" end
local function twice(n) return n:find("DoubleJump", 1, true) ~= nil end
local LEGS = { "BaseMove.Jump", "BaseMove.Fall", "BaseMove.GroundCheckBranch", "BaseMove.Move", "BaseMove.Strafe", "BaseMove.Wait" }       -- what his legs may do in the air under the book
local function free(n) if twice(n) then return false end for _, x in ipairs(LEGS) do if n:sub(1, #x) == x then return true end end return false end
local function begins(n, x) return n:sub(1, #x) == x end
-- 1) the check: no, he doesn't jump, but for the double jump
sdk.hook(sdk.find_type_definition("app.fsm2.character.CharacterTagCheckCondition"):get_method("evaluate"), function(args)
    local st = thread.get_hook_storage(); st.no = false; if not reading then return end
    st.no = guarded("check", function() local c = sdk.to_managed_object(args[2]); if not c or c:get_field("Tag") ~= JUMP or c:get_field("Layer") ~= 0 then return false end
        local v, who = getV(), c:get_field("<cachedCharacter>k__BackingField"); return v ~= nil and who ~= nil and who:get_address() == v:get_address() and not twice(on(v, 0)) end) == true
end, function(ret) if thread.get_hook_storage().no then return sdk.to_ptr(0) end return ret end)
-- 2) on landing at a run his torso plays JumpLandingUpper on that layer, in the book's place
sdk.hook(sdk.find_type_definition("app.fsm2.player.SetActionEvent"):get_method("execute"), function(args)
    if not reading then return end
    if guarded("landing", function() local e = sdk.to_managed_object(args[2]); return e:get_field("Layer") == UPPER and tostring(e:get_field("ActionName")) == "JumpLandingUpper" end) == true then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(ret) return ret end)
-- 3) the game opens it on the ground only (PlayerV.updateDTRecoveryCancel): in the air it is opened here, with the game's own numbers; 4) and closed when his legs do something else there
local told = nil                                         -- CHECK
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then told = nil; return end
    guarded("air", function()
        local n, up = on(v, 0), on(v, UPPER); local book = begins(up, "DTRecovery")
        if told ~= nil and told ~= (book and "book" or up) and not v:call("isGround") then L("CHECK in the air: %s -> %s, legs at %s", told, up, n) end; told = book and "book" or up
        if v:call("isGround") then return end
        if book then if not free(n) then v:call(FULL, sdk.create_managed_string("None"), UPPER, 0.0, 6.0, 1, 0, true, true, false, 0); L("CHECK closed for %s", n) end return end
        if reading or up ~= "None" or not (begins(n, "BaseMove.Jump") or begins(n, "BaseMove.Fall")) or twice(n) or v:call("get_isRide") then return end
        local press = v:call("get_dtRecoveryPress"); if not press or not press:call("get_isSuccess") or not v:get_field("<saveData>k__BackingField"):get_field("DTRecovery") then return end
        v:call(ACTION, READ, UPPER, 0.0, 10.0, 1, 0, true, true); press:set_field("<timer>k__BackingField", 0.0); L("CHECK opened, legs at %s", n)
    end)
end)
