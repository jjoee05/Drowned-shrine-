--!nocheck
-- ../bin/lune run tools/tests/hall_straw : the three straw men of the real hall hop over the rail for a duel (client/DuelView.men) and come back to exactly where they stood. Owner: hands
local process, fs, R = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local Stub = require("../uishot/stub")
local n, bad = 0, 0
local function ok(v, m) n += 1 if not v then bad += 1 print("FAIL " .. m) end end
local W = Stub.new({ w = 1920, h = 1080, device = "gamepad" })
local src = R.deserializeModel(fs.readFile("build/maps/Area_hall.rbxm"))[1]
-- the real places, on the stub's own parts
local function part(name, cf) local o = { Name = name, Parent = true, CFrame = cf } setmetatable(o, { __index = function(_, k) return if k == "Position" then rawget(o, "CFrame").Position else nil end }) function o:IsA(c) return c == "BasePart" end return o end
local marks, all, men = {}, {}, {}
for _, m in src:FindFirstChild("Markers"):GetChildren() do if m.Name == "Ring" or string.find(m.Name, "^Straw%d") then marks[m.Name] = part(m.Name, m.CFrame) end end
for _, m in src:GetDescendants() do
	if string.find(m.Name, "straw_man", 1, true) and m.ClassName == "Model" then
		local kids = {}
		for _, d in m:GetDescendants() do if d.ClassName == "Part" or d.ClassName == "MeshPart" then table.insert(kids, part(d.Name, d.CFrame)) end end
		local o = { Name = m.Name }
		function o:IsA(c) return c == "Model" end
		function o:GetDescendants() return kids end
		function o:FindFirstChildWhichIsA() return kids[1] end
		table.insert(all, o)
		table.insert(men, kids)
	end
end
local mk = { FindFirstChild = function(_, k) return marks[k] end }
local map = { Parent = true, FindFirstChild = function(_, k) return if k == "Markers" then mk else nil end, GetDescendants = function() return all end }
local ws = W.env and W.env.workspace or W.services.Workspace
local D
ws.FindFirstChild = function(_, k) return if k == "Area_hall" then map else nil end
D = W.require("src/client/DuelView")
local ring = marks.Ring.CFrame.Position
local function flat(p) return ((p - ring) * R.Vector3.new(1, 0, 1)).Magnitude end
local was = {}
for i, kids in men do was[i] = {} for j, p in kids do was[i][j] = p.CFrame end end
local near = {}
for i, kids in men do local d = 99 for j = 1, 3 do d = math.min(d, ((kids[1].CFrame.Position - marks["Straw" .. j].CFrame.Position) * R.Vector3.new(1, 0, 1)).Magnitude) end near[i] = d < 3 end
local c = 0 for _, v in near do if v then c += 1 end end
ok(c == 3, "three of them stand in the ring: " .. c)
D.men(true)
W.step(0.5, 1 / 60)
local high = 0
for i, kids in men do if near[i] then high = math.max(high, kids[1].CFrame.Position.Y - was[i][1].Position.Y) end end
ok(high > 3.5, "over the rail, not through it: " .. high)
W.step(1.5, 1 / 60)
for i, kids in men do
	for j, p in kids do
		if near[i] then
			ok(flat(p.CFrame.Position) > 10.4 and ring.X - p.CFrame.Position.X < 11.5 and math.abs(p.CFrame.Position.Y - was[i][j].Position.Y) < 0.01, `{p.Name} stands behind the rail, {flat(p.CFrame.Position)}`)
		else ok(p.CFrame == was[i][j], "the others stay") end
	end
end
D.men(true) D.men(false) W.step(0.3, 1 / 60) D.men(true) W.step(0.2, 1 / 60) D.men(false) -- somebody gives up at once
W.step(2.5, 1 / 60)
for i, kids in men do for j, p in kids do ok((p.CFrame.Position - was[i][j].Position).Magnitude < 0.002, "back where he stood: " .. p.Name) end end
for _, e in W.errors do ok(false, string.sub(tostring(e), 1, 250)) end
print(if bad == 0 then `hall_straw: all good, {n} checks` else `hall_straw: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
