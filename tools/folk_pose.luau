--!nocheck
-- lune run tools/folk_pose <in.json> <out.json> : the real people moved by the game's own code (client/Anim/customer on the measured skeletons of build/folk/bones.json). Owner: characters.
-- in = [{ who, anim, times=[..], attrs, mood, speed, seed, look=[x,y,z], voice = seconds of speech or nil, tone, before = {anim, seconds} }] -> out = [[ {bone:[12 numbers]} per time ]]
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local base = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum }
local Pose = { cache = {} }
function Pose.load(path)
	if Pose.cache[path] then return Pose.cache[path] end
	local dir = string.match(path, "^(.*)/[^/]+$")
	local e = setmetatable(table.clone(base), { __index = getfenv() })
	e.require = function(s)
		local p = dir
		for seg in string.gmatch(s, "[^/]+") do
			if seg == ".." then p = string.match(p, "^(.*)/[^/]+$") elseif seg ~= "." then p ..= "/" .. seg end
		end
		return Pose.load(p .. ".luau")
	end
	Pose.cache[path] = luau.load(fs.readFile(path), { debugName = path, environment = e })()
	return Pose.cache[path]
end
if fs.isFile("src/client/Anim/hands_gestures.luau") then Pose.load("src/client/Anim/hands_gestures.luau") end -- the hall's two gestures
if not fs.isFile("build/folk/bones.json") then error("first: python3 tools/folk_bones.py (unpacks assets/people into build/folk)", 0) end
local bones = serde.decode("json", fs.readFile("build/folk/bones.json"))
local Girth = Pose.load("src/shared/FolkGirth.luau")
local Way = Pose.load("src/shared/PeopleWay.luau")
Pose.people = {}
for n in bones do table.insert(Pose.people, n) end
table.sort(Pose.people)
local CF, V3 = R.CFrame.new, R.Vector3.new
local defs = {}
local function def(who)
	if defs[who] then return defs[who] end
	local d = { bones = {}, order = {}, pieces = {}, height = 5.6 }
	for _, b in bones[who] do
		local par = b[2] and d.bones[b[2]]
		local off = V3(b[3], b[4], b[5])
		d.bones[b[1]] = { name = b[1], parent = b[2], off = CF(off), pos = (par and par.pos or V3(0, 0, 0)) + off }
		table.insert(d.order, b[1])
	end
	defs[who] = d
	return d
end
-- a person who can be stepped: P:step(dt) moves him, P.rig.world holds the bones after P:solve()
function Pose.new(who, q)
	q = q or {}
	local anim = Pose.load("src/client/Anim/customer.luau")
	local Rig = Pose.load("src/shared/Rig.luau")
	local look = { person = who, groups = q.groups or {}, colors = {} }
	local rig = setmetatable({ name = "customer", person = who, corners = q.corners ~= false, d = def(who), look = look, scale = 1, pose = {}, world = {}, mem = {}, items = {}, root = CF(),
		showGroup = function(self, k, v) self.look.groups[k] = v end, setColor = function() end, pieces = function() return {} end }, { __index = Rig })
	local attrs = q.attrs or {}
	local s = { who = Way[who], girth = Girth[who], anim = "idle", animT = 0, speed = 0, tells = {}, seed = q.seed or 7, mood = q.mood, attr = function(n) return attrs[n] end, root = CF() }
	local P = { rig = rig, s = s, t = 0, attrs = attrs }
	function P:play(name) s.anim, self.t0 = name, self.t end
	function P:step(dt)
		self.t += dt
		s.animT = self.t - (self.t0 or 0)
		if s.speed > 0 then s.root *= CF(0, 0, -s.speed * dt) end
		anim(rig, s, self.t + 10, dt)
	end
	function P:solve()
		rig:solve(CF())
		return rig.world
	end
	return P
end
if string.find(process.args[1] or "", "%.json$") then
	local all = {}
	for _, q in serde.decode("json", fs.readFile(process.args[1])) do
		if q.who == "ambrose" then q.groups = q.groups or { extra = "staffL" } end -- in the film he holds his staff as he does in the game
		local P = Pose.new(q.who, q)
		P.s.lookAt = V3(table.unpack(q.look or { 0.4, 5, -7 }))
		if q.guard then P.attrs.Guard, P.attrs.Holding = true, "wand" end
		if q.before then
			P:play(q.before[1])
			while P.t < q.before[2] do P:step(1 / 60) end
		end
		local t0, i, frames = P.t, 1, {}
		if q.wand then P.attrs.Holding = "wand" end
		P.attrs.Lock = q.lock
		if q.aim then P.s.aim = V3(table.unpack(q.aim)) end
		P.attrs.Fed, P.attrs.Going = q.fed, q.going
		P:play(q.anim)
		P.s.speed = q.speed or 0
		local dt = 1 / 60
		while i <= #q.times do
			local at = P.t - t0
			P.rig.mem.voice = if q.voice and at < q.voice then math.abs(math.sin(at * 13)) * 0.8 else nil
			P.rig.mem.tone = q.tone
			if q.text then -- the line as it is really said in the game
				local FV, W = Pose.load("src/client/FolkVoice.luau"), Pose.load("src/shared/FolkWords.luau")
				q.plan = q.plan or FV.plan(W, q.text, FV.person(Way[q.who], 1, q.who), FV.manner(q.text, q.mood), 6)
				local on, mem = at < q.plan.len, P.rig.mem
				mem.voice, mem.asking = nil, nil
				if on then mem.voice, mem.asking = FV.at(q.plan, at) end
				if mem.asking == 0 then mem.asking = nil end
				mem.tone, mem.line, mem.lineT = q.plan.manner, on and FV.score(q.plan) or nil, at
			end
			if P.s.speed > 0 then P.s.lookAt = P.s.root * V3(0.4, 5, -7) end
			if q.stop then -- walks, slows down like server/Customers and stands: stop = when he has arrived
				local left = q.stop - at
				P.s.speed = if left > 0 then (q.speed or 4.4) * math.clamp(left / 0.55, 0.12, 1) else math.max(0, P.s.speed - 14 * dt)
				if left <= 0 and P.s.anim == "walk" then P:play("idle") end
			end
			P:step(dt)
			if at + dt >= q.times[i] then
				local w = {}
				for n, cf in P:solve() do w[n] = { cf:GetComponents() } end
				table.insert(frames, w)
				i += 1
			end
		end
		table.insert(all, frames)
	end
	fs.writeFile(process.args[2], serde.encode("json", all))
end
return Pose
