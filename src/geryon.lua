-- TEMPORARY: can Geryon be had without his boss? (K, 2026-12-31; docs/IDEAS.md, "Geryon Rider".) An object of our own with his mesh, his motions and his cloth, as the gallery's em5500_viewer.scn has it,
-- there at a scale of 0.287. No enemy: nothing hits it, it hits nothing. Goes, or becomes the real thing.
local HORSE, CHAINS = "Character/Enemy/em5500/em5500", "Prefab/Menu/Gallery/Viewer/Chain/em5500"
local FILES = { { "via.render.MeshResource", HORSE .. ".mesh" }, { "via.render.MeshMaterialResource", HORSE .. ".mdf2" }, { "via.render.MeshResource", HORSE .. "_00.mesh" }, { "via.render.MeshMaterialResource", HORSE .. "_00.mdf2" }, { "via.motion.MotionBankResource", "Animation/Enemy/em5500/em5500_geryon.motbank" },
    { "via.motion.JointConstraintsResource", HORSE .. "_subjoint.jcns", true }, { "via.motion.ChainResource", CHAINS .. "_Viewer.chain", true }, { "via.motion.ChainResource", CHAINS .. "_00_Viewer.chain", true } }      -- true: he stands without it, too
-- What he does: bank, motion, frames, metres on at his full size (a number: evenly; a list: every 7 frames), round V or not, what comes after it. The _L motions are the plain gaits with his body bent to the left
local ACTS = { { "Stands", 0, 1, 269, 0 }, { "Walks", 1, 1001, 169, 8.8, round = true }, { "Canters", 1, 1011, 144, 27.82, round = true }, { "Gallops", 20, 23, 63, 20.0, round = true },
    { "Leaps", 1, 300, 97, { 0, 1.52, 3.03, 4.41, 5.78, 7.39, 9.14, 10.63, 12.11, 13.38, 14.98, 16.83, 18.67, 20.3, 21.48 }, once = true },
    { "Rears up and stamps", 20, 90, 105, { 0, 0.03, 0.18, 0.38, 0.48, 0.44, 0.33, 0.19, 0.03, -0.15, -0.33, -0.5, -0.64, -0.77, -0.93, -1.03 }, once = true, next = 7 }, { "", 20, 92, 58, { 0, -0.08, -0.19, -0.32, -0.46, -0.6, -0.72, -0.81, -0.83, -0.84 }, once = true },
    { "Kicks backwards", 20, 45, 139, { 0, -0.07, -0.15, -0.2, -0.22, -0.28, -0.49, -0.67, -1.01, -1.34, -1.56, -1.47, -1.39, -1.1, -0.79, -0.37, 0.22, 0.93, 1.62, 2.42, 3.11 }, once = true } }
local SHOWN = { 1, 2, 3, 4, 5, 6, 8 }                    -- the ones with a button
local WAIT, AGAIN, TRIES = 45, 20, 30                    -- frames for the files to load; between two tries; tries
local o = { size = 0.42, pace = 1.5, radius = 8.0, extra = false }
local held, him, job, said, frames = {}, nil, nil, "", 0
local function L(fmt, ...) log.info(string.format("[UBW geryon] " .. fmt, ...)) end
local function soft(what, f, ...) local ok, x = pcall(f, ...); if not ok then L("%s: %s", what, tostring(x)) end; return ok and x end
local function holder(i)
    local kind, path = FILES[i][1], FILES[i][2]
    if not held[i] then local r = sdk.create_resource(kind, path); if not r then error("file not found: " .. path) end; held[i] = r:add_ref():create_holder(kind .. "Holder"):add_ref() end
    return held[i]
end
local function valid(go) local ok, x = pcall(go.call, go, "get_Valid"); return ok and x == true end
local function destroy(go) if go and valid(go) then sdk.find_type_definition("via.GameObject"):get_method("destroy(via.GameObject)"):call(nil, go) end end
local function drop() local x = him; him = nil; if x then pcall(destroy, x.reins); pcall(destroy, x.go) end end
local function component(go, name) local c = go:call("createComponent(System.Type)", sdk.typeof(name)); if not c then error("no " .. name) end; return c:add_ref() end
local function body(name, mesh, skin)
    local go = sdk.find_type_definition("via.GameObject"):get_method("create(System.String)"):call(nil, sdk.create_managed_string(name)); if not go then error("no object") end; go = go:add_ref()
    local m = component(go, "via.render.Mesh"); m:call("set_DrawDefault", false); m:call("setMesh", holder(mesh)); m:call("set_Material", holder(skin)); return go, m
end
local function cloth(go, i) local c = component(go, "via.motion.Chain"); c:call("set_ChainAsset", holder(i)); return c end
local function make()
    local go, mesh = body("UBW_Geryon", 1, 2); him = { go = go, mesh = mesh, age = 0, tr = go:call("get_Transform"):add_ref() }
    local m = component(go, "via.motion.Motion"); him.motion = m; m:call("set_MotionBankAsset", holder(5)); m:call("setLayerCount", 1)
    local l = m:call("getLayer", 0); if not l then l = sdk.create_instance("via.motion.TreeLayer"):add_ref(); m:call("setLayer", 0, l); him.own = true end
    if o.extra then soft("helper joints", function()
        local c = component(go, "via.motion.JointConstraints"); c:call("setLayerCount", 1); local x = c:call("getLayer", 0); if not x then x = sdk.create_instance("via.motion.JointConstraintsLayer"):add_ref(); c:call("setLayer", 0, x) end; x:call("set_JointConstraintsAsset", holder(6)); him.helps = true
    end) end
    soft("reins", function()                             -- mane, reins and saddle: a mesh of its own on his joints
        him.reins, him.straps = body("UBW_Geryon_00", 3, 4); component(him.reins, "via.motion.Motion"); local t = him.reins:call("get_Transform"); t:call("set_Parent", him.tr); t:call("set_SameJointsConstraint", true)
    end)
    if o.extra then soft("cloth", function() cloth(go, 7); if him.reins then cloth(him.reins, 8) end; him.flows = true end) end
end
local function layer() return him.motion:call("getLayer", 0) end
local function joint(name) local j = him.tr:call("getJointByName", name); return j and j:call("get_Position") end
local function play(i, blend)
    local a, l = ACTS[i], layer(); l:call("changeMotion", a[2], a[3], 0.0, blend or 20.0, 2, 1); l:call("set_WrapMode", a.once and 1 or 2); l:call("set_Speed", o.pace)      -- 1 once, 2 loop
    him.act, him.frame = i, 0.0
end
local function way(a, f)                                 -- metres on at frame f, his full size
    local w = a[5]; if type(w) == "number" then return w * f / a[4] end
    local n = math.min(math.floor(f / 7.0), #w - 2); local x, y = n * 7.0, math.min((n + 1) * 7.0, a[4]); local r = math.max(0.0, math.min(1.0, (f - x) / (y - x))); return w[n + 1] + (w[n + 2] - w[n + 1]) * r
end
local function put()
    local h = him; h.tr:call("set_Position", Vector3f.new(h.x, h.y, h.z)); h.tr:call("set_Rotation", Quaternion.new(math.cos(h.a / 2), 0.0, math.sin(h.a / 2), 0.0)); h.tr:call("set_LocalScale", Vector3f.new(o.size, o.size, o.size))
end
-- How the engine takes the way that is in the motion (RootMotion 0 to 4) is not known for an object without a character: he canters unseen, 24 frames in each. Wanted: he stays where he is put and so does his joint "root"; then the way is ours, at any size and pace
local function probe()
    local h, p = him, him.probe; p.t = p.t + 1
    if p.t == 1 then h.motion:call("set_RootMotion", p.mode); put(); layer():call("changeMotion", 1, 1010, 0.0, 0.0, 2, 1); layer():call("set_Speed", 1.0)
    elseif p.t == 5 then p.f, p.p = layer():call("get_Frame"), h.tr:call("get_Position"); p.p = { p.p.x, p.p.z }
    elseif p.t == 29 then
        local q, r, f = h.tr:call("get_Position"), joint("root"), layer():call("get_Frame"); local toe, head = joint("L_Toe"), joint("Head")
        local moved, off = math.sqrt((q.x - p.p[1]) ^ 2 + (q.z - p.p[2]) ^ 2), r and math.sqrt((r.x - q.x) ^ 2 + (r.z - q.z) ^ 2) or -1.0
        L("CHECK root mode %d: %.1f frames, object moved %.2f m, joint root %.2f m off it (the motion: %.2f m at size 1); toe %.2f, head %.2f m up", p.mode, f - p.f, moved, off, 27.82 * (f - p.f) / 144.0, toe and toe.y - h.y or -1.0, head and head.y - h.y or -1.0)
        if f - p.f > 1.0 and off >= 0.0 and off < 0.05 and (not p.best or moved < p.best[2] - 0.02) then p.best = { p.mode, moved } end
        p.mode, p.t = p.mode + 1, 0
        if p.mode > 4 then
            local b = p.best; L("CHECK taken: %s", b and b[1] or "none fits, 2 as in the gallery"); h.motion:call("set_RootMotion", b and b[1] or 2); h.probe = nil; said = b and "he is here" or "here, but his way is not ours yet"; play(1, 0.0); h.mesh:call("set_DrawDefault", true); if h.straps then h.straps:call("set_DrawDefault", true) end
        end
    end
end
local function round_v(a) return a and a.round end
local function start(i)
    local was = ACTS[him.act]; play(i); local a = ACTS[i]; if a.round and not round_v(was) then him.c = { him.x + o.radius * math.cos(him.a), him.z - o.radius * math.sin(him.a) }; him.r = o.radius end      -- the circle lies to his left
end
local function step()
    local v = getV(); if not v or not valid(v:call("get_GameObject")) then drop(); job = nil; return end
    if job then
        job.f = job.f + 1; if job.f == 1 then for i, x in ipairs(FILES) do if x[3] then soft(x[2], holder, i) else holder(i) end end end
        if job.f >= WAIT and not him then make(); job.n = (job.n or 0) + 1; local t = v:call("get_GameObject"):call("get_Transform"); local p, z = t:call("get_Position"), t:call("get_AxisZ"); him.x, him.y, him.z, him.a = p.x + z.x * o.radius, p.y, p.z + z.z * o.radius, math.atan(z.x, z.z) + math.pi / 2; put(); him.a0 = him.a end
        if him then
            him.age = him.age + 1; put()
            if him.age >= AGAIN then
                local n, has, two = him.mesh:call("get_MaterialNum"), him.motion:call("hasMotion(System.UInt32, System.UInt32)", 1, 1010), him.straps and him.straps:call("get_MaterialNum") or -1
                if n > 0 and has and two ~= 0 then L("CHECK made at try %d: materials %d and %d, layer %s, helper joints %s, cloth %s", job.n, n, two, him.own and "ours" or "its own", tostring(him.helps), tostring(him.flows)); job = nil; him.probe = { mode = 0, t = 0 }; said = "trying his way ..."
                elseif job.n >= TRIES then L("CHECK given up: materials %d and %d, motions %s", n, two, tostring(has)); said = "he doesn't load, see the log"; drop(); job = nil else drop(); job.f = WAIT - 1 end
            end
        end
        return
    end
    if not him then return end; if not valid(him.go) then him = nil; return end
    if him.probe then probe(); return end
    local h = him; local a, l = ACTS[h.act], layer(); local f = l:call("get_Frame"); l:call("set_Speed", o.pace)
    if l:call("get_MotionBankID") ~= a[2] or l:call("get_MotionID") ~= a[3] then put(); return end      -- not begun yet: its frame is still the one before's
    local on = f - h.frame; if on < 0.0 and not a.once then on = on + a[4] end; local d = way(a, f) - way(a, h.frame); if f < h.frame and not a.once then d = d + way(a, a[4]) end
    if on < 0.0 or on > 15.0 then d = 0.0 end; d = d * o.size          -- a jump is no step
    if on == 0.0 and not a.once and f >= a[4] - 1.0 then h.stuck = (h.stuck or 0) + 1; if h.stuck == 5 then L("CHECK %s: the loop stands at its end, begun again", a[1]); play(h.act, 0.0); h.stuck = 0 end else h.stuck = 0 end; if on ~= 0.0 then h.frame = f end
    if a.round then h.a = h.a + d / h.r; h.x, h.z = h.c[1] - h.r * math.cos(h.a), h.c[2] + h.r * math.sin(h.a) else h.x, h.z = h.x + d * math.sin(h.a), h.z + d * math.cos(h.a) end
    put(); frames = frames + 1
    if frames % 120 == 0 then local r, t = joint("root"), joint("L_Toe"); if r then L("CHECK %s: frame %.0f, root %.2f m off, toe %.2f up", a[1], f, math.sqrt((r.x - h.x) ^ 2 + (r.z - h.z) ^ 2), t and t.y - h.y or -1.0) end end
    if a.once and f >= a[4] - 1.0 then play(a.next or 1, a.next and 6.0 or 20.0) end
end
re.on_pre_application_entry("UpdateBehavior", function()
    if not job and not him then return end
    local ok, e = pcall(step); if not ok then L("error: %s", tostring(e)); said, job = "error, see the log", nil; pcall(drop) end
end)
re.on_script_reset(function() pcall(drop) end)
return function()
    if not imgui.tree_node("Geryon (test)") then return end
    if imgui.button(him and "Send him away" or "Put Geryon here") and not job then if him then drop(); said = "" else job, said = { f = 0 }, "loading" end end; imgui.same_line(); imgui.text(said)
    if him and him.act then for k, i in ipairs(SHOWN) do if k ~= 1 and k ~= 5 then imgui.same_line() end; if imgui.button(ACTS[i][1]) then local ok, e = pcall(start, i); if not ok then L("error: %s", tostring(e)) end end end end
    local c, x = imgui.slider_float("Size", o.size, 0.25, 1.0, "%.2f"); if c then o.size = x end; c, x = imgui.slider_float("Pace", o.pace, 0.8, 2.2, "%.2f"); if c then o.pace = x end
    c, x = imgui.slider_float("Circle (metres, for the next one)", o.radius, 4.0, 15.0, "%.1f"); if c then o.radius = x end
    c, x = imgui.checkbox("Cloth and helper joints (for the next one; try this last)", o.extra); if c then o.extra = x end
    imgui.tree_pop()
end
