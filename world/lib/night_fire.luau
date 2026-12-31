--!strict
-- A camp fire at night: art/models/night_fire, and what moves on it: fire, sparks, smoke. Owner: nights. fire(kit, Kit, cf, scale)
return function(kit: any, Kit: any, cf: any, s: number?)
	local k = s or 1
	local R = Kit.roblox
	local at = cf * R.CFrame.new(0, 0.45 * k, 0)
	local function seq(a, b) return R.NumberSequence.new(a, b) end
	local g = kit:prop("night_fire", cf, nil, k)
	kit:emitter(at, { Texture = "rbxasset://textures/particles/fire_main.dds", Rate = 16, Lifetime = R.NumberRange.new(0.5, 0.95), Speed = R.NumberRange.new(1.6 * k, 3 * k), Size = seq(1.5 * k, 0.25 * k), Transparency = seq(0.35, 1), Color = R.ColorSequence.new(R.Color3.fromHex("#ffcf78"), R.Color3.fromHex("#d8400e")), LightEmission = 1, LightInfluence = 0, SpreadAngle = R.Vector2.new(14, 14), RotSpeed = R.NumberRange.new(-50, 50), Rotation = R.NumberRange.new(-25, 25) })
	kit:emitter(at, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 4, Lifetime = R.NumberRange.new(1.4, 3), Speed = R.NumberRange.new(2.5, 5.5), Size = seq(0.13, 0.03), Transparency = seq(0, 1), Color = R.ColorSequence.new(R.Color3.fromHex("#ffb257"), R.Color3.fromHex("#ff5a1e")), LightEmission = 1, LightInfluence = 0, SpreadAngle = R.Vector2.new(24, 24), Acceleration = R.Vector3.new(0.5, 0.8, 0.2), Drag = 0.6 })
	return g
end
