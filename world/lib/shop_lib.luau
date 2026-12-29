--!nocheck
-- Building blocks for Lantern Lane and the six shops. All CFrames: -Z = outward / towards the viewer, +Y up.
local S = {}
local V, CF, A, look
S.C = { walnut = "#80583a", dark = "#5a3a25", oak = "#ab8054", honey = "#dcb884", plaster = "#c9b183", velvet = "#7c1526", green = "#3d6f5a", blue = "#27395c", brass = "#d9a648", wax = "#f3e1b8", iron = "#37312e", lantern = "#ffc48a", dusk = "#8fa8ff", stone = "#8b8478" }
local C = S.C
local NC = { collide = false, shadow = false }
S.NC = NC
S.TIMBER = { "#54402f", "#463527", "#5f4a37", "#4f3c2c" }
S.PLASTER = { "#d6bf90", "#c9b183", "#cdb48c", "#b8a075", "#d8c6a0", "#c2a27c" }
S.TILES = { { "#8a4a34", "#7a3f2e", "#95553a" }, { "#5d5a62", "#504e58", "#6a666c" }, { "#6b4a3a", "#5c3f33", "#775541" }, { "#4c5a56", "#43504e", "#566661" } }
S.GLOW = { "#857257", "#7a6a52", "#8c7552", "#746650" }
function S.init(Kit) V, CF, A, look = Kit.V, Kit.CF, Kit.A, Kit.look end

-- beam between two world points
function S.beam(kit, p, q, w, h, mat, color, o)
	return kit:box(look((p + q) / 2, q), V(w, h, (q - p).Magnitude), mat or "Wood", color or C.dark, o)
end
-- wall with rectangular holes. cf = bottom centre of the wall; holes {{x0,x1,y0,y1}} in local x
function S.wall(kit, cf, W, H, T, holes, mat, col, o)
	local xs = { -W / 2, W / 2 }
	for _, h in holes or {} do table.insert(xs, h[1]) table.insert(xs, h[2]) end
	table.sort(xs)
	for i = 1, #xs - 1 do
		local a, b = xs[i], xs[i + 1]
		if b - a > 0.01 then
			local cut = {}
			for _, h in holes or {} do if h[1] < b - 0.005 and h[2] > a + 0.005 then table.insert(cut, h) end end
			table.sort(cut, function(p, q) return p[3] < q[3] end)
			local y = 0
			for _, h in cut do
				if h[3] - y > 0.01 then kit:box(cf * CF((a + b) / 2, (y + h[3]) / 2, 0), V(b - a, h[3] - y, T), mat, col, o) end
				y = math.max(y, h[4])
			end
			if H - y > 0.01 then kit:box(cf * CF((a + b) / 2, (y + H) / 2, 0), V(b - a, H - y, T), mat, col, o) end
		end
	end
end
-- things code can switch. Every part keeps its visible values in ShowT / ShowC; hidden ones start invisible.
function S.toggle(kit, key, on, fn)
	local g = kit:group("Toggle_" .. key, fn)
	kit:tag("ShopToggle", g)
	kit:attr(g, "Key", key)
	kit:attr(g, "On", on)
	for _, d in g:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("ShowT", d.Transparency)
			d:SetAttribute("ShowC", d.CanCollide)
			if not on then d.Transparency = 1 d.CanCollide = false end
		elseif d:IsA("Light") then
			d:SetAttribute("ShowE", true)
			if not on then d.Enabled = false end
		end
	end
	return g
end
------------------------------------------------------------------ windows
S.WINS = { a = { 3.2, 4.6 }, b = { 5, 4 }, c = { 2.2, 3 }, d = { 3, 4.2 } }
function S.win(kit, cf, kind, o)
	o = o or {}
	local d = S.WINS[kind]
	local lit = o.lit
	if lit == nil then lit = kit.R() < 0.55 end
	local p = kit:box(cf * CF(0, 0, 0), V(d[1], d[2], 0.1), lit and "Neon" or "Glass", lit and kit.pick(S.GLOW) or "#26304a", { shadow = false, collide = false, refl = not lit and 0.12 or nil, name = "Pane" })
	kit:tag("LitWindow", p)
	kit:attr(p, "Lit", lit)
	kit:prop("shop_win_" .. kind, cf, { colors = { wood = o.wood } })
	if lit and o.curtain ~= false and kit.R() < 0.75 then
		local c = kit.pick({ "#6e2a2c", "#40553f", "#8a6a3a", "#4a4664" })
		for _, s in kit.R() < 0.3 and { 1 } or { -1, 1 } do
			kit:box(cf * CF(s * d[1] * 0.38, 0.1, -0.09), V(d[1] * 0.25, d[2] * 0.96, 0.05), "Fabric", c, NC)
		end
	end
	if o.box then kit:prop("flower_box", cf * CF(0, -d[2] / 2 - 0.75, -0.55), { colors = { bloom = kit.pick({ "#c4483f", "#c98a3a", "#8c5a9a", "#d9b0a0" }) } }, d[1] > 4 and 1.2 or 0.95) end
end
-- hero window from real parts (you can look through it). cf = bottom centre of the opening, W x H, n lights, transom height from the bottom
function S.leaded(kit, cf, W, H, n, o)
	kit.wins = kit.wins or {} table.insert(kit.wins, { cf = cf, w = W, h = H, group = kit.cur }) -- world/lib/shop_light lets the evening in here
	o = o or {}
	local f, dk = o.frame or C.walnut, o.lead or "#2b2725"
	kit:box(cf * CF(0, -0.14, -0.1), V(W + 0.9, 0.34, 1.7), "Wood", f)
	kit:box(cf * CF(0, H + 0.15, 0), V(W + 0.8, 0.5, 1.15), "Wood", f)
	for _, s in { -1, 1 } do kit:box(cf * CF(s * (W / 2 + 0.12), H / 2, 0), V(0.5, H + 0.2, 1.1), "Wood", f) end
	local cw, tr = W / n, H * (o.transom or 0.66)
	for i = 1, n - 1 do kit:box(cf * CF(-W / 2 + cw * i, H / 2, 0), V(0.3, H, 0.5), "Wood", f) end
	kit:box(cf * CF(0, tr, 0), V(W, 0.28, 0.46), "Wood", f)
	local step = o.step or 1.05
	for i = 0, n - 1 do
		local cx, w = -W / 2 + cw * (i + 0.5), cw / 2 - 0.12
		for k = -8, 12 do
			for _, s in { -1, 1 } do
				local a, b = -w, w
				local y0 = k * step
				local x1, x2 = (0 - y0) / (s * 1.25), (tr - 0.12 - y0) / (s * 1.25)
				a, b = math.max(a, math.min(x1, x2)), math.min(b, math.max(x1, x2))
				if b - a > 0.25 then S.beam(kit, (cf * CF(cx + a, y0 + s * 1.25 * a, s * 0.02)).Position, (cf * CF(cx + b, y0 + s * 1.25 * b, s * 0.02)).Position, 0.055, 0.055, "Metal", dk, NC) end
			end
		end
	end
	kit:box(cf * CF(0, H / 2, 0.08), V(W, H, 0.05), "Glass", o.glass or "#b9c8e8", { trans = 0.86, shadow = false, refl = 0.05, name = "Glass" })
end
------------------------------------------------------------------ roofs
local function course(kit, cf, w, d, cols, seg)
	local x = -w / 2
	for i = 1, seg do
		local len = i == seg and (w / 2 - x) or w / seg * kit.r(0.75, 1.2)
		kit:box(cf * CF(x + len / 2, kit.r(-0.05, 0.05), kit.r(-0.08, 0.08)) * A(0, 0, kit.r(-0.5, 0.5)), V(len, 0.34, d), "RoofShingles", kit.pick(cols), { vary = 0.08, collide = false })
		x += len
	end
end
-- ridge along X. F = bottom centre of the front edge of the walls; depth D
function S.roofSide(kit, F, W, D, pitch, cols, o)
	o = o or {}
	local e, p = o.eave or 1.5, math.rad(pitch)
	local run = D / 2 + e
	local L, Hh = run / math.cos(p), D / 2 * math.tan(p)
	kit:wedge(F * CF(0, Hh / 2, D / 4), V(W - 0.3, Hh, D / 2), "Plaster", o.plaster or C.plaster, { shadow = true })
	kit:wedge(F * CF(0, Hh / 2, D * 3 / 4) * A(0, 180, 0), V(W - 0.3, Hh, D / 2), "Plaster", o.plaster or C.plaster)
	local n = math.ceil(L / (o.row or 2))
	for k = 0, n - 1 do
		local s = (k + 0.5) * L / n
		course(kit, F * CF(0, -e * math.tan(p) + math.sin(p) * s + 0.2, -e + math.cos(p) * s) * A(-pitch + 5, 0, 0), W + 1.4 + kit.r(-0.2, 0.2), L / n * 1.28, cols, o.seg or 2)
	end
	kit:box(F * CF(0, -e * math.tan(p) + math.sin(p) * L / 2 + 0.1, D + e - math.cos(p) * L / 2) * A(pitch, 0, 0), V(W + 1.2, 0.34, L), "RoofShingles", cols[1])
	kit:box(F * CF(0, Hh + 0.35, D / 2) * A(0, 0, kit.r(-0.6, 0.6)), V(W + 1.7, 0.5, 0.8), "RoofShingles", cols[2])
	for _, s in { -1, 1 } do S.beam(kit, (F * CF(s * (W / 2 + 0.55), -e * math.tan(p) - 0.1, -e - 0.1)).Position, (F * CF(s * (W / 2 + 0.55), Hh + 0.1, D / 2)).Position, 0.3, 0.7, "Wood", o.timber or C.dark, { collide = false }) end
	kit:box(F * CF(0, -e * math.tan(p) - 0.12, -e + 0.05), V(W + 1.2, 0.35, 0.35), "Wood", o.timber or C.dark, { collide = false })
	return Hh
end
-- gable to the front (ridge along Z)
function S.roofGable(kit, F, W, D, pitch, cols, o)
	o = o or {}
	local e, fr, p = o.eave or 1.2, o.front or 1.5, math.rad(pitch)
	local Hh, L = W / 2 * math.tan(p), (W / 2 + e) / math.cos(p)
	local tm = o.timber or C.dark
	for _, s in { -1, 1 } do kit:wedge(F * CF(s * W / 4, Hh / 2, D / 2) * A(0, -90 * s, 0), V(D, Hh, W / 2), "Plaster", o.plaster or C.plaster) end
	local n = math.ceil(L / (o.row or 2))
	for _, s in { -1, 1 } do
		for k = 0, n - 1 do
			local t = (k + 0.5) * L / n
			course(kit, F * CF(s * (W / 2 + e - math.cos(p) * t), -e * math.tan(p) + math.sin(p) * t + 0.2, D / 2 - fr / 2) * A(0, 0, s * -(pitch - 5)) * A(0, 90, 0), D + fr + kit.r(-0.15, 0.15), L / n * 1.28, cols, o.seg or 1)
		end
		S.beam(kit, (F * CF(s * (W / 2 + e), -e * math.tan(p) - 0.15, -fr + 0.05)).Position, (F * CF(0, Hh + 0.15, -fr + 0.05)).Position, 0.35, 0.95, "Wood", tm, { collide = false })
	end
	kit:box(F * CF(0, Hh + 0.4, D / 2 - fr / 2) * A(kit.r(-0.8, 0.8), 0, 0), V(0.8, 0.5, D + fr + 0.4), "RoofShingles", cols[2])
	kit:post(F * CF(0, Hh + 0.6, -fr), 0.35, 2.4, "Wood", tm, { collide = false })
	kit:box(F * CF(0, 0.2, -0.15), V(W + 0.5, 0.8, 0.6), "Wood", tm)
	kit:box(F * CF(0, Hh / 2, -0.1), V(0.6, Hh, 0.4), "Wood", tm)
	local cy = Hh * 0.52
	kit:box(F * CF(0, cy, -0.12), V(W * 0.48, 0.55, 0.45), "Wood", tm)
	for _, s in { -1, 1 } do S.beam(kit, (F * CF(s * W * 0.33, 0.4, -0.08)).Position, (F * CF(s * W * 0.1, cy, -0.08)).Position, 0.36, 0.5, "Wood", tm, NC) end
	if Hh > 7 and o.win ~= false then S.win(kit, F * CF(0, Hh * 0.27, -0.42), "c", { lit = o.lit }) end
	return Hh
end
function S.chimney(kit, cf, h, o)
	o = o or {}
	local w = o.w or 2.6
	cf = cf * A(kit.r(-1.5, 1.5), kit.r(-3, 3), kit.r(-2.5, 2.5))
	kit:box(cf * CF(0, h / 2, 0), V(w, h, w * 0.85), "Brick", kit.pick({ "#8a5442", "#7a4a3c", "#93604a" }), { collide = false })
	kit:box(cf * CF(0, h - 1.2, 0), V(w + 0.35, 0.4, w * 0.85 + 0.35), "Brick", "#6e4436", NC)
	kit:box(cf * CF(0, h + 0.15, 0), V(w + 0.6, 0.45, w * 0.85 + 0.6), "Limestone", "#8f7f6c", NC)
	kit:prop("chimney_pot", cf * CF(0, h + 0.35, 0), nil, w / 2.3)
	if o.smoke then S.smoke(kit, cf * CF(-0.7, h + 2.8, 0)) end
end
function S.smoke(kit, cf, k)
	local rx = kit.rx
	local r = require("@lune/roblox")
	k = k or 1
	local p = kit:emitter(cf, {
		Rate = 2.5, Lifetime = r.NumberRange.new(5, 8), Speed = r.NumberRange.new(1.2 * k, 2 * k), SpreadAngle = r.Vector2.new(10, 10), Rotation = r.NumberRange.new(0, 360), RotSpeed = r.NumberRange.new(-12, 12),
		Color = r.ColorSequence.new(r.Color3.fromHex("#b9b2b4")), LightEmission = 0.1, LightInfluence = 0.8, Acceleration = V(0.5, 0.3, 0),
		Size = r.NumberSequence.new({ r.NumberSequenceKeypoint.new(0, 0.8 * k), r.NumberSequenceKeypoint.new(1, 4.5 * k) }),
		Transparency = r.NumberSequence.new({ r.NumberSequenceKeypoint.new(0, 1), r.NumberSequenceKeypoint.new(0.15, 0.72), r.NumberSequenceKeypoint.new(1, 1) }),
	})
	kit:tag("Smoke", p)
end
------------------------------------------------------------------ half-timbered storey: F = bottom centre of the front face
function S.storey(kit, F, W, H, D, tm, pl, o)
	kit:box(F * CF(0, H / 2, D / 2), V(W, H + 0.3, D), "Plaster", pl)
	kit:box(F * CF(0, 0.35, -0.12) * A(0, 0, kit.r(-0.3, 0.3)), V(W + 0.7, 0.95, 0.75), "Wood", tm)
	kit:box(F * CF(0, H - 0.25, -0.08), V(W + 0.4, 0.6, 0.55), "Wood", tm, { collide = false })
	for _, s in { -1, 1 } do kit:box(F * CF(s * (W / 2 - 0.25), H / 2, -0.06), V(0.85, H, 0.62), "Wood", tm, { tilt = 0.4 }) end
	local wins = o.wins or 2
	local kinds = o.kind or "a"
	local d = S.WINS[kinds]
	local wy = o.wy or math.max(d[2] / 2 + 1.7, H * 0.52)
	local cell = (W - 1.2) / wins
	local sill = wy - d[2] / 2 - 0.42
	kit:box(F * CF(0, sill, 0.02), V(W - 0.6, 0.42, 0.42), "Wood", tm, NC)
	for i = 1, wins do
		local x = -W / 2 + 0.6 + cell * (i - 0.5)
		S.win(kit, F * CF(x, wy, -0.05), kinds, { lit = o.lit, box = o.boxes and (o.boxes == true or kit.R() < o.boxes), wood = o.wood, curtain = o.curtain })
		for _, s in { -1, 1 } do kit:box(F * CF(x + s * (d[1] / 2 + 0.55), H / 2, 0.02), V(0.42, H, 0.4), "Wood", tm, NC) end
		-- under the sill: X, or slanted studs
		if sill > 1.5 then
			local st = o.style or "x"
			local hw = d[1] / 2 + 0.3
			if st == "x" then
				for _, s in { -1, 1 } do S.beam(kit, (F * CF(x - hw * s, 0.7, -0.02 + s * 0.02)).Position, (F * CF(x + hw * s, sill - 0.1, -0.02 + s * 0.02)).Position, 0.3, 0.38, "Wood", tm, NC) end
			else
				for q = -1, 1 do S.beam(kit, (F * CF(x + q * hw * 0.66 - 0.5, 0.7, 0)).Position, (F * CF(x + q * hw * 0.66 + 0.5, sill - 0.1, 0)).Position, 0.3, 0.38, "Wood", tm, NC) end
			end
		end
	end
	-- big braces in the gaps between window groups
	for i = 0, wins do
		local x0 = -W / 2 + 0.6 + cell * i
		local g = cell - d[1] - 1.1
		if g > 1.7 then
			local s = i == 0 and 1 or i == wins and -1 or (i % 2 == 0 and 1 or -1)
			local a, b = x0 + (i == 0 and 0.1 or i == wins and -g / 2 or -g / 2), x0 + (i == 0 and g / 2 or i == wins and -0.1 or g / 2)
			S.beam(kit, (F * CF(s > 0 and b or a, sill + 0.3, 0.01)).Position, (F * CF(s > 0 and a or b, H - 0.6, 0.01)).Position, 0.36, 0.45, "Wood", tm, NC)
		end
	end
	if o.side then -- exposed flank(s)
		for _, s in o.side do
			for i = 0, 2 do kit:box(F * CF(s * (W / 2 + 0.02), H / 2, D * (0.06 + i * 0.44)), V(0.5, H, 0.7), "Wood", tm, NC) end
			kit:box(F * CF(s * (W / 2 + 0.02), 0.35, D / 2), V(0.6, 0.8, D), "Wood", tm, NC)
			kit:box(F * CF(s * (W / 2 + 0.02), H * 0.55, D / 2), V(0.45, 0.45, D), "Wood", tm, NC)
			S.beam(kit, (F * CF(s * (W / 2 + 0.02), 0.5, D * 0.08)).Position, (F * CF(s * (W / 2 + 0.02), H * 0.55, D * 0.46)).Position, 0.34, 0.42, "Wood", tm, NC)
			if o.sidewin then S.win(kit, F * CF(s * (W / 2 + 0.08), wy, D * 0.7) * A(0, -90 * s, 0), "c", {}) end
		end
	end
end
------------------------------------------------------------------ ground-floor pieces. base = bottom centre of the front wall
function S.door(kit, cf, o) -- cf = bottom centre of the doorway
	o = o or {}
	local tm = o.timber or C.dark
	for _, s in { -1, 1 } do kit:box(cf * CF(s * 2.85, 4.4, -0.2), V(0.7, 8.8, 0.9), "Wood", tm) end
	kit:box(cf * CF(0, 8.95, -0.25), V(7, 0.8, 1.1), "Wood", tm)
	kit:box(cf * CF(0, 0.1, -0.9), V(6.4, 0.36, 1.9), "Limestone", "#8f8576")
	if o.hood then
		for _, s in { -1, 1 } do kit:box(cf * CF(s * 1.75, 10.6, -1.3) * A(0, 0, -s * 34), V(4.5, 0.32, 3), "RoofShingles", o.hood, { collide = false }) end
		for _, s in { -1, 1 } do kit:prop("corbel", cf * CF(s * 2.9, 9.9, -0.3), nil, 0.95) end
	end
	kit:box(cf * CF(0, 4.25, 0.12), V(5, 8.5, 0.2), "Wood", o.back or "#2e2019")
	if o.simple then
		local c = o.paint or C.green
		kit:box(cf * CF(0, 4.25, -0.1), V(4.9, 8.4, 0.3), "Wood", c)
		for _, q in { { -1.15, 2.4, 1.7, 3 }, { 1.15, 2.4, 1.7, 3 }, { 0, 6.2, 4, 3 } } do kit:box(cf * CF(q[1], q[2], -0.27), V(q[3], q[4], 0.12), "Wood", c, { vary = 0.2, collide = false, shadow = false }) end
		kit:ball(cf * CF(1.95, 4, -0.5), 0.4, "Metal", C.brass, NC)
	else
		kit:prop("door_shop", cf * CF(-2.5, 0, -0.2), { colors = { paint = o.paint } })
	end
	if o.no then kit:text(cf * CF(0, 7.9, -0.75), V(1, 0.7, 0.06), o.no, { back = C.brass, color = "#2a1a10", mat = "Metal" }) end
end
-- goods for bay windows: small coloured things standing on y=0 at cf, spread over width w
S.GOODS = {
	bottles = function(kit, cf, w) for i = 0, 6 do kit:prop(kit.pick({ "bottle_a", "bottle_b", "bottle_c", "jar_samples" }), cf * CF(-w / 2 + (i + 0.5) * w / 7, 0, kit.r(-0.3, 0.3)), { colors = { glass = kit.pick({ "#4f8a6a", "#7a4b2c", "#3f5f8a", "#a8842f", "#8a3a3a" }) } }, kit.r(1.1, 1.7)) end end,
	hats = function(kit, cf, w) for i = 0, 3 do local c = cf * CF(-w / 2 + (i + 0.5) * w / 4, 0, 0) kit:post(c * CF(0, 0.7, 0), 0.16, 1.4 + (i % 2) * 0.6, "Wood", C.oak, NC) local h = kit.pick({ "#2f3e56", "#4a2f3a", "#33463a", "#3b2f28" }) local t = 1.45 + (i % 2) * 0.3 kit:post(c * CF(0, t, 0), 1.5, 0.12, "Fabric", h, NC) kit:post(c * CF(0, t + 0.5, 0) * A(0, 0, 6), 0.85, 1, "Fabric", h, NC) end end,
	pies = function(kit, cf, w) for r = 0, 1 do for i = 0, 4 do local c = cf * CF(-w / 2 + (i + 0.5) * w / 5, r * 1.15, r * 0.5) kit:post(c * CF(0, 0.2, 0), 1.05, 0.4, "Sandstone", kit.pick({ "#c98d4a", "#b97a3c", "#d9a860" }), NC) kit:ball(c * CF(0, 0.42, 0), V(0.95, 0.4, 0.95), "Sandstone", "#d9a45c", NC) end end kit:box(cf * CF(0, 1.05, 0.5), V(w, 0.12, 1), "Wood", C.oak, NC) end,
	cloth = function(kit, cf, w) for i = 0, 5 do kit:cyl(cf * CF(-w / 2 + (i + 0.5) * w / 6, 1.2, kit.r(-0.2, 0.3)) * A(kit.r(-6, 6), 0, 90 + kit.r(-6, 6)), 0.75, kit.r(2, 2.8), "Fabric", kit.pick({ "#7c2b35", "#3a5a4c", "#3d4f78", "#b98f4a", "#6b4a6e", "#c9a98a" }), NC) end end,
	clocks = function(kit, cf, w) for i = 0, 3 do kit:prop(i % 2 == 0 and "clock_wall" or "hourglass", cf * CF(-w / 2 + (i + 0.5) * w / 4, i % 2 == 0 and 0.4 or 0, 0.4), nil, 1.3) end end,
	umbrellas = function(kit, cf, w) for i = 0, 3 do local c, col = cf * CF(-w / 2 + (i + 0.5) * w / 4, 0, 0), kit.pick({ "#7c2b35", "#34564a", "#33466e", "#a87f35" }) kit:post(c * CF(0, 1.5, 0) * A(0, 0, kit.r(-8, 8)), 0.55, 2.4, "Fabric", col, NC) kit:post(c * CF(0, 1.6, 0) * A(0, 0, kit.r(-8, 8)), 0.12, 3.4, "Wood", C.oak, NC) end end,
	books = function(kit, cf, w) for i = 0, 4 do kit:prop(i == 2 and "globe" or i == 4 and "book_open" or "book_stack", cf * CF(-w / 2 + (i + 0.5) * w / 5, 0, kit.r(-0.2, 0.2)), nil, 1.25) end end,
	meat = function(kit, cf, w) for i = 0, 4 do local c = cf * CF(-w / 2 + (i + 0.5) * w / 5, 0, 0) for k = 0, 2 do kit:ball(c * CF(kit.r(-0.1, 0.1), 3.1 - k * 0.55, 0) * A(0, 0, kit.r(-20, 20)), V(0.36, 0.62, 0.36), "SmoothPlastic", "#9c5240", NC) end end kit:ball(cf * CF(0, 0.55, 0), V(2, 1.1, 1.1), "SmoothPlastic", "#b9705a", NC) end,
	boots = function(kit, cf, w) for i = 0, 4 do local c, col = cf * CF(-w / 2 + (i + 0.5) * w / 5, 0, 0) * A(0, kit.r(60, 120), 0), kit.pick({ "#4a2f22", "#2f2622", "#6b3d28" }) kit:box(c * CF(0, 0.25, -0.2), V(0.5, 0.45, 1.2), "Leather", col, NC) kit:post(c * CF(0, 0.9, 0.2), 0.55, 1.2, "Leather", col, NC) end end,
	papers = function(kit, cf, w) for i = 0, 5 do kit:box(cf * CF(-w / 2 + (i + 0.5) * w / 6, 1.3, 0.3) * A(-12, 0, kit.r(-6, 6)), V(0.95, 1.3, 0.05), "SmoothPlastic", "#e6d6ae", NC) end kit:prop("quill_ink", cf * CF(-0.8, 0, -0.4), nil, 1.3) kit:prop("newspaper_stack", cf * CF(1.2, 0, -0.2)) end,
}
-- shop bay window sticking out of the wall. cf = bottom centre on the wall plane
function S.bay(kit, cf, W, H, o)
	o = o or {}
	local tm, dp = o.timber or C.dark, o.dp or 2.4
	H -= 0.5
	local rh = 2.7
	kit:box(cf * CF(0, rh / 2, -dp / 2), V(W, rh, dp), "Wood", tm)
	local n = math.max(2, math.floor(W / 3))
	for i = 1, n do kit:box(cf * CF(-W / 2 + (i - 0.5) * W / n, rh / 2 + 0.05, -dp - 0.05), V(W / n - 0.6, rh - 1, 0.16), "Wood", o.paint or C.green, { vary = 0.12, collide = false, shadow = false }) end
	kit:box(cf * CF(0, rh, -dp / 2 - 0.15), V(W + 0.6, 0.3, dp + 0.5), "Wood", o.paint or C.green)
	-- the room behind the glass: a lamp hangs high in it, so the wall is bright at the top and sinks into shade; a shelf, a door frame and a hanging cloth break it up. Never one flat card
	do
		local h = H - rh
		local x0 = (kit.R() - 0.5) * W * 0.4
		kit:box(cf * CF(0, rh + h / 2, -0.12), V(W - 0.3, h, 0.12), "Plaster", kit.pick({ "#a8906a", "#9c8763", "#b09a78" }), { shadow = false, collide = false, name = "Pane" })
		kit:light(cf * CF(x0, rh + h * 0.82, -1.15), { color = "#ffb96f", brightness = 2.6, range = 8.5, name = "ShopLight" }) -- the lamp in the window: it lights the wall, the goods and the pavement in front
		kit:ball(cf * CF(x0, rh + h * 0.84, -0.8), V(0.34, 0.42, 0.34), "Neon", "#c9a878", { shadow = false, collide = false })
		kit:post(cf * CF(x0, rh + h * 0.95, -0.8), 0.05, h * 0.12, "Metal", "#2a241e", NC)
		kit:box(cf * CF(0, rh + h * 0.62, -0.42), V(W - 0.6, 0.12, 0.5), "Wood", "#3a2a1c", NC)
		for i = 1, math.floor(W / 0.9) do
			local t = 0.35 + kit.R() * 0.75
			kit:box(cf * CF(-W / 2 + 0.5 + i * 0.86 + kit.r(-0.15, 0.15), rh + h * 0.62 + 0.06 + t / 2, -0.42), V(0.24 + kit.R() * 0.4, t, 0.3), "Wood", kit.pick({ "#2a2018", "#3b2f26", "#4a3a2a", "#2d2a2c", "#523a28" }), NC)
		end
	end
	for _, s in { -1, 1 } do kit:box(cf * CF(s * (W / 2 - 0.18), rh + (H - rh) / 2, -dp + 0.18), V(0.42, H - rh, 0.42), "Wood", o.paint or C.green) end
	for i = 1, n - 1 do kit:box(cf * CF(-W / 2 + i * W / n, rh + (H - rh) / 2, -dp + 0.14), V(0.2, H - rh, 0.24), "Wood", o.paint or C.green, NC) end
	kit:box(cf * CF(0, H - 1.5, -dp + 0.14), V(W, 0.2, 0.24), "Wood", o.paint or C.green, NC)
	kit:box(cf * CF(0, rh + (H - rh) / 2, -dp + 0.1), V(W - 0.5, H - rh, 0.06), "Glass", "#232a33", { trans = 0.86, shadow = false, refl = 0.14 })
	kit:box(cf * CF(0, H + 0.2, -dp / 2 - 0.1), V(W + 0.5, 0.55, dp + 0.5), "Wood", tm)
	if o.roof ~= false then
		kit:wedge(cf * CF(0, H + 0.8, -dp / 2 - 0.15), V(W + 0.8, 0.8, dp + 0.8), "RoofShingles", o.roof or "#5a4238", { collide = false })
	end
	if o.goods then S.GOODS[o.goods](kit, cf * CF(0, rh + 0.18, -dp / 2 - 0.1), W - 1.2) end
end
function S.fascia(kit, cf, W, text, o)
	o = o or {}
	kit:box(cf * CF(0, 0, -0.25), V(W + 0.5, 1.9, 0.5), "Wood", o.trim or C.dark, { collide = false })
	kit:text(cf * CF(0, 0, -0.56), V(W, 1.45, 0.14), text, { back = o.back or C.green, color = o.color or "#c2a669", font = o.font })
	kit:box(cf * CF(0, 1.05, -0.45), V(W + 1, 0.32, 1), "Wood", o.trim or C.dark, { collide = false })
end
function S.hang(kit, cf, text, o) -- hanging sign on a bracket, cf on the wall. readable from both ends of the street
	o = o or {}
	local L = o.len or 3.6
	kit:box(cf * CF(0, 0, -L / 2 - 0.4), V(0.16, 0.16, L + 0.8), "Metal", C.iron, NC)
	S.beam(kit, (cf * CF(0, -1.6, 0)).Position, (cf * CF(0, -0.05, -2)).Position, 0.12, 0.12, "Metal", C.iron, NC)
	kit:box(cf * CF(0, -1.65, -L / 2 - 0.8), V(0.22, 2.5, L), "Wood", C.dark, { collide = false, tilt = 1.5 })
	for _, s in { -1, 1 } do kit:text(cf * CF(s * 0.16, -1.65, -L / 2 - 0.8) * A(0, -90 * s, 0), V(L - 0.4, 2.1, 0.08), text, { back = o.back or "#e0c690", color = o.color or "#3a2418", font = o.font }) end
end
function S.wallLantern(kit, cf, o) -- iron arm with a lantern, cf on the wall
	o = o or {}
	kit:box(cf * CF(0, 0, -0.8), V(0.14, 0.14, 1.6), "Metal", C.iron, NC)
	kit:prop("lantern_hang", cf * CF(0, 0, -1.4), nil, o.scale or 0.85)
	kit:light(cf * CF(0, -2.4, -1.5), { brightness = o.b or 0.9, range = o.r or 16, shadow = o.shadow, name = "StreetLight" })
end
function S.lantern(kit, cf, o) -- ceiling lantern, cf = ceiling hook
	o = o or {}
	local s, drop = o.scale or 1, o.drop or 0
	if drop > 0 then kit:post(cf * CF(0, -drop / 2, 0), 0.08, drop, "Metal", C.iron, NC) end
	kit:prop("lantern_hang", cf * CF(0, -drop, 0), nil, s)
	kit:light(cf * CF(0, -drop - 2.3 * s, 0), { brightness = o.b or 1.2, range = o.r or 24, shadow = o.shadow, color = o.color })
end
------------------------------------------------------------------ a whole house. base = bottom centre of the front, -Z = street
function S.house(kit, base, o)
	local W, D, gh = o.w, o.d or 9, o.gh or 11
	local tm, pl, tiles = o.timber or kit.pick(S.TIMBER), o.plaster or kit.pick(S.PLASTER), S.TILES[o.tiles or math.floor(kit.R() * 4) + 1]
	local gm, gc = o.gmat or "Plaster", o.gcol or pl
	if not o.open then kit:box(base * CF(0, gh / 2, D / 2), V(W, gh, D), gm, gc) end
	if gm == "Plaster" and not o.open then
		for _, s in { -1, 1 } do kit:box(base * CF(s * (W / 2 - 0.4), gh / 2, -0.1), V(0.9, gh, 0.7), "Wood", tm) end
		kit:box(base * CF(0, 0.6, -0.05), V(W, 1.2, 0.5), "Limestone", "#857b6d")
	elseif not o.open then
		for i = 0, 5 do for _, s in { -1, 1 } do kit:box(base * CF(s * (W / 2 - (i % 2 == 0 and 0.7 or 0.45)), 0.9 + i * (gh - 1) / 6, -0.05), V(i % 2 == 0 and 1.6 or 1.1, gh / 6 - 0.15, 0.5), "Limestone", "#9a9080", { vary = 0.1, collide = false }) end end
	end
	if o.ground then o.ground(base, tm, pl) end
	local y, f = gh, 0
	for i, fl in o.floors do
		f += fl.out or 1.3
		local F = base * CF(kit.r(-0.2, 0.2), y, -f) * A(0, kit.r(-0.6, 0.6), kit.r(-1.2, 1.2) * (o.crook or 1))
		fl.side = fl.side or o.side
		S.storey(kit, F, W + (fl.wide or 0), fl.h or 8, D + f, tm, pl, fl)
		if (fl.out or 1.3) > 0.6 then
			local n = i == 1 and o.corb or (W > 16 and 4 or 3)
			for k = 0, n - 1 do kit:prop("corbel", F * CF(-W / 2 + 0.5 + k * (W - 1) / (n - 1), 0, (fl.out or 1.3)), nil, 0.8) end
			kit:box(F * CF(0, -0.12, (fl.out or 1.3) / 2), V(W, 0.24, fl.out or 1.3), "WoodPlanks", tm, { collide = false })
		end
		y += fl.h or 8
	end
	local F = base * CF(0, y, -f) * A(0, 0, kit.r(-1, 1))
	local Hh
	local ro = { timber = tm, plaster = pl, eave = o.eave, lit = o.atticLit }
	if o.roof == "gable" then Hh = S.roofGable(kit, F, W, D + f, o.pitch or 52, tiles, ro) else Hh = S.roofSide(kit, F, W, D + f, o.pitch or 50, tiles, ro) end
	for _, c in o.chimneys or {} do S.chimney(kit, F * CF(c[1], c[3] or Hh * 0.45, c[2]), c[4] or 8, { smoke = c[5] }) end
	for _, x in o.dormers or {} do S.dormer(kit, F * CF(x, 1.4, 1.2), tm, pl, tiles) end
	return y, f, F, Hh
end
function S.dormer(kit, F, tm, pl, tiles)
	kit:box(F * CF(0, 2, 2), V(4, 4, 4), "Plaster", pl, { collide = false })
	S.win(kit, F * CF(0, 2.1, -0.1), "c", {})
	for _, s in { -1, 1 } do
		kit:box(F * CF(s * 1.85, 2, -0.05), V(0.45, 4, 0.4), "Wood", tm, NC)
		kit:box(F * CF(s * 1.35, 4.9, 1.8) * A(0, 0, -s * 42), V(4, 0.35, 5.2), "RoofShingles", tiles[1], { collide = false })
	end
	kit:wedge(F * CF(-1, 4.9, 1.6) * A(0, 90, 0), V(3.4, 1.8, 2), "Plaster", pl, NC)
	kit:wedge(F * CF(1, 4.9, 1.6) * A(0, -90, 0), V(3.4, 1.8, 2), "Plaster", pl, NC)
end
------------------------------------------------------------------ interiors
function S.boards(kit, x0, x1, z0, z1, y, o) -- floor boards along X, over a slab
	o = o or {}
	local w = o.w or 2.3
	kit:box(CF((x0 + x1) / 2, y - 0.55, (z0 + z1) / 2), V(x1 - x0, 0.9, z1 - z0), "WoodPlanks", "#3d281b")
	local n = math.floor((z1 - z0) / w + 0.5)
	local d = (z1 - z0) / n
	for i = 0, n - 1 do
		local x = x0
		local k = 0
		while x < x1 - 0.1 do
			local len = math.min(x1 - x, kit.r(o.min or 7, o.max or 15) * (k == 0 and kit.r(0.4, 1) or 1))
			if x1 - x - len < 3 then len = x1 - x end
			kit:box(CF(x + len / 2, y - 0.1 - kit.R() * 0.035, z0 + (i + 0.5) * d), V(len - 0.05, 0.2, d - 0.06), "Wood", o.color or kit.pick({ "#7d5335", "#6f4a30", "#8a5e3d", "#75503a" }), { vary = 0.08, shadow = false })
			x += len
			k += 1
		end
	end
end
-- panelled wainscot along a wall: cf = bottom centre on the wall surface, -Z into the room
function S.wainscot(kit, cf, W, o)
	o = o or {}
	local h = o.h or 3.4
	local n = math.max(1, math.floor(W / 2.7 + 0.5))
	local p = W / n
	kit:box(cf * CF(0, h / 2, -0.06), V(W, h, 0.14), "Wood", C.dark, { collide = false })
	kit:box(cf * CF(0, 0.3, -0.18), V(W, 0.6, 0.3), "Wood", C.dark, NC)
	kit:box(cf * CF(0, h, -0.2), V(W, 0.26, 0.5), "Wood", C.walnut, NC)
	for i = 0, n - 1 do kit:box(cf * CF(-W / 2 + (i + 0.5) * p, h * 0.52, -0.16), V(p - 0.7, h - 1.35, 0.14), "Wood", "#93643f", { vary = 0.1, collide = false, shadow = false }) end
end
function S.beams(kit, x0, x1, z0, z1, y, n, o) -- ceiling joists along X + one main beam along Z
	o = o or {}
	for i = 0, n - 1 do kit:box(CF((x0 + x1) / 2, y - 0.45 + kit.r(-0.08, 0.08), z0 + (i + 0.5) * (z1 - z0) / n) * A(kit.r(-1, 1), kit.r(-0.8, 0.8), kit.r(-0.35, 0.35)), V(x1 - x0, 0.8, 0.8), "Wood", kit.pick({ "#5c4330", "#523a29", "#664a35" }), { collide = false }) end
	for _, x in o.main or { (x0 + x1) / 2 } do kit:box(CF(x, y - 1.05, (z0 + z1) / 2) * A(0, 0.4, 0), V(1.05, 1.1, z1 - z0), "Wood", "#4f3727", { collide = false }) end
end
-- a run of shelf bays along a wall: cf = bottom centre of the run on the wall, n bays
function S.bays(kit, cf, n, o)
	o = o or {}
	local kinds, sc = o.kinds or { "a", "b" }, o.scale or 1
	local w = 8 * sc
	for i = 0, n - 1 do
		local kd = kinds[i % #kinds + 1]
		kit:prop("shop_bay_" .. kd, cf * CF((i - (n - 1) / 2) * (w + 0.04), 0, 0) * A(0, 0, kit.r(-0.35, 0.35)), { colors = o.colors }, sc)
	end
	local d = (kinds[1] == "far" and 1.5 or 1.75) * sc
	local h = (kinds[1] == "far" and 12.5 or kinds[1] == "low" and 5.4 or 11) * sc
	if o.solid ~= false then kit:solid(cf * CF(0, h / 2, -d / 2), V(n * w, h, d)) end
end
function S.slim(kit, cf, sc)
	sc = sc or 1
	kit:prop("shop_bay_slim", cf, nil, sc)
	kit:solid(cf * CF(0, 5.5 * sc, -0.87 * sc), V(4 * sc, 11 * sc, 1.75 * sc))
end
-- ladder on a brass rail in front of a run of bays; the ladder is its own toggle-able group "Ladder<n>" so code can slide it along local X
function S.ladder(kit, cf, W, x, id, o)
	o = o or {}
	local y = o.y or 9.6
	kit:cyl(cf * CF(0, y, -2.15), 0.16, W, "Metal", C.brass, NC)
	for i = 0, math.floor(W / 4) do kit:box(cf * CF(-W / 2 + 0.3 + i * (W - 0.6) / math.floor(W / 4), y, -1.95), V(0.18, 0.3, 0.5), "Metal", "#a27a3a", NC) end
	local g = kit:group("Ladder" .. id, function() kit:prop("ladder_rail", cf * CF(x, 0, -2.2), nil, y / 11.05) end)
	kit:tag("ShopLadder", g)
	kit:attr(g, "Slide", W - 3)
end
function S.runs(kit, cf, W, D, col) kit:box(cf * CF(0, 0.05, 0), V(W, 0.06, D), "Fabric", col or C.velvet, NC) for _, s in { -1, 1 } do kit:box(cf * CF(s * (W / 2 - 0.35), 0.06, 0), V(0.22, 0.07, D - 0.3), "Fabric", "#c9a24a", NC) end end
function S.counterSolid(kit, cf, W, D) kit:solid(cf * CF(0, 1.7, 0), V(W, 3.4, D or 2.6)) end
-- a round wall sconce / candle with light
function S.sconce(kit, cf, o)
	o = o or {}
	kit:box(cf * CF(0, 0, -0.08), V(0.6, 1.1, 0.16), "Metal", "#a27a3a", NC)
	kit:box(cf * CF(0, -0.3, -0.5), V(0.14, 0.14, 0.9), "Metal", "#a27a3a", NC)
	kit:prop("candle", cf * CF(0, -0.25, -0.85), nil, 1.1)
	if o.light ~= false then kit:light(cf * CF(0, 0.9, -1.1), { brightness = o.b or 0.7, range = o.r or 13 }) end
end
function S.frame(kit, cf, text, w, h) -- framed notice
	kit:box(cf * CF(0, 0, -0.06), V(w + 0.35, h + 0.35, 0.12), "Wood", C.dark, NC)
	kit:text(cf * CF(0, 0, -0.15), V(w, h, 0.06), text, { back = "#ead9ae", color = "#3a2418", mat = "SmoothPlastic" })
end
------------------------------------------------------------------ the last pass over a room (third chat, talk/rooms.md): nothing is left as a bare Roblox shape in a bare Roblox material
-- round parts become the worn round meshes of art/models/shop_real.mjs, stretched to their size; every bare part of metal, cloth, leather, stone or wood is given a photographed sheet that suits its colour
local Color3 = require("@lune/roblox").Color3
local function sheetFor(p)
	local m, c = p.Material.Name, p.Color
	local mx, L = math.max(c.R, c.G, c.B, 0.01), c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	local function soft(lo, a) local k = math.min(1, lo + L * 1.25) return Color3.new((c.R / mx * a + 1 - a) * k, (c.G / mx * a + 1 - a) * k, (c.B / mx * a + 1 - a) * k) end
	local function up(k) return Color3.new(math.min(1, c.R * k + 0.03), math.min(1, c.G * k + 0.03), math.min(1, c.B * k + 0.03)) end
	if m == "Metal" or m == "Foil" or m == "CorrodedMetal" or m == "DiamondPlate" then if c.R - c.B > 0.24 then return "room_brass", Color3.new(1, 1, 1) end return "iron", soft(0.7, 0.3) end
	if m == "Fabric" then return "room_velvet", up(1.55) end
	if m == "Leather" then return "room_hide", up(1.5) end
	if m == "Wood" then return "room_oak", soft(0.6, 0.15) end
	if m == "Limestone" or m == "Slate" or m == "Marble" or m == "Cobblestone" then return "flagstone", soft(0.6, 0.35) end
	if m == "Plaster" then return "lime", soft(0.7, 0.4) end
	if m == "Brick" then return "brick", soft(0.8, 0.3) end
	return nil
end
-- a whole plastered wall as one mesh with its openings (art/models/shop_walls.mjs), and solids to stop you. Same arguments as S.wall. A wall the art has not made yet is written into art/scans/room_walls.json: build art, then the map again
local WALLS = "art/scans/room_walls.json"
function S.plaster(kit, cf, W, H, T, holes, col)
	local fs, serde = require("@lune/fs"), require("@lune/serde")
	local list = if fs.isFile(WALLS) then serde.decode("json", fs.readFile(WALLS)) else {}
	local function r2(x) return math.floor(x * 100 + 0.5) / 100 end
	local hs, key = {}, string.format("%.2f %.2f %.2f %.0f,%.0f", W, H, T, cf.Position.X, cf.Position.Z)
	for _, h in holes or {} do
		local a, b = math.max(-W / 2, math.min(h[1], h[2])), math.min(W / 2, math.max(h[1], h[2]))
		table.insert(hs, { r2(a), r2(b), r2(math.max(0, h[3])), r2(math.min(H, h[4])) })
		key ..= string.format(" %.2f:%.2f:%.2f:%.2f", a, b, h[3], h[4])
	end
	local id
	for _, w in list do if w.key == key then id = w.id end end
	if not id then
		id = #list + 1
		table.insert(list, { id = id, key = key, w = r2(W), h = r2(H), d = T, holes = hs })
		fs.writeFile(WALLS, serde.encode("json", list, true))
		print("room walls: a new one, build art/models/shop_walls.mjs and this map again")
	end
	S.wall({ box = function(_, c, size) return kit:solid(c, size) end }, cf, W, H, T, holes, "Plaster", col)
	local name = "room_wall_" .. id
	if require("../../src/shared/gen/Models")[name] then kit:prop(name, cf) else S.wall(kit, cf, W, H, T, holes, "Plaster", col, { name = "Unmade" }) end
end
-- a sign: photographed painted planks with the words painted on them, dull and a little uneven. Same arguments as kit:text; back = the paint
function S.sign(kit, cf, size, text, o)
	local R = require("@lune/roblox")
	for _, pc in require("../../src/shared/gen/Models").room_sign.pieces do
		local k = R.Vector3.new(size.X / 3, size.Y / 0.78, 1)
		local p = kit:box(cf * R.CFrame.new(pc.pos[1] * k.X, pc.pos[2] * k.Y - 0.39 * k.Y + 0.39 * k.Y, pc.pos[3]), R.Vector3.new(pc.size[1] * k.X, pc.size[2] * k.Y, pc.size[3]), pc.mat, if pc.id == "board" then o.back else pc.color, { collide = false, shadow = false, skin = pc.skin })
		p:SetAttribute("Mesh", "room_sign__" .. pc.id)
		p:AddTag("MeshSwap")
	end
	return kit:text(cf * R.CFrame.new(0, 0, -0.075), R.Vector3.new(size.X * 0.92, size.Y * 0.86, 0.02), text, { trans = 1, color = o.color, font = o.font, mat = "Wood", pps = o.pps })
end
function S.finish(kit, only) -- only = { Fabric = "jute" }: nothing but these materials, in this sheet (the forest road)
	local n = 0
	for _, p in kit.model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.5 and p:GetAttribute("Mesh") == nil and p.Parent ~= kit.markers then
			local round = p.ClassName == "Part" and p.Shape.Name == "Cylinder"
			local skin, tint = sheetFor(p)
			if only then skin = if skin then only[p.Material.Name] else nil end
			local own = p:GetAttribute("Skin")
			if own then skin, tint = if round then own else nil, p.Color end
			if skin then
				local s = p.Size
				if round then
					local d = math.max(s.Y, s.Z)
					local unit = if s.X < d * 0.35 then "disc" elseif s.X < d * 3.2 then "drum" elseif d < 0.3 or skin == "iron" then "bar" else "post"
					if p.CanCollide then local old = kit.cur kit.cur = p.Parent kit:solid(p.CFrame, s) kit.cur = old end
					p.CanCollide = false
					p:SetAttribute("Mesh", "room_" .. unit .. "__body")
					p:AddTag("MeshSwap")
				end
				if round or (p.ClassName ~= "MeshPart" and math.max(s.X, s.Y, s.Z) > 0.5) then
					p:SetAttribute("Skin", skin)
					p.Color = tint
					n += 1
				end
			end
		end
	end
	return n
end
return S
