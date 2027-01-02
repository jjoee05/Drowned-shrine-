--!nonstrict
-- The map: one sheet of parchment, drawn by hand (tools/map_draw.py), with our pins in it. Owner: nights. Opens with M, the pad's up arrow, the Map button under a thumb (UI/init). d = { at = place id }?
-- What nobody has told us of yet lies under fog. Places we have stood in have their name in ink; places we have only heard of, in pencil with a question mark. What we know: Shared/WorldMap. Reads State; "Walk there" sends Stroll (server/Stroll). d.go = opened at a signpost: one may set out.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local WM = require(Shared.WorldMap)
local Makers = require(Shared.DayMakers)
local Road = require(Shared.Road)
local Theme = require("./Theme")
local C, F, box, text, line = Theme.C, Theme.F, Theme.box, Theme.text, Theme.line
local INK, PENCIL, FOG = Theme.hex("#2c1a14"), Theme.hex("#6a5138"), Theme.hex("#5c4c3e")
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
	local goBtn = nil
	local function out() -- am I on a walk just now? → the place
		local mine_ = (D().players or {})[tostring(Players.LocalPlayer.UserId)]
		local q = mine_ and type(mine_.where) == "string" and WM.byArea[mine_.where]
		return if q and q.id ~= "road" and q.id ~= "lane" and D().phase ~= "Night" and not D().mission then q else nil
	end
	local function company() -- somebody else is in the shop
		local me = tostring(Players.LocalPlayer.UserId)
		for uid, o in D().players or {} do if uid ~= me and o.where == "Shop" then return true end end
		return false
	end
	if Players.LocalPlayer:GetAttribute("TourOK") == true and D().phase ~= "Hall" then -- the owner's second way into his test hall (Jamie, 2 Jan 16:02: he could not find the first). Nobody else sees it; the server asks again who he is
		local sure = 0
		local b
		b = Theme.brassButton(sheet, 34, MH - 128, 430, 96, { text = "Test the Guild Hall", size = 42, name = "TestHall", z = 20, on = function()
			if os.clock() - sure > 4 or os.clock() - sure < 0.35 then -- one stray tap never takes him anywhere (Jamie, 2 Jan 16:29): it asks, and the yes is a second tap that is not a double one
				if os.clock() - sure > 4 then sure = os.clock() end
				Theme.label(b).Text = "Tap again to go"
				task.delay(4, function() if b.Parent then Theme.label(b).Text = "Test the Guild Hall" end end)
				return
			end
			ui.send("Tour", "hall")
			ui.close()
		end })
	end
	local function write()
		Theme.clear(slipBox)
		goBtn = nil
		local q = WM.byId[picked or "road"]
		local how = WM.known(q.id, D())
		text(slipBox, if how == "fog" then "Nobody has said" else q.name, 34, 36, 344, 112, { font = F.head, size = 50, color = INK, v = "m", scaled = true, min = 28, z = 3, name = "PlaceName" })
		Theme.rule(slipBox, 36, 152, 340, C.inkFaint)
		local say = if how == "fog" then "There is something here. Keep selling, and somebody will mention it." elseif how == "heard" and q.early then q.early elseif q.after and ((((D().flags or {}).missions or {})[q.id] or {}).n or 0) > 0 then (if q.wronged and ((D().flags or {}).allies or {})[q.who] == "wronged" then q.wronged else q.after) else q.text
		if q.id == "lane" and how == "been" then
			-- the thirteen: as they are found, the lamp is lit and the name is written in. One column, as big as the slip allows
			text(slipBox, `The dead shops: {Makers.lit(D().flags)} of 13 lamps lit`, 34, 160, 344, 76, { font = F.hand, size = 35, color = C.inkRed, v = "m", scaled = true, min = 24, z = 3 })
			local m = D().flags and D().flags.makers or {}
			local lit = false -- THE LAMPLIGHTER, carried by anybody: what hangs under each sign that is still dark
			for _, q in D().players or {} do local w = q.wandId and D().wands and D().wands[q.wandId] if w and w.pattern == "lamp" then lit = true end end
			for i, e in Makers.LIST do
				local y = 240 + (i - 1) * 50
				local on = m["m" .. i] ~= nil
				if on then box(slipBox, 32, y + 7, 36, 36, { color = C.lantern, trans = 0.6, corner = 0.5, z = 2 }) end
				box(slipBox, 38, y + 13, 24, 24, { color = if on then C.lantern else Theme.hex("#8d7a5c"), corner = 0.5, stroke = 2, strokeColor = INK, z = 3, trans = if on then 0 else 0.6 })
				text(slipBox, if on then e.sign elseif lit then e.left .. "?" else "?", 84, y, 294, 50, { font = F.hand, size = 42, color = if on then INK else C.inkFaint, v = "m", scaled = true, min = 30, z = 3, name = "Maker" .. i })
			end
			return
		end
		text(slipBox, say, 34, 168, 344, 200, { font = F.hand, size = 40, color = INK, lh = 1.05, scaled = true, min = 27, z = 3, name = "Says" })
		local grows, more = Road.words(D().flags and D().flags.road, D().stage)
		if q.id == "road" and grows then -- Shared/Road: what it grows more of than other people's
			text(slipBox, "What it grows", 34, 384, 344, 42, { font = F.head, size = 35, color = C.inkSoft, v = "m", z = 3 })
			text(slipBox, `More {grows} than other roads{if more then ", and something rarer we have yet to find" else ""}. What we lack, a friend's road may have.`, 34, 426, 344, 236, { font = F.hand, size = 37, color = INK, lh = 1.05, scaled = true, min = 26, z = 3, name = "Grows" })
		end
		if how ~= "fog" and q.way then
			text(slipBox, "The way", 34, 384, 344, 42, { font = F.head, size = 35, color = C.inkSoft, v = "m", z = 3 })
			text(slipBox, q.way, 34, 426, 344, 176, { font = F.hand, size = 37, color = INK, lh = 1.05, scaled = true, min = 26, z = 3, name = "Way" })
		end
		local log = D().flags and D().flags.missions and D().flags.missions[q.id]
		if log and how == "been" then
			text(slipBox, if (log.n or 0) == 0 then "We went. We'll have to go again." elseif log.n == 1 then "We did it once." else `We've done it {log.n} times.`, 34, 610, 344, 50, { font = F.italic, size = 31, color = C.inkSoft, v = "m", scaled = true, min = 22, z = 3 })
		end
		-- may one go there now, and how
		local there = out()
		local function go(words, id)
			goBtn = Theme.brassButton(slipBox, 34, 770, 344, 104, { text = words, color = "green", size = 42, name = "Go", on = function()
				ui.send("Stroll", id)
				ui.close()
			end })
		end
		if there and (q.id == "road" or q.id == "lane" or q.id == there.id) then
			text(slipBox, if q.id == there.id then "You are here." else "Home.", 34, 672, 344, 84, { font = F.handBold, size = 35, color = C.inkRed, v = "m", scaled = true, min = 24, z = 3, name = "Open" })
			go("Walk home", "home")
		elseif q.id ~= "road" and q.id ~= "lane" then
			local ok, why = WM.can(q.id, D(), company())
			if ok and not (d.go or there) and q.id ~= "hall" then ok, why = false, if (D().stage or 1) >= 2 then "You can walk there. Start at the signpost in the Lane." else "You can walk there. Start at the signpost on the road." end
			text(slipBox, if ok then "The way is open." else why, 34, 664, 344, if ok then 90 else 150, { font = F.handBold, size = 35, color = if ok then Theme.hex("#3f6b3a") else C.inkRed, v = "m", scaled = true, min = 24, z = 3, name = "Open" })
			if ok then go(if q.id == "hall" then "Take the carriage" else "Walk there", q.id) end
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
	local function fogOver(q, fading, thin) -- thin: we have heard of it, and see it as through breath on a window
		local r = Theme.rng(#q.id * 31 + math.floor(q.u * 1000))
		local id = Theme.image("map_fog")
		local w, x, y, t = (if thin then 300 else 400) * r(0.95, 1.08), q.u * MW, q.v * MH - 6, if thin then 0.62 else 0.03
		local c
		if id then
			c = Theme.new("ImageLabel", { Name = if thin then "Haze" else "Fog", Image = id, ImageTransparency = t, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, w * 0.75), Rotation = r(-14, 14), ZIndex = 4, Parent = sheet })
		else c = box(sheet, x, y, w * 0.7, w * 0.5, { anchor = { 0.5, 0.5 }, color = FOG, trans = math.max(0.1, t), corner = 0.5, z = 4, name = if thin then "Haze" else "Fog" }) end
		if fading then
			Theme.tween(c, 2.8, if id then { ImageTransparency = 1, Size = UDim2.fromOffset(w * 1.25, w * 0.94) } else { BackgroundTransparency = 1 }, nil, nil, 0.6)
			task.delay(3.9, function() if c.Parent then c:Destroy() end end)
		else table.insert(clouds, { i = c, x = x, y = y, k = r(0, 6), w = r(3, 7) }) end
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
			if how == "heard" and q.id ~= "lane" and q.id ~= "hall" then fogOver(q, false, true) end
			local x, y = q.u * MW, q.v * MH
			local b = Theme.button(sheet, x - 80, y - 80, 160, 150, { name = "Place_" .. q.id, z = 6, on = function() pick(q.id) end })
			local ring = box(b, 80, 76, 138, 118, { anchor = { 0.5, 0.5 }, corner = 0.5, trans = 1, stroke = 4, strokeColor = C.inkRed, strokeTrans = 0.15, z = 6, name = "Ring" })
			ring.Visible = false
			if how ~= "fog" then
				local name = if how == "been" then q.name else q.name .. "?"
				local size = if touch then 38 else 33
				local w = 320
				-- its name, with a breath of bare paper behind it so that trees do not grow through the letters
				local side = (if q.id == "lane" then -14 elseif q.id == "hall" then 52 else q.side or 0) * 1.3 -- the Lane and the Hall are neighbours: their names stand apart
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
			if area == "Street" and (D().stage or 1) == 1 then area = "Area_road" end -- with a cart on the road nobody is in town yet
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
					local tag = text(f, if me then "You are here" else pl.DisplayName, if q.id == "road" then -250 else -110, if q.id == "road" then -58 else -98, 220, 36, { font = F.handBold, size = if touch then 34 else 29, color = C.inkRed, align = if q.id == "road" then "r" else "c" -- on the road the oak's name stands over the pin: ours goes beside it
					, v = "m", scaled = true, min = 20, z = 10 })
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
	p.first = goBtn or spots[picked].b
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
		if not patch or not (patch.flags or patch.stage or patch.phase or patch.players) then return end
		local stale = false
		for id, s in spots do if WM.known(id, D()) ~= s.how then stale = true end end
		if stale then
			draw()
			if spots[picked] then spots[picked].ring.Visible = true end
		end
		-- the slip only when what stands on it has changed: the players' list comes ten times a minute, and a pad must not lose its button
		local there = out()
		local now = `{D().phase}{there and there.id}{company()}{D().stage}{patch.flags ~= nil and WM.count(D()) or ""}{Makers.lit(D().flags)}`
		if now == p.was and not stale then return end
		p.was = now
		local gs = game:GetService("GuiService")
		local had = goBtn ~= nil and gs.SelectedObject == goBtn
		write()
		if had then gs.SelectedObject = goBtn or spots[picked].b end
	end
	return p
end
