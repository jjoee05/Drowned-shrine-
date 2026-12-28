--!nocheck
-- lune run tools/feel_pose <spec json> → world matrices of every hand/prop bone, as the player's camera sees them (used by tools/feel_view.mjs). Owner: controls.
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
local function rigOf(name)
	local d = Rig.def(name) or error("no model " .. name)
	return setmetatable({ name = name, d = d, scale = 1, pose = {}, world = {} }, Rig)
end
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
		local keys = act and (if side == 1 then act.R else act.L)
		if keys then pose = Poses.track(keys, act.dur, s.t or 0, pose, if side == 1 then act.absR else act.absL) end
		local rig = rigOf(if side == 1 then "hands_right" else "hands_left")
		if side == -1 and act and act.two then
			pose = table.clone(pose)
			Hands.second(pose, rightGrip, view, 1, 1, act.two[3], Hands.firm(act.two, s.t))
		end
		rig:solve(Hands.apply(rig, pose, side, view, 1, 1))
		local function add(r)
			local b = {}
			for n, cf in r.world do b[n] = { cf:GetComponents() } end
			table.insert(cell, { model = r.name, bones = b })
		end
		if side == 1 then rightGrip = rig.world.Grip end
		add(rig)
		if name then
			local prop = rigOf(name)
			prop:solve(Hands.propAt(held, prop, rig.world.Grip, side, 1, view, R.CFrame.new()))
			add(prop)
		end
	end
	table.insert(out, cell)
end
print(serde.encode("json", out))
