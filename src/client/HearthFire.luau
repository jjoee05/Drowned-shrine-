--!strict
-- THE GREAT HEARTH BURNS. Owner: day. art/models/hall_set `hall_fire` is nine tongues of flame, each in two or three coats (tongue1, inner1, heart1 …), every one a piece of its own.
-- Here they leap: each stretches, sinks and leans by its own slow noise, the coats of one tongue together; the coals breathe. Looks only, on this screen only, and only near.
local Run = game:GetService("RunService")
local HearthFire = { power = 1 } -- power: how high the whole fire stands (client/HallHonour)
local NEAR, FAR = 70, 130 -- studs: every frame inside the first, a few times a second up to the second, still beyond
type Lick = { part: BasePart, home: CFrame, size: Vector3, foot: number, n: number, at: Vector3 }
local fires: { [Instance]: { at: Vector3, licks: { Lick }, coals: BasePart?, glow: number } } = {}

-- how tongue n stands at time t: height (1 = as it was made), lean to the side and forward (radians). Pure, for the test
function HearthFire.pose(n: number, t: number): (number, number, number)
	local p = n * 1.93
	local slow = math.noise(t * 0.9, p, 0.5)
	local quick = math.noise(t * 3.1, p, 7.5)
	local h = 1 + 0.42 * slow + 0.3 * quick
	return math.clamp(h, 0.55, 1.4), 0.16 * math.noise(t * 1.3, p, 3.5), 0.08 * math.noise(t * 1.7, p, 11.5)
end

local function take(prop: Instance)
	if fires[prop] then return end
	local licks: { Lick } = {}
	local coals: BasePart? = nil
	for _, d in prop:GetDescendants() do if d:IsA("BasePart") then
		local kind, n = string.match(d.Name, "^(%a+)(%d+)$")
		if kind == "tongue" or kind == "inner" or kind == "heart" then
			table.insert(licks, { part = d, home = d.CFrame, size = d.Size, foot = d.Size.Y / 2, n = tonumber(n) :: number, at = d.CFrame.Position })
		elseif d.Name == "coals" then coals = d end
	end end
	if #licks == 0 then return end
	fires[prop] = { at = licks[1].at, licks = licks, coals = coals, glow = if coals then coals.Transparency else 0 }
	prop.Destroying:Once(function() fires[prop] = nil end)
end

function HearthFire.step(t: number, eye: Vector3, slow: boolean)
	for prop, f in fires do
		local d = (f.at - eye).Magnitude
		if d < NEAR or d < FAR and slow then
			for _, l in f.licks do if l.part.Parent then
				local h, side, fore = HearthFire.pose(l.n, t)
				h *= HearthFire.power
				l.part.Size = Vector3.new(l.size.X * math.max(0.7, 1.12 - 0.12 * h), l.size.Y * h, l.size.Z)
				-- it turns about its foot, in the coals
				l.part.CFrame = l.home * CFrame.new(0, -l.foot, 0) * CFrame.Angles(fore, 0, side) * CFrame.new(0, l.foot * h, 0)
			end end
			if f.coals then f.coals.Transparency = math.clamp(f.glow + 0.12 + 0.14 * math.noise(t * 0.7, 2.5, 9.5), 0, 1) end
		end
	end
end

function HearthFire.watch(map: Instance)
	local function look(d: Instance) if d.Name == "Prop_hall_fire" then task.defer(take, d) task.delay(2, take, d) end end -- and once more, if its pieces came after it
	for _, d in map:GetDescendants() do look(d) end
	map.DescendantAdded:Connect(look)
end

function HearthFire.init() end
function HearthFire.start()
	local function map(m: Instance) if m.Name == "Area_hall" then HearthFire.watch(m) end end
	for _, m in workspace:GetChildren() do map(m) end
	workspace.ChildAdded:Connect(map)
	local n = 0
	Run.RenderStepped:Connect(function()
		if next(fires) == nil then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		n += 1
		HearthFire.step(os.clock(), cam.CFrame.Position, n % 8 == 0)
	end)
end
return HearthFire
