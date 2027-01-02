--!nonstrict
-- The night's own sky behind everything (pictures: tools/night_heaven.py): stars, thin cloud, a pale band at the horizon. Owner: nights.   require("./_heaven")(C)   and it goes away with the night
-- Until its six pictures have been sent up, the dusk sky does, as before: that one has the sunset round its horizon.
local RS, Lighting = game:GetService("ReplicatedStorage"), game:GetService("Lighting")
local Ids = require(RS:WaitForChild("Shared").gen.AssetIds)
return function(C)
	local ids = Ids.images or {}
	local set = if ids.nsky_ft and ids.nsky_lf and ids.nsky_bk and ids.nsky_rt and ids.nsky_up and ids.nsky_dn then "nsky_" elseif ids.sky_ft and ids.sky_up then "sky_" else nil
	if not set then return nil end
	local function uri(side) return "rbxassetid://" .. string.format("%.0f", ids[set .. side]) end
	local s = Instance.new("Sky")
	s.Name = "NightHeaven"
	s.SkyboxFt, s.SkyboxLf, s.SkyboxBk, s.SkyboxRt, s.SkyboxUp, s.SkyboxDn = uri("ft"), uri("lf"), uri("bk"), uri("rt"), uri("up"), uri("dn")
	s.CelestialBodiesShown, s.StarCount = false, if set == "nsky_" then 0 else 2400 -- the new one has its stars painted in
	s.Parent = Lighting
	C:keep(s)
	return s
end
