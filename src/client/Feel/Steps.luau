--!strict
-- Footsteps for everybody: finds the floor under a body and plays the right shoe on it. Owner: controls.
local Players = game:GetService("Players")
local Gait = require("./Gait")
local Surface = require("./Surface")
local Me = require("./Me")
local Steps = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function ignore(): { Instance }
	local list: { Instance } = {}
	for _, p in Players:GetPlayers() do if p.Character then table.insert(list, p.Character) end end
	for _, n in { "Actors", "ActorVisuals", "Viewmodel" } do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(list, f) end
	end
	return list
end
-- kind of floor and the point on it, or nil in the air. Looks through invisible colliders to the boards the player can see.
function Steps.floor(from: Vector3): (string?, Vector3?)
	local list = ignore()
	local unseen: RaycastResult? = nil
	for _ = 1, 4 do
		params.FilterDescendantsInstances = list
		local hit = workspace:Raycast(from, Vector3.new(0, -5.5, 0), params)
		if not hit then break end
		local part = hit.Instance :: BasePart
		if part.Transparency < 0.95 or part:GetAttribute("Step") or part:IsA("Terrain") then
			return Surface.of(hit.Material.Name, part:GetAttribute("Step")), hit.Position
		end
		unseen = unseen or hit
		table.insert(list, part)
	end
	if unseen then return Surface.of(unseen.Material.Name, nil), unseen.Position end
	return nil, nil
end
-- loud 0..1.4. mine = at my own feet (no distance, no direction)
function Steps.play(root: Vector3, side: Vector3, loud: number, mine: boolean, pitch: number?): string?
	local kind, at = Steps.floor(root + side)
	if not kind or not at then return nil end
	local s = Surface.kinds[kind]
	Me.sound(s.sound, if mine then nil else at, { vol = s.vol * loud, pitch = s.pitch * (pitch or 1), rolloff = 45, vary = 0.08 })
	if s.dust > 0 and loud > 0.45 then Me.fx("footstepDust", at, { color = Color3.fromHex(s.color), amount = s.dust * loud }) end
	return kind
end
-- the other players, so that a friend coming up behind you is heard before they are seen
type Walker = { stride: Gait.Stride }
local walkers: { [Player]: Walker } = {}
function Steps.others(eye: Vector3, dt: number)
	for _, p in Players:GetPlayers() do
		if p == Players.LocalPlayer then continue end
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - eye).Magnitude > 50 then continue end
		local w = walkers[p]
		if not w then
			w = { stride = Gait.stride() }
			walkers[p] = w
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		if Gait.advance(w.stride, speed, math.abs(v.Y) < 8, dt) then Steps.play(root.Position, Vector3.zero, if speed > 11.5 then 1 else 0.7, false) end
	end
end
Players.PlayerRemoving:Connect(function(p) walkers[p] = nil end)
return Steps
