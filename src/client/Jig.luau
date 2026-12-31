--!nonstrict
-- FITCH'S JIG on this screen (Shared/Jig, server/Visits/jig). workspace attribute Jig = "t0|x|y|z|seed", nil = over. The fiddle under his chin and the bow in his hand, the tune where he stands, and the clapping: grains of light run along a string to a ring; when one is in the ring, clap (Cast, Interact, a mouse button, or a thumb anywhere on the string).
-- Costs nothing when he is not playing: two things to hold, one string of light, no lamp, no shadow. Owner: cast.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Rig = require(Shared.Rig)
local Plan = require(Shared.Jig)
local Actors = require("./ActorRenderer")
local Controls = require("./Controls")
local Theme = require("./UI/Theme")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Jig = {}
local AHEAD, WIDE = 1.5, 340 -- how long a clap can be seen coming, and how far that is
local GOLD, PALE, DIM = Color3.fromRGB(255, 206, 120), Color3.fromRGB(255, 246, 220), Color3.fromRGB(120, 96, 66)
local live = nil
local step
local function audio(n, at, o) local M = Theme.audio() if M and M.play then local ok, h = pcall(M.play, n, at, o) if ok then return h end end return nil end
local function round(f, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(r or 1, 0) c.Parent = f return f end
local function frame(parent, size, color, clear)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Size, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = Vector2.new(0.5, 0.5), size, color, clear or 0, 0
	f.Parent = parent
	return f
end
local function stop()
	local w = live
	live = nil
	if not w then return end
	RunService:UnbindFromRenderStep("Jig")
	if w.sound then pcall(function() w.sound:stop(0.4) end) end
	w.gui:Destroy()
	w.folder:Destroy()
end
local function face(w)
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.DisplayOrder, g.IgnoreGuiInset = "Jig", false, 6, false
	local b = Instance.new("TextButton") -- the whole string is the button: nobody looks for a button while he is listening
	b.AnchorPoint, b.Position, b.Size, b.BackgroundTransparency, b.Text, b.Selectable, b.AutoButtonColor = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.74, 0), UDim2.fromOffset(WIDE + 150, 150), 1, "", false, false
	b.Parent = g
	b.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then Jig.clap() end end) -- as the thumb lands, not as it leaves
	local back = round(frame(b, UDim2.fromOffset(WIDE + 90, 64), Color3.fromRGB(20, 14, 10), 0.45))
	back.Position = UDim2.fromScale(0.5, 0.5)
	local line = frame(b, UDim2.fromOffset(WIDE, 2), GOLD, 0.55)
	line.Position = UDim2.fromScale(0.5, 0.5)
	local ring = round(frame(b, UDim2.fromOffset(56, 56), GOLD, 1))
	ring.Position = UDim2.new(0.5, -WIDE / 2, 0.5, 0)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness, edge.Parent = GOLD, 4, ring
	local dots = {}
	for i = 1, 7 do
		dots[i] = round(frame(b, UDim2.fromOffset(22, 22), GOLD, 0))
		dots[i].Visible = false
	end
	if Controls.device ~= "touch" then pcall(Theme.glyph, b, "Cast", 75, 128, 34) end
	-- a television is looked at from the sofa: as tall a share of it as of a phone
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
	local scale = Instance.new("UIScale")
	scale.Scale = math.clamp((view and view.Y or 720) / 700, 0.85, 1.7)
	scale.Parent = b
	local C, F = Theme.C, Theme.F
	local mid = (WIDE + 150) / 2
	local say = Theme.text(b, if Controls.device == "touch" then "Tap when the light is in the ring" else "Clap when the light is in the ring", mid - 220, -8, 440, 40, { font = F.head, size = 27, color = C.cream, align = "c", v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.4 })
	local many = Theme.text(b, "", mid - 120, 112, 380, 34, { font = F.head, size = 22, color = C.paperLight, align = "c", v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.4 })
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return g, b, ring, edge, dots, say, many
end
local function begin(v)
	stop()
	local q = string.split(v, "|")
	local at = V3(tonumber(q[2]) or 0, tonumber(q[3]) or 0, tonumber(q[4]) or 0)
	local f = Instance.new("Folder")
	f.Name = "JigThings"
	local w: any = { t0 = tonumber(q[1]) or 0, at = at, folder = f, next = 1, flash = 0, row = 0, said = {} }
	local mesh = RS:FindFirstChild("Meshes")
	w.fiddle, w.bow = Rig.new("cast_fiddle", {}, f, mesh), Rig.new("cast_bow", {}, f, mesh)
	f.Parent = workspace
	w.gui, w.board, w.ring, w.edge, w.dots, w.say, w.many = face(w)
	live = w
	RunService:BindToRenderStep("Jig", Enum.RenderPriority.Camera.Value + 8, step) -- after his body has been put in its place
end
function Jig.isUp() return live ~= nil and (workspace:GetServerTimeNow() - live.t0) > 0.5 end
function Jig.clap()
	local w = live
	if not w then return end
	local t = workspace:GetServerTimeNow() - w.t0
	if t < Plan.IN - 0.6 or t - (w.pressed or -1) < 0.09 then return end
	w.pressed = t
	local i, how = Plan.judge(t, w.next)
	audio("fv_clap" .. math.random(1, 6), nil, { vol = if how == 2 then 0.9 else 0.6, pitch = if how == 0 then 0.8 else 1 })
	if how == 0 then
		w.row, w.flash, w.tone = 0, 1, DIM
		Net.send("MissionInput", "jig", { i = w.next, how = 0 })
		return
	end
	w.next = i + 1
	w.row += 1
	w.flash, w.tone = 1, if how == 2 then PALE else GOLD
	Controls.rumble(0.15, if how == 2 then 0.7 else 0.35, 0.07)
	Net.send("MissionInput", "jig", { i = i, how = how })
end
-- the fiddle lies on his collar bone on the left and runs out to that hand; the bow lies across it near the bridge
local function hold(w)
	if not w.who or not w.who.Parent then
		w.who = nil
		local all = workspace:FindFirstChild("Actors")
		for _, a in all and all:GetChildren() or {} do if a:GetAttribute("Anim") == "jigplay" and (a.Position - w.at).Magnitude < 12 then w.who = a end end
	end
	local rig = w.who and w.who:GetAttribute("Anim") == "jigplay" and Actors.rigOf(w.who)
	local L, R, H = rig and rig:boneCF("HandL"), rig and rig:boneCF("HandR"), rig and rig:boneCF("Neck")
	if not (L and R and H and w.fiddle and w.bow) then
		if w.fiddle then w.fiddle:apply(CF(0, -300, 0)) end
		if w.bow then w.bow:apply(CF(0, -300, 0)) end
		return
	end
	local fiddle, bow = Plan.place(L, R, H, w.who.CFrame.Rotation)
	w.fiddle:apply(fiddle)
	w.bow:apply(bow)
end
function step(dt)
	local w = live
	if not w then return end
	local t = workspace:GetServerTimeNow() - w.t0
	if t > Plan.LONG + 2 then return stop() end
	if t >= 0 and not w.sound and not w.silent then
		w.sound = audio("jig", w.at, {})
		w.silent = w.sound == nil
		if w.sound and t > 0.15 then pcall(function() w.sound.e.sound.TimePosition = t end) end -- somebody who came late hears it where it is
	end
	if w.sound and not w.heard and t > 1.2 then -- has it really come? A sound still in review at Roblox never loads
		w.heard = true
		local ok, there = pcall(function() return w.sound.e.sound.IsLoaded end)
		if ok and there == false then w.silent = true end
	end
	if w.silent and t >= Plan.IN then -- the bells know it too
		local i = math.floor((t - Plan.IN) * 6) + 1
		if i ~= w.note and Plan.tune[i] then
			w.note = i
			if Plan.tune[i] < 99 then
				if w.bell then pcall(function() w.bell:stop(0.3) end) end -- or they would all ring at once
				w.bell = audio("bell_counter_1", w.at, { vol = if i % 3 == 1 then 0.5 else 0.3, pitch = 0.8 * 2 ^ (Plan.tune[i] / 12), vary = 0 })
			end
		end
	end
	hold(w)
	while Plan.beats[w.next] and t > Plan.beats[w.next] + Plan.GOOD do -- that one is gone
		if t > Plan.IN + 2 then Net.send("MissionInput", "jig", { i = w.next, how = 0 }) end -- the first two are for finding out what this is
		w.next += 1
		w.row = 0
	end
	local n = 0
	for i = w.next, math.min(w.next + #w.dots - 1, #Plan.beats) do
		local ahead = Plan.beats[i] - t
		if ahead > AHEAD then break end
		n += 1
		local d = w.dots[n]
		local near = 1 - math.clamp(ahead / AHEAD, 0, 1)
		d.Visible = true
		d.Position = UDim2.new(0.5, -WIDE / 2 + WIDE * ahead / AHEAD, 0.5, 0)
		d.BackgroundTransparency = 0.75 - 0.75 * math.min(1, near * 3)
		d.BackgroundColor3 = if math.abs(ahead) <= Plan.BEST then PALE else GOLD
	end
	for i = n + 1, #w.dots do w.dots[i].Visible = false end
	w.flash = math.max(0, w.flash - dt * 4)
	-- what there is to say about it: how to, then how many it has caught
	local word = if t < Plan.IN + 3.2 and w.row < 3 then nil elseif w.row >= 12 then `{w.row} in a row` else ""
	if word and word ~= w.word then w.word = word w.say.Text = word end
	local n2 = workspace:GetAttribute("JigHands") or 0
	if n2 ~= w.count then
		w.count = n2
		w.many.Text = if n2 == 0 then "" elseif n2 == 1 then "Somebody's foot is going" elseif n2 < 5 then `{n2} of them have joined in` else `{n2} dancing. The whole road!`
	end
	local s = 56 + 26 * w.flash + math.min(w.row, 20) * 0.5
	w.ring.Size = UDim2.fromOffset(s, s)
	w.ring.BackgroundColor3, w.ring.BackgroundTransparency = w.tone or GOLD, 1 - 0.6 * w.flash
	w.edge.Color = GOLD:Lerp(w.tone or GOLD, w.flash)
	if t > Plan.IN + Plan.BARS + 0.6 then w.board.Visible = false end
end
function Jig.start()
	local function changed()
		local v = workspace:GetAttribute("Jig")
		if type(v) == "string" then
			local ok, e = pcall(begin, v)
			if not ok then warn("[Jig] " .. tostring(e)) stop() end
		else
			stop()
		end
	end
	workspace:GetAttributeChangedSignal("Jig"):Connect(changed)
	Controls.pressed:Connect(function(action) if live and (action == "Cast" or action == "Interact" or action == "Jump") then Jig.clap() end end)
	changed()
end
return Jig
