--!nonstrict
-- WHAT A TEST SHOWS. Owner: home lead. The candle, the lens and the bell in the player's hand act out the result; the notebook only writes down what was seen.
--   Readings.candle(parent, x, y, h) → r    x, y = the wick, h = height of an ordinary flame.  r.step(dt, now)  r.read(id, failed)
--   Readings.lens(parent, x, y, d) → r      inside the glass
--   Readings.bell(parent, bell, x, y) → r
-- id = Clues id or nil (nothing found), failed = a failed test (one is proof). A harmless result looks LIKE it at first and then comes right: that is the whole game, so keep the pairs close.
-- Customers stand left of the hand-held things: −x is towards them.
local Theme = require("./Theme")
local C, F, box, text, line, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex
local Readings = {}
local MID = { 0.5, 0.5 }
local sin, exp, clamp = math.sin, math.exp, math.clamp
local ORANGE, YELLOW, WHITE, BLUE, PALE = hex("#ff7d1f"), hex("#ffc65a"), hex("#fff6d8"), hex("#2f5cff"), hex("#9cc2ff")
-- ── the candle ──
-- what the flame does: h height, lean (in heights, − = towards them), flutter, blue 0..1. A function of the seconds since the test began.
local FLAME = {
	candle_blue = { function(t) return { h = 0.24, lean = 0.5, flutter = 0.15, blue = 1 } end, function(t) return if t < 0.8 then { h = 0.32, lean = 0.6, flutter = 2.4, blue = 0 } else nil end },
	candle_glass = { function(t) return { h = 1.06, lean = 0, flutter = 0, blue = 0 } end, function(t) return { h = 1.04, lean = 0, flutter = 0.3, blue = 0 } end },
	candle_behind = { function(t) return { h = 1.05, lean = -1.25, flutter = 0.25, blue = 0 } end, function(t) return if t < 1.3 then { h = 1, lean = -0.6, flutter = 0.6, blue = 0 } else nil end },
	candle_tall = { function(t) return { h = 2.05, lean = -0.55, flutter = 1.2, blue = 0 } end, function(t) return if t < 0.55 then { h = 1.9, lean = 0, flutter = 2.2, blue = 0 } else nil end },
	candle_flat = { function(t) return if t % 3.4 < 2.3 then { h = 0.9, lean = 2.3, flutter = 0.5, blue = 0.25 } else nil end, function(t) return if t < 1.4 then { h = 0.8 + 0.25 * sin(t * 9), lean = 0.1, flutter = 0.8, blue = 0 } else nil end },
}
function Readings.candle(parent, x, y, h)
	local N, W = 12, h * 0.3
	local glow = {}
	for i = 1, 16 do glow[i] = box(parent, x, y - h * 0.5, 10, 10, { color = C.lantern, trans = 0.978, corner = 0.5, anchor = MID, z = 1 }) end
	local layers = {}
	for k, q in { { 1, 0.42, ORANGE, BLUE, 5 }, { 0.68, 0.2, YELLOW, hex("#5d8dff"), 6 }, { 0.36, 0.05, WHITE, PALE, 7 } } do
		local l = { scale = q[1], warm = q[3], cold = q[4], parts = {} }
		for i = 1, N do l.parts[i] = box(parent, x, y, 4, 4, { color = q[3], trans = q[2], corner = 0.5, anchor = MID, z = q[5] }) end
		layers[k] = l
	end
	local wick = line(parent, x, y + h * 0.07, x + 2, y - h * 0.1, math.max(3, h * 0.035), hex("#2a1a10"), { round = true, z = 8 })
	local r, s = { wick = wick }, { h = 1, lean = 0, flutter = 0.7, blue = 0 }
	local mood, t0 = nil, 0
	function r.read(id, failed)
		local f = id and FLAME[id]
		mood, t0 = f and f[if failed then 1 else 2], -1
	end
	function r.step(dt, now)
		if t0 < 0 and mood then t0 = now end
		local want = mood and mood(now - t0) or { h = 1, lean = 0, flutter = 0.7, blue = 0 }
		local k = 1 - exp(-dt * 7)
		for n, v in want do s[n] += (v - s[n]) * k end
		local fl = s.flutter
		local breath = 1 + fl * (0.05 * sin(now * 11.3) + 0.04 * sin(now * 17.9 + 1))
		local hh = h * s.h * breath
		local sway = fl * (0.10 * sin(now * 5.1) + 0.07 * sin(now * 8.7 + 2))
		-- the flame bends along its length: the further from the wick, the further over; and a flame that lies down is no longer than it was
		local up = 1 / math.sqrt(1 + (s.lean * 0.55) ^ 2)
		for _, l in layers do
			local tall = hh * (0.35 + 0.65 * l.scale)
			local function at(u) return (s.lean * u ^ 1.5 * 0.9 * up + sway * u * u + fl * 0.03 * sin(now * 14 - u * 7) * u) * tall, -u * tall * up end
			for i, p in l.parts do
				local u = (i - 0.5) / N
				local wide = (1 - u) ^ 0.7 * (0.55 + 1.5 * u) * W * l.scale * (0.55 + 0.45 * math.min(1, s.h + 0.25))
				local ax, ay = at(math.max(0, u - 0.06))
				local bx, by = at(math.min(1, u + 0.06))
				local dx, dy = bx - ax, by - ay
				-- each slice lies along the flame, so that a flame lying down is still one flame
				p.Position = UDim2.fromOffset(x + (ax + bx) / 2, y + (ay + by) / 2)
				p.Rotation = math.deg(math.atan2(dx, -dy))
				p.Size = UDim2.fromOffset(wide, math.max(wide * 0.8, math.sqrt(dx * dx + dy * dy) * 1.9))
				p.BackgroundColor3 = l.warm:Lerp(l.cold, s.blue)
			end
		end
		local col = C.lantern:Lerp(hex("#4d78ff"), s.blue)
		for i, g in glow do
			local d = h * (0.5 + i * 0.27) * (0.55 + 0.45 * s.h) * (1 + 0.03 * fl * sin(now * 9 + i))
			g.Size = UDim2.fromOffset(d, d)
			g.Position = UDim2.fromOffset(x + s.lean * h * 0.2, y - hh * 0.5)
			g.BackgroundColor3 = col
		end
	end
	r.step(0, 0)
	return r
end
-- ── the lens ── everything stays inside the glass by itself: frames cannot be clipped to a circle
local function fern(g, x, y, a, len, th, depth, delay)
	local x2, y2 = x + math.cos(a) * len, y + math.sin(a) * len
	local l = line(g, x, y, x2, y2, th, C.white, { round = true, z = 6, trans = 1 })
	Theme.tween(l, 0.5, { BackgroundTransparency = 0.35 }, nil, nil, delay)
	if depth > 0 then
		for i = 1, 3 do
			local u = 0.3 + i * 0.2
			for _, side in { -1, 1 } do fern(g, x + (x2 - x) * u, y + (y2 - y) * u, a + side * 0.95, len * (0.42 - i * 0.07), th * 0.6, depth - 1, delay + 0.12 * i) end
		end
	end
end
function Readings.lens(parent, x, y, d)
	local g = box(parent, x, y, d, d, { anchor = MID, z = 5 })
	local R, m = d / 2, d / 2
	local r, moving = {}, {}
	local function mist(stay)
		for i = 1, 11 do
			local q = box(g, m, m, d * (1.0 - i * 0.055), d * (1.0 - i * 0.055), { color = C.white, trans = 1, corner = 0.5, anchor = MID, z = 5 })
			Theme.tween(q, 0.7, { BackgroundTransparency = 0.935 })
			if not stay then Theme.tween(q, 0.9, { BackgroundTransparency = 1 }, nil, nil, 1.5) end
		end
	end
	local acts = {
		lens_frost = { function()
			mist(true)
			for i = 1, 11 do
				local a = i / 11 * math.pi * 2 + 0.3 * sin(i * 5)
				fern(g, m + math.cos(a) * R * 0.95, m + math.sin(a) * R * 0.95, a + math.pi + 0.25 * sin(i * 3), R * (0.5 + 0.16 * sin(i * 7)), 5, 1, 0.8 + 0.07 * i)
			end
		end, function() mist(false) end },
		lens_shortwords = { function()
			for i, w in { "a", "wand", "if", "you", "would", "for", "my", "own", "use" } do
				local q = text(g, w, m, m, 120, 44, { font = F.hand, size = 34, color = C.white, align = "c", v = "m", z = 6, trans = 1 })
				table.insert(moving, { q = q, t = -0.35 * i, vx = -R * (0.85 + 0.2 * sin(i * 9)), drop = R * (0.9 + 0.2 * sin(i * 4)) })
			end
		end },
		lens_singed = { function(plain)
			for i = 1, 11 do
				local a, k = i * 2.4, R * (0.2 + 0.055 * i)
				local s = d * (0.035 + 0.02 * math.abs(sin(i * 3)))
				local q = box(g, m + math.cos(a) * k, m + math.sin(a) * k, s, s * (if plain then 1 else 0.7), { color = hex("#1a1210"), trans = 1, corner = 0.5, rot = i * 37, anchor = MID, z = 6 })
				Theme.tween(q, 0.4, { BackgroundTransparency = 0.12 }, nil, nil, i * 0.06)
				if not plain then
					local st = Theme.stroke(q, 5, hex("#ff7a2a"), 1)
					Theme.tween(st, 0.6, { Transparency = 0.1 }, nil, nil, 0.3 + i * 0.06)
					table.insert(moving, { ember = st, k = i })
				end
			end
		end },
		lens_hookmark = { function() -- the V with the long hooked tail, the same as on a forged paper
			local ink = { round = true, z = 6 }
			local bx, by, s = m - R * 0.26, m + R * 0.3, R * 0.3
			local pts = { { 0, 0 }, { 0.42, 0.9 }, { 0.95, -0.25 }, { 1.35, -0.5 }, { 1.7, -0.3 }, { 1.72, 0.05 }, { 1.5, 0.2 } }
			for i = 1, #pts - 1 do
				local l = line(g, bx + pts[i][1] * s, by + pts[i][2] * s, bx + pts[i + 1][1] * s, by + pts[i + 1][2] * s, if i < 3 then 12 else 7, hex("#0c1024"), ink)
				l.BackgroundTransparency = 1
				Theme.tween(l, 0.25, { BackgroundTransparency = 0.05 }, nil, nil, 0.3 + i * 0.13)
			end
		end, function()
			local q = box(g, m, m + R * 0.42, R * 0.8, R * 0.3, { color = hex("#f1ead8"), corner = 4, rot = -4, anchor = MID, z = 6 })
			text(q, "Mrs Pym\nNo. 14", 0, 0, R * 0.8, R * 0.3, { font = F.hand, size = 30, color = hex("#a3202c"), align = "c", v = "m", z = 7 })
		end },
	}
	function r.read(id, failed)
		local a = id and acts[id]
		if not a then return end
		if failed then a[1]() elseif a[2] then a[2]() elseif id == "lens_singed" then a[1](true) end
	end
	function r.step(dt, now)
		for _, q in moving do
			if q.ember then q.ember.Color = hex("#ff7a2a"):Lerp(hex("#7d2408"), 0.5 + 0.5 * sin(now * 3 + q.k * 1.7))
			else -- words that leave the mouth and fall out of the air
				q.t += dt
				local t = q.t % 3.4
				if q.t > 0 and t < 1.8 then
					q.q.Position = UDim2.fromOffset(m - 60 + q.vx * t * exp(-t * 0.9), m - 22 + q.drop * t * t * 0.34)
					q.q.TextTransparency = clamp(1 - t * 5, 0, 1) + clamp((t - 1.2) * 1.8, 0, 1)
					q.q.Rotation = -t * 26
				else q.q.TextTransparency = 1 end
			end
		end
	end
	return r
end
-- ── the bell ── rings are what you hear, drawn: for everybody, and for whoever plays with the sound off
local RINGS = { -- { delay, size, thickness, colour, wobble }
	clean = { { 0, 1, 5, C.white }, { 0.2, 1, 5, C.white }, { 0.4, 1, 5, C.white } },
	bell_ice = { { { 1.0, 0.75, 2, "#a9d4ff" }, { 1.35, 0.6, 1.5, "#a9d4ff" } }, { { 0, 0.95, 5, C.white }, { 0.24, 0.9, 5, C.white }, { 0.48, 0.85, 4, C.white } } },
	bell_dumb = { {}, { { 0, 0.22, 4, C.white } } },
	bell_twice = { { { 0, 1, 5, C.white }, { 0.2, 1, 5, C.white }, { 1.05, 0.8, 2.5, "#c3b5e8", true }, { 1.25, 0.8, 2.5, "#c3b5e8", true } }, { { 0, 1, 5, C.white }, { 0.2, 1, 5, C.white }, { 0.55, 1, 5, C.white }, { 0.75, 1, 5, C.white } } },
	bell_warm = { { { 0, 1, 5, C.white }, { 0.2, 1, 5, "#ffb46a" }, { 0.4, 1, 5, "#ff7a3a" } }, { { 0, 1, 5, C.white }, { 0.2, 1, 5, C.white }, { 0.4, 1, 5, C.white } } },
	bell_sour = { { { 0, 0.9, 7, "#b9c24a", nil, true }, { 0.16, 0.8, 7, "#b9c24a", nil, true }, { 0.3, 0.7, 7, "#b9c24a", nil, true } }, { { 0, 1, 5, C.white }, { 0.2, 1, 5, C.white }, { 0.9, 0.5, 5, "#b9c24a", nil, true } } },
}
function Readings.bell(parent, bell, x, y)
	local r = {}
	function r.read(id, failed)
		local set = if id and RINGS[id] then RINGS[id][if failed then 1 else 2] else RINGS.clean
		for _, q in set do
			local col = if type(q[4]) == "string" then hex(q[4]) else q[4]
			local cx = if q[5] then x - 640 else x -- the second note comes from somewhere behind them
			local o = box(parent, cx, y, 120, if q[6] then 90 else 120, { corner = 0.5, anchor = MID, z = 2, rot = if q[6] then 20 else 0 })
			local s = Theme.stroke(o, q[3], col, 1)
			Theme.tween(s, 0.01, { Transparency = 0.3 }, nil, nil, q[1])
			Theme.tween(o, 1.4, { Size = UDim2.fromOffset(900 * q[2], (if q[6] then 520 else 900) * q[2]) }, Enum.EasingStyle.Quad, nil, q[1])
			task.delay(q[1] + 0.1, function() if o.Parent then Theme.tween(s, 1.25, { Transparency = 1 }) end end)
			task.delay(q[1] + 1.6, function() o:Destroy() end)
		end
		if id == "bell_warm" and failed then -- the handle takes heat
			for i = 1, 4 do
				local h = box(bell, bell.Size.X.Offset * 0.5, bell.Size.Y.Offset * 0.17, 40 + i * 26, 90 + i * 30, { color = hex("#ff5a1c"), trans = 1, corner = 0.5, anchor = MID, z = 6 })
				Theme.tween(h, 2.6, { BackgroundTransparency = 0.8 }, nil, nil, 0.4)
			end
		end
	end
	function r.step() end
	return r
end
return Readings
