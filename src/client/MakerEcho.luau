--!nonstrict
-- THE KEEPSAKES OF THE THIRTEEN, moving (owner: front; what each does: Shared/MakerEcho). The moment a lamp takes in the Lane (flags.makers, server/Game hook "maker") while this player is near it, the thing under that sign plays its piece.
-- Whoever comes back to a lit sign later hears it again, softer, once per visit. Looks and sound only.        MakerEcho.changed:Connect(fn(i))     MakerEcho.play(i, soft)
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Plan, Echo, Signal = require(Shared.DayMakers), require(Shared.MakerEcho), require(Shared.Signal)
local M = { changed = Signal.new() }
local CF, A = CFrame.new, CFrame.Angles
local ClientState, Audio
local DELAY = 1.5 -- the wick spits first (client/DayMakers)
local things: any, street, look = {}, nil, 0
local known: any, playing, away = nil, {}, {}
local function sound(name, at, vol, pitch) if Audio and Audio.play then pcall(Audio.play, name, at, { vol = vol, pitch = pitch }) end end
local function hook(i) return Plan.at(i) * CF(0, -3.06, -1.75) end
local function thing(i)
	local q = things[i]
	if q and q.list[1].Parent then return q end
	local g = street and street:FindFirstChild("Prop_day_left_" .. i, true)
	if not g then return nil end
	q = { list = {}, rest = {}, cfs = {} }
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(q.list, p)
			local r = p:GetAttribute("Rest") -- where it hung when the Lane was built, even if it is found in the middle of its piece
			if not r then r = p.CFrame p:SetAttribute("Rest", r) end
			table.insert(q.rest, r)
		end
	end
	if #q.list == 0 then return nil end
	things[i] = q
	return q
end
local function put(i, q, t)
	local nod, turn, sway, lift = Echo.pose(i, t)
	local h = hook(i)
	local m = h * CF(0, lift, 0) * A(0, turn, 0) * A(nod, 0, sway) * h:Inverse()
	for k, r in q.rest do q.cfs[k] = m * r end
	workspace:BulkMoveTo(q.list, q.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function M.play(i, soft, wait)
	if playing[i] then return false end
	playing[i] = { t = -(wait or 0), soft = soft }
	return true
end
function M.step(dt)
	look -= dt
	if look <= 0 then
		look = 0.3
		local s = workspace:FindFirstChild("Street")
		if s ~= street then street, things, playing = s, {}, {} end
		local lit = (ClientState.data.flags or {}).makers or {}
		local me = Players.LocalPlayer and Players.LocalPlayer.Character
		local root = me and me:FindFirstChild("HumanoidRootPart")
		local at = root and root.Position
		if street and at then
			for i in Plan.LIST do
				local d = (hook(i).Position - at).Magnitude
				if lit["m" .. i] then
					if known and not known[i] then
						if d < 45 then M.play(i, false, DELAY) away[i] = false end
					elseif d > 26 then away[i] = true
					elseif d < 11 and away[i] then
						away[i] = false
						M.play(i, true, 0.2)
					end
				end
			end
		end
		known = {}
		for i in Plan.LIST do known[i] = lit["m" .. i] and true or nil end
	end
	for i, p in playing do
		local q = thing(i)
		if not q then playing[i] = nil continue end
		local was = p.t
		p.t += dt
		if was <= 0 and p.t > 0 then M.changed:Fire(i) end
		for _, c in Echo.LIST[i].cues do if was < c[1] and p.t >= c[1] then sound(c[2], q.list[1].Position, c[4] * (if p.soft then 0.45 else 1), c[3]) end end
		put(i, q, p.t)
		if p.t >= Echo.LIST[i].len then playing[i] = nil end
	end
end
function M.init()
	ClientState = require(script.Parent.ClientState)
	local a = script.Parent:FindFirstChild("Audio")
	local ok, r = pcall(function() return a and require(a) end)
	Audio = ok and r or nil
end
function M.start() local warned RunService.RenderStepped:Connect(function(dt) local ok, e = pcall(M.step, math.min(dt, 0.1)) if not ok and not warned then warned = true warn("[MakerEcho] " .. tostring(e)) end end) end
return M
