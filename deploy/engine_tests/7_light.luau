-- is the light in the live game the realistic one, and does the sun reach the shop front? Owner: bench
local L = game:GetService("Lighting")
print("style", L.LightingStyle, "quality first", L.PrioritizeLightingQuality, "latitude", L.GeographicLatitude)
L.ClockTime = 9.2
print("morning sun", L:GetSunDirection(), "(z must be below 0)")
local ids = require(game:GetService("ReplicatedStorage").Shared.gen.AssetIds).images or {}
for _, n in { "fx_shaft", "fx_streak", "fx_blob", "fx_edge" } do print(n, ids[n]) end
return tostring(L.LightingStyle)
