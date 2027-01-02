--!nonstrict
-- The map: one sheet of parchment, drawn by hand (tools/map_draw.py), with our pins in it. Owner: nights. Opens with M, the pad's up arrow, the Map button under a thumb (UI/init). d = { at = place id }?
-- What nobody has told us of yet lies under fog. Places we have stood in have their name in ink; places we have only heard of, in pencil with a question mark. What we know: Shared/WorldMap. Reads State, sends nothing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local WM = require(Shared.WorldMap)
local Makers = require(Shared.DayMakers)
local Theme = require("./Theme")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local INK, PENCIL, FOG = Theme.hex("#2c1a14"), Theme.hex("#6a5138"), Theme.hex("#dcc9a0")
local W, H = 1800, 980
local MW, MH = 1330, 914 -- the sheet on the desk
local fogGone = {} -- what had already cleared when the map was last open: the rest clears before your eyes

local function areaOf(pos) -- which place is this?
	for name in WM.byArea do
		if name ~= "Street" then
			local m = workspace:FindFirstChild(name)
			local mk = m and m:FindFirstChild("Markers")
			local a = mk and (mk:FindFirstChild("Arrive1") or mk:FindFirstChild("Cart"))
			if a then
				local q = pos - a.Position
				if math.abs(q.X) < 420 and math.abs(q.Z) < 420 then return name, q.X, q.Z end
			end
		end
	end
	if math.abs(pos.X) < 260 and math.abs(pos.Z) < 260 then return "Street", pos.X, pos.Z end
	return nil
end

return function(ui, d)
	d = d or {}
	local root = Theme.stage(ui.canvas, W, H, { name = "Map", pad = 14 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.6, openSound = "page" }
	local function D() return ui.data or {} end
	local touch = Theme.device() == "touch"
	-- ── the sheet ────────────────────────────────────────────────────────────
	Theme.shadow(root, 16, 34, MW, MH, 14, 0)
	local sheet = box(root, 16, 34, MW, MH, { color = Theme.hex("#cfb888"), name = "Sheet", z = 1, clip = true, corner = 4 })
	local pic = Theme.picture(sheet, "world_map", 0, 0, MW, MH, { z = 1, name = "Drawing" })
	if not pic then -- the picture has not come (or is not up yet): the roads at least, so that the pins make sense
		for _, q in { { "road", "lane" }, { "road", "oak" }, { "oak", "wood" }, { "oak", "glade" }, { "road", "cliffs" }, { "lane", "bridge" }, { "bridge", "dragon" }, { "lane", "church" } } do
			local a, b = WM.byId[q[1]], WM.byId[q[2]]
			Theme.dashes(sheet, a.u * MW, a.v * MH, b.u * MW, b.v * MH, 4, INK, { z = 1, trans = 0.3, dash = 16, gap = 12 })
		end
	end
	local clouds, spots = {}, {}
	local picked = nil
	-- ── the slip beside it ───────────────────────────────────────────────────
	local slip = Theme.parchment(root, 1372, 34, 412, 914, { seed = 77, tone = "cream", rot = 0, z = 1, lift = 6, mug = false })
	local slipBox = box(slip, 0, 0, 412, 914, { name = "SlipBox", z = 3 })
	local function write()
		Theme.clear(slipBox)
		local q = WM.byId[picked or "road"]
		local how = WM.known(q.id, D())
		local title = if how == "fog" then "Nobody has said" else q.name
		text(slipBox, title, 36, 40, 340, 118, { font = F.head, size = 50, color = INK, v = "m", scaled = true, min = 28, z = 3, name = "PlaceName" })
		Theme.rule(slipBox, 36, 164, 340, C.inkFaint)
		text(slipBox, if how == "fog" then "There is something here. Keep the shop open and somebody will mention it." elseif how == "heard" and q.early then q.early else q.text, 36, 180, 340, 210, { font = F.hand, size = 38, color = INK, lh = 1.05, scaled = true, min = 25, z = 3 })
		local log = D().flags and D().flags.missions and D().flags.missions[q.id]
		local note = nil
		if q.id == "road" or q.id == "lane" then note = nil
		elseif how == "heard" then note = "Not been yet. Ask at the night board."
		elseif how == "been" then note = if (log.n or 0) == 0 then "We went. We'll have to go again." elseif log.n == 1 then "We did it once." else `We've done it {log.n} times.` end
		if note then text(slipBox, note, 36, 396, 340, 76, { font = F.handBold, size = 31, color = C.inkRed, scaled = true, min = 22, z = 3 }) end
		-- the thirteen: as they are found, the lamp is lit and the name is written in
		local lit = (D().stage or 1) >= 2
		if lit then
			local m = D().flags and D().flags.makers or {}
			text(slipBox, "The dead shops", 36, 486, 340, 44, { font = F.head, size = 36, color = INK, v = "m", z = 3 })
			text(slipBox, `{Makers.lit(D().flags)} of 13 lamps lit`, 36, 528, 340, 34, { font = F.italic, size = 27, color = C.inkSoft, v = "m", z = 3 })
			for i, e in Makers.LIST do
				local x, y = 30 + (i - 1) % 2 * 186, 570 + (i - 1) // 2 * 45
				local on = m["m" .. i] ~= nil
				if on then box(slipBox, x - 5, y + 7, 28, 28, { color = C.lantern, trans = 0.6, corner = 0.5, z = 2 }) end
				box(slipBox, x, y + 12, 18, 18, { color = if on then C.lantern else Theme.hex("#8d7a5c"), corner = 0.5, stroke = 2, strokeColor = INK, z = 3, trans = if on then 0 else 0.6 })
				text(slipBox, if on then e.sign else "?", x + 28, y, 144, 42, { font = F.hand, size = 27, color = if on then INK else C.inkFaint, v = "m", scaled = true, min = 15, z = 3, name = "Maker" .. i })
			end
		end
	end
	-- ── the places ───────────────────────────────────────────────────────────
	local function pick(id, quiet)
		if picked == id and quiet then return end
		picked = id
		for k, s in spots do s.ring.Visible = k == id end
		write()
		if not quiet then Theme.sound("quill", { vol = 0.35 }) end
	end
	local function fogOver(q, fading)
		local r = Theme.rng(#q.id * 31 + math.floor(q.u * 1000))
		local id = Theme.image("map_fog")
		for i, o in { { 0, -12, 330 }, { -96, 26, 250 }, { 92, 34, 260 } } do
			local w, x, y = o[3] * r(0.95, 1.08), q.u * MW + o[1], q.v * MH + o[2]
			local c
			if id then
				c = Theme.new("ImageLabel", { Name = "Fog", Image = id, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, w * 0.75), ZIndex = 4, Parent = sheet })
			else c = box(sheet, x, y, w * 0.7, w * 0.5, { anchor = { 0.5, 0.5 }, color = FOG, trans = 0.06, corner = 0.5, z = 4, name = "Fog" }) end
			if fading then
				Theme.tween(c, 2.4 + i * 0.3, if id then { ImageTransparency = 1, Position = UDim2.fromOffset(x + (i - 2) * 120, y - 40) } else { BackgroundTransparency = 1 }, nil, nil, 0.6)
				task.delay(4.6, function() if c.Parent then c:Destroy() end end)
			else table.insert(clouds, { i = c, x = x, y = y, k = r(0, 6), w = r(4, 9) }) end
		end
	end
	local function draw()
		local before = next(fogGone) ~= nil -- the map has been open before: what has come out of the fog since then does so now
		for _, s in spots do s.b:Destroy() end
		for _, c in clouds do c.i:Destroy() end
		table.clear(spots)
		table.clear(clouds)
		for i, q in WM.LIST do
			local how = WM.known(q.id, D())
			if how == "fog" then fogOver(q, false)
			elseif not fogGone[q.id] then
				if before then fogOver(q, true) end
				fogGone[q.id] = true
			end
			local x, y = q.u * MW, q.v * MH
			local b = Theme.button(sheet, x - 80, y - 80, 160, 150, { name = "Place_" .. q.id, z = 6, on = function() pick(q.id) end })
			local ring = box(b, 80, 76, 138, 118, { anchor = { 0.5, 0.5 }, corner = 0.5, trans = 1, stroke = 4, strokeColor = C.inkRed, strokeTrans = 0.15, z = 6, name = "Ring" })
			ring.Visible = false
			if how ~= "fog" then
				local name = if how == "been" then q.name else q.name .. "?"
				local size = if touch then 38 else 33
				local w = 320
				-- its name, with a breath of bare paper behind it so that trees do not grow through the letters
				local side = (q.side or 0) * 1.3
				box(b, 80 + side, 76 + q.below * 1.3 + 4, math.min(w, #name * size * 0.44 + 14), size + 4, { anchor = { 0.5, 0 }, color = Theme.hex("#d6c194"), trans = 0.28, corner = 10, z = 5 })
				text(b, name, 80 + side - w / 2, 76 + q.below * 1.3, w, size + 12, { font = F.handBold, size = size, color = if how == "been" then INK else PENCIL, align = "c", v = "m", scaled = true, min = 22, z = 6, name = "Name" })
			end
			spots[q.id] = { b = b, ring = ring, how = how }
		end
	end
	draw()
	-- ── where we stand ───────────────────────────────────────────────────────
	local pins = {}
	local clock, due = 0, 0
	local function standing()
		local list = Players:GetPlayers()
		table.sort(list, function(a, b) return a.UserId < b.UserId end)
		local mine = nil
		local live = {}
		for i, pl in list do
			local ch = pl.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			local area, x, z = nil, 0, 0
			if r then area, x, z = areaOf(r.Position) end
			local u, v, q = nil, nil, nil
			if area then u, v, q = WM.where(area, x, z) end
			if u then
				live[pl] = true
				local me = pl == Players.LocalPlayer
				local pin = pins[pl]
				if not pin then
					local f = box(sheet, 0, 0, 2, 2, { z = 8, name = if me then "Me" else "Pin" })
					local col = (Theme.ink :: any)[(i - 1) % 4 + 1]
					line(f, 0, 0, 0, -34, 4, Theme.hex("#4a4038"), { z = 8, round = true })
					box(f, 0, -44, 30, 30, { anchor = { 0.5, 0.5 }, grad = { Theme.shade(col, 1.5), col, Theme.shade(col, 0.55) }, gradRot = 60, corner = 0.5, stroke = 2, strokeColor = Theme.shade(col, 0.35), z = 9, name = "Head" })
					box(f, -5, -49, 8, 8, { anchor = { 0.5, 0.5 }, color = C.white, trans = 0.35, corner = 0.5, z = 10 })
					local tag = text(f, if me then "You are here" else pl.DisplayName, -110, -98, 220, 36, { font = F.handBold, size = if touch then 34 else 29, color = C.inkRed, align = "c", v = "m", scaled = true, min = 20, z = 10 })
					pin = { f = f, tag = tag }
					pins[pl] = pin
				end
				pin.f.Position = UDim2.fromOffset(u * MW + (i - 1) * 14, v * MH - 2)
				if me then mine = q.id end
			end
		end
		for pl, pin in pins do if not live[pl] then pin.f:Destroy() pins[pl] = nil end end
		return mine
	end
	local here = standing()
	pick(if WM.byId[d.at or ""] then d.at else here or "road", true)
	local con = RunService.RenderStepped:Connect(function(dt)
		clock += dt
		due -= dt
		if due <= 0 then
			due = 0.4
			standing()
		end
		if not Theme.calm then for _, c in clouds do c.i.Position = UDim2.fromOffset(c.x + math.sin(clock * 0.22 + c.k) * c.w, c.y + math.cos(clock * 0.17 + c.k) * c.w * 0.4) end end
		local me = pins[Players.LocalPlayer]
		local head = me and me.f:FindFirstChild("Head")
		if head then head.Position = UDim2.fromOffset(0, -44 - math.abs(math.sin(clock * 2.6)) * (if Theme.calm then 0 else 7)) end
	end)
	ui.bin:add(con)
	Theme.closeButton(root, 1752, 30, function() ui.close() end)
	p.first = spots[picked].b
	-- LB and RB (Q and E) go round the places, in the order one comes to them
	function p.action(a)
		if a ~= "Next" and a ~= "Prev" then return end
		local at = 1
		for i, q in WM.LIST do if q.id == picked then at = i end end
		pick(WM.LIST[(at - 1 + (if a == "Next" then 1 else -1)) % #WM.LIST + 1].id)
		local gs = game:GetService("GuiService")
		if gs.SelectedObject and gs.SelectedObject:IsDescendantOf(root) then gs.SelectedObject = spots[picked].b end
	end
	function p.update(patch)
		if not patch or not (patch.flags or patch.stage) then return end
		local stale = false
		for id, s in spots do if WM.known(id, D()) ~= s.how then stale = true end end
		if stale then
			draw()
			if spots[picked] then spots[picked].ring.Visible = true end
		end
		write()
	end
	return p
end
