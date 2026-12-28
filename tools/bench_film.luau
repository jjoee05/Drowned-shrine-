--!nocheck
-- lune run tools/bench_film <name> [fps] [wood] [skill good|rough|break] [device] > build/film/<name>.json + _ui.json.  Draw it with: node tools/forge_film.mjs <name> --ui [--sheet 12]     Owner: carve.
-- The real Bench panel with the real BenchCarve, CarveSim, BenchShow and BenchRig on the real map, played by a bot. No Roblox, no guesses: the same files the client uses. (After tools/forge_film.luau.)
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local pattern = process.args[6]
local name, FPS, wood, skill, device = process.args[1] or "carve", tonumber(process.args[2] or "24"), process.args[3] or "oak", process.args[4] or "good", process.args[5] or "gamepad"
local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance }
local function load(p) return luau.load(fs.readFile(p), { debugName = p, environment = env })() end
local Show, Rig = load("src/shared/BenchShow.luau"), load("src/shared/BenchRig.luau")
local map = require("../world/Bench")(require("../world/lib/Kit"))
local made = R.Instance.new("Folder")
made.Name = "Made"
made.Parent = map
local W = require("./uishot/stub").new({ w = 1920, h = 1080, device = device })
local scenes = require("./uishot/scenes")
W.require("src/client/UI/Theme")
local show, rig, events = nil, nil, {}
local function move(parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end
local BV = {}
function BV.show(color, sim, o)
	rig = Rig.bind(map, R.Color3.new(color.R, color.G, color.B), made)
	show = Show.new(rig.stage, sim, o)
	return true
end
function BV.step(dt, live) for _, e in show:step(dt, live) do table.insert(events, e) end end
function BV.event(e) show:event(e) end
function BV.act() return show.act end
function BV.long() return show.long end
function BV.slip(k, u) show:slip(k, u) end
function BV.hide() end
W.mods["src/client/BenchView"] = BV
W.mods["src/client/UI/CarveView"] = W.require("src/client/UI/BenchCarve")
W.spawn(function()
	local good, err = pcall(function()
		W.UI = scenes.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j7", wood = wood, core = "phoenix", design = { pattern = pattern, rune = "spark", handle = "cord", length = 11 }, steps = { "carve" } })
	end)
	if not good then print("panel:", err) end
end)
local n = 0
while not show and n < 300 do W.step(1 / 60) n += 1 end
if not show then print("the panel never opened the bench:", table.concat(W.errors, " | ")) process.exit(1) end
local ids, list, frames, last, uiFrames, acts = {}, {}, {}, {}, {}, {}
local function n3(v) return math.round(v * 1000) / 1000 end
local function scan(f)
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.Parent.Name ~= "Markers" and d.Name ~= "KeyLight" and d.Name ~= "Light" then
			local c = { d.CFrame:GetComponents() }
			for i, v in c do c[i] = math.round(v * 10000) / 10000 end
			local a = { c, { n3(d.Size.X), n3(d.Size.Y), n3(d.Size.Z) }, d.Color:ToHex(), d.Material.Name, n3(d.Transparency) }
			local k, key = ids[d], table.concat(c, ",") .. n3(d.Size.X) .. n3(d.Size.Y) .. n3(d.Size.Z) .. a[3] .. a[5]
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
local fill
for _, d in map:FindFirstChild("Fill", true):GetDescendants() do if d:IsA("Light") then fill = d end end
local sub, t, endAt, act = math.max(1, math.floor(60 / FPS + 0.5)), 0, nil, nil
local dt = 1 / FPS / sub
while t < 40 do
	local fr = { d = {}, fx = {}, snd = {}, flows = {} }
	for _ = 1, sub do
		local d = W.UI and W.UI.current == "Bench" and W.panel().debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V then
			local _, q = d.V.debugPhase()
			local want = q:line(math.min(1, q.x + 0.022))
			local slip = if skill == "good" then 0.012 * math.sin(t * 2.3) else 0.06 * math.sin(t * 1.9)
			if skill == "break" then slip = -0.3 elseif skill == "rough" and q.x > 0.42 and q.x < 0.5 then slip = -0.26 end
			local y = math.clamp((want + slip - q.edge) * 9, -1, 1)
			W.move = W.v2(0, y)
		end
		W.step(dt)
		t += dt
	end
	for _, e in events do
		if e.kind == "fx" then
			local at = e.at
			table.insert(fr.fx, { e.name, { at.X, at.Y, at.Z }, { at.UpVector.X, at.UpVector.Y, at.UpVector.Z }, e.n })
		elseif e.kind == "sound" then table.insert(fr.snd, { e.name, e.vol, e.pitch })
		elseif e.kind == "shake" then fr.shake = { e.amount, e.seconds }
		elseif e.kind == "act" then table.insert(acts, e.name .. "@" .. string.format("%.1f", t)) end
	end
	table.clear(events)
	table.insert(uiFrames, W.dump())
	if W.UI and W.UI.current ~= "Bench" or (W.panel() and W.panel().debug().over) then endAt = endAt or t end
	rig:draw(show, move)
	scan(fr)
	for _, f in show:flows() do table.insert(fr.flows, { f.id, f.fx, { f.at.X, f.at.Y, f.at.Z }, { f.at.UpVector.X, f.at.UpVector.Y, f.at.UpVector.Z }, f.rate }) end
	fr.cam = { { show.out.camera:GetComponents() }, show.out.fov }
	fr.light = { rig.light.Brightness, rig.light.Color:ToHex() }
	fr.hot = { 0, 0, 0, 0 }
	table.insert(frames, fr)
	if endAt and t > endAt + 0.3 then break end
end
local lp, fp = rig.keyPart.CFrame, fill.Parent.CFrame
fs.writeDir("build/film")
fs.writeFile("build/film/" .. name .. ".json", serde.encode("json", { fps = FPS, S = rig.S, parts = list, frames = frames, fx = Show.FX, hotR = 1, key = { p = { lp.X, lp.Y, lp.Z }, r = rig.light.Range }, fill = { p = { fp.X, fp.Y, fp.Z }, r = fill.Range, b = fill.Brightness, k = fill.Color:ToHex() } }))
fs.writeFile("build/film/" .. name .. "_ui.json", serde.encode("json", uiFrames))
if #W.errors > 0 then print("UI errors:", table.concat(W.errors, " | ")) end
print(#frames, "frames", #list, "parts", table.concat(acts, " "), "slips", #show.slips, "outline", show.o.outline ~= nil, "score", string.format("%.2f", show.sim:score()), "shaving", string.format("%.2f", show.long))
