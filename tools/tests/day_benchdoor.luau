--!nocheck
-- lune run tools/tests/day_benchdoor : client/BenchDoor on every real shop and cart: at each bench it finds THAT bench, leans over it without leaving the room, opens the work once, in the dark, and gives light and eye back. Owner: day
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local n, bad = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("  FAIL " .. m) end end
local V3, CF = R.Vector3.new, R.CFrame.new
local root = { Position = V3(0, 3, 0) }
local beat, shots, veil = {}, 0, nil
local world, cam = {}, { mode = "play", cframe = CF(0, 5, 0) }
local handle = nil
function cam.cutscene(f) if handle then handle.done = true end shots += 1 cam.fn = f local h h = { done = false, stop = function() h.done = true shots -= 1 cam.fn = nil end } handle = h return h end
local gui = { FindFirstChild = function() return nil end }
local me = { Character = { FindFirstChild = function() return root end }, FindFirstChild = function() return gui end }
local function inst(class) local t t = { Class = class, FindFirstChildOfClass = function() return veil end, Destroy = function(s) s.Parent = nil end } if class == "Frame" then veil = t end return t end
local env = { game = { GetService = function(_, s) return ({ Players = { LocalPlayer = me }, RunService = { Heartbeat = { Connect = function(_, f) local c = { f = f } c.Disconnect = function() c.f = nil end table.insert(beat, c) return c end } } })[s] end },
	workspace = { GetChildren = function() return world end, CurrentCamera = { CFrame = CF() } }, script = { Parent = { Camera = cam } }, require = function(x) return x end,
	CFrame = R.CFrame, Vector3 = R.Vector3, UDim2 = R.UDim2, Color3 = R.Color3, Instance = { new = inst }, warn = function(m) ok(false, m) end }
local B = luau.load(fs.readFile("src/client/BenchDoor.luau"), { debugName = "BenchDoor", environment = setmetatable(env, { __index = { math = math, string = string, table = table, pcall = pcall, tostring = tostring } }) })()
B.init()
local function run(s) for _ = 1, math.ceil(s * 60) do for _, c in table.clone(beat) do if c.f then c.f(1 / 60) end end end end
local Kit = require("../../world/lib/Kit")
local seen = 0
for _, name in { "Area_road", "Area_road2", "Area_road3", "Shop1", "Shop2", "Shop3", "Shop4", "Shop5", "Shop6" } do
	if fs.isFile("world/" .. name .. ".luau") then
		local map = require("../../world/" .. name)(Kit)
		map.Name = name
		world = { map }
		local marks = map:FindFirstChild("Markers")
		for i = 1, 4 do
			local m = marks:FindFirstChild(if i == 1 then "Bench" else "Bench" .. i)
			if m then
				seen += 1
				root.Position = m.CFrame.Position + V3(1, 3, 0.5) cam.cframe = CF(root.Position + V3(0, 2, 0)) cam.mode = "play"
				local got, cart = B.find(root.Position, world)
				ok((cart ~= nil) == (string.match(name, "^Shop[3-6]") == nil), name .. ": turns to the wrong thing")
				ok(got and (got.Position - m.CFrame.Position).Magnitude < 4, name .. " bench " .. i .. " is not the one he stands at")
				local eye = B.eye(cam.cframe, m.CFrame, B.LEAN, cart)
				ok((eye.Position - m.CFrame.Position).Magnitude < 6 and eye.LookVector.Y < (if cart then 0 else -0.3), name .. " bench " .. i .. ": the eye does not look down on it")
				local opened, how = 0, 1
				shots = 0
				B.enter(function() opened += 1 how = veil.BackgroundTransparency cam.cutscene(function() end) end) -- the work takes the eye over
				run(B.LEAN - 0.05) ok(opened == 0 and shots == 1, "too early")
				run(0.1) ok(opened == 1 and how < 0.02, name .. ": opened in the light, " .. how)
				run(1) ok(opened == 1 and veil.Parent ~= false and veil.BackgroundTransparency == 1, "the light comes back")
			end
		end
	end
end
-- nobody takes the eye over: it is given back; no bench near, or the eye busy: opened at once
handle = nil shots = 0
B.enter(function() end) run(2) ok(shots == 0, "the eye is kept")
root.Position = V3(900, 3, 900) local at = 0 B.enter(function() at += 1 end) ok(at == 1, "far from a bench: at once")
cam.mode = "cutscene" B.enter(function() at += 1 end) ok(at == 2, "while the eye is led elsewhere: at once")
print(if bad == 0 then `day_benchdoor: all good, {seen} benches, {n} checks` else `day_benchdoor: {bad} FAILED of {n}`)
