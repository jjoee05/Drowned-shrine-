--!nonstrict
-- SOMEBODY IN THE GUILD HALL: his name and rank, his shop, the best he has made, and what you could do together. Owner: hands. d = the view of server/HallPeople. He stays in sight on the left.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local Look = require("./RankLook")
local Mark = require(Shared.GuildMark)
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Person", pad = 12 })
	local p = { root = root, style = "slide", context = "ui", full = true, dim = 0, openSound = "page" }
	local s = Theme.slate(root, 1130, 0, 710, 1000, { tone = "cream", seed = 17, mug = false, stain = false, z = 2, name = "Page" })
	local x = 48
	if d.rank and Look.WAX[d.rank] then
		Theme.waxSeal(s, 104, 92, 118, { color = Look.WAX[d.rank], letter = Look.NUM[d.rank], seed = 7, z = 4 })
		x = 180
	end
	text(s, d.name or "?", x, 30, 590 - x, 74, { font = F.title, size = 58, v = "m", scaled = true, min = 32, name = "Who" })
	text(s, if d.bond == "apprentice" then `{Look.NAME[d.rank or 1]}, and your apprentice` elseif d.bond == "master" then `{Look.NAME[d.rank or 4]}, and your teacher` elseif d.rank then `{Look.NAME[d.rank]} of the Guild` else "New to the Guild", x, 104, 662 - x, 46, { font = F.hand, size = 36, color = C.inkSoft, v = "m", scaled = true, min = 26, name = "Rank" })
	Theme.rule(s, 48, 176, 614)
	local shop = d.shop
	local st = shop and require(Shared.Items).stages[shop.stage]
	text(s, if shop then `{st and st.name or "A shop"}, day {shop.day}` else "No shop of their own yet", 48, 194, 614, 50, { font = F.head, size = 38, v = "m", scaled = true, min = 27 })
	if shop and shop.n > 0 then text(s, if shop.n == 1 then "One wand made so far" else `{shop.n} wands made so far`, 48, 244, 614, 42, { font = F.body, size = 31, color = C.inkSoft, v = "m" }) end
	local w = d.wand
	local b = box(s, 40, 306, 630, 236, { color = C.white, trans = 0.94, corner = 10, z = 3, name = "Wand" })
	if w then
		Draw.wand(b, 315, 78, 480, w, { thick = 46, rot = -9, z = 4, glow = false })
		text(b, w.name or "A wand", 20, 138, 590, 48, { font = F.head, size = 36, align = "c", v = "m", scaled = true, min = 26, z = 5 })
		text(b, `{Mark.of(w)}. {w.tier or ""}, {math.floor(w.grade or 0)}`, 20, 184, 590, 42, { font = F.hand, size = 31, color = Draw.tierColor[w.tier] or C.inkSoft, align = "c", v = "m", scaled = true, min = 23, z = 5 })
	else text(b, "Nothing in the glass yet", 20, 88, 590, 60, { font = F.hand, size = 36, color = C.inkSoft, align = "c", v = "m", z = 5 }) end
	local can, y = d.can or {}, 560
	local function row(name, words, on, colour, x2, w2, slim)
		local q = Theme.brassButton(s, x2 or 30, y, w2 or 650, 98, { name = name, text = words, size = if slim then 36 else 38, color = if on then colour else "dark", z = 6, on = function()
			ui.send("Person", d.uid, string.lower(name))
			ui.close()
		end })
		Theme.enable(q, on == true)
		if on and not p.first then p.first = q end
		if not (slim and x2 == 30) then y += 106 end
	end
	local join = if d.join == "invite" then "Ask along to my shop" elseif d.join == "asked" then "You have asked for a seat" elseif d.join == "ask" then "Ask for a seat in the carriage" else "No seat to share just now"
	if d.teach then -- four things to ask: trade and duel share a line
		row("Trade", "Trade", can.trade, "gold", 30, 320, true)
		row("Duel", "Duel", can.duel, "gold", 360, 320, true)
		row("Join", join, can.join, "gold")
		row("Teach", if d.teach == "takes" then "Take on as my apprentice" elseif d.teach == "learns" then "Ask to be taught" else "Part as friends", can.teach, if d.teach == "part" then "dark" else "gold")
	else
		row("Trade", "Ask to trade", can.trade, "gold")
		row("Duel", "Ask for a friendly duel", can.duel, "gold")
		row("Join", join, can.join, "gold")
	end
	local out = Theme.brassButton(s, 30, 888, 650, 88, { name = "Away", text = "Nod and walk on", action = "Back", size = 34, color = "dark", z = 6, on = function() ui.close() end })
	p.first = p.first or out
	Theme.closeButton(root, 1800, 40, function() ui.close() end)
	return p
end
