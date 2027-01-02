--!nocheck
-- lune run tools/tests/away_hallshields : the thirteen shields on the real built hall with the real client/HallShields. Not Roblox. Owner: front.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local n, bad = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local Rules = require("../../src/shared/HallShields")
check(Rules.word(nil) == string.rep("0", 13) and Rules.word({ makers = { m2 = true, m13 = true } }) == "0100000000001", "the word")
check(select(2, Rules.read("1111111111111", {})) == 13 and select(2, Rules.read("11", { makers = { m1 = true } })) == 1 and select(2, Rules.read(nil, nil)) == 0, "a broken word falls back to the save")
local function signal() local s = { l = {} } function s:Connect(f) table.insert(s.l, f) return {} end function s:Fire(...) for _, f in s.l do f(...) end end return s end
local hall = require("../../world/Area_hall")(require("../../world/lib/Kit"))
local kids, render, events, warned, attr = { Area_hall = hall }, signal(), {}, {}, {}
local S13 = hall:FindFirstChild("Shield13", true)
local mid = hall:FindFirstChild("Prop_hall_shield_13", true):FindFirstChildWhichIsA("BasePart", true).CFrame.Position
local cam = { CFrame = R.CFrame.new(mid + R.Vector3.new(0, -14, -90)) }
local state = { data = { flags = {} }, changed = signal() }
local mods = { ClientState = state, Audio = { play = function() end }, Signal = { new = signal }, HallShields = Rules }
local src = string.gsub(fs.readFile("src/client/HallShields.luau"), "p%.Position", "p.CFrame.Position")
local env = { game = { GetService = function(_, s) return ({ ReplicatedStorage = { WaitForChild = function() return mods end }, RunService = { RenderStepped = render }, Players = { LocalPlayer = { GetAttribute = function(_, k) return attr[k] end } } })[s] end },
	workspace = { FindFirstChild = function(_, k) return kids[k] end, CurrentCamera = cam }, script = { Parent = setmetatable({ FindFirstChild = function(_, k) return mods[k] end }, { __index = mods }) }, require = function(m) return m end,
	Color3 = R.Color3, warn = function(...) table.insert(warned, table.concat({ ... }, " ")) end }
local M = luau.load(src, { debugName = "HallShields", environment = env })()
M.changed:Connect(function(e, i) table.insert(events, e .. (i or "")) end)
M.init() M.start()
local function run(s) for _ = 1, math.ceil(s * 30) do render:Fire(1 / 30) end end
run(1)
local S, b = M.debug()
check(b ~= nil, "shields found: " .. tostring(warned[1]))
if b then
	local function bright(i) local c = 0 for _, o in b.shields[i].parts do c += o.p.Color.R + o.p.Color.G + o.p.Color.B end return c / #b.shields[i].parts end
	local function burns(i) for _, f in b.shields[i].flames do if f.Transparency < 1 then return true end end return false end
	local cold = {}
	for i = 1, 13 do cold[i] = bright(i) check(#b.shields[i].flames == 1 and not burns(i), "shield " .. i .. " starts cold") end
	check(#b.lights == 2, "two lights on the wall: " .. #b.lights)
	local low = b.lights[1].l.Brightness
	attr.Makers = "0100000100000" run(3)
	check(#events == 0 and not burns(2), "nothing happens before he is near the hearth")
	cam.CFrame = R.CFrame.new(mid + R.Vector3.new(0, -12, -40)) run(1.5)
	check(events[1] == "lit2" and events[2] == nil, "one at a time: " .. table.concat(events, " "))
	run(4)
	check(table.concat(events, " ") == "lit2 lit8" and burns(2) and burns(8) and not burns(1), "his two, and only his: " .. table.concat(events, " "))
	check(bright(2) > cold[2] * 2 and math.abs(bright(1) - cold[1]) < 0.01, "lit ones shine, the rest stay sooty")
	check(b.lights[1].l.Brightness > low, "the wall is lighter with them")
	kids.Area_hall = nil run(1) kids.Area_hall = hall run(1)
	S, b = M.debug()
	check(math.abs(bright(1) - cold[1]) < 0.01, "a second visit does not darken them further")
	table.clear(events) attr.Makers = string.rep("1", 13) run(12)
	check(events[#events] == "all" and #events == 14, "thirteen and then together: " .. #events)
	run(6) local one = bright(5) run(20)
	check(math.abs(bright(5) - one) < 0.02 and #events == 14, "and then they burn quietly")
	attr.Makers = nil run(1)
	check(not burns(5) and math.abs(bright(5) - cold[5]) < 0.02, "another save: cold again")
end
check(#warned == 0, "warnings: " .. tostring(warned[1]))
print(if bad == 0 then `away_hallshields: {n}/{n} all good` else `away_hallshields: {bad} of {n} failed`)
require("@lune/process").exit(if bad == 0 then 0 else 1)
