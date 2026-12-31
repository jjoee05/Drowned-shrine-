--!nonstrict
-- Skin and white linen of everybody near a strong lamp, exposed for the face (Shared/FaceLight says why and how much). Called by client/ActorRenderer a few times a second for each person. Owner: characters.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Face = require(Shared.FaceLight)
local Light = {}
local V3 = Vector3.new
local lamps, stale = {}, 0
local SKIP = { ActorVisuals = true, Actors = true, Terrain = true, Camera = true }
local function gather()
	table.clear(lamps)
	for _, m in workspace:GetChildren() do
		if SKIP[m.Name] or m:FindFirstChildOfClass("Humanoid") then continue end
		for _, d in m:GetDescendants() do
			if d:IsA("PointLight") and d.Parent and d.Parent:IsA("BasePart") then table.insert(lamps, { l = d, o = d.Parent }) end
		end
	end
end
function Light.start() -- the lamps are looked up when a map comes or goes, and once more when it has settled
	local function soon() stale = math.min(stale == 0 and 1e9 or stale, os.clock() + 1.5) end
	workspace.ChildAdded:Connect(soon)
	workspace.ChildRemoved:Connect(soon)
	stale = os.clock() + 0.5
end
local again = 0
local near = {}
function Light.update(e: any, root: CFrame, now: number)
	local rig = e.rig
	if not rig.person or (e.lightAt or 0) > now then return end
	e.lightAt = now + 0.22 + (e.lightOff or 0)
	e.lightOff = 0
	if stale > 0 and os.clock() > stale then
		gather()
		if again == 0 then again, stale = 1, os.clock() + 6 else again, stale = 0, 0 end
	end
	local head = rig:boneCF("Head")
	if not head then return end
	local at, way = head * V3(0, 0.1, -0.4), -head.ZVector
	table.clear(near)
	for _, q in lamps do
		local l, o = q.l, q.o
		if l.Enabled and l.Parent == o then
			local p = o.Position
			if (p - at).Magnitude < l.Range then table.insert(near, { p = p, r = l.Range, b = l.Brightness, c = l.Color }) end
		end
	end
	local r, g, b = Face.light(near, at, way)
	local was = e.lit or Vector3.zero
	local is = was:Lerp(V3(r, g, b), if e.lit then 0.35 else 1)
	e.lit = is
	local skin, linen = Face.tint(is.X, is.Y, is.Z, Face.skin(rig.person)), Face.tint(is.X, is.Y, is.Z, Face.LINEN, 1)
	local old = e.tinted
	if old and math.abs(old.R - skin.R) + math.abs(old.G - skin.G) < 0.012 then return end
	e.tinted = skin
	for name, part in rig.skin do
		if string.find(name, "_Skin$") then part.Color = skin elseif string.find(name, "_Linen$") or string.find(name, "^tie") then part.Color = linen end
	end
end
return Light
