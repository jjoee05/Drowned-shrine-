--!nonstrict
-- FOUR GESTURES ON ONE WHEEL: bow, show your wand, wave, come here. Owner: hands. Down on the pad's cross, T, or "Greet" on a phone; only in the Guild Hall. d.on(what). One press and it is gone again.
local Theme = require("./Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local LIST = { { "bow", "Bow", 0, -1 }, { "present", "Show my wand", 1, 0 }, { "wave", "Wave", 0, 1 }, { "beckon", "Come here", -1, 0 } }
return function(ui, d)
	local root = Theme.stage(ui.canvas, 900, 760, { name = "Greet", pad = 12 })
	local p = { root = root, style = "pop", context = "ui", full = false, dim = 0.15, openSound = "paper" }
	box(root, 450, 380, 430, 430, { anchor = { 0.5, 0.5 }, corner = 0.5, trans = 1, stroke = 2, strokeColor = C.gilt, strokeTrans = 0.5, z = 1 })
	for _, q in LIST do
		local b = Theme.button(root, 450 + q[3] * 236 - 96, 380 + q[4] * 226 - 96, 192, 192, { name = "G_" .. q[1], z = 4, lift = 1.06, on = function()
			ui.close()
			if d.on then d.on(q[1]) end
		end })
		local f = box(b, 0, 0, 192, 192, { grad = { C.glass, C.glassLow }, corner = 0.5, stroke = 3, strokeColor = C.gilt, z = 4 })
		text(f, q[2], 18, 30, 156, 132, { font = F.head, size = 40, color = C.cream, align = "c", v = "m", wrap = true, z = 5 })
		if not p.first then p.first = b end
	end
	Theme.closeButton(root, 450, 380, function() ui.close() end)
	return p
end
