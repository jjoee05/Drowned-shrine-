--!nocheck
-- lune run tools/tests/away_halldoor : the hall's door on the real built Street with the real client/HallDoor. Not Roblox. Owner: front.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local n, bad = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local Hall = require("../../src/shared/HallDoor")
check(not Hall.open(nil) and not Hall.open({}) and not Hall.open({ flags = {} }) and not Hall.open({ flags = { hall = false } }) and Hall.open({ flags = { hall = true } }), "only the server's flag opens it")
check(Hall.open({ flags = { guildLetter = "here" } }) and Hall.open({ flags = { guildLetter = "read" } }), "the Guild's letter opens it")
local over = 0
for i = 0, 120 do local s = Hall.swing(i / 20) over = math.max(over, s) check(s >= 0 and s < 1.08, "swing " .. s) end
check(over > 1.002, "the leaves nod at their stop: " .. over)
check(math.abs(Hall.swing(Hall.LONG - Hall.PUSH - 0.28) - 1) < 0.01, "settled when the film ends")
local street = require("../../world/Street")(require("../../world/lib/Kit"))
local function signal() local s = { l = {} } function s:Connect(f) table.insert(s.l, f) return {} end function s:Fire(...) for _, f in s.l do f(...) end end return s end
local kids, render, events, warned = { Street = street }, signal(), {}, {}
local cam = { CFrame = R.CFrame.new(-60, 6, -17) }
local state = { data = { flags = {} }, changed = signal() }
local mods = { ClientState = state, Audio = { play = function() end }, Signal = { new = signal }, HallDoor = Hall }
local env = { game = { GetService = function(_, s) return ({ ReplicatedStorage = { WaitForChild = function() return mods end }, RunService = { RenderStepped = render } })[s] end },
	workspace = { FindFirstChild = function(_, k) return kids[k] end, CurrentCamera = cam, BulkMoveTo = function(_, p, c) for i, q in p do q.CFrame = c[i] end end },
	script = { Parent = setmetatable({ FindFirstChild = function(_, k) return mods[k] end }, { __index = mods }) }, require = function(m) return m end, CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3,
	Enum = setmetatable({ BulkMoveMode = { FireCFrameChanged = 0 } }, { __index = function(_, k) return R.Enum[k] end }), warn = function(...) table.insert(warned, table.concat({ ... }, " ")) end }
local D = luau.load(fs.readFile("src/client/HallDoor.luau"), { debugName = "HallDoor", environment = env })()
D.changed:Connect(function(e) table.insert(events, e) end)
D.init() D.start()
local function run(s) for _ = 1, math.ceil(s * 30) do render:Fire(1 / 30) end end
run(1)
local S, b = D.debug()
check(b ~= nil, "the door is found in the Street: " .. tostring(warned[1]))
if b then
	check(#b.lights == 5 and b.chain ~= nil and #b.inside > 8 and #b.flames == 1, `parts: {#b.lights} lights, {#b.inside} inside, {#b.flames} flames`)
	check(#b.names == 1 and b.names[1].Transparency > 0.9, "before the letter nobody reads of a Guild")
	local function dark() for _, l in b.lights do if l.l.Enabled then return false end end return true end
	local function hidden() for _, o in b.inside do if o.p.Transparency < 1 then return false end end return true end
	local leaf = b.leaves[1].list[1]
	local shut = leaf.CFrame
	check(dark() and hidden(), "shut: dark, and nothing drawn behind it")
	state.data.flags = { hall = true } run(1)
	check(events[1] == "opening" and (leaf.CFrame.Position - shut.Position).Magnitude < 0.01, "first the chain, then the door")
	run(7)
	check(events[2] == "open" and (leaf.CFrame.Position - shut.Position).Magnitude > 1.5, "open at the end")
	check(leaf.CFrame.Position.X < shut.Position.X - 1, "the leaves swing in, not out over the steps")
	check(#b.names == 1 and b.names[1].Transparency < 0.01, "the Guild's name can be read when the door is open")
	check(#b.notice > 0, "the notice is found") for _, o in b.notice do check(if o.g then not o.g.Enabled else o.p.Transparency == 1, "CLOSED still hangs beside an open door") end
	check(not dark() and not hidden() and b.chain.list[1].Transparency == 1, "lit, and the chain is gone")
	local wide = leaf.CFrame
	kids.Street = nil run(1.5) kids.Street = street run(1.5) -- the lane goes away for a night and comes back
	S, b = D.debug()
	check((leaf.CFrame.Position - wide.Position).Magnitude < 0.01, "still open, and not twice as open, when the lane comes back: " .. (leaf.CFrame.Position - wide.Position).Magnitude)
	state.data.flags = {} run(1.5)
	check((leaf.CFrame.Position - shut.Position).Magnitude < 0.01 and events[#events] == "shut", "and shuts again for another save")
	cam.CFrame = R.CFrame.new(60, 6, -17)
	state.data.flags = { hall = true } run(0.3)
	check(events[#events] == "open" and (leaf.CFrame.Position - wide.Position).Magnitude < 0.01, "from far away it simply stands open")
end
check(#warned == 0, "warnings: " .. tostring(warned[1]))
print(if bad == 0 then `away_halldoor: {n}/{n} all good` else `away_halldoor: {bad} of {n} failed`)
require("@lune/process").exit(if bad == 0 then 0 else 1)
