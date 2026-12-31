--!nonstrict
-- THE END, IN THE REAL LANE. Owner: day. UI/Ending has the words; until 31 Dec it had a street of its own under them, cut out of paper, after a hundred minutes in the real one. Now the camera goes down the Lane while the credits run,
-- the thirteen old signs are dark once more, and for every name that comes home it stands before that maker's own sign and the lamp takes. Then up, and the whole row burns. The names of Story/Credits are in the order of Shared/DayMakers.LIST.
-- Ending.begin() → true when there is a Lane to do it in (else UI/Ending draws its own) · name(i) · all() · done()
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.DayMakers)
local Camera = require("./Camera")
local V3 = Vector3.new
local E = { on = false }
local at, look_, want, wantLook, fov, slow = nil :: any, nil :: any, nil :: any, nil :: any, 56, 1.5
local walk = nil :: number? -- going down the Lane, seconds
local function makers() return require("./DayMakers") end
local SIDE = { [1] = 1, [13] = 1 } -- which side of the board we stand on; the others from the left, as one comes down the Lane
local function before(i: number): (Vector3, Vector3) -- where one stands to read that sign: the boards hang across the wall and are lettered on both faces, so: beside it, face to face
	local m = Plan.LIST[i]
	local lamp = (Plan.at(i) * CFrame.new(Plan.LAMP)).Position
	local side, out = SIDE[i] or -1, if m.side < 0 then 1 else -1 -- out = away from the wall
	return lamp + V3(5.6 * side, -0.5, 1.5 * out), lamp + V3(0, -1.05, 0.25 * out)
end
local key = nil :: any -- one warm light on the letters, that goes with us
local function lamp_(p: Vector3, to: Vector3)
	if not key then
		key = Instance.new("Part")
		key.Name, key.Size, key.Transparency = "EndingKey", V3(0.1, 0.1, 0.1), 1
		key.Anchored, key.CanCollide, key.CanQuery, key.CanTouch, key.CastShadow = true, false, false, false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 196, 128), 9, 0, false
		l.Parent = key
		key.Parent = workspace
	end
	key.CFrame = CFrame.new(to:Lerp(p, 0.34) + V3(0, 0.5, 0))
	local l = key:FindFirstChildOfClass("PointLight")
	l.Brightness = 0.35
	game:GetService("TweenService"):Create(l, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, 0.6), { Brightness = 1.9 }):Play()
end
local function mood(k, s) pcall(function() require("./Atmosphere").set(k, s) end) end
local function shot(_, dt)
	dt = math.clamp(dt or 1 / 60, 0, 0.1)
	if walk then
		walk += dt
		local x = -66 + walk * 5.4
		want, wantLook = V3(x, 8.2 + 0.5 * math.sin(walk * 0.4), -20.4), V3(x + 20, 7.4, -21 - 6 * math.sin(walk * 0.23))
		if not at then at, look_ = want, wantLook end
	end
	local k = 1 - math.exp(-dt * slow)
	at, look_ = at:Lerp(want, k), look_:Lerp(wantLook, 1 - math.exp(-dt * slow * 1.35))
	return CFrame.lookAt(at, look_), fov
end
function E.begin(): boolean
	if not workspace:FindFirstChild("Street") then return false end
	E.on, at, look_, walk, slow, fov = true, nil, nil, 0, 1.5, 58
	makers().force({})
	mood("Night", 0)
	local ok = pcall(Camera.cutscene, shot, { hold = true, blend = 0 })
	if not ok then E.done() return false end
	return true
end
local home = {}
function E.name(i: number)
	if not E.on or not Plan.LIST[i] then return end
	walk = nil
	home["m" .. i] = true
	want, wantLook = before(i)
	lamp_(want, wantLook)
	fov = 46
	if not at or (want - at).Magnitude > 60 then at, look_ = want + V3(4, 0.6, 0), wantLook end -- the far end of the Lane: we are simply there
	task.delay(0.55, function() if E.on then makers().force(home) end end) -- first one sees whose it is, dark, and then it takes
end
function E.all() -- every one of them, and up over the roofs of the stalls: the row from end to end
	if not E.on then return end
	for i in Plan.LIST do home["m" .. i] = true end
	makers().force(home)
	makers().wave()
	game:GetService("Lighting"):SetAttribute("Dial", 0.6) -- a phone in a bright room must see the people in the doorways too
	mood("Dawn", 7) -- and it gets light
	if key then key:Destroy() key = nil end
	walk, slow, fov = nil, 0.7, 62
	want, wantLook = V3(-52, 15.5, -19.5), V3(10, 7.5, -24)
	if not at or (want - at).Magnitude > 90 then at, look_ = want + V3(-6, -5, 0), wantLook end
end
function E.done()
	if not E.on then return end
	E.on, home = false, {}
	makers().force(nil)
	if key then key:Destroy() key = nil end
	game:GetService("Lighting"):SetAttribute("Dial", nil)
	mood(nil, 1)
	pcall(Camera.release, 0)
end
return E
