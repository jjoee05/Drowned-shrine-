--!strict
-- THE LIGHT PLAN: how bright and how far every lamp in the game reaches, in ONE place. Owner: people chat (light).
-- Jamie, 29 Dec 16:22, from his Xbox: "should be dim and mainly lit by street lamps with reflections". Before this the road got about six times the light it should: nine posts of 3.4 reaching 36 studs each,
-- lamps inside the shops shining through their walls (a lamp without shadows does), and three client modules adding more, none of them knowing of the others.
-- The budget, in Roblox brightness on a pale thing: right under a post about 1; between two posts about 0.2, and most of that from the sky; a candle 1 on its own table and nothing across the room.
-- A Roblox lamp fades as 1 - (distance / range) squared: too even. A real flame is hot close by and falls away fast, so what matters is made of two or three lamps of different reach (post.core, main, wide).
-- LightPlan.apply(map) rewrites the lamps of a map when it is put up (server/Maps); client/LaneLight and client/Flames take their own numbers from here.
local DayFace = require(script.Parent.DayFace)
local SpeedPlan = require(script.Parent.SpeedPlan)
local LightPlan = {}
export type Lamp = { b: number, r: number }
LightPlan.color = { post = "#ffb877", flame = "#ffa35c", oil = "#ffb06a", window = "#ffbd80", hearth = "#ff7a2e", gate = "#8fa6e8" }
LightPlan.post = { core = { b = 1.5, r = 6 }, main = { b = 1.15, r = 24 }, wide = { b = 0.16, r = 48 } } -- a gas post in the street
LightPlan.bay = { b = 0.5, r = 13 } -- what a lit shop window throws on the pavement
LightPlan.flame = { own = 0.55, core = 1.15, glass = 0.8 } -- a flame that no map lamp belongs to; the hot spot at any wick
LightPlan.rooms, LightPlan.bounce = 0.75, 0.6
-- THE ROOMS (30 Dec). Jamie still did not like them: the lamps had been fitted to a true light simulation, and a true simulation of one kind of lamp is one even orange. Now it is lit the way a painter would:
--   lamps    keep their place and strength but reach less far, so each one is a pool with dusk between it and the next; a little whiter, so wood stays brown and plaster stays plaster
--   shadows  the soft lamps that stood for bounced light are a third as strong and COOL: the evening is in the shadows, the warmth is under the lamps
--   evening  world/lib/shop_light puts a blue light outside the windows; its bars lie on the floor
LightPlan.room = { lamp = { b = 2.9, r = 21, k = "#ffce9e" }, fire = { b = 3.2, r = 16, k = "#ff8a48" }, wax = { b = 1.7, r = 12, k = "#ffbd86" }, fill = { b = 0.36, r = 30, k = "#8c9cd6" } }
-- The fit gave one lamp 0.1 and its neighbour 5, each shop differently: the great hall was black and the front of the same shop burnt out. Its choice is kept only as a lean (to the power 0.3); one it had all but put out (it hung in empty air) stays out.
-- low = under the ground: bare dark stone gives nothing back, so the lamps there carry further. name of the lamp's part, its colour (to know a fire), is it a candle's → brightness, range, colour
function LightPlan.inRoom(name: string, b: number, r: number, hex: string, wax: boolean?, at: Vector3?): (number, number, string)
	local g = tonumber(string.sub((string.gsub(hex, "#", "")), 3, 4), 16) or 200
	local q = if name == "Fill" then LightPlan.room.fill elseif name == "HearthFire" or g < 160 and b > 1 then LightPlan.room.fire elseif wax then LightPlan.room.wax else LightPlan.room.lamp
	if name == "Fill" then return math.clamp(b, 0.25, 1) * q.b, q.r, q.k end
	local e = b * r / 20
	if e < 0.09 then return b, r, q.k end
	local lean = math.clamp((e / 2.6) ^ 0.3, 0.7, 1.15)
	local y = if at then at.Y else 5
	local pale = if at and y > 0 and at.X < 14.6 and at.Z < 24.4 then 0.58 else 1 -- the front room and upstairs: six lamps close together on pale plaster, which gives everything back
	local far = if y < 0 then 1.35 elseif y > 9.8 then 1.12 else 1
	return q.b * lean * pale * (if far > 1.3 then 1.25 else 1), q.r * far, q.k
end
LightPlan.outside = 0.12 -- how much of a room's lamps is left while nobody is inside: they would shine through the walls
-- name = the lamp's part, m = the map, z = world z (the shops lie at z > 0). → brightness, range, colour (nil = as it was), shadows (nil = as it was)
function LightPlan.lamp(m: string, name: string, b: number, r: number, hex: string, z: number): (number, number, string?, boolean?)
	local C = LightPlan.color
	hex = string.lower((string.gsub(hex, "#", "")))
	if name == "HearthFire" or hex == "ff8a3a" then return math.min(b, 1.5) * 0.85, r * 0.8, C.hearth, nil end
	if string.match(m, "^Area_road") then -- the forest: only the cart's own lanterns
		return b * 0.95, r * 1.2, C.oil, nil -- 29 Dec 22:16, Jamie: "very dim so the lights show better but not dark": the wood is lifted to dusk (Moods.Area_road) and the lanterns with it (rooms chat)
	end
	if name == "StreetLight" then
		if b > 3 and r > 30 then return LightPlan.post.main.b, LightPlan.post.main.r, C.post, false end
		if hex == "8fb0ff" then return 0.35, 9, C.gate, nil end
		if hex == "a8d88a" then return 0.45, 9, nil, nil end
		if r >= 34 then return 0.5, 24, C.window, nil end -- the clock
		return b * 0.5, r * 0.72, C.oil, nil
	end
	if name == "ShopLight" then
		if b > 2 then return 0.85, 8, C.window, nil end -- in a neighbour's bay
		return b * 0.62, r * 0.72, C.window, nil
	end
	if name == "StarLight" then return b * 0.45, r * 0.7, C.window, nil end
	if string.match(m, "^Shop") then
		if hex == "7a4b9c" or hex == "8fa8ff" then return b * 0.6, r * 0.8, nil, nil end
		return b * 0.62, r * 0.86, C.oil, nil
	end
	if string.match(m, "^Area_") then -- the night places (people chat, 30 Dec): dusk like the forest road; whatever is a flame gets an oil lamp's colour and reach, magic keeps its own
		local c = Color3.fromHex(hex)
		if c.R > c.B * 1.35 then return b * 0.95, r * 1.2, if c.G > 0.55 then C.oil else C.hearth, nil end
		return b * 0.9, r * 1.1, nil, nil
	end
	return b, r, nil, nil
end
-- the town shop's own rooms, in the world: a lamp in there is nothing to the street, and the other way round
function LightPlan.indoors(p: Vector3): boolean return p.X > -17 and p.X < 46 and p.Z > 0.6 and p.Z < 50 and p.Y > -18 and p.Y < 46 end
local BRIGHT = { flame = true, flames = true, core = true, ember = true, embers = true }
-- SHADOWS FOR EVERY THING (Jamie, 29 Dec 16:27: "consider shadows for every single item in the entire game"). 2,713 of the 4,112 parts of the lane threw none, so nothing sat on anything.
-- Now everything solid does; not glass, not what glows, not water, not crumbs, and not the cage of a lantern round its own flame.
-- WINDOWS: a sheet of Neon is a coloured card. Such a pane goes dark here and gets the attribute Window; client/Windows hangs a lit room behind it. Other glowing things keep a third of their glow.
local function solid(map: Instance, lamps: { Vector3 })
	-- where somebody stands and works: near there small things keep their shadow (Shared/SpeedPlan.casts, 31 Dec: nearly every part of the lane was drawn again for every shadow)
	local spots, ground = {}, math.huge
	local marks = map:FindFirstChild("Markers")
	for _, k in if marks then marks:GetChildren() else {} do
		if k:IsA("BasePart") and (k.Name == "Customer" or k.Name == "Till" or string.find(k.Name, "^Bench") or string.find(k.Name, "Spawn")) then
			table.insert(spots, k.Position)
			ground = math.min(ground, k.Position.Y)
		end
	end
	for _, d in map:GetDescendants() do
		if not d:IsA("BasePart") then continue end
		local s, n = d.Size, d.Name
		local big, small = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
		if d.Material == Enum.Material.Neon then
			if BRIGHT[n] or big < 0.3 then continue end
			local mid = s.X + s.Y + s.Z - big - small
			if d.ClassName == "Part" and small <= 0.35 and mid >= 1.4 and s.Y > 0.5 then
				d:SetAttribute("Window", true)
				d.Material, d.Color = Enum.Material.SmoothPlastic, Color3.fromHex("#120e0b")
			else
				d.Color = Color3.new(d.Color.R * 0.36, d.Color.G * 0.33, d.Color.B * 0.3)
			end
		elseif d.Material ~= Enum.Material.Glass and d.Transparency < 0.3 and big >= 0.22 and n ~= "Water" and n ~= "PuddleBed" and n ~= "Contact" and n ~= "glass" then
			local cage = false
			if big < 3.2 then for _, q in lamps do if (q - d.Position).Magnitude < 1.5 then cage = true break end end end
			if not cage then
				local cf, tall, away = d.CFrame, 0, if #spots == 0 then -1 else math.huge
				tall = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
				for _, q in spots do away = math.min(away, Vector2.new(q.X - cf.X, q.Z - cf.Z).Magnitude) end
				d.CastShadow = not SpeedPlan.ground(d:GetAttribute("Mesh") or n) and SpeedPlan.casts(big, small, tall, if #spots == 0 then 9 else cf.Y + tall / 2 - ground, away)
			end
		end
	end
end
function LightPlan.apply(map: Instance)
	local lamps = {}
	for _, l in map:GetDescendants() do if l:IsA("Light") and l.Parent and l.Parent:IsA("BasePart") then table.insert(lamps, l.Parent.CFrame.Position) end end
	if string.match(map.Name, "^Street$") or string.match(map.Name, "^Shop") or string.match(map.Name, "^Area_") then solid(map, lamps) end
	for _, l in map:GetDescendants() do
		-- the rooms' own plan (world/lib/shop_light) is kept, but dimmer: Jamie wants it dim, and pale walls wash out first
		if l:IsA("Light") and l:GetAttribute("Dimmed") and not l:GetAttribute("Evened") and string.match(map.Name, "^Shop") then -- fitted to a followed light (tools/light), then lit on purpose (LightPlan.room)
			l:SetAttribute("Evened", true)
			local b, r, k = LightPlan.inRoom(if l.Parent then l.Parent.Name else "", l.Brightness, (l :: any).Range, l.Color:ToHex(), l:GetAttribute("Wax") == true, if l.Parent then l.Parent.CFrame.Position else nil)
			l.Brightness = b;
			(l :: any).Range = r
			l.Color = Color3.fromHex(k)
		end
		if l:IsA("Light") and l:GetAttribute("Planned") and not l:GetAttribute("Dimmed") and string.match(map.Name, "^Shop") and l.Parent then
			l:SetAttribute("Dimmed", true)
			l:SetAttribute("Evened", true)
			l.Brightness *= if l.Parent.Name == "Bounce" then (if l.Shadows then 1 else LightPlan.bounce) else LightPlan.rooms
		end
		if l:IsA("Light") and l.Parent and l.Parent:IsA("BasePart") and l:GetAttribute("Planned") == nil then
			local c = l.Color
			local b, r, hex, sh = LightPlan.lamp(map.Name, l.Parent.Name, l.Brightness, (l :: any).Range, c:ToHex(), l.Parent.CFrame.Position.Z)
			l:SetAttribute("Planned", true)
			if l.Parent.Name == "StreetLight" and b == LightPlan.post.main.b and r == LightPlan.post.main.r then l:SetAttribute("Post", true) end
			l.Brightness = b;
			(l :: any).Range = r
			if hex then l.Color = Color3.fromHex(hex) end
			if sh ~= nil then l.Shadows = sh end
			if string.match(map.Name, "^Area_road") then l.Shadows = true end
		end
	end
	local marks = map:FindFirstChild("Markers") -- the pitches in the open (day, 31 Dec): every lamp above was right by itself, and six of them met on the customer's face
	local spot = marks and marks:FindFirstChild("Customer")
	if spot then DayFace.apply(map, (spot :: BasePart).Position) end
end
return LightPlan
