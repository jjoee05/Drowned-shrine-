--!nocheck
-- lune run tools/tests/away_oneshop : the one shop, all six steps. Owner: shop.
-- Every marker the game needs; the everyday spots never move; steps only add; part budget; and a body 1.9 wide walked over the REAL collision parts from the door to every spot.
local process = require("@lune/process")
local Kit = require("../../world/lib/Kit")
require("../../world/lib/shop_lib").init(Kit)
local One = require("../../world/lib/shop_one")
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL " .. m) end end
local FIXED = { "Door", "Till", "Customer", "Queue1", "Queue2", "Queue3", "Bell", "CertSpot", "Catalogue", "PaperSpot", "HollowSpot", "AmbroseSpot", "Stock1", "Stock2", "Stock3", "Stock4", "Stock5", "Stock6", "SpawnShop1", "SpawnShop2", "SpawnShop3", "SpawnShop4" }
local NEED = { [4] = { "Vault", "Mirror", "FittingRoom", "Raid1", "Raid2", "Raid3", "Raid4" }, [6] = { "Balcony1", "Balcony2", "Balcony3", "Balcony4", "FinaleHollow", "Skeleton" } }
local STAND = { "Till", "Customer", "Queue1", "Queue2", "Queue3", "HollowSpot", "AmbroseSpot", "SpawnShop1", "SpawnShop2", "SpawnShop3", "SpawnShop4", "Bench", "Bench2", "Bench3", "Bench4", "NightDoor", "Hall", "MirrorSpot", "Vault", "FittingRoom", "Records", "Raid1", "Raid2", "Raid3", "Raid4", "Balcony1", "Balcony2", "Balcony3", "Balcony4", "FinaleHollow" }
local Q, RAD = 0.5, 0.95
local first
for step = 1, 6 do
	local kit = Kit.new("One" .. step, 3)
	local model = One.build(kit, step)
	local marks, n, solid = {}, 0, {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Parent.Name == "Markers" then marks[d.Name] = d.CFrame
			else
				if d.Transparency < 1 then n += 1 end
				if d.CanCollide then
					local c, s = d.CFrame, d.Size
					local function ext(ax) return (math.abs(c.RightVector[ax]) * s.X + math.abs(c.UpVector[ax]) * s.Y + math.abs(c.LookVector[ax]) * s.Z) / 2 end
					local e, p = { ext("X"), ext("Y"), ext("Z") }, c.Position
					table.insert(solid, { x0 = p.X - e[1], x1 = p.X + e[1], y0 = p.Y - e[2], y1 = p.Y + e[2], z0 = p.Z - e[3], z1 = p.Z + e[3], cf = c, s = s, wedge = d:IsA("WedgePart") })
				end
			end
		end
	end
	first = first or marks
	for _, m in FIXED do check(marks[m] and (marks[m].Position - first[m].Position).Magnitude < 1e-3, `step {step}: {m} is missing or has moved`) end
	for k, l in NEED do if step >= k then for _, m in l do check(marks[m], `step {step}: marker {m} is missing`) end end end
	check(n <= 3500, `step {step}: {n} parts, over 3500`)
	-- how high can a foot stand at (x, z), coming from height y? A step of 1.3 up, 1.3 down
	local cells = {}
	for _, s in solid do for cx = math.floor(s.x0 / 4), math.floor(s.x1 / 4) do for cz = math.floor(s.z0 / 4), math.floor(s.z1 / 4) do
		local k = cx * 1000 + cz
		cells[k] = cells[k] or {}
		table.insert(cells[k], s)
	end end end
	local function inside(s, x, y, z, pad)
		local v = s.cf:PointToObjectSpace(Kit.V(x, y, z))
		return math.abs(v.X) < s.s.X / 2 + pad and math.abs(v.Y) < s.s.Y / 2 and math.abs(v.Z) < s.s.Z / 2 + pad
	end
	local function ground(x, z, y)
		local top
		for _, s in cells[math.floor(x / 4) * 1000 + math.floor(z / 4)] or {} do
			if not s.wedge and s.y1 <= y + 1.3 and s.y1 >= y - 1.3 and (not top or s.y1 > top) and inside(s, x, (s.y0 + s.y1) / 2, z, 0.05) then top = s.y1 end
		end
		return top
	end
	local function clear(x, z, y)
		for dx = -1, 1 do for dz = -1, 1 do
			if dx == 0 or dz == 0 then
				for _, s in cells[math.floor((x + dx * RAD) / 4) * 1000 + math.floor((z + dz * RAD) / 4)] or {} do
					if s.y1 > y + 1.35 and s.y0 < y + 5.2 then for _, h in { 1.5, 3, 4.6 } do if inside(s, x + dx * RAD, y + h, z + dz * RAD, 0) then return false end end end
				end
			end
		end end
		return true
	end
	local seen, queue = {}, {}
	local function key(x, z, y) return math.floor(x / Q + 0.5) .. "," .. math.floor(z / Q + 0.5) .. "," .. math.floor(y / 2.2 + 0.5) end
	local d = marks.Door.Position
	local x0, z0 = math.floor(d.X / Q) * Q, math.floor(d.Z / Q + 1) * Q
	local y0 = ground(x0, z0, 0)
	check(y0 and clear(x0, z0, y0), `step {step}: the door itself is blocked`)
	queue[1] = { x0, z0, y0 or 0 }
	seen[key(x0, z0, y0 or 0)] = true
	local i, reached = 1, {}
	while queue[i] do
		local c = queue[i]
		i += 1
		for m, cf in marks do local p = cf.Position if not reached[m] and math.abs(p.Y - c[3]) < 1.4 and (p.X - c[1]) ^ 2 + (p.Z - c[2]) ^ 2 < 1.7 then reached[m] = true end end
		for _, o in { { Q, 0 }, { -Q, 0 }, { 0, Q }, { 0, -Q } } do
			local x, z = c[1] + o[1], c[2] + o[2]
			if z > 0.4 then
				local y = ground(x, z, c[3])
				if y then
					local k = key(x, z, y)
					if not seen[k] and clear(x, z, y) then
						seen[k] = true
						table.insert(queue, { x, z, y })
					end
				end
			end
		end
	end
	local miss = {}
	for _, m in STAND do if marks[m] and not reached[m] then table.insert(miss, m) end end
	check(#miss == 0, `step {step}: cannot walk to {table.concat(miss, ", ")}`)
	-- the things the shop can get wrong (ANOMALY.md 6 and 12): each its own named group from its step on, wrong versions hidden, none of them in the way
	local names, keys = {}, {}
	for _, d in model:GetDescendants() do
		if d:GetAttribute("Anomaly") then names[string.sub(d.Name, 5)] = d end
		local k = d:GetAttribute("Key")
		if k then
			keys[k] = true
			if string.sub(k, 1, 6) == "Wrong_" then for _, q in d:GetDescendants() do if q:IsA("BasePart") then check(q.Transparency == 1 and not q.CanCollide and q:GetAttribute("ShowT") ~= nil, `step {step}: {k} can be seen already`) elseif q:IsA("Light") then check(not q.Enabled, `step {step}: {k} glows already`) end end end
		end
	end
	for from, l in { [1] = { "Stool1", "Stool2", "Stool3", "Stool4", "PriceBoard", "Lantern1", "Lantern2", "Portrait", "Box1", "Box12", "Floorboard", "CoatStand", "DoorBell", "DawnPhoto", "Chalk1", "Chalk3", "Candle" }, [3] = { "Mirror" }, [4] = { "Clock", "ClockHour", "ClockMinute", "Records" }, [5] = { "Cupboard" }, [6] = { "Skeleton" } } do
		for _, m in l do check((names[m] ~= nil) == (step >= from), `step {step}: the {m} should {if step >= from then "" else "not "}be there`) end
	end
	for from, l in { [1] = { "S1", "S2" }, [4] = { "S10" }, [5] = { "S12", "S13" } } do for _, k in l do check((keys["Wrong_" .. k] ~= nil) == (step >= from), `step {step}: Wrong_{k}`) end end
	for _, m in { "Portrait", "Floorboard", "DoorBell", "Box1" } do check(typeof(names[m]:GetAttribute("Pivot")) == "CFrame", m .. " has nothing to turn about") end
	-- room to walk a candle round the customer: six studs, on every side that is not the counter
	local cu = marks.Customer.Position
	for a = 0, 23 do for _, rr in { 2, 4, 5.6 } do
		local x, z = cu.X + math.cos(a * math.pi / 12) * rr, cu.Z + math.sin(a * math.pi / 12) * rr
		if z < 11.4 then check(ground(x, z, 0) and clear(x, z, 0), `step {step}: something stands {rr} studs from the customer, at {math.floor(x)}, {math.floor(z)}`) end
	end end
	if step < 4 then check(not reached.Vault, "the vault is open too early") end
	print(`step {step}: {n} parts, {i} places a foot can stand`)
end
print(if bad == 0 then "away_oneshop: all good" else bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
