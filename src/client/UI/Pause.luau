--!nonstrict
-- THE PAUSE BOARD: "Paused". Owner: front (claimed 28 Dec). Opened by the pad's Menu/View button, P, or the touch button (UI/init.luau); "Settings" on the title opens it too.
-- Left: a stained board with the way back and the plain truth (this is one shared shop, the evening does not stop for anybody). Right: a sheet with four tabs: Controls, Picture, Sound, Buttons.
-- Every line comes from client/Settings.defs, so a new setting shows up here by itself. A change is heard and seen at once. Pad: A on − or +, LB/RB turn the tabs, B leaves.
-- d = { tab = "Controls"|"Picture"|"Sound"|"Buttons" }
local Theme = require("./Theme")
local Doodles = require("./JournalDoodles")
local Touch = require("../Feel/Touch")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local W, H = 1800, 984
local TABS = { "Controls", "Picture", "Sound", "Buttons" }
local lastTab = "Controls"
local ONLY = { padSens = "gamepad", mouseSens = "keyboard", touchSens = "touch", stickSwap = "gamepad", vibration = "gamepad" } -- a phone has no sticks to swap
local HELP = { -- action, what it does here
	{ "Interact", "Use, talk, pick up" }, { "Cast", "Tap: light. Hold: heavy. At the bench: the tool" }, { "Ward", "Block; in the last moment it goes back" }, { "Dodge", "Step aside" },
	{ "Sprint", "Run" }, { "Next", "Next wand" }, { "Journal", "Open the journal" }, { "Map", "Open the map" }, { "Flick", "Toss your wand. Press again on the catch" }, { "Inspect", "Hold your wand up and turn it" },
}
-- the pad itself, cut in gold (tools/place_look.mjs models it and prints these spots): where each button is on it, and where its words stand. side -1 left, 1 right, 0 over the top
local PAD = {
	{ "Ward", 0.239, 0.175, -1, 1 }, { "Sprint", 0.241, 0.245, -1, 2 }, { "Stick", 0.223, 0.413, -1, 3 }, { "Map", 0.352, 0.500, -1, 4 }, { "Flick", 0.396, 0.554, -1, 5 },
	{ "Interact", 0.704, 0.412, 0 },
	{ "Cast", 0.761, 0.175, 1, 1 }, { "Next", 0.759, 0.245, 1, 2 }, { "Journal", 0.773, 0.344, 1, 3 }, { "Dodge", 0.841, 0.412, 1, 4 }, { "Inspect", 0.648, 0.557, 1, 5 },
}
-- where each one's words stand round the drawn phone: "l"/"r" a side and the height in the drawing, "t" over the top, "b" under it
local PHONE = {
	{ "Pause", "r", 40, "Stop here, settings" }, { "Journal", "r", 182, "Open the journal" }, { "Jump", "r", 316, "Jump" }, { "Cast", "r", 462, "Tap: light. Hold: heavy. At the bench: the tool" },
	{ "Flick", "l", 268, "Toss your wand, again to catch" }, { "Map", "l", 182, "Open the map" }, { "Next", "t", -1, "Next wand" }, { "Inspect", "t", 1, "Look at your wand" }, { "Dodge", "b", -1, "Step aside" }, { "Ward", "b", 1, "Raise a ward" },
}
return function(ui, d)
	d = d or {}
	local Settings = require("../Settings")
	local root = Theme.stage(ui.canvas, W, H, { name = "Pause", pad = 16 })
	local p = { root = root, style = "rise", dim = 0.35, openSound = "paper" }
	local function D() return ui.data or {} end
	-- ── the board ────────────────────────────────────────────────────────────
	local board = Theme.glass(root, 0, 60, 520, 864, {})
	text(board, "Paused", 30, 40, 460, 96, { font = F.title, size = 76, color = C.cream, align = "c", v = "m", scaled = true, z = 5 })
	Theme.rule(board, 90, 140, 340, C.gilt, { z = 5 })
	local note = text(board, "", 50, 150, 420, 190, { font = F.hand, size = 34, color = C.honey, align = "c", v = "m", wrap = true, scaled = true, min = 24, z = 5, name = "Note" })
	local back = Theme.brassButton(board, 60, 372, 400, 104, { text = "Back to it", color = "green", size = 46, on = function() ui.close() end })
	back.Name = "Resume"
	local reset
	local sure = false
	reset = Theme.brassButton(board, 60, 500, 400, 84, { text = "Settings as new", size = 34, on = function()
		if not sure then -- asked twice, because it cannot be undone
			sure = true
			Theme.label(reset).Text = "Sure? Press again"
			return
		end
		sure = false
		Theme.label(reset).Text = "Settings as new"
		Settings.reset()
	end })
	reset.Name = "Reset"
	text(board, "To leave the shop, open the Roblox menu. Settings are kept until you go.", 50, 660, 420, 150, { font = F.hand, size = 29, color = C.honey, align = "c", v = "m", wrap = true, scaled = true, min = 24, z = 5 })
	local function drawNote()
		local n = 0
		for _ in D().players or {} do n += 1 end
		note.Text = if D().phase == "Title" or not D().phase then "Make yourself comfortable first."
			elseif n > 1 then "The others carry on without you. So does everything else."
			else "The evening does not wait. Nothing here stops the clock."
	end
	drawNote()
	-- ── the sheet ───────────────────────────────────────────────────────────
	local page = Theme.slate(root, 560, 96, 1190, 860, { seed = 23 })
	local tab = table.find(TABS, d.tab) and d.tab or lastTab
	local tabs, redraw, body = {}, {}, nil
	local function row(def, y)
		local r = box(body, 0, y, 1090, 82, { trans = 1, name = "Row_" .. def.key })
		box(r, 0, 80, 1090, 2, { color = C.gilt, trans = 0.75 })
		text(r, def.label, 6, 6, 474, 68, { font = F.body, size = 34, color = C.ink, v = "m", scaled = true, min = 24 })
		if def.kind == "toggle" then
			local b
			local function show() Theme.label(b).Text = if Settings.get(def.key) then "Yes" else "No" end
			b = Theme.brassButton(r, 752, 3, 200, 74, { text = "", size = 34, reach = 15, sound = "press", on = function() Settings.set(def.key, not Settings.get(def.key)) end })
			b.Name = "Toggle_" .. def.key
			redraw[def.key] = show
			show()
			return
		end
		local lo, hi, step = def.min or 0, def.max or 1, def.step or 0.1
		local set = Theme.meter(r, 602, 23, 238, 36, {})
		local value = text(r, "", 960, 6, 124, 68, { font = F.bold, size = 32, color = C.ink, align = "r", v = "m", scaled = true, min = 22, name = "Value" })
		local less, more
		local function nudge(k)
			local jump = math.max(step, (hi - lo) / 20) -- never more than twenty presses from end to end
			Settings.set(def.key, Settings.get(def.key) + k * jump)
		end
		less = Theme.brassButton(r, 490, 3, 100, 74, { text = "", reach = 15, sound = "press", on = function() nudge(-1) end })
		more = Theme.brassButton(r, 852, 3, 100, 74, { text = "", reach = 15, sound = "press", on = function() nudge(1) end })
		less.Name, more.Name = "Less_" .. def.key, "More_" .. def.key
		for _, b in { less, more } do -- the signs are drawn: a letter this small would vanish on a phone
			box(b, 34, 33, 32, 8, { color = C.cream, corner = 4, z = 8, name = "Sign" })
			if b == more then box(b, 46, 21, 8, 32, { color = C.cream, corner = 4, z = 8, name = "Sign" }) end
		end
		local first = true
		local function show()
			local v = Settings.get(def.key)
			set((v - lo) / (hi - lo), first)
			first = false
			value.Text = if def.show then def.show(v) else tostring(v)
		end
		redraw[def.key] = show
		show()
	end
	local function draw()
		if body then body:Destroy() end
		table.clear(redraw)
		body = box(page, 50, 150, 1090, 680, { trans = 1, name = "Body" })
		for k, b in tabs do Theme.label(b).TextColor3 = if k == tab then C.brassLight else C.mist end
		if tab == "Buttons" and Theme.device() == "gamepad" then
			local px, py, size = 275, 86, 540
			local pic = Doodles.engrave(body, Doodles.faces.pad, px, py, size, Theme.shade(C.brass, 0.62))
			pic.ZIndex = 2
			local words = {}
			for _, h in HELP do words[h[1]] = h[2] end
			words.Stick = if Settings.get("stickSwap") then "Look about" else "Walk"
			words.Flick = "Toss your wand, again to catch"
			for _, q in PAD do
				local sx, sy = px + q[2] * size, py + q[3] * size
				local say, side = words[q[1]], q[4]
				local lx, ly -- where the line ends
				if side == 0 then
					lx, ly = sx, 66
					Theme.glyph(body, q[1], sx - 190, 34, 60, { z = 6 })
					text(body, say, sx - 150, 4, 270, 60, { font = F.body, size = 30, color = C.ink, v = "m", scaled = true, min = 22 })
				else
					ly = 48 + (q[5] - 1) * 122
					lx = if side < 0 then 246 else 844
					Theme.glyph(body, q[1], if side < 0 then 214 else 876, ly, 60, { z = 6 })
					text(body, say, if side < 0 then 0 else 916, ly - 56, if side < 0 then 174 else 174, 112, { font = F.body, size = 29, color = C.ink, align = if side < 0 then "r" else "l", v = "m", wrap = true, scaled = true, min = 25 })
				end
				-- out from the button, then level to the words
				local kx = if side == 0 then lx else lx - side * math.min(70, math.abs(lx - sx) * 0.4)
				if side == 0 then
					Theme.line(body, sx, sy, sx, ly, 3, C.lantern)
				else
					Theme.line(body, sx, sy, kx, ly, 3, C.lantern)
					Theme.line(body, kx, ly, lx, ly, 3, C.lantern)
				end
				box(body, sx, sy, 13, 13, { color = C.lantern, corner = 0.5, anchor = { 0.5, 0.5 }, z = 5, stroke = 3, strokeColor = C.glassLow, name = "Spot" })
			end
			return
		end
		if tab == "Buttons" and Theme.device() == "touch" then -- a phone held sideways, cut short in the middle: the thumb buttons where they really are
			local k, top, tall = 1.3, 84, 507
			local lx, lw, rx, rw = 232, 262, 516, 332 -- the two pieces
			for i, q in { { lx, lw, 0 }, { rx, rw, -60 } } do
				local piece = box(body, q[1], top, q[2], tall, { trans = 1, clip = true, z = 2, name = "Phone" })
				local glass = box(piece, q[3] + 5, 5, q[2] + 50, tall - 10, { grad = { Theme.hex("#33405a"), Theme.hex("#1b2030"), Theme.hex("#0f1119") }, gradRot = 70, corner = 44, stroke = 5, strokeColor = C.brass, name = "Glass" })
				box(glass, 14, 14, q[2] + 22, tall - 38, { trans = 1, corner = 34, stroke = 1.5, strokeColor = C.brassLight, strokeTrans = 0.72 })
			end
			for i = -1, 1 do box(body, 505, top + tall / 2 + i * 20, 7, 7, { color = C.brass, corner = 0.5, anchor = { 0.5, 0.5 }, z = 3 }) end
			local function at(p) return rx + rw - p.x * k - 6, top + tall - p.y * k end
			local function say(words, x, y, w, h, align, name)
				text(body, words, x, y, w, h, { font = F.body, size = 32, color = C.ink, align = align, v = "m", wrap = true, scaled = true, min = 26, name = name })
			end
			local function go(...) -- a line through these points, ending in a dot
				local q = { ... }
				for i = 1, #q - 3, 2 do Theme.line(body, q[i], q[i + 1], q[i + 2], q[i + 3], 3, C.lantern, { z = 4 }) end
				box(body, q[#q - 1], q[#q], 11, 11, { color = C.lantern, corner = 0.5, anchor = { 0.5, 0.5 }, z = 9, name = "Spot" })
			end
			-- the lines first, so that a disc covers where its own begins
			for _, q in PHONE do
				local x, y = at(Touch.PLACE[q[1]])
				local side, n, words = q[2], q[3], q[4]
				if side == "r" then
					go(x, y, 846, top + n, 866, top + n)
					say(words, 884, top + n - 62, 206, 124, "l", "Say_" .. q[1])
				elseif side == "l" then
					go(x, y, 540, top + n - 60, 214, top + n - 60)
					say(words, 0, top + n - 122, 200, 124, "r", "Say_" .. q[1])
				elseif side == "t" then
					go(x, y, x, 62)
					say(words, if n < 0 then x - 316 else x + 14, 6, 300, 56, if n < 0 then "r" else "l", "Say_" .. q[1])
				elseif q[1] == "Dodge" then -- round the ward, down the cut
					go(x, y, 505, y, 505, top + tall + 24)
					say(words, 190, top + tall + 14, 300, 56, "r", "Say_" .. q[1])
				else
					go(x, y, x, top + tall + 24)
					say(words, x + 16, top + tall + 14, 300, 56, "l", "Say_" .. q[1])
				end
			end
			for a, p in Touch.PLACE do
				local x, y = at(p)
				local d, tone = p.d * k * 0.96, Theme.hex(p.tone)
				local f = box(body, x, y, d, d, { anchor = { 0.5, 0.5 }, grad = { Theme.shade(tone, 1.5), tone, Theme.shade(tone, 0.5) }, gradRot = 70, corner = 0.5, stroke = 3, strokeColor = C.gilt, z = 6, name = "Disc" })
				if a == "Pause" then for i = -1, 1 do box(f, d / 2, d * (0.5 + i * 0.16), d * 0.42, 5, { color = C.paperLight, corner = 0.5, anchor = { 0.5, 0.5 }, z = 7 }) end
				else text(f, p.text, 1, 0, d - 2, d, { font = F.head, size = math.max(25, d * 0.38), color = C.paperLight, align = "c", v = "m", scaled = true, min = 22, z = 7 }) end
			end
			-- the stick, and a thing to tap
			local sx, sy, sd = lx + 104 * k + 6, top + tall - 104 * k, 124 * k
			go(sx, sy, 214, sy)
			say("Walk. Push to the edge to run", 0, sy - 62, 200, 124, "r", "Say_Stick")
			local ring = box(body, sx, sy, sd, sd, { anchor = { 0.5, 0.5 }, color = C.glassLow, corner = 0.5, stroke = 4, strokeColor = C.brass, z = 6, name = "Disc" })
			box(ring, sd / 2, sd / 2, sd * 0.44, sd * 0.44, { anchor = { 0.5, 0.5 }, grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 60, corner = 0.5, stroke = 2, strokeColor = Theme.hex("#3a2107"), z = 7 })
			local gx, gy = lx + 150, top + 70
			go(gx, gy, 214, gy)
			say("Tap a thing to use it", 0, gy - 62, 200, 124, "r", "Say_Tap")
			for i, d in { 84, 52, 22 } do box(body, gx, gy, d, d, { anchor = { 0.5, 0.5 }, color = if i == 3 then C.lantern else C.glassLow, trans = if i == 3 then 0 else 0.4, corner = 0.5, stroke = 3, strokeColor = C.lantern, strokeTrans = if i == 1 then 0.6 else 0.15, z = 6 + i }) end
			return
		end
		if tab == "Buttons" then
			for i, h in HELP do
				local x, y = ((i - 1) % 2) * 550, math.floor((i - 1) / 2) * 132 + 6
				Theme.glyph(body, h[1], x + 60, y + 60, 84, { z = 5 })
				text(body, h[2], x + 130, y + 10, 400, 100, { font = F.body, size = 32, color = C.ink, v = "m", wrap = true, scaled = true, min = 22 })
			end
			return
		end
		local y, n = 0, 0
		for _, def in Settings.defs do if def.group == tab and (not ONLY[def.key] or ONLY[def.key] == Theme.device()) then n += 1 end end
		local pitch = if Theme.device() == "touch" then math.clamp(680 / math.max(n, 1), 90, 106) else 90 -- room for a thumb between the lines
		for _, def in Settings.defs do
			if def.group == tab and (not ONLY[def.key] or ONLY[def.key] == Theme.device()) then
				row(def, y)
				y += pitch
			end
		end
	end
	local function open(name)
		if name == tab then return end
		tab, lastTab = name, name
		Theme.sound("paper", { vol = 0.6 })
		draw()
	end
	for i, name in TABS do
		local b = Theme.brassButton(page, 50 + (i - 1) * 276, 40, 260, 78, { text = name, size = 36, reach = 14, sound = false, on = function() open(name) end })
		b.Name = "Tab_" .. name
		tabs[name] = b
	end
	draw()
	Theme.closeButton(root, 1766, 60, function() ui.close() end)
	ui.bin:add(Settings.changed:Connect(function(key)
		if redraw[key] then redraw[key]() end
	end))
	ui.bin:add(Theme.onDevice(function() -- picked up a pad: show the pad's lines
		draw()
	end))
	function p.action(a)
		if a ~= "Next" and a ~= "Prev" then return end
		open(TABS[(table.find(TABS, tab) - 1 + (if a == "Next" then 1 else -1)) % #TABS + 1])
		local gs = game:GetService("GuiService")
		if Theme.device() == "gamepad" then gs.SelectedObject = tabs[tab] end
	end
	function p.update(patch)
		if patch.players or patch.phase then drawNote() end
	end
	function p.reopen(x) if table.find(TABS, x.tab) then open(x.tab) end end
	p.first = back
	return p
end
