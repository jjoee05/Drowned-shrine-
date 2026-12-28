--!nocheck
-- lune run tools/forge_film <script> [fps] [wand] [rune] [metal 0|1] > build/film/<script>.json     Owner: forge.
-- Runs the real ForgeShow + ForgeRig on the real map in Lune and writes down, frame by frame, where every part is. tools/forge_film.mjs draws it. No Roblox, no guesses: the same two files the client uses.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local name, FPS, wandName, rune, metal = process.args[1] or "full", tonumber(process.args[2] or "24"), process.args[3] or "wand_f_fine", process.args[4] or "spark", process.args[5] ~= "0"
local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance }
local cache = {}
local function load(path)
	if cache[path] then return cache[path] end
	local e = table.clone(env)
	e.require = function(s) return load((string.gsub(path, "[^/]+$", "")) .. (string.gsub(s, "^%./", "")) .. ".luau") end
	cache[path] = luau.load(fs.readFile(path), { debugName = path, environment = e })()
	return cache[path]
end
local Show, Rig = load("src/shared/ForgeShow.luau"), load("src/shared/ForgeRig.luau")
local Items = require("../src/shared/Items")
local Kit = require("../world/lib/Kit")
local kit
local oldNew = Kit.new
Kit.new = function(...) kit = oldNew(...) return kit end
local map = require("../world/Forge")(Kit)
local wandG = kit:group("Wand", function() kit:prop(wandName, map.Markers.WandRest.CFrame, nil, map:GetAttribute("Scale")) end)
local made = R.Instance.new("Folder")
made.Name = "Made"
made.Parent = map
local rig = Rig.bind(map, rune, made)
local glyph
for _, r in Items.runes do if r.id == rune then glyph = r.glyph end end
local Grip = require("../src/shared/ForgeGrip")
local show = nil
local function begin(o)
	o.glyph, o.grip = glyph, Grip[wandName]
	show = Show.new(rig.stage, o)
	return show
end
-- "play": the real bench panel (Bench + ForgeBind + BindSim) in the UI stub, played by a decent bot; its rectangles are written down beside the furnace
local W, uiFrames, beat, label = nil, {}, nil, nil
if name == "play" then
	W = require("./uishot/stub").new({ w = 1920, h = 1080, device = process.args[6] or "gamepad" })
	local scenes = require("./uishot/scenes") -- out here: Lune cannot require inside a coroutine
	local T = W.require("src/client/UI/Theme")
	local stage0 = T.stage
	T.stage = function(c, ...) if c.Size.X.Offset == 0 then c.Size = R.UDim2.fromOffset(1920, 1080) end return stage0(c, ...) end -- Bench hands over a frame sized by scale (reported 28 Dec): without this the stage has scale 0
	local FV = {}
	function FV.show(_, _, o) if process.args[7] == "again" then o.eager, o.brisk, o.gulps = true, true, 2 end begin(o) return true end
	function FV.hide() end
	function FV.pump(k) return show:pump(k) end
	function FV.beat(id, _, done) -- the bucket, then the finished wand's label
		if id ~= "quench" then return false end
		begin({ metal = metal, quench = true })
		beat = { done = done, back = FV.lift and FV.lift() }
		return function() end
	end
	function FV.brand(p) show:brand(p) end
	function FV.state() return { act = show.act, at = show.at, fire = show.out.coal, iron = show.ironT, melt = show.melt, metal = show.metal, sulk = show.sulk, last = show.puffT } end
	W.mods["src/client/ForgeView"] = FV
	W.mods["src/client/UI/BindView"] = W.require("src/client/UI/ForgeBind")
	local handle = metal and "brass" or "cord"
	W.spawn(function()
		local good, err = pcall(function()
		local UI = scenes.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j7", wood = "yew", core = "phoenix", design = { rune = rune, handle = handle, length = 11 }, steps = { "bind" } })
		W.UI = UI
		end)
		if not good then print("panel:", err) end
	end)
	local n = 0
	while not show and n < 300 do W.step(1 / 60) n += 1 end
	if not show then print("the panel never opened the furnace:", table.concat(W.errors, " | "), W.UI and W.UI.current) process.exit(1) end
else
	begin({ metal = metal, quench = name == "quench", temper = process.args[7] })
end
local wandParts = {}
for _, d in wandG:GetDescendants() do if d:IsA("BasePart") then table.insert(wandParts, { p = d, rel = map.Markers.WandRest.CFrame:ToObjectSpace(d.CFrame) }) end end

-- who presses what, when. "auto" = a steady player: pumps every .62 s while it stokes, then traces the rune in 3 s
local SCRIPTS = {
	full = { len = 23, pump = function(at) return 0.62 end },
	play = { len = 40 },
	quench = { len = 6.5 },
	sulk = { len = 9, pump = function(at) return if at < 1.2 then 0.62 elseif at < 2.4 then 0.16 elseif at < 4.2 then 9 else 0.62 end },
}
local sc = SCRIPTS[name] or SCRIPTS.full
local function n3(v) return math.round(v * 1000) / 1000 end
local ids, list, frames, last = {}, {}, {}, {}
local function rec(p)
	local c = { p.CFrame:GetComponents() }
	for i, v in c do c[i] = n3(v) end
	local a = { c, { n3(p.Size.X), n3(p.Size.Y), n3(p.Size.Z) }, p.Color:ToHex(), p.Material.Name, n3(p.Transparency) }
	return a
end
local function scan(f)
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.Parent.Name ~= "Markers" and d.Name ~= "Light" and d.Name ~= "HotLight" then
			local k = ids[d]
			local a = rec(d)
			local key = serde.encode("json", a)
			if not k then
				k = #list + 1
				ids[d] = k
				table.insert(list, { mesh = d:GetAttribute("Mesh"), shape = d.ClassName == "Part" and d.Shape.Name or "Block", refl = d.Reflectance, shadow = d.CastShadow })
			end
			if last[k] ~= key then
				last[k] = key
				table.insert(f.d, { k, a[1], a[2], a[3], a[4], a[5] })
			end
		end
	end
end
local function move(parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end
local fill
for _, d in map:FindFirstChild("Fill", true):GetDescendants() do if d:IsA("Light") then fill = d end end
local views = {}
local cam = nil
local nextPump, stokeT, brandT, acts = 0, nil, nil, {}
local sub = math.max(1, math.floor(60 / FPS + 0.5))
local dt = 1 / FPS / sub
local t, endAt = 0, nil
while t < sc.len do
	local fr = { d = {}, fx = {}, snd = {}, flows = {} }
	for _ = 1, sub do
		if W then -- the bot
			local d = W.UI and W.UI.current == "Bench" and W.panel() and W.panel().debug()
			W.move = W.v2(0, 0)
			if d and d.running and d.V then
				local phase, q = d.V.debugPhase()
				if phase == "air" then
					if show.act == "stoke" and show.puffT > 0.63 and t >= nextPump then
						W.press("Confirm")
						nextPump = t + 0.3
					end
				elseif phase == "trace" then
					local g = q.pts[math.min(q.n, q.i + 5)]
					local dx, dy = g[1] - q.x, g[2] - q.y
					local l = math.max(1e-4, math.sqrt(dx * dx + dy * dy))
					W.move = W.v2(dx / l * 0.85, -dy / l * 0.85)
				end
			end
			W.step(dt)
		elseif show.act == "stoke" then
			stokeT = stokeT or t
			if t >= nextPump and t - stokeT > 0.35 then
				show:pump(1)
				nextPump = t + sc.pump(t - stokeT)
			end
		elseif show.act == "ready" and show.at > 0.55 then brandT = brandT or t end
		if brandT then show:brand(math.clamp((t - brandT) / 3.4, 0, 1)) end
		for _, e in show:step(dt) do -- luacheck: the panel may only read what this leaves
			if e.kind == "fx" then
				local at = typeof(e.at) == "CFrame" and e.at or R.CFrame.new(e.at)
				table.insert(fr.fx, { e.name, { at.X, at.Y, at.Z }, { at.UpVector.X, at.UpVector.Y, at.UpVector.Z }, e.n, e.tint })
			elseif e.kind == "sound" then table.insert(fr.snd, { e.name, e.vol or 1, e.pitch or 1 })
			elseif e.kind == "shake" then fr.shake = { e.amount, e.seconds }
			elseif e.kind == "view" then
				local cf, fov = Show.camera(rig.stage.origin, rig.S, e.name)
				local from = cam and cam.now or { cf, fov }
				cam = { from = from, to = { cf, fov }, t = 0, len = e.seconds or 0 }
			elseif e.kind == "act" then table.insert(acts, { n3(t), e.name }) if (e.name == "done" or e.name == "rest") and not W then endAt = t end end
		end
		t += dt
		cam.t += dt
		local k = if cam.len <= 0 then 1 else math.clamp(cam.t / cam.len, 0, 1)
		k = k * k * (3 - 2 * k)
		cam.now = { cam.from[1]:Lerp(cam.to[1], k), cam.from[2] + (cam.to[2] - cam.from[2]) * k }
	end
	if W then
		if beat and not label and show.act == "rest" and show.at > 0.7 then
			label = t
			if beat.back then beat.back() end
			beat.done()
			W.fire("CraftReveal", { wand = { id = "w9", name = "The Eager Yew", pattern = "acorn", wood = "yew", core = "phoenix", rune = rune, handle = "brass", length = 11, grade = 91, tier = "Masterpiece", value = 214, maker = "Jo", marks = {} }, by = "Jo", exploded = false, coop = false })
			table.insert(acts, { n3(t), "label" })
			endAt = t + 3.6
		end
		table.insert(uiFrames, W.dump())
		if not beat and not label and t > 32 then endAt = endAt or t end
	end
	rig:draw(show.out, show, move)
	for _, w in wandParts do w.p.CFrame = show.out.wand * w.rel end
	if label then -- the board is its own stage in the game: here the hanging wand steps aside for it
		for _, w in wandParts do w.p.Transparency = 1 end
		for _, q in made:GetDescendants() do if q:IsA("BasePart") then q.Transparency = 1 end end
	end
	scan(fr)
	for _, f in show:flows() do if f.rate > 0 then table.insert(fr.flows, { f.id, f.fx, { f.at.X, f.at.Y, f.at.Z }, { f.at.UpVector.X, f.at.UpVector.Y, f.at.UpVector.Z }, f.rate }) end end
	local c = { cam.now[1]:GetComponents() }
	fr.cam = { c, cam.now[2] }
	fr.light = { rig.light.Brightness, rig.light.Color:ToHex() }
	fr.coal, fr.act = n3(show.out.coal), show.act
	fr.hot = { rig.lamp.CFrame.X, rig.lamp.CFrame.Y, rig.lamp.CFrame.Z, rig.lampLight.Brightness }
	table.insert(frames, fr)
	if endAt and t > endAt + 0.6 then break end
end
local lp, fp = rig.light.Parent.CFrame, fill.Parent.CFrame
fs.writeDir("build/film")
fs.writeFile("build/film/" .. name .. ".json", serde.encode("json", { fps = FPS, S = rig.S, parts = list, frames = frames, fx = Show.FX, acts = acts,
	hotR = rig.lampLight.Range, key = { p = { lp.X, lp.Y, lp.Z }, r = rig.light.Range }, fill = { p = { fp.X, fp.Y, fp.Z }, r = fill.Range, b = fill.Brightness, k = fill.Color:ToHex() } }))
local s = ""
for _, a in acts do s ..= a[2] .. "@" .. string.format("%.2f", a[1]) .. " " end
if W then
	fs.writeFile("build/film/" .. name .. "_ui.json", serde.encode("json", uiFrames))
	if #W.errors > 0 then print("UI errors:", table.concat(W.errors, " | ")) end
end
print(#frames, "frames", #list, "parts", s)
