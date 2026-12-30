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
			table.insert(cell, { model = r.name, bones = b, scale = r.scale })
		end
		local grip = rig.world.Grip
		if s.old or side == 1 and held.kind == "wand" then add(rig) else
			local q = rigOf(if side == 1 then "hand_fine_right" else "hand_fine_left")
			local r = {}
			grip = poseFine(r, pose, side, view, 1, name ~= nil)
			q.scale, q.pose = HS, r.pose
			q:solve(r.root)
			add(q)
		end
		if side == 1 then rightGrip = grip end
		if name then
			local prop = rigOf(name)
			prop:solve(Hands.propAt(held, prop, grip, side, 1, view, R.CFrame.new()))
			add(prop)
		end
	end
	table.insert(out, cell)
end
print(serde.encode("json", out))
