--!nonstrict
-- THE SKY OVER A NIGHT PLACE. Owner: nights. (The PM, 1 Jan: "one flat blue sheet from horizon to top".) The painted sky (_heaven), one moon that stays where it is, and a few real clouds that drift in front of it and are lit when they come near her.
--   local sky = NightSky(C, { moon = V3 toward her, size = how big (20), clouds = how many (6), tint = "#hex" of the dark side of a cloud, lit = "#hex" })
--   sky.show(false | true)    sky.dir → unit vector toward the moon
-- Everything hangs at a fixed angle round the eye, so hills and trees pass in front of it. Not for the glade, the bridge, the rides: they have skies of their own.
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS:WaitForChild("Shared").gen.AssetIds)
local Moon = require("./_moon")
local V3, CF = Vector3.new, CFrame.new
local FAR, sin, cos, max, pi = 430, math.sin, math.cos, math.max, math.pi
local CELL = { { 0, 0 }, { 512, 0 }, { 0, 256 }, { 512, 256 }, { 0, 512 }, { 512, 512 }, { 0, 768 }, { 512, 768 } } -- the sheet of _clouds: 1..4 float, 5..7 banks, 8 a rag of mist
return function(C, o)
	local images = Ids.images or {}
	local S: any = { on = true, dir = (o.moon or V3(0, 0.4, -1)).Unit }
	require("./_heaven")(C)
	local moon = Moon(C)
	local dark, lit = Color3.fromHex(o.tint or "#36435f"), Color3.fromHex(o.lit or "#c3cfe8")
	local maz, mel = math.atan2(S.dir.X, S.dir.Z), math.asin(S.dir.Y)
	local cards = {}
	local function card(name, az, el, w, h, trans, color, drift, cell)
		local id = images[name]
		if not id then return end
		local p = C:part({ Name = "SkyCard", Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(0, -900, 0) })
		local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
		g.Name, g.LightInfluence, g.AlwaysOnTop, g.MaxDistance, g.ClipsDescendants = name, 0, false, 5000, false
		g.Size = UDim2.fromScale(w * FAR, h * FAR)
		i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency, i.ImageColor3 = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. string.format("%.0f", id), trans, color
		if cell then i.ImageRectOffset, i.ImageRectSize = Vector2.new(CELL[cell][1], CELL[cell][2]), Vector2.new(512, 256) end
		i.Parent, g.Parent = g, p
		table.insert(cards, { p = p, g = g, i = i, az = az, el = el, drift = drift or 0, cloud = cell ~= nil })
	end
	local n = if C.small then math.ceil((o.clouds or 6) * 0.6) else o.clouds or 6
	card("fx_glow", maz, mel * 0.3, 1.5, 0.5, 0.72, lit) -- the air is paler under her
	for k = 1, n do -- two thirds lie along the horizon, the rest float; seeded by their number, so that everybody has the same sky
		local u, v, q = (k * 0.618034) % 1, (k * 0.414214 + 0.13) % 1, (k * 0.732051 + 0.4) % 1
		local low = k % 3 ~= 0
		local w = if low then 0.75 + 0.55 * v else 0.34 + 0.34 * v
		card("night_clouds", maz + (u - 0.5) * 2 * pi, if low then 0.05 + 0.1 * q else mel * (0.55 + 0.75 * q) + 0.08, w, w * (if low then 0.3 else 0.42), if low then 0.42 + 0.2 * v else 0.3 + 0.25 * v, dark, (if low then 0.0009 else 0.0024) * (0.6 + 0.8 * v), if low then 5 + k % 3 else 1 + k % 4)
	end
	C:frame(function(_, t)
		local cam = workspace.CurrentCamera
		if not cam or not S.on then return end
		local eye = cam.CFrame.Position
		moon.at(eye + S.dir * FAR * 0.98, o.size or 20)
		for _, c in cards do
			local az = c.az + c.drift * t
			local d = V3(sin(az) * cos(c.el), sin(c.el), cos(az) * cos(c.el))
			c.p.CFrame = CF(eye + d * FAR)
			if c.cloud then
				local near = max(0, d:Dot(S.dir)) ^ 9
				c.i.ImageColor3 = dark:Lerp(lit, 0.10 + 0.8 * near)
			end
		end
	end)
	function S.show(on)
		if S.on == on then return end
		S.on = on
		if not on then moon.off() end
		for _, c in cards do c.g.Enabled = on end
	end
	return S
end
