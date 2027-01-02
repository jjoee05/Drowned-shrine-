--!nonstrict
-- The Guild's letter, held in the hand (Shared/GuildLetter). Folding it up tells the server it has been read. Owner: craft.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Letter = require(Shared.GuildLetter)
local C, F, text = Theme.C, Theme.F, Theme.text
local HIGH = { 150, 236, 150 }
return function(ui)
	local root = Theme.stage(ui.canvas, 1100, 1040, { name = "GuildLetter", pad = 14 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.6, openSound = "page" }
	local c = Theme.parchment(root, 50, 0, 1000, 900, { tone = "old", seed = 97, mug = false, rot = -0.6, z = 2 })
	text(c, Letter.HEAD, 80, 50, 840, 60, { font = F.title, size = 46, align = "c", v = "m", scaled = true, min = 32 })
	Theme.rule(c, 200, 124, 600, C.gilt)
	local y = 146
	for i, l in Letter.LINES do
		text(c, l, 90, y, 820, HIGH[i], { font = F.hand, size = 40, color = C.ink, v = "t", scaled = true, min = 30 })
		y += HIGH[i] + 12
	end
	text(c, Letter.NAME, 90, 736, 500, 60, { font = F.handBold, size = 46, color = C.ink, v = "m" })
	text(c, Letter.PS, 90, 802, 600, 50, { font = F.hand, size = 34, color = C.inkSoft, v = "m", scaled = true, min = 26 })
	Theme.waxSeal(c, 838, 776, 150, { color = C.wax, letter = "G", seed = 3 })
	p.first = Theme.brassButton(root, 300, 924, 500, 104, { name = "Fold", text = "Fold it up", color = "gold", size = 42, z = 6, on = function() ui.close() end })
	Theme.closeButton(root, 1064, 30, function() ui.close() end)
	function p.destroy() ui.send("GuildLetter") end
	return p
end
