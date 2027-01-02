--!nonstrict
-- What people say. A story scene takes the controls (sheet of paper, choices as slips); a passing remark is only a strip at the bottom that never does. Owner: panels.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local ClientState = require("../ClientState")
local Theme = require("./Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local Dialogue = {}
local UI, canvas
local cur = nil -- {root, key, type, choices, token, modal, voice}
local W, H = 1320, 256
local function speaker(key)
	local ok, sp = pcall(function() return require(Shared.Story.Names).speakers end)
	local s = ok and sp[key]
	if s then return s.name, Theme.hex(s.color or "#dcb884") end
	return key or "", C.honey
end
Dialogue.speaker = speaker
local function gone(c, quiet)
	if not c or c.dead then return end
	c.dead = true
	if c.voice then pcall(c.voice.stop, c.voice, 0.1) end
	if c.typing then c.typing.done = true end
	if c.token then Theme.popFocus(c.token) end
	Theme.close(c.root, "rise", function() c.root:Destroy() end, quiet)
end
local function reply(id)
	local c = cur
	if not c or c.replied then return end
	c.replied = true
	Net.send("DialogueReply", c.key, id)
end
local function finish(all)
	local c = cur
	cur = nil
	gone(c, true)
	if all then UI.sceneEnd() end
end
-- where speech stands: it depends on what else is open, and that may change while somebody is talking (see show)
local function place(root, modal)
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.new(0.5, 0, 1, if modal then -44 else -150)
	if not modal and UI.current == "Reveal" then -- a new wand is up and its label is at the bottom: words go above it
		root.AnchorPoint, root.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, if Theme.device() == "touch" then 232 else 150)
	elseif not modal and UI.current == "Trade" then -- the trading cloth: in the seam between his things and mine, clear of the bag and the seal
		root.AnchorPoint, root.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 208, 0, if Theme.device() == "touch" then 350 else 420)
	elseif not modal and UI.current == "Board" then -- over the bare wood: the carriage and its buttons are on the right, the orders at the foot
		root.AnchorPoint, root.Position = Vector2.new(0.5, 1), UDim2.new(0.5, -310, 1, if Theme.device() == "touch" then -150 else -190)
	elseif not modal and UI.current == "RankUp" then -- the seal and its words have the middle, the button the foot
		root.AnchorPoint, root.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8)
	elseif not modal and UI.current == "Bench" then -- hands are at work, and what they are to do is written at the bottom: whoever talks now is heard from above, under the name of the step
		root.AnchorPoint, root.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 220, 0, if Theme.device() == "touch" then 118 else 108) -- to the right: the knife stands on the left, and nobody talks over it
	end
end
-- the strip/sheet shared by both kinds
local function sheet(d, modal)
	local w, h = if modal then W else 1080, if modal then H else 132
	local root = box(canvas, 0, 0, w, h, { name = "Dialogue", z = 80 })
	place(root, modal)
	local name, col = speaker(d.speaker)
	local p = Theme.slate(root, 0, 0, w, h, { tone = if d.speaker == "hollow" then "grey" elseif d.speaker == "hushed" then "grey" else "cream", seed = #name + 3, z = 2, mug = false })
	local left = 44
	if name ~= "" then
		if modal then
			text(p, name, 60, 20, w - 120, 50, { font = F.head, size = 44, color = col:Lerp(C.cream, 0.35), v = "m", wrap = false })
			box(p, 60, 72, 420, 2, { color = col:Lerp(C.gilt, 0.5), grad = { C.white }, gradRot = 0, gradTrans = { 0.1, 1 } })
			left = 60
		else
			text(p, name, 40, 10, 700, 34, { font = F.head, size = 30, color = Theme.shade(col, 0.55) })
		end
	end
	local font = if d.speaker == "hollow" then F.hollow else F.body
	local l = text(p, d.text or "", left, if modal then 86 else (if name == "" then 14 else 44), w - left - (if modal then 90 else 40), h - (if modal then 104 else (if name == "" then 28 else 54)), { font = font, size = if modal then 40 else 31, v = "m", scaled = true, min = 24, align = if name == "" then "c" else "l" })
	return root, p, l, w, h
end
local function speak(c, d, l)
	local A = Theme.audio()
	if A and A.voice and d.speaker and d.speaker ~= "narrator" and d.speaker ~= "you" then
		local ok, v = pcall(A.voice, d.speaker, #(d.text or ""), d.actor)
		if ok then c.voice = v end
	end
	c.typing = Theme.typeOn(l, 52, function()
		if c.voice then pcall(c.voice.stop, c.voice, 0.15) end
		if c.typed then c.typed() end
	end)
end
local function show(d)
	if type(d) ~= "table" then
		finish(true)
		return
	end
	local choices = type(d.choices) == "table" and #d.choices > 0 and d.choices or nil
	local ph = ClientState.data.phase
	local wantsStage = d.scene ~= nil or choices ~= nil
	local modal = wantsStage and UI.sceneStart()
	if not wantsStage and UI.sceneUp and (ph == "Night" or ph == "Finale") then UI.sceneEnd() end
	finish(false)
	local c = { key = d.key, modal = modal, born = os.clock() }
	cur = c
	local root, p, l, w, h = sheet(d, modal)
	c.root = root
	Theme.open(root, "rise", true)
	if not modal then
		local was = UI.current
		task.spawn(function() -- the bench is opened under somebody's words: they move out of the way of the hands
			while cur == c and root.Parent do
				if UI.current ~= was then was = UI.current place(root, false) Theme.rehome(root) end
				task.wait(0.1)
			end
		end)
	end
	if modal then
		Theme.sound("paper", { vol = 0.6 })
		local hint = box(root, w - 66, h - 40, 60, 60, { z = 9 })
		local arrow = text(hint, "›", 0, 0, 40, 40, { font = F.title, size = 34, color = C.inkSoft, align = "c", v = "m" })
		Theme.glyph(hint, "Confirm", 24, 18, 44, {})
		arrow.Visible = Theme.device() == "touch"
		hint.Visible = false
		if choices then
			local thumb = Theme.device() == "touch"
			local bw, bh, gap = if thumb then 860 else 760, if thumb then 108 else 76, 16
			local col = box(root, w - bw + 236, -((bh + gap) * #choices) - 52, bw, (bh + gap) * #choices, { name = "Choices", z = 7 })
			col.Visible = false
			local first
			for i, ch in choices do
				local b = Theme.paperButton(col, 0, (i - 1) * (bh + gap), bw, bh, { text = ch.text or ch.id, seed = i * 5, glass = true, tilt = 0, z = 2, size = if thumb then 44 else 36, align = "c", padL = 24, on = function()
					Theme.sound("quill")
					reply(ch.id)
				end })
				first = first or b
			end
			c.typed = function()
				if c.dead then return end
				col.Visible = true
				for i, b in col:GetChildren() do
					if b:IsA("TextButton") then
						local home = b.Position
						b.Position = home + UDim2.fromOffset(140, 0)
						Theme.tween(b, 0.3, { Position = home }, Enum.EasingStyle.Back, nil, i * 0.06)
					end
				end
				Theme.focus(first)
			end
			c.token = Theme.pushFocus(root, first)
		else
			local hit = Theme.new("TextButton", { Name = "Next", Size = UDim2.fromScale(1, 1), ZIndex = 8, Selectable = true, Parent = root })
			hit.SelectionImageObject = Theme.new("Frame", { BackgroundTransparency = 1 })
			hit.Activated:Connect(function() if os.clock() - (c.acted or 0) > 0.12 then Dialogue.next() end end)
			c.typed = function()
				if c.dead then return end
				hint.Visible = true
				Theme.pop(hint, 0.3)
			end
			c.token = Theme.pushFocus(root, hit)
		end
	end
	speak(c, d, l)
	local wait = if type(d.auto) == "number" then d.auto else math.clamp(#(d.text or "") * 0.07 + 2, 3, 9)
	task.delay(wait + (if modal then 6 else 0.4), function() -- the server moves on by itself; never leave a line hanging if it did not
		if cur == c then finish(c.modal) end
	end)
end
function Dialogue.next()
	local c = cur
	if not c or not c.modal then return end
	c.acted = os.clock()
	if c.typing and not c.typing.done then c.typing.skip() elseif not c.replied and os.clock() - c.born > 0.25 then
		Theme.sound("press", { vol = 0.6 })
		reply("next")
	end
end
-- true when the press was meant for the scene
function Dialogue.action(a)
	local c = cur
	if not c or not c.modal then return false end
	if a == "Pause" then return false end
	if a == "Confirm" or a == "Back" then
		if c.typing and not c.typing.done then
			c.acted = os.clock()
			c.typing.skip()
		elseif not c.root:FindFirstChild("Choices") then
			if os.clock() - (c.acted or 0) > 0.12 then Dialogue.next() end
		end
	end
	return true
end
function Dialogue.init(ui)
	UI, canvas = ui, ui.canvas
	Net.on("Dialogue", show)
	ClientState.changed:Connect(function(patch) if patch.phase and cur then finish(true) end end)
end
Dialogue.show = show
return Dialogue
