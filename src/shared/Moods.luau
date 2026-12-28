--!strict
-- What the light is like, for each time of day, place and close-up. Pure data and maths, no Roblox globals. Owner: look. Applied by client/Atmosphere.luau.
-- Moods.pick(phase, area, progress) → key, mood     Moods.mix(a, b, k) → mood     Moods.focus(...) → depth of the sharp plane
-- One rule: a warm source you can see, a cool sky against it, and air in between.
-- 28 Dec, bench, on top of the old PM chat's lighting pass (its colours, bloom and air are kept): the sun used to stand BEHIND the shop all day (engine: direction z +0.31), so no front ever had sun.
-- default.project.json sets GeographicLatitude 0: the light now comes from the street side (z -0.40). The hours below are chosen so that it clears the 40-stud roofs opposite: before about 9 and
-- after about 15.5 the whole lane lies in their shade. Brightness is up a little because the key light finally hits something.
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
	Title = mood({ clock = 16.95, bright = 2, exposure = -0.1, ambient = "#262838", outdoor = "#525d8c", density = 0.28, haze = 1.3, glare = 0.2, air = "#8c93c0", decay = "#b08a70", tint = "#fff6ec", contrast = 0.14, bloom = 0.35, bloomAt = 1.8, soft = 0.3, sun = "#ffb878" }),
	Dawn = mood({ clock = 9.2, bright = 2.5, exposure = -0.12, ambient = "#2a2e3c", outdoor = "#6d7da6", density = 0.27, haze = 1.3, glare = 0.2, air = "#c9cfdd", decay = "#c9a383", tint = "#fff7ee", sat = 0.04, contrast = 0.14, soft = 0.18, rays = 0.12, bloom = 0.25, bloomAt = 2, sun = "#ffc890" }),
	DayEarly = mood({ bright = 2.7, clock = 10.2, density = 0.24, soft = 0.16, tint = "#fffaf2", outdoor = "#7886a8", sun = "#ffe9cc" }),
	DayLate = mood({ clock = 15.2, bright = 2.5, exposure = -0.05, density = 0.26, haze = 1.3, glare = 0.2, air = "#d6cdc0", decay = "#b08a66", tint = "#fff6ea", outdoor = "#6f7aa0", contrast = 0.12, soft = 0.2, rays = 0.08, sun = "#ffd09a" }),
	Closing = mood({ clock = 16.6, bright = 2.1, exposure = -0.1, ambient = "#2c2622", outdoor = "#55608e", density = 0.28, haze = 1.4, glare = 0.25, air = "#9a93b8", decay = "#b8805a", tint = "#fff5e8", contrast = 0.14, bloom = 0.4, bloomAt = 1.7, soft = 0.3, sun = "#ffa868" }),
	Night = mood({ clock = 21.5, bright = 1.1, exposure = 0.15, ambient = "#1d2030", outdoor = "#39446c", density = 0.36, haze = 1.2, glare = 0, air = "#3d4a72", decay = "#1a2038", sat = -0.06, contrast = 0.1, tint = "#eef1ff", bloom = 0.55, bloomAt = 1.5, soft = 0.3, rays = 0, sun = "#a8b8e8" }),
	Finale = mood({ clock = 23.8, bright = 0.8, exposure = 0.05, ambient = "#221c2c", outdoor = "#403a5c", density = 0.42, haze = 2, air = "#4a4460", decay = "#241a30", sat = -0.2, contrast = 0.16, tint = "#f0ecfa", bloom = 0.9, bloomAt = 1.1, soft = 0.2, rays = 0 }),
	Ending = mood({ clock = 6.5, bright = 2.2, ambient = "#3a332f", outdoor = "#8e8a98", density = 0.3, haze = 2.4, glare = 0.7, air = "#f0d8bc", decay = "#e0a06a", sat = 0.05, tint = "#fff2dd", soft = 0.6, rays = 0.1 }),
	Area_oak = mood({ clock = 17.4, bright = 1.9, ambient = "#33291f", outdoor = "#7a6a5e", density = 0.34, haze = 2.2, glare = 0.6, air = "#e0b98a", decay = "#a8683a", tint = "#fff0d8", soft = 0.5, rays = 0.1 }),
	Area_wood = mood({ clock = 6.2, bright = 1.1, ambient = "#30363a", outdoor = "#7e8c92", density = 0.52, offset = 0, haze = 2.8, air = "#b8c6c8", decay = "#7c8c8c", sat = -0.18, tint = "#f2faf8", soft = 0.9, rays = 0 }),
	Area_bridge = mood({ clock = 18.3, bright = 1.3, ambient = "#26262e", outdoor = "#565e7c", density = 0.4, haze = 1.8, glare = 0.2, air = "#7f8aa8", decay = "#b0744c", tint = "#fbf3ea", soft = 0.5 }),
	Area_glade = mood({ clock = 0.2, bright = 1.6, exposure = 0.2, ambient = "#222a3c", outdoor = "#5468a0", density = 0.34, haze = 1.4, air = "#7088b8", decay = "#2c3a60", sat = -0.05, tint = "#ecf3ff", bloom = 1, bloomAt = 1.1, soft = 0.4, rays = 0 }),
	Area_church = mood({ clock = 22.8, bright = 1, exposure = 0.15, ambient = "#1b2428", outdoor = "#38505c", density = 0.45, haze = 1.6, air = "#4a6672", decay = "#1c2c34", sat = -0.12, contrast = 0.12, tint = "#eaf6f6", bloom = 0.8, bloomAt = 1.2, soft = 0.4, rays = 0 }),
	Area_cliffs = mood({ clock = 18.6, bright = 0.9, ambient = "#23262e", outdoor = "#4c5666", density = 0.5, haze = 2.4, air = "#6a7484", decay = "#3c4450", sat = -0.2, contrast = 0.1, tint = "#eef3f8", soft = 0.95, rays = 0 }),
	Area_mountain = mood({ clock = 19.2, bright = 1.2, ambient = "#28262e", outdoor = "#55587a", density = 0.38, haze = 1.6, glare = 0.3, air = "#8088a6", decay = "#a85a3a", tint = "#fdf1e8", bloom = 0.7, bloomAt = 1.3, soft = 0.45 }),
	-- the close-up stages are built four times life size in the dark: no weather, thin air, one lamp and its shadow. Softness is the size of the lamp.
	CloseUp = mood({ clock = 0, bright = 0, exposure = 0.1, soft = 0.45, diffuse = 0.35, specular = 0.85, ambient = "#14110f", outdoor = "#14110f", density = 0.12, offset = 0, haze = 0, glare = 0, air = "#1c1816", decay = "#0c0a09", contrast = 0.09, bloom = 0.45, bloomAt = 1.5, rays = 0 }),
} :: { [string]: Mood }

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
function Moods.pick(phase: string, area: string?, progress: number?): (string, Mood)
	if area and string.sub(area, 1, 5) == "Area_" and Moods.list[area] then return area, Moods.list[area] end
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
	{ name = "CoreBench", at = "CoreMouth", length = 2.6, far = 0.3, near = 0.35, depth = 0.8 },
} :: { { name: string, at: string, group: string?, also: { string }?, length: number, far: number, near: number, depth: number } }
Moods.reach = 45 -- a camera within this many life-size studs of the subject is looking at the stage

-- → depth, miss (0 = dead centre). Distance along the view at which the segment a → a + dir * length comes closest to the middle of the picture. All in the camera's own space: x right, y up, z = depth ahead.
function Moods.focus(ax: number, ay: number, az: number, dx: number, dy: number, dz: number, length: number): (number, number)
	local q = dx * dx + dy * dy
	local t = if q > 1e-6 then math.clamp(-(ax * dx + ay * dy) / q, 0, length) else 0
	local x, y, z = ax + dx * t, ay + dy * t, math.max(az + dz * t, 0.5)
	return z, math.sqrt(x * x + y * y) / z
end
return Moods
