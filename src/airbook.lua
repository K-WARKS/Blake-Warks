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
-- 2) on landing at a run his torso plays JumpLandingUpper on that layer, in the book's place: 0/1021, whose hips drop by 0.4 m, which is what one sees of it. The same state is on layer 1, but its motion (0/1022) is added to the pose and
-- has no hips (v0.24.1: nothing to be seen). So that state, with its curves and his slower pace, and the real motion in it; the layer lies over his legs and under the book, and for so long it replaces instead of adding.
local LANDING, REPLACE, LAST = 1021, 0, 38               -- via.motion.BlendMode.Overwrite; by then its curve has faded it out (41 frames)
local land = nil                                         -- { f, seen, mode: the layer's own }
sdk.hook(sdk.find_type_definition("app.fsm2.player.SetActionEvent"):get_method("execute"), function(args)
    local st = thread.get_hook_storage(); st.e = nil; if not reading then return end
    guarded("landing", function() local e = sdk.to_managed_object(args[2]); if e:get_field("Layer") == UPPER and tostring(e:get_field("ActionName")) == "JumpLandingUpper" then
        e:set_field("Layer", ADDED); st.e = e; land = { f = 0, mode = land and land.mode } end end)
end, function(ret) local st = thread.get_hook_storage(); if st.e then st.e:set_field("Layer", UPPER); st.e = nil end return ret end)
local function landing(v)
    local d = land; if not d then return end
    d.f = d.f + 1; local l = v:call("get_cachedMotion"):call("getLayer", ADDED); local n = on(v, ADDED)
    if d.over then d.over = d.over + 1; if d.over > 2 then l:call("set_BlendMode", d.mode); land = nil end return end
    if n == "JumpLandingUpper" then
        local f = l:call("get_Frame")
        if not d.seen then d.seen = true; d.mode = d.mode or l:call("get_BlendMode"); l:call("set_BlendMode", REPLACE); l:call("changeMotion", 0, LANDING, f, 0.0, 0, 0)
        elseif d.f % 8 == 0 and d.f < 34 then L("CHECK landing %d: motion %d/%d frame %.0f, rate %.2f, mode %d, legs at %s, arm at %s", d.f, l:call("get_MotionBankID"), l:call("get_MotionID"), f, l:call("get_BlendRate"), l:call("get_BlendMode"), on(v, 0), on(v, UPPER)) end
        if f < LAST then return end
    elseif not d.seen and d.f < 4 then return end
    if not d.seen then L("CHECK landing: not there, layer 1 at %s, legs at %s", n, on(v, 0)); land = nil; return end
    v:call(FULL, sdk.create_managed_string("None"), ADDED, 0.0, 0.0, 1, 0, true, true, false, 0); d.over = 0      -- no blend: what is left of it must not be added
end
-- His voice in Shadow's dodge (SND_AUTO_PL0200_V_ATK_S) would cut the line: V has one voice at a time
sdk.hook(sdk.find_type_definition("app.WwiseFacialController"):get_method("trigger(System.UInt32)"), function(args)
    if not reading then return end
    if guarded("voice", function() local v = getV(); return v ~= nil and aside(on(v, 0)) and sdk.to_managed_object(args[2]):call("get_GameObject"):get_address() == v:call("get_GameObject"):get_address() end) == true then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(ret) return ret end)
-- The enemy step's motion (0/1340) says at frame 1 that all of V's voices are to stop (SND_AUTO_STOP_PL0200_V_STOP_ALL; a jump only stops his taunts). That is over before a script sees the state (v0.24.1), so from the order on (Player.enemyStep)
-- the layer leaves its events out, until that frame has passed; a change of motion doesn't touch that setting. The step's own sound is played here.
local DISABLED, SOUND = 3, "SND_AUTO_PL_CMN_ENEMYSTEP"   -- via.motion.SequenceUpdateMode.Disable
local step = nil                                         -- { layer, its mode, f }
sdk.hook(sdk.find_type_definition("app.Player"):get_method("enemyStep"), function(args) thread.get_hook_storage().me = reading and sdk.to_int64(args[2]) end, function(ret)
    local me = thread.get_hook_storage().me; if not me then return ret end
    guarded("step", function()
        local v = getV(); if not v or v:get_address() ~= me then return end
        local l = v:call("get_cachedMotion"):call("getLayer", 0); step = { l, step and step[2] or l:call("get_SequenceUpdateMode"), f = 0 }; l:call("set_SequenceUpdateMode", DISABLED)
        v:call("triggerSE(System.String)", sdk.create_managed_string(SOUND))
    end)
    return ret
end)
local spoke = nil                                        -- CHECK: { line, f }
local function enemyStep(v, n)
    if spoke then spoke.f = spoke.f + 1; if spoke.f == 20 then L("CHECK enemy step: his line %s", spoke.id == nil and "had none" or isPlaying(spoke.id) and "goes on" or "was cut"); spoke = nil end end
    if not step then return end
    step.f = step.f + 1; if step.f == 1 then spoke = { id = voice and not voice.over and voice.id or nil, f = 0 } end
    local f = step[1]:call("get_Frame"); local is = n:find(".EnemyStep", 1, true) ~= nil
    if step.f > 1 and is and f > 1.0 or step.f > 6 then step[1]:call("set_SequenceUpdateMode", step[2]); L("CHECK enemy step: events back after %d frames, at %.2f of %s", step.f, f, n); step = nil end
end
-- 3) the game opens it on the ground only (PlayerV.updateDTRecoveryCancel): in the air it is opened here, with the game's own numbers; 4) and closed when his legs do something else there
local told = nil                                         -- CHECK
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then told, step, land, spoke = nil, nil, nil, nil; return end
    guarded("air", function()
        local n, up = on(v, 0), on(v, UPPER); local book = begins(up, "DTRecovery")
        if told ~= nil and told ~= (book and "book" or up) and not v:call("isGround") then L("CHECK in the air: %s -> %s, legs at %s", told, up, n) end; told = book and "book" or up
        enemyStep(v, n); landing(v); if v:call("isGround") then return end
        if book then if not free(n) and not aside(n) then v:call(FULL, sdk.create_managed_string("None"), UPPER, 0.0, 6.0, 1, 0, true, true, false, 0); L("CHECK closed for %s", n) end return end
        if reading or up ~= "None" or not (begins(n, "BaseMove.Jump") or begins(n, "BaseMove.Fall")) or twice(n) or v:call("get_isRide") then return end
        local press = v:call("get_dtRecoveryPress"); if not press or not press:call("get_isSuccess") or not v:get_field("<saveData>k__BackingField"):get_field("DTRecovery") then return end
        v:call(ACTION, READ, UPPER, 0.0, 10.0, 1, 0, true, true); press:set_field("<timer>k__BackingField", 0.0); L("CHECK opened, legs at %s", n)
    end)
end)
