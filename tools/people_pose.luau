--!nocheck
-- lune run tools/people_pose '<json [{trade, seed, kind, age, anim, t, attrs, tells, lookAt:[x,y,z], look, model}]>' → [{look, world={bone:[12 numbers]}}]
-- The real Looks and the real Anim, so what tools/people_line.mjs draws is what the game would pose. Owner: people.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local base = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum }
local cache = {}
local function load(path)
	if cache[path] then return cache[path] end
	local dir = string.match(path, "^(.*)/[^/]+$")
	local e = setmetatable(table.clone(base), { __index = getfenv() })
	e.require = function(s)
		local p = dir
		for seg in string.gmatch(s, "[^/]+") do
			if seg == ".." then p = string.match(p, "^(.*)/[^/]+$") elseif seg ~= "." then p ..= "/" .. seg end
		end
		return load(p .. ".luau")
	end
	cache[path] = luau.load(fs.readFile(path), { debugName = path, environment = e })()
	return cache[path]
end
local Rig, Looks = load("src/shared/Rig.luau"), load("src/shared/Looks.luau")
local out = {}
for _, q in serde.decode("json", process.args[1]) do
	local model = q.model or "customer"
	local anim = load("src/client/Anim/" .. model .. ".luau")
	local parts = {}
	local x = q.seed or 1
	local rng = function() x = (x * 1664525 + 1013904223) % 4294967296; return x / 4294967296 end
	for _ = 1, 3 do rng() end
	local look = q.look or (q.pc and Looks.pc(q.pc)) or (q.who and Looks[q.who]) or (model == "customer" and Looks.random(rng, { kind = q.kind, age = q.age, trade = q.trade })) or { groups = {}, colors = {} }
	for k, v in q.groups or {} do look.groups[k] = v end
	if q.groups and model == "customer" then Looks.finish(look) end
	local rig = setmetatable({ name = model, d = Rig.def(model), look = look, scale = look.scale or 1, pose = {}, world = {}, mem = {}, items = {}, root = R.CFrame.new(),
		showGroup = function(self, k, v) self.look.groups[k] = v end, setColor = function(self, k, v) self.look.colors[k] = v end, pieces = function(self, k)
			local l = {}
			for _, p in self.d.pieces do
				if p.id == k or p.slot == k or p.bone == k then
					parts[p.id] = parts[p.id] or {}
					table.insert(l, parts[p.id])
				end
			end
			return l
		end }, Rig)
	local s = { anim = q.anim or "idle", animT = 0, speed = q.speed or 0, tells = {}, seed = q.seed or 1, mood = q.mood, attr = function(n) return (q.attrs or {})[n] end, root = R.CFrame.new() }
	for _, n in q.tells or {} do s.tells[n] = true end
	if q.lookAt then s.lookAt = R.Vector3.new(q.lookAt[1], q.lookAt[2], q.lookAt[3]) end
	local t = 0
	while t <= (q.t or 1.2) do
		s.animT = t
		anim(rig, s, t + 10, 1 / 60)
		t += 1 / 60
	end
	rig:solve(R.CFrame.new())
	local w = {}
	for n, cf in rig.world do w[n] = { cf:GetComponents() } end
	table.insert(out, { look = look, scale = rig.scale, world = w, parts = parts })
end
print(serde.encode("json", out))
