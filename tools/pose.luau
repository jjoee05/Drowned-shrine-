--!nocheck
-- lune run tools/pose <model> <anim> <t0,t1,..> [attrsJSON] → JSON of bone world matrices per time (runs the real Anim module)
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local env = setmetatable({ CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, Vector2 = R.Vector2, warn = print,
	workspace = { GetServerTimeNow = function() return 0 end }, game = { GetService = function() return {} end } }, { __index = getfenv and getfenv() or nil })
local cache = {}
local function load(path)
	if cache[path] then return cache[path] end
	if not fs.isFile(path) then error("no file " .. path) end
	local dir = string.match(path, "^(.*)/[^/]+$")
	local e = {}
	for k, v in env do e[k] = v end
	e.require = function(s)
		if type(s) ~= "string" then error("pose: only relative string requires work in Anim modules (" .. path .. ")") end
		local p = dir
		for seg in string.gmatch(s, "[^/]+") do
			if seg == ".." then p = string.match(p, "^(.*)/[^/]+$") elseif seg ~= "." then p ..= "/" .. seg end
		end
		return load(fs.isFile(p .. ".luau") and p .. ".luau" or p .. "/init.luau")
	end
	cache[path] = luau.load(fs.readFile(path), { debugName = path, environment = e })()
	return cache[path]
end
local model, anim, times, attrs = process.args[1], process.args[2] or "idle", process.args[3] or "0", process.args[4]
attrs = attrs and serde.decode("json", attrs) or {}
local Rig = load("src/shared/Rig.luau")
local d = if process.env.BEAST then { bones = {}, order = {}, pieces = {}, height = 1 } else Rig.def(model) or error("no model " .. model) -- BEAST: a made animal (beasts/*.py) has only its own skeleton
if process.env.SKEL then -- a made person's own skeleton { bone = { parent, x, y, z } }, the way client/SkinRig does it
	local own = serde.decode("json", fs.readFile(process.env.SKEL))
	if process.env.BEAST then -- parents before their children
		local function put(n)
			if d.bones[n] then return end
			local q = own[n]
			if q[1] ~= "" then put(q[1]) end
			d.bones[n] = { name = n, parent = if q[1] ~= "" then q[1] else nil, pos = R.Vector3.new(q[2], q[3], q[4]), off = R.CFrame.new() }
			table.insert(d.order, n)
		end
		for n in own do put(n) end
	end
	for n, q in own do if not d.bones[n] then d.bones[n] = { name = n, parent = q[1], pos = R.Vector3.new(q[2], q[3], q[4]), off = R.CFrame.new() } table.insert(d.order, n) end end
	for n, b in d.bones do
		local q = own[n]
		if q then
			local pos, par = R.Vector3.new(q[2], q[3], q[4]), own[q[1]]
			b.pos, b.parent = pos, if q[1] ~= "" then q[1] else nil
			b.off = R.CFrame.new(if par then pos - R.Vector3.new(par[2], par[3], par[4]) else pos)
		end
	end
end
local rig = setmetatable({ name = model, d = d, look = { groups = {}, colors = {} }, scale = 1, pose = {}, world = {}, mem = {}, person = process.env.SKEL and model or nil, items = {}, root = R.CFrame.new(), setColor = function() end, showGroup = function() end, pieces = function() return {} end }, Rig)
local fn = fs.isFile("src/client/Anim/" .. model .. ".luau") and load("src/client/Anim/" .. model .. ".luau") or function() end
if fs.isFile("src/client/Anim/hands_gestures.luau") then load("src/client/Anim/hands_gestures.luau") end -- the hall's two gestures (hands)
local out, want = {}, {}
for t in string.gmatch(times, "[^,]+") do table.insert(want, tonumber(t)) end
local s = { anim = anim, animT = 0, speed = attrs.Speed or (anim == "walk" and 7 or anim == "run" and 14 or 0), tells = {}, seed = attrs.Seed or 3, mood = attrs.Mood, attr = function(n) return attrs[n] end, who = attrs.Who_, root = R.CFrame.new() }
for _, x in attrs.Tells or {} do s.tells[x] = true end
if attrs.LookAt then s.lookAt = R.Vector3.new(attrs.LookAt[1], attrs.LookAt[2], attrs.LookAt[3]) end
if attrs.Aim then s.aim = R.Vector3.new(attrs.Aim[1], attrs.Aim[2], attrs.Aim[3]) end
local t, i, dt = 0, 1, 1 / 60
while i <= #want do -- simulate so that blending behaves
	s.animT = t
	if s.speed > 0 then -- somebody walking really goes somewhere: a second to set off, and to stop at attrs.Stop
		local want = if attrs.Stop and t > attrs.Stop then 0 else s.want or s.speed
		s.want = s.want or s.speed
		s.now = (s.now or 0) + (want - (s.now or 0)) * math.min(1, dt * 6)
		s.go = (s.go or 0) + s.now * dt
		s.speed = math.max(s.now, 1e-6)
		s.root = R.CFrame.new(0, 0, -s.go)
	end
	fn(rig, s, t + 10, dt)
	if t >= want[i] - 1e-6 then
		rig:solve(rig.mem.rootOffset or R.CFrame.new())
		local b = {}
		for n, cf in rig.world do b[n] = { cf:GetComponents() } end
		table.insert(out, b)
		i += 1
	end
	t += dt
end
print(serde.encode("json", out))
