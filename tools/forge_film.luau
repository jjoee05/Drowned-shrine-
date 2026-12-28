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
local show = Show.new(rig.stage, { metal = metal, glyph = glyph, grip = Grip[wandName], seed = 3 })
local wandParts = {}
for _, d in wandG:GetDescendants() do if d:IsA("BasePart") then table.insert(wandParts, { p = d, rel = map.Markers.WandRest.CFrame:ToObjectSpace(d.CFrame) }) end end

-- who presses what, when. "auto" = a steady player: pumps every .62 s while it stokes, then traces the rune in 3 s
local SCRIPTS = {
	full = { len = 23, pump = function(at) return 0.62 end },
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
		if show.act == "stoke" then
			stokeT = stokeT or t
			if t >= nextPump and t - stokeT > 0.35 then
				show:pump(1)
				nextPump = t + sc.pump(t - stokeT)
			end
		elseif show.act == "ready" and show.at > 0.55 then brandT = brandT or t end
		if brandT then show:brand(math.clamp((t - brandT) / 3.4, 0, 1)) end
		for _, e in show:step(dt) do
			if e.kind == "fx" then
				local at = typeof(e.at) == "CFrame" and e.at or R.CFrame.new(e.at)
				table.insert(fr.fx, { e.name, { at.X, at.Y, at.Z }, { at.UpVector.X, at.UpVector.Y, at.UpVector.Z }, e.n })
			elseif e.kind == "sound" then table.insert(fr.snd, { e.name, e.vol or 1, e.pitch or 1 })
			elseif e.kind == "shake" then fr.shake = { e.amount, e.seconds }
			elseif e.kind == "view" then
				local cf, fov = Show.camera(rig.stage.origin, rig.S, e.name)
				local from = cam and cam.now or { cf, fov }
				cam = { from = from, to = { cf, fov }, t = 0, len = e.seconds or 0 }
			elseif e.kind == "act" then table.insert(acts, { n3(t), e.name }) if e.name == "done" then endAt = t end end
		end
		t += dt
		cam.t += dt
		local k = if cam.len <= 0 then 1 else math.clamp(cam.t / cam.len, 0, 1)
		k = k * k * (3 - 2 * k)
		cam.now = { cam.from[1]:Lerp(cam.to[1], k), cam.from[2] + (cam.to[2] - cam.from[2]) * k }
	end
	rig:draw(show.out, show, move)
	for _, w in wandParts do w.p.CFrame = show.out.wand * w.rel end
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
print(#frames, "frames", #list, "parts", s)
