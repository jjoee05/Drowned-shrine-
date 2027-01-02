--!nonstrict
-- A NEW RANK IN THE GUILD: the old seal cracks away, the new one is pressed into the wax. Owner: hands. d = { n = 1..5, from? , opens? = {lines} (Shared/GuildRank, craft) }
-- Opened by client/RankView when the player's attribute Rank goes up and he is free: never in a fight, never over another page.
local Theme = require("./Theme")
local Look = require("./RankLook")
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local AN = { 0.5, 0.5 }
return function(ui, d)
	local n = math.clamp(d.n or 2, 1, 5)
	local root = Theme.stage(ui.canvas, 1400, 960, { name = "RankUp", pad = 20 })
	local p = { root = root, style = "pop", context = "ui", full = true, dim = 0.72, openSound = "page" }
	local S = 340
	local rays = {}
	for i = 1, 12 do -- twelve fine lines of gold round it, they grow out of the seal when it is pressed
		local a = i / 12 * math.pi * 2
		local r = box(root, 700 + math.cos(a) * 250, 300 + math.sin(a) * 250, 120, 4, { anchor = AN, rot = math.deg(a), color = C.gilt, trans = 1, corner = 2, z = 2 })
		rays[i] = { f = r, a = a }
	end
	local old = Theme.waxSeal(root, 700, 300, S * 0.86, { color = Look.WAX[math.max(1, n - 1)], letter = Look.NUM[math.max(1, n - 1)], seed = 4, z = 3 })
	local new = Theme.waxSeal(root, 700, 300, S, { color = Look.WAX[n], letter = Look.NUM[n], seed = 7, z = 5 })
	new.Visible = false
	local k = Theme.new("UIScale", { Scale = 2.4, Parent = new })
	local words = box(root, 0, 500, 1400, 300, { z = 6, name = "Words" })
	text(words, "The Guild has met, and it was short.", 0, 0, 1400, 50, { font = F.hand, size = 38, color = C.cream, align = "c", v = "m" })
	text(words, "You are " .. (if n == 1 then "an " else "a ") .. Look.NAME[n], 0, 52, 1400, 108, { font = F.title, size = 92, color = C.honey, align = "c", v = "m", scaled = true, min = 50, stroke = 2, strokeColor = C.shadow, name = "Name" })
	local o = d.opens
	text(words, if type(o) == "table" and #o > 0 then table.concat(o, ". ") .. "." else Look.SAY[n], 150, 168, 1100, 110, { font = F.body, size = 36, color = C.cream, align = "c", wrap = true, name = "Say" })
	words.Visible = false
	local ok = Theme.brassButton(root, 480, 836, 440, 106, { name = "Good", text = "Good", size = 42, color = "green", z = 7, sound = "good", on = function() ui.close() end })
	ok.Visible = false
	p.first = ok
	local over = false
	local function press() -- the new seal comes down
		if over or not root.Parent then return end
		over = true
		new.Visible = true
		Theme.tween(k, 0.16, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.16, function()
			if not root.Parent then return end
			old.Visible = false
			Theme.sound("stamp", { vol = 0.9, pitch = 0.8 })
			Theme.shake(root, 9, 0.25)
			for _, r in rays do
				r.f.BackgroundTransparency = 0.1
				Theme.tween(r.f, 0.9, { Position = UDim2.fromOffset(700 + math.cos(r.a) * 420, 300 + math.sin(r.a) * 420), BackgroundTransparency = 1 }, Enum.EasingStyle.Quint)
			end
			words.Visible = true
			ok.Visible = true
			Theme.pop(words, 1.06, 0.35)
			task.delay(0.35, function() Theme.sound("levelup", { vol = 0.6 }) end)
			if p.token then
				p.token.first = ok
				Theme.focus(ok)
			end
		end)
	end
	task.delay(0.75, press)
	p.back = function() if not over then press() return true end return false end
	return p
end
