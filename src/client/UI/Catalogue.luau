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
local BOOKS = { "#7c3b32", "#48604a", "#a9743f", "#5a5f7a", "#8d8676" }
local function furnish(f, w, h, list)
	for k, t in list do
		local a, b, c, e = t[2] * w, t[3] * h, t[4] * w, t[5] * h
		if t[1] == "l" then line(f, a, b, t[4] * w, t[5] * h, 2.5, INK, { z = 4, trans = 0.15 })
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
	text(plan, "The Shop", 36, 4, 290, 90, { font = F.title, size = 72, color = INK, v = "m" })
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
	local why -- the strip under the house
	local function drawHouse()
		Theme.clear(house)
		buttons = {}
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
			if s <= Growth.STREET then st = if n <= Growth.STREET + 1 and s == Growth.STREET then "next" else "later" end -- from the street, the door opens on three rooms at once
			if s <= Growth.STREET and D().building == Growth.STREET + 1 and n <= Growth.STREET + 1 then st = "building" end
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
		if s <= Growth.STREET then text(house, "Ours, one day. Boarded up for fifteen years.", 44, 128, 290, 96, { font = F.hand, size = 36, color = C.inkSoft, v = "m", scaled = true, rot = -2 }) end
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
				build = Theme.brassButton(strip, 516, 150, 314, 88, { text = `Build it   {nx.cost}`, size = 40, color = if nx.afford then "green" else "red", sound = "stamp", on = function()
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
				local row = Theme.button(rows, 0, 0, 744, 114, { name = "Buy_" .. u.id, on = function()
					if owned or later or left <= 0 then return Theme.sound("bad", { vol = 0.4 }) end
					if (D().coins or 0) < cost then return Theme.shake(purse, 10, 0.3) end
					ui.send("BuyUpgrade", u.id)
				end })
				row.LayoutOrder = any + (if owned then 100 elseif later then 50 else 0)
				box(row, 0, 0, 744, 114, { color = Theme.hex(if owned then "#1d2a22" else "#2a231e"), trans = if later then 0.6 else 0.1, corner = 5, stroke = 1.4, strokeColor = C.gilt, strokeTrans = if later then 0.8 else 0.55, z = 1 })
				local tx = 18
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
