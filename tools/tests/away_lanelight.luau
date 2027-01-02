--!nocheck
-- lune run tools/tests/away_lanelight : client/LaneLight over the real street with Lune's own instances (they refuse a wrong property or type). Owner: bench. Nothing is drawn here.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local function signal() return { Connect = function(s, f) s.f = f return { Disconnect = function() s.f = nil end } end } end
local ws = { ChildAdded = signal(), ChildRemoved = signal(), CurrentCamera = { CFrame = R.CFrame.new(0, 5.5, -14) } }
local kids = {}
function ws:FindFirstChild(n) return kids[n] end
local L = { SetAttribute = function() end, GetAttribute = function(_, n) return if n == "ShadowLamps" then 4 else nil end, ClockTime = 9.2, GetSunDirection = function(s) local h = (s.ClockTime - 6) / 12 * math.pi return R.Vector3.new(0.917 * math.cos(h), 0.917 * math.sin(h), -0.4) end }
local render, touch, warned = signal(), false, {}
local realNew = R.Instance.new
-- workspace is a table here: a folder parented to it is only noted; world positions of attachments are kept by hand
local wp = {}
local folder = {}
local function shared(n) -- Shared modules that ask for one another (LightPlan → DayFace, SpeedPlan)
	folder[n] = folder[n] or { n = n }
	return luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = setmetatable({ script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) }, require = shared, Vector2 = R.Vector2, Vector3 = R.Vector3, Color3 = R.Color3, CFrame = R.CFrame, Enum = R.Enum }, { __index = getfenv() }) })()
end
local function load()
	return luau.load(fs.readFile("src/client/LaneLight.luau"), { debugName = "LaneLight", environment = {
		CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, NumberRange = R.NumberRange, NumberSequence = R.NumberSequence, NumberSequenceKeypoint = R.NumberSequenceKeypoint, ColorSequence = R.ColorSequence,
		Instance = { new = function(c)
			local i = realNew(c)
			return setmetatable({}, { __index = function(_, k)
				if k == "WorldPosition" then return wp[i] end
				if k == "_i" then return i end
				local v = i[k]
				return if type(v) == "function" then function(_, ...) return v(i, ...) end else v
			end, __newindex = function(_, k, v)
				if k == "WorldPosition" then assert(typeof(v) == "Vector3" and v.X == v.X) wp[i] = v
				elseif k == "Parent" and v == ws then kids[i.Name] = i
				else if type(v) == "table" then v = v._i end i[k] = v end
			end })
		end },
		workspace = ws, warn = function(m) table.insert(warned, m) end, task = { wait = function() end, spawn = function(f, ...) f(...) end },
		require = function(m) return m end,
		game = { GetService = function(_, n)
			if n == "RunService" then return { RenderStepped = render } elseif n == "Lighting" then return L elseif n == "UserInputService" then return { TouchEnabled = touch } elseif n == "GuiService" then return { IsTenFootInterface = function() return false end } end
			return { WaitForChild = function() return { WaitForChild = function() return shared("LightPlan") end, gen = { AssetIds = { images = { fx_shaft = 1, fx_streak = 2, fx_blob = 3, fx_edge = 4 } } } } end }
		end },
	} })()
end
R.implementMethod("Model", "GetBoundingBox", function(m) -- upright box round its parts; near enough for a shadow
	local lo, hi = R.Vector3.new(1, 1, 1) * 1e6, R.Vector3.new(1, 1, 1) * -1e6
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then
		local h = p.Size.Magnitude / 2
		h = R.Vector3.new(math.min(h, p.Size.X), p.Size.Y / 2, math.min(h, p.Size.Z))
		lo, hi = lo:Min(p.CFrame.Position - h), hi:Max(p.CFrame.Position + h)
	end end
	return R.CFrame.new((lo + hi) / 2), hi - lo
end)
local map = require("../../world/Street")(require("../../world/lib/Kit"))
for _, d in map:GetDescendants() do if d:IsA("PointLight") and d.Brightness > 3 then d:SetAttribute("Post", true) end end -- as Shared/LightPlan marks them
local M = load()
-- the mirror: the angle in must be the angle out
for _ = 1, 50 do
	local r = math.random
	local cam, lamp = R.Vector3.new(r(-60, 60), 5.5, r(-28, -11)), R.Vector3.new(r(-60, 60), r(6, 12), -28)
	local p, sine = M.mirror(cam, lamp, 0.12)
	local a, b = cam - p, lamp - p
	check(math.abs(a.Y / a.Magnitude - b.Y / b.Magnitude) < 1e-3 and math.abs(sine - a.Y / a.Magnitude) < 1e-3, "the mirror is wrong")
end
check(M.level(12.5) < 0.35 and M.level(21) > 0.99 and M.level(16.6) > 0.8 and M.level(9.2) < 0.75, "lamp level through the day")
local function count(list) local n = 0 for _, e in list do if e.b.Enabled then n += 1 end end return n end
for _, small in { false, true } do
	touch = small
	M = load()
	kids.Street = map
	local okPut, e = pcall(M._.put, map)
	check(okPut, "put: " .. tostring(e))
	if okPut then
		local folder, lamps, cones, streaks, shafts = M._.parts()
		local dec = 0
		for _, d in folder:GetDescendants() do if d.ClassName == "Decal" then dec += 1 end end
		print(string.format("%s: %d contact shadows, %d lamps, %d cones, %d reflections, %d shafts", if small then "phone" else "console", dec, #lamps, #cones, #streaks, #shafts))
		check(dec > 20 and #lamps > 35, "too little")
		for _, c in { 9.2, 9.6, 12.5, 15.2, 16.6, 21.5 } do
			L.ClockTime = c
			for i = 1, 60 do ws.CurrentCamera.CFrame = R.CFrame.new(-30 + i, 5.5, -20 + i % 9) M._.step(1 / 60) end
			local sh = 0
			for _, q in lamps do if q.l.Shadows then sh += 1 end end
			print(string.format("  %5.2f h: %d cones, %d reflections, %d shafts, %d shadow lamps", c, count(cones), count(streaks), count(shafts), sh))
			if not small and c > 16 then check(count(cones) > 2 and count(streaks) > 3, "dark and nothing glows") end
			check(sh <= (if small then 99 else 6), "too many shadow lamps: " .. sh)
		end
		ws.CurrentCamera.CFrame = R.CFrame.new(900, 5, 0)
		for _ = 1, 30 do M._.step(1 / 60) end
		check(count(cones) + count(streaks) + count(shafts) == 0, "still glowing when the player is somewhere else")
	end
end
print(if fails == 0 then "away_lanelight: all good" else "away_lanelight: " .. fails .. " FAILED")
if fails > 0 then process.exit(1) end
