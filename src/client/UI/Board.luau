--!nonstrict
-- THE BOARD in the Guild Hall (talk/11_GUILD_HALL.md, corner 5): left the notices, one for every shop that goes out tonight; right your own carriage. Owner: hands. Shows what server/HallBoard tells it, sends presses back.
-- p.view(v) something has changed: only the notice or the list that changed is drawn anew, and a pad stays on the button it was on.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.hex
local NW, NH = 560, 330
local function stageName(n) local ok, s = pcall(function() return require(Shared.Items).stages[n].name end) return ok and s or nil end
return function(ui, d)
	local root = Theme.stage(ui.canvas, 1840, 1000, { name = "Board", pad = 12 })
	local p = { root = root, style = "drop", context = "ui", full = true, dim = 0.5, openSound = "page" }
	local v = d
	local function send(a, q) ui.send("Board", a, q) end
	local wood = Theme.wood(root, 0, 0, 1210, 1000, { tone = "walnut", seed = 8, z = 1 })
	text(wood, "Who needs a hand tonight?", 40, 18, 1130, 76, { font = F.title, size = 58, color = C.cream, align = "c", v = "m", z = 6, stroke = 2, strokeColor = hex("#1a0e06") })
	local list = Theme.scroll(wood, 20, 104, 1174, 762, { z = 5 })
	list.Name = "Notices"
	if d.orders then Theme.brassButton(wood, 305, 880, 600, 98, { name = "Orders", text = "The Guild's orders", size = 38, color = "dark", z = 7, on = function() send("orders") end }) end
	local page = Theme.slate(root, 1230, 0, 610, 1000, { tone = "cream", seed = 31, mug = false, stain = false, z = 2, name = "Carriage" })
	local right = box(page, 0, 0, 610, 1000, { z = 3, name = "Mine" })
	local sigs = {} :: { [string]: string }
	local notes = {} :: { [string]: any }
	local function keepFocus(fn) -- draw anew, and put the pad back on the button of the same name
		local gs = game:GetService("GuiService")
		local on = gs.SelectedObject
		local nm = on and on:IsDescendantOf(root) and on.Name
		fn()
		if nm and not (gs.SelectedObject and gs.SelectedObject.Parent and gs.SelectedObject:IsDescendantOf(root)) then
			local b = root:FindFirstChild(nm, true)
			Theme.focus(if b and b:IsA("GuiButton") then b else p.first)
		end
	end
	local function seats(f, x, y, n, max)
		for i = 1, max do
			local on = i <= n
			box(f, x + (i - 1) * 44, y, 32, 32, { color = if on then C.wax else hex("#3a2614"), trans = if on then 0 else 0.75, corner = 0.5, z = 7, stroke = 2, strokeColor = hex("#3a2614"), strokeTrans = 0.4 })
		end
	end
	local function notice(s, i)
		local k = `{i}|{s.name}|{s.stage}|{s.day}|{s.n}|{s.friend}|{s.asked}|{s.going}|{table.concat(s.folk, ",")}|{v.mine ~= nil}`
		if sigs[s.uid] == k then return end
		sigs[s.uid] = k
		if notes[s.uid] then notes[s.uid]:Destroy() end
		local tilt = (Draw.hash(s.name) % 7 - 3) * 0.35
		local hold = box(list, 6 + ((i - 1) % 2) * (NW + 20), 10 + math.floor((i - 1) / 2) * (NH + 20), NW, NH, { z = 5, name = "Shop_" .. s.uid, rot = tilt })
		notes[s.uid] = hold
		local f = Theme.parchment(hold, 0, 0, NW, NH, { tone = "old", seed = Draw.hash(s.uid .. s.name) % 50, mug = false, stain = false, z = 5 })
		Theme.nail(hold, NW / 2, 16, 20, 9)
		text(f, `{s.name}'s`, 30, 26, NW - 60, 68, { font = F.title, size = 54, color = hex("#3a2614"), v = "m", scaled = true, min = 30, z = 7 })
		text(f, (stageName(s.stage) or "A shop") .. (if s.day then `, day {s.day}` else ""), 30, 92, NW - 60, 44, { font = F.head, size = 33, color = hex("#5a3d22"), v = "m", scaled = true, min = 24, z = 7 })
		seats(f, 32, 146, s.n, s.max)
		text(f, if #s.folk > 0 then "with " .. table.concat(s.folk, ", ") else "nobody along yet", 218, 140, NW - 248, 44, { font = F.hand, size = 32, color = hex("#5a3d22"), v = "m", scaled = true, min = 23, z = 7 })
		if s.friend then text(f, "friend", NW - 150, 34, 120, 40, { font = F.hand, size = 31, color = C.wax, align = "r", v = "m", z = 8 }) end
		local full = s.n >= s.max
		local word = if s.going then "Just leaving" elseif full then "Full" elseif s.asked then "Asked. Wait for a yes" elseif v.mine then "You have a seat already" elseif s.friend then "Get in" else "Ask to come along"
		local b = Theme.brassButton(f, 30, 208, NW - 60, 94, { name = "Ask_" .. s.uid, text = word, size = 36, color = if word == "Get in" or word == "Ask to come along" then "green" else "dark", z = 8, on = function() send("ask", s.uid) end })
		Theme.enable(b, not (s.going or full or s.asked or v.mine))
	end
	local none = nil
	local noneMine = nil -- was I in a carriage when the empty notice was written?
	local function notices()
		local seen = {}
		for i, s in v.shops do seen[s.uid] = true notice(s, i) end
		for uid, f in notes do if not seen[uid] then f:Destroy() notes[uid], sigs[uid] = nil, nil end end
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(#v.shops / 2) * (NH + 20) + 10)
		local mine = v.mine ~= nil
		if none and noneMine ~= mine then none.Parent:Destroy() none = nil end
		if #v.shops == 0 and not none then
			noneMine = mine
			none = Theme.parchment(wood, 255, 330, 700, 300, { tone = "old", seed = 12, mug = false, stain = false, z = 5 })
			text(none, if mine then "No other carriage tonight." else "Nobody is going out yet.", 30, 50, 640, 80, { font = F.title, size = 50, color = hex("#3a2614"), align = "c", v = "m", z = 7 })
			text(none, if mine then "You have your seat. When everybody is ready, it drives." else "Call your carriage: your name goes up here, and others can ask to come along.", 50, 140, 600, 110, { font = F.body, size = 33, color = hex("#5a3d22"), align = "c", wrap = true, z = 7 })
		elseif #v.shops > 0 and none then none.Parent:Destroy() none = nil end
	end
	local go, goText = nil, nil
	local function mine()
		local m = v.mine
		local k = "-"
		if m then
			k = `{m.uid}|{m.lead}|{m.going}|{m.ready}|{m.may}`
			for _, x in m.folk do k ..= `|{x.uid}{x.ready}{x.rank}` end
			for _, x in m.asks do k ..= `|?{x.uid}` end
		end
		if sigs.mine == k then
			if m and m.lead and goText and m.wait then Theme.put(goText, "Text", goText:GetAttribute("Say") .. ` ({m.wait})`) end
			return
		end
		sigs.mine = k
		goText = nil
		Theme.clear(right)
		if not m then
			text(right, "Your carriage", 44, 26, 440, 70, { font = F.title, size = 54, v = "m" })
			Theme.rule(right, 44, 112, 522)
			text(right, "Take up to three others along to your own shop. They help out for the day, and everything in the shop stays yours.", 44, 140, 522, 220, { font = F.body, size = 34, color = C.inkSoft, wrap = true })
			local b = Theme.brassButton(right, 40, 730, 530, 112, { name = "Call", hold = true, text = "Call my carriage", size = 42, color = "green", z = 6, on = function() send("call") end })
			Theme.brassButton(right, 40, 864, 530, 100, { name = "Away", text = "Step back", action = "Back", size = 36, color = "dark", z = 6, on = function() ui.close() end })
			p.first = b
			return
		end
		text(right, if m.lead then "Your carriage" else `{m.name}'s carriage`, 44, 26, 440, 70, { font = F.title, size = 54, v = "m", scaled = true, min = 32 })
		Theme.rule(right, 44, 112, 522)
		local y = 132
		for i = 1, v.seats or 4 do
			local x = m.folk[i]
			local r = box(right, 40, y, 530, 74, { color = C.white, trans = if x then 0.93 else 0.97, corner = 8, z = 3 })
			box(r, 18, 21, 32, 32, { color = if not x then C.shadow elseif x.ready then Theme.hex("#5fae7c") else C.honey, trans = if x then 0 else 0.6, corner = 0.5, z = 4 })
			text(r, if x then x.name else "empty seat", 68, 4, 270, 66, { font = if x then F.head else F.hand, size = 33, color = if x then C.ink else C.inkSoft, v = "m", scaled = true, min = 24, z = 4 })
			if x then text(r, if x.lead then "drives" elseif x.ready then "ready" else "not ready yet", 340, 4, 174, 66, { font = F.hand, size = 29, color = C.inkSoft, align = "r", v = "m", scaled = true, min = 22, z = 4 }) end
			y += 82
		end
		if m.lead and #m.asks > 0 then
			text(right, if #m.asks == 1 then "Asks to come along" else `{#m.asks} ask to come along`, 44, y + 6, 522, 44, { font = F.head, size = 32, color = C.wax, v = "m" })
			y += 54
			for i, x in m.asks do
				if i > 2 then break end -- the next one moves up when one is answered
				local r = box(right, 40, y, 530, 92, { z = 3 })
				text(r, x.name, 6, 2, 250, if x.rank then 50 else 88, { font = F.head, size = 33, v = "m", scaled = true, min = 23, z = 4 })
				if x.rank then text(r, x.rank, 6, 50, 250, 36, { font = F.hand, size = 27, color = C.inkSoft, v = "m", z = 4 }) end
				Theme.brassButton(r, 262, 2, 150, 88, { name = "Take_" .. x.uid, text = "Yes", size = 34, z = 5, on = function() send("take", x.uid) end })
				Theme.brassButton(r, 422, 2, 108, 88, { name = "No_" .. x.uid, text = "No", size = 32, color = "dark", z = 5, on = function() send("no", x.uid) end })
				y += 98
			end
		end
		if m.lead then
			local late = {}
			for _, x in m.folk do if not x.ready then table.insert(late, x.name) end end
			local say = if m.going then "Off we go" elseif m.may then (if #m.folk > 1 then "Drive off together" else "Drive off alone") else "Waiting for " .. (if #late == 1 then late[1] else `{#late} of them`)
			go = Theme.brassButton(right, 40, 752, 530, 104, { name = "Go", hold = true, text = say .. (if not m.may and m.wait then ` ({m.wait})` else ""), size = 38, color = if m.may then "green" else "dark", z = 6, on = function() send("go") end })
			Theme.enable(go, m.may and not m.going)
			if not m.may then
				goText = Theme.label(go)
				goText:SetAttribute("Say", say)
			end
		else
			p.first = Theme.brassButton(right, 40, 752, 530, 104, { name = "Ready", text = if m.ready then "Not ready after all" else "I am ready", size = 40, color = if m.ready then "dark" else "green", z = 6, on = function() send("ready", not m.ready) end })
		end
		Theme.brassButton(right, 40, 872, 530, 92, { name = "Leave", text = if m.lead then "Send it away" else "Get out", size = 34, color = "dark", z = 6, on = function() send("leave") end })
		if m.lead then p.first = if m.may then go else right:FindFirstChild("Take_" .. (if m.asks[1] then m.asks[1].uid else ""), true) or right:FindFirstChild("Leave") or go end
	end
	function p.view(q)
		local had = v.mine
		v = q
		keepFocus(function() notices() mine() end)
		if q.mine and had and #q.mine.folk > #had.folk then Theme.sound("good", { vol = 0.5 }) elseif q.mine and had and #q.mine.asks > #had.asks then Theme.sound("bell", { vol = 0.5 }) end
		if q.mine and not had then Theme.sound("stamp", { vol = 0.5 }) end
	end
	notices()
	mine()
	Theme.closeButton(root, 1806, 30, function() ui.close() end)
	function p.destroy() send("look", false) end
	return p
end
