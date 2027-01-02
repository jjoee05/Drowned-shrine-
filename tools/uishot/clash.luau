--!nocheck
-- On a phone nothing may lie on anything else: every piece of the HUD, the round buttons, the stick, the owner's TEST, the small cards and Roblox's own two pills. clash(W) → { "Coins x Map 12x9", … }
-- (Jamie's phone, 2 Jan: the purse, its line, the day's dial and the menu button in one heap; no test had ever looked.) Owner: hands and interface
local function opaque(W, i) -- shown, and not slid out or faded
	return W.shown(i) and i._w > 1 and i._h > 1
end
return function(W)
	if not W.inset then return {} end
	W.layout()
	local L, out = {}, {}
	local function add(n, x, y, w, h, round) if w > 1 and h > 1 then table.insert(L, { n = n, x = x, y = y, w = w, h = h, round = round }) end end
	add("Roblox", W.inset.left + 17, 12 - W.inset.top, 188, 43)
	local function words(n, lab) -- only as wide as what is written
		local t = lab.Text
		if t == "" or lab.TextTransparency > 0.9 or not opaque(W, lab) then return end
		local w = math.min(lab._w, (utf8.len(t) or #t) * lab.TextSize * lab._s * 0.47)
		local ax = lab.TextXAlignment.Name
		local h = math.min(lab._h, lab.TextSize * lab._s * 1.1)
		if lab.TextWrapped then h = lab._h end
		add(n, if ax == "Right" then lab._x + lab._w - w elseif ax == "Center" then lab._x + (lab._w - w) / 2 else lab._x, lab._y + (lab._h - h) / 2, w, h)
	end
	for _, g in W.playerGui:GetChildren() do
		if g._c ~= "ScreenGui" or not g.Enabled then continue end
		if g.Name == "TouchControls" then
			for _, d in g:FindFirstChild("Layer"):GetChildren() do
				if opaque(W, d) and (d:FindFirstChildOfClass("UIScale") == nil or d:FindFirstChildOfClass("UIScale").Scale > 0.9) then add(d.Name, d._x, d._y, d._w, d._h, true) end
			end
		elseif g.Name == "Hud" then
			for _, f in g:FindFirstChild("Canvas"):GetChildren() do
				if not f.IsA or not f:IsA("GuiObject") or not opaque(W, f) then continue end
				if f.Name == "Objective" then
					for _, d in f:GetDescendants() do if d.Name == "Words" and d._w > 4 then add("Goal", d.Parent._x, d._y, d.Parent._w, d._h) end end
				elseif f.Name == "Coins" or f.Name == "Saving" then
					for _, d in f:GetDescendants() do if d._c == "TextLabel" then words(f.Name, d) end end
				elseif f.Name == "Dial" then add("Dial", f._x, f._y, f._w, f._h, true)
				elseif f.Name == "Guide" then add("Guide", f._x + f._w * 0.15, f._y + f._h * 0.15, f._w * 0.7, f._h * 0.7, true)
				elseif f.Name == "Timer" then add("Timer", f._x + f._w * 0.5, f._y + 4, f._w * 0.3, f._h * 0.9)
				elseif f.Name == "Note" or f.Name == "Locket" or f.Name == "Bars" or f.Name == "Countdown" then
					if f.Name == "Bars" then for _, d in f:GetChildren() do if d:IsA("GuiObject") and opaque(W, d) then add("Bars", d._x, d._y, d._w, d._h) end end else add(f.Name, f._x, f._y, f._w, f._h) end
				end
			end
		elseif g.Name == "Tour" then
			local t = g:FindFirstChild("Tab")
			if t and opaque(W, t) then add("TEST", t._x, t._y, t._w, t._h) end
		end
	end
	for i, a in L do
		for j = i + 1, #L do
			local b = L[j]
			local w, h = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x), math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
			if w < 3 or h < 3 or a.n == b.n then continue end
			if a.round or b.round then -- a disc: its own shape, not its square
				local c, q = if a.round then a else b, if a.round then b else a
				local cx, cy, r = c.x + c.w / 2, c.y + c.h / 2, c.w / 2
				if q.round then if math.sqrt((cx - q.x - q.w / 2) ^ 2 + (cy - q.y - q.h / 2) ^ 2) > r + q.w / 2 - 2 then continue end
				else local dx, dy = cx - math.clamp(cx, q.x, q.x + q.w), cy - math.clamp(cy, q.y, q.y + q.h) if math.sqrt(dx * dx + dy * dy) > r - 2 then continue end end
			end
			table.insert(out, `{a.n} x {b.n} {math.round(w)}x{math.round(h)}`)
		end
	end
	return out, L
end
