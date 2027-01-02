--!nonstrict
-- SOMEBODY ASKS YOU SOMETHING: a small slip at the foot of the screen, yes or no, and it goes away by itself. Owner: hands. d = { title, text?, yes?, no?, seconds?, on = fn(bool) }
-- The world stays in sight. It never opens over another page (client/DuelView waits until he is free).
local RunService = game:GetService("RunService")
local Theme = require("./Theme")
local C, F, text = Theme.C, Theme.F, Theme.text
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1000, 1000, { name = "Ask", pad = 12 })
	local p = { root = root, style = "slide", context = "ui", full = false, dim = 0, openSound = "bell" }
	local s = Theme.slate(root, 60, 660, 880, 320, { tone = "cream", seed = 41, mug = false, stain = false, z = 2, name = "Slip" })
	text(s, d.title or "", 40, 22, 800, 68, { font = F.head, size = 46, align = "c", v = "m", scaled = true, min = 30, name = "Title" })
	text(s, d.text or "", 40, 90, 800, 60, { font = F.hand, size = 34, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 25 })
	local set = Theme.meter(s, 190, 152, 500, 20, { color = C.honey })
	local said = false
	local function say(yes)
		if said then return end
		said = true
		if d.on then d.on(yes) end
		ui.close()
	end
	p.first = Theme.brassButton(s, 40, 188, 480, 112, { name = "Yes", text = d.yes or "Yes", size = 42, color = "green", sound = "good", z = 5, on = function() say(true) end })
	Theme.brassButton(s, 540, 188, 300, 112, { name = "No", text = d.no or "No", action = "Back", size = 38, color = "dark", z = 5, on = function() say(false) end })
	local t, all = 0, d.seconds or 15
	ui.bin:add(RunService.Heartbeat:Connect(function(dt)
		t += dt or 0.016
		set(math.max(0, 1 - t / all), true)
		if t >= all and not said then say(false) end
	end))
	function p.destroy() if not said and d.on then said = true d.on(false) end end
	return p
end
