--!nonstrict
-- THE INSPECTOR'S CASE WITH SEVEN HOLLOWS, on this screen: in the hands of whoever does the movement "seven" or "sevened" (attribute Anim since AnimT0). Which lie in it: flags.seven; the new one: attribute Seven. Owner: day.
-- The movement and all places: Anim/day_seven, model: art/models/day_seven.mjs, the count: Shared/DaySeven
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Count = require(Shared.DaySeven)
local Actors = require("./ActorRenderer")
local ClientState = require("./ClientState")
local Plan = require("./Anim/day_seven")
local Theme = require("./UI/Theme")
local CF, A = CFrame.new, CFrame.Angles
local Seven = {}
local live, look = nil, 0
local function stop() if live then live.folder:Destroy() live = nil end end
local function since(a): number?
	local name = a:GetAttribute("Anim")
	if name ~= "seven" and name ~= "sevened" then return nil end
	local now = workspace:GetServerTimeNow()
	return now - (a:GetAttribute("AnimT0") or now) + (if name == "sevened" then Plan.SHOWN else 0)
end
local function find()
	local f = workspace:FindFirstChild("Actors")
	for _, a in f and f:GetChildren() or {} do if since(a) then return a end end
	return nil
end
local function start(a)
	local folder = Instance.new("Folder")
	folder.Name = "DaySeven"
	local rig = Rig.new("day_seven", {}, folder, RS:FindFirstChild("Meshes"))
	if not rig then return folder:Destroy() end
	local new = a:GetAttribute("Seven")
	local flags = ClientState.data.flags
	local p = Instance.new("Part")
	p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Vector3.new(0.1, 0.1, 0.1), 1, true, false, false, false, false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 217, 168), 3.5, 0, false
	l.Parent = p
	p.Parent = folder
	local w = { actor = a, folder = folder, rig = rig, heard = 0, new = new, slot = Plan.SLOT[new] or Plan.SLOT.oak, lamp = p, light = l, has = {} }
	for _, id in Count.ORDER do w.has[id] = id ~= new and flags and flags.seven and flags.seven[id] == true end
	folder.Parent = workspace
	live = w
end
local function sound(at, name, vol, pitch) local A_ = Theme.audio() if A_ and A_.play then pcall(A_.play, name, at, { vol = vol, pitch = pitch }) end end
local BEATS = { { 1.0, "box_open", 0.5, 1.1 }, { 2.2, "sparkle", 0.35, 0.8 }, { Plan.LAID, "teacup", 0.5, 0.7 }, { 9.86, "box_close", 0.7, 0.9 } }
local step
function step(dt)
	local w = live
	if not w then
		look -= dt
		if look > 0 then return end
		look = 0.2
		local a = find()
		if a and since(a) < Plan.LONG then start(a) if live then step(0) end end
		return
	end
	local a = w.actor
	local t = a.Parent and since(a)
	local rig = t and Actors.rigOf(a)
	if not t or t > Plan.LONG or not rig then
		if t and t <= Plan.LONG and not w.seen then return end -- his body is still coming
		return stop()
	end
	local L, R = rig:boneCF("HandL"), rig:boneCF("HandR")
	if not L or not R then look = 3 return stop() end
	w.seen = true
	local face = a.CFrame.Rotation
	local board, sliver = Plan.place(L, R, face, t, w.slot)
	local away = CF(0, -300, 0)
	local pose = w.rig.pose
	pose.Lid = A(-Plan.lid(t), 0, 0)
	for _, id in Count.ORDER do pose["C_" .. id] = if id == w.new then sliver or away elseif w.has[id] then CF(Plan.SLOT[id]) else away end
	w.rig:apply(board)
	w.lamp.CFrame = board * CF(0, 0.6, 0.1)
	w.light.Brightness = 0.7 * math.clamp(Plan.lid(t), 0, 1)
	while w.heard < #BEATS and t >= BEATS[w.heard + 1][1] do
		w.heard += 1
		local b = BEATS[w.heard]
		if t - b[1] < 0.4 and not (w.new == "none" and (b[2] == "sparkle" or b[2] == "teacup")) then sound(board.Position, b[2], b[3], b[4]) end
	end
end
function Seven.where(): Vector3? return live and live.seen and live.rig:boneCF("Root").Position or nil end
function Seven.isOut(): boolean return live ~= nil end
function Seven.start()
	RunService:BindToRenderStep("DaySeven", Enum.RenderPriority.Camera.Value + 9, function(dt)
		local ok, e = pcall(step, dt)
		if not ok then warn("[DaySeven] " .. tostring(e)) stop() end
	end)
end
return Seven
