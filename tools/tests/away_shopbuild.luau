--!nocheck
-- lune run tools/tests/away_shopbuild : the real client/ShopBuild on the real maps, steps 4 to 6 (and the street step, which it must leave alone). Owner: shop.
-- In the middle the room is not all there; at the end every part, every light and the camera are exactly as the map says, also when the map is late, comes in pieces, or never comes.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL " .. m) end end
local Kit = require("../../world/lib/Kit")
require("../../world/lib/shop_lib").init(Kit)
local One = require("../../world/lib/shop_one")
local base = { CFrame = R.CFrame, Vector3 = R.Vector3 }
local Show = luau.load(fs.readFile("src/shared/BuildShow.luau"), { debugName = "BuildShow", environment = base })()
local function signal() local s = { l = {} } function s:Connect(f) table.insert(s.l, f) return { Disconnect = function() s.dead = true end } end function s:Fire(...) for _, f in s.l do f(...) end end return s end
local function world(from)
	local w = { maps = {}, frame = signal(), cut = nil, cam = { mode = "play" }, events = {}, folder = nil }
	w.real = { move = function(on) w.moving = on end, left = function() return w.bare or 0 end }
	w.maps["Shop" .. from] = from >= 3 and One.build(Kit.new("Shop" .. from, 3), from) or require("../../world/Shop" .. from)(Kit)
	local cam = { cutscene = function(fn) w.cam.mode = "cutscene" w.fn = fn return {} end, release = function() w.cam.mode = "play" end, setUIMode = function(on) w.cam.ui = on end, shake = function() end }
	local mods = { Net = { on = function(_, f) w.cut = f end }, Signal = { new = signal }, BuildShow = Show, Camera = cam }
	local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Enum = { BulkMoveMode = { FireCFrameChanged = 0 } }, Instance = { new = function(c) local i = R.Instance.new(c) w.folder = i return setmetatable({}, { __index = function(_, k) if k == "Destroy" then return function() w.gone = true i:Destroy() end end return i[k] end, __newindex = function(_, k, v) if k ~= "Parent" then i[k] = v end end }) end } }
	env.game = { GetService = function(_, s) return if s == "RunService" then { RenderStepped = w.frame } else { WaitForChild = function() return mods end } end }
	env.workspace = { FindFirstChild = function(_, k) return w.maps[k] end, BulkMoveTo = function(_, p, c) for i, q in p do q.CFrame = c[i] end end }
	env.script = { Parent = { FindFirstChild = function(_, k) return if k == "Camera" then cam elseif k == "RealSurfaces" then w.real else nil end } }
	env.require = function(m) return m end
	w.M = luau.load(string.gsub(fs.readFile("src/client/ShopBuild.luau"), "c%.Parent = s%.folder", "c.Parent = nil"), { debugName = "ShopBuild", environment = env })()
	w.M.init() w.M.start()
	w.M.changed:Connect(function(e) table.insert(w.events, e) end)
	return w
end
local function snap(m) local l = {} for _, d in m:GetDescendants() do if d:IsA("BasePart") then l[d] = { d.CFrame, d.Transparency } elseif d:IsA("Light") then l[d] = { nil, nil, d.Enabled } end end return l end
for step = 4, 6 do
	for _, late in { 1.4, 3 } do
		local w = world(step - 1)
		w.cut("ShopUpgrade", { from = step - 1, to = step, seconds = 7 })
		check(w.M.busy() and w.cam.mode == "cutscene", `step {step}: nothing started`)
		local new = One.build(Kit.new("Shop" .. step, 3), step)
		local home, t, hidden = snap(new), 0, 0
		while t < 9 do
			if t >= late and not w.maps["Shop" .. step] then w.maps["Shop" .. step], w.maps["Shop" .. (step - 1)] = new, nil end
			w.frame:Fire(1 / 30)
			t += 1 / 30
			local cf, fov = nil, nil
			if w.cam.mode == "cutscene" then cf, fov = w.fn() check(cf and cf.X == cf.X and fov > 40 and fov < 80, `step {step}: the camera is lost`) end
			if math.abs(t - late - 1.2) < 0.02 then for d, q in home do if q[2] and q[2] < 1 and d.Transparency >= 1 then hidden += 1 end end end
		end
		check(hidden > 60, `step {step}: the room was there at once ({hidden} hidden)`)
		local off = 0
		for d, q in home do if q[1] and (d.CFrame ~= q[1] or d.Transparency ~= q[2]) or q[3] ~= nil and d.Enabled ~= q[3] then off += 1 end end
		check(off == 0, `step {step}, map after {late} s: {off} things not back where the map has them`)
		check(not w.M.busy() and w.cam.mode == "play" and w.cam.ui == false, `step {step}: the player did not get his eyes back`)
		check(table.concat(w.events, " ") == "start rise done", `step {step}: ` .. table.concat(w.events, " "))
	end
end
-- a slow phone (Jamie, 2 Jan: "walls missing"): the new house comes in forty bursts over five seconds while the old one still stands. At no moment may a wall be missing, nor two houses stand in one place
for step = 4, 6 do
	local w = world(step - 1)
	local old = w.maps["Shop" .. (step - 1)]
	local new = One.build(Kit.new("Shop" .. step, 3), step)
	local shell, whole, kids = {}, 0, {}
	for _, d in new:GetDescendants() do if d:IsA("BasePart") then whole += 1 local st = false for _, g in new:GetChildren() do if g.Name == "Step_" .. step and d:IsDescendantOf(g) then st = true end end if not st and d.Transparency < 1 then shell[d] = true end end end
	local oldShell = {}
	for _, d in old:GetDescendants() do local u = old:FindFirstChild("Until_" .. step) if d:IsA("BasePart") and d.Transparency < 1 and not (u and d:IsDescendantOf(u)) then oldShell[d] = true end end
	new:SetAttribute("Pieces", whole)
	for _, g in new:GetChildren() do for _, c in g:GetChildren() do table.insert(kids, { c, g }) end end
	for _, k in kids do k[1].Parent = nil end
	w.cut("ShopUpgrade", { from = step - 1, to = step, seconds = 7 })
	local t, given, holes, double, rose = 0, 0, 0, 0, nil
	while t < 16 do
		if t >= 1.4 then
			w.maps["Shop" .. step] = new
			local want = math.min(#kids, math.ceil((t - 1.4) / 5 * 40) * math.ceil(#kids / 40))
			while given < want do given += 1 kids[given][1].Parent = kids[given][2] end
		end
		w.frame:Fire(1 / 30)
		t += 1 / 30
		local a, b, n, m = 0, 0, 0, 0
		for d in oldShell do n += 1 if d.Transparency < 1 then a += 1 end end
		for d in shell do m += 1 if d.Transparency < 1 and d:IsDescendantOf(new) then b += 1 end end
		if a < n and b < m then holes += 1 end
		if t > 1.45 and a > 0 and b > 0 then double += 1 end
		if b == m and not rose then rose = t end
		w.bare = if t < 8 then 5 else 0 -- the last surface is on at 8 s
	end
	check(holes == 0, `step {step}, a slow phone: {holes} frames with walls missing`)
	check(w.moving == false and rose and rose >= 8, `step {step}: shown before its surfaces were on ({rose}), or the hurry never ended`)
	check(double <= 1, `step {step}, a slow phone: two houses in one place for {double} frames`)
	check(not w.M.busy() and w.cam.mode == "play", `step {step}, a slow phone: stuck`)
	print(string.format("  step %d on a slow phone: the new house stands at %.1f s, no frame without walls", step, rose or -1))
end
local w = world(5)
w.cut("ShopUpgrade", { to = 6 })
for _ = 1, 16 * 30 do w.frame:Fire(1 / 30) end
check(not w.M.busy() and w.cam.mode == "play", "the map never came, and the player is stuck")
local s = world(2)
s.cut("ShopUpgrade", { to = 3 }) s.cut("Raid", {}) s.cut("ShopUpgrade", nil)
check(not s.M.busy(), "the street step belongs to the front's waking")
print(if bad == 0 then "away_shopbuild: all good" else bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
