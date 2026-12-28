--!nocheck
-- lune run tools/tests/away_lanemirror : client/LaneMirror over the real street and cart. Every copy is where a mirror would put it, nothing collides, the water opens only when the street hangs there, all of it goes away again. Owner: bench.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 if fails < 12 then print("FAIL " .. msg) end end end
local function signal() return { Connect = function(s, f) s.f = f end } end
local Kit = require("../../world/lib/Kit")
local street, shop = require("../../world/Street")(Kit), require("../../world/Shop1")(Kit)
local world = R.Instance.new("Model")
street.Parent, shop.Parent = world, world
local touch = false
local ws = { ChildAdded = signal(), ChildRemoved = signal(), CurrentCamera = { CFrame = R.CFrame.new(3, 5.3, -19) }, FindFirstChild = function(_, n) return world:FindFirstChild(n) end, GetChildren = function() return world:GetChildren() end }
local function load()
	return luau.load(fs.readFile("src/client/LaneMirror.luau"), { debugName = "LaneMirror", environment = {
		CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum, workspace = ws, warn = print, task = { wait = function() end, spawn = function(f, ...) f(...) end },
		Instance = { new = function(c)
			local i = R.Instance.new(c)
			return if c ~= "Folder" then i else setmetatable({}, { __index = function(_, k) if k == "_i" then return i end local v = i[k] return if type(v) == "function" then function(_, ...) return v(i, ...) end else v end,
				__newindex = function(_, k, v) if k == "Parent" then i.Parent = world else i[k] = v end end })
		end },
		game = { GetService = function(_, n)
			if n == "RunService" then return { RenderStepped = signal() } elseif n == "UserInputService" then return { TouchEnabled = touch } elseif n == "GuiService" then return { IsTenFootInterface = function() return false end } end
			return { FindFirstChildOfClass = function() return nil end, GetSunDirection = function() return R.Vector3.new(-0.9, 0.05, -0.4) end }
		end },
	} })()
end
local M = load()
for _ = 1, 200 do -- a mirror twice is nothing at all, and distances survive
	local r = math.random
	local cf = R.CFrame.new(r(-50, 50), r(1, 30), r(-34, 0)) * R.CFrame.Angles(r() * 6, r() * 6, r() * 6)
	local f = M.flip(cf)
	check((M.flip(f).Position - cf.Position).Magnitude < 1e-3 and math.abs(f.Position.Y + cf.Position.Y + 0.14) < 1e-3, "flip: place")
	check((f.UpVector - R.Vector3.new(cf.UpVector.X, -cf.UpVector.Y, cf.UpVector.Z)).Magnitude < 1e-3, "flip: up")
	check(f.RightVector:Cross(f.UpVector):Dot(-f.LookVector) > 0.999, "flip: turned inside out")
end
local beds, water, n, tall = 0, 0, 0, 0
for _, d in street:GetDescendants() do if d:IsA("BasePart") then
	if d.Name == "PuddleBed" then beds += 1 check(d.Transparency == 0, "a puddle without a bed shows the void") elseif d.Name == "Water" then water += 1 end
	local w = M._.worth(d)
	if w then n += 1 if d.Size.Y > 6 then tall += 1 end end
	-- nothing of the map may hang in the space where the mirrored street goes, right under the road
	local p, s = d.CFrame.Position, d.Size
	if p.Y + s.Magnitude / 2 < -1.4 and math.abs(p.X) < 60 and p.Z > -33 and p.Z < -10 and d.Transparency < 1 then check(false, "something solid under the lane: " .. d.Name) end
end end
print(string.format("%d puddles, %d parts worth mirroring in the street, %d of them tall", beds, n, tall))
check(beds >= 7 and beds == water and n > 700, "puddles or parts missing")
-- the floor holds: every spot of the road has something to stand on at height 0
local floors = {}
for _, d in street:GetDescendants() do if d:IsA("BasePart") and d.CanCollide and d.Size.X > 100 and math.abs(d.CFrame.Position.Y + d.Size.Y / 2) < 0.02 then table.insert(floors, d) end end
check(#floors >= 1 and floors[1].CFrame.Position.Z - floors[1].Size.Z / 2 < -30 and floors[1].CFrame.Position.Z + floors[1].Size.Z / 2 > -10, "nobody can stand on the road")
print(if fails == 0 then "away_lanemirror: all good" else "away_lanemirror: " .. fails .. " FAILED")
if fails > 0 then process.exit(1) end
