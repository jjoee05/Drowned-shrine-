--!nonstrict
-- Before a wand is made: how lucky are you today, and one button. Owner: people chat. In place of UI/Workbench (the choosing) until the reveal chat's own board is ready: UI/init says which of the two opens.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GuiService = game:GetService("GuiService")
local Luck = require(Shared.Luck)
local Theme = require("./Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local function num(x) return if x >= 1000 then string.format("%d,%03d", x // 1000, x % 1000) elseif x == math.floor(x) then tostring(math.floor(x)) else tostring(x) end
return function(ui)
	local data = ui.data
	local cs = ui.canvas.Size
	local root = box(ui.canvas, 0, 0, 0, 0, { name = "Workbench" })
	root.Size = UDim2.fromOffset(cs.X.Offset, cs.Y.Offset)
	local stage = Theme.stage(root, 1880, 1050, { z = 3, pad = 0 })
	local p = { root = root, style = "rise", context = "craft", dim = 0.55, openSound = "drawer" }
	local board = Theme.parchment(stage, 420, 60, 1040, 930, { seed = 31, mug = false, z = 4 })
	local body = box(board, 0, 0, 1040, 930, { name = "Body", z = 5 })
	local function busy()
		for _, j in data.crafting or {} do if j.roles and j.roles[ui.me] then return true end end
		return false
	end
	local function draw()
		local was = GuiService.SelectedObject and GuiService.SelectedObject.Name
		Theme.clear(body)
		local L = Luck.of(data)
		text(body, "Your luck", 60, 34, 420, 62, { font = F.title, size = 52, v = "m" })
		text(body, "×" .. num(L.total), 60, 88, 440, 150, { font = F.head, size = 140, v = "m", color = if L.tenth then C.wax else C.ink, scaled = true })
		local why = { { "Your bench", "×" .. num(L.bench) }, { "What you have found", "×" .. num(L.cupboard) }, { "How well you make it", "up to ×2.5" } }
		for i, q in why do
			text(body, q[1], 540, 44 + (i - 1) * 54, 290, 48, { font = F.body, size = 32, v = "m", scaled = true })
			text(body, q[2], 836, 44 + (i - 1) * 54, 150, 48, { font = F.bold, size = 32, v = "m", align = "r", scaled = true })
		end
		text(body, if L.tenth then "Your lucky tenth wand: luck ×5!" else `{L.left} more until your lucky tenth`, 540, 206, 446, 44, { font = F.handBold, size = 32, color = if L.tenth then C.wax else C.inkSoft, v = "m", scaled = true })
		for i, q in Luck.odds(L.total) do
			local R = Luck.RARITY[i]
			local y = 276 + (i - 1) * 62
			local off = q.chance < 1e-9
			box(body, 60, y, 920, 54, { color = Theme.hex(R.color), trans = if off then 0.9 else 0.66, corner = 10 })
			box(body, 60, y, math.max(14, 920 * math.min(1, q.chance)), 54, { color = Theme.hex(R.color), trans = if off then 1 else 0.25, corner = 10 })
			text(body, R.name, 84, y, 420, 54, { font = F.head, size = 36, v = "m", color = if off then C.inkSoft else C.ink })
			text(body, if off then "never again" elseif q.chance >= 0.1 then math.floor(q.chance * 100 + 0.5) .. "%" else "1 in " .. num(math.floor(1 / q.chance + 0.5)), 560, y, 396, 54, { font = F.bold, size = 32, v = "m", align = "r" })
		end
		-- the morning job that is still to do (server/Morning): what comes of it goes in the cupboard, and the cupboard is luck
		local split, m = nil, data.morning
		for _, job in { { "split", "Split a log", 1 }, { "brass", "Melt brass", 2 } } do
			if not split and (data.phase == "Dawn" or data.phase == "Demo") and (data.stage or 1) >= job[3] and not (m and m.day == data.day and m.did and m.did[tostring(ui.me) .. job[1]]) then split = job end
		end
		local w = if split and not busy() then 640 else 920
		local go = Theme.brassButton(body, 60, 736, w, 130, { text = if busy() then "Your hands are full" else "Make a wand", size = 66, color = "green", name = "Start", on = function() p.start() end })
		if w < 920 then Theme.brassButton(body, 720, 736, 260, 130, { text = split[2], size = 38, name = "Split", on = function() ui.send("Morning", { job = split[1] }) end }) end
		if busy() or p.sent then Theme.enable(go, false) end
		p.first = go
		if (was == "Start" or not was) and Theme.device() == "gamepad" then GuiService.SelectedObject = go end
	end
	function p.start()
		if p.sent or busy() then return end
		p.sent = true
		Theme.sound("stamp")
		ui.send("CraftStart", { coop = true })
		ui.bin:add(task.delay(2.5, function()
			p.sent = nil
			if root.Parent then draw() end
		end))
	end
	function p.action(a) if a == "Confirm" and Theme.device() ~= "gamepad" then p.start() end end
	function p.update(patch, full) if full or patch.materials or patch.flags or patch.upgrades or patch.stage or patch.crafting or patch.morning or patch.phase or patch.demo then draw() end end
	p.debug = function() return { luck = Luck.of(data) } end
	draw()
	return p
end
