--!nocheck
-- lune run tools/cast_check : how the actions of the hand in play (Feel/Poses, Feel/Motion) move. lead = how long the wrist starts after the arm; swing = how far the wrist goes past where it stops; corner = the hardest change of speed of the hand, studs/s². Owner: hands.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local cache = {}
local function load(p) if not cache[p] then cache[p] = luau.load(fs.readFile("src/client/Feel/" .. p .. ".luau"), { debugName = p, environment = setmetatable({ CFrame = R.CFrame, Vector3 = R.Vector3, require = function(s) return load((string.gsub(s, "^%./", ""))) end }, { __index = getfenv() }) })() end return cache[p] end
local Poses, Motion = load("Poses"), load("Motion")
for _, name in { "cast", "castbig", "charge", "ward", "chop", "saw", "offer", "drink", "draw", "flick" } do
	local a = Poses.actions[name]
	local base = Poses.right[if name == "chop" or name == "saw" then "haft" else "wand"]
	local line = string.format("%-8s", name)
	for _, old in { true, false } do
		local cur, m, last, lv, corner = table.clone(base), Motion.new(), nil, nil, 0
		local path, up = {}, {}
		for f = 1, math.floor((a.dur + 0.5) * 60) do
			local t = f / 60
			local goal = if t >= a.dur then base elseif old then Poses.track(a.R, a.dur, t, base, a.absR) else Motion.track(Poses, a.R, a.dur, t, base, a.absR)
			if old then Poses.lerp(cur, goal, 1 - math.exp(-38 / 60), cur) else m:step(cur, goal, 1 / 60, t < a.dur) end
			local p = R.Vector3.new(cur[1], cur[2], cur[3])
			if last then
				local v = (p - last) * 60
				if lv then corner = math.max(corner, (v - lv).Magnitude * 60) end
				lv = v
			end
			last = p
			path[f], up[f] = (p - R.Vector3.new(base[1], base[2], base[3])).Magnitude, cur[7] - base[7]
		end
		local function onset(list) local top = 0 for i = 1, 12 do top = math.max(top, math.abs(list[i] or 0)) end for i, v in list do if math.abs(v) > top * 0.3 and top > 0 then return i / 60 end end return 0 end
		local tail = 0
		for f = math.floor(a.dur * 60), #up do tail = math.max(tail, math.abs(up[f])) end
		line ..= string.format("  %s: lead %4.0f ms  swing after %4.1f deg  corner %5.0f", if old then "OLD" else "NEW", 1000 * (onset(up) - onset(path)), tail, corner)
	end
	print(line)
end
