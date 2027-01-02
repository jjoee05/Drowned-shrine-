--!nocheck
-- lune run tools/tests/day_hearth → client/HearthFire on the real hall: every tongue moves, none leaves its coals, none grows out of the chimney, nothing moves far away. Owner: day
local fs, luau, R, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/task")
local bad, n = 0, 0
local function ok(c, t) n += 1 if not c then bad += 1 print("  FAIL " .. t) end end
local ws = R.Instance.new("Folder")
local prop = R.Instance.new("Model") prop.Name = "Prop_hall_fire" prop.Parent = ws
local V3, CF = R.Vector3.new, R.CFrame.new
local parts = {}
for i = 1, 9 do for j, k in { "tongue", "inner", "heart" } do if j < 3 or i <= 5 then
	local p = R.Instance.new("Part") p.Name = k .. i p.Size = V3(1, 4 / j, 0.6) p.CFrame = CF(i - 5, 2 / j, 0) p.Parent = prop
	table.insert(parts, { p = p, s = p.Size, c = p.CFrame })
end end end
local coals = R.Instance.new("Part") coals.Name = "coals" coals.Transparency = 0.1 coals.Parent = prop
-- Lune's parts have no events: a thin coat over them
local env = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame, game = { GetService = function() return {} end }, task = { defer = function(f, a) f(a) end, delay = function() end } }, { __index = getfenv and nil })
for _, k in { "math", "string", "table", "ipairs", "pairs", "next", "tonumber", "type", "typeof", "print", "os" } do env[k] = ({ math = math, string = string, table = table, ipairs = ipairs, pairs = pairs, next = next, tonumber = tonumber, type = type, typeof = typeof, print = print, os = os })[k] end
local src = string.gsub(fs.readFile("src/client/HearthFire.luau"), "prop%.Destroying:Once%b()[^\n]*", "")
src = string.gsub(src, "\tprop%.Destroying:Once[^\n]*\n", "")
local H = luau.load(src, { debugName = "HearthFire", environment = env })()
H.watch({ GetDescendants = function() return ws:GetDescendants() end, DescendantAdded = { Connect = function() end } })
local lo, hi, moved = 9, 0, {}
for f = 0, 1200 do
	H.step(f / 30, V3(0, 5, 20), f % 8 == 0)
	for i, e in parts do
		local h = e.p.Size.Y / e.s.Y
		lo, hi = math.min(lo, h), math.max(hi, h)
		local foot = (e.p.CFrame * CF(0, -e.p.Size.Y / 2, 0)).Position
		if (foot - V3(e.c.X, 0, 0)).Magnitude > 0.02 then ok(false, e.p.Name .. " left its coals") break end
		if math.abs(h - 1) > 0.1 then moved[i] = true end
	end
end
for i, e in parts do ok(moved[i], e.p.Name .. " stands still") end
ok(lo >= 0.54 and hi <= 1.41, `height {lo} to {hi}`) ok(hi - lo > 0.3, "hardly moves")
ok(coals.Transparency > 0.05 and coals.Transparency < 0.6, "the coals go out")
local was = parts[1].p.Size
H.step(99, V3(0, 5, 500), true) ok(parts[1].p.Size == was, "moves though nobody is near")
local moods = fs.readFile("src/shared/Moods.luau")
ok(string.find(moods, 'if phase == "Hall" then return "Area_hall"', 1, true) ~= nil, "the hall's phase has the hall's light")
ok(string.find(fs.readFile("src/client/HallView.luau"), "Lighting%.") == nil, "nothing paints over it")
print(if bad == 0 then `day_hearth: all good, {n} checks, height {math.floor(lo * 100) / 100} to {math.floor(hi * 100) / 100}` else `day_hearth: {bad} FAILED`)
