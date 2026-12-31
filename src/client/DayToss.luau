--!nonstrict
-- HEADS UP: the coin he flips you (Shared/DayToss; the attribute Toss on our own player, server/DayToss). It turns over in the air, comes to you wherever you look, and shines when it can be had. One press, or a tap on it. Owner: day. Started by client/DayFair
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.DayToss)
local Net = require(Shared.Net)
local Controls = require("./Controls")
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local V3 = Vector3.new
local Toss = {}
local live = nil
local function sound(n, at, o) local A = Theme.audio() if A and A.play then pcall(A.play, n, at, o) end end
local function done() if live then live.part:Destroy() live = nil end end
function Toss.isUp() return live ~= nil end
function Toss.press()
	local w = live
	if not w or w.over then return end
	local how = Plan.judge(w.t)
	if w.t < 0.35 then return end -- a finger that was still on the button
	w.over = how
	Net.send("MissionInput", "toss", { t = w.t })
	if how > 0 then
		Controls.rumble(0.25, if how == 2 then 0.8 else 0.4, 0.09)
		sound("match_light", nil, { vol = 0.25, pitch = 1.9 })
		task.delay(0.16, done)
	end
end
local function begin(v: string)
	done()
	local q = string.split(v, "|")
	local at = V3(tonumber(q[2]) or 0, tonumber(q[3]) or 0, tonumber(q[4]) or 0)
	local p = Instance.new("Part") -- a big old penny, seen for a second: a cylinder is enough
	p.Name, p.Shape, p.Material, p.Color, p.Size = "TossCoin", Enum.PartType.Cylinder, Enum.Material.Metal, Color3.fromRGB(214, 164, 78), V3(0.035, 0.3, 0.3)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = CFrame.new(at)
	local b = Instance.new("BillboardGui")
	b.Size, b.AlwaysOnTop, b.LightInfluence, b.Active = UDim2.fromOffset(150, 150), true, 0, true
	local t = Instance.new("TextButton") -- a thumb is big, and so is this
	t.Size, t.BackgroundTransparency, t.Text, t.Selectable = UDim2.fromScale(1, 1), 1, "", false
	t.Activated:Connect(Toss.press)
	t.Parent = b
	local ring = Instance.new("Frame") -- closes on it, and is shut at the best moment
	ring.AnchorPoint, ring.Position, ring.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1
	local round, line = Instance.new("UICorner"), Instance.new("UIStroke")
	round.CornerRadius, line.Color, line.Thickness = UDim.new(1, 0), Color3.fromRGB(255, 220, 150), 3
	round.Parent, line.Parent, ring.Parent = ring, ring, b
	b.Parent = p
	p.Parent = workspace
	live = { part = p, from = at, t = 0, ring = ring, line = line }
	if Controls.device ~= "touch" then pcall(Theme.glyph, b, "Cast", 75, 128, 38) end
	sound("coin", at, { vol = 0.4, pitch = 1.5 })
end
local function step(dt)
	local w = live
	if not w then return end
	if ClientState.data.phase ~= "Day" then return done() end
	w.t += dt
	local cam = workspace.CurrentCamera.CFrame
	if w.over and w.over > 0 then w.part.CFrame = w.part.CFrame:Lerp(cam * CFrame.new(0.5, -1.4, -1.6), 0.4) return end
	local to = (cam * CFrame.new(0, -0.15, -2.6)).Position
	local u = w.t / Plan.FLY
	local p
	if u <= 1 and not w.over then p = Plan.at(w.from, to, u) w.last = p else -- past you, and down
		w.fall = (w.fall or 0) + dt
		w.last = w.last or to
		p = w.last - V3(0, 16 * w.fall * w.fall + 2 * w.fall, 0)
		if not w.ring.Parent then else w.ring:Destroy() end
		if w.fall > 0.62 then sound("coin", p, { vol = 0.3, pitch = 0.8 }) return done() end
	end
	w.part.CFrame = CFrame.new(p) * CFrame.Angles(0, w.t * 3, w.t * 21)
	if w.ring.Parent then
		local k = math.clamp((Plan.BEST - w.t) / Plan.BEST, 0, 1)
		local s = 46 + 100 * k
		w.ring.Size = UDim2.fromOffset(s, s)
		local how = Plan.judge(w.t)
		w.line.Color = if how == 2 then Color3.new(1, 1, 1) elseif how == 1 then Color3.fromRGB(255, 196, 84) else Color3.fromRGB(150, 128, 96)
		w.line.Thickness = if how == 0 then 2 else 5
	end
end
function Toss.start()
	local me = Players.LocalPlayer
	me:GetAttributeChangedSignal("Toss"):Connect(function()
		local v = me:GetAttribute("Toss")
		if type(v) == "string" then pcall(begin, v) end
	end)
	Controls.pressed:Connect(function(action) if action == "Cast" or action == "Interact" then Toss.press() end end)
	RunService:BindToRenderStep("DayToss", Enum.RenderPriority.Camera.Value + 11, function(dt)
		if not live then return end
		local ok, e = pcall(step, math.min(dt, 0.1))
		if not ok then warn("[DayToss] " .. tostring(e)) done() end
	end)
end
return Toss
