--!nonstrict
-- FAR AWAY IN THE MIST. Owner: nights. Measured with tools/night_view: in the wood, the glade, at the bridge and on the mountain more than half of all that was drawn lay beyond 90 studs, in the mist, much of it pebbles, moss and
-- mushrooms a few dots wide; on the mountain also a whole cave behind a ridge. Here every thing of a night place that is far AND small on the screen fades out, and fades in again as you come. Lamps and whatever glows never: they are how one finds the way.
-- Only on this player's screen, only with LocalTransparencyModifier. The leaves and plants on the ground are client/GroundDetail's and are left alone. Started by client/MissionClient for every night and every walk.
--   Far.small(radius, distance, limit) → bool     Far.start(C)     Far.ZONES = what stands behind what
local Far = { NEAR = 75, TV = 0.014, PHONE = 0.022, FADE = 0.45, BACK = 0.85 }
local FINE = { litter = true, stones = true, wood = true, blades = true, growth = true }
-- studs along Z from Arrive1. Who stands beyond `from` cannot see what lies beyond `hide` (looked at from there, with it and without it: no difference)
Far.ZONES = {
	Area_mountain = {
		{ from = function(z) return z > -95 end, hide = function(z) return z < -288 end }, -- from the farm: the bowl and the cave are behind the ridge
		{ from = function(z) return z < -285 end, hide = function(z) return z > -70 end }, -- from the bowl: the farm is down in the valley
	},
}
function Far.small(r, d, limit) return d > Far.NEAR and r / d < limit end
local function others(p) -- client/GroundDetail has it
	local m = p.Parent
	return FINE[p.Name] and m and (string.sub(m.Name, 1, 11) == "Prop_floor_" or string.sub(m.Name, 1, 11) == "Prop_cover_" or string.sub(m.Name, 1, 10) == "Prop_town_" or string.sub(m.Name, 1, 9) == "Prop_surf")
end
local function glows(p)
	return p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass or p:FindFirstChildWhichIsA("Light") ~= nil or p:FindFirstChildOfClass("ParticleEmitter") ~= nil or p:FindFirstChildOfClass("Beam") ~= nil
end
function Far.start(C)
	local name = C.area
	if type(name) ~= "string" or string.sub(name, 1, 5) ~= "Area_" then return end
	local limit = if C.small then Far.PHONE else Far.TV
	local list, moving, zero = {}, {}, nil
	local function take(p)
		if not p:IsA("BasePart") or not p.Anchored or p.Transparency >= 1 or others(p) or glows(p) then return end
		table.insert(list, { p = p, at = p.Position, r = p.Size.Magnitude / 2, v = 0 }) -- v: 0 = there, 1 = gone
	end
	local map, heard = nil, nil
	local function adopt()
		map = workspace:FindFirstChild(name)
		if not map then return end
		local mk = map:FindFirstChild("Markers")
		local a = mk and mk:FindFirstChild("Arrive1")
		zero = a and a.Position.Z
		for _, d in map:GetDescendants() do take(d) end
		heard = C:keep(map.DescendantAdded:Connect(take))
	end
	local cursor = 1
	local zones = Far.ZONES[name]
	local function look(e, eye, behind)
		local gone = Far.small(e.r, (e.at - eye).Magnitude, if e.want == 1 then limit else limit * Far.BACK) -- comes back a little sooner than it went: nothing flickers
		if not gone and behind and behind(e.at.Z - zero) then gone = true end
		local want = if gone then 1 else 0
		if e.want ~= want then
			e.want = want
			if e.v ~= want then moving[e] = true end
		end
	end
	local first = true
	C:frame(function(dt)
		if not map or map.Parent == nil then
			table.clear(list)
			table.clear(moving)
			if heard then heard:Disconnect() heard = nil end
			adopt()
			cursor, first = 1, true
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local eye, behind = cam.CFrame.Position, nil
		if zones and zero then for _, z in zones do if z.from(eye.Z - zero) then behind = z.hide end end end
		for _ = 1, math.min(#list, if first then #list else 400) do
			if cursor > #list then cursor = 1 end
			local e = list[cursor]
			if e.p.Parent == nil then
				moving[e] = nil
				list[cursor] = list[#list]
				list[#list] = nil
			else
				look(e, eye, behind)
				if first and e.v ~= e.want then -- behind the loading screen: at once
					e.v = e.want
					e.p.LocalTransparencyModifier = e.v
					moving[e] = nil
				end
				cursor += 1
			end
		end
		first = #list == 0
		for e in moving do
			local s = dt / Far.FADE
			e.v = if e.want == 1 then math.min(1, e.v + s) else math.max(0, e.v - s)
			if e.p.Parent then e.p.LocalTransparencyModifier = e.v end
			if e.v == e.want or not e.p.Parent then moving[e] = nil end
		end
	end)
	C:keep(function() for _, e in list do if e.v > 0 and e.p.Parent then e.p.LocalTransparencyModifier = 0 end end end)
	Far.live = { list = list, moving = moving }
end
return Far
