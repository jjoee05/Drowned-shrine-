--!nocheck
-- lune run tools/tests/away_benchcarve : the real Bench panel with BenchCarve in the CARVE step, a bot at the lathe, the real CarveSim, BenchShow, BenchRig and map. Owner: carve.
-- Checks: every wood, every wand shape; the score is CarveSim's own; slips have the chain's three kinds and lie on the wand; nothing is NaN; the bench is put back exactly; no bench → the old view.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance }
local function load(p) return luau.load(fs.readFile(p), { debugName = p, environment = env })() end
local Show, Rig = load("src/shared/BenchShow.luau"), load("src/shared/BenchRig.luau")
local map = require("../../world/Bench")(require("../../world/lib/Kit"))
local function print_(m) local l = {} for _, d in m:GetDescendants() do if d:IsA("BasePart") then l[d] = { d.CFrame, d.Size, d.Transparency, d.Color } end end return l end
local before = print_(map)
local function play(wood, device, pattern, skill, none)
	local W = Stub.new({ w = 1920, h = 1080, device = device })
	local bin = R.Instance.new("Folder")
	bin.Parent = map
	local show, rig, hid = nil, nil, 0
	local BV = { show = function(c, sim, o)
		if none then return false end
		rig = Rig.bind(map, R.Color3.new(c.R, c.G, c.B), bin)
		show = Show.new(rig.stage, sim, o)
		return true
	end, act = function() return show and show.act end, long = function() return show.long end, event = function(e) show:event(e) end, slip = function(k, u) show:slip(k, u) end, hide = function() hid += 1 end }
	function BV.step(dt, live)
		show:step(dt, live)
		rig:draw(show, function(ps, cs) check(#ps == #cs, "parts and places differ") for i, p in ps do
			local v = cs[i].Position
			if v.X ~= v.X or v.Y ~= v.Y or math.abs(v.Y) > 5000 then check(false, wood .. ": a part went nowhere: " .. p.Name) end
			p.CFrame = cs[i]
		end end)
	end
	W.mods["src/client/BenchView"] = BV
	local old = 0
	if none then W.mods["src/client/UI/CarveView"] = function(a, p, k) old += 1 return { sim = require("../../src/client/UI/CarveSim").new(p), event = function() end, axis = function(_, y) return { y = y } end, pointer = function() return {} end, progress = function() return 0 end, render = function() end, stop = function() end } end end
	local view = W.require("src/client/UI/BenchCarve")
	W.mods["src/client/UI/CarveView"] = view
	local V
	W.mods["src/client/UI/CarveView"] = function(a, p, k) p.pattern = pattern V = view(a, p, k) return V end
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j1", wood = wood, core = "feather", design = { rune = "spark", handle = "cord", length = 11 }, steps = { "carve" } })
	end)
	local t, over, own, score = 0, false, nil, nil
	while t < (if none then 4 else 40) and not over do
		local d = W.UI and W.UI.current == "Bench" and W.panel().debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V and d.V.debugPhase then
			local _, q = d.V.debugPhase()
			W.move = W.v2(0, math.clamp((q:line(math.min(1, q.x + 0.02)) + (if skill == "deep" then -0.3 else 0) - q.edge) * 9, -1, 1))
			own = q
		end
		W.step(1 / 30)
		t += 1 / 30
		over = d and d.over
	end
	if none then check(old == 1, "no bench: the old view was not used") return end
	check(#W.errors == 0, wood .. ": " .. table.concat(W.errors, " | "))
	check(over, wood .. ": the step never ended")
	local r = V.result()
	check(math.abs(r.score - own:score()) < 1e-9, wood .. ": the score is not CarveSim's")
	for _, s in r.slips do check(s.x >= 0 and s.x <= 1 and (s.kind == "gouge" or s.kind == "crack" or s.kind == "chatter"), wood .. ": odd slip " .. tostring(s.kind)) end
	if skill == "deep" then check(own.broken and #r.slips >= 3, wood .. ": a wrecked wand reports " .. #r.slips .. " slips") else check(r.score > 0.7, wood .. ": a steady hand got " .. r.score) end
	check(hid >= 1, wood .. ": the bench was not let go")
	rig:restore()
	bin:Destroy()
	for d, q in before do if (d.CFrame.Position - q[1].Position).Magnitude > 1e-3 or (d.Size - q[2]).Magnitude > 1e-3 or math.abs(d.Transparency - q[3]) > 1e-3 or d.Color ~= q[4] then check(false, wood .. ": not put back: " .. d:GetFullName()) break end end
	return r
end
local pats = { "twig", "butter", "chair", "twins", "fern", "acorn", "duel", "thorn", "cathedral", "master" }
for i, w in { "twig", "ash", "oak", "birch", "willow", "heartwood", "yew", "stormpine", "emberwood", "ghostwood" } do play(w, if i % 2 == 0 then "touch" else "gamepad", pats[i], "good") end
play("oak", "gamepad", "penny", "deep")
play("ash", "gamepad", nil, "good", true)
print(if fails == 0 then "away_benchcarve: all good" else fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
