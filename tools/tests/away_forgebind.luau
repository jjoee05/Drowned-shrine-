--!nocheck
-- lune run tools/tests/away_forgebind : the real Bench panel with ForgeBind in the BIND step, played by a bot in the UI stub over the real ForgeShow. Owner: forge.
-- Checks: pumping, tracing, the score is BindSim's own, first and later visits, touch, a player who hammers, no furnace -> BindView, everything hidden is shown again.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local cache = {}
local function load(n)
	if not cache[n] then
		local e = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance }
		e.require = function(s) return load((string.gsub(s, "^%./", ""))) end
		cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = e })()
	end
	return cache[n]
end
local Show, ForgeRig, Grip = load("ForgeShow"), load("ForgeRig"), load("ForgeGrip")
local Items = require("../../src/shared/Items")
local map = require("../../world/Forge")(require("../../world/lib/Kit"))
local bin = R.Instance.new("Folder")
bin.Parent = map
local rig = ForgeRig.bind(map, "spark", bin)
local function run(device, rune, handle, o)
	o = o or {}
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = device })
	local T = W.require("src/client/UI/Theme")
	local stage0 = T.stage
	T.stage = function(c, ...) if c.Size.X.Offset == 0 then c.Size = R.UDim2.fromOffset(1920, 1080) end return stage0(c, ...) end
	local F = { shows = {}, hides = 0, pumps = 0 }
	local show
	local FV
	FV = {
		show = function(_, id, q)
			if o.none then return false end
			table.insert(F.shows, q)
			local g
			for _, r in Items.runes do if r.id == id then g = r.glyph end end
			q.glyph, q.grip = g, Grip.wand_f
			show = Show.new(rig.stage, q)
			return true
		end,
		hide = function() F.hides += 1 end,
		beat = function(id, hints, done)
			if not o.beats then return false end
			F.beat = { id = id, hints = hints, done = done, at = 0 }
			F.beat.back, F.beat.again, F.beat.moved = FV.lift()
			return true
		end,
		pump = function(k) F.pumps += 1 return show:pump(k) end,
		brand = function(p) show:brand(p) end,
		state = function() return show and { act = show.act, at = show.at, fire = show.out.coal, iron = show.ironT, melt = show.melt, metal = show.metal, sulk = show.sulk, last = show.puffT } end,
	}
	W.mods["src/client/ForgeView"] = FV
	W.mods["src/client/UI/BindView"] = W.require("src/client/UI/ForgeBind")
	local sent
	local steps = o.steps or { "bind" }
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
		W.fire("CraftBegin", { jobId = "j1", wood = "oak", core = "feather", design = { rune = rune, handle = handle, length = 11 }, steps = steps })
	end)
	-- one finger: the same object from down to up, as Roblox gives it. It lags and shakes like a thumb on glass
	local finger, runeBox, runeW
	local uis = W.services.UserInputService
	local function touchTo(x, y)
		if not runeBox or not runeBox.Parent then
			for _, d in W.playerGui:GetDescendants() do if d.Name == "Rune" then runeBox = d end end
		end
		local a, s = runeBox.AbsolutePosition, runeBox.AbsoluteSize
		runeW = s.X
		local pos = R.Vector3.new(a.X + x * s.X, a.Y + y * s.Y, 0)
		if finger then
			finger.Position = pos
			uis.InputChanged:Fire(finger, false)
		else
			finger = { UserInputType = R.Enum.UserInputType.Touch, KeyCode = R.Enum.KeyCode.World0, UserInputState = R.Enum.UserInputState.Begin, Position = pos, Delta = R.Vector3.zero }
			uis.InputBegan:Fire(finger, false)
		end
	end
	local function liftFinger() if finger then uis.InputEnded:Fire(finger, false) finger = nil end end
	local t, went, last, score, simScore = 0, {}, 0, nil, nil
	while t < (o.limit or 45) do
		local P = W.panel()
		local d = P and W.UI.current == "Bench" and P.debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V then
			local phase, q = "plain", d.V.sim
			if d.V.debugPhase then phase, q = d.V.debugPhase() end
			went[phase] = true
			if phase == "air" then
				if show.act == "stoke" and t - last > (o.beat or 0.66) then
					last = t
					W.press("Confirm")
				end
			elseif (phase == "trace" or phase == "plain") and q.pts and q.n and q.i then
				local g = q.pts[math.min(q.n, q.i + 5)]
				local dx, dy = g[1] - q.x, g[2] - q.y
				local l = math.max(1e-4, math.sqrt(dx * dx + dy * dy))
				if device == "touch" then
					local k = math.min(1, 0.02 / l)
					local n = 0.012 * math.sin(t * 9)
					if o.lifts and t % 2 < 0.25 then liftFinger() else touchTo(q.x + dx * k * 1.5 + n, q.y + dy * k * 1.5 + n) end
				else
					W.move = W.v2(dx / l * 0.85, -dy / l * 0.85)
				end
			end
			if q.done then simScore = q:score() end
		end
		W.step(1 / 60)
		if show then show:step(1 / 60) end
		local b = F.beat
		if b and not b.over then
			b.at += 1 / 60
			if o.press and b.at > 0.5 and not b.pressed then
				b.pressed = true
				W.press("Confirm")
			end
			if b.moved() then b.over, b.skipped = true, true b.back() elseif b.at > 4.7 then b.over = true b.back() b.done() end
		end
		if b and d and d.V and d.V.name ~= "Bind" and not F.flick then F.flick = t F.flickBeatOver = b.over end
		t += 1 / 60
		if P and P.scores and P.scores.bind and not score then score = { P.scores.bind, t } end
		if o.stopAt and t > o.stopAt then break end
		if d and d.over then break end
	end
	check(#W.errors == 0, device .. " " .. rune .. ": " .. table.concat(W.errors, " | "))
	return { W = W, F = F, went = went, score = score, sim = simScore, show = show, t = t, box = runeW }
end
for _, device in { "gamepad", "keyboard", "touch" } do
	if device == "touch" then
		for _, w in { { 1180, 820 }, { 844, 390 } } do -- a tablet and a phone
			for _, lifts in { false, true } do
				local r = run("touch", "spark", "brass", { w = w[1], h = w[2], lifts = lifts })
				local n = `touch {w[1]}x{w[2]}{if lifts then ", finger lifted now and then" else ""}`
				check(r.went.air and r.went.trace and r.F.pumps >= 3, n .. ": phases")
				check(r.score and r.score[1] > 0.6, n .. ": scores " .. tostring(r.score and r.score[1]))
				local b = r.box
				if b then print(string.format("%s: score %.2f, the rune is %d px wide on the glass", n, r.score and r.score[1] or -1, b)) end
			end
		end
	else
		local r = run(device, "spark", "brass")
		check(r.went.air and r.went.trace and r.went.show, device .. ": phases")
		check(r.score ~= nil, device .. ": never scored")
		check(r.score and r.sim and math.abs(r.score[1] - r.sim) < 0.002, device .. ": the bench got another score than BindSim gave")
		check(r.score and r.score[1] > 0.6, device .. ": a good bot scores " .. tostring(r.score and r.score[1]))
		check(r.F.hides >= 1, device .. ": furnace not closed")
		check(r.F.shows[1].metal == true, device .. ": brass handle should pour brass")
		print(string.format("%s: first time %.1f s from bell to score %.2f, %d squeezes", device, r.score[2], r.score[1], r.F.pumps))
	end
end
do
	local r = run("gamepad", "moon", "cord")
	check(r.F.shows[1].metal == false, "cord handle should not pour brass")
end
do -- the whole way through the real bench: bind, the bucket, then the flick
	for _, press in { false, true } do
		local r = run("gamepad", "spark", "brass", { steps = { "bind", "flick" }, beats = true, press = press, stopAt = 42 })
		local b = r.F.beat
		local n = if press then "bucket skipped" else "bucket watched"
		check(b and b.id == "quench", n .. ": the bench never asked for the quench")
		check(b and b.over, n .. ": the bucket never ended")
		check(r.F.flick ~= nil, n .. ": the flick game never came")
		if press and b then check(b.skipped, n .. ": the furnace did not notice") end
		print(string.format("%s: flick starts %.1f s in", n, r.F.flick or -1))
	end
end
do -- hammering: slow, sulky, but never stuck
	local r = run("gamepad", "leaf", "cord", { beat = 0.12, stopAt = 14 })
	check(r.went.air and not r.went.trace, "hammering should not get you to the rune")
end
do -- no furnace, no rune
	local r = run("gamepad", "leaf", "cord", { none = true })
	check(r.went.plain and r.score ~= nil, "without a furnace BindView should take over")
	local q = run("gamepad", "none", "cord")
	check(q.went.plain and q.score ~= nil and #q.F.shows == 0, "no rune should use BindView")
end
print(if fails == 0 then "away_forgebind: all good" else "away_forgebind: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
