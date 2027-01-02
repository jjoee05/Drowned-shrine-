--!nonstrict
-- The catalogue: spend the day's money. Left, the shop itself, drawn as a cut-open house: rooms that are open are lit, the next one is pencilled in, the rest are dark. Right, fittings and stores. Owner: shop.
-- Rules: Shared/ShopGrowth (which room the story has found) and server/Economy.buy (which decides). Sends BuyUpgrade: "stage", an upgrade id or a supply id. d = { from = "certificate" }?
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Growth = require(Shared.ShopGrowth)
local Balance = require(Shared.Balance)
local Theme = require("./Theme")
local Draw = require("./Draw")
local Ready = require("./Ready")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local INK = Theme.hex("#231a2b")
-- the house: x, y, w, h of every room on the drawing, and the roof over it (peak height)
local ROOMS = {
	workshop = { 46, 318, 214, 150, 62 }, front = { 260, 318, 270, 150 }, hall = { 530, 318, 330, 150 }, vault = { 300, 482, 230, 116 }, upstairs = { 260, 196, 270, 122, 86 }, crown = { 530, 120, 330, 198, 92 },
}
-- what stands in each, drawn as a builder draws it. In shares of the room: { "r", x, y, w, h, wash } a box · { "o", … } a round one · { "l", x1, y1, x2, y2 } a line · { "s", x, y, w, h, shelves } a case with its shelves and what is on them
local WOOD, IRON, BRASS, CLOTH, FIRE, SKY = "#a9743f", "#8d8676", "#d0a045", "#9c3a3a", "#e2701e", "#a9bfcc"
local THINGS = {
	front = { { "s", 0.04, 0.32, 0.17, 0.68, 4 }, { "r", 0.29, 0.66, 0.42, 0.34, WOOD }, { "r", 0.27, 0.62, 0.46, 0.05, WOOD }, { "l", 0.43, 0.7, 0.43, 0.97 }, { "l", 0.57, 0.7, 0.57, 0.97 }, { "r", 0.44, 0.49, 0.1, 0.13, BRASS }, { "l", 0.44, 0.54, 0.54, 0.54 }, { "r", 0.8, 0.52, 0.15, 0.48, IRON }, { "r", 0.835, 0.68, 0.08, 0.2, FIRE }, { "l", 0.875, 0.27, 0.875, 0.52 }, { "l", 0.5, 0.27, 0.5, 0.36 }, { "o", 0.47, 0.36, 0.06, 0.09, BRASS } },
	workshop = { { "r", 0.08, 0.44, 0.24, 0.56, IRON }, { "r", 0.13, 0.62, 0.14, 0.2, FIRE }, { "r", 0.06, 0.4, 0.28, 0.05, IRON }, { "l", 0.2, 0.27, 0.2, 0.4 }, { "r", 0.42, 0.66, 0.48, 0.07, WOOD }, { "r", 0.46, 0.73, 0.04, 0.27, WOOD }, { "r", 0.82, 0.73, 0.04, 0.27, WOOD }, { "l", 0.5, 0.88, 0.82, 0.88 }, { "l", 0.52, 0.63, 0.74, 0.6 }, { "r", 0.79, 0.54, 0.05, 0.12, BRASS }, { "l", 0.44, 0.34, 0.9, 0.34 }, { "l", 0.5, 0.34, 0.5, 0.46 }, { "l", 0.6, 0.34, 0.6, 0.5 }, { "l", 0.7, 0.34, 0.7, 0.45 } },
	hall = { { "s", 0.03, 0.12, 0.17, 0.88, 6 }, { "s", 0.8, 0.12, 0.17, 0.88, 6 }, { "r", 0.42, 0.4, 0.16, 0.6, SKY }, { "l", 0.5, 0.4, 0.5, 1 }, { "l", 0.42, 0.68, 0.58, 0.68 }, { "r", 0.25, 0.7, 0.13, 0.3, WOOD }, { "r", 0.62, 0.7, 0.13, 0.3, WOOD }, { "o", 0.66, 0.54, 0.05, 0.16, SKY } },
	vault = { { "r", 0.08, 0.6, 0.09, 0.4, WOOD }, { "r", 0.21, 0.6, 0.09, 0.4, WOOD }, { "r", 0.34, 0.6, 0.09, 0.4, WOOD }, { "l", 0.08, 0.74, 0.43, 0.74 }, { "l", 0.08, 0.88, 0.43, 0.88 }, { "r", 0.48, 0.7, 0.17, 0.3, BRASS }, { "l", 0.48, 0.8, 0.65, 0.8 }, { "o", 0.74, 0.4, 0.22, 0.58, IRON }, { "o", 0.795, 0.54, 0.11, 0.3, BRASS }, { "l", 0.85, 0.43, 0.85, 0.95 }, { "l", 0.75, 0.69, 0.95, 0.69 } },
	upstairs = { { "r", 0.62, 0.3, 0.09, 0.7, CLOTH }, { "r", 0.83, 0.3, 0.09, 0.7, CLOTH }, { "l", 0.59, 0.3, 0.95, 0.3 }, { "r", 0.72, 0.42, 0.1, 0.52, SKY }, { "r", 0.1, 0.7, 0.3, 0.3, WOOD }, { "l", 0.25, 0.7, 0.25, 1 }, { "r", 0.12, 0.38, 0.1, 0.24, SKY }, { "l", 0.17, 0.38, 0.17, 0.62 }, { "r", 0.28, 0.38, 0.1, 0.24, SKY }, { "l", 0.33, 0.38, 0.33, 0.62 }, { "l", 0.45, 1, 0.57, 0.62 }, { "l", 0.48, 0.9, 0.55, 0.9 }, { "l", 0.52, 0.78, 0.58, 0.78 } },
	crown = { { "r", 0, 0.56, 1, 0.03, WOOD }, { "s", 0.04, 0.62, 0.14, 0.38, 3 }, { "s", 0.82, 0.62, 0.14, 0.38, 3 }, { "s", 0.04, 0.22, 0.14, 0.34, 3 }, { "s", 0.82, 0.22, 0.14, 0.34, 3 }, { "l", 0.24, 0.48, 0.76, 0.48 }, { "l", 0.32, 0.48, 0.32, 0.56 }, { "l", 0.44, 0.48, 0.44, 0.56 }, { "l", 0.56, 0.48, 0.56, 0.56 }, { "l", 0.68, 0.48, 0.68, 0.56 }, { "l", 0.5, 0.2, 0.5, 0.3 }, { "l", 0.42, 0.33, 0.58, 0.33 }, { "o", 0.41, 0.27, 0.025, 0.06, BRASS }, { "o", 0.4875, 0.27, 0.025, 0.06, BRASS }, { "o", 0.565, 0.27, 0.025, 0.06, BRASS }, { "r", 0.36, 0.78, 0.28, 0.22, WOOD } },
}
-- the fittings, each in a few strokes on a scrap of paper: one sees what one pays for. Same shares as THINGS
local FITS = {
	cart2 = { { "r", 0.1, 0.16, 0.13, 0.2, CLOTH }, { "r", 0.23, 0.16, 0.13, 0.2, "#ecdcb6" }, { "r", 0.36, 0.16, 0.13, 0.2, CLOTH }, { "r", 0.49, 0.16, 0.13, 0.2, "#ecdcb6" }, { "r", 0.62, 0.16, 0.13, 0.2, CLOTH }, { "l", 0.16, 0.36, 0.16, 0.56 }, { "l", 0.7, 0.36, 0.7, 0.56 }, { "r", 0.1, 0.56, 0.66, 0.16, WOOD }, { "l", 0.76, 0.6, 0.94, 0.52 }, { "o", 0.24, 0.6, 0.3, 0.3, "#e9d6ae" } },
	cart3 = { { "o", 0.06, 0.14, 0.88, 0.3, CLOTH }, { "r", 0.1, 0.3, 0.8, 0.44, WOOD }, { "r", 0.22, 0.38, 0.34, 0.18, "#f3c46a" }, { "r", 0.66, 0.4, 0.14, 0.34, "#48604a" }, { "o", 0.16, 0.64, 0.24, 0.24, "#e9d6ae" }, { "o", 0.6, 0.64, 0.24, 0.24, "#e9d6ae" } },
	whetstone = { { "r", 0.12, 0.6, 0.76, 0.2, IRON }, { "r", 0.06, 0.78, 0.88, 0.1, WOOD }, { "l", 0.2, 0.52, 0.62, 0.3 }, { "l", 0.2, 0.57, 0.66, 0.38 }, { "r", 0.62, 0.2, 0.28, 0.13, WOOD } },
	sandwich_board = { { "l", 0.3, 0.12, 0.14, 0.92 }, { "l", 0.7, 0.12, 0.86, 0.92 }, { "r", 0.22, 0.12, 0.56, 0.66, "#3a3230" }, { "t", 0.22, 0.3, 0.56, 0.26, "WANDS." } },
	teapot = { { "o", 0.22, 0.36, 0.52, 0.5, SKY }, { "r", 0.36, 0.28, 0.24, 0.08, SKY }, { "o", 0.44, 0.17, 0.1, 0.1, BRASS }, { "l", 0.24, 0.58, 0.06, 0.36 }, { "l", 0.26, 0.68, 0.06, 0.42 }, { "l", 0.73, 0.46, 0.92, 0.46 }, { "l", 0.92, 0.46, 0.92, 0.72 }, { "l", 0.92, 0.72, 0.71, 0.74 } },
	cushion = { { "o", 0.06, 0.46, 0.88, 0.4, CLOTH }, { "l", 0.2, 0.44, 0.8, 0.34 }, { "l", 0.2, 0.48, 0.5, 0.42 }, { "o", 0.03, 0.6, 0.1, 0.1, BRASS }, { "o", 0.87, 0.6, 0.1, 0.1, BRASS } },
	satchel = { { "l", 0.2, 0.42, 0.5, 0.08 }, { "l", 0.8, 0.42, 0.5, 0.08 }, { "r", 0.14, 0.4, 0.72, 0.48, WOOD }, { "r", 0.14, 0.4, 0.72, 0.22, "#7c3b32" }, { "r", 0.44, 0.56, 0.12, 0.13, BRASS } },
	lantern_oil = { { "r", 0.3, 0.4, 0.4, 0.5, "#e9b85a" }, { "r", 0.42, 0.18, 0.16, 0.22, SKY }, { "r", 0.43, 0.08, 0.14, 0.1, WOOD }, { "r", 0.36, 0.54, 0.28, 0.2, "#f0e2c0" } },
	loupe = { { "o", 0.14, 0.12, 0.52, 0.52, SKY }, { "o", 0.22, 0.2, 0.36, 0.36, "#e4eef0" }, { "l", 0.6, 0.58, 0.9, 0.9 }, { "l", 0.57, 0.62, 0.86, 0.92 } },
	quilted_coat = { { "r", 0.3, 0.14, 0.4, 0.74, "#5a5f7a" }, { "r", 0.12, 0.2, 0.18, 0.46, "#5a5f7a" }, { "r", 0.7, 0.2, 0.18, 0.46, "#5a5f7a" }, { "l", 0.5, 0.14, 0.5, 0.88 }, { "l", 0.3, 0.38, 0.7, 0.38 }, { "l", 0.3, 0.6, 0.7, 0.6 } },
	cat_basket = { { "o", 0.26, 0.3, 0.48, 0.42, "#3a3230" }, { "l", 0.32, 0.36, 0.34, 0.18 }, { "l", 0.34, 0.18, 0.44, 0.32 }, { "l", 0.68, 0.36, 0.66, 0.18 }, { "l", 0.66, 0.18, 0.56, 0.32 }, { "r", 0.1, 0.58, 0.8, 0.3, WOOD }, { "l", 0.1, 0.72, 0.9, 0.72 } },
	vault_lock = { { "o", 0.3, 0.08, 0.4, 0.5, "#e9d6ae" }, { "r", 0.18, 0.38, 0.64, 0.5, IRON }, { "o", 0.43, 0.5, 0.14, 0.14, "#2b2420" }, { "l", 0.5, 0.6, 0.5, 0.78 } },
	owl_post = { { "l", 0.5, 0.56, 0.5, 0.94 }, { "r", 0.2, 0.18, 0.6, 0.4, "#7c3b32" }, { "r", 0.3, 0.3, 0.4, 0.05, "#2b2420" }, { "l", 0.14, 0.2, 0.5, 0.04 }, { "l", 0.86, 0.2, 0.5, 0.04 } },
	window_display = { { "r", 0.1, 0.12, 0.8, 0.7, SKY }, { "l", 0.5, 0.12, 0.5, 0.82 }, { "l", 0.1, 0.4, 0.9, 0.4 }, { "r", 0.05, 0.8, 0.9, 0.09, WOOD }, { "l", 0.18, 0.74, 0.42, 0.52 }, { "l", 0.58, 0.74, 0.82, 0.52 } },
	brack_whistle = { { "o", 0.38, 0.36, 0.44, 0.44, BRASS }, { "r", 0.1, 0.36, 0.48, 0.18, BRASS }, { "o", 0.53, 0.51, 0.14, 0.14, "#2b2420" }, { "l", 0.72, 0.38, 0.9, 0.14 } },
	assistant_training = { { "r", 0.14, 0.14, 0.72, 0.5, "#3a4a42" }, { "l", 0.24, 0.3, 0.66, 0.3 }, { "l", 0.24, 0.44, 0.54, 0.44 }, { "l", 0.26, 0.64, 0.16, 0.92 }, { "l", 0.74, 0.64, 0.84, 0.92 } },
	treadle_lathe = { { "r", 0.08, 0.42, 0.84, 0.09, WOOD }, { "l", 0.16, 0.5, 0.12, 0.92 }, { "l", 0.84, 0.5, 0.88, 0.92 }, { "r", 0.14, 0.22, 0.12, 0.2, IRON }, { "r", 0.74, 0.22, 0.12, 0.2, IRON }, { "l", 0.26, 0.32, 0.74, 0.32 }, { "o", 0.36, 0.54, 0.3, 0.3, "#e9d6ae" }, { "l", 0.24, 0.9, 0.7, 0.86 } },
	door_charms = { { "l", 0.16, 0.16, 0.84, 0.16 }, { "l", 0.28, 0.16, 0.28, 0.4 }, { "l", 0.5, 0.16, 0.5, 0.54 }, { "l", 0.72, 0.16, 0.72, 0.4 }, { "o", 0.18, 0.4, 0.2, 0.2, IRON }, { "r", 0.43, 0.54, 0.14, 0.34, IRON }, { "o", 0.62, 0.4, 0.2, 0.2, IRON } },
	gilded_sign = { { "l", 0.1, 0.12, 0.9, 0.12 }, { "l", 0.26, 0.12, 0.26, 0.3 }, { "l", 0.74, 0.12, 0.74, 0.3 }, { "r", 0.1, 0.3, 0.8, 0.46, BRASS }, { "l", 0.24, 0.62, 0.76, 0.44 } },
	first_aid = { { "r", 0.06, 0.66, 0.88, 0.09, WOOD }, { "r", 0.14, 0.34, 0.18, 0.32, "#48604a" }, { "r", 0.4, 0.24, 0.16, 0.42, CLOTH }, { "r", 0.64, 0.4, 0.2, 0.26, SKY }, { "l", 0.18, 0.75, 0.18, 0.92 }, { "l", 0.82, 0.75, 0.82, 0.92 } },
	guild_ledger = { { "r", 0.18, 0.12, 0.64, 0.76, "#7c3b32" }, { "l", 0.3, 0.12, 0.3, 0.88 }, { "r", 0.7, 0.42, 0.2, 0.18, BRASS } },
	lamp = { { "l", 0.5, 0.42, 0.5, 0.94 }, { "l", 0.34, 0.94, 0.66, 0.94 }, { "r", 0.34, 0.14, 0.32, 0.3, "#f3b94e" }, { "l", 0.3, 0.14, 0.5, 0.03 }, { "l", 0.7, 0.14, 0.5, 0.03 } },
}
local BOOKS = { "#7c3b32", "#48604a", "#a9743f", "#5a5f7a", "#8d8676" }
local function furnish(f, w, h, list)
	for k, t in list do
		local a, b, c, e = t[2] * w, t[3] * h, t[4] * w, t[5] * h
		if t[1] == "t" then text(f, t[6], a, b, c, e, { font = F.head, size = 20, color = C.cream, align = "c", v = "m", scaled = true, min = 8, z = 5 })
		elseif t[1] == "l" then line(f, a, b, t[4] * w, t[5] * h, 2.5, INK, { z = 4, trans = 0.15 })
		elseif t[1] == "s" then
			box(f, a, b, c, e, { color = Theme.hex(WOOD), trans = 0.45, stroke = 2.5, strokeColor = INK, z = 3 })
			for n = 1, t[6] do
				local y, gap = b + e * n / t[6], e / t[6]
				if n < t[6] then line(f, a, y, a + c, y, 2, INK, { z = 4 }) end
				local x, i = a + 4, n * 3 + k
				while x < a + c - 6 do -- books and jars, none like its neighbour
					local bw = 4 + (i * 7) % 5
					local bh = gap * (0.5 + 0.1 * ((i * 5) % 4))
					if (i * 11) % 7 ~= 0 then box(f, x, y - bh - 1, bw, bh, { color = Theme.hex(BOOKS[i % 5 + 1]), z = 4 }) end
					x += bw + 1.5
					i += 1
				end
			end
		else box(f, a, b, c, e, { color = Theme.hex(t[6]), trans = 0.25, corner = if t[1] == "o" then 0.5 else nil, stroke = 2.5, strokeColor = INK, z = 3 }) end
	end
end
-- one side of a roof: the rafter, the edge of the tiles over it and every tile's end
local function slope(parent, x1, y1, x2, y2, c, z)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local ux, uy = dx / len, dy / len
	local nx, ny = if ux > 0 then uy else -uy, if ux > 0 then -ux else ux -- away from the room
	line(parent, x1, y1, x2, y2, 7, c, { z = z, round = true })
	line(parent, x1 + nx * 11, y1 + ny * 11, x2 + nx * 11, y2 + ny * 11, 2.5, c, { z = z, round = true })
	for k = 0, math.floor(len / 15) do local a = k * 15 line(parent, x1 + ux * a, y1 + uy * a, x1 + ux * (a + 5) + nx * 11, y1 + uy * (a + 5) + ny * 11, 2, c, { z = z }) end
end
return function(ui, d)
	local Items = Draw.items()
	local root = Theme.stage(ui.canvas, 1800, 984, { name = "Catalogue", pad = 16 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.62, openSound = "page" }
	local D = function() return ui.data end
	local page = Theme.slate(root, 6, 6, 930, 972, { seed = 4, tone = "cream", rot = -0.4, z = 2, lift = 16, mug = false })
	local list = Theme.slate(root, 950, 6, 842, 776, { seed = 17, tone = "old", rot = 0.4, z = 2, lift = 14, mug = true })
	local plan = Theme.parchment(page, 24, 20, 882, 664, { seed = 12, tone = "cream", rot = 0, z = 2, mug = false, foldTrans = 0.3 }) -- the builder's own drawing: this is a thing of paper
	local function cart() local s = D().stage or 1 return if s > Growth.STREET then nil elseif s == 2 then 3 else Items.cart(D().upgrades) end -- what we sell from before there is a house: 1 handcart, 2 market cart, 3 wagon
	local title = text(plan, "The Shop", 36, 4, 284, 90, { font = F.title, size = 72, color = INK, v = "m", scaled = true, wrap = false })
	local purse = box(plan, 326, 18, 240, 66, {})
	-- ── the house ────────────────────────────────────────────────────────────────────────────────────────────
	local house = box(plan, -24, 26, 930, 640, { name = "House" })
	local picked = nil
	local buttons = {}
	local function status(n)
		local s = D().stage or 1
		if n <= s and (s > Growth.STREET or n == 0) then return "open" end
		if n <= Growth.STREET then return if n <= s then "street" else "nextstreet" end
		if D().building == n then return "building" end
		return if n == s + 1 then "next" else "later"
	end
	local function shape(id, st)
		local q, n = ROOMS[id], nil
		for i, room in Growth.rooms do if room.id == id then n = i end end
		local x, y, w, h = q[1], q[2], q[3], q[4]
		local lit = st == "open"
		local f = box(house, x, y, w, h, { z = 3, name = "Room_" .. id, color = Theme.hex(if lit then "#f0c987" else "#8d7a5c"), trans = if lit then 0.1 elseif st == "building" then 0.75 elseif st == "later" then 0.88 else 1 })
		if lit then
			box(f, 0, 0, w, h, { grad = { Theme.hex("#fbe6b4"), Theme.hex("#eab768") }, gradRot = 90, z = 1 })
			box(f, 0, h - 9, w, 9, { color = Theme.hex(WOOD), trans = 0.35, z = 2 })
			for k = 1, math.floor(w / 26) do line(f, k * 26, h - 9, k * 26, h, 1.5, INK, { z = 2, trans = 0.4 }) end -- the ends of the floorboards
			line(f, 0, h - 9, w, h - 9, 2, INK, { z = 2, trans = 0.2 })
			furnish(f, w, h - 8, THINGS[id])
		elseif st == "building" then
			for k = 0, 3 do line(f, 10 + k * w / 4, h - 6, 10 + (k + 1) * w / 4, 10, 5, C.oak, { round = true, z = 2 }) end
			line(f, 8, h * 0.4, w - 8, h * 0.4, 6, C.oak, { z = 2 })
		end
		-- walls cut through are solid ink; the next room is only pencilled in red; the rest is a guess in grey
		local c, t = if lit or st == "building" then INK elseif st == "next" then C.inkRed else Theme.hex("#9a8a70"), if st == "next" then 3 elseif st == "later" then 2 else 9
		local draw = if st == "next" or st == "later" then Theme.dashes else line
		for _, l in { { x, y, x + w, y }, { x, y + h, x + w, y + h }, { x, y, x, y + h }, { x + w, y, x + w, y + h } } do draw(house, l[1], l[2], l[3], l[4], t, c, { z = 5 }) end
		if q[5] then for _, sd in { -1, 1 } do
			if draw == line then slope(house, x + w / 2 + sd * (w / 2 + 12), y + 3, x + w / 2, y - q[5], c, 5) else draw(house, x + w / 2 + sd * (w / 2 + 12), y + 3, x + w / 2, y - q[5], t, c, { z = 5 }) end
		end end
		return f, n
	end
	-- no house yet: the cart as it stands today, and the house small and dotted, as one dreams of it
	local function drawCart(kind)
		local function l(a, b, c, e, t, col) line(house, a, b, c, e, t or 5, col or INK, { z = 5, round = true }) end
		local function r(x, y, w, h, col, tr) box(house, x, y, w, h, { color = Theme.hex(col), trans = tr or 0.3, stroke = 4, strokeColor = INK, z = 4 }) end
		local function wheel(x, rad)
			box(house, x, 468 - rad, rad * 2, rad * 2, { anchor = { 0.5, 0.5 }, color = Theme.hex("#e9d6ae"), trans = 0.15, corner = 0.5, stroke = 6, strokeColor = INK, z = 6 })
			for k = 0, 3 do local a = k * math.pi / 4 + 0.2 line(house, x - math.cos(a) * rad, 468 - rad - math.sin(a) * rad, x + math.cos(a) * rad, 468 - rad + math.sin(a) * rad, 3, INK, { z = 7 }) end
			box(house, x, 468 - rad, 16, 16, { anchor = { 0.5, 0.5 }, color = INK, corner = 0.5, z = 8 })
		end
		local function lantern(x, y) l(x, y, x, y + 16, 3) box(house, x - 11, y + 16, 22, 28, { color = Theme.hex("#f3b94e"), trans = 0.05, corner = 4, stroke = 3, strokeColor = INK, z = 6 }) end
		local function wands(x, y, n) for k = 0, n - 1 do l(x + k * 17, y, x + k * 17 + 7, y - 34 - (k * 13) % 12, 4, Theme.hex(BOOKS[k % 5 + 1])) end end
		box(house, 40, 468, 846, 5, { color = INK, z = 4 })
		for k = 0, 41 do local x = 58 + k * 20 line(house, x, 474, x - 10, 486, 2, INK, { z = 3, trans = 0.35 }) end
		if kind < 3 then
			r(150, 352, 330, 54, WOOD) -- the tray
			l(150, 379, 480, 379, 2)
			l(480, 366, 592, 336, 8) -- its handles, and the leg it rests on
			l(470, 406, 478, 466, 7)
			wheel(262, 58)
			wands(206, 350, 7)
			if kind == 1 then
				l(166, 352, 166, 226, 6) l(166, 226, 206, 226, 5) lantern(204, 228)
			else
				r(138, 336, 354, 16, WOOD, 0.1) -- a proper counter, and a roof over it
				for _, x in { 160, 470 } do l(x, 336, x, 206, 6) end
				for k = 0, 7 do local x = 126 + k * 47.5
					box(house, x, 160, 47.5, 46, { color = Theme.hex(if k % 2 == 0 then CLOTH else "#ecdcb6"), trans = 0.12, z = 5 })
					box(house, x, 196, 47.5, 24, { color = Theme.hex(if k % 2 == 0 then CLOTH else "#ecdcb6"), trans = 0.12, corner = 12, stroke = 2.5, strokeColor = INK, z = 4 })
				end
				l(126, 160, 506, 160, 6) l(126, 160, 126, 206, 4) l(506, 160, 506, 206, 4)
				lantern(434, 222)
			end
		else
			r(120, 214, 400, 196, WOOD) -- four wheels, a round roof, a hatch to sell from
			for k = 1, 4 do l(120 + k * 80, 214, 120 + k * 80, 410, 2) end
			local px, py
			for k = 0, 14 do
				local a = math.pi * k / 14
				local x, y = 320 - math.cos(a) * 222, 216 - math.sin(a) * 62
				if px then l(px, py, x, y, 8) end
				px, py = x, y
			end
			l(98, 216, 542, 216, 5)
			box(house, 196, 252, 190, 84, { color = Theme.hex("#f3c46a"), trans = 0.08, stroke = 5, strokeColor = INK, z = 6 })
			for k = 0, 6 do line(house, 222 + k * 23, 332, 229 + k * 23, 292 - (k * 13) % 12, 4, Theme.hex(BOOKS[k % 5 + 1]), { z = 7, round = true }) end
			box(house, 184, 336, 214, 13, { color = Theme.hex(WOOD), stroke = 4, strokeColor = INK, z = 7 })
			box(house, 430, 262, 62, 148, { color = Theme.hex("#48604a"), trans = 0.15, stroke = 4, strokeColor = INK, z = 6 })
			r(446, 104, 22, 62, IRON, 0.2) l(440, 104, 474, 104, 6)
			lantern(408, 224)
			wheel(196, 46) wheel(436, 46)
		end
		-- one day
		local ox, oy, k = 590, 106, 0.34
		for _, q in ROOMS do
			if q ~= ROOMS.vault then
				local x, y, w, h = ox + q[1] * k, oy + q[2] * k, q[3] * k, q[4] * k
				for _, e in { { x, y, x + w, y }, { x, y + h, x + w, y + h }, { x, y, x, y + h }, { x + w, y, x + w, y + h } } do Theme.dashes(house, e[1], e[2], e[3], e[4], 2, Theme.hex("#8a7a60"), { z = 4 }) end
				if q[5] then for _, sd in { -1, 1 } do Theme.dashes(house, x + w / 2 + sd * (w / 2 + 4), y, x + w / 2, y - q[5] * k, 2, Theme.hex("#8a7a60"), { z = 4 }) end end
			end
		end
		text(house, "One day: a shop of our own, in Lantern Lane", 594, 278, 288, 78, { font = F.hand, size = 30, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 22, rot = -2 })
	end
	local why -- the strip under the house
	local function drawHouse()
		Theme.clear(house)
		buttons = {}
		local kind = cart()
		title.Text = if kind == nil then "The Shop" elseif kind == 3 then "The Wagon" else "The Cart"
		if kind then return drawCart(kind) end
		box(house, 40, 468, 846, 5, { color = INK, z = 4 }) -- the pavement, and the earth under it
		for k = 0, 41 do local x = 48 + k * 20 if x < 290 or x > 545 then line(house, x + 10, 474, x, 486, 2, INK, { z = 3, trans = 0.35 }) end end
		-- a roof for the rooms that have nothing above them yet
		local s = D().stage or 1
		if s < 5 then for _, sd in { -1, 1 } do slope(house, 395 + sd * 147, 321, 395, 236, INK, 6) end end
		if s >= 3 and s < 6 then for _, sd in { -1, 1 } do slope(house, 695 + sd * 177, 321, 695, 262, INK, 6) end end
		for _, id in { "vault", "workshop", "front", "hall", "upstairs", "crown" } do
			local n = nil
			for i, room in Growth.rooms do if room.id == id then n = i end end
			local st = status(n)
			shape(id, st)
			local q = ROOMS[id]
			local b = Theme.button(house, q[1], q[2], q[3], q[4], { z = 9, name = "Pick_" .. id, on = function()
				picked = n
				p.refresh()
			end })
			local known = st ~= "later"

			text(b, if known then Growth.rooms[n].name else "?", 8, if id == "vault" then 4 elseif id == "upstairs" and st ~= "open" then 3 else 8, q[3] - 16, if id == "upstairs" and st ~= "open" then 28 else 34, { font = F.handBold, size = 27, color = if st == "later" then C.inkFaint elseif st == "next" then C.inkRed else INK, align = "c", v = "m", scaled = true, min = 18, z = 3 })
			buttons[n] = b
		end
	end
	-- ── the strip: what this room is, and the way to it ──────────────────────────────────────────────────────────
	local strip = box(page, 50, 696, 830, 250, { name = "Strip" })
	local build
	local function drawStrip()
		Theme.clear(strip)
		build = nil
		local s = D().stage or 1
		local nx = Growth.next(D(), Items.stages)
		local n = picked or (nx and nx.n) or s
		if s <= Growth.STREET and n <= Growth.STREET + 1 then n = s + 1 end
		local room = Growth.rooms[n]
		local street = n <= Growth.STREET
		local name = if street then Items.stages[n].name elseif n == Growth.STREET + 1 and Growth.STREET > 0 and s <= Growth.STREET then "A Door of Our Own" else room.name
		local isNext = nx and n == nx.n
		local hidden = n > s + 1
		text(strip, if hidden then "Something is there" else name, 0, 0, 830, 56, { font = F.head, size = 46, color = INK, v = "m", scaled = true })
		local say
		if n <= s then say = room.found elseif hidden then say = `For now it is only {room.was}.` elseif street and nx and not nx.found then say = nx.say elseif street then say = Items.stages[n].desc elseif D().building == n then say = "Signed for. The builders come while you sleep." else say = nx.say end
		text(strip, say, 0, 58, 830, 84, { font = F.hand, size = 33, color = C.inkSoft, scaled = true, min = 22 })
		if not hidden and not street then text(strip, room.gives, 0, 142, 500, 90, { font = F.body, size = 25, color = C.inkGreen, scaled = true, min = 18, v = "m" }) end
		if isNext and D().building ~= n then
			if nx.found then
				build = Theme.brassButton(strip, 516, 150, 314, 88, { text = `{if n == 2 then "Move there" else "Build it"}   {nx.cost}`, size = 40, color = if nx.afford then "green" else "red", sound = "stamp", hold = true, on = function()
					if not Growth.canBuy(D(), Items.stages) then return Theme.shake(purse, 10, 0.3) end
					ui.send("BuyUpgrade", "stage")
				end })
				build.Name = "Build"
				Theme.enable(build, nx.afford)
				if not nx.afford then text(strip, `{nx.cost - (D().coins or 0)} short`, 516, 116, 314, 34, { font = F.hand, size = 27, color = C.inkRed, align = "c", v = "m" }) end
			else
				Theme.waxSeal(strip, 780, 196, 84, { color = C.night, letter = "?", seed = n })
				text(strip, if street then "Not yet" else "Not found yet", 500, 172, 230, 48, { font = F.hand, size = 30, color = C.inkBlue, align = "r", v = "m" })
			end
		end
	end
	-- ── fittings and stores ───────────────────────────────────────────────────────────────────────────────────
	local tab = "fit"
	local tabs = {}
	local rows
	local rowButtons = {}
	local function price(id, u) return if id == "fit" then Balance.upgradeCost(u, if u.repeatable then (D().flags or {}).lamps or 0 else 0) else u.cost end
	local function drawList()
		local keep = rows and rows.CanvasPosition or nil
		if rows then rows:Destroy() end
		rows = Theme.scroll(list, 30, 118, 786, 632, { gap = 10, z = 4 })
		rowButtons = {}
		local s, coins, any = D().stage or 1, D().coins or 0, 0
		for _, u in if tab == "fit" then Items.upgrades else Items.supplies do
			if u.stage <= s + (if tab == "fit" then 1 else 0) and not (u.only and u.only ~= s) and not (u.after and not (D().upgrades or {})[u.after]) then
				any += 1
				local later = u.stage > s
				local owned = tab == "fit" and (D().upgrades or {})[u.id] and not u.repeatable
				local left = if tab == "store" then u.max - ((D().bought or {})[u.id] or 0) else 1
				local cost = price(tab, u)
				local row = Theme.button(rows, 0, 0, 744, 114, { name = "Buy_" .. u.id, hold = if owned or later or left <= 0 or coins < cost then nil else true, on = function()
					if owned or later or left <= 0 then return Theme.sound("bad", { vol = 0.4 }) end
					if (D().coins or 0) < cost then return Theme.shake(purse, 10, 0.3) end
					ui.send("BuyUpgrade", u.id)
				end })
				row.LayoutOrder = any + (if owned then 100 elseif later then 50 else 0)
				box(row, 0, 0, 744, 114, { color = Theme.hex(if owned then "#1d2a22" else "#2a231e"), trans = if later then 0.6 else 0.1, corner = 5, stroke = 1.4, strokeColor = C.gilt, strokeTrans = if later then 0.8 else 0.55, z = 1 })
				local tx = 18
				local fit = tab == "fit" and FITS[u.id]
				if fit then
					local scrap = box(row, 12, 12, 90, 90, { color = Theme.hex("#e6d3aa"), trans = if later then 0.45 else 0, corner = 4, z = 2, name = "Scrap" })
					furnish(scrap, 90, 90, fit)
					tx = 116
				end
				if tab == "store" then
					local m = Draw.mat(u.mat)
					box(row, 18, 24, 56, 56, { color = Theme.hex(m.color or "#8a6a48"), corner = 0.5, stroke = 4, strokeColor = C.brassDark, z = 3 })
					text(row, tostring(u.n), 18, 24, 56, 56, { font = F.bold, size = 28, color = C.white, align = "c", v = "m", z = 4, stroke = 2, strokeColor = C.shadow })
					tx = 92
				end
				text(row, u.name, tx, 6, 520 - tx + 18, 42, { font = F.head, size = 34, color = INK, v = "m", scaled = true, min = 22, z = 3 })
				text(row, if tab == "store" then (require(Shared.Luck).worth(D(), u.mat, u.n) or Draw.mat(u.mat).desc or "") elseif later and (D().stage or 1) <= 2 then (if u.stage == 2 then "When we are in town" else "When we have a shop") elseif later then `Once {string.gsub(Growth.rooms[u.stage].name, "^The ", "the ")} is open` else u.desc, tx, 48, 556 - tx + 18, 60, { font = F.body, size = 25, color = C.inkSoft, scaled = true, min = 20, z = 3 })
				if owned then Theme.waxSeal(row, 672, 57, 72, { color = C.bottle, letter = "✓", seed = any })
				elseif left <= 0 then text(row, "Sold out", 580, 0, 150, 104, { font = F.hand, size = 30, color = C.inkRed, align = "c", v = "m", z = 3 })
				elseif not later then
					Draw.coins(row, cost, 594, if tab == "store" then 40 else 57, 38, { color = if coins >= cost then INK else C.inkRed, z = 4 })
					if tab == "store" then text(row, `{left} left`, 580, 62, 150, 34, { font = F.hand, size = 25, color = C.inkSoft, align = "c", v = "m", z = 3 }) end
				end
				rowButtons[u.id] = row
			end
		end
		if any == 0 then text(rows, "Nothing on the shelf yet.", 0, 0, 740, 80, { font = F.hand, size = 34, color = C.inkSoft, align = "c", v = "m" }) end
		if keep then rows.CanvasPosition = keep end
	end
	for i, q in { { "fit", "Fittings" }, { "store", "Stores" } } do
		tabs[q[1]] = Theme.brassButton(list, 36 + (i - 1) * 300, 26, 284, 78, { text = q[2], size = 40, reach = 14, on = function()
			tab = q[1]
			for k, b in tabs do Theme.pop(b, if k == tab then 1.06 else 1) end
			drawList()
		end })
		tabs[q[1]].Name = "Tab_" .. q[1]
	end
	local ready = Ready(ui, root, 960, 796, 700, { text = "Lock up for the night", waiting = "Wait, not yet" })
	Theme.closeButton(root, 1766, 30, function() ui.close() end)
	local coins0
	local function drawPurse()
		Theme.clear(purse)
		Draw.coins(purse, D().coins or 0, 40, 33, 54, { color = INK })
		if coins0 and coins0 ~= D().coins then Theme.pop(purse, 1.15) end
		coins0 = D().coins
	end
	function p.refresh()
		drawPurse() drawHouse() drawStrip() drawList()
		ready.root.Visible = D().phase == "Closing"
	end
	p.refresh()
	p.first = build or tabs.fit
	-- focus must survive a redraw: a pad player keeps the row he is on
	function p.update(patch)
		ready.update(patch)
		if patch.coins ~= nil or patch.stage ~= nil or patch.upgrades or patch.bought or patch.building ~= nil or patch.flags or patch.phase then
			local gs = game:GetService("GuiService")
			local sel = gs.SelectedObject
			local name = sel and sel:IsDescendantOf(root) and sel.Name or nil
			if patch.stage ~= nil then picked = nil end
			p.refresh()
			if name and (not sel.Parent or not sel:IsDescendantOf(root)) then
				local again = root:FindFirstChild(name, true)
				gs.SelectedObject = again or tabs.fit
			end
		end
	end
	return p
end
