--!nonstrict
-- One stand of the Great Window: what it is for, what stands on it, and which of our wands could (server/WindowDesk decides). Owner: craft. d and p.view(v) = the view the server sends.
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local INK = hex("#3a2614")
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1200, 1000, { name = "GreatWindow", pad = if Theme.device() == "gamepad" then 100 else 24 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.5, openSound = "page" }
	local v, k, wait = d, 1, false
	local c = Theme.parchment(root, 60, 0, 1080, 1000, { tone = "white", seed = 61, mug = false, z = 2 })
	local inside = box(c, 0, 0, 1080, 1000, { z = 3, name = "Inside" })
	local function name(w) return `{w.name or "A wand"}, {w.tier or ""}` end
	local function show()
		Theme.clear(inside)
		p.first = nil
		text(inside, v.name, 60, 36, 960, 80, { font = F.title, size = 62, color = INK, align = "c", v = "m" })
		text(inside, v.text, 90, 120, 900, 90, { font = F.hand, size = 40, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 30 })
		Theme.rule(inside, 240, 224, 600, C.gilt)
		text(inside, if v.wand then "In the window" else "The stand is empty", 90, 244, 900, 46, { font = F.head, size = 38, color = INK, align = "c", v = "m" })
		if v.wand then
			Draw.wand(inside, 540, 360, 640, v.wand, { thick = 54, rot = -4, z = 5, glow = false })
			text(inside, name(v.wand), 90, 426, 900, 46, { font = F.hand, size = 38, color = INK, align = "c", v = "m", scaled = true, min = 28 })
			p.first = Theme.brassButton(inside, 360, 484, 360, 84, { name = "Take", text = "Take it back", color = "dark", size = 34, z = 6, on = function()
				if wait then return end
				wait = true
				ui.send("Window", { take = v.stand })
			end })
		end
		Theme.rule(inside, 240, 592, 600, C.gilt)
		local o = v.offers or {}
		k = math.clamp(k, 1, math.max(1, #o))
		local w = o[k]
		if not w then
			text(inside, if v.wand then "Nothing else in the shop could stand here." else "No wand in the shop could stand here yet. It takes a fine one, or better, with this strength above all others.", 110, 640, 860, 160, { font = F.hand, size = 38, color = C.inkSoft, align = "c", v = "m", scaled = true, min = 28 })
		else
			Draw.wand(inside, 540, 680, 560, w, { thick = 48, rot = -4, z = 5, glow = false })
			text(inside, name(w), 200, 748, 680, 46, { font = F.hand, size = 38, color = INK, align = "c", v = "m", scaled = true, min = 28 })
			if #o > 1 then
				for _, s in { -1, 1 } do
					Theme.brassButton(inside, if s < 0 then 90 else 900, 640, 90, 84, { name = if s < 0 then "Prev" else "Next", text = if s < 0 then "<" else ">", size = 38, z = 6, sound = "paper", on = function()
						k = (k - 1 + s) % #o + 1
						show()
						Theme.focus(inside:FindFirstChild(if s < 0 then "Prev" else "Next", true) or p.first)
					end })
				end
			end
			p.first = Theme.brassButton(inside, 300, 810, 480, 96, { name = "Put", text = if v.wand then "Change it for this one" else "Put it in the window", color = "gold", size = 38, z = 6, on = function()
				if wait then return end
				wait = true
				ui.send("Window", { stand = v.stand, put = w.id })
			end })
		end
		text(inside, v.said or (if v.full then "All five stands are filled." else `{v.count or 0} of 5 stands filled. Customers bring a little more for each.`), 90, 916, 900, 50, { font = F.hand, size = 32, color = if v.said then C.inkRed else C.inkSoft, align = "c", v = "m", scaled = true, min = 25 })
		p.first = p.first or p.close
	end
	function p.view(q)
		if not q.said and wait then Theme.sound("seal") elseif q.said then Theme.sound("bad", { vol = 0.5 }) end
		v, wait = q, false
		show()
		Theme.focus(p.first)
	end
	p.close = Theme.closeButton(root, 1124, 40, function() ui.close() end)
	show()
	return p
end
