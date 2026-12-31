-- Gambit on lock-on + forward + jump instead of lock-on + B, on the ground and in the air, with the cane and with Mirage Edge (the blade is on his back then).
-- The game's commands are data: a CommandHolder with a type and a row of conditions, in the player's CommandManger. Gambit's is "lock-on held, B pressed"; here it becomes "lock-on held,
-- stick forward, jump pressed". The start of the move stays the game's. Commands come before jumps there:
-- where Gambit isn't possible (the cane still flies, thrown often enough in this jump) he jumps as before. Only enemy step and wall kick have to be let through first.
-- Its place, text and clip in the list of skills: src/menu.lua.
local GAMBIT, FORWARD = 0x800000000000, 0x200
local JUMP = 0x4                                         -- one of the game's own buttons: it follows the button menu

local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; log.info("[UBW gambit] " .. what .. " error: " .. tostring(e)) end
    return ok and e
end

-- 1) the command. Nothing new is made: sdk.create_instance has nothing for classes without an empty constructor. The old one is cut back to its first condition (lock-on), and the game's
-- own AddCommand puts the stick and the old button, now jump, behind it. The button has to come last, or a stick pushed later would set it off. The stick's condition is the one of
-- type 0x200 itself, not a copy: the two are never looked at together (that one is for riding Nightmare), and it keeps nothing.
local done, ours = nil, false                            -- the player whose commands have been seen to, and whether to our input
local B, NEW = 0x1000, 3                                 -- the game's button for it; so many conditions has ours
local function install(v, want)                          -- want: our input, or the game's back
    local m = v:call("get_commandManager"); if not m then return end
    local list, own, like = m:get_field("commandList"), nil, nil
    for i = 0, m:get_field("commandCount") - 1 do
        local h = list:get_element(i); local kind = h and h:call("get_type")
        if kind == GAMBIT then own = h elseif kind == FORWARD then like = h end
    end
    if not own or not like then return end               -- not there yet
    if not want then
        if own:get_field("commandCount") == NEW then
            local press = own:get_field("commandList"):get_element(NEW - 1):add_ref(); if press:get_type_definition():get_full_name() ~= "app.ButtonCommand" then error("not the button expected") end
            own:set_field("commandCount", 1); press:call("set_buttonBit", B); own:call("AddCommand", press); own:call("reset")
        end
    elseif own:get_field("commandCount") == 2 then
        local press, stick = own:get_field("commandList"):get_element(1):add_ref(), like:get_field("commandList"):get_element(1)
        if press:get_type_definition():get_full_name() ~= "app.ButtonCommand" or stick:get_type_definition():get_full_name() ~= "app.LeverCommand" then error("not the commands expected") end
        own:set_field("commandCount", 1); own:call("AddCommand", stick); press:call("set_buttonBit", JUMP); own:call("AddCommand", press)
        own:call("reset")
    end
    done, ours = v:get_address(), want
end
re.on_application_entry("UpdateBehavior", function()
    local ok, v = pcall(getV); if not ok or not v then done = nil; return end
    local want = shared.on("gambit"); if done ~= v:get_address() or ours ~= want then guarded("command", install, v, want) end
end)
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("initCommand"), function() end, function(r) done = nil; return r end)      -- his commands are made anew
sdk.hook(sdk.find_type_definition("app.PlayerV"):get_method("checkCommand"), function(args)
    local st = thread.get_hook_storage(); st.jump = nil; if not ours then return end
    guarded("jump first", function()
        local v = sdk.to_managed_object(args[2]); if v:get_field("<commandType>k__BackingField") ~= GAMBIT then return end
        st.jump = shared.aboard(v) or not v:call("isGround()") and (v:call("checkEnemyStep") or v:call("checkWallJump", 2))
    end)
    if st.jump then return sdk.PreHookResult.SKIP_ORIGINAL end
end, function(r) return thread.get_hook_storage().jump and sdk.to_ptr(0) or r end)

-- if the exchange ever fails, Gambit is still on B: then at least not with the blade out (the switch of his tutorial in mission 4)
sdk.hook(sdk.find_type_definition("app.PlayerV.UserVariablesM04"):get_method("get_tutorialAirTrickDisable"), function() end, function(r) return not (done and ours) and shared.mirage and sdk.to_ptr(1) or r end)
