--!nonstrict
-- Small drawings made of frames: wands, runes, seals, signatures, coins, candles. Owner: panels.
--   wand(parent, x, y, len, wand|{wood,core,handle,rune}, {rot, thick, glow, z}) → Frame centred on (x, y), handle on the left
--   poly(parent, pts {{x,y}..} in 0..1, x, y, size, thick, color, {z, trans, upto=0..1}) → Frame     affinity icons are the rune glyphs of the six basic runes
--   affIcon(parent, aff, x, y, size, color, z) · seal(parent, cx, cy, d, sealId, z) · signature(parent, name, hand, x, y, w, h, z)
--   coin(parent, cx, cy, d, z) · coins(parent, n, cx, cy, size, {color}) → Frame,label · candle(parent, cx, bottom, h) → set(0..1) · sprig corners
local Theme = require("./Theme")
local Carve = require("./CarveSim")
local Shapes = require("./WandShapes")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local Draw = {}
local Items
function Draw.items()
	if Items == nil then
		local ok, m = pcall(function() return require(Shared.Items) end)
		Items = ok and m or { materials = {}, runes = {}, handles = {}, upgrades = {}, supplies = {}, stages = {}, tools = {}, woods = {}, cores = {}, affs = { "care", "power", "precision", "luck", "nature", "mischief" }, costOf = function() return {} end }
	end
	return Items
end
function Draw.mat(id) return Draw.items().materials[id or ""] or { name = id or "?", color = "#8a6a48", tier = 1, desc = "", kind = "misc", aff = {}, temper = 0 } end
function Draw.find(list, id)
	for _, e in list or {} do if e.id == id then return e end end
	return nil
end
local affRune = { care = "mending", power = "spark", precision = "needle", luck = "clover", nature = "leaf", mischief = "grin" }
Draw.affName = { care = "Care", power = "Power", precision = "Precision", luck = "Luck", nature = "Nature", mischief = "Mischief" }
Draw.affColor = { care = Theme.hex("#b0475e"), power = Theme.hex("#c0561c"), precision = Theme.hex("#2c5a8f"), luck = Theme.hex("#3b7a3a"), nature = Theme.hex("#5f7a22"), mischief = Theme.hex("#8a5a12") }
Draw.tierColor = { Dud = Theme.hex("#6d5a48"), Poor = Theme.hex("#7a6a50"), Decent = Theme.hex("#3d6f5a"), Fine = Theme.hex("#27598c"), Superb = Theme.hex("#7c1526"), Masterpiece = Theme.hex("#b57a12") }
local function hash(s)
	local h = 7
	for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 1000003 end
	return h
end
Draw.hash = hash

function Draw.poly(parent, pts, x, y, size, thick, color, o)
	o = o or {}
	local f = box(parent, x, y, size, size, { z = o.z, name = o.name or "Glyph" })
	local total = 0
	for i = 2, #pts do total += math.sqrt((pts[i][1] - pts[i - 1][1]) ^ 2 + (pts[i][2] - pts[i - 1][2]) ^ 2) end
	local left = total * (o.upto or 1)
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local l = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		if left <= 0 then break end
		local k = math.min(1, left / math.max(l, 1e-6))
		line(f, a[1] * size, a[2] * size, (a[1] + (b[1] - a[1]) * k) * size, (a[2] + (b[2] - a[2]) * k) * size, thick, color, { round = true, trans = o.trans })
		left -= l
	end
	return f
end
function Draw.runeGlyph(id)
	local r = Draw.find(Draw.items().runes, id)
	return r and r.glyph or { { 0.5, 0.12 }, { 0.5, 0.88 } }
end
function Draw.affIcon(parent, aff, cx, cy, size, color, z)
	return Draw.poly(parent, Draw.runeGlyph(affRune[aff]), cx - size / 2, cy - size / 2, size, math.max(2, size * 0.1), color or Draw.affColor[aff] or C.ink, { z = z })
end
function Draw.topAffs(aff, n)
	local l = {}
	for k, v in aff or {} do if type(v) == "number" and v > 0.04 then table.insert(l, { k, v }) end end
	table.sort(l, function(a, b) return if a[2] == b[2] then a[1] < b[1] else a[2] > b[2] end)
	for i = #l, (n or 3) + 1, -1 do l[i] = nil end
	return l
end

-- a wand in its own shape: the outline of the real model (WandShapes, measured from the meshes), in slices lit from above. w.id = "h" or o.turned: the plain turned stick below, for showing a handle or a length
local function shaped(parent, x, y, len, w, o)
	local Items = Draw.items()
	local shape = Items.wandModel and Shapes[Items.wandModel(w)]
	if not shape or w.id == "h" or o.turned then return nil end
	local wood, core = Theme.hex(Draw.mat(w.wood).color or "#8a6a48"), Theme.hex(Draw.mat(w.core).color or "#ffffff")
	local thick = o.thick or len * 0.085
	local k = math.clamp(thick / (shape.h * len), 0.55, 1.5) * len -- a slim wand is drawn a little stouter, never a different shape
	local f = box(parent, x, y, len, thick, { anchor = { 0.5, 0.5 }, rot = o.rot, z = o.z, name = "Wand" })
	local cy = thick / 2 - shape.mid * k
	local grads = {}
	for i, q in shape.kinds do
		local c = if q == "wood" then wood elseif q == "core" then Theme.shade(core, 1.15) else Theme.hex(q)
		grads[i] = if q == "core" then { Theme.shade(core, 1.5), c, Theme.shade(core, 0.8) } else { Theme.shade(c, 1.5), Theme.shade(c, 1.08), Theme.shade(c, 0.42) }
	end
	local s = shape.s
	-- the picture, if it has been uploaded: greys tinted by the wood, the fittings in their own colours
	local n = Items.wandModel(w)
	local px, ph = cy + shape.y0 * k, (shape.y1 - shape.y0) * k
	local pic = Theme.image("ui_" .. n .. "_wood") ~= nil
	if pic then
		if o.shadow ~= false then Theme.picture(f, "ui_" .. n .. "_wood", len * 0.012, px + thick * 0.13, len, ph, { color = C.shadow, trans = 0.62, z = 1 }) end
		Theme.picture(f, "ui_" .. n .. "_wood", 0, px, len, ph, { color = Theme.shade(wood, 1.35), z = 2 })
		if shape.core then Theme.picture(f, "ui_" .. n .. "_core", 0, px, len, ph, { color = if not w.core or w.core == "none" then Theme.shade(wood, 0.8) else Theme.shade(core, 1.3), z = 2 }) end
		Theme.picture(f, "ui_" .. n .. "_fit", 0, px, len, ph, { z = 3 })
	end
	local bare = not w.core or w.core == "none"
	for i = 1, if pic then 0 else #s, 5 do
		local x0, x1, y0, y1, q = s[i], s[i + 1], s[i + 2], s[i + 3], s[i + 4]
		if o.shadow ~= false and (x1 - x0) * len >= 3 and y1 > 0 then box(f, x0 * len + len * 0.012, cy + y1 * k, (x1 - x0) * len + 1, thick * 0.13, { color = C.shadow, trans = 0.76, z = 1 }) end
		local g = if bare and shape.kinds[q] == "core" then grads[1] else grads[q]
		local h = math.max(2, (y1 - y0) * k)
		box(f, x0 * len - 0.4, cy + y0 * k, (x1 - x0) * len + 1.2, h, { grad = g, gradRot = 90, z = if shape.kinds[q] == "wood" then 2 else 3, corner = if (x0 <= 0.001 or x1 >= 0.999) and h > 5 then 3 else nil })
	end
	if not bare then
		local tx, ty = len * 0.99, cy
		for i = #s - 4, 1, -5 do if s[i + 1] >= 0.985 then ty = cy + (s[i + 2] + s[i + 3]) / 2 * k break end end
		box(f, tx, ty, thick * 0.2, thick * 0.2, { color = Theme.shade(core, 1.3), corner = 0.5, anchor = { 0.5, 0.5 }, z = 4 })
		if o.glow ~= false then for i = 1, 3 do box(f, tx, ty, thick * (0.25 + i * 0.36), thick * (0.25 + i * 0.36), { color = core, trans = 0.66 + i * 0.09, corner = 0.5, anchor = { 0.5, 0.5 }, z = 3 }) end end
	end
	if w.rune and w.rune ~= "none" and len > 200 then
		local a, b = 0, 0 -- the wood just there
		for i = 1, #s, 5 do if s[i] <= shape.rune and s[i + 1] >= shape.rune then a, b = math.min(a, s[i + 2]), math.max(b, s[i + 3]) end end
		local z = math.clamp((b - a) * k * 0.62, 12, thick * 0.6)
		Draw.poly(f, Draw.runeGlyph(w.rune), shape.rune * len - z / 2, cy + (a + b) / 2 * k - z / 2, z, math.max(2, z / 11), C.brassLight, { z = 5 })
	end
	return f
end
-- a turned wand: thin slices of one long profile, lit from above
function Draw.wand(parent, x, y, len, w, o)
	o = o or {}
	w = w or {}
	local real = shaped(parent, x, y, len, w, o)
	if real then return real end
	local wood, core = Draw.mat(w.wood), Draw.mat(w.core)
	local col = Theme.hex(wood.color or "#8a6a48")
	local thick = o.thick or len * 0.085
	local prof = Carve.new({ wood = w.wood or "ash", tier = 2, seed = hash(w.id or w.name or (tostring(w.wood) .. tostring(w.core))) })
	prof.knots = {}
	prof.trick = { wave = 1 }
	local f = box(parent, x, y, len, thick, { anchor = { 0.5, 0.5 }, rot = o.rot, z = o.z, name = "Wand" })
	local n = o.slices or 26
	local shade = { Theme.shade(col, 1.45), Theme.shade(col, 1.05), Theme.shade(col, 0.45) }
	if o.shadow ~= false then box(f, len * 0.02, thick * 0.62, len * 0.94, thick * 0.5, { color = C.shadow, trans = 0.72, corner = 0.5, z = 1 }) end
	local hn = if w.handle == "bare" then 0 else 0.29
	for i = 0, n - 1 do
		local u = (i + 0.5) / n
		local h = math.max(3, prof:shape(u) * thick)
		local handle = u < hn
		local s = shade
		if handle and w.handle == "brass" and (u < 0.06 or u > 0.24) then s = { C.brassLight, C.brass, C.brassDark } end
		if handle and w.handle == "resin" then s = { Theme.hex("#e8b45a"), Theme.hex("#a8641c"), Theme.hex("#4d2706") } end
		box(f, u * len, thick / 2, len / n + 1.4, h, { grad = s, anchor = { 0.5, 0.5 }, z = 2, corner = if i == 0 or i == n - 1 then 3 else nil })
		if handle and (w.handle == "cord" or w.handle == "carved") and i % 2 == 0 then
			box(f, u * len, thick / 2, math.max(2, len * 0.008), h * 1.12, { color = if w.handle == "cord" then Theme.hex("#c9a56a") else Theme.shade(col, 0.4), anchor = { 0.5, 0.5 }, rot = if w.handle == "cord" then 16 else 34, z = 3, corner = 2 })
		end
	end
	if w.core and w.core ~= "none" then -- a thread of the core shows at the tip
		local cc = Theme.hex(core.color or "#ffffff")
		box(f, len * 0.985, thick / 2, thick * 0.34, thick * 0.34, { color = Theme.shade(cc, 1.2), corner = 0.5, anchor = { 0.5, 0.5 }, z = 4 })
		if o.glow ~= false then for i = 1, 3 do box(f, len * 0.985, thick / 2, thick * (0.4 + i * 0.42), thick * (0.4 + i * 0.42), { color = cc, trans = 0.66 + i * 0.09, corner = 0.5, anchor = { 0.5, 0.5 }, z = 3 }) end end
	end
	if w.rune and w.rune ~= "none" and len > 200 then Draw.poly(f, Draw.runeGlyph(w.rune), len * 0.36, thick / 2 - thick * 0.24, thick * 0.48, 2, C.brassLight, { z = 5 }) end
	return f
end

function Draw.coin(parent, cx, cy, d, z)
	local f = box(parent, cx, cy, d, d, { grad = { Theme.hex("#fbe39a"), C.brass, Theme.hex("#8d5f18") }, gradRot = 60, corner = 0.5, anchor = { 0.5, 0.5 }, z = z, stroke = math.max(1.5, d * 0.05), strokeColor = Theme.hex("#4a2c08") })
	local r = box(f, d * 0.14, d * 0.14, d * 0.72, d * 0.72, { corner = 0.5, stroke = math.max(1, d * 0.035), strokeColor = Theme.hex("#7a531a"), strokeTrans = 0.2 })
	-- a crooked wand on every penny
	line(r, d * 0.2, d * 0.54, d * 0.4, d * 0.32, math.max(2, d * 0.09), Theme.hex("#6b4410"), { round = true })
	line(r, d * 0.4, d * 0.32, d * 0.54, d * 0.14, math.max(1.5, d * 0.06), Theme.hex("#6b4410"), { round = true })
	return f
end
function Draw.coins(parent, n, x, y, size, o) -- coin + number, left aligned at x, centred on y
	o = o or {}
	local f = box(parent, x, y - size * 0.6, o.w or size * 4, size * 1.2, { z = o.z, name = "Coins" })
	Draw.coin(f, size * 0.5, size * 0.6, size * 0.92)
	local l = text(f, tostring(n), size * 1.14, 0, (o.w or size * 4) - size * 1.14, size * 1.2, { font = o.font or F.bold, size = size * 0.86, color = o.color or C.ink, v = "m", wrap = false, scaled = true })
	return f, l
end

-- wax impression: how many lamps stand round the crooked key? (that is the whole point: they can be counted)
local lamps = { town = 6, guild = 8, seven = 7, five = 5, smudged = 6 }
function Draw.seal(parent, cx, cy, d, id, z)
	local seals = {}
	pcall(function() seals = require(Shared.Story.Papers).seals end)
	local s = seals[id or "town"] or {}
	local f = Theme.waxSeal(parent, cx, cy, d, { color = Theme.hex(s.color or "#7c1526"), seed = hash(id or "town") % 50 + 1, z = z })
	local n = s.lamps or lamps[id or "town"] or 6
	local lit, dk = Theme.shade(Theme.hex(s.color or "#7c1526"), 1.9), Theme.shade(Theme.hex(s.color or "#7c1526"), 0.4)
	local e = box(f, d * 0.18, d * 0.18, d * 0.64, d * 0.64, { z = 6, name = "Impression" })
	local m = d * 0.32
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2 - math.pi / 2
		local px, py = m + math.cos(a) * m * 0.74, m + math.sin(a) * m * 0.74
		local q = d * 0.075
		box(e, px + d * 0.006, py + d * 0.008, q, q * 1.3, { color = lit, trans = 0.35, corner = 0.35, anchor = { 0.5, 0.5 } })
		box(e, px, py, q, q * 1.3, { color = dk, corner = 0.35, anchor = { 0.5, 0.5 } })
		line(e, px - q * 0.45, py - q * 0.75, px + q * 0.45, py - q * 0.75, math.max(1, d * 0.012), dk)
	end
	-- the key, bent in the shank
	local t = math.max(2, d * 0.028)
	local ring = box(e, m, m * 0.7, d * 0.12, d * 0.12, { corner = 0.5, anchor = { 0.5, 0.5 }, stroke = t, strokeColor = dk })
	ring.Name = "Ring"
	line(e, m, m * 0.9, m + d * 0.025, m * 1.12, t, dk, { round = true })
	line(e, m + d * 0.025, m * 1.12, m - d * 0.01, m * 1.42, t, dk, { round = true })
	line(e, m - d * 0.01, m * 1.42, m + d * 0.055, m * 1.45, t, dk, { round = true })
	line(e, m, m * 1.27, m + d * 0.06, m * 1.3, t, dk, { round = true })
	return f
end
-- Hollow's V: a down-stroke, an up-stroke, then a tail that runs on under the name and hooks back
function Draw.hookV(parent, x, y, s, color, o)
	o = o or {}
	local f = box(parent, x, y, s * 3.6, s * 1.6, { z = o.z, name = "HookV" })
	local pts = { { 0, 0.12 }, { 0.1, 0.02 }, { 0.2, 0.1 }, { 0.44, 0.98 }, { 0.5, 1 }, { 0.58, 0.9 }, { 0.88, 0.1 }, { 1.02, 0 }, { 1.14, 0.1 }, { 1.1, 0.3 } }
	local tail = { { 0.5, 1 }, { 0.8, 1.16 }, { 1.3, 1.24 }, { 1.9, 1.22 }, { 2.5, 1.12 }, { 3, 0.98 }, { 3.28, 1.04 }, { 3.34, 1.24 }, { 3.2, 1.42 }, { 2.98, 1.4 } }
	for _, q in tail do if o.tail then q[1] = 0.5 + (q[1] - 0.5) * o.tail end end
	-- a broad steel nib: thick when it is pulled down, a hair when it is pushed up, a little drunk with ink where it rests
	local segs = {}
	local function spline(q, lo, hi, tail_)
		local n = #q
		local px, py = q[1][1], q[1][2]
		local steps = math.max(3, math.floor(s / 16))
		for i = 1, n - 1 do
			local p0, p1, p2, p3 = q[math.max(1, i - 1)], q[i], q[i + 1], q[math.min(n, i + 2)]
			for k = 1, steps do
				local t = k / steps
				local t2, t3 = t * t, t * t * t
				local function f1(c) return 0.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t2 + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t3) end
				local x, y = f1(1), f1(2)
				local dx, dy = x - px, y - py
				local l = math.max(1e-6, math.sqrt(dx * dx + dy * dy))
				local down = math.clamp((dy / l * 0.8 + dx / l * 0.35), 0, 1)
				local along = (i - 1 + t) / (n - 1)
				local w = (lo + (hi - lo) * down ^ 1.4) * (if tail_ then 1 - 0.55 * along else 1)
				table.insert(segs, line(f, px * s, py * s, x * s, y * s, math.max(1.6, w * s), color, { round = true }))
				px, py = x, y
			end
		end
	end
	spline(pts, 0.032, 0.115)
	spline(tail, 0.045, 0.085, true)
	return f, segs
end
local hands = { round = { "hand", 1, 0 }, cramped = { "child", 0.82, -1 }, looped = { "title", 1, -4 }, hook = { "hollow", 1, -3 } }
function Draw.signature(parent, name, hand, x, y, w, h, z)
	local q = hands[hand or "round"] or hands.round
	local f = box(parent, x, y, w, h, { z = z, rot = q[3], name = "Signature" })
	local ink = Theme.hex("#1c2a4a")
	if hand == "hook" then -- the initial is always the same V, whatever the name says
		Draw.hookV(f, 6, h * 0.1, h * 0.56, ink)
		text(f, name or "", h * 0.72, h * 0.1, w - h * 0.72, h * 0.6, { font = F[q[1]], size = h * 0.5, color = ink, v = "m", scaled = true, wrap = false })
	else
		text(f, name or "", 0, 0, w, h, { font = F[q[1]], size = h * 0.62 * q[2], color = ink, v = "m", scaled = true, wrap = false })
		if hand == "looped" then
			for i = 0, 2 do box(f, w * 0.3 + i * 26, h * 0.76, 30, 13, { corner = 0.5, stroke = 2, strokeColor = ink }) end
		elseif hand ~= "cramped" then line(f, 4, h * 0.84, math.min(w * 0.7, 240), h * 0.78, 3, ink, { round = true }) end
	end
	return f
end

-- a candle that burns down; returns set(0..1), frame
function Draw.candle(parent, cx, bottom, h, o)
	o = o or {}
	local w = h * 0.24
	local f = box(parent, cx - h * 0.4, bottom - h * 1.35, h * 0.8, h * 1.35, { z = o.z, name = "Candle" })
	local fw, fh = h * 0.8, h * 1.35
	box(f, fw / 2, fh - h * 0.05, h * 0.62, h * 0.12, { grad = { C.brassLight, C.brass, C.brassDark }, corner = 0.5, anchor = { 0.5, 0.5 }, stroke = 2, strokeColor = Theme.hex("#3a2107"), z = 1 })
	local stick = box(f, fw / 2, fh - h * 0.08, w, h, { grad = { Theme.hex("#fff4d8"), C.waxCandle, Theme.hex("#c9a870") }, gradRot = 0, corner = 4, anchor = { 0.5, 1 }, z = 2 })
	box(stick, w * 0.62, 0, w * 0.2, h * 0.24, { color = Theme.hex("#fff8e6"), corner = 0.5 })
	box(stick, w * 0.08, 0, w * 0.18, h * 0.15, { color = Theme.hex("#efdcb0"), corner = 0.5 })
	local flame = box(f, fw / 2, 0, w, h * 0.34, { anchor = { 0.5, 1 }, z = 4, name = "Flame" })
	local fl = {}
	for i, q in { { 1.5, "#ff9a3c", 0.82 }, { 0.62, "#ff8a2c", 0.25 }, { 0.42, "#ffd66e", 0 }, { 0.2, "#fffbe8", 0 } } do
		fl[i] = box(flame, w / 2, h * 0.34 - (if i == 1 then -h * 0.08 else 0), w * q[1], w * q[1] * (if i == 1 then 1 else 1.9), { color = Theme.hex(q[2]), trans = q[3], corner = 0.5, anchor = { 0.5, 1 }, z = i })
	end
	local function set(v, blue)
		v = math.clamp(v, 0, 1)
		local hh = h * (0.12 + 0.88 * v)
		Theme.tween(stick, 0.5, { Size = UDim2.fromOffset(w, hh) }, Enum.EasingStyle.Sine)
		Theme.tween(flame, 0.5, { Position = UDim2.fromOffset(fw / 2, fh - h * 0.08 - hh + 3) }, Enum.EasingStyle.Sine)
		if blue ~= nil then fl[2].BackgroundColor3 = Theme.hex(if blue then "#3f6cff" else "#ff8a2c") end
	end
	return set, f, flame
end
-- star/pip row: n of max
function Draw.pips(parent, x, y, n, max, size, color, z)
	for i = 1, max do box(parent, x + (i - 1) * size * 1.35 + size / 2, y, size * 0.72, size * 0.72, { color = if i <= n then color else C.paperEdge, trans = if i <= n then 0 else 0.55, rot = 45, anchor = { 0.5, 0.5 }, z = z, corner = 2 }) end
end
-- traits of a wand: icon, name and a drawn bar for the strongest three
function Draw.traits(parent, wand, x, y, w, o)
	o = o or {}
	local rowH = o.row or 40
	for i, e in Draw.topAffs(wand.aff, o.n or 3) do
		local yy = y + (i - 1) * rowH
		Draw.affIcon(parent, e[1], x + 15, yy + rowH / 2, 26, nil, o.z)
		text(parent, Draw.affName[e[1]] or e[1], x + 38, yy, w * 0.5, rowH, { size = o.size or 28, v = "m", scaled = true, z = o.z })
		local bx, bw = x + w * 0.6, w * 0.4
		box(parent, bx, yy + rowH / 2 - 5, bw, 10, { color = C.paperEdge, trans = 0.55, corner = 5, z = o.z })
		box(parent, bx, yy + rowH / 2 - 5, bw * math.clamp(e[2], 0.06, 1), 10, { color = Draw.affColor[e[1]], corner = 5, z = o.z })
	end
end
function Draw.temperWord(t)
	t = t or 0
	return if t < -0.55 then "very gentle" elseif t < -0.18 then "gentle" elseif t < 0.18 then "even-tempered" elseif t < 0.55 then "lively" else "wild"
end
return Draw
