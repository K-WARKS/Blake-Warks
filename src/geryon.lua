-- TEMPORARY: the bare test for "Knightfall" (K, 2026-12-31 and 2027-01-01; docs/IDEAS.md, "Geryon Rider"). Geryon as an object of our own with his mesh, motions, cloth and fire, as the gallery's em5500_viewer.scn has him (there at a
-- scale of 0.287), and in his saddle the knight by the same recipe, with V's head if wanted. No enemies: nothing hits them, they hit nothing. Goes, or becomes the real thing.
local HORSE, KNIGHT, HEAD, CHAINS = "Character/Enemy/em5500/em5500", "Character/Enemy/em5501/em5501", "Character/Player/pl0200_V/", "Prefab/Menu/Gallery/Viewer/Chain/"
local FIRE = "VFX/EffectProvider/EPV_UI/EPV_Menu/EPV_Gallary/Viewer/Enemy/epv_em5500_gallery.pfb"                        -- "always on: mane, hooves"; starts by itself
local R = "via.render.MeshResource"; local M = "via.render.MeshMaterialResource"
local FILES = { horse = { R, HORSE .. ".mesh" }, horseSkin = { M, HORSE .. ".mdf2" }, horseMoves = { "via.motion.MotionBankResource", "Animation/Enemy/em5500/em5500_geryon.motbank" }, helpers = { "via.motion.JointConstraintsResource", HORSE .. "_subjoint.jcns" }, tail = { "via.motion.ChainResource", CHAINS .. "em5500_Viewer.chain" },
    knight = { R, KNIGHT .. ".mesh" }, knightSkin = { M, KNIGHT .. ".mdf2" }, knightMoves = { "via.motion.MotionBankResource", "Animation/Enemy/em5500/em5501/em5501_geryon_angelo_gabriello.motbank" }, mantle = { R, KNIGHT .. "_01.mesh" }, mantleSkin = { M, KNIGHT .. "_01.mdf2" }, mantleCloth = { "via.motion.ChainResource", CHAINS .. "em5501_01_Ride_Viewer.chain" },
    face = { R, HEAD .. "pl0200_01_head/pl0200_01.mesh" }, faceSkin = { M, HEAD .. "pl0200_01_head/pl0200_01.mdf2" }, hair = { R, HEAD .. "pl0200_03_hair/pl0200_03.mesh" }, hairSkin = { M, HEAD .. "pl0200_03_hair/pl0200_03.mdf2" }, lance = { R, "Character/Enemy/wpem5501_00/wpem5501_00.mesh" }, lanceSkin = { M, "Character/Enemy/wpem5501_00/wpem5501_00.mdf2" }, lanceMoves = { "via.motion.MotionBankResource", "Animation/Enemy/em5500/em5501_Weapon/em5501_geryon_weapon.motbank" },
    reinCloth = { "via.motion.ChainResource", CHAINS .. "em5500_00_Viewer.chain" }, reins = { R, HORSE .. "_00.mesh" }, reinsSkin = { M, HORSE .. "_00.mdf2" } }
-- Motions: bank, motion, frames. They go together as Capcom cut them (ger_links.py: under 1 degree at the seam), so a gait has its start and its stop, and a leap needs a run
local STAND = { 0, 1, 269 }
local GAITS = {                                          -- start, loop, the loop bent to the left and right (same pace; made for the tightest turn), stop; the radius of that turn at full size (ger_feet: where the hooves stand still)
    walk = { start = { 1, 1003, 86 }, loop = { 1, 1000, 169 }, left = { 1, 1001, 169 }, right = { 1, 1002, 169 }, stop = { 1, 1006, 83 }, tight = 5.7, way = 8.8 },
    canter = { start = { 1, 1013, 95 }, loop = { 1, 1010, 144 }, left = { 1, 1011, 144 }, right = { 1, 1012, 144 }, stop = { 1, 1018, 87 }, tight = 9.2, way = 27.82 },
    gallop = { start = { 20, 0, 86 }, loop = { 20, 22, 63 }, left = { 20, 23, 63 }, right = { 20, 24, 63 }, stop = { 1, 1018, 87 }, tight = 15.0, way = 20.0 } }
local MOVES = {                                          -- his, each with the knight's own beside it; run: only out of a gait; to: the gait whose stop or loop fits after it
    leap = { { { 1, 300, 97 } }, run = true, to = "canter" }, pounce = { { { 20, 20, 98 }, { 20, 20, 98 } }, run = true, to = "canter" }, kick = { { { 20, 45, 139 }, { 20, 45, 139 } }, to = "walk" },
    stamp = { { { 20, 90, 105 }, { 20, 90, 105 } }, { { 20, 94, 63 }, { 20, 94, 63 } }, { { 20, 92, 58 }, { 20, 92, 133 } } }, charge = { { { 20, 50, 133 }, { 20, 50, 133 } }, { { 20, 51, 63 }, { 20, 51, 62 } }, { { 20, 57, 187 }, { 20, 54, 187 } } } }
local BLOWS = { slash = { { 20, 40, 70 }, { 20, 43, 98 } }, back = { { 20, 41, 77 } }, cleave = { { 20, 12, 70 }, { 20, 14, 120 } }, thrust = { { 20, 9, 125 } } }      -- the knight's, at any gait
local SIT = { 0, 0, 190 }
local REST, ITS = { 20, 9999, 30 }, {}; for _, i in ipairs({ 0, 1, 2, 6, 12, 13, 14, 15, 20, 21, 40, 41, 42, 43, 50, 51, 54, 80, 81, 82, 92 }) do ITS[i] = true end      -- the weapon has motions of its own, by the numbers of the knight's; else it is at rest
local BUTTONS = { { "Stand", "gait" }, { "Walk", "gait", "walk" }, { "Canter", "gait", "canter" }, { "Gallop", "gait", "gallop" }, {}, { "Leap", "move", "leap" }, { "Leap and stab", "move", "pounce" }, { "Stamp", "move", "stamp" }, { "Lance charge", "move", "charge" }, { "Back kick", "move", "kick" }, {},
    { "Slash", "blow", "slash" }, { "Slash behind", "blow", "back" }, { "Cleave", "blow", "cleave" }, { "Thrust up", "blow", "thrust" } }
local RIDERS = { "Nobody", "The knight", "The knight with V's head" }
local WAIT, AGAIN, TRIES, EVERY = 45, 20, 30, 240        -- frames for the files to load; between two tries; tries; between two lines of the log
local SEAT = { 0.0, 0.6055, 0.0 }                        -- the rider's root on the horse's Stomach (idle against idle; the game: Em5501.JointRide)
local PIVOT, NECK = 1.3, 1.7467                          -- he turns about a point this far behind his root, between the hind hooves (full size); V's joint Head in his mesh
local HOOVES = { "L_MiddleF2", "R_MiddleF2", "L_Toe", "R_Toe" }
local o = { size = 0.50, pace = 1.25, radius = 10.0, rider = 3, down = 0.045, back = 0.015 }      -- 0.50: V's head with his hair as big as the knight's with helmet and horns, seen from the front (K; 0.46 by their height and 0.65 by the faces were too small and too big); down, back: metres by which V's head sits deeper in the collar
local held, him, man, job, said, fire = {}, nil, nil, nil, "", nil
local function L(fmt, ...) log.info(string.format("[UBW geryon] " .. fmt, ...)) end
local function soft(what, f, ...) local ok, x = pcall(f, ...); if not ok then L("%s: %s", what, tostring(x)) end; return ok and x end
local function holder(i)
    if not held[i] then local kind, path = FILES[i][1], FILES[i][2]; local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end; held[i] = r:add_ref():create_holder(kind .. "Holder"):add_ref() end
    return held[i]
end
local function valid(go) local ok, x = pcall(go.call, go, "get_Valid"); return ok and x == true end
local function destroy(go) if go and valid(go) then sdk.find_type_definition("via.GameObject"):get_method("destroy(via.GameObject)"):call(nil, go) end end
local function unseat() local x = man; man = nil; if x then for i = #x.all, 1, -1 do pcall(destroy, x.all[i].go) end end end
local function drop() unseat(); local x = him; him = nil; if x then pcall(destroy, x.go) end end
local function vec(x, y, z) return Vector3f.new(x, y, z) end
local function component(go, name) local c = go:call("createComponent(System.Type)", sdk.typeof(name)); if not c then error("no " .. name) end; return c:add_ref() end
local function body(name, mesh)                          -- an object with a mesh, not shown yet
    local go = sdk.find_type_definition("via.GameObject"):get_method("create(System.String)"):call(nil, sdk.create_managed_string(name)); if not go then error("no object") end; go = go:add_ref()
    local m = component(go, "via.render.Mesh"); m:call("set_DrawDefault", false); m:call("setMesh", holder(mesh)); m:call("set_Material", holder(mesh .. "Skin")); return { go = go, mesh = m, tr = go:call("get_Transform"):add_ref() }
end
local function moving(x, bank, layers, root)             -- and motions; setLayerCount makes empty places only
    local m = component(x.go, "via.motion.Motion"); x.motion, x.layers = m, {}; m:call("set_MotionBankAsset", holder(bank)); m:call("setLayerCount", layers)
    for i = 1, layers do local l = m:call("getLayer", i - 1); if not l then l = sdk.create_instance("via.motion.TreeLayer"):add_ref(); m:call("setLayer", i - 1, l) end; x.layers[i] = l end
    m:call("set_RootMotion", root)                       -- 2: the engine takes the way out of the motion, at our scale and through every blend (measured, v0.81.0); 0: no way, no height
end
local function cloth(x, chain)                            -- timing 4 (Last): as the gallery has it, after a script's last word on the joints
    soft("cloth", function() local c = component(x.go, "via.motion.Chain"); L("CHECK cloth %s: timing was %s", chain, tostring(c:call("get_UpdateTiming"))); c:call("set_UpdateTiming", 4); c:call("set_ChainAsset", holder(chain)); x.cloth = c end)
end
local function settle(x) if x.cloth then soft("settle", x.cloth.call, x.cloth, "restart") end end
local function turned(a) return Quaternion.new(math.cos(a / 2), 0.0, math.sin(a / 2), 0.0) end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function change(l, m, blend, at, loop, speed) l:call("changeMotion", m[1], m[2], at or 0.0, blend, 2, 1); l:call("set_WrapMode", loop and 2 or 1); l:call("set_Speed", speed or o.pace) end
local function at_end(l, m) return l:call("get_MotionBankID") == m[1] and l:call("get_MotionID") == m[2] and l:call("get_Frame") >= m[3] - 1.0 end
local function make(v)
    local x = body("UBW_Geryon", "horse"); him = x; x.age = 0; moving(x, "horseMoves", 2, 2); x.layers[2]:call("set_BlendMode", 0); x.layers[2]:call("set_BlendRate", 0.0)
    soft("helper joints", function()
        local c = component(x.go, "via.motion.JointConstraints"); c:call("setLayerCount", 1); local y = c:call("getLayer", 0); if not y then y = sdk.create_instance("via.motion.JointConstraintsLayer"):add_ref(); c:call("setLayer", 0, y) end; y:call("set_JointConstraintsAsset", holder("helpers"))
    end)
    cloth(x, "tail")
    local t = v:call("get_GameObject"):call("get_Transform"); local p, z = t:call("get_Position"), t:call("get_AxisZ"); x.x, x.y, x.z, x.a = p.x + z.x * o.radius, p.y, p.z + z.z * o.radius, math.atan(z.x, z.z) + math.pi / 2; x.c = { p.x, p.z }
end
local function put() local h = him; h.tr:call("set_Position", vec(h.x, h.y, h.z)); h.tr:call("set_Rotation", turned(h.a)); h.tr:call("set_LocalScale", vec(o.size, o.size, o.size)) end
local function sit(m, blend, loop) if man and man.ready then man.now = m; man.loop = loop; change(man.layers[1], m, blend, 0.0, loop); local w = man.lance; if w then local own = m[1] == 20 and ITS[m[2]]; if own or w.now ~= REST then w.now = own and m or REST; change(w.layers[1], w.now, blend, 0.0, not own) end end end end
local function child(x, parent, name, p, s) x.tr:call("set_Parent", parent); x.tr:call("set_ParentJoint", name); x.tr:call("set_LocalPosition", vec(p[1], p[2], p[3])); x.tr:call("set_LocalRotation", Quaternion.new(1.0, 0.0, 0.0, 0.0)); x.tr:call("set_LocalScale", vec(s, s, s)) end
-- His fire, the lightning on the weapon and the mantle's are one container on the horse; the last two go to the objects below him with these numbers (without them: to the ground under him, K, v0.83.0)
local function marked(x, id) soft("mark", function() component(x.go, "via.relib.effect.behavior.ReLibEPVStandardChild"):set_field("RelationChildId", id) end) end
local function mount()                                   -- the knight's own root is always in the saddle (root motion 0), whatever height his motion gives it
    local x = body("UBW_Knight", "knight"); x.all, x.age, x.kind = { x }, 0, o.rider; man = x; moving(x, "knightMoves", 1, 0); child(x, him.tr, "Stomach", SEAT, 1.0)
    local function more(key, f) local b = soft(key, function() local b = body("UBW_Knight_" .. key, key); x.all[#x.all + 1] = b; f(b); return b end); x[key] = b or nil end
    more("mantle", function(b) component(b.go, "via.motion.Motion"); b.tr:call("set_Parent", x.tr); b.tr:call("set_SameJointsConstraint", true); cloth(b, "mantleCloth"); marked(b, 1) end)
    more("lance", function(b) moving(b, "lanceMoves", 1, 0); child(b, x.tr, "R_WeaponHand", { 0.0, 0.0, 0.0 }, 1.0); marked(b, 0) end)
    -- The reins are the knight's child, as in the game: he has their far ends as joints in his left hand, and their cloth looks for its shapes two parents up, so on the horse's neck (chain file, 0x5c). On the horse himself it found none, and the ends hung on themselves (K, v0.84.0: "flopping around wildly")
    more("reins", function(b) component(b.go, "via.motion.Motion"); b.tr:call("set_Parent", x.tr); b.tr:call("set_SameJointsConstraint", true); cloth(b, "reinCloth") end)
    if o.rider == 3 then more("face", function() end); more("hair", function() end) end
end
local function rider()                                   -- made, looked at, shown
    if o.rider == 1 or not him.now then return end; if not man then if (him.seats or 0) < TRIES then him.seats = (him.seats or 0) + 1; mount() end; return end
    local x = man; x.age = x.age + 1; if x.ready or x.age < AGAIN then return end
    local full = x.motion:call("hasMotion(System.UInt32, System.UInt32)", 20, 40); for _, b in ipairs(x.all) do full = full and b.mesh:call("get_MaterialNum") > 0 end
    if not full then if him.seats >= TRIES then L("CHECK the rider doesn't load") end; unseat(); return end
    x.ready = true; for _, b in ipairs(x.all) do b.mesh:call("set_DrawDefault", true); settle(b) end; L("CHECK rider %d made at try %d, %d parts", x.kind, him.seats, #x.all); him.seats = 0; sit(SIT, 0.0, true)
end
local function play(m, blend, gait, loop)                -- the horse: one motion; gait: its bent sister goes along in layer 2, as strong as the turn
    local h = him; h.now, h.gait, h.looping = m, gait, loop; change(h.layers[1], m, blend, 0.0, loop); h.side = nil
    h.stat = { f = 0, way = 0.0, slide = 0.0, n = 0, bend = 0.0 }; h.low = {}
end
local function gait(name, from, blend) if name then play(from and GAITS[name].loop or GAITS[name].start, blend or 14.0, name, from) else play(STAND, blend or 14.0, nil, true) end end
local function begin(name)
    local h, m = him, MOVES[name]; if m.run and not h.gait then h.move, h.part = { name = name, parts = { { GAITS.canter.start }, m[1] }, to = m.to }, 0 else h.move, h.part = { name = name, parts = m, to = m.to }, 0 end; L("CHECK move %s, out of %s", name, h.gait or "the stand")
end
local function next_part()                               -- of a move, or what comes after it
    local h = him; h.part = h.part + 1; local p = h.move.parts[h.part]
    if p then play(p[1], h.part == 1 and 14.0 or 6.0); if p[2] then h.blow = nil; sit(p[2], h.part == 1 and 14.0 or 6.0) end; return end
    local to = h.move.to; h.move = nil
    if h.later then local n = h.later; h.later = nil; h.gait = to; begin(n); next_part()
    elseif h.want then gait(h.want, to ~= nil) elseif to then play(GAITS[to].stop, 14.0) else gait(nil) end
end
local function press(kind, name)
    local h = him; L("CHECK button %s %s, he is at %s/%s%s", kind, tostring(name), h.now[1], h.now[2], h.move and " in " .. h.move.name or "")
    if kind == "gait" then h.want = name; local v = getV(); local p = v:call("get_GameObject"):call("get_Transform"):call("get_Position"); h.c = { p.x, p.z } elseif kind == "move" then h.later = name else h.blow, h.blown = BLOWS[name], 0 end
end
local function horse()                                   -- what he does next
    local h = him; local l = h.layers[1]
    if h.move then if at_end(l, h.now) then next_part() end; return end
    if h.later and (h.looping or at_end(l, h.now)) then local n = h.later; h.later = nil; begin(n); next_part(); return end
    if h.looping then if h.want ~= h.gait then if not h.gait then gait(h.want) elseif h.want then gait(h.want, true, 20.0) else play(GAITS[h.gait].stop, 14.0) end end
    elseif at_end(l, h.now) then if h.gait and h.want then gait(h.want, true, h.want == h.gait and 6.0 or 20.0) elseif h.gait then play(GAITS[h.gait].stop, 14.0) elseif h.want then gait(h.want) else gait(nil, nil, 6.0) end end
end
local function knight()
    local x = man; if not x or not x.ready then return end; local l = x.layers[1]
    if him.blow and not (him.move and him.move.parts[him.part] and him.move.parts[him.part][2]) then
        if him.blown == 0 or at_end(l, x.now) then him.blown = him.blown + 1; local m = him.blow[him.blown]; if m then sit(m, him.blown == 1 and 10.0 or 4.0) else him.blow = nil; sit(SIT, 10.0, true) end end
    elseif not x.loop and at_end(l, x.now) and not (him.move and him.move.parts[him.part + 1] and him.move.parts[him.part + 1][2]) then sit(SIT, 10.0, true) end
end
local function steer(d)                                  -- round the place where V stood: along the circle, in towards it from outside; he turns about his hind hooves. Gives the curve as part of his tightest turn
    local h = him; local g = GAITS[h.gait]; local most, r = 1.0 / (g.tight * o.size), o.radius; local ux, uz = h.x - h.c[1], h.z - h.c[2]
    local off = math.sqrt(ux * ux + uz * uz) - r; local aim = math.atan(uz, -ux) + math.max(-1.2, math.min(1.2, off * 0.25)); local k = math.max(-most, math.min(most, 1.0 / r + wrap(aim - h.a) * 0.5))
    h.k = (h.k or 0.0) + (k - (h.k or 0.0)) * math.min(1.0, d / (1.5 * o.size)); local b = PIVOT * o.size; local px, pz = h.x - b * math.sin(h.a), h.z - b * math.cos(h.a); h.a = h.a + h.k * d; h.x, h.z = px + b * math.sin(h.a), pz + b * math.cos(h.a); return h.k / most
end
local function bend(w)                                   -- layer 2
    local h = him; local l, two = h.layers[1], h.layers[2]; h.w = h.w or 0.0; local to = 0.0
    if h.gait and h.looping then
        local side = w < 0.0 and "right" or "left"; if h.side ~= side and (h.side == nil or h.w < 0.05) then h.side = side; change(two, GAITS[h.gait][side], h.w > 0.05 and 14.0 or 0.0, l:call("get_Frame"), true) end; if h.side == side then to = math.abs(w) end
        local a, b, n = l:call("get_Frame"), two:call("get_Frame"), h.now[3]; if h.side and l:call("get_MotionID") == h.now[2] and math.abs((a - b + n / 2) % n - n / 2) > 0.6 then two:call("set_Frame", a) end; two:call("set_Speed", o.pace)
    end
    h.w = math.max(0.0, math.min(1.0, h.w + math.max(-0.05, math.min(0.05, to - h.w)))); two:call("set_BlendRate", h.w)
end
local function hooves(d)                                 -- what a camera can't show: how fast the hooves on the ground move (the joints are where the last picture had them)
    local h, s = him, him.stat; h.was = h.was or {}
    for _, n in ipairs(HOOVES) do
        local j = h.tr:call("getJointByName", n); if j then
            local p, w = j:call("get_Position"), h.was[n]; local y = p.y - h.y; h.low[n] = math.min(h.low[n] or 9.0, y)
            if w and s.f > 30 and y < h.low[n] + 0.02 and w[2] < h.low[n] + 0.02 then s.slide, s.n = s.slide + math.sqrt((p.x - w[1]) ^ 2 + (p.z - w[3]) ^ 2), s.n + 1 end; h.was[n] = { p.x, y, p.z }
        end
    end
    s.f = s.f + 1; if s.f > 30 then s.way = s.way + d; s.bend = s.bend + h.w; local f = h.layers[1]:call("get_Frame"); if s.last then s.frames = (s.frames or 0.0) + (f - s.last) % h.now[3] end; s.last = f end
    if s.f == EVERY + 30 and h.looping then
        local g = GAITS[h.gait or ""]; L("CHECK %s: way %.2f m, the motion's %.2f; hooves on the ground slide %.2f cm a frame (%d seen), he goes %.2f; bent %.2f; %.1f m from the middle", h.gait or "stand", s.way, g and g.way * (s.frames or 0.0) / h.now[3] * o.size or 0.0, s.n > 0 and 100 * s.slide / s.n or -1.0, s.n, 100 * s.way / EVERY, s.bend / EVERY, math.sqrt((h.x - h.c[1]) ^ 2 + (h.z - h.c[2]) ^ 2)); s.f = EVERY + 31
    end
end
local function burn()
    if not fire then fire = sdk.create_instance("via.Prefab"):add_ref(); fire:call(".ctor"); fire:call("set_Path", FIRE); fire:call("set_Standby", true) end
    local c = component(him.go, "via.effect.script.ObjectEffectManager"); c:set_field("DataContainer", fire); him.fx = c
end
local function step()
    local v = getV(); if not v or not valid(v:call("get_GameObject")) then drop(); job = nil; return end
    if job then
        job.f = job.f + 1; if job.f == 1 then for i in pairs(FILES) do soft(i, holder, i) end end
        if job.f >= WAIT and not him then make(v); job.n = (job.n or 0) + 1; put() end
        if him then
            him.age = him.age + 1; put(); if him.age < AGAIN then return end
            if him.mesh:call("get_MaterialNum") > 0 and him.motion:call("hasMotion(System.UInt32, System.UInt32)", 1, 1010) then L("CHECK made at try %d", job.n); job = nil; said = "he is here"; play(STAND, 0.0, nil, true); him.mesh:call("set_DrawDefault", true)
            elseif job.n >= TRIES then L("CHECK given up"); said = "he doesn't load, see the log"; drop(); job = nil else drop(); job.f = WAIT - 1 end
        end
        return
    end
    if not him then return end; if not valid(him.go) then him = nil; unseat(); return end
    local h = him; local p, q = h.tr:call("get_Position"), h.tr:call("get_Rotation"); local d = (p.x - h.x) * math.sin(h.a) + (p.z - h.z) * math.cos(h.a); if math.abs(d) > 2.0 then d = 0.0 else h.x, h.z, h.a = p.x, p.z, 2 * math.atan(q.y, q.w) end      -- the engine has moved and turned him
    soft("hooves", hooves, d); horse(); h.layers[1]:call("set_Speed", o.pace); local w = 0.0; if h.gait and h.looping then w = steer(d) else h.k = 0.0 end; bend(w); put(); soft("rider", rider); if not h.fx and (o.rider == 1 or man and man.ready or (h.seats or 0) >= TRIES) then h.fx = true; soft("fire", burn) end; knight(); if man and man.ready then man.layers[1]:call("set_Speed", o.pace); if man.lance then man.lance.layers[1]:call("set_Speed", o.pace) end end
end
local function guarded(f) local ok, e = pcall(f); if not ok then L("error: %s", tostring(e)); said, job = "error, see the log", nil; pcall(drop) end end
re.on_pre_application_entry("UpdateBehavior", function() if job or him then guarded(step) end end)
local function head()                                    -- V's head on the knight's neck: his own shrinks away into the collar
    local x = man; local j = x.tr:call("getJointByName", "Head"); if not j then return end; local p, q = j:call("get_Position"), j:call("get_Rotation"); j:call("set_LocalScale", vec(0.001, 0.001, 0.001))
    local y, z = -(NECK + o.down), 0.0025 - o.back; local at = vec(p.x + 2 * (q.x * q.y - q.w * q.z) * y + 2 * (q.x * q.z + q.w * q.y) * z, p.y + (1 - 2 * (q.x * q.x + q.z * q.z)) * y + 2 * (q.y * q.z - q.w * q.x) * z, p.z + 2 * (q.y * q.z + q.w * q.x) * y + (1 - 2 * (q.x * q.x + q.y * q.y)) * z)
    for _, b in ipairs({ x.face, x.hair }) do b.tr:call("set_Position", at); b.tr:call("set_Rotation", q) end
end
local function reins()                                   -- their near ends to the bit in the horse's mouth, as the game does it (app.GalleryAngeloRide.lateUpdate)
    for _, n in ipairs({ "L_Rein_00_const", "R_Rein_00_const" }) do local bit, j = him.tr:call("getJointByName", n), man.reins.tr:call("getJointByName", n); if bit and j then j:call("set_Position", bit:call("get_Position")); j:call("set_Rotation", bit:call("get_Rotation")) end end
end
re.on_application_entry("LateUpdateBehavior", function()
    local x = man; if not x or not x.ready or not him or not valid(x.go) then return end
    if x.reins then soft("reins", reins) end; if x.kind == 3 and x.face and x.hair then soft("head", head) end
end)
re.on_script_reset(function() pcall(drop) end)
return function()
    if not imgui.tree_node("Geryon (test)") then return end
    if imgui.button(him and "Send him away" or "Put Geryon here") and not job then if him then drop(); said = "" else job, said = { f = 0 }, "loading" end end; imgui.same_line(); imgui.text(said)
    local c, x = imgui.combo("Rider", o.rider, RIDERS); if c then o.rider = x; if him then drop(); job, said = { f = WAIT - 1 }, "loading" end end
    if him and him.now then local first = true; for _, b in ipairs(BUTTONS) do if not b[1] then first = true else if not first then imgui.same_line() end; first = false; if imgui.button(b[1]) then soft("button", press, b[2], b[3]) end end end end
    c, x = imgui.slider_float("Pace", o.pace, 0.8, 2.2, "%.2f"); if c then o.pace = x end; c, x = imgui.slider_float("Circle (metres)", o.radius, 6.0, 20.0, "%.1f"); if c then o.radius = x end
    c, x = imgui.slider_float("Size (send him away and back)", o.size, 0.40, 0.90, "%.2f"); if c then o.size = x end
    c, x = imgui.slider_float("V's head: deeper", o.down, -0.05, 0.15, "%.3f"); if c then o.down = x end; c, x = imgui.slider_float("V's head: further back", o.back, -0.10, 0.10, "%.3f"); if c then o.back = x end
    imgui.tree_pop()
end
