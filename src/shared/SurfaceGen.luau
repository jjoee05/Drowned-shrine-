--!strict
--!native
--!optimize 2
-- Real surfaces made from maths: colour, normal and roughness maps for wood, brick, leather, brass and cast iron. Pure: no Roblox globals. Owner: look. Used by client/SurfaceMaps.luau.
-- SurfaceGen.make(kind, size, rest?) → { color, normal, rough = RGBA buffers of size x size, metal = 0..1 }     rest() is called every few rows so that a caller can yield
-- Every map tiles. Colour is a MULTIPLIER round white: the piece keeps its own colour (SurfaceAppearance.Color = part.Color). Normals are OpenGL style, green = up.
-- wood: the grain runs along U. brick: the face of ONE brick (joints are modelled, never painted). One tile covers SurfaceGen.tile[kind] life-size studs; art/lib/uv.mjs uses the same numbers.
local SurfaceGen = {}
SurfaceGen.tile = { wood = 1.6, brick = 1.1, leather = 1.1, brass = 1.5, iron = 1.8 } :: { [string]: number }
SurfaceGen.kinds = { "wood", "brick", "leather", "brass", "iron" }
export type Maps = { color: buffer, normal: buffer, rough: buffer, metal: number }
type Rest = () -> ()
local floor, clamp, sqrt, min, max = math.floor, math.clamp, math.sqrt, math.min, math.max
local rf, wf, wu = buffer.readf32, buffer.writef32, buffer.writeu32

local function ss(a: number, b: number, x: number): number
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
local function lerp(a: number, b: number, k: number): number return a + (b - a) * k end

-- smooth lattice noise with fx by fy cells to the tile, added on to `out` times amp. fx ~= fy stretches it
local function lattice(out: buffer, n: number, seed: number, fx: number, fy: number, amp: number, rest: Rest)
	fx, fy = clamp(floor(fx), 1, n), clamp(floor(fy), 1, n)
	local s = seed * 7919 + fx * 104729 + fy * 1299709
	for _ = 1, 8 do s = (s * 48271 + 11) % 2147483647 end -- neighbouring seeds start out alike
	local cell = table.create(fx * fy) :: { number }
	for i = 1, fx * fy do
		s = (s * 48271 + 11) % 2147483647
		cell[i] = s / 2147483647 - 0.5
	end
	local x0, x1, xk = table.create(n) :: { number }, table.create(n) :: { number }, table.create(n) :: { number }
	for x = 1, n do
		local p = (x - 1) / n * fx
		local i = floor(p)
		x0[x], x1[x] = i % fx + 1, (i + 1) % fx + 1
		p -= i
		xk[x] = p * p * (3 - 2 * p)
	end
	local at = 0
	for y = 0, n - 1 do
		local p = y / n * fy
		local j = floor(p)
		local a, b = (j % fy) * fx, ((j + 1) % fy) * fx
		p -= j
		local k = p * p * (3 - 2 * p)
		for x = 1, n do
			local i, i2, u = x0[x], x1[x], xk[x]
			local t = cell[a + i]
			local q = cell[b + i]
			t += (cell[a + i2] - t) * u
			q += (cell[b + i2] - q) * u
			wf(out, at, rf(out, at) + (t + (q - t) * k) * amp)
			at += 4
		end
		if y % 32 == 31 then rest() end
	end
end
-- octaves of it, 0..1, middle 0.5
local function noise(n: number, seed: number, fx: number, fy: number, octaves: number, fall: number, rest: Rest): buffer
	local b = buffer.create(n * n * 4)
	local amp, sum = 1, 0
	for o = 1, octaves do
		if o > 1 and fx > n / 2 and fy > n / 2 then break end -- finer than the image can show
		lattice(b, n, seed + o * 31, min(fx, n / 2), min(fy, n / 2), amp, rest)
		sum += amp * amp
		amp *= fall
		fx *= 2
		fy *= 2
	end
	local k = 1.25 / sqrt(sum)
	for i = 0, n * n * 4 - 4, 4 do wf(b, i, clamp(0.5 + rf(b, i) * k, 0, 1)) end
	return b
end
-- pebbles: how far (0..1) each spot is from the crease between two cells, and which cell it is in. c cells each way, pushed about by a warp
local function cells(n: number, seed: number, c: number, warp: buffer, amount: number, rest: Rest): (buffer, buffer)
	local s = seed * 15485863 + 7
	local px, py, id = {}, {}, {}
	local function roll(): number
		s = (s * 48271 + 11) % 2147483647
		return s / 2147483647
	end
	for i = 1, c * c do px[i], py[i], id[i] = roll(), roll(), roll() end
	local edge, which = buffer.create(n * n * 4), buffer.create(n * n * 4)
	local at = 0
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local w = (rf(warp, at) - 0.5) * amount
			local u, v = x / n * c + w, y / n * c - w
			local iu, iv = floor(u), floor(v)
			local d1, d2, who = 9, 9, 0
			for j = iv - 1, iv + 1 do
				local row = (j % c) * c
				for i = iu - 1, iu + 1 do
					local q = row + i % c + 1
					local dx, dy = i + px[q] - u, j + py[q] - v
					local d = dx * dx + dy * dy
					if d < d1 then d1, d2, who = d, d1, id[q] elseif d < d2 then d2 = d end
				end
			end
			wf(edge, at, min(sqrt(d2) - sqrt(d1), 1))
			wf(which, at, who)
			at += 4
		end
		if y % 8 == 7 then rest() end
	end
	return edge, which
end

type Paint = (i: number, x: number, y: number) -> (number, number, number, number, number) -- height, r, g, b, rough. All 0..1
-- recipes give a painter for one texel; bump = how steep the surface is (height in texels of a 512 map)
local recipes: { [string]: (n: number, rest: Rest) -> (Paint, number, number) } = {
	wood = function(n, rest)
		local wander = noise(n, 11, 1, 3, 4, 0.42, rest) -- how the rings drift along the board
		local fibre = noise(n, 12, 4, 100, 3, 0.8, rest)
		local pore = noise(n, 13, 30, 256, 1, 1, rest)
		local cloud = noise(n, 14, 3, 7, 4, 0.6, rest)
		local dent = noise(n, 15, 7, 9, 3, 0.6, rest)
		return function(i, _, y)
			local f, c, w = rf(fibre, i), rf(cloud, i), rf(wander, i) - 0.5
			local ring = (y / n * 13 + w * 5.5 + (f - 0.5) * 0.16) % 1
			local late = ss(0.1, 0.9, ring) ^ 2.2 * (1 - ss(0.93, 1, ring)) -- pale spring wood darkening to a hard autumn line, then a quick step back
			local hole = ss(0.68, 0.86, rf(pore, i)) * (1 - 0.7 * late)
			local worn = ss(0.6, 0.85, rf(dent, i))
			local k = 0.84 * (1 - 0.3 * late) * (0.8 + 0.4 * f) * (0.86 + 0.28 * c) * (1 - 0.34 * hole)
			local warm = late * 0.5 + (1 - c) * 0.5
			return 0.5 + 0.22 * (f - 0.5) + 0.08 * late - 0.34 * hole - 0.1 * worn, k, k * (1 - 0.1 * warm), k * (1 - 0.22 * warm), 0.6 - 0.12 * late + 0.3 * (f - 0.5) + 0.2 * hole - 0.14 * worn
		end, 0, 6
	end,
	brick = function(n, rest)
		local grit = noise(n, 21, 110, 110, 2, 0.8, rest)
		local lump = noise(n, 22, 5, 5, 6, 0.66, rest)
		local drag = noise(n, 23, 5, 60, 3, 0.7, rest) -- the wire that cut it
		local burn = noise(n, 24, 4, 4, 5, 0.6, rest)
		local lime = noise(n, 26, 6, 7, 5, 0.75, rest)
		local rag = noise(n, 27, 60, 60, 2, 0.7, rest)
		local edge, who = cells(n, 25, 30, rag, 0.9, rest)
		return function(i)
			local g, l, d, b, id = rf(grit, i), rf(lump, i), rf(drag, i), rf(burn, i), rf(who, i)
			local e = rf(edge, i)
			local pit = if id > 0.8 then ss(1.06 - id, 1.3 - id, e) else 0 -- blow holes, most of them small
			local grog = if id < 0.12 then ss(0.2, 0.5, e) else 0 -- crushed old brick in the clay
			local bloom = ss(0.62, 0.95, rf(lime, i)) -- white salts
			local k = 0.8 * (0.82 + 0.3 * b) * (0.86 + 0.28 * g) * (0.86 + 0.28 * l) * (1 - 0.34 * pit) * (1 + 0.2 * grog)
			local r, gg, bb = k, k * (0.84 + 0.2 * b), k * (0.78 + 0.24 * b)
			r, gg, bb = lerp(r, 0.92, bloom * 0.3), lerp(gg, 0.9, bloom * 0.34), lerp(bb, 0.86, bloom * 0.36)
			return 0.5 + 0.2 * (g - 0.5) + 0.34 * (l - 0.5) + 0.14 * (d - 0.5) - 0.26 * pit + 0.07 * grog, r, gg, bb, 0.9 + 0.14 * (g - 0.5) + 0.05 * bloom
		end, 0, 7
	end,
	leather = function(n, rest)
		local push = noise(n, 31, 40, 40, 2, 0.6, rest)
		local bend = noise(n, 36, 9, 9, 3, 0.6, rest)
		local hide = noise(n, 32, 5, 5, 5, 0.6, rest)
		local fine = noise(n, 33, 90, 90, 2, 0.7, rest)
		local edge, who = cells(n, 34, 48, push, 0.7, rest)
		local fold = cells(n, 35, 4, bend, 0.9, rest) -- the long creases where it bends
		return function(i)
			local e, h = rf(edge, i), rf(hide, i)
			local pebble = ss(0, 0.46, e)
			local crease = (1 - ss(0.01, 0.07, rf(fold, i))) * ss(0.4, 0.7, h)
			local polish = pebble * ss(0.35, 0.8, h) -- the high ground shines where hands go
			local k = 0.86 * (0.74 + 0.26 * pebble) * (0.8 + 0.36 * h) * (0.94 + 0.12 * rf(who, i)) * (1 - 0.4 * crease)
			return 0.4 + 0.26 * pebble + 0.12 * (rf(fine, i) - 0.5) + 0.2 * (h - 0.5) - 0.34 * crease, k, k * (0.88 + 0.12 * h), k * (0.8 + 0.18 * h), 0.72 - 0.34 * polish + 0.12 * crease
		end, 0, 5
	end,
	brass = function(n, rest)
		local push = noise(n, 41, 6, 6, 3, 0.5, rest)
		local edge, who = cells(n, 42, 11, push, 0.7, rest) -- hammer marks
		local s1 = noise(n, 43, 4, 200, 2, 0.8, rest)
		local s2 = noise(n, 44, 200, 5, 2, 0.8, rest)
		local bloom = noise(n, 45, 7, 7, 5, 0.74, rest)
		local spot = noise(n, 46, 40, 40, 3, 0.7, rest)
		return function(i)
			local dish = ss(0, 0.7, rf(edge, i))
			local brown = ss(0.2, 1.05, rf(bloom, i) + 0.3 * (1 - dish) - 0.06) -- tarnish starts in the low places
			local green = ss(0.74, 0.92, rf(spot, i)) * brown * (1 - dish * 0.6)
			local scratch = (rf(s1, i) - 0.5) + 0.7 * (rf(s2, i) - 0.5)
			local k = 0.9 * (1 - 0.36 * brown) * (0.93 + 0.12 * rf(who, i)) * (1 + 0.07 * scratch)
			local r, g, b = k, k * (1 - 0.14 * brown), k * (1 - 0.24 * brown)
			r, g, b = lerp(r, 0.34, green * 0.6), lerp(g, 0.52, green * 0.6), lerp(b, 0.5, green * 0.6)
			return 0.5 + 0.2 * dish + 0.05 * scratch - 0.06 * green, r, g, b, 0.2 + 0.32 * brown + 0.09 * scratch + 0.3 * green
		end, 1, 5
	end,
	iron = function(n, rest)
		local sand = noise(n, 51, 80, 80, 3, 0.8, rest) -- the skin of the sand it was cast in
		local swell = noise(n, 52, 5, 5, 4, 0.55, rest)
		local rust = noise(n, 53, 6, 6, 6, 0.76, rest)
		local hue = noise(n, 54, 20, 20, 4, 0.7, rest)
		local rag = noise(n, 55, 50, 50, 2, 0.7, rest)
		local edge, who = cells(n, 56, 24, rag, 0.8, rest)
		return function(i)
			local g, w, h = rf(sand, i), rf(swell, i), rf(hue, i)
			local id = rf(who, i)
			local pit = if id > 0.82 then ss(1.08 - id, 1.35 - id, rf(edge, i)) else 0
			local red = ss(0.6, 1, rf(rust, i) + 0.18 * pit)
			local flake = ss(0.8, 1, rf(rust, i))
			local k = 0.84 * (0.88 + 0.22 * g) * (0.86 + 0.28 * w) * (1 - 0.25 * pit)
			local o = 0.55 + 0.7 * h
			return 0.5 + 0.11 * (g - 0.5) + 0.3 * (w - 0.5) - 0.12 * pit + 0.08 * red * h, lerp(k, 1.0 * o, red * 0.5), lerp(k, 0.62 * o, red * 0.5), lerp(k * 1.02, 0.36 * o, red * 0.5), 0.4 + 0.24 * (g - 0.5) + 0.42 * red + 0.08 * flake
		end, 0.6, 3.5
	end,
}
local function byte(v: number): number return floor(clamp(v, 0, 1) * 255 + 0.5) end

function SurfaceGen.make(kind: string, n: number, rest: Rest?): Maps
	local recipe = assert(recipes[kind], "SurfaceGen: no surface called " .. tostring(kind))
	local nap: Rest = rest or function() end
	local paint, metal, bump = recipe(n, nap)
	local count = n * n * 4
	local color, normal, rough, height = buffer.create(count), buffer.create(count), buffer.create(count), buffer.create(count)
	local i = 0
	for y = 0, n - 1 do
		for x = 0, n - 1 do
			local h, r, g, b, ro = paint(i, x, y)
			wf(height, i, h)
			wu(color, i, byte(r) + byte(g) * 256 + byte(b) * 65536 + 4278190080)
			local v = byte(max(ro, 0.05))
			wu(rough, i, v * 65793 + 4278190080)
			i += 4
		end
		if y % 16 == 15 then nap() end
	end
	local steep = bump * n / 512
	i = 0
	for y = 0, n - 1 do
		local row, above, below = y * n, (y - 1) % n * n, (y + 1) % n * n
		for x = 0, n - 1 do
			local gx = (rf(height, (row + (x + 1) % n) * 4) - rf(height, (row + (x - 1) % n) * 4)) * steep
			local gy = (rf(height, (below + x) * 4) - rf(height, (above + x) * 4)) * steep
			local l = 0.5 / sqrt(gx * gx + gy * gy + 1)
			wu(normal, i, byte(0.5 - gx * l) + byte(0.5 + gy * l) * 256 + byte(0.5 + l) * 65536 + 4278190080)
			i += 4
		end
		if y % 32 == 31 then nap() end
	end
	return { color = color, normal = normal, rough = rough, metal = metal }
end
return SurfaceGen
