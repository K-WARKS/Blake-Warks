-- MIRAGE EDGE IN THE MAIN MENU (K): on V's back there, too, in the place and the colour it has in the game.
-- The title screen and the main menu are one scene (titlemenu.scn, its object TitleMenuManager), in which V stands as pl0200_ev. In cutscenes he has the same name, so it is asked for the scene first.
-- Only the blade's mesh with its material, both the game's own: the weapon's prefab brings a HitController, colliders and more that belong into a mission. No aura for that reason.
local MESH, SKIN = "Character/Weapon/wp08_001/wp08_001_00.mesh", "Character/Weapon/wp08_001/wp08_001_Astral.mdf2"
local TITLE, BODY, EVERY = "TitleMenuManager", "pl0200_ev", 20      -- EVERY: frames between two looks
local mine, frames, told, held = nil, 0, false, {}       -- { go, mesh, body, shown, age }
local function say(fmt, ...) log.info(string.format("[UBW menu] " .. fmt, ...)) end
local function holder(kind, path)
    if not held[path] then local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end; held[path] = r:add_ref():create_holder(kind .. "Holder"):add_ref() end
    return held[path]
end
local function scene() return sdk.call_native_func(sdk.get_native_singleton("via.SceneManager"), sdk.find_type_definition("via.SceneManager"), "get_CurrentScene") end
local function find(name) local s = scene(); return s and s:call("findGameObject(System.String)", name) end
local function valid(go) local ok, x = pcall(go.call, go, "get_Valid"); return ok and x == true end
local function drop() local x = mine; mine = nil; if x and valid(x.go) then sdk.find_type_definition("via.GameObject"):get_method("destroy(via.GameObject)"):call(nil, x.go) end end
local function make(body)
    local back = shared.edge.look(); local tr = body:call("get_Transform"); if not tr:call("getJointByName", "Chest") then return end
    local go = sdk.find_type_definition("via.GameObject"):get_method("create(System.String)"):call(nil, sdk.create_managed_string("UBW_MenuBlade")); if not go then error("no object") end
    mine = { go = go:add_ref(), body = body:add_ref(), shown = false, age = 0 }
    local mesh = go:call("createComponent(System.Type)", sdk.typeof("via.render.Mesh")); if not mesh then error("no mesh") end; mine.mesh = mesh:add_ref()
    mesh:call("set_DrawDefault", false); mesh:call("setMesh", holder("via.render.MeshResource", MESH)); mesh:call("set_Material", holder("via.render.MeshMaterialResource", SKIN))
    local t = go:call("get_Transform"); t:call("set_Parent", tr); t:call("set_ParentJoint", "Chest"); t:call("set_LocalPosition", Vector3f.new(back.x, back.y, back.z)); t:call("set_LocalRotation", Quaternion.new(table.unpack(back.q)))
    say("on V's back")
end
local function step()
    frames = frames + 1; local look = frames % EVERY == 0
    if mine and not (valid(mine.go) and valid(mine.body)) then drop() end
    if look then
        local body = shared.edge.look() and find(TITLE) and find(BODY); if mine and (not body or body:get_address() ~= mine.body:get_address()) then drop() end
        if body and not mine then make(body) end
    end
    if not mine then return end
    mine.age = mine.age + 1; if mine.age < 2 then return end
    if mine.age == 2 or look then local _, glow = shared.edge.look(); shared.edge.material(glow, mine.mesh) end      -- also when the colour was changed in our menu meanwhile
    local on = mine.age > 2 and mine.body:call("get_Draw") == true; if on ~= mine.shown then mine.shown = on; mine.mesh:call("set_DrawDefault", on) end      -- the menu shows Nero, Dante and V in turn
end
re.on_application_entry("UpdateBehavior", function()
    if told then return end
    local ok, e = pcall(step); if not ok then told = true; pcall(drop); say("error, off until scripts are reset: %s", tostring(e)) end
end)
re.on_script_reset(function() pcall(drop) end)
