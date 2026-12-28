-- do the names client/Flames and client/Contact work from exist in the real place? Flames, the lamps they would take, lantern glass, awnings, props that stand on something. Owner: old PM chat
local ids = require(game:GetService("ReplicatedStorage").Shared.gen.AssetIds).images or {}
print("pictures: fx_glow", ids.fx_glow, "fx_blob", ids.fx_blob, "fx_shaft", ids.fx_shaft)
local total = 0
for _, map in workspace:GetChildren() do
	if map:IsA("Model") then
		local lights, flames, glass, taken, awn, props, stand, mesh = {}, 0, 0, 0, 0, 0, 0, 0
		for _, d in map:GetDescendants() do
			if d:IsA("PointLight") and d.Parent:IsA("BasePart") then table.insert(lights, d) end
		end
		for _, d in map:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "flame" and d.Material == Enum.Material.Neon then
				flames += 1
				if d:IsA("MeshPart") then mesh += 1 end
				if d.Parent:FindFirstChild("glass") then glass += 1 end
				for _, l in lights do
					if (l.Parent.Position - d.Position).Magnitude < 2.5 and l.Parent.Name == "Light" and l:GetAttribute("Front") == nil then taken += 1 break end
				end
			elseif d:IsA("Model") and (d.Name == "Prop_cart_awning" or d.Name == "Prop_awning") then awn += 1
			elseif d:IsA("Model") and string.sub(d.Name, 1, 5) == "Prop_" then
				props += 1
				local cf, s = d:GetBoundingBox()
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = { d }
				local hit = workspace:Raycast(cf.Position - Vector3.new(0, s.Y / 2 - 0.35, 0), Vector3.new(0, -1.4, 0), rp)
				if hit and hit.Normal.Y > 0.9 then stand += 1 end
			end
		end
		if flames + props > 0 then print(string.format("%-12s flames %3d (mesh %d, behind glass %d, with a lamp of the map's %d)  lamps %3d  awnings %d  props %4d, standing on something %4d", map.Name, flames, mesh, glass, taken, #lights, awn, props, stand)) end
		total += flames
	end
end
local L = game:GetService("Lighting")
print("light:", L.LightingStyle, "technology", pcall(function() return L.Technology end))
return total
