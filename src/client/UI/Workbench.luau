--!nonstrict
-- MAKING A WAND BEGINS. Owner: reveal chat. There is no menu any more (Jamie, 30 Dec 18:33): you go to the bench and your hands begin. Luck decides at the end what it becomes (Shared/Luck, UI/Reveal).
-- Nothing is drawn here. A friend waiting for hands at the bench: you help them. Otherwise CraftStart {}. The Bench takes over at CraftBegin; if the server says no (it tells why itself), this goes away again.
local Theme = require("./Theme")
return function(ui)
	local root = Theme.stage(ui.canvas, 100, 100, { name = "Workbench" })
	local p = { root = root, style = "rise", selfOpen = true, context = "ui", dim = 0 }
	local mine, open = false, nil
	for id, j in ui.data.crafting or {} do
		if (j.roles or {})[ui.me] then mine = true elseif j.lobby then open = open or id end
	end
	if not mine then ui.send("CraftStart", if open then { join = open } else {}) end
	local function leave() ui.close() end
	ui.bin:add(task.delay(if mine then 0.1 else 2.5, function() -- waiting for friends at the bench: stay until it begins
		for _, j in ui.data.crafting or {} do if (j.roles or {})[ui.me] and j.lobby then ui.bin:add(task.delay(20, leave)) return end end
		leave()
	end))
	return p
end
