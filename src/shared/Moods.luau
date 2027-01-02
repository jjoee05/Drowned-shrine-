--!strict
-- What the light is like, for each time of day, place and close-up. Pure data and maths, no Roblox globals. Owner: look. Applied by client/Atmosphere.luau.
-- Moods.pick(phase, area, progress) → key, mood     Moods.mix(a, b, k) → mood     Moods.focus(...) → depth of the sharp plane
-- One rule: a warm source you can see, a cool sky against it, and air in between.
-- ALWAYS DUSK (Jamie to bench, 28 Dec 16:47: "the game should be at dusk, still a bit light with the street lights lighting everything"). Every hour of the shop's day lies in the last twenty-five minutes of
-- light: the sun is on the roofs or just gone, the sky still gives a cool even light, and lamps and windows do the rest. The day still moves: a little darker and bluer with every customer.
-- 29 Dec, light (Jamie, 16:22, from his Xbox: "should be dim and mainly lit by street lamps"): the sun is down. What is left is a cool even sky a fifth as strong as the light under a lamp; the lamps are in
-- Shared/LightPlan and carry the picture. Nothing here may lift the dark between two lamps: that dark is what makes them lamps.
-- 28 Dec, bench (Jamie: "everything looks flat"): the sun used to stand behind the shop all day (engine: direction z +0.31), so no front ever had sun on it. default.project.json now sets
-- GeographicLatitude 0: the light comes from the street side (z -0.40) and rakes the fronts from the left in the morning, from the right in the evening. Less fill, less haze, harder edge, cooler shade.
export type RGB = { number } -- 0..1
export type Mood = {
	clock: number, bright: number, exposure: number, soft: number, diffuse: number, specular: number, ambient: RGB, outdoor: RGB,
	density: number, offset: number, haze: number, glare: number, air: RGB, decay: RGB,
	sat: number, contrast: number, lift: number, tint: RGB, bloom: number, bloomAt: number, rays: number,
	sun: RGB, -- the colour of sunlit surfaces (Lighting.ColorShift_Top): colour temperature of the key light, warm low sun against the cool sky in `outdoor`
}
local Moods = {}
local function hex(s: string): RGB
	local n = tonumber(string.sub(s, 2), 16) :: number
	return { (n // 65536) / 255, (n // 256 % 256) / 255, (n % 256) / 255 }
end
local BASE = {
	clock = 13, bright = 2.4, exposure = 0, soft = 0.3, diffuse = 1, specular = 1, ambient = hex("#3a322c"), outdoor = hex("#7c7f8c"),
	density = 0.24, offset = 0.1, haze = 1, glare = 0.1, air = hex("#cdd3dc"), decay = hex("#8c7a68"),
	sat = 0, contrast = 0.1, lift = 0, tint = hex("#fffaf2"), bloom = 0.28, bloomAt = 1.9, rays = 0.03,
	sun = hex("#fff2e0"),
} :: Mood
local function mood(o: { [string]: any }): Mood
	local m = table.clone(BASE :: any)
	for k, v in o do
		assert(m[k] ~= nil, k)
		m[k] = if type(v) == "string" then hex(v) else v
	end
	return m :: any
end
Moods.base = BASE
Moods.list = {
	Title = mood({ clock = 18.3, bright = 0.3, exposure = 0, diffuse = 0.75, specular = 1, ambient = "#151a27", density = 0.34, haze = 1.8, glare = 0, sat = -0.04, contrast = 0.13, tint = "#fffaf4", bloom = 0.5, bloomAt = 1.2, soft = 0.5, rays = 0, decay = "#6a4a52", outdoor = "#44527a", air = "#434d6e", sun = "#9db0e6" }),
	Dawn = mood({ clock = 18.15, bright = 0.36, exposure = 0, diffuse = 0.75, specular = 1, ambient = "#151a27", density = 0.34, haze = 1.8, glare = 0, sat = -0.04, contrast = 0.13, tint = "#fffaf4", bloom = 0.5, bloomAt = 1.2, soft = 0.5, rays = 0, decay = "#6a4a52", outdoor = "#505f8a", air = "#525c7e", sun = "#a8b6e2" }),
	DayEarly = mood({ clock = 18.2, bright = 0.34, exposure = 0, diffuse = 0.75, specular = 1, ambient = "#151a27", density = 0.34, haze = 1.8, glare = 0, sat = -0.04, contrast = 0.13, tint = "#fffaf4", bloom = 0.5, bloomAt = 1.2, soft = 0.5, rays = 0, decay = "#6a4a52", outdoor = "#4b5982", air = "#4c5678", sun = "#a4b4e4" }),
	DayLate = mood({ clock = 18.3, bright = 0.3, exposure = 0, diffuse = 0.75, specular = 1, ambient = "#151a27", density = 0.34, haze = 1.8, glare = 0, sat = -0.04, contrast = 0.13, tint = "#fffaf4", bloom = 0.5, bloomAt = 1.2, soft = 0.5, rays = 0, decay = "#6a4a52", outdoor = "#44527a", air = "#434d6e", sun = "#9db0e6" }),
	Closing = mood({ clock = 18.45, bright = 0.26, exposure = 0, diffuse = 0.75, specular = 1, ambient = "#151a27", density = 0.34, haze = 1.8, glare = 0, sat = -0.04, contrast = 0.13, tint = "#fffaf4", bloom = 0.5, bloomAt = 1.2, soft = 0.5, rays = 0, decay = "#6a4a52", outdoor = "#38456a", air = "#38425f", sun = "#93a8e2" }),
	Night = mood({ clock = 21.5, bright = 1.1, exposure = 0.15, diffuse = 0.8, ambient = "#0f121e", outdoor = "#2d3a66", density = 0.33, haze = 1, glare = 0, air = "#33406a", decay = "#1a2038", sat = -0.06, contrast = 0.1, tint = "#eef1ff", bloom = 0.6, bloomAt = 1.35, soft = 0.35, rays = 0, sun = "#a8b8e8" }),
	Finale = mood({ clock = 23.8, bright = 0.8, exposure = 0.05, ambient = "#221c2c", outdoor = "#403a5c", density = 0.42, haze = 2, air = "#4a4460", decay = "#241a30", sat = -0.2, contrast = 0.16, tint = "#f0ecfa", bloom = 0.9, bloomAt = 1.1, soft = 0.2, rays = 0 }),
	Ending = mood({ clock = 6.5, bright = 2.2, ambient = "#3a332f", outdoor = "#8e8a98", density = 0.3, haze = 2.4, glare = 0.7, air = "#f0d8bc", decay = "#e0a06a", sat = 0.05, tint = "#fff2dd", soft = 0.6, rays = 0.1 }),
	-- the last hour before the last morning (client/EndLights, hands): stars out, the east just thinking about it; the lamps of thirteen people are the light
	LastDawn = mood({ clock = 5.2, bright = 0.7, exposure = 0.12, diffuse = 0.8, ambient = "#121522", outdoor = "#33406c", density = 0.33, haze = 1.2, glare = 0, air = "#3a4670", decay = "#3a2f4a", sat = -0.04, contrast = 0.11, tint = "#f2f3ff", bloom = 0.65, bloomAt = 1.25, soft = 0.35, rays = 0, sun = "#a8b8e8" }),
	-- the Falling Oak (world/Area_oak, night chat): the last of the dusk. The sky still shows the oak's shape; everything under it lives on lanterns, on the light in the grain, and at the end on the moon
	Area_oak = mood({ clock = 17.9, bright = 1.25, exposure = 0.42, diffuse = 0.85, ambient = "#6a6a8c", outdoor = "#9a97c4", density = 0.32, haze = 1.5, glare = 0.2, air = "#8186ae", decay = "#b8765a", sun = "#ff9c68", sat = -0.08, contrast = 0.12, tint = "#f6f4fb", bloom = 0.4, bloomAt = 1.6, soft = 0.4, rays = 0.06 }),
	-- the ride down from the oak (nights chat): night has come. The moon ahead, a lantern every sixty studs, and the light that is still in the wood
	Area_ride = mood({ clock = 18.35, bright = 1.05, exposure = 0.3, diffuse = 0.7, specular = 1, ambient = "#3a4468", outdoor = "#5f72a8", density = 0.3, haze = 1.7, glare = 0, air = "#46557f", decay = "#2a3350", sun = "#a9bcf0", sat = -0.04, contrast = 0.14, tint = "#f8f6fb", bloom = 0.8, bloomAt = 1.15, soft = 0.4, rays = 0 }),
	-- rung 1 of the journey (world/Area_road, old PM chat): a forest road at dusk. The sky still holds some light, the wood is already dark, the cart's lantern is the only warm thing
	Area_road = mood({ clock = 18.25, bright = 1.3, exposure = 0.45, diffuse = 0.75, specular = 1, ambient = "#68769c", density = 0.36, haze = 2.1, glare = 0, sat = -0.04, contrast = 0.13, tint = "#fffaf4", bloom = 0.5, bloomAt = 1.2, soft = 0.5, rays = 0, decay = "#6a4a52", outdoor = "#93a3cf", air = "#7987ab", sun = "#a2b2e0" }),
	Area_wood = mood({ clock = 18.35, bright = 0.95, exposure = 0.32, diffuse = 0.7, specular = 1, ambient = "#35414c", outdoor = "#566a78", density = 0.42, haze = 2.4, glare = 0, air = "#2f3f49", decay = "#222e36", sun = "#a9c4d6", sat = -0.12, contrast = 0.12, tint = "#f3f8f6", bloom = 0.6, bloomAt = 1.2, soft = 0.6, rays = 0 }),
	Area_bridge = mood({ clock = 18.35, bright = 1.1, exposure = 0.34, diffuse = 0.7, specular = 1, ambient = "#364060", outdoor = "#586a9c", density = 0.2, haze = 1.2, glare = 0, air = "#33415f", decay = "#2a3350", sun = "#a9bcf0", sat = -0.03, contrast = 0.14, tint = "#fbf7f4", bloom = 0.7, bloomAt = 1.2, soft = 0.4, rays = 0 }),
	Area_glade = mood({ clock = 0.2, bright = 2.3, exposure = 0.52, diffuse = 0.75, specular = 1, ambient = "#35436c", outdoor = "#5d74b0", density = 0.27, haze = 1.2, glare = 0, air = "#33446e", decay = "#1c2747", sun = "#c3d4ff", sat = -0.03, contrast = 0.16, tint = "#f1f5ff", bloom = 1, bloomAt = 1.1, soft = 0.4, rays = 0 }),
	Area_church = mood({ clock = 22.8, bright = 1.2, exposure = 0.45, ambient = "#566f78", outdoor = "#83a0ac", density = 0.45, haze = 1.6, air = "#54707c", decay = "#1c2c34", sat = -0.12, contrast = 0.12, tint = "#eaf6f6", bloom = 0.8, bloomAt = 1.2, soft = 0.4, rays = 0 }),
	Area_cliffs = mood({ exposure = 0.9, clock = 18.6, bright = 2.2, ambient = "#66748f", outdoor = "#8496bb", density = 0.3, haze = 1.5, air = "#3d4d70", decay = "#161c2a", sat = -0.14, contrast = 0.16, tint = "#eef2fb", soft = 0.95, rays = 0 }),
	Area_mountain = mood({ exposure = 0.36, clock = 19.2, bright = 1.25, ambient = "#6c6a84", outdoor = "#9b9ac0", density = 0.38, haze = 1.6, glare = 0.3, air = "#4a5272", decay = "#a85a3a", tint = "#fdf1e8", bloom = 0.7, bloomAt = 1.3, soft = 0.45 }),
	-- the Guild Hall (world/Area_hall, day): a room, so the air is clear; the hour in the windows is the evening outside, the light is fire, candles and lanterns
	Area_hall = mood({ clock = 18.4, bright = 0.3, exposure = 0.14, diffuse = 0.75, specular = 1, ambient = "#373c52", outdoor = "#3c4564", density = 0.1, haze = 0.3, glare = 0, sat = 0.02, contrast = 0.1, tint = "#fffaf4", bloom = 0.55, bloomAt = 1.2, soft = 0.5, rays = 0, decay = "#3a3038", air = "#333c58", sun = "#9db0e6" }),
	-- the close-up stages are built four times life size in the dark: no weather, thin air, one lamp and its shadow. Softness is the size of the lamp.
	CloseUp = mood({ clock = 0, bright = 0, exposure = 0.1, soft = 0.45, diffuse = 0.35, specular = 0.85, ambient = "#14110f", outdoor = "#14110f", density = 0.12, offset = 0, haze = 0, glare = 0, air = "#1c1816", decay = "#0c0a09", contrast = 0.09, bloom = 0.45, bloomAt = 1.5, rays = 0 }),
} :: { [string]: Mood }

Moods.list.Demo = Moods.list.Title -- the graphics demo: the lane at dusk
Moods.list.Area_road2 = Moods.list.Area_road
Moods.list.Area_road3 = Moods.list.Area_road -- the same road with the bigger cart

-- INSIDE THE SHOP (30 Dec): the hour outside goes on, but the air in a room is clear, and what no lamp reaches is evening blue and can still be seen into. Jamie: "dim, so the lights show better, but not dark"
Moods.inside = { ambient = hex("#333c58"), density = 0.12, haze = 0.4, contrast = 0.1, sat = 0.02, exposure = 0.12 }
function Moods.indoors(m: Mood): Mood
	local o = table.clone(m) :: any
	for k, v in Moods.inside :: any do o[k] = v end
	return o
end

function Moods.mix(a: Mood, b: Mood, k: number): Mood
	local o = {} :: any
	for key, x in a :: any do
		local y = (b :: any)[key]
		if type(x) == "table" then
			o[key] = { x[1] + (y[1] - x[1]) * k, x[2] + (y[2] - x[2]) * k, x[3] + (y[3] - x[3]) * k }
		elseif key == "clock" then
			local d = (y - x + 12) % 24 - 12 -- the short way round the clock
			o[key] = (x + d * k) % 24
		else
			o[key] = x + (y - x) * k
		end
	end
	return o
end
-- progress 0..1 = how much of the shop day is behind us: the sun crosses as the queue shortens
-- The engine blackens every sky after 18:00 and before 6:00 (and dims it for an hour round that): client/Atmosphere keeps its clock at AFTERNOON for those hours and the sun at MOON of what the mood says.
Moods.AFTERNOON, Moods.MOON = 14.6, 0.4
function Moods.dark(clock: number): boolean return clock >= 17 or clock < 6 end
function Moods.pick(phase: string, area: string?, progress: number?): (string, Mood)
	if area and string.sub(area, 1, 5) == "Area_" and Moods.list[area] then return area, Moods.list[area] end
	if phase == "Hall" then return "Area_hall", Moods.list.Area_hall end -- the Guild Hall is a server of its own: nobody is ever teleported into it, the phase is all there is
	if phase == "Day" then return "Day", Moods.mix(Moods.list.DayEarly, Moods.list.DayLate, math.clamp(progress or 0, 0, 1)) end
	local m = Moods.list[phase]
	if m then return phase, m end
	return "Dawn", Moods.list.Dawn
end

-- CLOSE-UPS. Which stages there are, the thing on each that must be sharp, and how shallow the picture is.
-- also = groups with a Pivot that can be the subject instead: the one nearest the middle of the picture wins.
-- at = marker where the subject starts; length = studs along its look vector at scale 1 (0 = a point). far, near = blur strengths 0..1; depth = half the sharp zone, in life-size studs.
Moods.stages = {
	{ name = "Inspect", at = "WandRest", length = 2.9, far = 0.32, near = 0.4, depth = 0.55 },
	{ name = "Forge", at = "WandRest", also = { "Coals", "Bellows" }, length = 2.0, far = 0.2, near = 0.3, depth = 1.5 },
	{ name = "Bench", at = "BenchBlank", group = "Blank", length = 0, far = 0.24, near = 0.3, depth = 1.2 },
	{ name = "Workroom", at = "WandRest", length = 2.8, far = 0, near = 0, depth = 40 }, -- the whole bench is in the picture and the eye walks: nothing is blurred
	{ name = "Stump", at = "BenchHorse", length = 0, far = 0, near = 0, depth = 40, open = true, air = 0.4 }, -- the log in the morning, beside the cart
	{ name = "Workcart", at = "WandRest", length = 2.8, far = 0, near = 0, depth = 40, open = true, air = 0.28 }, -- the same bench at the cart: open = it stands under the sky and keeps the hour outside; air = how much of the mist, because everything there is that many times larger
	{ name = "Workwagon", at = "WandRest", length = 2.8, far = 0, near = 0, depth = 40, open = true, air = 0.28 },
	{ name = "Worklane", at = "WandRest", length = 2.8, far = 0, near = 0, depth = 40, open = true, air = 0.28 },
	{ name = "CoreBench", at = "CoreMouth", length = 2.6, far = 0.3, near = 0.35, depth = 0.8 },
} :: { { name: string, at: string, group: string?, also: { string }?, open: boolean?, air: number?, length: number, far: number, near: number, depth: number } }
Moods.reach = 45 -- a camera within this many life-size studs of the subject is looking at the stage

-- → depth, miss (0 = dead centre). Distance along the view at which the segment a → a + dir * length comes closest to the middle of the picture. All in the camera's own space: x right, y up, z = depth ahead.
function Moods.focus(ax: number, ay: number, az: number, dx: number, dy: number, dz: number, length: number): (number, number)
	local q = dx * dx + dy * dy
	local t = if q > 1e-6 then math.clamp(-(ax * dx + ay * dy) / q, 0, length) else 0
	local x, y, z = ax + dx * t, ay + dy * t, math.max(az + dz * t, 0.5)
	return z, math.sqrt(x * x + y * y) / z
end
return Moods
