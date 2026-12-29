--!nonstrict
-- Keeps the real ground affordable. Owner: ground chat. A floor piece (art/models/wild_floor.mjs, laid by world/lib/ground.luau) is soil plus thousands of small triangles of leaves, stones and sticks.
-- Those small things are drawn only near the camera; the soil, and the photograph on it, are always there. Hiding is on this player's screen only.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local G = { shown = 0 }
local FINE = { litter = true, stones = true, wood = true, blades = true, growth = true }
local list, cursor = {}, 1
function G.reach(phone: boolean): number return if phone then 26 else 58 end -- studs
function G.take(d)
	if d:IsA("BasePart") and FINE[d.Name] and d.Parent and (string.sub(d.Parent.Name, 1, 11) == "Prop_floor_" or string.sub(d.Parent.Name, 1, 11) == "Prop_cover_" or string.sub(d.Parent.Name, 1, 10) == "Prop_town_" or string.sub(d.Parent.Name, 1, 10) == "Prop_surf_") then table.insert(list, d) end
end
function G.step(eye, reach, budget)
	for _ = 1, math.min(#list, budget) do
		if cursor > #list then cursor = 1 end
		local p = list[cursor]
		if not p.Parent then
			list[cursor] = list[#list]
			list[#list] = nil
		else
			local far = (p.CFrame.Position - eye).Magnitude - 6
			local off = p.LocalTransparencyModifier > 0.5
			if off and far < reach then p.LocalTransparencyModifier = 0 elseif not off and far > reach * 1.12 then p.LocalTransparencyModifier = 1 end
			cursor += 1
		end
	end
end
function G.start()
	local reach = G.reach(UserInputService.TouchEnabled and not GuiService:IsTenFootInterface())
	workspace.DescendantAdded:Connect(G.take)
	for _, d in workspace:GetDescendants() do G.take(d) end
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then G.step(cam.CFrame.Position, reach, 12) end
	end)
end
return G
