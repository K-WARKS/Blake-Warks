-- Mirage Edge: a second weapon for V, made from Vergil's Force Edge form. So far: the blade, switching, Combo A, Helm Breaker.
-- The build puts this file into unlimited_blake_works.lua as one function; it uses getV, state, save and shared from there and returns its menu.
-- Needs the output of build/build_motions.py (bank 191) and build/build_mirage_edge.py (colliders, one prefab per colour).
--
-- D-pad right draws it (three bars of DT needed, nothing is spent), D-pad left goes back to the cane; below one bar it fades after the
-- current move. Blade on V's back, in his left hand only during the attacks; the neutral poses are his own. While it is out there are no
-- summoned canes and no cane combo (shared.mirage tells the two modules), and B swings on press.
-- Like the cane combo, this leaves V's state machine alone: when it starts his cane attack (bank 20, motion 5000), the next swing goes in its
-- place. Near a weakened enemy V's own attack stays: that is the finish. The hits are Vergil's own request sets in a second collider file.
-- Helm Breaker (lock-on + back + B in the air) the same way, in three parts: for his cane attack in the air, for the fall after it, and for
-- the landing. In the first two he falls freely, and the script gives him the speed of Vergil's rise and drop. Gambit is off meanwhile.
local BANK, AWAY = 191, 10                               -- motion + AWAY: the rest of that swing with the left arm alone
local ARM, EMPTY, EARLY = 2, 0xFFFFFFFF, 2               -- V's motion layer for one arm (it overwrites; layer 1 adds to what is below); no motion; frames it starts before he can walk
local SWING_BANK, SWING, AIR = 20, 5000, 6000            -- his cane attack, on the ground and in the air
local FALL, LANDING = 1010, 1020                         -- in bank 0
local DRAW, KEEP = 3000.0, 1000.0                        -- DT: to draw it, to keep it
local LEFT, RIGHT = 4, 8                                 -- via.hid.GamePadButton LLeft, LRight
local SND = { low = 3438663417, low2 = 3664727337, short = 3913863968, short2 = 4167079872, long = 4294718180, thrust = 3217489169, back = 3569142403,
              helm = 3596298276, ground = 270035326 }  -- his SND_WHS_*, HOLD_TO_BACK
local SND_NO = "SND_DF_UI_CMN_ERROR"                     -- the menus' "not enough"
-- Frames of Vergil's motions at his level 1, where every slash hits once: the blade's way to the hand and back, the request sets with their
-- windows (the 12000s are boxes before him that help near hits), the trail, the sounds. all: from here on he can walk out.
local SWINGS = {
    [10] = { next = 11, hand = 5, back = 119, all = 66, stop = 134, trail = { { 7, 14 }, { 30, 36 } },
             hits = { { 14, 19, 402 }, { 15, 19, 12001 }, { 30, 33, 403 }, { 31, 33, 12002 } }, sounds = { { 10, SND.low }, { 27, SND.low2 }, { 85, SND.back } } },
    [11] = { next = 12, hand = 0, back = 112, all = 85, stop = 131, trail = { { 4, 9 }, { 17, 28 }, { 37, 42 } },
             hits = { { 5, 12, 404 }, { 7, 11, 12003 }, { 18, 25, 405 }, { 37, 45, 406 }, { 39, 45, 12005 } },
             sounds = { { 8, SND.short }, { 21, SND.short2 }, { 32, SND.long }, { 93, SND.back } } },
    [12] = { next = 10, hand = 0, back = 86, all = 76, stop = 106, trail = { { 21, 34 }, { 59, 65 } }, hits = { { 23, 25, 407, 12006 } },
             sounds = { { 9, SND.thrust }, { 59, SND.back } }, fx = { { 18, "wind" }, { 25, "thrust" } } },
    -- Helm Breaker: speed = of the motion; air = nothing to put away. high: the stronger landing after HIGH metres.
    [30] = { air = true, speed = 1.3, voice = 2, hand = 1, back = 999, trail = { { 7, 99 } }, hits = { { 12, 99, 454 }, { 13, 99, 12061 } }, sounds = { { 1, SND.helm } } },
    [31] = { air = true, hand = 0, back = 999, trail = { { 0, 999 } }, hits = { { 0, 999, 455, 12062 } }, sounds = {} },
    [32] = { hand = 0, back = 50, all = 30, stop = 60, trail = {}, hits = { { 3, 5, 456 } }, high = { { 3, 5, 853 } }, sounds = { { 1, SND.ground }, { 36, SND.back } },
             fx = { { 1, "cut" }, { 1, "dust" } } },
}
local HELM, DROP, LAND = 30, 31, 32
-- his height over the wind-up (frame, metres), then metres per frame: at first, more each frame, at most (Vergil's has no limit)
local RISE, FALLS, HIGH = { { 0, 0.0 }, { 11, 0.487 }, { 18, 0.045 } }, { 0.5, 0.15, 1.5 }, 6.0
local GRAVITY = 0.008                                    -- what the game takes off each frame; given back
local FIRST = 10
-- where the blade is: Vergil's own offset on the chest, mirrored, and a little closer (K). The motions have the same place in them.
local BACK = { x = 0.145, y = 0.229, z = -0.125, q = { 0.088, -0.096, -0.731, 0.67 } }
local RCOL = "Collision/CharacterCollider/Player/pl0200_UBW_Mirage.rcol"
local SLASH = "VFX/EffectEditer/EFD_Player/%s/efd_03_pl0800_004_%s.efx"
local AURA, APPEAR, PLAIN, LEVEL1 = 0, { 11, 12, 13 }, 4, 12     -- effects in container 1 of the weapon; PLAIN has no emitter groups, LEVEL1 those of his level 1
local TRAIL = 100                                        -- ours, added to the weapon's; the others are added to V's own
local THRUST = { thrust = { id = 901, file = "20", at = { 0.0, 0.9, 2.4 } }, wind = { id = 902, file = "102", at = { 0.2, 0.2, 1.2 } } }
local DUST, LEVEL2 = 905, 13                             -- the smoke of the wind-up in the grey files: a group of its own, not coloured
local GROUND = { cut = { id = 903, path = "VFX/EffectEditer/EFD_Player/EFD_pl0800/efd_03_pl0800_003_06.efx", joint = "Null_Offset", at = { 0.18, 0.0, 1.35 }, relation = 1, floor = 1.5 },      -- as they are: no blue in them
                 dust = { id = 904, path = "VFX/EffectEditer/EFD_Common/EFD_Move/efd_03_move_004_01.efx", at = { 0.0, 0.0, 0.0 }, floor = 1.5 } }     -- floor: put on the ground, sought this far up and down
-- when it appears: to choose from in the menu, grey files coloured here like the blade. feet: on the ground, else at his chest.
local PARTICLES = { { "Vergil: double goes", "pl0800_200_39", "feet" }, { "Vergil: double appears", "pl0800_200_40", "feet" }, { "Vergil: swords appear", "pl800_2000_06" }, { "Vergil: sheathing light", "pl0800_000_02" },
    { "Crystals rising", "pl0200_1000_00" }, { "Familiar returning", "pl0200_000_01" }, { "Crystal burst", "pl0200_002_04" }, { "Dark smoke", "pl0200_600_06" }, { "Shadow called", "pl0200_000_00", "feet" },
    { "Shadow called in the air", "pl0200_000_03" }, { "Griffon called", "pl0200_020_00" }, { "Griffon's shot called", "pl0200_020_01" }, { "Nightmare called", "pl0200_010_00", "feet" },
    { "Nightmare called in the air", "pl0200_010_01" }, { "Familiar in his palm", "pl0200_500_10" }, { "Charging DT", "pl0200_030_00" }, { "Riding Shadow", "pl0200_200_00", "feet" }, { "Cane hit", "pl0200_002_00" },
    { "Cane glowing (finish)", "pl0200_002_02" }, { "Cane glowing (Goliath)", "pl0200_002_05" }, { "Cane glowing (Vergil)", "pl0200_002_12" }, { "Light on the chest (Vergil)", "pl0200_002_11" },
    { "Cane hit (Vergil)", "pl0200_002_08" }, { "Cane hit (Geryon)", "pl0200_002_06" }, { "Finish", "pl0200_001_00", "feet" }, { "Finish in the air", "pl0200_001_02" }, { "Finish, slammed down", "pl0200_001_03", "feet" },
    { "Finish on all: canes around him", "pl0200_400_00", "feet" }, { "Finish on all: the last blow", "pl0200_400_01", "feet" }, { "Finish on all: light", "pl0200_400_02" }, { "Light sabre", "pl0200_500_00" },
    { "Becoming Vergil: aura", "pl0200_600_00", "feet" }, { "Becoming Vergil: aura in the air", "pl0200_600_05" }, { "Becoming Vergil: cane 1", "pl0200_600_01" }, { "Becoming Vergil: cane 2", "pl0200_600_03" } }
local SHOWN = 920                                        -- their ids: this + place in the list
-- when it goes: V's familiar returning (K)
local GO = { id = 912, path = "VFX/EffectEditer/EFD_Player/EFD_pl0200/efd_03_pl0200_000_01.efx", joint = "Chest", at = { 0.0, 0.0, 0.0 } }
local CALLED, RETURNING, STRAIN = 3005048639, 1140299471, 1415886990     -- in V's own sounds: familiar called, familiar returning; his strongest grunt (ATK_LL)
-- by the colour setting of the canes: prefab, trail folder, the two colours of the glow in the blade's material
local LOOKS = { { 4, "UBW_colou4", rgb = { 0.2, 0.055, 0.682 } }, { 2, "UBW_colou2", { 0.369, 0.0, 0.514 }, { 0.659, 0.196, 0.988 } },
                { 3, "UBW_colou3", { 0.514, 0.0, 0.435 }, { 0.988, 0.196, 0.976 } }, { 0, "EFD_pl0800", { 0.0, 0.188, 0.514 }, { 0.196, 0.792, 0.988 } },
                { 4, "UBW_colou4" } }                    -- violet and custom: grey files, coloured here
local CUSTOM = 5

local tune = state.mirage or {}; state.mirage = tune
if tune.version ~= 4 then                                -- K's picks are fixed now
    for _, k in ipairs({ "come", "go", "comeSound", "goSound", "line", "glow", "red" }) do tune[k] = nil end
    tune.version = 4
end
for k, x in pairs({ enabled = true, blend = 6.0, x = 0.0, y = 0.0, z = 0.0, come = 1, shine = 1.0, flash = true }) do if type(tune[k]) ~= type(x) then tune[k] = x end end

local time = 0.0
local function L(fmt, ...) log.info(string.format("[UBW mirage] t=%.2f " .. fmt, time, ...)) end
local function try(f, ...) local ok, r = pcall(f, ...); if ok then return r end end
local failed = {}
local function guarded(what, f, ...)
    local ok, e = pcall(f, ...)
    if not ok and not failed[what] then failed[what] = true; L("%s error: %s", what, tostring(e)) end
    return ok and e
end
local function component(c, t) return c:call("getComponent(System.Type)", sdk.typeof(t)) end
local kept = {}
local function holder(kind, path)                        -- resources, loaded once
    if not kept[path] then
        local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end
        kept[path] = r:add_ref():create_holder(kind .. "Holder"):add_ref()
    end
    return kept[path]
end

-- 1) the blade
local blade, asked = nil, nil                            -- the blade while it exists; "draw"/"cane" from the D-pad
local prefabs = {}
local function load(look)
    local path = string.format("Prefab/Character/Player/Weapon/ubw_mir%d_forceedge.pfb", look[1]); local f = prefabs[path]
    if not f then
        f = sdk.create_instance("via.Prefab"):add_ref(); f:call(".ctor"); f:call("set_Path", path); f:call("set_Standby", true); prefabs[path] = f
    end
    return f:call("get_Ready") and f or nil
end
local function place(where)                              -- "back" or "hand"
    local t = blade.tr; blade.place = where
    if where == "hand" then
        t:call("set_ParentJoint", "L_WeaponHand"); t:call("set_LocalPosition", Vector3f.new(0, 0, 0)); t:call("set_LocalRotation", Quaternion.new(1, 0, 0, 0))
    else
        t:call("set_ParentJoint", "Chest"); t:call("set_LocalPosition", Vector3f.new(BACK.x + tune.x, BACK.y + tune.y, BACK.z + tune.z))
        t:call("set_LocalRotation", Quaternion.new(table.unpack(BACK.q)))
    end
end
local function material(values)                          -- by variable name: a number or { r, g, b }
    local m = blade.mesh
    for i = 0, m:call("get_MaterialNum") - 1 do
        for k = 0, m:call("getMaterialVariableNum", i) - 1 do
            local x = values[tostring(m:call("getMaterialVariableName", i, k))]
            if type(x) == "table" then m:call("setMaterialFloat4", i, k, Vector4f.new(x[1], x[2], x[3], 1.0)) elseif x then m:call("setMaterialFloat", i, k, x) end
        end
    end
end
local function request(oem, go, id, rgb)                 -- container 1 of either object; rgb colours it (shared.tinted is read while it is made)
    local key = go:get_address(); local was = shared.tinted[key]; shared.tinted[key] = rgb or was
    local ok, c = pcall(oem.call, oem, "requestEffectFromFsm(System.UInt32, System.UInt32, System.Int32)", 1, id, -1); shared.tinted[key] = was
    if not ok then error(c) end
    if not c then error("effect " .. id .. " did not start") end
    return c:add_ref()
end
local function effect(id) return request(blade.oem, blade.go, id) end
local function text(x) return sdk.create_managed_string(x) end
local function add(to, like, id, path, e)                -- one more entry in an object's own effects, as a copy of one of the weapon's
    local data = to:call("getStandardData", 1, -1); if not data then error("no effect data") end
    local old = data:call("getElementFromID", id); local el = old
    if not el then
        local src = blade.oem:call("getStandardData", 1, -1):call("getElementFromID", like); if not src then error("no effect " .. like) end
        el = sdk.create_instance("via.effect.script.EPVStandardData.Element"):add_ref(); el:call(".ctor"); src:call("CopyTo", el)
        el:set_field("ID", id); el:call("setResourcesCount", 1); el:set_field("RelationType", 0); el:set_field("ParentDegree", 0); el:set_field("RelationChildId", -1)
    end
    el:call("setResources", 0, holder("via.effect.EffectResource", path))
    el:set_field("JointName", text(e.joint or "")); el:set_field("Offset", Vector3f.new(table.unpack(e.at)))
    if e.relation then el:set_field("RelationType", e.relation) end
    if e.floor then el:set_field("IsLanding", true); el:set_field("SearchTerrainDistance", e.floor) end
    if e.turn then el:set_field("Rotation", Vector3f.new(table.unpack(e.turn))); el:set_field("RotationOrder", 2) end
    if not old then data:get_field("Elements"):call("Add", el) end
end
local function addEffects()                              -- Vergil's attack motions name these; they live in his own effects
    add(blade.oem, LEVEL1, TRAIL, string.format(SLASH, blade.look[2], "10"), { at = { -0.04, 0.0, 0.0 }, turn = { 0.0, 3.7, 0.0 } })
    for _, e in pairs(THRUST) do add(blade.body, LEVEL1, e.id, string.format(SLASH, blade.look[2], e.file), { joint = "Null_Offset", at = e.at }) end
    if blade.hue then add(blade.body, LEVEL2, DUST, string.format(SLASH, blade.look[2], THRUST.wind.file), { joint = "Null_Offset", at = THRUST.wind.at }) end
    for _, e in ipairs({ GROUND.cut, GROUND.dust, GO }) do add(blade.body, PLAIN, e.id, e.path, e) end
end
local running = {}                                       -- some of them loop: told to end after a while
local function onV(id, life, rgb) running[#running + 1] = { request(blade.body, blade.vgo, id, rgb), time + life } end
local function sound(id, own)                            -- own: from V's container, else the weapon's
    local wc = component(own and blade.vgo or blade.go, "via.wwise.WwiseContainer"); if wc then wc:call("trigger(System.UInt32)", id) else error("no sound container") end
end
local function trail(on)
    if on and not blade.trail then blade.trail = effect(TRAIL)
    elseif not on and blade.trail then blade.trail:call("finishAll"); blade.trail = nil end
end
local function appear()
    local p, c, x = PARTICLES[tune.come] or PARTICLES[1], blade.glow.EmissiveColor_High, tune.shine; local id = SHOWN + tune.come
    add(blade.body, PLAIN, id, string.format("VFX/EffectEditer/EFD_Player/UBW_colou4/efd_03_%s.efx", p[2]), { joint = p[3] ~= "feet" and "Chest" or nil, at = { 0.0, 0.0, 0.0 } })
    onV(id, 0.6, { c[1] * x, c[2] * x, c[3] * x })
end
local function vanishing() local c = blade.glow.EmissiveColor_High; local m = math.max(c[1], c[2], c[3], 0.01); onV(GO.id, 0.6, { c[1] / m, c[2] / m, c[3] / m }) end
local letGo
local function remove()
    if not blade then return end
    if blade.away then try(function() letGo(getV(), 4.0) end) end                                           -- or his arm would stay where it is
    if blade.hue then shared.tinted[blade.hue] = nil end
    local go = blade.go; blade = nil; shared.mirage = false
    guarded("destroy", function() sdk.find_type_definition("via.GameObject"):get_method("destroy(via.GameObject)"):call(nil, go) end)
end
local function draw(v)
    local look = LOOKS[state.canes.colour] or LOOKS[1]; local prefab = load(look); if not prefab then L("the prefab is not loaded yet"); return end
    local body = v:call("get_GameObject"):call("get_Transform"); local go = prefab:call("instantiate(via.vec3)", body:call("get_Position")); if not go then error("no blade") end
    go = go:add_ref(); blade = { go = go, tr = go:call("get_Transform"), look = look, v = v:get_address(), vgo = v:call("get_GameObject"), born = time }
    local c = state.canes; local rgb = c.colour == CUSTOM and { c.r, c.g, c.b } or look.rgb
    if rgb then
        blade.hue = go:get_address(); shared.tinted[blade.hue] = rgb
        look = { look[1], look[2], { rgb[1] * 0.514, rgb[2] * 0.514, rgb[3] * 0.514 }, rgb }
    end
    blade.mesh, blade.oem = component(go, "via.render.Mesh"), component(go, "via.effect.script.ObjectEffectManager")
    blade.body = component(blade.vgo, "via.effect.script.ObjectEffectManager")
    blade.tr:call("set_Parent", body); place("back"); shared.mirage = true
    blade.glow = { EmissiveColor_Low = look[3], EmissiveColor_High = look[4] }
end
local function dressUp()                                 -- once its components are awake, a frame after it was made
    guarded("material", material, blade.glow); guarded("effect data", addEffects)
    guarded("aura", function() blade.aura = effect(AURA) end)
    if tune.flash then for _, id in ipairs(APPEAR) do guarded("appear " .. id, effect, id) end end
    guarded("appear", appear); guarded("sound", sound, CALLED, true)
end
local FADE, LINGER = 0.35, 1.2                           -- the mesh is gone after one, its effects after the other
local function vanish()
    if blade.going then return end
    blade.going = time; shared.mirage = false;
    guarded("trail", trail, false); if blade.aura then guarded("aura", blade.aura.call, blade.aura, "finishAll"); blade.aura = nil end
    guarded("vanish", vanishing); guarded("sound", sound, RETURNING, true)
end

-- 2) no: the missing bars of the DT gauge light up red, twice, with the menu's "no" sound. The inside of a bar is drawn by its state STAGE,
-- frame 0 to 100 = how full (that is how the game fills the one in progress); an empty bar is filled like that, coloured, and emptied again. It stays
-- in STAGE: its other state, DEFAULT, sets nothing, so the bar would stay full and grey.
-- A ColorScale over 1 glows. It must be set this late in the frame: earlier, the game sets its own again.
local hud, refused, lit = nil, nil, nil
local PULSE, GLOW = 0.45, 8.0                            -- seconds; how bright
local function fill(b, frame) b.n:call("set_PlayState", "STAGE"); b.n:call("set_PlayFrame", frame); b.n:call("set_Play", false) end
local function copy(c) local w = try(function() return c.w end); return w and Vector4f.new(c.x, c.y, c.z, w) or Vector3f.new(c.x, c.y, c.z) end
local function bars(red, over)
    if not lit then
        lit = {}
        for i = refused.from, DRAW / 1000 - 1 do
            local o, n = hud.g:get_field("c_DT_gauge"):call("get_Item", i), hud.g:get_field("c_gauge_in"):call("get_Item", i)
            lit[#lit + 1] = { i = i, o = o, n = n, scale = copy(o:call("get_ColorScale")), offset = copy(o:call("get_ColorOffset")), inner = copy(n:call("get_ColorScale")) }
        end
    end
    for _, b in ipairs(lit) do
        local s, off, a = b.scale, b.offset, b.inner
        if over then
            b.o:call("set_ColorScale", s); b.o:call("set_ColorOffset", off); b.n:call("set_ColorScale", a)
            local dt = getV():call("get_devilTriggerGauge") - b.i * 1000
            if dt < 1000 then fill(b, math.max(dt, 0) / 10) end                      -- one that got full meanwhile stays so
        else                                             -- red over what is really in it: the colour goes over to red and the rest fills up, then back. Never transparent
            local is = math.max(0, math.min(100, (getV():call("get_devilTriggerGauge") - b.i * 1000) / 10)); local rest = math.min(red / 0.35, 1.0)
            fill(b, is + (100 - is) * rest)
            local function toRed(c) return Vector4f.new(c.x + (GLOW - c.x) * red, c.y * (1 - red), c.z * (1 - red), c.w) end
            b.o:call("set_ColorScale", toRed(s)); b.n:call("set_ColorScale", toRed(a))
            b.o:call("set_ColorOffset", try(function() return off.w end) and Vector4f.new(off.x + red * 0.9, off.y, off.z, off.w) or Vector3f.new(off.x + red * 0.9, off.y, off.z))
        end
    end
    if over then lit = nil end
end
sdk.hook(sdk.find_type_definition("app.ui1016GUI"):get_method("doUpdate"), function(args)                   -- which HUD there is
    local at = sdk.to_int64(args[2]); if hud and hud.at == at then return end
    guarded("gauge", function() hud = { at = at, g = sdk.to_managed_object(args[2]):add_ref() }; lit = nil end)
end, function(r) return r end)
re.on_pre_application_entry("LateUpdateBehavior", function()
    if not refused or not hud then return end
    local age = time - refused.at; local over = age > 2 * PULSE
    if not guarded("bars", function() bars(math.sin(math.pi * age / PULSE) ^ 2, over); return true end) or over then refused, lit = nil, nil end
end)
local function refuse(dt)
    if lit then guarded("bars", bars, 0, true) end       -- pressed again meanwhile: from the start
    refused = { at = time, from = math.floor(dt / 1000) }
    sdk.find_type_definition("app.MenuSound"):get_method("triggerSystem(System.String)"):call(nil, SND_NO)
end

-- 3) the hits: Vergil's collider file as one more group of V's
local group = nil
local function colliders(v)                              -- the group's index, once the engine has it
    local rsc = v:call("get_cachedRequestSetCollider"); if not rsc then return nil end
    if not group or group.rsc ~= rsc:get_address() then
        local n = rsc:call("getRequestSetGroupsCount"); group = { rsc = rsc:get_address(), index = math.max(n - 1, 1) }
        if n < 2 then                                    -- two after a script reset: ours is still there
            local g = sdk.create_instance("via.physics.RequestSetCollider.RequestSetGroup"):add_ref(); group.g = g
            g:call("set_Resource", holder("via.physics.RequestSetColliderResource", RCOL)); rsc:call("setRequestSetGroupsCount", 2); rsc:call("setRequestSetGroups", 1, g)
        end
    end
    if not group.ready and try(rsc.call, rsc, "getRequestSetUserData(System.UInt32, System.UInt32)", group.index, 408) then group.ready = true end
    return group.ready and group.index or nil
end
local function strike(v, ids)
    local index = colliders(v); if not index then error("the colliders are not ready") end
    local hc = v:call("get_cachedHitController"); local own = hc:get_field("ColliderAssetIndex")
    hc:set_field("ColliderAssetIndex", index)
    local ok, e = pcall(function() for i = 3, #ids do hc:call("requestCollider", ids[i], nil) end end)
    hc:set_field("ColliderAssetIndex", own); if not ok then error(e) end
end
local playing = nil                                      -- the swing: { id, at = last frame, hits }
sdk.hook(sdk.find_type_definition("app.HitController"):get_method("damageProc"), function(args)
    if not playing then return end
    guarded("hit", function()
        local v = getV(); local di = sdk.to_managed_object(args[3]); local from = di:call("get_AttackHitController")
        if not v or not from or from:get_address() ~= v:call("get_cachedHitController"):get_address() then return end
        local dying = sdk.to_managed_object(args[2]):call("isStateDying")
        if dying then di:set_field("Damage", 0.0); di:set_field("DamageReaction", 0.0); di:set_field("DamageReactionSubBelowThreshold", 0.0) end
    end)
end, function(r) return r end)

-- 4) the swings
local function layer(v, i) return v:call("get_cachedMotion"):call("getLayer", i) end
local function arm(v)                                    -- the arm's layer, and whose motion is on it: "ours", "free", or nil for V's own (the book, a landing)
    local l = layer(v, ARM); local b, id = l:call("get_MotionBankID"), l:call("get_MotionID")
    return l, b == BANK and id > AWAY * 2 - 1 and "ours" or id == EMPTY and "free" or nil
end
local function away(v, swing, f)                         -- the left arm goes on with this swing on its own, if its layer is free
    local l, whose = arm(v); if not whose then return end
    local s = SWINGS[swing]; local from = s.all - EARLY
    l:call("changeMotion", BANK, swing + AWAY, math.max(f, from), f < from and 8.0 or 0.0, 2, 1); blade.away = swing
end
letGo = function(v, frames)
    local l, whose = arm(v); if whose == "ours" then l:call("changeMotion", 0, EMPTY, 0.0, frames, 2, 1) end
    blade.away = nil
end
local last, at = nil, 0.0                                -- V's motion and its frame one frame ago
local function height(v) return v:call("get_GameObject"):call("get_Transform"):call("get_Position").y end
local function next(v, was, b, id, f)                    -- the motion to put in the place of V's, and its blend
    if not blade or blade.going then return end
    if was == HELM or was == DROP then                   -- these two go on whatever he has pressed since
        if b == 0 and id == FALL then return DROP, 2.0 elseif b == 0 and id == LANDING then return LAND, 2.0 end
    end
    if b ~= SWING_BANK or not (id == SWING and (was ~= "swing" or f < at) or id == AIR and (was ~= "air" or f < at)) then return end
    if blade.leave or v:call("get_devilTriggerGauge") < KEEP or not shared.ready(v) then return end
    if id == AIR then return v:call("get_isLockOn") and v:call("get_padInput"):call("isBackInput", 45.0) and HELM or nil, 3.0 end
    if shared.weakenedNear(v) then return end
    local new = SWINGS[was] and SWINGS[was].next or FIRST; return new, new == FIRST and tune.blend or math.min(tune.blend, 4.0)
end
local function start(v, l, b, id, f)                     -- before the motion update: is V starting one of the motions that ours replace?
    local was = last; local new, blend = next(v, was, b, id, f)
    if new then
        l:call("changeMotion", BANK, new, 0.0, blend, 2, 1)
        b, id = l:call("get_MotionBankID"), l:call("get_MotionID"); playing = { id = new, at = -1.0 }
        if new == HELM then blade.from = height(v) elseif new == LAND then playing.high = blade.from - height(v) >= HIGH end
        if blade.away then guarded("arm", letGo, v, blend) end
        if SWINGS[was] then place("hand") end
        guarded("trail", trail, false)
    end
    last = b == BANK and id or b == SWING_BANK and (id == SWING and "swing" or id == AIR and "air") or "other"; at = f
end
local function rise(f)                                   -- his height at a frame of the wind-up
    for i = 2, #RISE do
        local a, e = RISE[i - 1], RISE[i]
        if f <= e[1] then local x = (f - a[1]) / (e[1] - a[1]); return a[2] + (e[2] - a[2]) * x * x * (3 - 2 * x) end
    end
    return RISE[#RISE][2]
end
local function fly(v, id, f)                             -- his speed in metres per frame, up is positive
    local up = id == HELM and rise(f + SWINGS[HELM].speed) - rise(f) or id == DROP and -math.min(FALLS[1] + FALLS[2] * f, FALLS[3]) or nil
    if not up then return end
    v:call("set_speedY", up + GRAVITY); v:call("set_inertiaVector", Vector3f.new(0, 0, 0))                  -- straight down, not on with the jump
end
local function follow(v)                                 -- after it: everything that goes by the frame
    local l = layer(v, 0); local b, id, f = l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame")
    if playing and (b ~= BANK or id ~= playing.id) then  -- cancelled, or over
        local old = playing; playing = nil; guarded("trail", trail, false)
        local air, speed = SWINGS[old.id].air, SWINGS[old.id].speed
        if speed and math.abs(l:call("get_Speed") - speed) < 0.01 then l:call("set_Speed", 1.0) end
        if blade and (air or v:call("get_isDamage") or last == "swing") then
            if blade.away then guarded("arm", letGo, v, 4.0) end
            place("back")
        elseif blade and blade.place == "hand" and not blade.away then
            guarded("arm", away, v, old.id, old.at); if not blade.away then place("back") end
        end
    end
    if playing and blade then
        local s, from = SWINGS[id], playing.at; playing.at = f
        if s.speed then l:call("set_Speed", s.speed) end
        if s.air then guarded("fly", fly, v, id, f) end
        if f >= s.back then if blade.place == "hand" then place("back") end elseif f >= s.hand and blade.place == "back" then place("hand") end
        local on = false; for _, t in ipairs(s.trail) do on = on or f >= t[1] and f <= t[2] end; guarded("trail", trail, on)
        for _, x in ipairs(s.fx or {}) do if from < x[1] and f >= x[1] then
            if THRUST[x[2]] then guarded(x[2], onV, THRUST[x[2]].id, 0.2, blade.hue and blade.glow.EmissiveColor_High); if x[2] == "wind" and blade.hue then guarded("dust", onV, DUST, 0.2) end else guarded(x[2], onV, GROUND[x[2]].id, 10.0) end
        end end
        if s.voice and from < s.voice and f >= s.voice then guarded("voice", sound, STRAIN, true) end
        for _, x in ipairs(s.sounds) do if from < x[1] and f >= x[1] then guarded("sound", sound, x[2]) end end
        for _, h in ipairs(playing.high and s.high or s.hits) do if f >= h[1] and f <= h[2] then guarded("strike", strike, v, h) end end
        if s.all and f >= s.all - EARLY and f < s.back and not blade.away then guarded("arm", away, v, id, f) end      -- the same pose on both layers: nothing to see when he walks
    elseif blade and blade.away then
        local s, a, whose = SWINGS[blade.away], arm(v)
        if whose ~= "ours" or v:call("get_isDamage") then letGo(v, 4.0); place("back")                      -- V needs the arm himself
        else
            local g = a:call("get_Frame")
            if g >= s.back and blade.place == "hand" then place("back") end
            if g >= s.stop then letGo(v, 10.0) end
        end
    end
end

-- 5) V's own that has to wait: Gambit while the blade is out (he throws the cane), by the switch his tutorial mission has for it; and in the
-- wind-up of Helm Breaker the finish that his cane attack in the air goes over to near a weakened enemy.
sdk.hook(sdk.find_type_definition("app.PlayerV.UserVariablesM04"):get_method("get_tutorialAirTrickDisable"), function() end, function(r) return shared.mirage and sdk.to_ptr(1) or r end)
sdk.hook(sdk.find_type_definition("app.fsm2.player.pl0200.VFinishAttackCondition"):get_method("evaluate"), function() end, function(r) return playing and playing.id == HELM and sdk.to_ptr(0) or r end)

-- 6) per frame
local pressed = 0
local function reset() remove(); playing, asked, last, group = nil, nil, nil, nil end
re.on_application_entry("UpdateBehavior", function()
    local v = try(getV); if not v then if blade or group then reset() end; return end
    if blade and blade.v ~= v:get_address() then reset() end
    if blade and not try(function() return blade.go:call("get_Valid") end) then blade = nil; shared.mirage = false; reset() end
    if try(function() return sdk.get_managed_singleton("app.GameManager"):call("get_isPause") end) == true
        or try(function() return v:call("get_GameObject"):call("get_UpdateSelf") end) == false then return end
    time = time + math.min(try(function() return v:call("get_deltaSec") end) or 0.0, 0.05)
    for i = #running, 1, -1 do if time > running[i][2] then local c = table.remove(running, i)[1]; try(c.call, c, "finishAll") end end
    if not tune.enabled then if blade then remove() end; return end
    guarded("load", load, LOOKS[state.canes.colour] or LOOKS[1]); guarded("colliders", colliders, v); guarded("bank", shared.ready, v)
    local pad = v:call("get_padInput"); local now = pad and pad:get_field("<padButton>k__BackingField") or 0; local new = now & ~pressed; pressed = now
    local dt = v:call("get_devilTriggerGauge")
    if new & RIGHT ~= 0 then
        if blade and not blade.going then blade.leave = nil
        elseif dt < DRAW then guarded("refuse", refuse, dt)
        else if blade then remove() end; guarded("draw", draw, v) end
    elseif new & LEFT ~= 0 and blade and not blade.going then blade.leave = true end
    if not blade then return end
    if not blade.dressed then if time > blade.born then blade.dressed = true; dressUp() end; return end
    if blade.going then
        local age = time - blade.going
        if age < FADE then guarded("fade", material, { DissolveTransparent = 1.1 * (1 - age / FADE), AlphaValue = 1.1 * (1 - age / FADE) }) else blade.mesh:call("set_DrawDefault", false) end
        if age > LINGER then remove() end
    elseif (blade.leave or dt < KEEP) and not playing and not blade.away then vanish() end
end)
re.on_pre_application_entry("UpdateMotion", function()
    local v = try(getV); if not v then last = nil; return end
    guarded("start", function() local l = layer(v, 0); start(v, l, l:call("get_MotionBankID"), l:call("get_MotionID"), l:call("get_Frame")) end)
end)
re.on_application_entry("UpdateMotion", function()
    if not blade and not playing then return end
    local v = try(getV); if v then guarded("follow", follow, v) end
end)
re.on_script_reset(function() pcall(remove) end)

return function()                                        -- the menu
    if not imgui.tree_node("Mirage Edge") then return end
    local changed = false
    local c, x = imgui.checkbox("Mirage Edge on D-pad right (three bars of DT), cane on D-pad left", tune.enabled); if c then tune.enabled = x; changed = true end
    imgui.text("Its colour is that of the summoned canes, from the next draw on.")
    c, x = imgui.slider_float("Blend into the first swing (frames)", tune.blend, 0.0, 12.0, "%.0f"); if c then tune.blend = x; changed = true end
    c, x = imgui.checkbox("Flash when it appears", tune.flash); if c then tune.flash = x; changed = true end
    local names = {}; for i, p in ipairs(PARTICLES) do names[i] = p[1] end
    imgui.text("Have the blade out: choosing plays it."); local again = imgui.button("Play"); imgui.same_line()
    local picked; picked, x = imgui.combo("Appears: particles", tune.come, names); if picked then tune.come = x; changed = true end
    c, x = imgui.slider_float("Appears: how bright", tune.shine, 0.1, 1.5, "%.2f"); if c then tune.shine = x; changed = true end
    if (picked or again) and blade and not blade.going then guarded("appear", appear) end
    for _, k in ipairs({ "x", "y", "z" }) do
        c, x = imgui.slider_float(({ x = "On his back: left/right", y = "On his back: up/down", z = "On his back: depth" })[k], tune[k], -0.3, 0.3, "%.3f")
        if c then tune[k] = x; changed = true; if blade and blade.place == "back" then guarded("place", place, "back") end end
    end
    if changed then save() end
    imgui.tree_pop()
end
