--!nonstrict
-- The ink and the pen when Hollow signs the day's sheet (Anim/folk_sign has the points, the clock and his body). It lies on the board that client/DaySheet holds in his hands. No message: whoever does "stamped" and is Hollow signs. Owner: characters.
local RunService = game:GetService("RunService")
local Actors = require("./ActorRenderer")
local Plan = require("./Anim/day_sheet")
local Sign = require("./Anim/folk_sign")
local Theme = require("./UI/Theme")
local CF, V3 = CFrame.new, Vector3.new
local FolkSign = {}
local INK = Color3.fromHex("#1c2a4a")
local live, look = nil, 0
local function stop() if live then live.folder:Destroy() live = nil end end
local function since(a): number?
	if a.Name ~= "hollow" and a:GetAttribute("Who") ~= "hollow" and a:GetAttribute("Person") ~= "hollow" then return nil end
	if a:GetAttribute("Anim") ~= "stamped" then return nil end
	local now = workspace:GetServerTimeNow()
	return now - (a:GetAttribute("AnimT0") or now) + Plan.SHOWN
end
local function part(folder, name, size, color, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, size, color, material or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame = CF(0, -300, 0)
	p.Parent = folder
	return p
end
-- the pen, from its nib up: { how far, length, thickness, colour }
Sign.PEN = { { 0.000, 0.075, 0.016, "#8d8a86" }, { 0.070, 0.090, 0.036, "#d8c9a4" }, { 0.155, 0.240, 0.026, "#d8c9a4" } }
function Sign.pen(board: CFrame, web: Vector3, t: number): CFrame -- its nib on the paper where it writes; its holder leans in the web of the thumb
	local nib = board * Sign.tip(t)
	local way = (board:PointToObjectSpace(web) - Sign.tip(t)).Unit
	return CFrame.lookAt(nib, nib + board:VectorToWorldSpace(way), board.UpVector)
end
local function start(a)
	local folder = Instance.new("Folder")
	folder.Name = "FolkSign"
	local w = { actor = a, folder = folder, ink = {}, pen = {}, heard = false }
	for i, q in Sign.ink do
		local long = (q[2] - q[1]).Magnitude
		w.ink[i] = { part(folder, "ink", V3(q[3], 0.004, long + q[3] * 0.7), INK), CFrame.lookAt((q[1] + q[2]) / 2, q[2]), q[4] }
	end
	for i, q in Sign.PEN do w.pen[i] = { part(folder, "pen", V3(q[3], q[3], q[2]), Color3.fromHex(q[4])), CF(0, 0, -(q[1] + q[2] / 2)) } end
	folder.Parent = workspace
	live = w
end
local parts, places = {}, {}
local function step(dt)
	local w = live
	if not w then
		look -= dt
		if look > 0 then return end
		look = 0.2
		local f = workspace:FindFirstChild("Actors")
		for _, a in f and f:GetChildren() or {} do
			local t = since(a)
			if t and t < Plan.LONG - 0.5 then start(a) break end
		end
		return
	end
	local a = w.actor
	local t = a.Parent and since(a)
	local rig = t and Actors.rigOf(a)
	if not t or t > Plan.LONG or not rig then return stop() end
	local L, R = rig:boneCF("HandL"), rig:boneCF("HandR")
	if not L or not R then return end
	local I, T1 = rig:boneCF("Index1R"), rig:boneCF("Thumb2R")
	local board = Plan.place(L, R, a.CFrame.Rotation, t)
	table.clear(parts)
	table.clear(places)
	for _, q in w.ink do if t >= q[3] then table.insert(parts, q[1]) table.insert(places, board * q[2]) end end
	local writing = Sign.busy(t) > 0.05
	local pen = if writing then Sign.pen(board, if I and T1 then I.Position:Lerp(T1.Position, 0.35) + R.ZVector * -0.03 else R * V3(0, -0.12, 0), t) else CF(0, -300, 0)
	for _, q in w.pen do table.insert(parts, q[1]) table.insert(places, pen * q[2]) end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	if not w.heard and t >= Sign.FROM then
		w.heard = true
		local A_ = Theme.audio()
		if t < Sign.FROM + 0.5 and A_ and A_.play then pcall(A_.play, "quill", board.Position, { vol = 0.8, pitch = 0.9 }) end
	end
end
function FolkSign.start()
	RunService:BindToRenderStep("FolkSign", Enum.RenderPriority.Camera.Value + 9, function(dt)
		local ok, e = pcall(step, dt)
		if not ok then warn("[FolkSign] " .. tostring(e)) stop() end
	end)
end
return FolkSign
