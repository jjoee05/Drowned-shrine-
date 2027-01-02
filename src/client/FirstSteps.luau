--!nonstrict
-- THE FIRST STEPS: one wakes on the forest road and has never held this game. How to look, then how to walk: a thumb of light on a phone, the two sticks of a pad, the mouse and its keys. Each goes as soon as it has been done. Owner: hands. When: Shared/FirstDay
-- FirstSteps.start(canvas, view)     view() → how visible the HUD is, its size in design pixels, its scale (client/Hud gives it)
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local First = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").FirstDay)
local ClientState = require("./ClientState")
local Controls = require("./Controls")
local Camera = require("./Camera")
local Theme = require("./UI/Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local M = {}
local SAY = { look = { touch = "Slide here to look around", gamepad = "Look around", keyboard = "Move the mouse to look around" }, walk = { touch = "Push up here to walk to the light", gamepad = "Walk to the light", keyboard = "Press W to walk to the light" } }
M.SAY = SAY
local root, made, turned, gone, lastLook, lastAt, out, now, t = nil, nil, 0, 0, nil, nil, 0, nil, 0
local sin, max = math.sin, math.max
local function disc(p, size, color, tr, z) return box(p, 0, 0, size, size, { color = color, trans = tr, corner = 0.5, anchor = { 0.5, 0.5 }, z = z }) end
local function build(canvas, kind, device)
	if root then root:Destroy() end
	root = box(canvas, 0, 0, 10, 10, { name = "FirstSteps", z = 20 })
	root.BackgroundTransparency = 1
	made = { kind = kind, device = device }
	local line = box(root, 0, 0, 760, 76, { anchor = { 0.5, 0.5 }, z = 2 })
	line.BackgroundTransparency = 1
	box(line, -60, 0, 880, 74, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = { 1, 0.2, 0.1, 0.2, 1 }, z = 1 })
	text(line, SAY[kind][device] or SAY[kind].keyboard, 0, 0, 760, 74, { font = F.head, size = 46, color = C.cream, align = "c", v = "m", scaled = true, min = 30, z = 3 })
	made.line = line
	if device == "touch" then
		made.ring = disc(root, 210, C.shadow, 0.55, 2)
		Theme.stroke(made.ring, 5, C.honey, 0.15)
		made.tail = {}
		for i = 1, 6 do made.tail[i] = disc(root, 74 - i * 7, Theme.hex("#ffe2a8"), 0.55 + i * 0.06, 3) end
		made.tip = disc(root, 88, Theme.hex("#fff4d8"), 0.12, 4)
		Theme.stroke(made.tip, 9, C.honey, 0.5)
	elseif device == "gamepad" then
		for i = 1, 2 do -- the two sticks as they lie on the pad: left high, right low. Only the one that is meant is bright
			local on = (kind == "walk") == (i == 1)
			local p = disc(root, 132, C.shadow, if on then 0.2 else 0.65, 2)
			Theme.stroke(p, if on then 6 else 3, if on then C.honey else C.brassDark, if on then 0 else 0.4)
			local k = box(p, 66, 66, 76, 76, { color = if on then C.cream else C.brassDark, corner = 0.5, anchor = { 0.5, 0.5 }, z = 3, trans = if on then 0 else 0.4 })
			Theme.stroke(k, 4, C.shadow, 0.3)
			made[i] = { p = p, k = k, on = on }
		end
	elseif kind == "walk" then
		made.keys = {}
		for i, q in { { "W", 0, -1 }, { "A", -1, 0 }, { "S", 0, 0 }, { "D", 1, 0 } } do
			local k = box(root, 0, 0, 74, 74, { color = C.cream, trans = if i == 1 then 0 else 0.55, corner = 14, anchor = { 0.5, 0.5 }, stroke = 4, strokeColor = if i == 1 then C.honey else C.shadow, z = 3 })
			text(k, q[1], 0, 0, 74, 74, { font = F.bold, size = 42, color = C.ink or C.shadow, align = "c", v = "m", z = 4 })
			made.keys[i] = { k = k, x = q[2] * 84, y = q[3] * 84 }
		end
	else
		made.mouse = box(root, 0, 0, 78, 116, { color = C.cream, corner = 38, anchor = { 0.5, 0.5 }, stroke = 5, strokeColor = C.honey, z = 3 })
		box(made.mouse, 39, 30, 8, 26, { color = C.shadow, corner = 4, anchor = { 0.5, 0.5 }, z = 4 })
	end
end
local function at(f, x, y) f.Position = UDim2.fromOffset(x, y) end
function M.draw(size, a) -- size = the HUD in design pixels, a = how much it is there
	local W, H = size.X, size.Y
	local cy = H * 0.86 -- low: the light he is to walk to stands in the middle of the picture
	local lx = W / 2
	local d = made.device
	local s, u = sin(t * 2.6), (t * 0.75) % 1
	local off = (1 - a) * 260
	if d == "touch" then
		local look = made.kind == "look"
		local x, y = if look then W * 0.74 else 104 * H / 390, if look then H * 0.56 else H - 104 * H / 390
		at(made.ring, x, y + off)
		local push = math.clamp(u / 0.55, 0, 1)
		push = push * push * (3 - 2 * push)
		local function p(k) if look then return x + 130 * sin(t * 2.6 - k), y end local q = math.clamp(push - k * 0.5, 0, 1) return x, y - 92 * q end
		local tx, ty = p(0)
		at(made.tip, tx, ty + off)
		for i, e in made.tail do local ex, ey = p(i * 0.13) at(e, ex, ey + off) end
		lx, cy = if look then W * 0.74 else max(W * 0.36, 470), if look then H * 0.56 + 170 else H - 104 * H / 390 - 190
		lx = math.min(lx, W - 420)
	elseif d == "gamepad" then
		for i, e in { made[1], made[2] } do
			at(e.p, W / 2 + (if i == 1 then -110 else 110), cy - 130 + (if i == 1 then -18 else 18) + off)
			local kx, ky = 0, 0
			if e.on then if made.kind == "look" then kx = s * 30 else ky = -30 * math.clamp(sin(t * 2.6) * 1.6, 0, 1) end end
			at(e.k, 66 + kx, 66 + ky)
		end
	elseif made.keys then
		for i, e in made.keys do
			at(e.k, W / 2 + e.x, cy - 120 + e.y + off)
			if i == 1 then local q = 74 - 8 * max(0, s) e.k.Size = UDim2.fromOffset(q, q) end
		end
	else at(made.mouse, W / 2 + s * 90, cy - 130 + off) end
	at(made.line, lx, cy + off)
end
function M.step(dt, canvas, view)
	t += dt
	local cam = workspace.CurrentCamera
	local free = Controls.context == "play" and Camera.mode == "play" and not Camera.uiMode
	local d = ClientState.data
	if First.tut(d) ~= "come" then
		turned, gone, lastLook, lastAt = 0, 0, nil, nil
	elseif free and cam then
		local l = cam.CFrame.LookVector
		if lastLook then turned += math.acos(math.clamp(l:Dot(lastLook), -1, 1)) end
		lastLook = l
		local c = Players.LocalPlayer.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r then
			local p = r.Position * Vector3.new(1, 0, 1)
			if lastAt and (p - lastAt).Magnitude < 4 then gone += (p - lastAt).Magnitude end -- a jump is no walk
			lastAt = p
		end
	else lastLook, lastAt = nil, nil end
	local title = require("./DayChapter")
	local want = if free and not (title.due and title.due()) then First.step(d, turned, gone) else nil -- never under the chapter's name
	local seen, size = view()
	if want ~= now and out > 0.02 then out = max(0, out - dt * 4) -- the old one goes first
	elseif want ~= now then
		now = want
		t = 0
		if root then root:Destroy() root, made = nil, nil end
		if now then build(canvas, now, Controls.device or "keyboard") end
	elseif now then
		if made.device ~= (Controls.device or "keyboard") then build(canvas, now, Controls.device or "keyboard") end
		out = math.min(1, out + dt * 2.5)
	end
	if root and made then
		local a = out * out * (3 - 2 * out)
		M.draw(size, a)
		root.Visible = out > 0.02 and seen > 0.3
	end
end
function M.debug() return now, turned, gone, out end
function M.start(canvas, view) RunService.Heartbeat:Connect(function(dt) M.step(math.min(dt, 0.1), canvas, view) end) end
return M
