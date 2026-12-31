--!nonstrict
-- The letter over the counter, on this screen (Shared/DayLetter): it hangs from a nail, whoever presses Read has it before his eyes until he walks off or presses again, and it can be torn. Owner: day.
-- What is written on it is ink on the sheet (a SurfaceGui), not a panel: nothing opens, nothing has to be closed.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Plan = require(Shared.DayLetter)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local CF, V3 = CFrame.new, Vector3.new
local Letter = {}
local live, look = nil, 0
local INK = Theme.hex("#241c2c")
local function sound(n, vol, pitch)
	local a = Theme.audio()
	if a and a.play then pcall(a.play, n, nil, { vol = vol, pitch = pitch }) end
end
function Letter.write(f) -- f: a frame of Plan.CANVAS. Also what tools/uishot draws
	local F = Theme.F
	local Draw = require("./UI/Draw")
	local function say(str, y, h, size, font, align, x, w) return Theme.text(f, str, x or 62, y, w or 576, h, { font = font or F.hollow, size = size, color = INK, align = align, wrap = true, z = 2 }) end
	say(Plan.HEAD, 84, 52, 38)
	local y = 170
	for i, l in Plan.LINES do
		local h = Plan.HIGH[i]
		say(l, y, h, if i == 1 then 52 else 42)
		y += h + 22
	end
	say(Plan.NAME, 742, 62, 46, nil, "r", 162, 476)
	Draw.hookV(f, 60, 872, 17, INK, { z = 3 }) -- very small. Nobody says a word about it
end
local function sheet(folder, model, name) -- the paper (art/models/day_letter.mjs), and before it a clear pane that carries the ink: a SurfaceGui cannot lie on a bent mesh
	local rig = Rig.new(model, {}, folder, RS:FindFirstChild("Meshes"))
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = name, V3(Plan.SIZE[1], Plan.SIZE[2], 0.002), 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return { p = p, put = function(cf) if rig then rig:apply(cf) end p.CFrame = cf * CF(0, 0, -0.004) end, gone = function() if rig then rig:destroy() end p:Destroy() end }
end
local function ink(p, half) -- the written side; half -1 | 1 = only what stands on that half (its own +X is on our left)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence, g.ClipsDescendants = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(Plan.CANVAS[1], Plan.CANVAS[2]), 0.55, true
	local cut = Theme.new("Frame", { Name = "Cut", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromScale(if half == -1 then 0.5 else 0, 0), Size = UDim2.fromScale(if half then 0.5 else 1, 1), Parent = g })
	local f = Theme.new("Frame", { Name = "Ink", BackgroundTransparency = 1, Position = UDim2.fromOffset(if half == -1 then -Plan.CANVAS[1] / 2 else 0, 0), Size = UDim2.fromOffset(Plan.CANVAS[1], Plan.CANVAS[2]), Parent = cut })
	Letter.write(f)
	g.Parent = p
	return g
end
local function stop()
	if live then live.folder:Destroy() live = nil end
end
local function start(at)
	local folder = Instance.new("Folder")
	folder.Name = "DayLetter"
	local w = { folder = folder, at = at, k = 0, up = false, t = 0 }
	w.page = sheet(folder, "day_letter", "page")
	w.gui = ink(w.page.p)
	local nail = Rig.new("day_letter_nail", {}, folder, RS:FindFirstChild("Meshes"))
	if nail then nail:apply(at * CF(0, 0.6, -0.004)) end
	folder.Parent = workspace
	live = w
end
local function place(): CFrame?
	local d = ClientState.data
	local f = d.flags or {}
	if d.stage ~= 2 or f.forged == nil or f.forgedDay ~= d.day or not (d.phase == "Dawn" or d.phase == "Day") then return nil end
	local map = workspace:FindFirstChild("Shop2")
	local l = map and map:FindFirstChild("Markers")
	local c = l and l:FindFirstChild("Customer")
	return if c then Plan.spot(c.CFrame) else nil
end
local function me() local c = Players.LocalPlayer and Players.LocalPlayer.Character return c and c:FindFirstChild("HumanoidRootPart") end
function Letter.read() -- pressed: up before the eyes; pressed again: back on its nail
	local w = live
	if not w or w.tear then return end
	w.up, w.since = not w.up, 0
	local r = me()
	w.from = r and r.Position
	sound("paper", 0.6, if w.up then 1 else 0.9)
end
function Letter.isUp(): boolean return live ~= nil and live.up == true end
local function tear(w)
	w.tear, w.up = 0, false
	w.halves = {}
	for i, s in { -1, 1 } do
		local q = sheet(w.folder, if s < 0 then "day_letter_l" else "day_letter_r", "half")
		ink(q.p, s)
		w.halves[i] = { q, s }
	end
	w.page.gone()
	sound("paper", 0.9, 0.72)
end
local function step(dt)
	local w = live
	if not w then
		look -= dt
		if look > 0 then return end
		look = 0.3
		local at = place()
		if at and ClientState.data.flags.forged ~= "torn" then start(at) end
		return
	end
	w.t += dt
	if w.tear then
		w.tear += dt
		for _, h in w.halves do h[1].put(w.at * Plan.torn(h[2], w.tear)) end
		if w.tear > 0.55 and not w.rip then w.rip = true sound("paper", 1, 1.25) end
		if w.tear > Plan.TEAR then stop() end
		return
	end
	if (w.near or 0) < w.t then
		w.near = w.t + 0.3
		if not place() then return stop() end
		if ClientState.data.flags.forged == "torn" then return tear(w) end
	end
	if w.up then
		w.since += dt
		local r = me()
		if w.since > Plan.HOLD or r and w.from and (r.Position - w.from).Magnitude > Plan.WALK then w.up = false sound("paper", 0.4, 0.9) end
	end
	w.k = math.clamp(w.k + (if w.up then dt / 0.55 else -dt / 0.45), 0, 1)
	local rest = w.at * Plan.hang(w.t)
	local k = Plan.sm(0, 1, w.k)
	local cam = workspace.CurrentCamera
	local cf = rest
	if k > 0 then
		local held = Plan.held(cam.CFrame, math.rad(cam.FieldOfView)) * CF(0.004 * math.sin(w.t * 1.7), 0.004 * math.sin(w.t * 1.1), 0)
		cf = rest:Lerp(held, k) + V3(0, -0.12 * math.sin(k * math.pi), 0)
	end
	w.page.put(cf)
	w.gui.LightInfluence = 0.55 - 0.45 * k -- close to the eyes one reads it, whatever the hour
end
function Letter.start()
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(p, who) if p.Name == "Do_letter" and p:GetAttribute("Tear") ~= true and (who == nil or who == Players.LocalPlayer) then Letter.read() end end)
	RunService:BindToRenderStep("DayLetter", Enum.RenderPriority.Camera.Value + 3, function(dt) -- after the camera has its place
		local ok, e = pcall(step, dt)
		if not ok then warn("[DayLetter] " .. tostring(e)) stop() look = 5 end
	end)
end
return Letter
