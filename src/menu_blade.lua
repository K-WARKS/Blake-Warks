-- MIRAGE EDGE ON THE TITLE SCREEN (K): on V's back there, too, in the place and the colour it has in the game.
-- Three objects are called pl0200_ev: V on the title screen (titlemenu.scn, in its folder m63_100c: m63_100c_Root > Character), the one of the menus behind it (MenuEnv_pl0200) and the one of the character select. findGameObject gives any of them, so the title's is looked for from its root down.
-- Only the blade's mesh with its material, both the game's own: the weapon's prefab brings a HitController, colliders and more that belong into a mission. No aura for that reason.
local MESH, SKIN = "Character/Weapon/wp08_001/wp08_001_00.mesh", "Character/Weapon/wp08_001/wp08_001_Astral.mdf2"
local TITLE, BODY, EVERY = "TitleMenuManager", { "m63_100c_Root", "Character", "pl0200_ev" }, 20      -- EVERY: frames between two looks
local mine, frames, told, held = nil, 0, false, {}       -- { go, mesh, body, shown, age }
local function say(fmt, ...) log.info(string.format("[UBW menu] " .. fmt, ...)) end
local function holder(kind, path)
    if not held[path] then local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end; held[path] = r:add_ref():create_holder(kind .. "Holder"):add_ref() end
    return held[path]
end
local function scene() return sdk.call_native_func(sdk.get_native_singleton("via.SceneManager"), sdk.find_type_definition("via.SceneManager"), "get_CurrentScene") end
local function find(name) local s = scene(); return s and s:call("findGameObject(System.String)", name) end
local function below(names)                              -- the first by its name in the scene, the others each among the children of the one before
    local go = find(names[1])
    for i = 2, #names do
        local t = go and go:call("get_Transform"):call("get_Child"); go = nil
        while t do local x = t:call("get_GameObject"); if x:call("get_Name") == names[i] then go = x; break end; t = t:call("get_Next") end
    end
    return go
end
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
-- TEST, to be removed: K saw no blade in a run in which it was made (2026-12-27). Who is drawn on the title screen, and what is the blade's state; a line for each change
local heard
local function tells()
    local body = below(BODY); local s = scene(); if not body or not s then return end; local function b(x) return x and 1 or 0 end
    local at = function(p) return string.format("%.1f %.1f %.1f", p.x, p.y, p.z) end
    local x = string.format("V draw %d self %d update %d", b(body:call("get_Draw")), b(body:call("get_DrawSelf")), b(body:call("get_Update")))
    if mine then
        local go, m = mine.go, mine.mesh; x = x .. string.format("; blade: shown %d, draw %d self %d update %d, default %d, on %d, ready %d, %d materials, same V %d", b(mine.shown), b(go:call("get_Draw")), b(go:call("get_DrawSelf")), b(go:call("get_Update")), b(m:call("get_DrawDefault")), b(m:call("get_Enabled")), b(m:call("get_ReadyToDraw")), m:call("get_MaterialNum"), b(mine.body:get_address() == body:get_address()))
        local p, q = go:call("get_Transform"):call("get_Position"), body:call("get_Transform"):call("getJointByName", "Chest"):call("get_Position"); x = x .. string.format(", %.1f m from his chest", math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 + (p.z - q.z) ^ 2))
    else x = x .. "; no blade" end
    local seen, all = {}, s:call("findComponents(System.Type)", sdk.typeof("via.render.Mesh")); local n = all and all:get_size() or 0
    for i = 0, n - 1 do
        local c = all:get_element(i); local go = c and c:call("get_GameObject"); local name = go and go:call("get_Name")
        if name and name:find("^pl0%d00") and go:call("get_Draw") then local t, top = go:call("get_Transform"), name; while true do local up = t:call("get_Parent"); if not up then break end; t = up; top = t:call("get_GameObject"):call("get_Name") end; seen[#seen + 1] = top .. ">" .. name .. (c:call("get_DrawDefault") and "" or " (mesh off)") end
    end
    table.sort(seen); x = x .. "; drawn: " .. table.concat(seen, ", "); if x ~= heard then heard = x; say("test: %s", x) end
end
local function step()
    frames = frames + 1; local look = frames % EVERY == 0
    if mine and not (valid(mine.go) and valid(mine.body)) then drop() end
    if look then
        local body = shared.edge.look() and find(TITLE) and below(BODY); if mine and (not body or body:get_address() ~= mine.body:get_address()) then drop() end
        if body and not mine then make(body) end
    end
    if frames % 60 == 0 and find(TITLE) then local ok, e = pcall(tells); if not ok and e ~= heard then heard = e; say("test: %s", tostring(e)) end end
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
