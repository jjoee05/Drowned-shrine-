--!nocheck
-- lune run tools/spin_check : during the palm spin, how near the wand comes to the open palm. gap = the nearest any part of the wand over the hand gets to the skin's plane, in wand units (a hand is 1.9 long); under zero it is inside the hand. Owner: hands.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local cache = {}
local function load(n) if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end return cache[n] end
local T, P = load("WandTricks"), load("HandPose")
for l in string.gmatch("abcdefghij", ".") do
	local w = T.new("wand_" .. l .. "_fine")
	while not w:prepare() do end
	local gap, at, inside = 9, 0, 0
	for t = 0.5, 1.2, 0.01 do
		w.act = { name = "spin", q = T.TRICKS.spin, t = t }
		w.clock = t
		local o = w:pose()
		for z = -2.75, 0.45, 0.05 do
			local p = o.hand:PointToObjectSpace(o.wand * R.Vector3.new(0, 0, z))
			if math.abs(p.Y) < 0.42 and p.Z < 0.1 and p.Z > -1.35 then
				local g = -p.X - 0.16 - P.radius(w.sk, z, 0)
				if g < gap then gap, at = g, t end
			end
		end
	end
	print(string.format("wand %s  gap %.2f at %.2f s %s", l, gap, at, if gap < 0 then "IN THE HAND" else ""))
end
