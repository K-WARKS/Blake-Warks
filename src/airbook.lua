-- Reading in a jump (K, 2026-12-22; settled with K): the book can be opened in the air, a jump and a landing leave it open, he falls as ever. The double jump, Griffon's glide and his dodge, attacks and hits close it; an enemy step is a jump
-- like any other, and Shadow's dodges to the side leave it, too (K: V hardly moves his arms). The book is on V's upper layer (2), over his legs, and neither touches that layer (plain setAction on layer 0); what closes the book are checks in its
-- state machine (pl0200_override, DTRecoveryEnd): layer 0 has the tag Jump, or Avoid.
local JUMP, AVOID, UPPER, ADDED, READ = 928932554, 3903811957, 2, 1, 18      -- app.character.ActionTag; the layers; PlayerV.Actions.DTRecovery
local ACTION = "setAction(app.PlayerV.Actions, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean)"
local FULL = "setActionFullName(System.String, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve, System.Boolean, System.Boolean, System.Boolean, app.GameModel.ActionPriority)"
local FSM = "<cachedMotionFSM2>k__BackingField"
local function L(fmt, ...) log.info(string.format("[UBW airbook] " .. fmt, ...)) end
local failed = {}
local function guarded(what, f, ...) local ok, e = pcall(f, ...); if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end return ok and e end
local function on(v, layer) local f = v:get_field(FSM); return f and tostring(f:call("getCurrentNodeName", layer)) or "" end
local function begins(n, x) return n:sub(1, #x) == x end
local function twice(n) return n:find("DoubleJump", 1, true) ~= nil end
local LEGS = { "BaseMove.Jump", "BaseMove.Fall", "BaseMove.GroundCheckBranch", "BaseMove.Move", "BaseMove.Strafe", "BaseMove.Wait" }       -- what his legs may do in the air under the book
local function free(n) if twice(n) then return false end for _, x in ipairs(LEGS) do if n:sub(1, #x) == x then return true end end return false end
local function aside(n) return begins(n, "Avoid.ShadowAvoid") end
-- 1) the checks: no, he doesn't jump, but for the double jump; no dodge, if it is Shadow's
sdk.hook(sdk.find_type_definition("app.fsm2.character.CharacterTagCheckCondition"):get_method("evaluate"), function(args)
    local st = thread.get_hook_storage(); st.no = false; if not reading then return end
    st.no = guarded("check", function() local c = sdk.to_managed_object(args[2]); local tag = c and c:get_field("Tag"); if tag ~= JUMP and tag ~= AVOID or c:get_field("Layer") ~= 0 then return false end
        local v, who = getV(), c:get_field("<cachedCharacter>k__BackingField"); return v ~= nil and who ~= nil and who:get_address() == v:get_address() and (tag == JUMP and not twice(on(v, 0)) or tag == AVOID and aside(on(v, 0))) end) == true
end, function(ret) if thread.get_hook_storage().no then return sdk.to_ptr(0) end return ret end)
-- 2) on landing at a run his torso plays JumpLandingUpper on that layer, in the book's place. The game has the same landing on layer 1, where it is added to the pose (0/1022): that one then (K: no landing without its motion)
sdk.hook(sdk.find_type_definition("app.fsm2.player.SetActionEvent"):get_method("execute"), function(args)
    local st = thread.get_hook_storage(); st.e = nil; if not reading then return end
    guarded("landing", function() local e = sdk.to_managed_object(args[2]); if e:get_field("Layer") == UPPER and tostring(e:get_field("ActionName")) == "JumpLandingUpper" then e:set_field("Layer", ADDED); st.e = e end end)
end, function(ret) local st = thread.get_hook_storage(); if st.e then st.e:set_field("Layer", UPPER); st.e = nil end return ret end)
-- His voice in Shadow's dodge (SND_AUTO_PL0200_V_ATK_S) would cut the line: V has one voice at a time
sdk.hook(sdk.find_type_definition("app.WwiseFacialController"):get_method("trigger(System.UInt32)"), function(args)
    if not reading then return end
    if guarded("voice", function() local v = getV(); return v ~= nil and aside(on(v, 0)) and sdk.to_managed_object(args[2]):call("get_GameObject"):get_address() == v:call("get_GameObject"):get_address() end) == true then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(ret) return ret end)
-- The enemy step's motion (0/1340) says at frame 1 that all of V's voices are to stop (SND_AUTO_STOP_PL0200_V_STOP_ALL; a jump only stops his taunts). The layer's events are left out while it passes that frame, and its own sound is played here.
local DISABLED, SOUND = 3, "SND_AUTO_PL_CMN_ENEMYSTEP"   -- via.motion.SequenceUpdateMode.Disable
local step = nil                                         -- { layer, its mode }
local function enemyStep(v, n)
    local is = reading and n:find(".EnemyStep", 1, true) ~= nil; if not is and not step then return end
    local l = v:call("get_cachedMotion"):call("getLayer", 0); local f = l:call("get_Frame")
    if step and (not is or f > 1.0) then step[1]:call("set_SequenceUpdateMode", step[2]); step = nil
    elseif is and not step and f <= 1.0 then
        step = { l, l:call("get_SequenceUpdateMode") }; l:call("set_SequenceUpdateMode", DISABLED); v:call("triggerSE(System.String)", sdk.create_managed_string(SOUND)); L("CHECK enemy step from frame %.2f", f)
    end
end
-- 3) the game opens it on the ground only (PlayerV.updateDTRecoveryCancel): in the air it is opened here, with the game's own numbers; 4) and closed when his legs do something else there
local told = nil                                         -- CHECK
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then told, step = nil, nil; return end
    guarded("air", function()
        local n, up = on(v, 0), on(v, UPPER); local book = begins(up, "DTRecovery")
        if told ~= nil and told ~= (book and "book" or up) and not v:call("isGround") then L("CHECK in the air: %s -> %s, legs at %s", told, up, n) end; told = book and "book" or up
        enemyStep(v, n); if v:call("isGround") then return end
        if book then if not free(n) and not aside(n) then v:call(FULL, sdk.create_managed_string("None"), UPPER, 0.0, 6.0, 1, 0, true, true, false, 0); L("CHECK closed for %s", n) end return end
        if reading or up ~= "None" or not (begins(n, "BaseMove.Jump") or begins(n, "BaseMove.Fall")) or twice(n) or v:call("get_isRide") then return end
        local press = v:call("get_dtRecoveryPress"); if not press or not press:call("get_isSuccess") or not v:get_field("<saveData>k__BackingField"):get_field("DTRecovery") then return end
        v:call(ACTION, READ, UPPER, 0.0, 10.0, 1, 0, true, true); press:set_field("<timer>k__BackingField", 0.0); L("CHECK opened, legs at %s", n)
    end)
end)
