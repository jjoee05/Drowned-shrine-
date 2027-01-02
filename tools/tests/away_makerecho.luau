--!nocheck
-- lune run tools/tests/away_makerecho : the thirteen keepsakes on the real built Lane with the real client/MakerEcho. Not Roblox. Owner: front.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local n, bad = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local function pure(f) return luau.load(fs.readFile(f), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })() end
local Echo, Plan = pure("src/shared/MakerEcho.luau"), pure("src/shared/DayMakers.luau")
local names = fs.readFile("src/shared/gen/Sounds.luau")
check(#Echo.LIST == #Plan.LIST, "one for each maker")
for i, e in Echo.LIST do
	local last, top, jump = { 0, 0, 0, 0 }, 0, 0
	for k = 0, math.ceil(e.len * 60) + 5 do
		local p = { Echo.pose(i, k / 60) }
		for j = 1, 4 do
			check(p[j] == p[j], i .. " not a number")
			local d = math.abs(p[j] - last[j])
			if j == 2 then d = math.min(d, math.abs(d - 2 * math.pi)) end
			jump = math.max(jump, d) top = math.max(top, math.abs(p[j]))
		end
		last = p
	end
	check(top > 0.04, Plan.LIST[i].sign .. " hardly moves: " .. top)
	check(jump < 0.55, Plan.LIST[i].sign .. " jumps by " .. jump)
	check(last[1] == 0 and last[2] == 0 and last[3] == 0 and last[4] == 0, Plan.LIST[i].sign .. " does not come to rest")
	for _, c in e.cues do check(c[1] < e.len and string.find(names, "%f[%w_]" .. c[2] .. "%f[^%w_]") ~= nil, Plan.LIST[i].sign .. " wants a sound we have not: " .. c[2]) end
end
local function signal() local s = { l = {} } function s:Connect(f) table.insert(s.l, f) return {} end function s:Fire(...) for _, f in s.l do f(...) end end return s end
local street = require("../../world/Street")(require("../../world/lib/Kit"))
local kids, render, played, heard, warned = { Street = street }, signal(), {}, {}, {}
local root = { Position = R.Vector3.new(0, 3, -20) }
local state = { data = { flags = {} } }
local mods = { ClientState = state, Audio = { play = function(s, _, o) table.insert(heard, { s, o.vol }) end }, Signal = { new = signal }, MakerEcho = Echo, DayMakers = Plan }
local src = string.gsub(fs.readFile("src/client/MakerEcho.luau"), "q%.list%[1%]%.Position", "q.list[1].CFrame.Position")
local env = { game = { GetService = function(_, s) return ({ ReplicatedStorage = { WaitForChild = function() return mods end }, RunService = { RenderStepped = render }, Players = { LocalPlayer = { Character = { FindFirstChild = function() return root end } } } })[s] end },
	workspace = { FindFirstChild = function(_, k) return kids[k] end, BulkMoveTo = function(_, p, c) for i, q in p do q.CFrame = c[i] end end }, script = { Parent = setmetatable({ FindFirstChild = function(_, k) return mods[k] end }, { __index = mods }) }, require = function(m) return m end,
	CFrame = R.CFrame, Enum = setmetatable({ BulkMoveMode = { FireCFrameChanged = 0 } }, { __index = function(_, k) return R.Enum[k] end }), warn = function(...) table.insert(warned, table.concat({ ... }, " ")) end }
local M = luau.load(src, { debugName = "MakerEcho", environment = env })()
M.changed:Connect(function(i) table.insert(played, i) end)
M.init() M.start()
local function run(s) for _ = 1, math.ceil(s * 30) do render:Fire(1 / 30) end end
run(1)
for i, m in Plan.LIST do
	local g = street:FindFirstChild("Prop_day_left_" .. i, true)
	if check(g ~= nil, "no keepsake " .. i) or g then
		local p = g:FindFirstChildWhichIsA("BasePart", true)
		local rest, far = p.CFrame, 0
		local all = {} for _, q in g:GetDescendants() do if q:IsA("BasePart") then table.insert(all, { q, q.CFrame }) end end
		table.clear(played) table.clear(heard)
		root.Position = R.Vector3.new(m.x, 3, if m.side < 0 then -28 else -9)
		run(1)
		check(#played == 0, m.sign .. " plays before its lamp is lit")
		local f = table.clone(state.data.flags.makers or {}) f["m" .. i] = true
		state.data.flags = { makers = f }
		for _ = 1, 9 * 30 do render:Fire(1 / 30) for _, q in all do far = math.max(far, (q[1].CFrame.Position - q[2].Position).Magnitude, (q[1].CFrame.LookVector - q[2].LookVector).Magnitude) end end
		check(#played == 1 and played[1] == i, m.sign .. " played " .. #played .. " times")
		check(#heard == #Echo.LIST[i].cues, m.sign .. " sounded " .. #heard)
		check(far > 0.02, m.sign .. " did not move in the lane")
		for _, q in all do check((q[1].CFrame.Position - q[2].Position).Magnitude < 1e-3, m.sign .. " is not back where it hung") end
	end
end
table.clear(played) table.clear(heard)
root.Position = R.Vector3.new(0, 3, -20) run(1) root.Position = R.Vector3.new(Plan.LIST[3].x, 3, -28) run(8)
check(#played == 1 and played[1] == 3 and heard[1][2] < 0.2, "coming back: once, and softer")
run(20) check(#played == 1, "and not again while he stands there")
root.Position = R.Vector3.new(0, 3, -20) run(1)
-- the lane is taken away in the middle of a piece, and comes back
root.Position = R.Vector3.new(Plan.LIST[8].x, 3, -28) run(1)
local bell = street:FindFirstChild("Prop_day_left_8", true):FindFirstChildWhichIsA("BasePart", true)
kids.Street = nil run(1) kids.Street = street run(1) root.Position = R.Vector3.new(-60, 3, -20) run(1) root.Position = R.Vector3.new(Plan.LIST[8].x, 3, -28) run(9)
check((bell.CFrame.Position - bell:GetAttribute("Rest").Position).Magnitude < 1e-3, "the bell hangs straight after an interrupted piece")
check(#warned == 0, "warnings: " .. tostring(warned[1]))
print(if bad == 0 then `away_makerecho: {n}/{n} all good` else `away_makerecho: {bad} of {n} failed`)
require("@lune/process").exit(if bad == 0 then 0 else 1)
