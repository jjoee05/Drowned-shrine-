--!nonstrict
-- THE FILM OF A WAND BEING TRIED, on this screen: camera, soft focus, black bars, the ribbon of light behind the tip. Owner: day. Where the camera is: Shared/DayFilm. Called by client/DayWonder, which keeps the clock.
--   DayFilm.play(q, s, root) → the side the camera stands on   q = State.wonder, s = the wonder, root = where the customer stands      DayFilm.step(t, tip)   t = seconds from the snap      DayFilm.stop()      DayFilm.tip(actor, root) → Vector3 | nil
-- The whole film for the first few, for a wrong one and for everything rare; for the plain rest only the eyes lean in, so that it never gets in the way. Any button gives the eyes back; the magic goes on.
local Lighting = game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Film = require(Shared.DayFilm)
local Actors = require("./ActorRenderer")
local Camera = require("./Camera")
local Controls = require("./Controls")
local Theme = require("./UI/Theme")
local V3, CF = Vector3.new, CFrame.new
local Day = { seen = 0 }
local LENGTH = 2.76 * 0.66 -- a wand in a customer's hand, grip to tip (client/ActorRenderer: scale 0.66)
local now, gui, bars, focus
function Day.tip(actor, root)
	local rig = actor and Actors.rigOf and Actors.rigOf(actor)
	if not rig then return nil end
	local ok, grip = pcall(rig.boneCF, rig, "GripR")
	if not ok or not grip then return nil end
	return root:PointToObjectSpace((grip * CF(0, 0, -LENGTH)).Position), root:PointToObjectSpace((grip * CF(0, 0, -LENGTH * 0.7)).Position)
end
-- nothing of the map between the wide camera and his face, all the way out
local function free(root, q)
	local face = (root * CF(0, 4.9, 0)).Position
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local not_ = {}
	for _, n in { "Actors", "ActorRigs", "DayWonder", "LampMoth" } do local f = workspace:FindFirstChild(n) if f then table.insert(not_, f) end end
	for _, p in game:GetService("Players"):GetPlayers() do if p.Character then table.insert(not_, p.Character) end end
	rp.FilterDescendantsInstances = not_
	local function open(t)
		local eye = (root * (Film.shot(t, q))).Position
		local d = eye - face
		return not workspace:Raycast(face, d + d.Unit * 0.6, rp)
	end
	for _, near in { 1, 0.86, 0.74, 0.62 } do -- the close shot goes round posts and jars by keeping nearer to him
		q.near = near
		local clear = true
		for i = 0, 6 do if not open(-(q.look + q.wind + 0.4) * (1 - i / 6.2)) then clear = false break end end
		if clear then break end
	end
	for _, at in Film.places do
		q.side, q.w = at[1], at[2]
		local clear = true
		for _, t in { 0.12, 0.6, q.long * 0.6, q.long } do
			local eye = (root * (Film.shot(t, q))).Position
			local d = eye - face
			if workspace:Raycast(face, d + d.Unit * 0.8, rp) then clear = false break end
		end
		if clear then return true end
	end
	return false
end
local function letGo(quick)
	local f = now
	if not f or not f.shot then return end
	f.shot = nil
	pcall(Camera.release, if quick then 0.45 else 1)
	if Controls.context == "cutscene" and Controls.setContext then pcall(Controls.setContext, "play") end
	focus.Enabled = false
end
function Day.stop()
	local f = now
	if not f then return end
	letGo()
	now = nil
	if f.press then f.press:Disconnect() end
	if f.lean then Camera.setFov("wonder", nil) end
	f.ribbon:Destroy()
	if f.hum then pcall(f.hum.stop, f.hum, 0.1) end
	for _, b in bars do b.Size = UDim2.new(1, 0, 0, 0) end
	gui.Enabled = false
end
function Day.play(q, s, root)
	Day.stop()
	if q.quick then return end
	Day.seen += 1
	local cam = workspace.CurrentCamera
	local v = cam.ViewportSize
	local f = { q = { look = q.look or 1, wind = q.wind or 1, long = s.long, aspect = if v.Y > 1 then v.X / v.Y else 1.78, r = q.r, beast = s.beast, small = s.beast and s.kind == "feather" }, root = root, look = q.look or 1 }
	-- the ribbon
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "WandRibbon", V3(0.05, 0.05, 0.05), 1, true, false, false, false, false
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local t = Instance.new("Trail")
	local c = Color3.fromHex(q.color or "#ffe6b0")
	t.Attachment0, t.Attachment1, t.Enabled = a, b, false
	t.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.6), c)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.4, 0.45), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new(1, 0.1)
	t.Lifetime, t.MinLength, t.LightEmission, t.LightInfluence, t.FaceCamera = 0.42, 0.02, 1, 0, false
	t.Parent = p
	p.Parent = workspace
	f.ribbon, f.trail, f.a, f.b, f.actor = p, t, a, b, q.actor
	now = f
	local at = root.Position + V3(0, 4.6, 0)
	local mine = Controls.context == "play" and Camera.mode == "play" and not Camera.uiMode and (cam.CFrame.Position - at).Magnitude < 30
	if not mine then return end
	if (q.r or 1) >= 3 or Day.seen <= 3 or q.wrong and Day.seen <= 8 then
		if not free(root, f.q) then f.q.short = true end -- nowhere to stand: the close shot only, and then his own eyes again
		f.clock = -(f.look + f.q.wind + Film.HIT)
		f.shot = Camera.cutscene(function()
			local cf, fov = Film.shot(math.min(f.clock, if f.q.short then -0.001 else f.q.long), f.q)
			return root * cf, fov
		end, { hold = true, blend = 0.75, sway = if Theme.calm then 0 else 0.25 })
		if Controls.setContext then pcall(Controls.setContext, "cutscene") end
		f.press = Controls.pressed:Connect(function() if f.clock > -(f.q.wind + 0.4) then letGo(true) end end)
		gui.Enabled = true
	else
		f.lean = true
		Camera.lookAt(at, 0.8)
	end
	return f.q.side
end
function Day.step(t, tip)
	local f = now
	if not f then return end
	f.clock = t
	f.q.tip = tip
	local q = f.q
	if tip then
		local _, back = Day.tip(f.actor, f.root)
		f.ribbon.CFrame = f.root * CF(tip)
		f.b.WorldPosition = (f.root * CF(tip:Lerp(back or tip - V3(0, 0, -0.3), 0.55))).Position
	end
	f.trail.Enabled = tip ~= nil and t > -(q.wind * 0.5 + 0.4) and t < 0.75
	if f.lean then Camera.setFov("wonder", if t < 0 then -9 * math.clamp((t + q.wind + 0.4) / q.wind, 0, 1) else -9 * math.exp(-t * 5)) end
	-- its sound: something fills up with him, higher and nearer; at the top it stops dead, and for a moment there is nothing; then the whip, and the ground hears it
	if f.hum == nil and t > -(q.wind + 0.4) then f.hum = Theme.sound("hum", { loop = true, vol = 0.01 }) or false end
	if f.hum and f.hum.set then
		local up = math.clamp((t + q.wind + 0.4) / q.wind, 0, 1)
		pcall(f.hum.set, f.hum, { pitch = 0.5 + 0.75 * up * up, vol = if up < 1 then 0.12 + 0.75 * up * up else 0.01 })
	end
	if not f.hit and t >= 0 then
		f.hit = true
		if f.hum then pcall(f.hum.stop, f.hum, 0.05) f.hum = false end
		if (q.r or 1) >= 3 then Theme.sound("boom", { vol = 0.2 + 0.05 * q.r, pitch = 0.62 }) end
		if not Theme.calm then
			Camera.shake(0.18 + 0.05 * (q.r or 1), 0.5)
			local ok, H = pcall(require, "./Feel/Haptics")
			if ok then H.pulse(0.5 + 0.07 * (q.r or 1), 0.6, 0.22) end
		end
	end
	if f.shot then
		local cf, _, sharp, blur = Film.shot(math.min(t, if q.short then -0.001 else q.long), q)
		focus.Enabled = Controls.device ~= "touch" or (q.r or 1) >= 3
		focus.FocusDistance, focus.InFocusRadius, focus.FarIntensity, focus.NearIntensity = sharp, 1.6 + 5 * (1 - blur), 0.75 * blur, 0.4 * blur
		if q.short and t > 0.35 or t > q.long - 0.9 then letGo() end
	end
	local k = if f.shot then Film.bars(t, q) else math.max(0, (f.bar or 0) - 0.06)
	f.bar = k
	for _, b in bars do b.Size = UDim2.new(1, 0, 0.105 * k, if k > 0.01 then 1 else 0) end
end
function Day.start()
	gui = Theme.new("ScreenGui", { Name = "DayFilm", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 16, Enabled = false, ScreenInsets = Enum.ScreenInsets.None, Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") })
	bars = {}
	for i = 1, 2 do bars[i] = Theme.new("Frame", { Name = "Bar" .. i, AnchorPoint = Vector2.new(0, i - 1), Position = UDim2.fromScale(0, i - 1), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui }) end
	focus = Instance.new("DepthOfFieldEffect")
	focus.Name, focus.Enabled = "DayFocus", false
	focus.Parent = Lighting
end
return Day
