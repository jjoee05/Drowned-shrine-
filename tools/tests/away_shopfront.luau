--!nocheck
-- lune run tools/tests/away_shopfront : ShopHours' rules, then the real src/client/ShopFront.luau on the real Shop2, Shop3 and Street maps through a day. Not Roblox: nothing is drawn. Owner: front.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local n, fails = 0, 0
local function check(ok, msg) n += 1 if not ok then fails += 1 print("FAIL " .. msg) end end
local Hours = require("../../src/shared/ShopHours")
-- rules
for _, p in { "Title", "Dawn", "Day", "Closing", "Night", "Ending", "Finale", "Nonsense" } do
	for s = 1, 6 do
		local h = Hours.of(p, s)
		check((h.sign == nil) == (s < 3), p .. s .. " sign")
		check((h.sign == "Open") == (p == "Day" and s >= 3), p .. s .. " open only by day")
		check(not (h.sign == "Open" and h.shutters), p .. s .. " open behind shutters")
		for _, k in { "windows", "lamps", "magic" } do check(h[k] >= 0 and h[k] <= 1, p .. s .. k) end
	end
end
for _, dt in { 1 / 240, 1 / 60, 1 / 15, 1, 5 } do
	local x, v, low = 0, 0, 0
	for _ = 1, math.max(40, math.ceil(8 / dt)) do x, v = Hours.spring(x, v, -72, dt, 0.7, 0.62) low = math.min(low, x) end
	check(math.abs(x + 72) < 0.5, "door settles at dt " .. dt .. ": " .. x)
	check(low < -72.5 and low > -90, "door overshoots a little at dt " .. dt .. ": " .. low)
end
local w0, w1 = Hours.wake(0), select(2, Hours.wake(12))
check(w0[1] == 0 and w0[6] == 0 and w1, "wake begins dark and ends")
local last = {}
for i = 0, 120 do local k = Hours.wake(i / 10) for o = 1, 6 do check(k[o] >= (last[o] or 0), "wake only grows") last[o] = k[o] if o > 1 then check(k[o] <= k[o - 1] + 0.001 or k[o - 1] > 0.5, "wake in order") end end end
local dark = 0
for i = 0, 99 do if Hours.window("Night", i / 100) == 0 then dark += 1 end end
check(dark > 60 and dark < 85, "most of the street sleeps at night: " .. dark)
-- the module on the real maps
local Kit = require("../../world/lib/Kit")
local function build(m) return require("../../world/" .. m)(Kit) end
local street, shop2 = build("Street"), build("Shop2")
-- the finished front by itself: world/Shop3.luau still has its blockout wall, and belongs to the inside chat
local S, F3 = require("../../world/lib/shop_lib"), require("../../world/lib/shop_front")
S.init(Kit)
local kit3 = Kit.new("Shop3", 5)
F3.tiny(kit3, false) F3.yard(kit3, 15) F3.west(kit3, -15)
local shop3 = kit3.model
-- a lamp somebody else hung inside: it must never be touched
kit3:light(Kit.CF(0, 9, 12), { brightness = 1.4, range = 24 })
local inner for _, d in shop3:GetDescendants() do if d:IsA("Light") and not d:GetAttribute("Front") then inner = d end end
local children, tasks = { Street = street, Shop2 = shop2 }, {}
local function signal() local s = { l = {} } function s:Connect(f) table.insert(s.l, f) return { Disconnect = function() end } end function s:Fire(...) for _, f in s.l do f(...) end end return s end
local render, events, sounds = signal(), {}, {}
local root = { Position = R.Vector3.new(-40, 3, -20) }
local cam = { CFrame = R.CFrame.new(0, 6, -20) }
local world = { FindFirstChild = function(_, k) return children[k] end, CurrentCamera = cam, BulkMoveTo = function(_, ps, cs) check(#ps == #cs, "BulkMoveTo lengths") for i, p in ps do p.CFrame = cs[i] end end }
local state = { data = { phase = "Day", stage = 2 }, changed = signal() }
local mods = { ClientState = state, Audio = { play = function(name) table.insert(sounds, name) end }, Signal = { new = signal }, ShopHours = Hours }
local services = { ReplicatedStorage = { WaitForChild = function() return mods end }, RunService = { RenderStepped = render }, Players = { GetPlayers = function() return { { Character = { FindFirstChild = function() return root end } } } end } }
local warned = {}
local env = { game = { GetService = function(_, s) return services[s] end }, workspace = world, script = { Parent = setmetatable({ FindFirstChild = function(_, k) return mods[k] end }, { __index = mods }) }, require = function(m) return m end,
	CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = setmetatable({ BulkMoveMode = { FireCFrameChanged = 0 } }, { __index = function(_, k) return R.Enum[k] end }), warn = function(...) table.insert(warned, table.concat({ ... }, " ")) end }
local F = luau.load(fs.readFile("src/client/ShopFront.luau"), { debugName = "ShopFront", environment = env })()
F.changed:Connect(function(e) table.insert(events, e) end)
F.init() F.start()
local function run(sec) for _ = 1, math.ceil(sec * 30) do render:Fire(1 / 30) end end
local function set(p) for k, v in p do state.data[k] = v end state.changed:Fire(p) end
local function shown(key) local g = shop3:FindFirstChild("Toggle_" .. key, true) for _, d in g:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 0.99 then return true end end return false end
run(2)
check(#warned == 0, "first warning: " .. tostring(warned[1]))
check(#events == 0, "stage 2 is quiet: " .. table.concat(events, " "))
-- the sandwich board: hidden, bought in the street with a drop, still there in the next shop and after a rejoin
local function boardOf(m) local g = m:FindFirstChild("Toggle_Up_sandwich_board", true) local l = {} for _, d in g:GetDescendants() do if d:IsA("BasePart") then table.insert(l, d) end end return l end
local bp = boardOf(shop2)[1]
local bpAt = bp.CFrame.Position
check(bp.Transparency == 1 and not bp.CanCollide, "board hidden until bought")
set({ upgrades = { sandwich_board = true } }) run(0.1)
check(bp.Transparency < 0.5 and bp.CFrame.Position.Y > bpAt.Y + 0.3, "board appears above the pavement")
run(3)
check((bp.CFrame.Position - bpAt).Magnitude < 0.02 and events[1] == "bought", "and settles where it was built: " .. (bp.CFrame.Position - bpAt).Magnitude)
do
	local plan = require("../../world/lib/shop_plan")
	for _, m in { shop2, build("Shop1") } do
		local lo, hi
		for _, p in boardOf(m) do local q = p.CFrame.Position lo = lo and R.Vector3.new(math.min(lo.X, q.X), 0, math.min(lo.Z, q.Z)) or q hi = hi and R.Vector3.new(math.max(hi.X, q.X), 0, math.max(hi.Z, q.Z)) or q end
		for name, k in plan[m.Name] do if k[2] < 1 then local dx, dz = math.max(lo.X - k[1], k[1] - hi.X, 0), math.max(lo.Z - k[3], k[3] - hi.Z, 0) check(math.sqrt(dx * dx + dz * dz) > 2, m.Name .. " board stands on " .. name) end end
	end
end
events[1] = nil
-- the shop is bought at closing time and opens as stage 3
set({ phase = "Closing" }) run(1)
children.Shop2, children.Shop3 = nil, shop3
set({ stage = 3 })
local blossom
for _, d in shop3:GetDescendants() do if d:IsA("BasePart") and d:GetAttribute("WakeOrder") == 6 then blossom = d end end
cam.CFrame = R.CFrame.new(0, 6, 9) run(3)
check(blossom.Transparency == 1 and not table.find(events, "waking"), "asleep until somebody is in the street")
cam.CFrame = R.CFrame.new(0, 6, -24) run(2)
check(table.find(events, "waking") ~= nil and blossom.Transparency > 0.9, "wakes from the ground up")
run(9)
check(table.find(events, "awake") ~= nil and blossom.Transparency < 0.05, "blossom is out at the end")
check(boardOf(shop3)[1].Transparency < 0.5 and not table.find(events, "bought"), "the board moved house without dropping again")
-- a day
local door = shop3:FindFirstChild("FrontDoor", true)
local leaf
for _, d in door:GetDescendants() do if d:IsA("BasePart") and string.find(d.Name, "planks") then leaf = d end end
local shutPose = leaf.CFrame
set({ phase = "Dawn" }) run(4)
check(shown("Shutters") and shown("SignClosed") and not shown("SignOpen"), "dawn: shuttered and closed")
check(math.abs(leaf.CFrame.LookVector:Dot(R.Vector3.new(0, 0, -1))) > 0.99, "dawn: door shut")
root.Position = R.Vector3.new(-8, 3, -4) run(4)
check((leaf.CFrame.Position - shutPose.Position).Magnitude > 1.5, "opens for a player")
root.Position = R.Vector3.new(-40, 3, -20) run(5)
check((leaf.CFrame.Position - shutPose.Position).Magnitude < 0.1, "shuts behind them")
set({ phase = "Day" }) run(4)
check(shown("SignOpen") and not shown("SignClosed") and not shown("Shutters"), "day: open, shutters down")
check((leaf.CFrame.Position - shutPose.Position).Magnitude > 1.5, "day: door stands open")
local function lit(m) local k, a = 0, 0 for _, d in m:GetDescendants() do if d:IsA("BasePart") and d:GetAttribute("Lit") and d.Material == R.Enum.Material.Neon then a += 1 if d.Color.R > 0.3 then k += 1 end end end return k, a end
local dayLit = lit(street)
set({ phase = "Night" }) run(8)
local nightLit, all = lit(street)
check(all > 10 and nightLit < dayLit and nightLit > 0, "the street goes to bed: " .. dayLit .. " to " .. nightLit .. " of " .. all)
local book for _, d in shop3:GetDescendants() do if d:HasTag("ShopFloat") then for _, q in d:GetDescendants() do if q:IsA("BasePart") then book = q end end end end
local p0 = book.CFrame.Position run(1.5) check((book.CFrame.Position - p0).Magnitude > 0.02, "loose things drift")
local far = (book.CFrame.Position - p0).Magnitude run(60) check((book.CFrame.Position - p0).Magnitude < 3, "and do not wander off: " .. far)
-- the map goes away and comes back in the middle of a swing
root.Position = R.Vector3.new(-8, 3, -4) run(0.4) children.Shop3 = nil run(1) children.Shop3 = shop3 run(4) root.Position = R.Vector3.new(-40, 3, -20) run(6)
check((leaf.CFrame.Position - shutPose.Position).Magnitude < 0.3, "door still fits its frame after the map came back: " .. (leaf.CFrame.Position - shutPose.Position).Magnitude)
check(inner and math.abs(inner.Brightness - 1.4) < 1e-4, "the lamp inside was changed: " .. tostring(inner and inner.Brightness))
do -- every real shop: one door, the front's toggles, and only the front's lights
	for st = 3, 6 do
		local m, ours, all, doors = build("Shop" .. st), 0, 0, 0
		for _, d in m:GetDescendants() do
			if d:IsA("Light") then all += 1 if d:GetAttribute("Front") then ours += 1 check(d.Parent.CFrame.Position.Z < 6, "Shop" .. st .. " front light deep inside the room") end end
			if d:HasTag("FrontDoor") then doors += 1 end
		end
		check(doors == 1, "Shop" .. st .. " has " .. doors .. " front doors")
		check(ours > 4 and ours < all, "Shop" .. st .. " lights: " .. ours .. " of " .. all .. " are the front's")
		for _, k in { "SignOpen", "SignClosed", "Shutters", "Up_sandwich_board" } do check(m:FindFirstChild("Toggle_" .. k, true) ~= nil, "Shop" .. st .. " lost " .. k) end
	end
end
check(#warned == 0, "no warnings: " .. tostring(warned[1]))
print("away_shopfront: " .. (n - fails) .. "/" .. n .. " passed, events " .. table.concat(events, " "))
if fails > 0 then require("@lune/process").exit(1) end
