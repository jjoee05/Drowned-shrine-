--!nocheck
-- lune run tools/walk_check : the walk along the long bench (Shared/CraftWalk) as the eye goes through it, played at the speed client/CraftStage plays it. For each stretch between two games: how long, and how much of it nothing moves. Owner: hands.
local fs, serde, luau, R = require("@lune/fs"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local cache = {}
local function load(n) if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end return cache[n] end
local Walk, Play = load("CraftWalk"), load("CraftPlay")
local m = {}
for _, k in serde.decode("json", fs.readFile("build/maps/" .. (require("@lune/process").env.PLACE or "Workroom") .. ".json")).markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local w = Walk.new(m.Origin, m.WandRest, 4)
local names = { "carve", "core", "bind", "flick" }
print("HOLD", Play.HOLD.carve, Play.HOLD.core, Play.HOLD.bind, Play.HOLD.flick, "LENGTH", Walk.LENGTH)
for i = 1, 3 do
	local a = Play.EXIT(names[i], ({ "carve", "catch", "brand" })[i])
	local b = Play.HOLD[names[i + 1]]
	for _, how in { "BEFORE", "NOW" } do
		local t, clock, v, haste, stir, prev, still = a, 0, 0, 1, 9, nil, 0
		while t < b - 0.02 and clock < 60 do
			local gap = b - t
			v += (math.min(1 + 0.28, gap * 6 + 0.1) - v) * math.min(1, 7 / 60)
			if how == "NOW" then local h = Walk.haste(stir) haste = if h < haste then h else haste + (h - haste) * 5 / 60 end
			local d = math.min(b - t, v * haste / 60)
			t += d
			clock += 1 / 60
			local o = w:at(t)
			if prev then stir = w:stir(prev, o, d) if stir * d * 60 < 0.12 then still += 1 / 60 end end
			prev = o
		end
		print(string.format("%-5s → %-5s %-6s %4.1f s, of which %4.1f s nothing moves", names[i], names[i + 1], how, clock, still))
	end
end
