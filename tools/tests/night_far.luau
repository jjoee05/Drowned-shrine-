--!nocheck
-- lune run tools/tests/night_far : what client/Missions/_far leaves out, on the real maps: walks a camera through every night place and looks at every piece
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 if bad < 12 then print("  FAIL " .. msg) end end end
local V3 = R.Vector3
for _, area in { "Area_wood", "Area_bridge", "Area_glade", "Area_church", "Area_cliffs", "Area_mountain", "Area_oak" } do
	local file = "build/maps/" .. area .. ".rbxm"
	if not fs.isFile(file) then print("no " .. file) process.exit(1) end
	local map = R.deserializeModel(fs.readFile(file))[1]
	local wrap, back = {}, {}
	local function W(i) -- a part as the client sees it: with a LocalTransparencyModifier
		if i == nil then return nil end
		if wrap[i] then return wrap[i] end
		local extra = { LocalTransparencyModifier = 0 }
		local p = setmetatable({}, { __index = function(_, k)
			if extra[k] ~= nil then return extra[k] end
			if k == "Position" then return i.CFrame.Position end
			if k == "Anchored" or k == "Transparency" then local ok, v = pcall(function() return i[k] end) return if ok then v elseif k == "Anchored" then true else 0 end
			if k == "Parent" then return W(i.Parent) end
			if k == "FindFirstChild" then return function(_, m) return W(i:FindFirstChild(m)) end end
			if k == "FindFirstChildOfClass" then return function(_, m) return W(i:FindFirstChildOfClass(m)) end end
			if k == "FindFirstChildWhichIsA" then return function(_, m) return W(i:FindFirstChildWhichIsA(m)) end end
			if k == "IsA" then return function(_, m) return i:IsA(m) end end
			if k == "GetDescendants" then return function() local r = {} for _, d in i:GetDescendants() do table.insert(r, W(d)) end return r end end
			if k == "DescendantAdded" then return { Connect = function() return { Disconnect = function() end } end } end
			return i[k]
		end, __newindex = function(_, k, v) assert(k == "LocalTransparencyModifier", "writes only what is this player's own: " .. k) extra[k] = v end })
		wrap[i], back[p] = p, i
		return p
	end
	local folder = R.Instance.new("Folder")
	map.Parent = folder
	map.Name = area
	local cam = { CFrame = R.CFrame.new() }
	local env = { workspace = { CurrentCamera = cam, FindFirstChild = function(_, m) return if m == area then W(map) else nil end }, Enum = R.Enum, math = math, table = table, string = string, type = type, typeof = typeof, setmetatable = setmetatable, next = next, pairs = pairs }
	local Far = luau.load(fs.readFile("src/client/Missions/_far.luau"), { environment = env, injectGlobals = false })()
	for _, small in { false, true } do
		local frame, keeps = nil, {}
		local C = { area = area, small = small, frame = function(_, fn) frame = fn end, keep = function(_, x) table.insert(keeps, x) return x end }
		Far.start(C)
		local marks = map.Markers:GetChildren()
		table.sort(marks, function(a, b) return a.CFrame.Position.Z > b.CFrame.Position.Z end)
		local z0 = map.Markers.Arrive1.CFrame.Position.Z
		local turns, most = {}, 0
		for _, m in marks do
			local from = cam.CFrame.Position
			for s = 1, 12 do -- twelve steps from place to place
				cam.CFrame = R.CFrame.new(from:Lerp(m.CFrame.Position + V3.new(0, 5, 0), s / 12))
				for _ = 1, 3 do frame(1 / 20) end
			end
			for _ = 1, 30 do frame(1 / 20) end -- he stands still
			local eye, gone = cam.CFrame.Position, 0
			for _, e in Far.live.list do
				local v, d = e.p.LocalTransparencyModifier, (e.at - eye).Magnitude
				check(v == 0 or v == 1, "nothing stays half there")
				if v == 1 then
					gone += 1
					local zone = area == "Area_mountain" and ((eye.Z - z0 > -95 and e.at.Z - z0 < -288) or (eye.Z - z0 < -285 and e.at.Z - z0 > -70))
					check(d > Far.NEAR or zone, `{area}: {e.p.Name} at {d} studs is gone`)
					check(zone or e.r / d < 0.0221, `{area}: {e.p.Name}, {e.r} big at {d}, is gone`)
				end
			end
			most = math.max(most, gone)
			local before = {}
			for _, e in Far.live.list do before[e] = e.p.LocalTransparencyModifier end
			for _ = 1, 20 do
				cam.CFrame = R.CFrame.new(eye + V3.new((_ % 2) * 1.5, 0, 0)) -- he sways: nothing may flicker
				frame(1 / 20)
			end
			for e, v in before do if e.p.LocalTransparencyModifier ~= v then turns[e] = (turns[e] or 0) + 1 end end
		end
		local often = 0
		for _, t in turns do if t > 3 then often += 1 end end
		check(often == 0, `{area}: {often} things flicker`)
		for _, d in map:GetDescendants() do
			if d:IsA("BasePart") and (d.Material == R.Enum.Material.Neon or d:FindFirstChildWhichIsA("Light")) then check(W(d).LocalTransparencyModifier == 0, "what glows stays") end
		end
		check(most > 20, `{area}: {most} things gone at most`)
		for _, k in keeps do if type(k) == "function" then k() end end
		for _, e in Far.live.list do check(e.p.LocalTransparencyModifier == 0, "all is there again when the night is over") end
		print(`   {area} {if small then "phone" else "tv"}: {#Far.live.list} looked after, at most {most} left out`)
	end
end
print(`night_far: {n} checks, {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 then 0 else 1)
