--!nocheck
-- lune run tools/bench_film [name] [wood] [fps] [pattern] → build/film/<name>.json + <name>_ui.json     Owner: bench. Then: python3 tools/bench_sound.py <name> ; node tools/forge_film.mjs <name> --ui --sound build/film/<name>.wav
-- A whole carve, played by a bot through the real crafting panel, BenchCarve, BenchRig and CarveSim on the real map, written down frame by frame in forge_film's format. No Roblox.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local name, wood, FPS = process.args[1] or "carve", process.args[2] or "oak", tonumber(process.args[3] or "24")
local Stub, scenes = require("./uishot/stub"), require("./uishot/scenes")
local Rig = luau.load(fs.readFile("src/shared/BenchRig.luau"), { debugName = "BenchRig", environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance } })()
local map = require("../world/Bench")(require("../world/lib/Kit"))
local bin = R.Instance.new("Folder")
bin.Parent = map
local n = 5
local function u() n = (n * 48271) % 2147483647 return n / 2147483647 end
local W = Stub.new({ w = 1920, h = 1080, device = "gamepad" })
local bound
W.mods["src/shared/BenchRig"] = { bind = function(m, q)
	q.folder, q.random = bin, { NextNumber = u }
	bound = Rig.bind(m, q)
	return bound
end }
local ws = W.env.workspace
ws._ch, ws._e = {}, {}
local find = ws.FindFirstChild or function() end
rawset(ws, "FindFirstChild", function(_, k, ...) if k == "Bench" then return map end return find(ws, k, ...) end)
rawset(ws, "BulkMoveTo", function(_, ps, cfs) for i, q in ps do q.CFrame = cfs[i] end end)
local make = W.env.Instance.new
W.env.Instance.new = function(c, ...)
	local i = make(c, ...)
	if c == "ParticleEmitter" then rawset(i, "Emit", function() end) end
	return i
end
local view = W.require("src/client/UI/BenchCarve")
W.mods["src/client/UI/CarveView"] = function(a, q, k) q.pattern = process.args[4] or "acorn" return view(a, q, k) end
W.spawn(function()
	W.UI = scenes.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
	W.fire("CraftBegin", { jobId = "j7", wood = wood, core = "feather", design = { rune = "leaf", handle = "cord", length = 11 }, steps = { "carve" } })
end)
local function n3(v) return math.round(v * 1000) / 1000 end
local ids, list, last, frames, ui = {}, {}, {}, {}, {}
local function scan(f)
	local here = {}
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.Parent.Name ~= "Markers" and not d:FindFirstChildWhichIsA("Light") then
			local k = ids[d]
			if not k and d.Transparency >= 0.99 then continue end
			if not k then
				k = #list + 1
				ids[d] = k
				table.insert(list, { mesh = d:GetAttribute("Mesh"), shape = d.ClassName == "Part" and d.Shape.Name or "Block", refl = d.Reflectance, shadow = d.CastShadow })
			end
			here[k] = true
			local c = { d.CFrame:GetComponents() }
			for i, v in c do c[i] = n3(v) end
			local a = { k, c, { n3(d.Size.X), n3(d.Size.Y), n3(d.Size.Z) }, d.Color:ToHex(), d.Material.Name, n3(d.Transparency) }
			local key = serde.encode("json", a)
			if last[k] and last[k].key == key then continue end
			last[k] = { key = key, a = a }
			table.insert(f.d, a)
		end
	end
	for k, q in last do
		if not here[k] and q.a[6] < 1 then -- it has been destroyed since
			q.a = table.clone(q.a)
			q.a[6], q.key = 1, ""
			table.insert(f.d, q.a)
		end
	end
end
local key, fill = map:FindFirstChild("KeyLight", true), map:FindFirstChild("Fill", true)
local function lamp(g) for _, d in g:GetDescendants() do if d:IsA("Light") then return d end end end
local kl, fl = lamp(key), lamp(fill)
local sub = math.floor(60 / FPS + 0.5)
local dt, t, endAt, heard = 1 / FPS / sub, 0, nil, 0
while t < 45 do
	local fr = { d = {}, fx = {}, snd = {}, flows = {} }
	local V
	for _ = 1, sub do
		local d = W.UI and W.UI.current == "Bench" and W.panel() and W.panel().debug()
		W.move = W.v2(0, 0)
		if d and d.V and d.V.debugSim then
			V = d.V
			local s = V.debugSim
			if d.running then -- a decent player: a little late, a little shaky, and once too greedy
				local want = s:line(math.min(1, s.x + 0.01)) + 0.018 * math.sin(s.t * 3.1) + 0.012 * math.sin(s.t * 7.7) - (if s.x > 0.5 and s.x < 0.56 then 0.17 else 0)
				W.move = W.v2(0, math.clamp((want - s.edge) * 11, -1, 1))
			end
		end
		W.step(dt)
		if d and d.over then endAt = endAt or t end
		t += dt
	end
	for i = heard + 1, #W.sounds do if #frames > 0 then table.insert(fr.snd, { W.sounds[i], 1, 1 }) end end
	heard = #W.sounds
	if V and bound and bound.out.tip then
		local s, o = V.debugSim, bound.out
		scan(fr)
		local cf, fov = bound:camera(s, 16 / 9)
		fr.cam = { { cf:GetComponents() }, fov }
		fr.light, fr.hot = { kl.Brightness, kl.Color:ToHex() }, { 0, 0, 0, 0 }
		fr.b = { k = n3(o.k), push = o.push == true, beat = o.beat == true, peel = o.peel ~= nil, edge = n3(s.edge), strain = n3(s.strain), speed = n3(s.speed or 1), fin = bound.finish and n3(bound.finish) or -1 }
		if o.peel then table.insert(fr.flows, { "dust", "dust", { o.tip.X, o.tip.Y, o.tip.Z }, { 0, 0.5, -0.8 }, 8 + (1 - s.edge) * 22 }) end
		table.insert(frames, fr)
		table.insert(ui, W.dump())
	end
	if endAt or (bound and bound.finish and bound.finish > 3.2) then break end
end
local a, b = kl.Parent.CFrame, fl.Parent.CFrame
fs.writeDir("build/film")
fs.writeFile("build/film/" .. name .. ".json", serde.encode("json", { fps = FPS, S = 4, parts = list, frames = frames, acts = {}, hotR = 10,
	fx = { dust = { tex = "smoke", color = "#d9b98c", color2 = "#a98a62", glow = 0, size = { 0.006, 0.03, 0.05 }, fade = 0.72, life = { 0.35, 0.8 }, speed = { 0.1, 0.45 }, accel = { 0, -0.5, 0 }, drag = 2.5, spread = 35 } },
	key = { p = { a.X, a.Y, a.Z }, r = kl.Range }, fill = { p = { b.X, b.Y, b.Z }, r = fl.Range, b = fl.Brightness, k = fl.Color:ToHex() } }))
fs.writeFile("build/film/" .. name .. "_ui.json", serde.encode("json", ui))
print(#frames, "frames", #list, "parts", "errors:", table.concat(W.errors, " | "))
