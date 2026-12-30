--!nocheck
-- A creature of Shared/DayBeast, moved step by step by its own client/Anim exactly as client/DayWonder does it, for tools/day_film. Needs tools/beast_skel.py. Owner: day.
local fs, serde, luau, R = require("@lune/fs"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local env = setmetatable({ CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Vector2 = R.Vector2, warn = print, workspace = { GetServerTimeNow = function() return 0 end }, game = { GetService = function() return {} end } }, { __index = getfenv and getfenv() or nil })
local cache = {}
local function load(path)
	if cache[path] then return cache[path] end
	local dir, e = string.match(path, "^(.*)/[^/]+$"), {}
	for k, v in env do e[k] = v end
	e.require = function(s)
		local p = dir
		for seg in string.gmatch(s, "[^/]+") do if seg == ".." then p = string.match(p, "^(.*)/[^/]+$") elseif seg ~= "." then p ..= "/" .. seg end end
		return load(p .. ".luau")
	end
	cache[path] = luau.load(fs.readFile(path), { debugName = path, environment = e })()
	return cache[path]
end
local Rig = load("src/shared/Rig.luau")
return function(b)
	local own = serde.decode("json", fs.readFile("build/beast/" .. b.name .. "_skel.json"))
	local d = { bones = {}, order = {}, pieces = {}, height = 1 }
	local function put(n)
		if d.bones[n] then return end
		local q = own[n]
		if q[1] ~= "" then put(q[1]) end
		local pos = R.Vector3.new(q[2], q[3], q[4])
		d.bones[n] = { name = n, parent = if q[1] ~= "" then q[1] else nil, pos = pos, off = R.CFrame.new(if q[1] ~= "" then pos - d.bones[q[1]].pos else pos) }
		table.insert(d.order, n)
	end
	for n in own do put(n) end
	local rig = setmetatable({ name = b.name, d = d, look = { groups = {}, colors = {} }, scale = b.scale, pose = {}, world = {}, mem = {}, items = {}, root = R.CFrame.new(), skin = {} }, { __index = Rig })
	rig.showGroup, rig.setColor, rig._rebuild = function() end, function() end, function() end
	local fn = load("src/client/Anim/" .. b.name .. ".luau")
	local attrs
	local s = { anim = "", animT = 0, speed = 0, tells = {}, seed = 3, attr = function(n) return attrs and attrs[n] end }
	local w = { rig = rig }
	function w.step(t, dt)
		local q = b:at(t)
		if s.anim ~= q.anim then s.anim, s.animT = q.anim, 0 else s.animT += dt end
		if q.since then s.animT = q.since end
		s.root, s.speed, attrs = q.cf, q.speed / (if b.name == "dragon" or b.name == "troll" then b.scale else 1), q.attrs
		s.lookAt, s.aim = q.eye, q.aim
		fn(rig, s, 10 + t, dt)
		rig:solve(q.cf * (rig.mem.rootOffset or R.CFrame.new()))
		return q
	end
	return w
end
