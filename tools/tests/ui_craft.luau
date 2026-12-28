--!nocheck
-- lune run tools/tests/ui_craft  : bots of different skill play the four bench games on every wood, core and rune. Owner: panels.
local luau, fs = require("@lune/luau"), require("@lune/fs")
local function load(p) return luau.load(fs.readFile("src/client/UI/" .. p .. ".luau"), { debugName = p })() end
local Carve, Core, Bind, Flick = load("CarveSim"), load("CoreSim"), load("BindSim"), load("FlickSim")
local ItemsOk, Items = pcall(function() return luau.load(fs.readFile("src/shared/Items.luau"), { debugName = "Items" })() end)
local fails = 0
local function check(ok, msg) if not ok then
	fails += 1
	print("FAIL " .. msg)
end end
local DT = 1 / 60
local function seeded(s) return function() s = (s * 48271) % 2147483647 return s / 2147483647 end end
-- human: reaction delay (frames) + aiming noise. level: good | casual | idle | mad
local LV = { good = { lag = 6, noise = 0.045 }, casual = { lag = 13, noise = 0.12 } }
local function delayed(lag)
	local q = {}
	return function(v)
		table.insert(q, v)
		return if #q > lag then table.remove(q, 1) else v
	end
end
local function carve(wood, tier, lv, stick, assist)
	local s = Carve.new({ wood = wood, tier = tier, seed = 5, assist = assist })
	local L, r, see = LV[lv], seeded(77), delayed(LV[lv] and LV[lv].lag or 0)
	local n, steps = 0, 0
	while not s.done and steps < 4000 do
		steps += 1
		local inp = { y = 0 }
		if L then
			if steps % 12 == 0 then n = (r() - 0.5) * 2 * L.noise end
			local want = see(s:line(math.min(1, s.x + 0.012 + (stick and 0.012 or 0)))) + n
			inp = if stick then { y = math.clamp((want - s.edge) * 6, -1, 1) } else { target = want }
		elseif lv == "mad" then inp = { y = -1 } end
		s:step(DT, inp)
	end
	return s:score(), s
end
local function core(id, tier, lv, assist)
	local s = Core.new({ core = id, tier = tier, seed = 9, assist = assist })
	local L, r = LV[lv], seeded(31)
	local seeP = delayed(L and L.lag or 0)
	local steps, nx, ny, windT = 0, 0, 0, 0
	while not s.done and steps < 4000 do
		steps += 1
		local inp = {}
		if L then
			if steps % 10 == 0 then nx, ny = (r() - 0.5) * 6 * L.noise, (r() - 0.5) * 6 * L.noise end
			local p = seeP({ s.px, s.py, s.vx, s.vy })
			inp.x, inp.y = math.clamp(-p[1] * 2.4 - p[3] * 0.35 + nx, -1, 1), math.clamp(-p[2] * 2.4 - p[4] * 0.35 + ny, -1, 1)
			if lv == "casual" then -- thumbs, not maths: full tilt or nothing
				local far = math.sqrt(p[1] ^ 2 + p[2] ^ 2)
				inp.x, inp.y = if far > 0.16 then -p[1] / far * 0.85 + nx else 0, if far > 0.16 then -p[2] / far * 0.85 + ny else 0
			end
			windT = if s.wind > 0 then windT + 1 else 0
			inp.pinch = windT == (if lv == "good" then 16 elseif r() < 0.5 then 24 else 0)
		elseif lv == "mad" then inp.x, inp.y, inp.pinch = math.sin(steps), 1, true end
		s:step(DT, inp)
	end
	return s:score(), s
end
local function bind(glyph, tier, lv, temper, pointer, assist)
	local s = Bind.new({ glyph = glyph, tier = tier, temper = temper, assist = assist })
	local L, r, steps = LV[lv], seeded(13), 0
	local nx, ny = 0, 0
	while not s.done and steps < 4000 do
		steps += 1
		local inp = { x = 0, y = 0 }
		if L then
			if steps % 14 == 0 then nx, ny = (r() - 0.5) * L.noise * 1.5, (r() - 0.5) * L.noise * 1.5 end
			local q = s.pts[math.min(s.n, s.i + (if lv == "good" then 5 else 6))]
			local dx, dy = q[1] + nx - s.x, q[2] + ny - s.y
			local l = math.sqrt(dx * dx + dy * dy)
			if pointer then
				local v = 0.42 * DT
				inp = { px = s.x + dx / math.max(l, 1e-4) * math.min(l, v), py = s.y + dy / math.max(l, 1e-4) * math.min(l, v), down = true }
			else inp = { x = dx / math.max(l, 1e-4) * 0.85, y = -dy / math.max(l, 1e-4) * 0.85 } end
		elseif lv == "mad" then inp = { x = 1, y = 0 } end
		s:step(DT, inp)
	end
	return s:score(), s
end
local function flick(id, tier, lv, assist)
	local s = Flick.new({ core = id, tier = tier, assist = assist })
	local r, steps = seeded(5), 0
	local aim, forI = 0, 0
	while not s.done and steps < 4000 do
		steps += 1
		local p = false
		if lv == "mad" then p = steps % 8 == 0 elseif lv ~= "idle" then
			if forI ~= s.i and s.beats[s.i] then
				forI = s.i
				aim = s.beats[s.i].at + (r() - 0.5) * 2 * (if lv == "good" then 0.055 else 0.15)
			end
			if forI == s.i and s.t >= aim then
				p = true
				aim = math.huge
			end
		end
		s:step(DT, p)
	end
	return s:score(), s
end
local woods = ItemsOk and Items.woods or { "twig", "ash", "oak", "birch", "willow", "heartwood", "yew", "stormpine", "emberwood", "ghostwood" }
local cores = ItemsOk and Items.cores or { "none", "feather" }
local function tierOf(id) return ItemsOk and Items.materials[id] and Items.materials[id].tier or 1 end
local function row(name, ...)
	local s = string.format("%-22s", name)
	for _, v in { ... } do s ..= string.format(" %5.2f", v) end
	print(s)
end
print("score of: good, casual, casual+assist, idle, button-masher")
for _, w in woods do
	local t = tierOf(w)
	local g, gs = carve(w, t, "good", true)
	local gp = carve(w, t, "good", false)
	local c, a, i, m = carve(w, t, "casual", true), carve(w, t, "casual", true, 1), carve(w, t, "idle"), carve(w, t, "mad")
	row("carve " .. w, g, c, a, i, m, gp)
	check(Carve.TRICKS[w], w .. " has no trick")
	check(g > 0.8 and gp > 0.8, "carve " .. w .. ": good player should shine")
	check(c < g + 0.01 and c > 0.3, "carve " .. w .. ": casual out of band")
	check(a >= c - 0.03, "carve " .. w .. ": assist must help")
	check(i < 0.45 and m < 0.3, "carve " .. w .. ": idling or ramming pays")
	check(gs.t < 16, "carve too long")
end
for _, id in cores do
	local t = tierOf(id)
	local g, gs = core(id, t, "good")
	local c, a, i, m = core(id, t, "casual"), core(id, t, "casual", 1), core(id, t, "idle"), core(id, t, "mad")
	row("core " .. id, g, c, a, i, m, gs.t)
	check(g > 0.78, "core " .. id .. ": good player should shine")
	check(c > 0.3, "core " .. id .. ": casual hopeless")
	check(a >= c - 0.03, "core " .. id .. ": assist must help")
	if id ~= "none" and id ~= "unicorn_given" then check(i < 0.62, "core " .. id .. ": idling pays") end
	check(m < 0.6, "core " .. id .. ": mashing pays")
end
local runes = ItemsOk and Items.runes or {}
for _, ru in runes do
	local g, gs = bind(ru.glyph, 3, "good", 0.3)
	local gp = bind(ru.glyph, 3, "good", 0.3, true)
	local c, a, i, m = bind(ru.glyph, 3, "casual", 0.3), bind(ru.glyph, 3, "casual", 0.3, false, 1), bind(ru.glyph, 3, "idle", 0.3), bind(ru.glyph, 3, "mad", 0.3)
	row("bind " .. ru.id, g, c, a, i, m, gp, gs.t)
	check(g > 0.8 and gp > 0.75, "bind " .. ru.id .. ": good player should shine")
	check(a >= c - 0.03 and i < 0.2 and m < 0.4, "bind " .. ru.id .. ": assist/idle/mash")
	local hard = bind(ru.glyph, 6, "good", 1)
	check(hard > 0.62, "bind " .. ru.id .. ": impossible at tier 6 (" .. hard .. ")")
end
for _, id in cores do
	local t = tierOf(id)
	local g, c, a, i, m = flick(id, t, "good"), flick(id, t, "casual"), flick(id, t, "casual", 1), flick(id, t, "idle"), flick(id, t, "mad")
	row("flick " .. id, g, c, a, i, m)
	check(g > 0.8 and c < g and a >= c and i == 0 and m < 0.35, "flick " .. id)
end
-- odd input must never break the maths
for _, dt in { 0.001, 0.05, 0.25 } do
	local s = Carve.new({ wood = "nonsense", tier = 9 })
	local c, b, f = Core.new({ core = "nonsense_given" }), Bind.new({ glyph = { { 0.5, 0.1 }, { 0.5, 0.9 } } }), Flick.new({})
	for _ = 1, 60 do
		s:step(dt, { y = 9 })
		c:step(dt, { x = -50, y = 50, pinch = true })
		b:step(dt, { px = 40, py = -3, down = true })
		f:step(dt, true)
	end
	for _, q in { s, c, b, f } do check(q:score() == q:score() and q:score() >= 0 and q:score() <= 1, "score out of range at dt " .. dt) end
end
print(if fails == 0 then "ui_craft: all good" else "ui_craft: " .. fails .. " failures")
if fails > 0 then require("@lune/process").exit(1) end
