--!nocheck
-- lune run tools/feel_pose <spec json> → world matrices of every hand/prop bone, as the player's camera sees them (used by tools/feel_view.mjs). Owner: controls.
-- The fine hands: the lines of client/Viewmodel itself are run, so this shows what the game shows. "old": true = the simple hands.
-- spec = [{right="wand_c", left="lantern_hand", action="cast", t=0.13}, ...]
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum }
local cache = {}
local function load(path)
	if cache[path] then return cache[path] end
	local dir = string.match(path, "^(.*)/[^/]+$")
	local e = setmetatable(table.clone(env), { __index = getfenv() })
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
local Rig, Poses, Hands = load("src/shared/Rig.luau"), load("src/client/Feel/Poses.luau"), load("src/client/Feel/Hands.luau")
local Motion = load("src/client/Feel/Motion.luau")
local Carry, FMaths = load("src/client/Feel/Carry.luau"), load("src/client/Feel/Maths.luau")
local Gait = load("src/client/Feel/Gait.luau")
local Hold = if process.env.NOHOLD == "1" then nil else load("src/client/Feel/Hold.luau") -- held: the button stays down
local OLD = process.env.OLD == "1" -- as the hands moved until 30 Dec 22:30: straight from key to key
local function played(keys, dur, t, base, abs, firm, hold) -- the pose t seconds into an action, as client/Viewmodel gets there, frame by frame
	local cur, m, now, last = table.clone(base), Motion.new(), 0, base
	if abs and keys[1][1] == 0 then cur = Poses.resolve(keys[1], base, abs) end -- it goes on from where another action left off
	while now < t - 1e-6 do
		now += 1 / 60
		local goal = if now >= dur and not hold then base elseif OLD then Poses.track(keys, dur, now, base, abs) else Motion.track(Poses, keys, dur, if hold then math.min(now, hold) else now, base, abs, nil, firm)
		last = goal
		if OLD then Poses.lerp(cur, goal, 1 - math.exp(-38 / 60), cur) else m:step(cur, goal, 1 / 60, hold ~= nil or now < dur) end
	end
	return cur, last
end
-- { walk = 0 (walks) .. 1 (runs), t = seconds since setting off, stop = when it stops } or { stand = seconds }: carrying, as client/Viewmodel does it
local swings = {}
local Riding = load("src/client/Feel/Riding.luau")
local function eyeAt(kind, t) -- a made-up ride: 62 studs a second, a gallop under it; a long bend; a leap
	local up = 0.42 * math.sin(t * 2 * math.pi * 2.3) + 0.12 * math.sin(t * 4 * math.pi * 2.3 + 1)
	local x, roll = 0, 0
	if kind == "lean" then x, roll = 9 * math.sin(t * 1.4), -0.38 * math.sin(t * 1.4 + 0.3) end
	if kind == "leap" then
		local u = math.clamp((t - 1.2) / 1.5, 0, 1)
		if u > 0 and u < 1 then up = 0 end
		up += 7 * 4 * u * (1 - u)
	end
	return R.CFrame.new(x, 5 + up, -62 * t) * R.CFrame.Angles(0, 0, roll)
end
local function ridden(s, base, side, hung)
	local p, r, now = table.clone(base), Riding.new(), 0
	while now < s.t + 2 do now += 1 / 60 r:step(1 / 60, eyeAt(s.ride, now - 2), 0) end
	r:add(p, side, hung)
	swings[side] = r.hang
	return p
end
local function carried(s, base, side, hung)
	local p = table.clone(base)
	local seed = s.seed or 1
	local function random() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
	local c, st, sp, now = Carry.new(random), Gait.stride(), 0, 0
	local T = s.stand or s.t
	while now < T - 1e-6 do
		now += 1 / 60
		local want = if s.stand or s.stop and now > s.stop then 0 else 11 + 11 * s.walk
		sp += (want - sp) * (1 - math.exp(-9 / 60))
		Gait.advance(st, sp, true, 1 / 60)
		if hung then swings[side] = c.light and process.env.OLDLAMP ~= "1" and c:light(1 / 60) or nil end
		c:step(1 / 60, { phase = st.phase, amp = st.amp, run = s.walk or 0, ahead = sp, side = 0, grounded = true, bob = 1 })
	end
	if OLD then
		local two, amp, r = (st.phase % 2) * math.pi, st.amp, s.walk or 0
		local pump = math.sin(two)
		p[1] += math.sin(two - 0.5) * (0.035 + 0.04 * r) * amp
		p[2] += -math.cos(two * 2 - 1.1) * (0.028 + 0.032 * r) * amp - 0.1 * r + math.sin(now * 1.25) * 0.012
		p[3] += pump * 0.12 * r
		p[4] += (10 + pump * 5) * r
		p[6] += 8 * pump * r
	else c:add(p, side, if hung then 0.55 else 1, hung and process.env.OLDLAMP ~= "1") end
	return p
end
local Tricks = load("src/shared/WandTricks.luau")
local wands = {}
local function rigOf(name)
	local d = Rig.def(name) or error("no model " .. name)
	return setmetatable({ name = name, d = d, scale = 1, pose = {}, world = {} }, Rig)
end
-- client/Viewmodel's own fine tool hand
local src = fs.readFile("src/client/Viewmodel.luau")
local a = string.find(src, "local function mirror(c)", 1, true)
local b = string.find(src, "local function dress()", a, true)
local head = "local K, HANDSCALE = 1, " .. string.match(src, "local HANDSCALE = ([%d%.]+)") .. "\nlocal CF, A, V3, rad = CFrame.new, CFrame.Angles, Vector3.new, math.rad\nlocal HandPose = _HP\nlocal function moveFine(q, root, pose) q.root, q.pose = root, pose end\n"
local fe = setmetatable({ CFrame = R.CFrame, Vector3 = R.Vector3, _HP = load("src/shared/HandPose.luau") }, { __index = getfenv() })
local poseFine, handle = luau.load(head .. string.sub(src, a, b - 1) .. "\nreturn poseFine, handle", { debugName = "Viewmodel", environment = fe })()
while not handle() do end
local HS = tonumber(string.match(src, "local HANDSCALE = ([%d%.]+)"))
local out = {}
for _, s in serde.decode("json", process.args[1]) do
	local cell = {}
	local view = R.CFrame.new()
	local act = s.action and Poses.actions[s.action]
	local rightGrip
	for i, side in { 1, -1 } do
		local name = if side == 1 then s.right else s.left
		local held = Poses.heldFor(name)
		local pose = Poses.right[held.kind]
		local keys = act and (if side == 1 then act.R or act.S else act.L)
		if s.over then -- a layer on something that is held
			local o = Poses.actions[s.over]
			local ok = if side == 1 then o.R else o.L
			if ok then pose = table.clone(Poses.track(ok, o.dur, o.hold, pose, if side == 1 then o.absR else o.absL)) if Hold then Hold.add(pose, side, s.over, 0.8, 1) end end
		end
		if keys and side == 1 and s.take and s.take > 1 then keys = act.takes[s.take - 1] end
		if act and side == -1 and s.take and s.take > 1 and act.takesL then keys = act.takesL[s.take - 1] end
		local full = side == -1 and name ~= nil and act and act.H
		if full then keys = if s.take and s.take > 1 and act.takesH then act.takesH[s.take - 1] else act.H end
		local ahead
		if s.walk or s.stand then swings[side] = nil pose = carried(s, pose, side, held.hang) end
		if s.ride and process.env.NORIDE ~= "1" then pose = ridden(s, pose, side, held.hang) end
		if keys and s.sim then pose, ahead = played(keys, act.dur, s.t or 0, pose, if side == 1 then act.absR else act.absL and not full, act.firm, s.held and act.hold) if s.held and Hold then Hold.add(pose, side, s.action, math.max(0, s.t - act.hold), math.clamp((s.t - act.hold) / 0.3, 0, 1)) end elseif keys then pose = Poses.track(keys, act.dur, s.t or 0, pose, if side == 1 then act.absR else act.absL) end
		if side == 1 and not s.old and held.kind == "wand" and not (act and act.absR) then -- always: the simple hand once fooled me about "offer"
			if not string.find(name, "_fine$") then name ..= "_fine" end
			ahead = ahead or 0 -- the fine hand with its true grip, as in the game
			local w = wands[name] or Tricks.new(name)
			wands[name] = w
			while not w:prepare() do end
			w.act = nil
			if s.trick then w.act = { name = s.trick, q = Tricks.TRICKS[s.trick], t = s.t } w.clock = s.t end
			local p, q = pose, Poses.right.wand
			local o = w:pose({ x = p[1] - q[1], y = p[2] - q[2], z = p[3] - q[3], rx = p[4] - q[4] + 0.75 * (p[7] - q[7]), ry = p[5] - q[5] + 0.6 * (p[8] - q[8]), rz = p[6] - q[6] + 0.6 * (p[9] - q[9]), lx = if ahead and not OLD then math.clamp(ahead[1] - p[1], -0.5, 0.5) else nil, ly = if ahead then math.clamp(ahead[2] - p[2], -0.5, 0.5) else nil, lz = if ahead then math.clamp(ahead[3] - p[3], -0.5, 0.5) else nil })
			for _, x in { { "hand_fine_right", R.CFrame.new(o.root.Position), o.pose }, { name, o.wand, {} } } do
				local r = rigOf(x[1])
				r.pose = x[3]
				r:solve(x[2])
				local b = {}
				for n, cf in r.world do b[n] = { cf:GetComponents() } end
				table.insert(cell, { model = x[1], bones = b, scale = 1 })
			end
			continue
		end
		local rig = rigOf(if side == 1 then "hands_right" else "hands_left")
		if side == -1 and act and act.two then
			pose = table.clone(pose)
			Hands.second(pose, rightGrip, view, 1, 1, act.two[3], Hands.firm(act.two, s.t))
		end
		rig:solve(Hands.apply(rig, pose, side, view, 1, 1))
		local function add(r)
			local b = {}
			for n, cf in r.world do b[n] = { cf:GetComponents() } end
			table.insert(cell, { model = r.name, bones = b, scale = r.scale })
		end
		local grip = rig.world.Grip
		if s.old or side == 1 and held.kind == "wand" then add(rig) else
			local q = rigOf(if side == 1 then "hand_fine_right" else "hand_fine_left")
			local r = {}
			grip = poseFine(r, pose, side, view, 1, name ~= nil or side == -1 and act and act.two ~= nil, if side == -1 and act and act.two and s.right then { rightGrip * R.CFrame.new(0, -act.two[3], 0), Hands.firm(act.two, s.t) } else nil)
			q.scale, q.pose = HS, r.pose
			q:solve(r.root)
			add(q)
		end
		if side == 1 then rightGrip = grip end
		if name then
			local prop = rigOf(name)
			local h = swings[side]
			prop:solve(Hands.propAt(held, prop, grip, side, 1, view, if h and held.hang then R.CFrame.Angles(h.X, 0, h.Z) else R.CFrame.new()))
			add(prop)
		end
	end
	table.insert(out, cell)
end
print(serde.encode("json", out))
