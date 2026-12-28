--!nonstrict
-- THE GREAT OAK, as something you can really cut (pure maths, loads in Lune). Owner: night.
-- The band of the trunk you cut is made of blocks: 16 round, 3 deep, 3 high, about a living heart. A wand bites the block it points at; when enough of the trunk is gone the oak
-- falls TOWARDS THE CUT. The server owns the truth (server/Missions/oak), the player's own machine runs the same sums for an answer on the same frame (client/Missions/oak), and
-- the model is cut on the same lines (art/models/night_oak.mjs). Local space: origin = foot of the trunk, y up, block 1 starts at +X and they run towards +Z.
local OakCut = {}
OakCut.S, OakCut.K, OakCut.H = 16, 3, 3
OakCut.N = 16 * 3 * 3
OakCut.R = { 4.7, 3.3, 2.0 } -- inner radius of each ring (ring 1 is under the bark)
OakCut.Y = { 4.2, 5.6, 7.0, 8.4 }
OakCut.HP = 32
OakCut.FALL = 0.47 -- share of the trunk that has to be cut through
local S, K, H, R, Y = OakCut.S, OakCut.K, OakCut.H, OakCut.R, OakCut.Y
local TAU = 2 * math.pi
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end

-- how far out the bark is. The same line in night_oak.mjs
function OakCut.outer(a: number, y: number): number
	local lobe = 0.5 + 0.5 * math.sin(a * 5 + 0.6 + math.sin(a))
	local flare = 6.0 - 0.05 * y + 4.4 * math.exp(-math.max(y, 0) / 3) * (0.4 + 0.6 * lobe * lobe)
	return flare * (1 + 0.045 * math.sin(a * 9 + y * 0.35) + 0.03 * math.sin(a * 17 - y * 0.5) + 0.025 * math.sin(a * 5 + y * 0.9))
end
function OakCut.id(s, k, h) return ((s - 1) % S) * 9 + (k - 1) * 3 + h end
function OakCut.cell(id) -- → sector, ring, row
	local i = id - 1
	return i // 9 + 1, (i % 9) // 3 + 1, i % 3 + 1
end
function OakCut.name(id, bark) local s, k, h = OakCut.cell(id) return if bark then `b_{s}_{h}` else `c_{s}_{k}_{h}` end
function OakCut.dir(s) local a = (s - 0.5) / S * TAU return math.cos(a), math.sin(a), a end
function OakCut.centre(id) -- → x, y, z of the block's middle; and of its outer face
	local s, k, h = OakCut.cell(id)
	local x, z, a = OakCut.dir(s)
	local y = (Y[h] + Y[h + 1]) / 2
	local out = if k == 1 then OakCut.outer(a, y) else R[k - 1]
	local r = (out + R[k]) / 2
	return x * r, y, z * r, x * out, z * out
end
local AREA = {}
do
	local last = 6.4
	for k = 1, K do
		AREA[k] = last * last - R[k] * R[k]
		last = R[k]
	end
end
local TOTAL = 6.4 * 6.4 -- the heart is never cut: at the end it snaps

function OakCut.new(tough: number?)
	local st = { hp = {}, gone = {}, n = 0, seam = {}, burn = {}, full = OakCut.HP * (tough or 1) }
	for i = 1, OakCut.N do st.hp[i] = st.full end
	return st
end
function OakCut.pack(st) -- for somebody who comes late, and to put a wrong guess right
	local t = {}
	for i = 1, OakCut.N do t[i] = if st.gone[i] then "0" else string.char(65 + math.floor(clamp(st.hp[i] / st.full, 0, 1) * 25)) end
	return table.concat(t)
end
function OakCut.unpack(st, s)
	st.n = 0
	for i = 1, OakCut.N do
		local c = string.byte(s, i)
		st.gone[i] = if c == 48 then true else nil
		if c == 48 then st.hp[i] = 0 st.n += 1 else st.hp[i] = st.full * (c - 65) / 25 end
	end
end
local function round(id) -- the blocks that touch it
	local s, k, h = OakCut.cell(id)
	local l = { OakCut.id(s + 1, k, h), OakCut.id(s - 1, k, h) }
	if h > 1 then l[#l + 1] = OakCut.id(s, k, h - 1) end
	if h < H then l[#l + 1] = OakCut.id(s, k, h + 1) end
	if k > 1 then l[#l + 1] = OakCut.id(s, k - 1, h) end
	if k < K then l[#l + 1] = OakCut.id(s, k + 1, h) end
	return l
end
OakCut.round = round
function OakCut.exposed(st, id) -- can it be seen, and hit?
	if st.gone[id] then return false end
	local _, k = OakCut.cell(id)
	if k == 1 then return true end
	for _, j in round(id) do if st.gone[j] then return true end end
	return false
end
-- what a line of sight meets. o, d = plain numbers in local space. → id | nil, distance, x, y, z ("bark" beyond the band is brought to the nearest block, so a thumb need not be exact)
function OakCut.aim(st, ox, oy, oz, dx, dy, dz, reach)
	local step = 0.2
	for i = 0, math.floor((reach or 46) / step) do
		local t = i * step
		local x, y, z = ox + dx * t, oy + dy * t, oz + dz * t
		local r = math.sqrt(x * x + z * z)
		if r < 11 and y > -1 and y < 34 then
			local a = math.atan2(z, x) % TAU
			if r <= OakCut.outer(a, y) then
				if y < 1.2 or y > 14 then return nil, t, x, y, z end
				local s = math.floor(a / TAU * S) % S + 1
				local outside = y < Y[1] or y > Y[4]
				local h = clamp(math.floor((y - Y[1]) / 1.4) + 1, 1, H)
				if outside then -- the bark just above or below: the nearest block that is left
					for k = 1, K do
						for _, g in { h, 2, 4 - h } do
							local id = OakCut.id(s, k, g)
							if not st.gone[id] then return id, t, x, y, z end
						end
					end
					return nil, t, x, y, z
				end
				if r < R[K] then return nil, t, x, y, z end -- the heart
				local k = if r >= R[1] then 1 elseif r >= R[2] then 2 else 3
				local id = OakCut.id(s, k, h)
				if not st.gone[id] then return id, t, x, y, z end
			end
		end
	end
	return nil
end

-- ── the wand ─────────────────────────────────────────────────────────────────────────────
-- grade: how hard it bites. Wood (its affinities): the way it bites. Core: its trick. Every line here is something you can SEE a wand do.
OakCut.TRICK = { feather = "light", unicorn_given = "light", dragon_pale = "light", dragon_pale_given = "light", whisker = "shake", whisker_given = "shake", unicorn_taken = "deep", serpent = "deep",
	phoenix = "burn", dragon_cinder = "burn", dragon_cinder_given = "burn", dragon_tempest = "jump", dragon_tempest_given = "jump" }
function OakCut.wand(w, combat) -- w = wand record or nil; combat = WandMath.combat(w)
	local a = w and w.aff or {}
	local power, precise, mischief, care = a.power or 0, a.precision or 0, a.mischief or 0, a.care or 0
	local c = combat or { dmg = 9, rate = 1.9, color = "#ffd58a" }
	return {
		bite = c.dmg, rate = clamp(c.rate, 1.4, 3.4), color = if w and w.core and w.core ~= "none" then c.color else "#ffdca6",
		wide = if power >= 0.6 then clamp(power * 0.5, 0.3, 0.7) else 0, -- a strong wood takes the neighbours too
		stray = clamp((mischief - precise) * 0.6, 0, 0.35), -- a twig hits what it likes
		neat = precise >= 0.45, -- finds the grain more easily: the light stays longer
		steady = clamp(0.45 + care * 0.6 - math.max(0, w and w.temper or 0) * 0.5, 0.1, 1), -- how a length rides behind it
		trick = OakCut.TRICK[w and w.core or "none"], lift = if OakCut.TRICK[w and w.core or "none"] == "light" then 2 else 1,
	}
end
local TRICKTEXT = { light = "What it lifts weighs nothing: two lengths at a time.", shake = "It thumps like a troll. Things come loose.", deep = "It goes in deep.", burn = "It leaves the wood smouldering.", jump = "It jumps." }
function OakCut.words(w, p) -- one line for the player who holds it
	local how = if p.wide > 0 then "Slow, wide bites" elseif p.neat then "Quick, exact bites" elseif p.stray > 0.08 then "It bites where it likes" else "Plain, honest bites"
	return how .. ". " .. (TRICKTEXT[p.trick or ""] or "No core, no tricks.")
end
local function dice(n) -- the same on both sides for the same press
	local v = math.sin(n * 12.9898 + 4.1414) * 43758.5453
	return v - math.floor(v)
end
OakCut.dice = dice
local function hurt(st, id, n, out)
	if st.gone[id] or n <= 0 then return end
	st.hp[id] -= n
	if st.hp[id] <= 0 then
		st.gone[id], st.n, st.burn[id], st.seam[id] = true, st.n + 1, nil, nil
		out.pop[#out.pop + 1] = id
	else out.hurt[#out.hurt + 1] = id end
end
-- one bite. seq = the number of the press. → { id = where it really went, pop = {ids}, hurt = {ids}, seam = bool }
function OakCut.bite(st, id, p, seq)
	local out = { id = id, pop = {}, hurt = {}, seam = false, stray = false }
	if st.gone[id] or not OakCut.exposed(st, id) then return nil end
	if p.stray > 0 and dice(seq) < p.stray then -- off it goes, round the side
		local s, _, h = OakCut.cell(id)
		local side = if dice(seq + 0.5) < 0.5 then -1 else 1
		for d = 2, 4 do
			local j = OakCut.id(s + side * d, 1, h)
			if not st.gone[j] then id, out.stray = j, true break end
		end
		out.id = id
	end
	if st.seam[id] then -- where the light shows the wood is ready to go: the whole slab
		out.seam = true
		st.seam[id] = nil
		local s, k = OakCut.cell(id)
		for h = 1, H do if OakCut.exposed(st, OakCut.id(s, k, h)) then hurt(st, OakCut.id(s, k, h), 1e6, out) end end
		for _, j in round(id) do if OakCut.exposed(st, j) then hurt(st, j, st.full * 0.34, out) end end
		return out
	end
	hurt(st, id, p.bite, out)
	if p.wide > 0 or p.trick == "shake" then
		local w = math.max(p.wide, if p.trick == "shake" and #out.pop > 0 then 0.8 else 0)
		if w > 0 then for _, j in round(id) do if OakCut.exposed(st, j) then hurt(st, j, p.bite * w, out) end end end
	end
	if p.trick == "deep" then
		local s, k, h = OakCut.cell(id)
		if k < K then hurt(st, OakCut.id(s, k + 1, h), p.bite * 0.8, out) end
	elseif p.trick == "jump" then
		local s, k, h = OakCut.cell(id)
		local j = OakCut.id(s + (if dice(seq + 0.3) < 0.5 then -1 else 1), k, math.floor(dice(seq + 0.7) * 3) + 1)
		if OakCut.exposed(st, j) then hurt(st, j, p.bite, out) end
	elseif p.trick == "burn" and not st.gone[id] then st.burn[id] = 3 end
	return out
end
function OakCut.smoulder(st, dt, out) -- server only
	for id, t in st.burn do
		st.burn[id] = if t > dt then t - dt else nil
		hurt(st, id, dt * 7, out)
	end
end
-- the light in the grain: always on the side you stand on (ax, az = from the trunk towards you), so that chasing it deepens your own cut and never leads you round the tree. roll = 0..1
function OakCut.nextSeam(st, ax, az, roll)
	local l = math.sqrt(ax * ax + az * az)
	if l < 0.01 then ax, az, l = 1, 0, 1 end
	local list = {}
	for s = 1, S do
		local x, z = OakCut.dir(s)
		local along = (x * ax + z * az) / l
		if along > 0.25 then
			for k = 1, K do
				if not (st.gone[OakCut.id(s, k, 1)] or st.gone[OakCut.id(s, k, 2)] or st.gone[OakCut.id(s, k, 3)]) then -- a column still holding
					for h = 1, H do
						local id = OakCut.id(s, k, h)
						if OakCut.exposed(st, id) then list[#list + 1] = { id, along + k * 0.3 + (if h == 2 then 0.05 else 0) } end
					end
				end
			end
		end
	end
	if #list == 0 then return nil end
	table.sort(list, function(a, b) return if a[2] ~= b[2] then a[2] > b[2] else a[1] < b[1] end)
	return list[math.floor(roll * math.min(4, #list)) + 1][1]
end
-- → share cut through 0..1, x, z of the cut (unit length times weight): where it will fall
function OakCut.state(st)
	local f, mx, mz = 0, 0, 0
	for s = 1, S do
		local x, z = OakCut.dir(s)
		for k = 1, K do
			if st.gone[OakCut.id(s, k, 1)] or st.gone[OakCut.id(s, k, 2)] or st.gone[OakCut.id(s, k, 3)] then
				local a = AREA[k] / S
				f += a
				mx += x * a
				mz += z * a
			end
		end
	end
	return f / TOTAL, mx, mz
end
-- where it goes: the cut, pulled a little by the way the tree has always leaned (lx, lz: length about 3)
function OakCut.fallDir(st, lx, lz)
	local _, mx, mz = OakCut.state(st)
	local x, z = mx + lx, mz + lz
	local l = math.sqrt(x * x + z * z)
	if l < 0.01 then return 1, 0 end
	return x / l, z / l
end

-- ── the fall, and what is left ───────────────────────────────────────────────────────────────────
OakCut.PIVOT = 5.6 -- height of the hinge
OakCut.TOP = { trunk = true, trunk_high = true, limbs = true, hollow = true, hollow_lip = true, leaves1 = true, leaves2 = true, leaves3 = true, leaves4 = true, top_end = true, burst = true, burst_wood = true, burst_splinters = true }
-- a heavy pillar on a hinge under gravity, worked out once and played everywhere from the same table. from, stop in radians → angles (10 a second), index at which it hits the ground
function OakCut.swing(from: number, stop: number): ({ number }, number)
	local th, om, list, hit = from, 0.03, {}, nil
	for i = 1, 200 do
		for _ = 1, 10 do
			om += (0.95 * math.sin(th) - om * 0.05) * 0.01
			th += om * 0.01
			if th >= stop and om > 0 then -- the ground answers: one heavy bounce, then a settle
				th = stop
				hit = hit or i
				om = if om > 0.35 then -om * 0.13 else 0
			end
		end
		list[i] = math.floor(math.min(th, stop) * 10000) / 10000
		if hit and i > hit + 4 and math.abs(list[i] - list[i - 3]) < 0.0005 then break end
	end
	return list, hit or #list
end
-- which pieces of the model can be seen: before, while and after it is cut. st = the blocks; down = it lies on the ground. → transparency 0 | 1, or nil = leave it alone
function OakCut.shows(name: string, st, down: boolean): number?
	local s, k, h = string.match(name, "^c_(%d+)_(%d+)_(%d+)$")
	if s then
		local id = OakCut.id(tonumber(s), tonumber(k), tonumber(h))
		if down and h ~= "1" or st.gone[id] then return 1 end
		if down then return 0 end
		for _, j in OakCut.round(id) do if st.gone[j] then return 0 end end
		return 1
	end
	s, h = string.match(name, "^b_(%d+)_(%d+)$")
	if s then return if st.gone[OakCut.id(tonumber(s), 1, tonumber(h))] or down and h ~= "1" then 1 else 0 end
	if name == "heart" then return if st.n > 0 and not down then 0 else 1 end
	if name == "stump_end" or name == "top_end" then return if st.n > 0 then 0 else 1 end
	if name == "splinters" or name == "burst" or name == "burst_wood" or name == "burst_splinters" then return if down then 0 else 1 end
	if name == "trunk" then return if down then 1 else 0 end
	return nil
end
-- where the lengths lie on the cart: x, y, z from the marker Bed, roll in degrees
OakCut.BED = { { 0, 0, -0.68, 0 }, { 0.1, 0, 0.72, 180 }, { -0.05, 0.52, 0.02, 180 }, { 0.12, 1.08, -0.5, 14 }, { 0, 1.2, 0.62, -8 } }
return OakCut
