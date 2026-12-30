--!nonstrict
-- Small instruments for the Hud, drawn from frames with UI/Theme: hold ring, sky dial, purse, wax icons, portraits. Sizes are design pixels of a 1920×1080 screen. Owner: controls.
local RS = game:GetService("ReplicatedStorage")
local Theme = require("../UI/Theme")
local Draw = require("../UI/Draw")
local Maths = require("./Maths")
local C, F, box, line, hex = Theme.C, Theme.F, Theme.box, Theme.line, Theme.hex
local Kit = {}

-- a ring that fills clockwise from the top; returns set(0..1), frame
function Kit.ring(parent, cx, cy, d, thick, color, z)
	local f = box(parent, cx, cy, d + thick * 2, d + thick * 2, { anchor = { 0.5, 0.5 }, z = z or 1, name = "Ring" })
	local grads = {}
	for i = 0, 1 do
		local half = box(f, i * (d / 2 + thick), 0, d / 2 + thick, d + thick * 2, { clip = true })
		local c = box(half, if i == 0 then thick else -d / 2, thick, d, d, { corner = 0.5 })
		local s = Theme.stroke(c, thick, color)
		local g = Theme.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = s })
		grads[i] = { g = g, half = half }
	end
	local function set(v)
		local a = math.clamp(v, 0, 1) * 360
		grads[1].half.Visible, grads[0].half.Visible = a > 0.5, a > 180
		grads[1].g.Rotation = math.min(a, 180)
		grads[0].g.Rotation = math.max(a, 180)
	end
	set(0)
	return set, f
end

-- the sky over Crookwick behind a brass horizon. Nothing in it is turned (clipping and turning do not mix): sun and moon are carried along the arc.
function Kit.dial(parent, x, y, d)
	local f = box(parent, x, y, d, d, { name = "Dial" })
	box(f, d * 0.04, d * 0.07, d, d, { color = C.shadow, trans = 0.6, corner = 0.5, z = 1 })
	local sky = box(f, 0, 0, d, d, { grad = { C.night, C.dusk }, corner = 0.5, z = 2 })
	local grad = sky:FindFirstChildOfClass("UIGradient")
	local stars = {}
	local r = Theme.rng(11)
	for i = 1, 9 do stars[i] = box(sky, d * (0.5 + r(-0.36, 0.36)), d * r(0.12, 0.4), 4, 4, { color = C.paperLight, corner = 0.5, trans = 1 }) end
	local sun = box(f, 0, 0, d * 0.24, d * 0.24, { anchor = { 0.5, 0.5 }, z = 3 })
	for i = 0, 11 do -- rays as beads
		local a = i / 12 * math.pi * 2
		local q = d * (if i % 2 == 0 then 0.035 else 0.022)
		box(sun, d * 0.12 + math.cos(a) * d * 0.155, d * 0.12 + math.sin(a) * d * 0.155, q, q, { anchor = { 0.5, 0.5 }, color = C.brassLight, corner = 0.5 })
	end
	box(sun, d * 0.02, d * 0.02, d * 0.2, d * 0.2, { grad = { hex("#fff3c0"), hex("#ffc457") }, corner = 0.5 })
	local moon = box(f, 0, 0, d * 0.2, d * 0.2, { anchor = { 0.5, 0.5 }, z = 3 })
	box(moon, 0, 0, d * 0.2, d * 0.2, { grad = { hex("#f6f1de"), hex("#c8cfe0") }, corner = 0.5 })
	for _, m in { { 0.05, 0.04, 0.05 }, { 0.11, 0.09, 0.035 }, { 0.05, 0.12, 0.03 } } do box(moon, d * m[1], d * m[2], d * m[3], d * m[3], { color = hex("#a9b2c9"), trans = 0.35, corner = 0.5 }) end
	-- dark ground, a gold horizon, the number of the day
	local plate = box(f, 0, 0, d, d, { corner = 0.5, z = 4, color = Color3.new(1, 1, 1) })
	Theme.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.gilt), ColorSequenceKeypoint.new(0.565, C.gilt), ColorSequenceKeypoint.new(0.57, C.glass), ColorSequenceKeypoint.new(1, C.glassLow) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(0.555, 0), NumberSequenceKeypoint.new(1, 0) }), Parent = plate })
	Theme.stroke(box(f, 0, 0, d, d, { corner = 0.5, z = 7 }), 2.5, C.gilt, 0.05)
	Theme.stroke(box(f, -5, -5, d + 10, d + 10, { corner = 0.5, z = 7 }), 1.2, C.gilt, 0.7)
	local word = Theme.text(f, "", d * 0.12, d * 0.575, d * 0.76, d * 0.17, { font = F.head, size = d * 0.16, align = "c", v = "m", color = C.gilt, z = 6, scaled = true })
	local num = Theme.text(f, "", d * 0.2, d * 0.71, d * 0.6, d * 0.22, { font = F.head, size = d * 0.2, align = "c", v = "m", color = C.cream, z = 6, scaled = true })
	local at, moonness = nil, nil
	-- t = 0 (rising in the west of the plate) … 1 (setting); night = 0..1; tint = top and bottom colour of the sky
	local function set(t, night, top, low)
		at, moonness = t, night
		local a = math.pi * (1 - t)
		local px, py = d * 0.5 + math.cos(a) * d * 0.33, d * 0.56 - math.sin(a) * d * 0.36
		sun.Position, moon.Position = UDim2.fromOffset(px, py + night * d * 0.7), UDim2.fromOffset(px, py + (1 - night) * d * 0.7)
		sun.Visible, moon.Visible = night < 0.6, night > 0.4
		grad.Color = ColorSequence.new(top, low)
		for i, s in stars do s.BackgroundTransparency = 1 - math.clamp(night * 1.4 - 0.4, 0, 1) * (0.55 + 0.4 * math.sin(i * 2.4 + t * 40)) end
	end
	return { frame = f, set = set, word = word, num = num }
end

-- a leather purse with a drawstring
function Kit.purse(parent, x, y, s)
	local f = box(parent, x, y, s, s, { name = "Purse" })
	local lea, dk = hex("#8a5a33"), hex("#4a2c17")
	box(f, s * 0.12, s * 0.9, s * 0.8, s * 0.12, { color = C.shadow, trans = 0.65, corner = 0.5, z = 1 })
	local sack = box(f, s * 0.08, s * 0.32, s * 0.84, s * 0.64, { grad = { hex("#a8713f"), lea, dk }, gradRot = 70, corner = 0.42, z = 2, stroke = 2, strokeColor = hex("#2a170a"), strokeTrans = 0.2 })
	for i = -1, 1 do line(sack, s * (0.42 + i * 0.13), s * 0.04, s * (0.42 + i * 0.2), s * 0.26, 2, dk, { trans = 0.35, round = true }) end
	box(f, s * 0.22, s * 0.1, s * 0.56, s * 0.25, { grad = { hex("#b57f4a"), lea }, corner = 0.35, z = 3, stroke = 2, strokeColor = hex("#2a170a"), strokeTrans = 0.3 })
	box(f, s * 0.24, s * 0.29, s * 0.52, s * 0.085, { grad = { C.brassLight, C.brass, C.brassDark }, corner = 0.5, z = 4 })
	Draw.coin(f, s * 0.72, s * 0.76, s * 0.4, 5)
	return f
end

-- a small picture pressed into a seal. icon = name, a letter, or nil (then the tone decides)
local marks = {}
function marks.coin(f, d) Draw.coin(f, d / 2, d / 2, d * 0.86, 2) end
function marks.clue(f, d, c)
	box(f, d * 0.42, d * 0.4, d * 0.44, d * 0.44, { anchor = { 0.5, 0.5 }, corner = 0.5, stroke = d * 0.09, strokeColor = c })
	line(f, d * 0.6, d * 0.6, d * 0.84, d * 0.84, d * 0.12, c, { round = true })
end
function marks.soot(f, d, c)
	for _, q in { { 0.36, 0.56, 0.4 }, { 0.62, 0.5, 0.46 }, { 0.48, 0.34, 0.34 } } do box(f, d * q[1], d * q[2], d * q[3], d * q[3], { anchor = { 0.5, 0.5 }, corner = 0.5, color = c }) end
end
function marks.wand(f, d, c)
	line(f, d * 0.2, d * 0.84, d * 0.56, d * 0.44, d * 0.11, c, { round = true })
	line(f, d * 0.56, d * 0.44, d * 0.7, d * 0.3, d * 0.06, c, { round = true })
	for i = 0, 2 do
		local a = -1.9 + i * 0.95
		line(f, d * 0.78 + math.cos(a) * d * 0.1, d * 0.22 + math.sin(a) * d * 0.1, d * 0.78 + math.cos(a) * d * 0.2, d * 0.22 + math.sin(a) * d * 0.2, d * 0.05, c, { round = true })
	end
end
function marks.tick(f, d, c)
	line(f, d * 0.22, d * 0.54, d * 0.42, d * 0.76, d * 0.12, c, { round = true })
	line(f, d * 0.42, d * 0.76, d * 0.8, d * 0.28, d * 0.12, c, { round = true })
end
function marks.cross(f, d, c)
	line(f, d * 0.27, d * 0.27, d * 0.73, d * 0.73, d * 0.12, c, { round = true })
	line(f, d * 0.73, d * 0.27, d * 0.27, d * 0.73, d * 0.12, c, { round = true })
end
function marks.bell(f, d, c)
	box(f, d * 0.5, d * 0.22, d * 0.44, d * 0.46, { anchor = { 0.5, 0 }, corner = 0.45, color = c })
	box(f, d * 0.5, d * 0.6, d * 0.66, d * 0.11, { anchor = { 0.5, 0 }, corner = 0.5, color = c })
	box(f, d * 0.5, d * 0.73, d * 0.15, d * 0.15, { anchor = { 0.5, 0 }, corner = 0.5, color = c })
end
function marks.heart(f, d, c)
	for _, x in { 0.36, 0.64 } do box(f, d * x, d * 0.38, d * 0.34, d * 0.34, { anchor = { 0.5, 0.5 }, corner = 0.5, color = c }) end
	box(f, d * 0.5, d * 0.5, d * 0.36, d * 0.36, { anchor = { 0.5, 0.5 }, rot = 45, corner = 3, color = c })
end
function marks.moon(f, d, c)
	box(f, d * 0.2, d * 0.2, d * 0.6, d * 0.6, { corner = 0.5, stroke = d * 0.07, strokeColor = c })
	box(f, d * 0.36, d * 0.32, d * 0.16, d * 0.16, { corner = 0.5, color = c })
	box(f, d * 0.56, d * 0.54, d * 0.1, d * 0.1, { corner = 0.5, color = c })
end
local toneMark = { good = "tick", bad = "cross", info = "bell" }
function Kit.seal(parent, cx, cy, d, tone, icon, z) -- a dark disc, a fine ring in the colour of the news, a light mark in it
	local col = ({ good = hex("#86c79a"), bad = hex("#e0685a") })[tone] or C.gilt
	local f = box(parent, cx, cy, d, d, { anchor = { 0.5, 0.5 }, grad = { C.glass, C.glassLow }, corner = 0.5, stroke = 2.5, strokeColor = col, strokeTrans = 0.1, z = z, name = "Seal" })
	if type(icon) == "string" and not marks[icon] and #icon <= 2 then
		Theme.text(f, icon, 0, 0, d, d, { font = F.head, size = d * 0.55, color = col, align = "c", v = "m", z = 5 })
	else
		local m = marks[icon] or marks[toneMark[tone] or "bell"]
		m(box(f, d * 0.23, d * 0.23, d * 0.54, d * 0.54, { z = 6 }), d * 0.54, col)
	end
	return f
end

-- a friend's face in a brass locket: the real apprentice model in their coat, or their initial while there is no model
function Kit.portrait(parent, x, y, d, player, coat)
	local ink = Theme.ink[coat] or Theme.ink[1]
	local f = box(parent, x, y, d, d, { name = "Portrait" })
	box(f, d * 0.05, d * 0.08, d, d, { color = C.shadow, trans = 0.6, corner = 0.5, z = 1 })
	local back = box(f, 0, 0, d, d, { grad = { Theme.shade(ink, 1.5), Theme.shade(ink, 0.55) }, gradRot = 75, corner = 0.5, stroke = 2.5, strokeColor = C.gilt, z = 2, clip = true })
	local letter = Theme.text(back, string.upper(string.sub(player.DisplayName, 1, 1)), 0, 0, d, d, { font = F.title, size = d * 0.62, color = C.paperLight, align = "c", v = "m" })
	local rim = box(f, d * 0.05, d * 0.05, d * 0.9, d * 0.9, { corner = 0.5, stroke = 2, strokeColor = ink, z = 5 })
	rim.Name = "Rim"
	local tint = box(f, 0, 0, d, d, { color = hex("#20242c"), trans = 1, corner = 0.5, z = 6 })
	task.spawn(function()
		local Shared = RS:WaitForChild("Shared")
		local Rig = require(Shared.Rig)
		if not Rig.exists("apprentice") then return end
		local meshes = RS:WaitForChild("Meshes", 10)
		for _ = 1, 100 do
			if not meshes or meshes:GetAttribute("Ready") or not f.Parent then break end
			task.wait(0.25)
		end
		if not f.Parent then return end
		local look = nil
		pcall(function() look = game:GetService("HttpService"):JSONDecode(player:GetAttribute("Look")) end)
		if not look then pcall(function() look = require(Shared:FindFirstChild("Looks")).pc(coat) end) end
		local vf = Theme.new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = hex("#9a8270"), LightColor = hex("#ffe6c4"), LightDirection = Vector3.new(0.6, -0.8, 1), ZIndex = 2 })
		Theme.corner(vf, 0.5)
		local ok, rig = pcall(Rig.new, "apprentice", look, vf, meshes)
		if not ok or not rig then return end
		local bones = rig.d.bones
		if bones.Neck then rig.pose.Neck = CFrame.Angles(0.04, 0.32, 0.03) end -- three-quarter view, chin up
		rig:solve(CFrame.identity)
		for _, it in rig.items do it.part.CFrame = rig.world[it.bone] * it.off end
		local head = bones.Head and rig.world.Head.Position or Vector3.new(0, 4.5, 0)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 26
		cam.CFrame = CFrame.lookAt(head + Vector3.new(0.2, 0.55, -4.6), head + Vector3.new(0, 0.42, 0))
		cam.Parent = vf
		vf.CurrentCamera = cam
		vf.Parent = back
		letter.Visible = false
	end)
	return { frame = f, down = function(on) Theme.tween(tint, 0.3, { BackgroundTransparency = if on then 0.35 else 1 }) end }
end

-- counts towards a number like coins being tipped out: quick at first, the last few one by one. Returns the new shown value.
function Kit.count(shown, goal, dt)
	local d = goal - shown
	if math.abs(d) < 0.5 then return goal end
	return shown + math.clamp(d * Maths.damp(6, dt), -math.abs(d), math.abs(d)) + (if d > 0 then 1 else -1) * math.min(math.abs(d) * 0.5, dt * 9)
end
return Kit
