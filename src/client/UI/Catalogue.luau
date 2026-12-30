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
-- what stands in each: { x, y, w, h, colour, round? } as shares of the room
local THINGS = {
	front = { { 0.3, 0.62, 0.42, 0.38, "#7a4a28" }, { 0.44, 0.48, 0.1, 0.14, "#d9a648" }, { 0.06, 0.16, 0.14, 0.84, "#2f5b45" }, { 0.82, 0.55, 0.13, 0.45, "#8b8478" }, { 0.85, 0.7, 0.07, 0.3, "#e2701e" } },
	workshop = { { 0.1, 0.45, 0.2, 0.55, "#5d4a42" }, { 0.15, 0.62, 0.1, 0.18, "#ff8a2c" }, { 0.44, 0.66, 0.42, 0.08, "#8a6442" }, { 0.5, 0.74, 0.04, 0.26, "#8a6442" }, { 0.78, 0.74, 0.04, 0.26, "#8a6442" } },
	hall = { { 0.04, 0.12, 0.1, 0.88, "#4a3020" }, { 0.17, 0.12, 0.1, 0.88, "#4a3020" }, { 0.44, 0.3, 0.12, 0.7, "#a9bccd" }, { 0.74, 0.12, 0.1, 0.88, "#4a3020" }, { 0.87, 0.12, 0.1, 0.88, "#4a3020" } },
	vault = { { 0.12, 0.55, 0.07, 0.45, "#8b8478" }, { 0.28, 0.55, 0.07, 0.45, "#8b8478" }, { 0.44, 0.55, 0.07, 0.45, "#8b8478" }, { 0.6, 0.55, 0.07, 0.45, "#8b8478" }, { 0.76, 0.14, 0.2, 0.8, "#d9a648", true } },
	upstairs = { { 0.6, 0.18, 0.24, 0.82, "#7c1526" }, { 0.12, 0.62, 0.26, 0.38, "#7a4a28" }, { 0.14, 0.14, 0.12, 0.3, "#8fa8d8" }, { 0.36, 0.14, 0.12, 0.3, "#8fa8d8" } },
	crown = { { 0.0, 0.56, 1, 0.03, "#4a3020" }, { 0.05, 0.62, 0.12, 0.38, "#4a3020" }, { 0.83, 0.62, 0.12, 0.38, "#4a3020" }, { 0.05, 0.16, 0.12, 0.4, "#4a3020" }, { 0.83, 0.16, 0.12, 0.4, "#4a3020" } },
}
return function(ui, d)
	local Items = Draw.items()
	local root = Theme.stage(ui.canvas, 1800, 984, { name = "Catalogue", pad = 16 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.62, openSound = "page" }
	local D = function() return ui.data end
	local page = Theme.slate(root, 6, 6, 930, 972, { seed = 4, tone = "cream", rot = -0.4, z = 2, lift = 16, mug = false })
	local list = Theme.slate(root, 950, 6, 842, 776, { seed = 17, tone = "old", rot = 0.4, z = 2, lift = 14, mug = true })
	text(page, "The Shop", 60, 20, 290, 98, { font = F.title, size = 72, color = INK, v = "m" })
	local purse = box(page, 350, 38, 270, 66, {})
	-- ── the house ────────────────────────────────────────────────────────────────────────────────────────────
	local house = box(page, 0, 40, 930, 640, { name = "House" })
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
		local f = box(house, x, y, w, h, { z = 3, name = "Room_" .. id, color = if lit then Theme.hex("#f0c987") elseif st == "building" then Theme.hex("#e4cf9c") elseif st == "next" then Theme.hex("#e3cf9f") else Theme.hex("#6d5f50"), trans = if lit then 0 elseif st == "later" then 0.74 else 0.35 })
		if lit then
			box(f, 0, 0, w, h, { grad = { Theme.hex("#fbe3ae"), Theme.hex("#e0a75c") }, gradRot = 90, z = 1 })
			for _, t in THINGS[id] do box(f, t[1] * w, t[2] * h, t[3] * w, t[4] * h, { color = Theme.hex(t[5]), corner = if t[6] then 0.5 else 3, z = 2 }) end
		elseif st == "building" then
			for i = 0, 3 do line(f, 10 + i * w / 4, h - 6, 10 + (i + 1) * w / 4, 10, 5, C.oak, { round = true, z = 2 }) end
			line(f, 8, h * 0.4, w - 8, h * 0.4, 6, C.oak, { z = 2 })
		end
		-- walls in ink; the next room is only pencilled
		local c, t = if lit or st == "building" then INK elseif st == "next" then C.inkRed else Theme.hex("#8b7a62"), if st == "next" then 4 elseif st == "later" then 3 else 6
		local draw = if st == "next" then Theme.dashes else line
		for _, l in { { x, y, x + w, y }, { x, y + h, x + w, y + h }, { x, y, x, y + h }, { x + w, y, x + w, y + h } } do draw(house, l[1], l[2], l[3], l[4], t, c, { z = 5 }) end
		if q[5] then for _, sd in { -1, 1 } do draw(house, x + w / 2 + sd * (w / 2 + 12), y + 3, x + w / 2, y - q[5], t + 1, c, { z = 5, round = true }) end end
		return f, n
	end
	local why -- the strip under the house
	local function drawHouse()
		Theme.clear(house)
		buttons = {}
		box(house, 20, 468, 890, 5, { color = INK, z = 4 }) -- the pavement
		-- a roof for the rooms that have nothing above them yet
		local s = D().stage or 1
		if s < 5 then for _, sd in { -1, 1 } do line(house, 395 + sd * 147, 321, 395, 236, 7, INK, { z = 6, round = true }) end end
		if s >= 3 and s < 6 then for _, sd in { -1, 1 } do line(house, 695 + sd * 177, 321, 695, 262, 7, INK, { z = 6, round = true }) end end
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
			if id == "hall" and known then box(b, 78, 10, q[3] - 156, 34, { color = C.glass, z = 9 }) end -- its bookcases leave no bare wall for a name
			box(b, 0, 2, q[3], 40, { color = C.glassLow, trans = 0.35, z = 8 })
			text(b, if known then Growth.rooms[n].name else "?", 8, if id == "vault" then 4 else 8, q[3] - 16, 34, { font = F.handBold, size = 27, color = if st == "later" then C.inkFaint elseif st == "next" then C.inkRed else INK, align = "c", v = "m", scaled = true, min = 18, z = 3 })
			buttons[n] = b
		end
		if s <= Growth.STREET then text(house, "Ours, one day. Boarded up for fifteen years.", 120, 612, 700, 40, { font = F.hand, size = 32, color = C.inkSoft, align = "c", v = "m", scaled = true }) end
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
				text(row, if tab == "store" then `{Draw.mat(u.mat).desc or ""}` elseif later then `Once {string.gsub(Growth.rooms[u.stage].name, "^The ", "the ")} is open` else u.desc, tx, 48, 556 - tx + 18, 60, { font = F.body, size = 25, color = C.inkSoft, scaled = true, min = 20, z = 3 })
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
		tabs[q[1]] = Theme.brassButton(list, 36 + (i - 1) * 300, 26, 284, 78, { text = q[2], size = 40, on = function()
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
