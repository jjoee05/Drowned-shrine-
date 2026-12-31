--!nonstrict
-- THE PAUSE BOARD: "Paused". Owner: front (claimed 28 Dec). Opened by the pad's Menu/View button, P, or the touch button (UI/init.luau); "Settings" on the title opens it too.
-- Left: a stained board with the way back and the plain truth (this is one shared shop, the evening does not stop for anybody). Right: a sheet with four tabs: Controls, Picture, Sound, Buttons.
-- Every line comes from client/Settings.defs, so a new setting shows up here by itself. A change is heard and seen at once. Pad: A on − or +, LB/RB turn the tabs, B leaves.
-- d = { tab = "Controls"|"Picture"|"Sound"|"Buttons" }
local Theme = require("./Theme")
local Doodles = require("./JournalDoodles")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local W, H = 1800, 984
local TABS = { "Controls", "Picture", "Sound", "Buttons" }
local lastTab = "Controls"
local ONLY = { padSens = "gamepad", mouseSens = "keyboard", touchSens = "touch", stickSwap = "gamepad", vibration = "gamepad" } -- a phone has no sticks to swap
local HELP = { -- action, what it does here
	{ "Interact", "Use, talk, pick up" }, { "Cast", "Cast a spell; work the tool in your hand" }, { "Ward", "Raise a ward" }, { "Dodge", "Step aside" },
	{ "Sprint", "Run" }, { "Next", "Next wand" }, { "Journal", "Open the journal" }, { "Flick", "Toss your wand. Press again on the catch" }, { "Inspect", "Hold your wand up and turn it" },
}
-- the pad itself, cut in gold (tools/place_look.mjs models it and prints these spots): where each button is on it, and where its words stand. side -1 left, 1 right, 0 over the top
local PAD = {
	{ "Ward", 0.239, 0.175, -1, 1 }, { "Sprint", 0.241, 0.245, -1, 2 }, { "Stick", 0.223, 0.413, -1, 3 }, { "Flick", 0.396, 0.554, -1, 4 },
	{ "Interact", 0.704, 0.412, 0 },
	{ "Cast", 0.761, 0.175, 1, 1 }, { "Next", 0.759, 0.245, 1, 2 }, { "Journal", 0.773, 0.344, 1, 3 }, { "Dodge", 0.841, 0.412, 1, 4 }, { "Inspect", 0.648, 0.557, 1, 5 },
}
-- on a phone: the words and colours of Feel/Touch.luau's own buttons
local TOUCH = { Interact = { "Tap it", "#6b4527" }, Cast = { "Cast", "#8c1721" }, Ward = { "Ward", "#27395c" }, Dodge = { "Dodge", "#3d6f5a" }, Sprint = { "Stick", "#3a2415", "Push it to the very edge to run" }, Next = { "Next", "#6b4527" }, Journal = { "Book", "#5d2a1c" }, Flick = { "Trick", "#3a2415" }, Inspect = { "Look", "#3a2415" } }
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
			b = Theme.brassButton(r, 752, 3, 200, 74, { text = "", size = 34, sound = "press", on = function() Settings.set(def.key, not Settings.get(def.key)) end })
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
		less = Theme.brassButton(r, 490, 3, 100, 74, { text = "", sound = "press", on = function() nudge(-1) end })
		more = Theme.brassButton(r, 852, 3, 100, 74, { text = "", sound = "press", on = function() nudge(1) end })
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
		if tab == "Buttons" then
			for i, h in HELP do
				local x, y = ((i - 1) % 2) * 550, math.floor((i - 1) / 2) * 132 + 6
				local t = Theme.device() == "touch" and TOUCH[h[1]]
				if t or Theme.device() == "touch" then
					local tone = Theme.hex(t and t[2] or "#3a2415")
					local f = box(body, x + 4, y + 4, 112, 112, { grad = { Theme.shade(tone, 1.35), tone, Theme.shade(tone, 0.55) }, gradRot = 70, corner = 0.5, stroke = 5, strokeColor = C.brass, z = 5, name = "Disc" })
					if t then text(f, t[1], 8, 0, 96, 112, { font = F.head, size = 34, color = C.paperLight, align = "c", v = "m", scaled = true, min = 22, z = 6 })
					else for k = -1, 1 do box(f, 34, 52 + k * 16, 44, 7, { color = C.paperLight, corner = 0.5, z = 6 }) end end
				else Theme.glyph(body, h[1], x + 60, y + 60, 84, { z = 5 }) end
				text(body, t and t[3] or h[2], x + 130, y + 10, 400, 100, { font = F.body, size = 32, color = C.ink, v = "m", wrap = true, scaled = true, min = 22 })
			end
			return
		end
		local y = 0
		for _, def in Settings.defs do
			if def.group == tab and (not ONLY[def.key] or ONLY[def.key] == Theme.device()) then
				row(def, y)
				y += 90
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
		local b = Theme.brassButton(page, 50 + (i - 1) * 276, 40, 260, 78, { text = name, size = 36, sound = false, on = function() open(name) end })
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
