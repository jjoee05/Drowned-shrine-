--!nonstrict
-- MAGS' THREE THIMBLES on this screen (Shared/Cups). workspace attribute Thimbles = "seed|round|t0|x|y|z|yaw|pick|picked at", nil = put away. Built when she takes them out, gone when she goes: costs nothing otherwise, not even a look. Owner: cast.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Cups = require(Shared.Cups)
local Theme = require("./UI/Theme")
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local T = {}
local WIDE, BIG, RISE = 0.95, 1.08, 0.66
local live = nil
local function sound(n, at, vol, pitch) local M = Theme.audio() if M and M.play then pcall(M.play, n, at, { vol = vol, pitch = pitch }) end end
local step
local function stop()
	if not live then return end
	live.folder:Destroy()
	live = nil
	RunService:UnbindFromRenderStep("Thimbles")
end
local function build()
	local f = Instance.new("Folder")
	f.Name = "Thimbles"
	local w = { folder = f, rigs = {}, heard = 0, age = 0 }
	for k = 1, 3 do
		w.rigs[k] = Rig.new("craft_thimble", { scale = BIG }, f, RS:FindFirstChild("Meshes"))
		if not w.rigs[k] then return f:Destroy() end
	end
	local p = Instance.new("Part") -- the luck: a grain of light, no more
	p.Name, p.Shape, p.Material, p.Color, p.Size = "Luck", Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(255, 214, 120), V3(0.24, 0.24, 0.24)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 205, 120), 7, 0, false
	l.Parent = p
	p.Parent = f
	w.luck, w.light = p, l
	f.Parent = workspace
	return w
end
local function read(v)
	local q = string.split(v, "|")
	local n = {}
	for i, s in q do n[i] = tonumber(s) or 0 end
	if not live then
		live = build()
		if not live then return end
		RunService:BindToRenderStep("Thimbles", Enum.RenderPriority.Camera.Value + 6, step)
	end
	local w = live
	local key = q[1] .. "|" .. q[2] .. "|" .. q[3]
	if w.key ~= key then w.key, w.plan, w.heard, w.opened = key, Cups.plan(n[1], n[2]), 0, nil end
	w.t0, w.base = n[3], CF(n[4], n[5], n[6]) * A(0, n[7], 0)
	w.pick, w.pickAt = if n[8] > 0 then n[8] else nil, n[9]
end
function step(dt)
	local w = live
	if not w or not w.plan then return end
	local now = workspace:GetServerTimeNow()
	local t, plan = now - w.t0, w.plan
	w.age += dt
	local rise = math.clamp(w.age / 0.7, 0, 1) -- they come up out of her bag one after another
	local since = if w.pick then now - w.pickAt else nil
	local shine, lucky = 0, nil
	for k = 1, 3 do
		local x, y, z, tip = Cups.at(plan, k, t)
		local spot = math.floor(x + 2.5)
		local up = Cups.lift(plan, k, t, spot, w.pick, since)
		local on = math.clamp(rise * 2 - (k - 1) * 0.5, 0, 1)
		local breathe = 0.025 * math.sin(now * 1.7 + k * 2.1)
		local at = w.base * CF(-x * WIDE, y + breathe - (1 - on) * 1.2, -z)
		-- his left is our right: the base looks the way she looks, and slot 1 is on the left of whoever faces her
		w.rigs[k]:apply(at * CF(0, up * RISE, 0) * A(-up * 0.55, 0, tip))
		if k == plan.start then shine, lucky = up, at end
	end
	w.luck.CFrame = lucky * CF(0, 0.2 + 0.05 * math.sin(now * 5), 0)
	w.luck.Transparency = if shine > 0.03 then 0 else 1
	w.light.Brightness = 1.6 * shine * (0.85 + 0.15 * math.sin(now * 9))
	local i = math.floor((t - plan.shown) / plan.each) + 1 -- each swap has its little ring of brass, higher as it gets faster
	if t > plan.shown and i > w.heard and plan.swaps[i] then
		w.heard = i
		sound("teacup", w.base.Position, 0.22, 1.35 + 0.05 * (i % 3) + 0.25 * (0.62 - plan.each))
	end
	if since and since > 0 and not w.opened then
		w.opened = true
		sound(if w.pick == plan.last then "sparkle" else "teacup", w.base.Position, 0.5, if w.pick == plan.last then 1.1 else 0.6)
	end
end
function T.start()
	local function changed()
		local v = workspace:GetAttribute("Thimbles")
		if type(v) == "string" then
			local ok, e = pcall(read, v)
			if not ok then warn("[Thimbles] " .. tostring(e)) stop() end
		else
			stop()
		end
	end
	workspace:GetAttributeChangedSignal("Thimbles"):Connect(changed)
	changed()
end
return T
