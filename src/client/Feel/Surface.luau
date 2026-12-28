--!strict
-- Pure: which floor is this? Material name → footstep family: sound, loudness, pitch and dust.
-- A map part can override the material with the attribute Step = "wood"|"stone"|… Owner: controls.
export type Kind = { sound: string, vol: number, pitch: number, dust: number, color: string }
local Surface = {}
Surface.kinds = {
	wood = { sound = "step_wood", vol = 0.5, pitch = 1, dust = 0, color = "#a58a68" },
	stone = { sound = "step_stone", vol = 0.46, pitch = 1, dust = 0.15, color = "#8f8a82" },
	grass = { sound = "step_grass", vol = 0.42, pitch = 1, dust = 0.35, color = "#5f7046" },
	earth = { sound = "step_grass", vol = 0.46, pitch = 0.8, dust = 0.8, color = "#7a6247" },
	snow = { sound = "step_snow", vol = 0.48, pitch = 1, dust = 1, color = "#eef3fb" },
	water = { sound = "step_water", vol = 0.55, pitch = 1, dust = 0, color = "#b9cbd8" },
	metal = { sound = "step_stone", vol = 0.44, pitch = 1.3, dust = 0, color = "#9a9a9a" },
	cloth = { sound = "step_carpet", vol = 0.34, pitch = 1, dust = 0, color = "#8a6c4e" },
} :: { [string]: Kind }
local by = {
	Wood = "wood", WoodPlanks = "wood", Cardboard = "wood", Plaster = "stone", SmoothPlastic = "wood", Plastic = "wood",
	Fabric = "cloth", Carpet = "cloth", Leather = "cloth", RoofShingles = "wood",
	Grass = "grass", LeafyGrass = "grass", Ground = "earth", Mud = "earth", Sand = "earth", Salt = "earth",
	Snow = "snow", Glacier = "snow", Ice = "stone", Water = "water",
	Metal = "metal", CorrodedMetal = "metal", DiamondPlate = "metal", Foil = "metal",
} :: { [string]: string }
function Surface.of(material: string, override: any): string
	if type(override) == "string" and Surface.kinds[override] then return override end
	return by[material] or "stone"
end
return Surface
