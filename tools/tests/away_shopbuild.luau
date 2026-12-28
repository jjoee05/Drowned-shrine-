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
	w.maps["Shop" .. from] = from >= 3 and One.build(Kit.new("Shop" .. from, 3), from) or require("../../world/Shop" .. from)(Kit)
	local cam = { cutscene = function(fn) w.cam.mode = "cutscene" w.fn = fn return {} end, release = function() w.cam.mode = "play" end, setUIMode = function(on) w.cam.ui = on end, shake = function() end }
	local mods = { Net = { on = function(_, f) w.cut = f end }, Signal = { new = signal }, BuildShow = Show, Camera = cam }
	local env = { CFrame = R.CFrame, Vector3 = R.Vector3, Enum = { BulkMoveMode = { FireCFrameChanged = 0 } }, Instance = { new = function(c) local i = R.Instance.new(c) w.folder = i return setmetatable({}, { __index = function(_, k) if k == "Destroy" then return function() w.gone = true i:Destroy() end end return i[k] end, __newindex = function(_, k, v) if k ~= "Parent" then i[k] = v end end }) end } }
	env.game = { GetService = function(_, s) return if s == "RunService" then { RenderStepped = w.frame } else { WaitForChild = function() return mods end } end }
	env.workspace = { FindFirstChild = function(_, k) return w.maps[k] end, BulkMoveTo = function(_, p, c) for i, q in p do q.CFrame = c[i] end end }
	env.script = { Parent = { FindFirstChild = function(_, k) return if k == "Camera" then cam else nil end } }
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
local w = world(5)
w.cut("ShopUpgrade", { to = 6 })
for _ = 1, 12 * 30 do w.frame:Fire(1 / 30) end
check(not w.M.busy() and w.cam.mode == "play", "the map never came, and the player is stuck")
local s = world(2)
s.cut("ShopUpgrade", { to = 3 }) s.cut("Raid", {}) s.cut("ShopUpgrade", nil)
check(not s.M.busy(), "the street step belongs to the front's waking")
print(if bad == 0 then "away_shopbuild: all good" else bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
