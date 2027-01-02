--!nonstrict
-- THE GUILD HALL'S DOOR on Lantern Lane. Owner: front. Rules: Shared/HallDoor. Parts: world/lib/hall_door (tags HallLeaf, HallChain, HallInside; lights HallLight; marker HallDoor).
-- Shut and dark until the server sets flags.hall. If that happens while this player is in the lane he sees it: the chain drops, the two leaves swing in, the light comes down the steps. Otherwise it simply stands open.
-- Looks only. Walking through is the server's (Nights): a prompt or a touch at the marker HallDoor.   HallDoor.changed:Connect(fn(what))  "opening" "open" "shut"     HallDoor.isOpen()
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Hall = require(Shared.HallDoor)
local Signal = require(Shared.Signal)
local HallDoor = { changed = Signal.new() }
local CF, A = CFrame.new, CFrame.Angles
local ClientState, Audio
local b: any, count, look = nil, nil, 0
local S = { t = nil, open = false, drawn = nil, hour = 0 }
local function sound(name, at, vol, pitch) if Audio and Audio.play then pcall(Audio.play, name, at, { vol = vol, pitch = pitch }) end end
local function parts(g) local l = {} for _, d in g:GetDescendants() do if d:IsA("BasePart") then table.insert(l, d) end end return l end
local function rest(l) local r = {} for i, p in l do r[i] = p.CFrame end return r end
local function bind(map)
	local n = { leaves = {}, lights = {}, flames = {}, inside = {}, notice = {}, names = {} }
	for _, d in map:GetDescendants() do
		if d:HasTag("HallLeaf") then
			local l = parts(d)
			table.insert(n.leaves, { hinge = d:GetAttribute("Hinge"), swing = d:GetAttribute("Swing"), key = if d:GetAttribute("Swing") > 0 then "a" else "b", list = l, rest = rest(l), cfs = {} })
		elseif d:HasTag("HallChain") then
			local l = parts(d)
			n.chain = { list = l, rest = rest(l), cfs = {} }
		elseif d:HasTag("HallName") then -- "Guild of Wandmakers": nobody has told us of a Guild yet. Until the letter it is a grey stone with something cut in it once (old PM, 2 Jan)
			for _, p in parts(d) do if string.find(tostring(p:GetAttribute("Mesh") or p.Name), "own$") then table.insert(n.names, p) end end -- the cut letters; the stone they are cut in stays
		elseif d:HasTag("HallInside") then
			for _, p in parts(d) do table.insert(n.inside, { p = p, full = p:GetAttribute("FullT") or p.Transparency }) p:SetAttribute("FullT", n.inside[#n.inside].full) end
		elseif d:HasTag("HallClosed") then -- "CLOSED for the afternoon": it has been a long one
			for _, p in parts(d) do table.insert(n.notice, { p = p, full = p:GetAttribute("FullT") or p.Transparency }) p:SetAttribute("FullT", n.notice[#n.notice].full) end
			for _, g in d:GetDescendants() do if g:IsA("SurfaceGui") then table.insert(n.notice, { g = g }) end end
		elseif d:IsA("Light") and d.Parent.Name == "HallLight" then table.insert(n.lights, { l = d, full = d:GetAttribute("Full") or d.Brightness, seed = #n.lights * 1.7 })
		elseif d:IsA("BasePart") and string.find(tostring(d:GetAttribute("Mesh") or d.Name), "flame") and d.Parent.Name == "Prop_hall_arch" then table.insert(n.flames, d) end
	end
	n.at = #n.leaves > 0 and n.leaves[1].hinge.Position or nil
	return #n.leaves == 2 and n or nil
end
local function home() -- the built pose, before the map is measured again or let go
	if not b then return end
	for _, q in { b.leaves[1], b.leaves[2], b.chain } do for i, p in q.list do p.CFrame = q.rest[i] end end
end
local function draw(q)
	for _, l in b.leaves do
		local m = l.hinge * A(0, math.rad(l.swing * q.leaf[l.key]), 0) * l.hinge:Inverse()
		for i in l.list do l.cfs[i] = m * l.rest[i] end
		workspace:BulkMoveTo(l.list, l.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if b.chain then
		for i, p in b.chain.list do
			p.CFrame = CF(0, -2.4 * q.chain, 0) * b.chain.rest[i]
			p.Transparency = if q.chain >= 1 then 1 else 0
		end
	end
	for _, o in b.inside do o.p.Transparency = if q.leaf.a > 0.001 or q.leaf.b > 0.001 then o.full else 1 end
	for _, o in b.notice do if o.g then o.g.Enabled = q.chain < 1 else o.p.Transparency = if q.chain < 1 then o.full else 1 end end
	for _, p in b.names do p.Transparency = 1 - math.clamp(q.chain, 0, 1) end
	for _, f in b.flames do f.Color = Color3.fromRGB(58, 48, 40):Lerp(Color3.fromRGB(255, 207, 134), q.glow) end
end
local function glow(k)
	for _, l in b.lights do
		l.l.Enabled = k > 0.01
		l.l.Brightness = l.full * k * (1 + 0.05 * math.sin(S.hour * 8.3 + l.seed) + 0.03 * math.sin(S.hour * 21 + l.seed * 2))
	end
end
local SHUT, WIDE = { chain = 0, leaf = { a = 0, b = 0 }, glow = 0 }, { chain = 1, leaf = { a = 1, b = 1 }, glow = 1 }
function HallDoor.isOpen() return S.open end
function HallDoor.step(dt)
	S.hour += dt
	look -= dt
	if look <= 0 then
		look = 0.6
		local map = workspace:FindFirstChild("Street")
		local n = map and #map:GetDescendants() or nil
		if n ~= count then
			home()
			count, b, S.drawn = n, map and bind(map) or nil, nil
		end
	end
	local want = Hall.open(ClientState.data)
	if want ~= S.open then
		S.open = want
		local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
		if want and b and eye and (eye - b.at).Magnitude < 90 then
			S.t = 0
			HallDoor.changed:Fire("opening")
		else
			S.t, S.drawn = nil, nil
			HallDoor.changed:Fire(if want then "open" else "shut")
		end
	end
	if not b then return end
	if S.t then
		local was = S.t
		S.t += dt
		local function at(x) return was < x and S.t >= x end
		if at(0.05) then sound("creak", b.at, 0.5, 1.2) end
		if at(Hall.FALL + 0.55) then sound("door_close", b.at, 0.5, 1.5) end
		if at(Hall.PUSH) then sound("door_open", b.at, 0.9, 0.7) sound("creak", b.at, 0.8, 0.6) end
		local q = Hall.at(S.t)
		draw(q)
		glow(q.glow)
		if S.t > Hall.LONG then
			S.t, S.drawn = nil, nil
			HallDoor.changed:Fire("open")
		end
		return
	end
	if S.drawn ~= S.open then
		S.drawn = S.open
		draw(if S.open then WIDE else SHUT)
		if not S.open then glow(0) end
	end
	if S.open then glow(1) end
end
function HallDoor.debug() return S, b end
function HallDoor.init()
	ClientState = require(script.Parent.ClientState)
	local m = script.Parent:FindFirstChild("Audio")
	local ok, r = pcall(function() return m and require(m) end)
	Audio = ok and r or nil
end
function HallDoor.start() local warned RunService.RenderStepped:Connect(function(dt) local ok, e = pcall(HallDoor.step, dt) if not ok and not warned then warned = true warn("[HallDoor] " .. tostring(e)) end end) end
return HallDoor
