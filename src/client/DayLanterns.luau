--!nonstrict
-- THE LANTERNS WE PAID FOR, over the Lane for good (Shared/DayLanterns). They hang still and cost nothing in a frame: put up once, and a new one lights lamp by lamp. Owner: day. Started by client/Hud beside DayFair.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Plan = require(Shared.DayLanterns)
local Rig = require(Shared.Rig)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local V3, CF = Vector3.new, CFrame.new
local Lan = {}
local folder, street, hung = nil, nil, 0
local function away() if folder then folder:Destroy() end folder, street, hung = nil, nil, 0 end
local function wall(x: number, dir: number, rp)
	for _, y in { Plan.HIGH, Plan.HIGH - 2, Plan.HIGH + 2, Plan.HIGH - 4 } do -- the front of a house, wherever it is
		local hit = workspace:Raycast(V3(x, y, Plan.MID), V3(0, 0, dir * Plan.REACH), rp)
		if hit then return hit.Position end
	end
	return nil
end
local function rope(i: number, new: boolean)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { street, workspace:FindFirstChild(`Shop{ClientState.data.stage or 1}`) or street }
	local x = Plan.X[i]
	local a, b = wall(x, 1, rp), wall(x + 1.5, -1, rp)
	a, b = a or V3(x, Plan.HIGH, -6), b or V3(x + 1.5, Plan.HIGH, -34)
	local last = a
	for k = 1, 12 do
		local p = Plan.at(a, b, k / 12)
		local s = Instance.new("Part")
		s.Name, s.Shape, s.Material, s.Color = "Rope", Enum.PartType.Cylinder, Enum.Material.Fabric, Color3.fromHex("#5f513e")
		s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
		s.Size = V3((p - last).Magnitude + 0.04, 0.05, 0.05)
		s.CFrame = CFrame.lookAt((p + last) / 2, p) * CFrame.Angles(0, math.pi / 2, 0)
		s.Parent = folder
		last = p
	end
	local meshes = RS:FindFirstChild("Meshes")
	local d = Rig.def("day_paperlantern")
	local many = if i <= 2 then 5 else 3 -- further off, fewer, and without the cord that nobody sees
	for k = 1, many do
		local at = CF(Plan.at(a, b, k / (many + 1))) * CFrame.Angles(0, i * 1.7 + k * 2.3, 0)
		local size, color = 1.05 + 0.3 * ((i * 7 + k * 3) % 5) / 5, Plan.COLOR[(i + k) % #Plan.COLOR + 1]
		for _, pc in d and d.pieces or {} do
			if i > 2 and (pc.id == "string" or pc.id == "wood") then continue end
			local ok, p = pcall(Rig.makePart, "day_paperlantern", pc, Color3.fromHex(pc.color), size, meshes)
			if not ok or not p then continue end
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.CFrame = at * CF(V3(pc.pos[1], pc.pos[2], pc.pos[3]) * size)
			p.Parent = folder
			if p.Material == Enum.Material.Neon then
				local function burn()
					if not p.Parent then return end
					p.Material, p.Color = Enum.Material.Neon, Color3.fromHex(pc.color):Lerp(Color3.fromHex(color), 0.55) -- darker at the ends, as paper is
					if k == (many + 1) // 2 and i <= 6 and p.Name == "paper_d" then -- one light for each rope, and no more than six
						local l = Instance.new("PointLight")
						l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromRGB(255, 176, 98), 1.3, 17, false
						l.Parent = p
					end
				end
				if new then
					p.Material = Enum.Material.SmoothPlastic
					task.delay(0.8 + k * 0.45, function()
						burn()
						local A = Theme.audio()
						if A and A.play then pcall(A.play, "match_light", at.Position, { vol = 0.5, pitch = 0.9 + k * 0.06 }) end
					end)
				else burn() end
			end
		end
	end
end
function Lan.count(): number return hung end
local function look()
	local s = workspace:FindFirstChild("Street")
	local n = if s then Plan.count(ClientState.data.flags) else 0
	if n == 0 or s ~= street then away() end
	if n == 0 or not s then return end
	local first = folder == nil
	if first then
		street, folder = s, Instance.new("Folder")
		folder.Name, folder.Parent = "DayLanterns", workspace
	end
	while hung < n do hung += 1 rope(hung, not first) end
end
function Lan.start()
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, e = pcall(look)
			if not ok then warn("[DayLanterns] " .. tostring(e)) away() task.wait(20) end
		end
	end)
end
return Lan
