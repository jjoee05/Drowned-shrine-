--!nocheck
-- lune run tools/tests/away_flames : the maths of client/Flames and client/Contact (colour of a flame, how it flickers, how much it matters by day, the patch under a thing). Owner: old PM chat. Nothing is drawn here.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local function load(name)
	return luau.load(fs.readFile("src/client/" .. name .. ".luau"), { debugName = name, environment = {
		game = { GetService = function() return { WaitForChild = function() return { WaitForChild = function(_, n) return "../../src/shared/" .. n end } end } end }, require = function(p) return require(p) end, Vector3 = R.Vector3, CFrame = R.CFrame, Color3 = R.Color3, Enum = R.Enum, Instance = R.Instance,
		math = math, string = string, table = table, task = {}, pcall = pcall, typeof = typeof, type = type, warn = print, next = next, workspace = {},
	} })()
end
local F, C = load("Flames"), load("Contact")
-- colour: a candle is orange, never red or white; hotter is whiter and bluer; daylight is near white
local r, g, b = F.kelvin(1900)
check(r > 0.99 and g > 0.5 and g < 0.62 and b < 0.15, `candle colour {r} {g} {b}`)
local r2, g2, b2 = F.kelvin(2700)
check(g2 > g and b2 > b + 0.15, "2,700 K is whiter than a candle")
local r3, g3, b3 = F.kelvin(6500)
check(math.abs(r3 - b3) < 0.06 and g3 > 0.9, `daylight is near white {r3} {g3} {b3}`)
local last = 0
for k = 1000, 12000, 250 do local _, _, bb = F.kelvin(k) check(bb >= last - 1e-6, "blue only rises with heat at " .. k) last = bb end
-- by day a flame matters less, never nothing; at night fully
check(F.dark(-0.3) == 1 and F.dark(0.9) == 0, "dark at the ends")
local was = 1
for y = -0.2, 0.9, 0.05 do local d = F.dark(y) check(d <= was + 1e-9 and d >= 0 and d <= 1, "dark falls as the sun rises") was = d end
-- flicker: alive but never a strobe. Between 0.7 and 1.1 (a gutter is a real dip), no jump of more than 4% in a sixtieth of a second, and no two flames in step
local lo, hi, jump, same = 9, 0, 0, 0
for s = 0, 9 do
	local seed = F.seed(s * 3.1, 2 + s, -s * 1.7)
	check(seed >= 0 and seed < 1, "seed in range")
	local prev = F.flicker(0, seed)
	for i = 1, 60 * 40 do
		local t = i / 60
		local f = F.flicker(t, seed)
		lo, hi, jump = math.min(lo, f), math.max(hi, f), math.max(jump, math.abs(f - prev))
		prev = f
		if s > 0 and math.abs(f - F.flicker(t, F.seed(0, 2, 0))) < 1e-4 then same += 1 end
	end
end
check(lo > 0.7 and hi < 1.1, `flicker stays in bounds {lo} {hi}`)
check(jump < 0.04, `no strobe: biggest step {jump}`)
check(hi - lo > 0.12, "flicker can be seen")
check(same < 60 * 40 * 9 * 0.02, "flames are not in step")
-- the patch: bigger than the foot, darker under big heavy things, never black
local w, d, t = C.patch(1, 1, 1)
local w2, d2, t2 = C.patch(5.3, 2.3, 7)
check(w > 1 and d > 1 and w2 > 5.3 and d2 > 2.3, "the patch reaches past the foot")
check(t2 < t and t2 >= 0.26 and t <= 0.5, `big things press harder {t} {t2}`)

-- ── the real thing over the real maps, with Lune's own instances (they refuse a wrong property name or type) ──────────────────────────────────────
local process = require("@lune/process")
local function signal() return { Connect = function(s, f) s.f = f return { Disconnect = function() s.f = nil end } end } end
local ws = R.Instance.new("Folder")
ws.Name = "Workspace"
local cam = { CFrame = R.CFrame.new(-3, 5.5, -14) }
local wp, sigs = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local function sig(i, n) sigs[i] = sigs[i] or {} sigs[i][n] = sigs[i][n] or signal() return sigs[i][n] end
R.implementProperty("Folder", "ChildAdded", function(i) return sig(i, "ChildAdded") end)
R.implementProperty("Folder", "ChildRemoved", function(i) return sig(i, "ChildRemoved") end)
R.implementProperty("Model", "DescendantAdded", function(i) return sig(i, "DescendantAdded") end)
R.implementProperty("Folder", "DescendantAdded", function(i) return sig(i, "DescendantAdded") end)
R.implementProperty("Folder", "DescendantRemoving", function(i) return sig(i, "DescendantRemoving") end)
R.implementProperty("Attachment", "WorldCFrame", function(i) return wp[i] end, function(i, v) assert(typeof(v) == "CFrame", "bad WorldCFrame") wp[i] = v end)
R.implementProperty("Attachment", "WorldPosition", function(i) return wp[i] end, function(i, v) assert(typeof(v) == "Vector3" and v.X == v.X, "bad WorldPosition") wp[i] = v end)
local sun = R.Vector3.new(0.4, 0.8, -0.4)
R.implementMethod("Folder", "Raycast", function(_, from, dir) -- flat ground at 0, a table top at 2.6 under the cart's awning, open sky
	if dir.Y < -0.5 then
		local top = if math.abs(from.X + 3.5) < 2.6 and math.abs(from.Z + 6.6) < 1.1 and from.Y > 2.6 then 2.6 else 0
		if from.Y > top and from.Y + dir.Y <= top then return { Position = R.Vector3.new(from.X, top, from.Z), Normal = R.Vector3.new(0, 1, 0), Instance = { Transparency = 0 } } end
	end
	return nil
end)
R.implementMethod("Model", "GetBoundingBox", function(m)
	local lo, hi = R.Vector3.new(1, 1, 1) * 1e6, R.Vector3.new(1, 1, 1) * -1e6
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then
		local h = p.Size.Magnitude / 2
		h = R.Vector3.new(math.min(h, p.Size.X), p.Size.Y / 2, math.min(h, p.Size.Z))
		lo, hi = lo:Min(p.CFrame.Position - h), hi:Max(p.CFrame.Position + h)
	end end
	return R.CFrame.new((lo + hi) / 2), hi - lo
end)
local L = { ClockTime = 21, ColorShift_Top = R.Color3.new(1, 0.9, 0.75), GetSunDirection = function() return sun end }
local render, touch, warned, later, actors = signal(), false, {}, {}, {}
local function live(name)
	-- Lune keeps the name CurrentCamera for itself, so the one place the modules read it is handed our camera instead
	return luau.load((string.gsub(fs.readFile("src/client/" .. name .. ".luau"), "workspace%.CurrentCamera", "CAMERA")), { debugName = name, environment = {
		CAMERA = cam, CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, NumberRange = R.NumberRange, NumberSequence = R.NumberSequence, NumberSequenceKeypoint = R.NumberSequenceKeypoint, ColorSequence = R.ColorSequence,
		Instance = R.Instance, workspace = ws, warn = function(m) table.insert(warned, tostring(m)) end, RaycastParams = { new = function() return {} end },
		task = { wait = function() end, spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end, delay = function(_, f) table.insert(later, f) end },
		require = function(m) return m end, math = math, string = string, table = table, pcall = pcall, typeof = typeof, type = type, next = next, tostring = tostring, setmetatable = setmetatable,
		game = { GetService = function(_, n)
			if n == "RunService" then return { RenderStepped = render } elseif n == "Lighting" then return L elseif n == "UserInputService" then return { TouchEnabled = touch } elseif n == "GuiService" then return { IsTenFootInterface = function() return false end }
			elseif n == "CollectionService" then return { GetInstanceAddedSignal = signal, GetInstanceRemovedSignal = signal, GetTagged = function() return actors end }
			elseif n == "Players" then return { PlayerAdded = signal(), GetPlayers = function() return {} end } end
			return { WaitForChild = function() return { WaitForChild = function() return require("../../src/shared/LightPlan") end, gen = { AssetIds = { images = { fx_shaft = 1, fx_streak = 2, fx_blob = 3, fx_edge = 4, fx_glow = 5 } } } } end }
		end },
	} })()
end
local function count(root, class, name) local n = 0 for _, d in root:GetDescendants() do if d.ClassName == class and (not name or d.Name == name) then n += 1 end end return n end
local Kit = require("../../world/lib/Kit")
for _, name in { "Shop1", "Street", "Shop2", "Area_road" } do
	for _, small in { false, true } do
		touch = small
		for _, c in ws:GetChildren() do c:Destroy() end
		table.clear(warned)
		local map = require("../../world/" .. name)(Kit)
		map.Parent = ws
		local authored = {}
		for _, d in map:GetDescendants() do if d.ClassName == "PointLight" then authored[d] = d.Brightness end end
		local actor = R.Instance.new("Part")
		actor.CFrame = R.CFrame.new(2, 0, -3)
		actor.Parent = ws
		local hit = R.Instance.new("Part")
		hit.Name, hit.Size, hit.Parent = "Hit", R.Vector3.new(2, 5, 1.5), actor
		actors = { actor }
		local Fl, Co = live("Flames"), live("Contact")
		local ok1, e1 = pcall(Fl.start)
		local ok2, e2 = pcall(Co.start)
		check(ok1, name .. " Flames.start: " .. tostring(e1))
		check(ok2, name .. " Contact.start: " .. tostring(e2))
		check(#warned == 0, name .. " warned: " .. tostring(warned[1]))
		if ok1 and ok2 then
			local ff, cf = ws:FindFirstChild("Flames"), ws:FindFirstChild("Contact")
			local nights = {}
			for _, hour in { { 21, -0.4 }, { 12, 0.9 } } do
				L.ClockTime, sun = hour[1], R.Vector3.new(0.3, hour[2], -0.4).Unit
				local lo, hi = 9, 0
				for i = 1, 90 do
					cam.CFrame = R.CFrame.new(-3 + i * 0.05, 5.5, -14)
					local okS, eS = pcall(Fl._.step, 1 / 30)
					check(okS, name .. " Flames.step: " .. tostring(eS))
					local okC, eC = pcall(Co._.step, 1 / 30)
					check(okC, name .. " Contact.step: " .. tostring(eC))
					if not (okS and okC) then break end
					for l, b in authored do if l.Parent and l.Parent.Name == "Light" then lo, hi = math.min(lo, l.Brightness / b), math.max(hi, l.Brightness / b) end end
				end
				local halos, cones, on = 0, 0, 0
				for _, e in Fl._.all do
					if e.halo and e.halo.b.Enabled then halos += 1 end
					if e.air and e.air.list[1].Enabled then cones += 1 end
					if e.core.Enabled then on += 1 end
				end
				local glowAwn = 0
				for _, d in ff:GetDescendants() do if d.ClassName == "SurfaceLight" and d.Enabled then glowAwn += 1 end end
				print(string.format("%-7s %-7s %2d h: %3d flames, %2d lit near, %2d halos, %d lanterns with lit air, %d glass glows, %d awnings glowing, map lamps x%.2f..%.2f | %3d patches, %d people", name, if small then "phone" else "console", hour[1], Fl.count, on, halos, cones, count(ff, "MeshPart", "GlassGlow") + count(ff, "Part", "GlassGlow"), glowAwn, lo, hi, Co.count, Co.people))
				nights[hour[1]] = { halos = halos, awn = glowAwn, hi = hi, lo = lo }
				check(on <= (if small then 4 else 10), "too many small lamps lit")
				if small then check(halos + cones == 0, "a phone gets nothing that glows in the air") end
				check(cones <= 2, "lit air under more than two lanterns at once: " .. cones)
				if name == "Shop1" and not small and hour[1] == 21 then check(cones >= 1, "no lit air under the cart lantern at night") end
			end
			if name == "Shop1" then
				check(Fl.count >= 3, "Shop1 has candles and lanterns: " .. Fl.count)
				check(Co.count >= 15, "Shop1 props stand on the ground: " .. Co.count)
				check(nights[12].awn >= 1 and nights[21].awn == 0, "the awning glows by day only")
				check(nights[12].hi < nights[21].hi, "flames matter less by day")
				if not small then check(nights[21].halos >= 3, "halos at night") end
			end
			if name == "Area_road" then
				check(Fl.count >= 4, "the road's cart has its candles, lanterns and fire: " .. Fl.count)
				check(Co.count >= 12, "the road's cart props stand on the ground: " .. Co.count)
			end
			check(Co.people == 1, "one patch under the one person")
			check(nights[21].lo > 0.5 and nights[21].hi < 1.2, string.format("map lamps flicker gently %.2f %.2f", nights[21].lo, nights[21].hi))
			-- everything goes when the map goes
			map.Parent = nil
			local s = sigs[ws] and sigs[ws].ChildRemoved
			Fl._.unbind(map) Co._.clear(map)
			check(Fl.count == 0 and Co.count == 0, "left behind after the map went: " .. Fl.count .. " " .. Co.count)
			for l, b in authored do check(math.abs(l.Brightness - b) < 1e-4, "a map lamp was not handed back as it was") end
		end
	end
end
print(`candle {math.round(r * 255)},{math.round(g * 255)},{math.round(b * 255)}  lantern {math.round(F.kelvin(2200) * 255)},{math.round(select(2, F.kelvin(2200)) * 255)},{math.round(select(3, F.kelvin(2200)) * 255)}  flicker {string.format("%.2f..%.2f", lo, hi)} step {string.format("%.3f", jump)}`)
print(if fails == 0 then "away_flames: all good" else `away_flames: {fails} FAILED`)
if fails > 0 then require("@lune/process").exit(1) end
