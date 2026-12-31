--!nonstrict
-- Ink doodles for the notebook, as pen strokes in a square 0..1 (y down). A stroke = { {x,y}, .. }. Owner: furnace chat.   Doodles.draw(parent, id, x, y, size, color)
local Draw = require("./Draw")
local Theme = require("./Theme")
local Faces = require("./JournalFaces")
local function ring(cx, cy, rx, ry, a, b, n) -- part of an oval, in turns
	local r = {}
	for i = 0, n or 14 do local t = (a or 0) + ((b or 1) - (a or 0)) * i / (n or 14) table.insert(r, { cx + math.cos(t * math.pi * 2) * rx, cy + math.sin(t * math.pi * 2) * (ry or rx) }) end
	return r
end
local function hat(w, h, lean) return { { { 0.5 - w, 0.42 }, { 0.5 + w, 0.42 } }, { { 0.5 - w * 0.55, 0.42 }, { 0.5 - w * 0.5 + lean, 0.42 - h }, { 0.5 + w * 0.5 + lean, 0.42 - h }, { 0.5 + w * 0.55, 0.42 } } } end
local face, body = ring(0.5, 0.54, 0.13, 0.15), { { 0.16, 0.96 }, { 0.24, 0.78 }, { 0.42, 0.7 }, { 0.58, 0.7 }, { 0.76, 0.78 }, { 0.84, 0.96 } }
local function person(...) local r = { face, body } for _, s in { ... } do for _, q in s do table.insert(r, q) end end return r end
local L = {
	cold = { ring(0.3, 0.5, 0.17, 0.22, 0.1, 0.9), { { 0.5, 0.42 }, { 0.6, 0.38 }, { 0.68, 0.44 }, { 0.78, 0.38 } }, { { 0.52, 0.54 }, { 0.64, 0.5 }, { 0.74, 0.57 }, { 0.9, 0.5 } }, { { 0.5, 0.66 }, { 0.6, 0.63 }, { 0.7, 0.7 } }, { { 0.24, 0.44 }, { 0.3, 0.44 } }, { { 0.8, 0.12 }, { 0.8, 0.28 } }, { { 0.73, 0.16 }, { 0.87, 0.24 } }, { { 0.87, 0.16 }, { 0.73, 0.24 } } },
	quiet = { { { 0.2, 0.3 }, { 0.22, 0.62 }, { 0.12, 0.74 }, { 0.14, 0.82 }, { 0.42, 0.82 }, { 0.42, 0.64 }, { 0.38, 0.3 }, { 0.2, 0.3 } }, { { 0.6, 0.18 }, { 0.62, 0.5 }, { 0.52, 0.62 }, { 0.54, 0.7 }, { 0.82, 0.7 }, { 0.82, 0.52 }, { 0.78, 0.18 }, { 0.6, 0.18 } }, { { 0.08, 0.92 }, { 0.92, 0.92 } }, { { 0.56, 0.78 }, { 0.8, 0.78 } } },
	absent = { ring(0.4, 0.22, 0.09), { { 0.4, 0.31 }, { 0.4, 0.6 } }, { { 0.26, 0.42 }, { 0.54, 0.42 } }, { { 0.4, 0.6 }, { 0.3, 0.84 } }, { { 0.4, 0.6 }, { 0.5, 0.84 } }, { { 0.12, 0.86 }, { 0.24, 0.86 } }, { { 0.56, 0.86 }, { 0.64, 0.86 } }, { { 0.72, 0.86 }, { 0.78, 0.86 } }, { { 0.84, 0.86 }, { 0.87, 0.86 } }, ring(0.78, 0.2, 0.08) },
	ash = { { { 0.5, 0.9 }, { 0.34, 0.74 }, { 0.38, 0.54 }, { 0.5, 0.62 }, { 0.48, 0.36 }, { 0.62, 0.52 }, { 0.68, 0.72 }, { 0.5, 0.9 } }, { { 0.5, 0.28 }, { 0.44, 0.2 }, { 0.54, 0.12 }, { 0.48, 0.04 } }, { { 0.66, 0.36 }, { 0.72, 0.26 }, { 0.64, 0.18 } }, { { 0.2, 0.9 }, { 0.8, 0.9 } } },
	["false"] = { { { 0.2, 0.14 }, { 0.72, 0.14 }, { 0.8, 0.24 }, { 0.8, 0.88 }, { 0.2, 0.88 }, { 0.2, 0.14 } }, { { 0.3, 0.32 }, { 0.68, 0.32 } }, { { 0.3, 0.44 }, { 0.7, 0.44 } }, { { 0.3, 0.56 }, { 0.6, 0.56 } }, { { 0.32, 0.7 }, { 0.42, 0.8 }, { 0.62, 0.66 }, { 0.66, 0.78 }, { 0.58, 0.8 } } },
	look = { { { 0.08, 0.5 }, { 0.28, 0.32 }, { 0.5, 0.26 }, { 0.72, 0.32 }, { 0.92, 0.5 }, { 0.72, 0.68 }, { 0.5, 0.74 }, { 0.28, 0.68 }, { 0.08, 0.5 } }, ring(0.5, 0.5, 0.16), ring(0.5, 0.5, 0.05, 0.05, 0, 1, 8), { { 0.24, 0.24 }, { 0.18, 0.14 } }, { { 0.5, 0.18 }, { 0.5, 0.07 } }, { { 0.76, 0.24 }, { 0.82, 0.14 } } },
	talk = { { { 0.14, 0.16 }, { 0.86, 0.16 }, { 0.86, 0.6 }, { 0.46, 0.6 }, { 0.28, 0.8 }, { 0.3, 0.6 }, { 0.14, 0.6 }, { 0.14, 0.16 } }, { { 0.4, 0.3 }, { 0.5, 0.24 }, { 0.6, 0.3 }, { 0.58, 0.38 }, { 0.5, 0.42 }, { 0.5, 0.46 } }, { { 0.5, 0.52 }, { 0.505, 0.525 } } },
	test = { { { 0.14, 0.84 }, { 0.6, 0.4 } }, { { 0.18, 0.88 }, { 0.62, 0.42 } }, { { 0.7, 0.32 }, { 0.8, 0.22 } }, { { 0.66, 0.26 }, { 0.66, 0.12 } }, { { 0.76, 0.36 }, { 0.9, 0.36 } }, { { 0.24, 0.68 }, { 0.34, 0.78 } }, { { 0.28, 0.64 }, { 0.38, 0.74 } } },
	papers = { { { 0.22, 0.1 }, { 0.78, 0.1 }, { 0.78, 0.9 }, { 0.22, 0.9 }, { 0.22, 0.1 } }, { { 0.32, 0.26 }, { 0.68, 0.26 } }, { { 0.32, 0.38 }, { 0.68, 0.38 } }, { { 0.32, 0.5 }, { 0.56, 0.5 } }, ring(0.62, 0.72, 0.1), ring(0.62, 0.72, 0.05, 0.05, 0, 1, 8) },
	lens = { ring(0.42, 0.4, 0.27), ring(0.42, 0.4, 0.21), { { 0.61, 0.6 }, { 0.86, 0.88 } }, { { 0.65, 0.56 }, { 0.9, 0.84 } }, { { 0.3, 0.32 }, { 0.38, 0.25 } } },
	candle = { { { 0.4, 0.42 }, { 0.4, 0.84 }, { 0.6, 0.84 }, { 0.6, 0.42 }, { 0.4, 0.42 } }, { { 0.24, 0.84 }, { 0.76, 0.84 }, { 0.68, 0.92 }, { 0.32, 0.92 }, { 0.24, 0.84 } }, { { 0.5, 0.42 }, { 0.5, 0.34 } }, { { 0.5, 0.34 }, { 0.42, 0.24 }, { 0.62, 0.06 }, { 0.6, 0.26 }, { 0.5, 0.34 } }, { { 0.44, 0.5 }, { 0.44, 0.62 } } },
	records = { { { 0.5, 0.24 }, { 0.3, 0.16 }, { 0.08, 0.2 }, { 0.08, 0.8 }, { 0.3, 0.76 }, { 0.5, 0.84 }, { 0.7, 0.76 }, { 0.84, 0.78 }, { 0.9, 0.7 }, { 0.92, 0.2 }, { 0.7, 0.16 }, { 0.5, 0.24 } }, { { 0.5, 0.24 }, { 0.5, 0.84 } }, { { 0.18, 0.36 }, { 0.4, 0.38 } }, { { 0.18, 0.48 }, { 0.4, 0.5 } }, { { 0.6, 0.38 }, { 0.82, 0.36 } }, { { 0.6, 0.5 }, { 0.8, 0.48 } } },
	bell = { { { 0.24, 0.72 }, { 0.32, 0.6 }, { 0.34, 0.34 }, { 0.5, 0.2 }, { 0.66, 0.34 }, { 0.68, 0.6 }, { 0.76, 0.72 }, { 0.24, 0.72 } }, { { 0.5, 0.2 }, { 0.5, 0.1 } }, ring(0.5, 0.79, 0.05, 0.05, 0, 1, 8), { { 0.1, 0.4 }, { 0.16, 0.5 }, { 0.1, 0.6 } }, { { 0.9, 0.4 }, { 0.84, 0.5 }, { 0.9, 0.6 } } },
	p_ambrose = person(hat(0.42, 0.32, 0.06), { { { 0.4, 0.62 }, { 0.44, 0.76 }, { 0.5, 0.84 }, { 0.56, 0.76 }, { 0.6, 0.62 } } }),
	p_crake = person({ { { 0.14, 0.4 }, { 0.86, 0.4 } }, { { 0.32, 0.4 }, { 0.36, 0.18 }, { 0.64, 0.18 }, { 0.68, 0.4 } }, { { 0.44, 0.66 }, { 0.5, 0.78 }, { 0.56, 0.66 } } }),
	p_hollow = person(hat(0.2, 0.3, 0), { { { 0.38, 0.52 }, { 0.46, 0.52 } }, { { 0.54, 0.52 }, { 0.62, 0.52 } }, { { 0.34, 0.76 }, { 0.5, 0.92 }, { 0.66, 0.76 } } }),
	p_pip = person({ { { 0.34, 0.44 }, { 0.36, 0.34 }, { 0.5, 0.29 }, { 0.64, 0.34 }, { 0.66, 0.44 } }, { { 0.64, 0.42 }, { 0.8, 0.44 } }, { { 0.24, 0.84 }, { 0.7, 0.74 }, { 0.74, 0.86 }, { 0.28, 0.96 } } }),
	p_tansy = person({ ring(0.5, 0.33, 0.09), { { 0.36, 0.5 }, { 0.36, 0.4 }, { 0.5, 0.36 }, { 0.64, 0.4 }, { 0.64, 0.5 } }, { { 0.72, 0.62 }, { 0.72, 0.8 }, { 0.88, 0.8 }, { 0.88, 0.62 }, { 0.72, 0.62 } } }),
	p_brack = person({ { { 0.3, 0.42 }, { 0.34, 0.24 }, { 0.5, 0.16 }, { 0.66, 0.24 }, { 0.7, 0.42 }, { 0.3, 0.42 } }, { { 0.5, 0.24 }, { 0.5, 0.36 } }, { { 0.44, 0.3 }, { 0.56, 0.3 } } }),
	p_grumbold = { { { 0.06, 0.4 }, { 0.3, 0.2 }, { 0.7, 0.2 }, { 0.94, 0.4 } }, { { 0.06, 0.52 }, { 0.24, 0.52 }, { 0.3, 0.42 }, { 0.7, 0.42 }, { 0.76, 0.52 }, { 0.94, 0.52 } }, ring(0.42, 0.56, 0.04, 0.04, 0, 1, 8), ring(0.58, 0.56, 0.04, 0.04, 0, 1, 8), { { 0.48, 0.6 }, { 0.44, 0.7 }, { 0.56, 0.7 } }, { { 0.34, 0.8 }, { 0.5, 0.84 }, { 0.66, 0.8 } }, { { 0.4, 0.81 }, { 0.41, 0.74 } } },
	Crookwick = { { { 0.04, 0.5 }, { 0.96, 0.88 } }, { { 0.14, 0.54 }, { 0.12, 0.3 }, { 0.24, 0.18 }, { 0.34, 0.32 }, { 0.36, 0.62 } }, { { 0.46, 0.66 }, { 0.46, 0.4 }, { 0.56, 0.28 }, { 0.68, 0.42 }, { 0.68, 0.76 } }, { { 0.84, 0.82 }, { 0.84, 0.5 } }, ring(0.84, 0.45, 0.05, 0.05, 0, 1, 8) },
	Saltmarrow = { { { 0.06, 0.74 }, { 0.18, 0.68 }, { 0.3, 0.74 }, { 0.42, 0.68 }, { 0.54, 0.74 }, { 0.66, 0.68 }, { 0.78, 0.74 }, { 0.94, 0.68 } }, { { 0.3, 0.62 }, { 0.7, 0.62 }, { 0.62, 0.72 } }, { { 0.5, 0.62 }, { 0.5, 0.2 }, { 0.72, 0.54 }, { 0.5, 0.54 } }, { { 0.12, 0.26 }, { 0.18, 0.2 }, { 0.24, 0.26 }, { 0.3, 0.2 }, { 0.36, 0.26 } } },
	Oakhanger = { ring(0.34, 0.34, 0.2, 0.2, 0.3, 1.2), { { 0.34, 0.52 }, { 0.34, 0.86 } }, { { 0.34, 0.62 }, { 0.44, 0.52 } }, ring(0.7, 0.46, 0.15, 0.15, 0.3, 1.2), { { 0.7, 0.6 }, { 0.7, 0.86 } }, { { 0.08, 0.86 }, { 0.92, 0.86 } } },
	["High Tarn"] = { { { 0.04, 0.84 }, { 0.34, 0.2 }, { 0.5, 0.52 }, { 0.64, 0.32 }, { 0.96, 0.84 } }, { { 0.25, 0.4 }, { 0.32, 0.36 }, { 0.36, 0.42 }, { 0.44, 0.38 } }, ring(0.5, 0.78, 0.08, 0.05), { { 0.46, 0.83 }, { 0.46, 0.9 } }, { { 0.54, 0.83 }, { 0.54, 0.9 } } },
	almanac = { ring(0.34, 0.36, 0.14), { { 0.34, 0.14 }, { 0.34, 0.06 } }, { { 0.12, 0.36 }, { 0.04, 0.36 } }, { { 0.18, 0.2 }, { 0.12, 0.14 } }, { { 0.5, 0.2 }, { 0.56, 0.14 } }, ring(0.7, 0.68, 0.17, 0.17, 0.12, 0.88), ring(0.78, 0.68, 0.13, 0.15, 0.2, 0.8), { { 0.1, 0.9 }, { 0.5, 0.9 } } },
	story = { { { 0.2, 0.86 }, { 0.5, 0.56 }, { 0.84, 0.1 }, { 0.62, 0.3 }, { 0.46, 0.5 } }, { { 0.84, 0.1 }, { 0.78, 0.36 }, { 0.54, 0.58 } }, { { 0.12, 0.92 }, { 0.26, 0.88 }, { 0.4, 0.94 }, { 0.56, 0.88 }, { 0.72, 0.92 } } },
}
L.note, L.sound = L.look, L.bell
local Doodles = { list = L }
-- a portrait as an engraver cuts it (tools/engrave.py): slanting lines that swell in the shadow. Same angles as there
local ANG, R = math.rad(-24), 0.72
local PEN, busy = 60, 0 -- strokes in one frame, shared by every drawing on the page that is not finished
function Doodles.engrave(parent, face, x, y, size, color, plain, least) -- least: leave out lines thinner than this (1..4), for a small screen. plain: square ends, half the instances, for small ones
	local f = Theme.box(parent, x, y, size, size, { z = 3, name = "Portrait" })
	local dx, dy = math.cos(ANG), math.sin(ANG)
	local n, l, w = face.n, face.l, face.w or 2
	local pitch = size * 2 * R / l
	local at, runs = 1, face.rows
	-- the pen is quick, not instant: a face is hundreds of strokes, and all of them in one picture was a stumble every time the book opened
	local made = 0
	local function stroke(...)
		made += 1
		if made % math.max(6, PEN // busy) == 0 then
			task.wait()
			if not f.Parent then return false end -- the page was turned
		end
		Theme.line(f, ...)
		return true
	end
	local function cut()
		for k = 0, l - 1 do
			local c = ((k + 0.5) / l - 0.5) * 2 * R
			local ox, oy = 0.5 - dy * c, 0.5 + dx * c
			local i, from, was = 0, 0, 0
			while i <= n do -- runs are joined where a long one had to be cut in two
				local broad = if i < n then string.byte(runs, at) - 48 else 0
				if broad ~= was then
					if was >= (least or 1) then
						local a, b = (from / n - 0.5) * 2 * R, (i / n - 0.5) * 2 * R
						if not stroke((ox + dx * a) * size, (oy + dy * a) * size, (ox + dx * b) * size, (oy + dy * b) * size, math.max(1, pitch * 0.2 * was), color) then return end
					end
					from, was = i, broad
				end
				if i == n then break end
				local q = string.byte(runs, at + 1)
				i += if q >= 97 then q - 70 elseif q >= 65 then q - 64 else q + 5
				at += 2
			end
		end
		for _, e in face.edge do
			local px, py
			for i = 1, #e, w * 2 do
				local qx, qy = tonumber(string.sub(e, i, i + w - 1)) / 10 ^ w * size, tonumber(string.sub(e, i + w, i + w * 2 - 1)) / 10 ^ w * size
				if px and not stroke(px, py, qx, qy, math.max(1.5, size / 190), color, if plain then nil else { round = true }) then return end
				px, py = qx, qy
			end
		end
	end
	task.spawn(function()
		busy += 1
		pcall(cut)
		busy -= 1
	end)
	return f
end
-- is there an engraving for it?
function Doodles.big(id) return Faces[id or ""] ~= nil end
Doodles.faces = Faces
function Doodles.draw(parent, id, x, y, size, color)
	local face = Faces[id or ""]
	if face then return Doodles.engrave(parent, face, x, y, size, color) end
	-- pen and ink: the stroke, and a thinner second one that never quite follows it
	for n, s in L[id or ""] or L.story do
		Draw.poly(parent, s, x, y, size, math.max(3, size / 62), color, { z = 3, name = "Doodle" })
		local again = {}
		for i, q in s do again[i] = { q[1] + 0.009 * math.sin(i * 2.3 + n), q[2] + 0.009 * math.cos(i * 1.7 + n * 2) } end
		Draw.poly(parent, again, x, y, size, math.max(1.5, size / 170), color, { z = 3, name = "Doodle" })
	end
end
return Doodles
