--!nocheck
-- lune run tools/tests/away_forge : the furnace's performance ends, stays in range and never jumps, for every rune and wand, at any frame rate. Owner: forge.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 if fails < 30 then print("FAIL " .. msg) end end end
local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance }
local cache = {}
local function load(n)
	if not cache[n] then
		local e = table.clone(env)
		e.require = function(s) return load((string.gsub(s, "^%./", ""))) end
		cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = e })()
	end
	return cache[n]
end
local Heat, Show, ForgeRig, Grip = load("ForgeHeat"), load("ForgeShow"), load("ForgeRig"), load("ForgeGrip")
local Items = require("../../src/shared/Items")
-- 1 colour of iron: black when cold, then red leads, and every step brighter than the last once it glows
local last = -1
for i = 0, 100 do
	local r, g, b, gl = Heat.iron(i / 100)
	check(r >= 0 and r <= 1 and g >= 0 and g <= 1 and b >= 0 and b <= 1 and gl >= 0 and gl <= 1, "iron out of range at " .. i)
	local lum = 0.3 * r + 0.59 * g + 0.11 * b
	if i >= 42 then
		check(lum >= last - 1e-6, "iron gets darker while heating at " .. i)
		check(r >= g and g >= b, "iron is not red > green > blue at " .. i)
	end
	last = lum
end
do
	local r, _, _, gl = Heat.iron(0)
	check(gl == 0 and r < 0.4, "cold iron should be black and dull")
	local prev = 2
	for _, pc in Heat.PIECES do
		local t = Heat.along(1, pc[2])
		check(t < prev, "the iron should cool toward the handle at " .. pc[1])
		prev = t
	end
	check(prev < 0.4, "the iron at the handle should not glow: " .. prev)
end
-- 2 the whole performance on the real map
local Kit = require("../../world/lib/Kit")
local map = require("../../world/Forge")(Kit)
local folder = R.Instance.new("Folder")
folder.Parent = map
local rig = ForgeRig.bind(map, "spark", folder)
local KNOWN = {}
for n in string.gmatch(string.match(fs.readFile("src/client/ForgeView.luau"), "local STAND_IN = (%b{})"), "([%w_]+) = {") do KNOWN[n] = true end
local function good(cf) for _, v in { cf:GetComponents() } do if v ~= v or math.abs(v) > 1e5 then return false end end return true end
local ACTS = { "arrive", "stoke", "swallow", "chew", "hush", "spit", "ready", "brand", "pour", "cool", "done" }
local function run(name, glyph, grip, o, dt, limit)
	local show = Show.new(rig.stage, { metal = o.metal, short = o.short, glyph = glyph, grip = grip, temper = o.temper, sulky = o.sulky, eager = o.eager, gulps = o.gulps, keepHot = o.keepHot })
	local t, seen, order, pumped, brandAt, sulks, prev, prevB = 0, {}, 0, 0, nil, 0, nil, nil
	while show.act ~= "done" and t < limit do
		if show.act == "stoke" then
			if o.heat then show:heat(math.min(1, (t - 2) / 3)) elseif t - pumped >= (o.beat or 0.62) then
				pumped = t
				show:pump(1)
			end
		elseif show.act == "ready" then brandAt = brandAt or t end
		if brandAt then show:brand((t - brandAt) / 3) end
		for _, e in show:step(dt) do
			if e.kind == "fx" then check(Show.FX[e.name] ~= nil, name .. ": no such effect " .. e.name) check(e.n >= 1 and e.n <= 100, name .. ": odd amount " .. e.name)
			elseif e.kind == "sound" then check(KNOWN[e.name], name .. ": no stand-in for the sound " .. e.name)
			elseif e.kind == "view" then check(Show.VIEWS[e.name] ~= nil, name .. ": no such view " .. e.name)
			elseif e.kind == "sulk" then sulks += 1
			elseif e.kind == "act" then
				seen[e.name] = true
				local i = table.find(ACTS, e.name)
				check(i and i >= order, name .. ": " .. e.name .. " out of order")
				order = i or order
			end
		end
		t += dt
		local out = show.out
		check(good(out.iron) and good(out.dish) and good(out.body) and good(out.wand), name .. ": NaN in " .. show.act)
		check(out.door >= -0.01 and out.door <= 150.01, name .. ": door at " .. out.door)
		check(out.bellows >= -0.001 and out.bellows <= 0.85, name .. ": bellows at " .. out.bellows)
		check(out.coal >= 0 and out.coal < 2, name .. ": coals at " .. out.coal)
		check(out.fire >= 0 and out.fire < 7, name .. ": light at " .. out.fire)
		for _, f in show:flows() do check(good(f.at) and f.rate >= 0 and f.rate <= 80, name .. ": flow " .. f.id) end
		-- nothing teleports: the iron while it can be seen, and the ball of brass
		if dt <= 1 / 50 then
			if prev and not out.gone and not show.wasGone then check((out.iron.Position - prev).Magnitude < 3.2, name .. ": the iron jumps " .. (out.iron.Position - prev).Magnitude .. " in " .. show.act .. " at " .. show.at) end
			if prevB and out.blob then check((out.blob.p - prevB).Magnitude < 3, name .. ": the brass jumps in " .. show.act) end
		end
		show.wasGone = out.gone
		prev, prevB = out.iron.Position, out.blob and out.blob.p or nil
	end
	check(show.act == "done", name .. ": never finished, stuck in " .. show.act)
	return show, t, seen, sulks
end
local function glyphOf(id) for _, r in Items.runes do if r.id == id then return r.glyph end end end
local _, full = run("full", glyphOf("spark"), Grip.wand_f_fine, { metal = true }, 1 / 60, 60)
local _, short = run("short", glyphOf("spark"), Grip.wand_f_fine, { metal = true, short = true }, 1 / 60, 60)
print(string.format("full show %.1f s, short %.1f s (tracing the rune takes 3 s of both)", full, short))
check(full > 15 and full < 30, "full length " .. full)
check(short < full - 7, "the short one is not short")
for _, r in Items.runes do run("rune " .. r.id, r.glyph, Grip.wand_a, { metal = r.id ~= "none" }, 1 / 60, 60) end
for w, g in Grip do
	local show = run(w, glyphOf("crown"), g, { metal = true, short = true }, 1 / 60, 60)
	for _, s in show.path do
		local p = show:onGrip(s.a[1], s.a[2], 0)
		local r = math.sqrt(p.X ^ 2 + p.Y ^ 2) / rig.S
		check(r > 0.02 and r < 0.3, w .. ": the rune is " .. r .. " from the axis")
		check(math.abs(p.Z) / rig.S < 0.36, w .. ": the rune runs off the grip")
	end
end
for _, dt in { 1 / 20, 1 / 30, 1 / 144 } do run("dt " .. dt, glyphOf("moon"), Grip.wand_j_fine, { metal = true }, dt, 60) end
run("no metal", glyphOf("leaf"), Grip.wand_c_fine, { metal = false }, 1 / 60, 60)
run("heat()", glyphOf("leaf"), Grip.wand_c_fine, { metal = true, heat = true }, 1 / 60, 60)
-- 2b the quench: goes in, comes out cold and gold, and waits for the player when asked to
do
	for _, wait in { false, true } do
		local show = Show.new(rig.stage, { metal = true, quench = true, wait = wait, glyph = glyphOf("spark"), grip = Grip.wand_f_fine })
		local t, low, over, was, hotAt = 0, 99, false, nil, nil
		while t < 9 and show.act ~= "rest" do
			for _, e in show:step(1 / 60) do if e.kind == "quenched" then over = true end if e.kind == "fx" then check(Show.FX[e.name], "quench fx " .. e.name) end end
			t += 1 / 60
			if wait and t > 3 then
				if not hotAt then hotAt = show.out.mark.T check(show.act == "dunk" and not show.wet, "it should wait for the player") end
				show:plunge()
			end
			check(good(show.out.wand), "quench NaN")
			if was then check((show.out.wand.Position - was).Magnitude < 2.2, "the wand jumps " .. (show.out.wand.Position - was).Magnitude) end
			was = show.out.wand.Position
			low = math.min(low, (was.Y - rig.stage.bucket.Position.Y) / rig.S)
		end
		check(over, "never quenched")
		check(low < 0.62, "the rune never went under water: " .. low)
		check(show.out.mark.T < 0.05, "still hot after the bucket")
		check(t < (if wait then 7.5 else 5.2), "the quench takes " .. t)
	end
	for temper, o in { hot = { eager = true }, cold = { sulky = true }, wild = { gulps = 4 }, coiling = {} } do
		o.metal, o.temper, o.keepHot = true, temper, true
		local show = run("temper " .. temper, glyphOf("leaf"), Grip.wand_c_fine, o, 1 / 60, 80)
		check(show.out.mark.T > 0.5, temper .. ": the rune should still glow for the bucket")
	end
end
-- 3 hammering the bellows makes it sulk and is slower than keeping time
do
	local show = Show.new(rig.stage, { metal = true })
	local t, sulks = 0, 0
	while t < 12 and show.act ~= "swallow" do
		if show.act == "stoke" then show:pump(1) end
		for _ = 1, 8 do for _, e in show:step(1 / 60) do if e.kind == "sulk" then sulks += 1 end end end
		t += 8 / 60
	end
	check(sulks >= 2, "hammering should make it sulk")
	check(show.act == "stoke", "hammering should not work")
	local idle = Show.new(rig.stage, { metal = true })
	for _ = 1, 60 * 20 do idle:step(1 / 60) end
	check(idle.act == "stoke", "it should wait for air, not go on by itself")
end
-- 4 the mover puts everything back
do
	local home = {}
	for _, d in map:GetDescendants() do if d:IsA("BasePart") and d.Parent ~= folder then home[d] = { d.CFrame, d.Size, d.Transparency, d.Color } end end
	local show = Show.new(rig.stage, { metal = true, glyph = glyphOf("clover"), grip = Grip.wand_f_fine, short = true })
	for _ = 1, 200 do
		show:step(1 / 30)
		rig:draw(show.out, show, function(ps, cs) check(#ps == #cs, "parts and places do not match") for i, p in ps do p.CFrame = cs[i] end end)
		if show.act == "ready" then show:brand(1) end
	end
	rig:restore()
	local bad = 0
	for d, h in home do if (d.CFrame.Position - h[1].Position).Magnitude > 0.01 or (d.Size - h[2]).Magnitude > 0.01 or math.abs(d.Transparency - h[3]) > 0.01 or d.Color ~= h[4] then bad += 1 end end
	check(bad == 0, bad .. " parts not put back")
end
print(if fails == 0 then "away_forge: all good" else "away_forge: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
