--!nocheck
-- AGE AND WEATHER, put on everything in the lane at once. Owner: bench. Jamie, 28 Dec 16:47: "as if I'm walking through an actual street".
-- Paint in a toy is pure; paint in a street has been rained on for a century. Every colour is taken most of the way to grey and a little towards soot, no two parts quite alike, darker near the ground where the
-- wet climbs, darker under what sticks out. Glass, light and living things are left alone or nearly.
local KEEP = { Neon = 1, Glass = 0.55, LeafyGrass = 0.75, Grass = 0.75 }
return function(model, R, Kit)
	local Color3 = Kit.roblox.Color3
	local n = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local keep = KEEP[p.Material.Name]
			if keep ~= 1 then
				local h, s, v = p.Color:ToHSV()
				local y = p.CFrame.Position.Y - p.Size.Y / 2
				local sat = s * (keep or (if s > 0.55 then 0.46 else 0.62))
				local damp = if y < 0.3 then 0.8 elseif y < 3 then 0.88 else 1
				local val = math.min(v, 0.72) * (0.86 + 0.12 * R()) * damp
				p.Color = Color3.fromHSV(h, math.clamp(sat, 0, 1), math.clamp(val, 0.05, 0.7))
				n += 1
			end
		end
	end
	return n
end
