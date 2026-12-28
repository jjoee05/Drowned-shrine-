--!nonstrict
-- The things that lie on the counter, drawn to be picked up: papers, almanac, lens, candle, ledger, bell, wand box, slate, the watch's bell-pull. Owner: panels.
--   Things[id](parent, cx, cy, s, z?) draws the thing about s high round (cx, cy)      Things.tag(parent, text, cx, y, w) a paper label
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text, line, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line, Theme.hex
local Things = {}
local AN = { 0.5, 0.5 }
function Things.tag(parent, str, cx, y, w, o)
	o = o or {}
	local h = o.h or 44
	local c, sheet = Theme.parchment(parent, cx - w / 2, y, w, h, { tone = o.tone or "white", seed = #str + 2, rot = o.rot or ((#str % 3) - 1) * 0.7, z = o.z or 6, stain = false, mug = false, lift = 3 })
	return text(c, str, 10, 0, w - 20, h - 2, { font = F.handBold, size = o.size or 30, align = "c", v = "m", scaled = true, min = 22, color = o.color }), sheet
end
local function rod(f, x1, y1, x2, y2, th, col, z) -- a round bar: dark under, colour, light along the top
	line(f, x1, y1 + th * 0.16, x2, y2 + th * 0.16, th, Theme.shade(col, 0.4), { round = true, z = z })
	line(f, x1, y1, x2, y2, th * 0.86, col, { round = true, z = z })
	line(f, x1, y1 - th * 0.2, x2, y2 - th * 0.2, th * 0.24, Theme.shade(col, 1.55), { round = true, z = z, trans = 0.25 })
end
function Things.papers(p, cx, cy, s, z)
	local f = box(p, cx, cy, s * 1.06, s * 0.86, { anchor = AN, rot = -7, z = z or 3 })
	Theme.parchment(f, 7, 9, s * 1.0, s * 0.78, { tone = "old", seed = 3, rot = 5, z = 1, mug = false })
	local c = Theme.parchment(f, 0, 0, s * 1.04, s * 0.8, { tone = "cream", seed = 9, z = 2, mug = false, lift = 6 })
	for i = 0, 3 do box(c, s * 0.12, s * (0.16 + i * 0.12), s * (0.62 - (i % 2) * 0.14), 3, { color = C.ink, trans = 0.35, corner = 2 }) end
	Theme.waxSeal(c, s * 0.78, s * 0.56, s * 0.34, { seed = 4, letter = nil })
end
local function book(p, cx, cy, s, col, title, z, rot)
	local w, h = s * 0.84, s * 0.98
	local f = box(p, cx, cy, w, h, { anchor = AN, rot = rot, z = z or 3 })
	Theme.shadow(f, 4, 4, w - 8, h - 8, 9, 0)
	box(f, 5, h - 9, w - 6, 11, { grad = { hex("#efe0b8"), hex("#b79a63") }, corner = 2, z = 1 }) -- the page edges
	local cover = box(f, 0, 0, w, h - 5, { grad = { Theme.shade(col, 1.35), col, Theme.shade(col, 0.6) }, gradRot = 65, corner = 5, z = 2, stroke = 2, strokeColor = Theme.shade(col, 0.3) })
	box(cover, 0, 0, w * 0.13, h - 5, { grad = { Theme.shade(col, 0.5), Theme.shade(col, 1.1), Theme.shade(col, 0.45) }, gradRot = 0, z = 2 })
	for _, y in { 0.16, 0.78 } do box(cover, 0, h * y, w * 0.13, 5, { color = C.brass, trans = 0.15, z = 3 }) end
	local r = box(cover, w * 0.2, h * 0.09, w * 0.7, h * 0.76, { stroke = 2, strokeColor = C.brass, strokeTrans = 0.25, corner = 3, z = 3 })
	text(r, title, 4, 4, w * 0.7 - 8, h * 0.76 - 8, { font = F.head, size = s * 0.21, color = C.brassLight, align = "c", v = "m", scaled = true, min = 8, z = 4 })
end
function Things.almanac(p, cx, cy, s, z) book(p, cx, cy, s, hex("#7a2430"), "Lane Almanac", z, 4) end
function Things.records(p, cx, cy, s, z) book(p, cx, cy, s, hex("#2f4d3c"), "Sold", z, -5) end
function Things.lens(p, cx, cy, s, z)
	local d = s * 0.7
	local f = box(p, cx, cy, s, s, { anchor = AN, z = z or 3, rot = 8 })
	local x, y = s * 0.42, s * 0.4
	rod(f, x + d * 0.36, y + d * 0.36, s * 0.96, s * 0.94, s * 0.11, hex("#5d2a1c"), 2)
	rod(f, x + d * 0.34, y + d * 0.34, x + d * 0.5, y + d * 0.5, s * 0.12, C.brass, 3)
	Things.ring(f, x, y, d, s * 0.055, 4)
end
function Things.ring(f, x, y, d, th, z) -- a brass hoop with glass in it
	box(f, x + d * 0.04, y + d * 0.07, d, d, { corner = 0.5, anchor = AN, stroke = th, strokeColor = C.shadow, strokeTrans = 0.55, z = z })
	local g = box(f, x, y, d, d, { corner = 0.5, anchor = AN, z = z + 1, grad = { hex("#fdf6e0"), hex("#bcd3d0"), hex("#6f8f94") }, gradRot = 50, gradTrans = { 0.72, 0.93, 0.8 } })
	Theme.stroke(g, th * 1.25, hex("#3f270a"), 0)
	Theme.stroke(box(f, x, y, d, d, { corner = 0.5, anchor = AN, z = z + 2 }), th, C.brass, 0)
	Theme.stroke(box(f, x - th * 0.12, y - th * 0.16, d + th * 0.5, d + th * 0.5, { corner = 0.5, anchor = AN, z = z + 3 }), math.max(1.5, th * 0.24), C.brassLight, 0.1)
	box(f, x - d * 0.2, y - d * 0.26, d * 0.34, d * 0.12, { color = C.white, trans = 0.55, corner = 0.5, rot = -38, anchor = AN, z = z + 3 })
end
function Things.candle(p, cx, cy, s, z)
	local set, f = Draw.candle(p, cx, cy + s * 0.5, s * 0.72, { z = z or 3 })
	set(1)
	return set, f
end
function Things.bell(p, cx, cy, s, z)
	local f = box(p, cx, cy, s, s, { anchor = AN, z = z or 3, rot = -6, name = "BellThing" })
	Theme.shadow(f, s * 0.2, s * 0.8, s * 0.6, s * 0.12, 6, 0)
	rod(f, s * 0.5, s * 0.02 + 4, s * 0.5, s * 0.3, s * 0.12, hex("#4d2c1a"), 2)
	box(f, s * 0.5, s * 0.33, s * 0.2, s * 0.07, { grad = { C.white, C.ash, hex("#4e565f") }, corner = 0.5, anchor = AN, z = 4 })
	for i = 0, 15 do -- the skirt of the bell, turned in thin rings
		local u = i / 15
		local w = s * (0.22 + 0.2 * math.sin(math.min(1, u * 1.6) * math.pi / 2) + 0.22 * u ^ 5)
		box(f, s * 0.5, s * (0.36 + u * 0.5), w, s * 0.045, { grad = { hex("#59616b"), hex("#eef2f5"), hex("#a5adb6"), hex("#dfe5ea"), hex("#4b525b") }, gradRot = 0, anchor = AN, z = 3, corner = 2 })
	end
	box(f, s * 0.5, s * 0.88, s * 0.68, s * 0.06, { grad = { hex("#6a727c"), C.white, hex("#7e8791") }, gradRot = 0, corner = 0.5, anchor = AN, z = 5 })
	return f
end
function Things.wandbox(p, cx, cy, s, z, wand)
	local w, h = s * 2.7, s * 0.72
	local f = box(p, cx, cy, w, h, { anchor = AN, rot = -2.5, z = z or 3 })
	Theme.shadow(f, 3, 3, w - 6, h - 6, 10, 0)
	box(f, 0, 0, w, h, { grad = { hex("#93303a"), C.velvet, hex("#4a0c18") }, corner = 5, z = 1, stroke = 2, strokeColor = hex("#2b070d") })
	local inn = box(f, 9, 9, w - 18, h - 18, { grad = { hex("#cdbb92"), hex("#f3e8c8"), hex("#dccba0") }, corner = 3, z = 2, clip = true, stroke = 3, strokeColor = hex("#3a0a13") })
	for i = 0, 6 do box(inn, i * w / 7 + 8, 0, 3, h, { color = hex("#a98f5c"), trans = 0.6, rot = (i % 3 - 1) * 9 }) end -- crumpled tissue
	box(inn, 0, 0, w, h * 0.22, { color = C.shadow, grad = { C.shadow }, gradTrans = { 0.45, 1 }, z = 5 })
	if wand then Draw.wand(f, w * 0.48, h * 0.52, w * 0.82, wand, { z = 4, thick = h * 0.36, slices = 24, rot = 1.5 }) end
end
function Things.slate(p, cx, cy, s, z)
	local w, h = s * 1.3, s * 0.92
	local f = box(p, cx, cy, w, h, { anchor = AN, rot = 3, z = z or 3 })
	Theme.shadow(f, 3, 3, w - 6, h - 6, 9, 0)
	Theme.wood(f, 0, 0, w, h, { tone = "oak", seed = 6, z = 1, knots = false })
	local b = box(f, 10, 10, w - 20, h - 20, { grad = { hex("#3a4144"), hex("#262b2e"), hex("#30373a") }, gradRot = 70, corner = 2, z = 2, stroke = 2, strokeColor = hex("#171a1c") })
	box(b, w * 0.1, h * 0.55, w * 0.5, h * 0.12, { color = C.white, trans = 0.93, corner = 0.5, rot = -14 })
	text(b, "Sorry. No.", 4, 0, w - 28, h - 22, { font = F.child, size = s * 0.3, color = hex("#ece7da"), align = "c", v = "m", scaled = true, min = 10, trans = 0.08, rot = -4 })
end
function Things.pull(p, cx, cy, s, z) -- the rope that rings at the watch house, coiled on its brass hook
	local f = box(p, cx, cy, s * 1.3, s, { anchor = AN, z = z or 3 })
	Theme.brass(f, s * 0.05, s * 0.06, s * 1.2, s * 0.34, { corner = 6, dull = true, z = 1 })
	text(f, "WATCH", s * 0.22, s * 0.06, s * 0.86, s * 0.33, { font = F.type, size = s * 0.24, align = "c", v = "m", color = C.ink, z = 3, scaled = true, min = 8 })
	local x = s * 0.65
	for i = 0, 7 do
		local y = s * (0.38 + i * 0.055)
		line(f, x - s * 0.05, y + s * 0.035, x + s * 0.05, y - s * 0.02, s * 0.052, if i % 2 == 0 then hex("#c22b38") else hex("#e8c46a"), { round = true, z = 4 })
	end
	box(f, x, s * 0.84, s * 0.17, s * 0.12, { grad = { C.brassLight, C.brass, C.brassDark }, corner = 0.4, anchor = AN, z = 6 })
	for i = -3, 3 do line(f, x + i * s * 0.018, s * 0.88, x + i * s * 0.036, s * 1.04, s * 0.03, if i % 2 == 0 then hex("#a01d2b") else hex("#d8434f"), { round = true, z = 5 }) end
end
return Things
