--!nonstrict
-- THE THIRTEEN SHIELDS, on this screen. Owner: front. Rules: Shared/HallShields. Each player sees his own: a shield is sooty and its lamp cold until he has found that maker's shop on Lantern Lane.
-- The first time he comes near the hearth in a visit the lamps he has earned catch one after the other, each with its note; one found since then catches by itself. When all thirteen burn they flare once together.
--   HallShields.changed:Connect(fn(what, i))  "lit", i   "all"       HallShields.count()
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Rules = require(Shared.HallShields)
local Signal = require(Shared.Signal)
local M = { changed = Signal.new() }
local ClientState, Audio
local SOOT, COLD = Color3.fromRGB(24, 21, 19), Color3.fromRGB(66, 55, 42)
local map: any, pieces, bound, look = nil, 0, nil, 0
local S = { hour = 0, near = false, wait = 0, gap = 0, since = {}, count = 0, all = nil, told = false }
local function sound(name, at, vol, pitch) if Audio and Audio.play then pcall(Audio.play, name, at, { vol = vol, pitch = pitch }) end end
local function full(p) -- the colour it was built in, however often we look
	local c = p:GetAttribute("FullC")
	if not c then c = p.Color p:SetAttribute("FullC", c) end
	return c
end
local function bind(m)
	local b = { shields = {}, lights = {} }
	for i = 1, Rules.N do
		local g, l = m:FindFirstChild("Prop_hall_shield_" .. i, true), m:FindFirstChild("ShieldLamp" .. i, true)
		if not g then return nil end
		local q = { parts = {}, flames = {}, drawn = nil }
		for _, p in g:GetDescendants() do
			if p:IsA("BasePart") then
				local n = tostring(p:GetAttribute("Mesh") or p.Name)
				table.insert(q.parts, { p = p, full = full(p), dark = if string.find(n, "field") then full(p):Lerp(SOOT, 0.86) else COLD, gilt = string.find(n, "charge") ~= nil })
				q.at = q.at or p.Position
			end
		end
		if l then for _, p in l:GetDescendants() do if p:IsA("BasePart") and string.find(tostring(p:GetAttribute("Mesh") or p.Name), "flame") then table.insert(q.flames, p) end end end
		b.shields[i] = q
	end
	for _, d in m:GetDescendants() do if d:IsA("Light") and d.Parent:HasTag("ShieldLight") then table.insert(b.lights, { l = d, full = d:GetAttribute("Full") or d.Brightness }) d:SetAttribute("Full", b.lights[#b.lights].full) end end
	b.at = b.shields[13].at
	return b
end
local WHITE = Color3.fromRGB(255, 236, 190)
local function draw(i, k, flare)
	local q = bound.shields[i]
	local key = math.floor(k * 100) * 1000 + math.floor(flare * 100)
	if q.drawn == key then return end
	q.drawn = key
	for _, o in q.parts do
		local c = o.dark:Lerp(o.full, k)
		o.p.Color = if o.gilt then c:Lerp(WHITE, flare * 0.8) else c
	end
	for _, f in q.flames do f.Transparency = if k > 0.02 then 0 else 1 end
end
function M.count() return S.count end
function M.step(dt)
	S.hour += dt
	look -= dt
	if look <= 0 then
		look = 0.7
		local m = workspace:FindFirstChild("Area_hall")
		local n = m and #m:GetDescendants() or 0
		if m ~= map or n ~= pieces then
			if m ~= map then S.near, S.since, S.all, S.told = false, {}, nil, false end -- a new visit: they catch again
			map, pieces = m, n
			bound = m and bind(m) or nil
		end
	end
	if not bound then return end
	local me = Players.LocalPlayer
	local lit, n = Rules.read(me and me:GetAttribute("Makers"), ClientState.data.flags)
	S.count = n
	local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
	if not S.near and eye and (eye - bound.at).Magnitude < 62 then S.near, S.gap = true, Rules.WAIT end
	if S.near then
		S.gap -= dt
		if S.gap <= 0 then
			for i = 1, Rules.N do
				if lit[i] and not S.since[i] then
					S.since[i] = S.hour
					local k = 0
					for _ in S.since do k += 1 end
					S.gap = if k >= Rules.N - 1 then Rules.LAST else Rules.EACH
					sound("match_light", bound.shields[i].at, 0.5, 1)
					sound("unicorn_chime", bound.shields[i].at, 0.35, 0.7 + 0.05 * k) -- each a little higher than the last
					M.changed:Fire("lit", i)
					break
				end
			end
		end
	end
	local sum, together = 0, 0
	if n == Rules.N and not S.told then
		local every = true
		for i = 1, Rules.N do if not S.since[i] or S.hour - S.since[i] < 1.4 then every = false end end
		if every then
			S.told, S.all = true, S.hour
			sound("ward_up", bound.at, 0.7, 0.8)
			M.changed:Fire("all")
		end
	end
	if S.all then together = math.exp(-(S.hour - S.all) * 1.3) * math.min(1, (S.hour - S.all) * 5) end
	for i = 1, Rules.N do
		if S.since[i] and not lit[i] then S.since[i] = nil end -- another save
		local k, flare = 0, 0
		if S.since[i] then k, flare = Rules.take(S.hour - S.since[i]) end
		sum += k
		draw(i, k, math.max(flare, together))
	end
	for j, q in bound.lights do q.l.Brightness = q.full * (0.22 + 0.78 * sum / Rules.N + 0.5 * together) * (1 + 0.03 * math.sin(S.hour * 7 + j)) end
end
function M.debug() return S, bound end
function M.init()
	ClientState = require(script.Parent.ClientState)
	local a = script.Parent:FindFirstChild("Audio")
	local ok, r = pcall(function() return a and require(a) end)
	Audio = ok and r or nil
end
function M.start() local warned RunService.RenderStepped:Connect(function(dt) local ok, e = pcall(M.step, dt) if not ok and not warned then warned = true warn("[HallShields] " .. tostring(e)) end end) end
return M
