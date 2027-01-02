--!nonstrict
-- "Ready?": one big button that says yes for you, a wax drop for every player who has said it, and the countdown. Owner: panels.
-- Used by Certificate, Catalogue, Newspaper and Ending. local r = Ready(ui, parent, x, y, w, { text, waiting, color, before = fn() → true to swallow the press })
--   r.button · r.update(patch) call it from the panel's update · height is Ready.height
local Theme = require("./Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local Ready = { height = 176 }
setmetatable(Ready, { __call = function(_, ui, parent, x, y, w, o)
	local f = box(parent, x, y, w, Ready.height, { z = o.z or 12, name = "Ready" })
	local r = { root = f }
	local function mine() return ((ui.data.players or {})[ui.me] or {}).ready == true end
	local asked, askedAt = nil, 0 -- what we told the server and have not heard back yet
	local b = Theme.brassButton(f, 0, 0, w, 92, { text = o.text, color = o.color or "green", size = 42, sound = "bell", on = function()
		if o.before and o.before() then return end
		local want = not (if asked ~= nil then asked else mine())
		asked, askedAt = want, os.clock()
		ui.send("ReadyUp", want)
		r.update({ players = true })
	end })
	b.Name = "ReadyButton"
	r.button = b
	local row = box(f, 0, 106, w, 62, { name = "Drops" })
	local line = text(row, "", 0, 0, w, 60, { font = F.hand, size = 31, color = o.ink or C.waxCandle, align = "r", v = "m", scaled = true, min = 20, stroke = if o.ink then nil else 1.5, strokeColor = C.shadow, strokeTrans = 0.5 })
	local sig, drops = nil, {}
	local function names()
		local l = {}
		for uid, p in ui.data.players or {} do table.insert(l, { uid = uid, coat = p.coat or 1, name = p.name or "?", ready = p.ready == true }) end
		table.sort(l, function(a, b2) return if a.coat == b2.coat then a.uid < b2.uid else a.coat < b2.coat end)
		return l
	end
	function r.update(patch)
		if patch and patch.players == nil and patch.countdown == nil and patch.phase == nil then return end
		if asked ~= nil and (mine() == asked or os.clock() - askedAt > 2) then asked = nil end
		local me = if asked ~= nil then asked else mine()
		local l = names()
		local k = tostring(me)
		for _, p in l do k ..= p.uid .. tostring(p.ready) .. p.coat end
		if k == sig then return end
		sig = k
		Theme.label(b).Text = if me then (o.waiting or "Not just yet") else o.text
		if #l < 2 then -- alone: nobody to wait for
			for _, d in drops do d:Destroy() end
			drops = {}
			line.Position, line.Size, line.TextXAlignment = UDim2.fromOffset(0, 0), UDim2.fromOffset(w, 60), Enum.TextXAlignment.Center
			return
		end
		for i, p in l do
			local key = p.uid .. (if p.ready then "y" else "n") .. p.coat
			local old = drops[i]
			if not old or old.Name ~= key then
				if old then old:Destroy() end
				local col = Theme.ink[(p.coat - 1) % 4 + 1]
				local d = box(row, (i - 1) * 62, 2, 56, 56, { name = key })
				if p.ready then
					Theme.waxSeal(d, 28, 28, 56, { color = col, letter = string.upper(string.sub(p.name, 1, 1)), seed = i })
					if old then
						Theme.pop(Theme.centre(d), 1.6, 0.3)
						Theme.sound("seal", { vol = 0.6 })
					end
				else -- a place kept for it
					local e = box(d, 7, 7, 42, 42, { color = C.shadow, trans = 0.55, corner = 0.5 })
					Theme.stroke(e, 2.5, Theme.shade(col, 1.5), 0.25)
					text(d, string.upper(string.sub(p.name, 1, 1)), 0, 0, 56, 56, { font = F.head, size = 30, color = Theme.shade(col, 1.7), align = "c", v = "m", wrap = false, z = 2 })
				end
				drops[i] = d
			end
		end
		for i = #drops, #l + 1, -1 do
			drops[i]:Destroy()
			drops[i] = nil
		end
		line.Position, line.Size, line.TextXAlignment = UDim2.fromOffset(#l * 62 + 6, 0), UDim2.fromOffset(w - #l * 62 - 6, 60), Enum.TextXAlignment.Right
	end
	local last
	ui.bin:add(task.spawn(function()
		while f.Parent do
			if asked ~= nil and os.clock() - askedAt > 2 then r.update({ players = true }) end
			local c = ui.data.countdown
			local s = c and c.at and math.max(0, math.ceil(c.at - workspace:GetServerTimeNow()))
			local str = ""
			if s and s < 100 then
				str = if (c.need or 1) > 1 then `{c.label or "Soon"} in {s} · {c.ready or 0} of {c.need}` else `{c.label or "Soon"}…`
				if s ~= last and s <= 5 and s > 0 then Theme.sound("tick") end
			end
			last = s
			if line.Text ~= str then line.Text = str end
			task.wait(0.2)
		end
	end))
	r.update()
	return r
end })
return Ready
