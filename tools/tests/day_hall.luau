--!nocheck
-- lune run tools/tests/day_hall: the Guild Hall can be walked: from the door to every place where somebody has to stand (flood over a 1-stud grid, a body 2 wide and 5 high, steps of 1 stud), everything code asks for is there, nobody can leave
local fs, serde, process, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("  FAIL " .. what) end end
local m = roblox.deserializeModel(fs.readFile("build/maps/Area_hall.rbxm"))[1]
local O = require("../../world/lib/Kit").offset("Area_hall")
for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.CFrame = roblox.CFrame.new(-O.X, -O.Y, -O.Z) * p.CFrame end end
local marks = {}
for _, p in m.Markers:GetChildren() do check(marks[p.Name] == nil, "twice: " .. p.Name) marks[p.Name] = p.CFrame end
local need = { "LaneDoor", "Clerk", "Hearth", "Ring", "RingA", "RingB", "Board", "BoardSpot", "Carriage", "CarriageSpot", "Coach" }
for k, n in { Arrive = 12, Seat = 12, Case = 12, View = 12, Plinth = 3, Table = 3, Straw = 3, Party = 4, Shield = 13 } do for i = 1, n do table.insert(need, k .. i) end end
for i = 1, 3 do table.insert(need, `Trade{i}A`) table.insert(need, `Trade{i}B`) end
for _, n in need do check(marks[n], "no marker " .. n) end
local solid = {}
for _, p in m:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and p.Parent ~= m.Markers then
		local c, s = p.CFrame, p.Size
		local r, u, k = c.RightVector, c.UpVector, c.LookVector
		local function e(a) return (math.abs(r[a]) * s.X + math.abs(u[a]) * s.Y + math.abs(k[a]) * s.Z) / 2 end
		local q = c.Position
		table.insert(solid, { q.X - e("X"), q.X + e("X"), q.Y - e("Y"), q.Y + e("Y"), q.Z - e("Z"), q.Z + e("Z") })
	end
end
local cells = {} -- what stands over each 4-stud square
for _, b in solid do for x = math.floor((b[1] - 1) / 4), math.floor((b[2] + 1) / 4) do for z = math.floor((b[5] - 1) / 4), math.floor((b[6] + 1) / 4) do local k = x * 1000 + z cells[k] = cells[k] or {} table.insert(cells[k], b) end end end
local function stand(x, z, from) -- the height one stands at there coming from height `from`, or nil
	local top, l = nil, cells[math.floor(x / 4) * 1000 + math.floor(z / 4)] or {}
	for _, b in l do if x > b[1] - 0.2 and x < b[2] + 0.2 and z > b[5] - 0.2 and z < b[6] + 0.2 and b[4] <= from + 1.05 and (not top or b[4] > top) then top = b[4] end end
	if not top or top < from - 3 then return nil end
	for _, b in l do if x > b[1] - 0.85 and x < b[2] + 0.85 and z > b[5] - 0.85 and z < b[6] + 0.85 and b[4] > top + 1.05 and b[3] < top + 5 then return nil end end
	return top
end
local s = marks.Arrive1.Position
local seen, list = {}, { { math.floor(s.X), math.floor(s.Z), 0 } }
local n, out = 0, false
while #list > 0 do
	local c = table.remove(list)
	local k = c[1] * 1000 + c[2]
	if seen[k] then continue end
	local y = stand(c[1] + 0.5, c[2] + 0.5, c[3])
	if not y then continue end
	seen[k] = y n += 1
	if math.abs(c[1]) > 60 or c[2] < -3 or c[2] > 100 then out = true continue end
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do table.insert(list, { c[1] + d[1], c[2] + d[2], y }) end
end
for name, cf in marks do
	if string.match(name, "^Case") or string.match(name, "^Table") or string.match(name, "^Plinth") or string.match(name, "^Shield") or string.match(name, "^Straw") or name == "Coach" or name == "Board" or string.match(name, "^Seat") then continue end
	local got = false
	for dx = -1, 1 do for dz = -1, 1 do if seen[(math.floor(cf.Position.X) + dx) * 1000 + math.floor(cf.Position.Z) + dz] then got = true end end end
	check(got, `nobody gets to {name}`)
end
check(not out, "one can walk out of the hall into nothing")
print(`day_hall: {n} square studs to walk on, {#solid} solid things`)
print(if bad == 0 then "day_hall: all good" else `day_hall: {bad} FAILED`)
process.exit(if bad == 0 then 0 else 1)
