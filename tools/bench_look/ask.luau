local L = game:GetService("Lighting")
local out = {}
for _, lat in { 41.733, 0, -25, -40, -55 } do
	L.GeographicLatitude = lat
	for _, c in { 6.7, 8, 9.4, 13, 16.6, 17.85, 21.5 } do
		L.ClockTime = c
		local s = L:GetSunDirection()
		table.insert(out, string.format("%d %.1f: %.2f %.2f %.2f", lat, c, s.X, s.Y, s.Z))
	end
end
print(table.concat(out, " | "))
for _, p in { "LightingStyle", "PrioritizeLightingQuality", "ShadowSoftness", "EnvironmentDiffuseScale" } do print(p, pcall(function() return (L :: any)[p] end)) end
return "ok"
