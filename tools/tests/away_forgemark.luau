--!nocheck
-- lune run tools/tests/away_forgemark : the burnt rune on every wand model with every rune: it sits on the wood, follows the hand, costs little. Owner: forge.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local fails, cache = 0, {}
local function check(ok, msg) if not ok then fails += 1 if fails < 20 then print("FAIL " .. msg) end end end
local moved = 0
local ws = { BulkMoveTo = function(_, ps, cs) moved += #ps for i, p in ps do p.CFrame = cs[i] end end }
local function load(n)
	if not cache[n] then
		cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance, workspace = ws,
			require = function(s) return load((string.gsub(s, "^%./", ""))) end } })()
	end
	return cache[n]
end
local Mark, Items, Grip = load("ForgeMark"), load("Items"), load("ForgeGrip")
local models, most = 0, 0
for m, g in Grip do
	models += 1
	for _, r in Items.runes do
		local s = Mark.strokes(m, r.id, 1, 1)
		check((#s > 0) == (r.id ~= "none"), m .. " " .. r.id .. ": strokes " .. #s)
		for _, k in s do
			local p = k.cf.Position
			local d = math.sqrt(p.X * p.X + p.Y * p.Y)
			check(d > 0.02 and d < 0.25 and math.abs(p.Z) < 0.36, `{m} {r.id}: a stroke is off the grip ({d}, {p.Z})`)
			check(k.cf.UpVector:Dot(R.Vector3.new(p.X, p.Y, 0).Unit) > 0.3, `{m} {r.id}: a stroke is on edge`)
		end
	end
end
check(Mark.look({ rune = "none" }) == nil and Mark.look(nil) == nil, "a plain stick has no mark")
for _, p in Items.patterns or {} do
	local l = Mark.look({ rune = "spark", pattern = p.id, scores = { bind = 0.9 } })
	check(l and l.metal == (p.grip == "brass" or p.grip == "carved") and l.neat == 0.9, "look for " .. tostring(p.id))
end
for _, r in Items.runes do
	local model = R.Instance.new("Model")
	local rig = { name = "wand_f", scale = 0.5, model = model, applied = 0, apply = function(self) self.applied += 1 end }
	local n = Mark.dress(rig, Mark.look({ rune = r.id, handle = "brass" }))
	most = math.max(most, n)
	if n > 0 then
		rig:apply(R.CFrame.new(10, 5, 3) * R.CFrame.Angles(0.3, 1, 0))
		check(rig.applied == 1, "the wand itself must still move")
		for _, p in model:GetChildren() do check((p.CFrame.Position - R.Vector3.new(10, 5, 3)).Magnitude < 0.25, r.id .. ": left behind") check(p.Anchored and not p.CanCollide and not p.CanQuery, "solid mark") end
	end
end
local Models = require("../../src/shared/gen/Models")
for _, r in Items.runes do check(r.id == "none" or Models["forge_iron_" .. r.id] ~= nil, r.id .. ": this rune has no branding iron. Run node art/build.mjs") end
local a, b = Mark.strokes("wand_f", "spark", 1, 1), Mark.strokes("wand_f", "spark", 1, 0.3)
local off = 0
for i = 1, #a do off = math.max(off, (a[i].cf.Position - b[i].cf.Position).Magnitude) end
check(off > 0.008, "a poor hand should show: " .. off)
print(`away_forgemark: {models} wands x {#Items.runes} runes, at most {most} parts with brass` .. (if fails == 0 then ", all good" else `, {fails} failures`))
if fails > 0 then process.exit(1) end
