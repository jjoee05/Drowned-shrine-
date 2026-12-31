--!nonstrict
-- WHAT THE INSPECTOR HAS IN HIS HANDS, on this screen: the board with the day on it, the pen, the stamp; and the mark that is there when the stamp comes up again. Owner: day.
-- There is no message for it: whoever does the movement "stamp" or "stamped" (attribute Anim, since AnimT0) has them. Stars = what he thinks of us. The movement: Anim/day_stamp, where everything is: Anim/day_sheet, model: art/models/day_sheet.mjs
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Actors = require("./ActorRenderer")
local Plan = require("./Anim/day_sheet")
local Theme = require("./UI/Theme")
local CF = CFrame.new
local Sheet = {}
local live, look = nil, 0
local function stop() if live then live.folder:Destroy() live = nil end end
local function since(a): number?
	local name = a:GetAttribute("Anim")
	if name ~= "stamp" and name ~= "stamped" then return nil end
	local now = workspace:GetServerTimeNow()
	return now - (a:GetAttribute("AnimT0") or now) + (if name == "stamped" then Plan.SHOWN else 0)
end
local function find()
	local f = workspace:FindFirstChild("Actors")
	for _, a in f and f:GetChildren() or {} do if since(a) then return a end end
	return nil
end
local function start(a)
	local folder = Instance.new("Folder")
	folder.Name = "DaySheet"
	local rig = Rig.new("day_sheet", {}, folder, RS:FindFirstChild("Meshes"))
	if not rig then return folder:Destroy() end
	local w = { actor = a, folder = folder, rig = rig, late = {}, heard = 0 }
	local stars = math.clamp(tonumber(a:GetAttribute("Stars")) or 3, 1, 5)
	for _, p in rig.model:GetDescendants() do
		if p:IsA("BasePart") then
			local n = string.match(p.Name, "^star_(%d)$")
			if n or p.Name == "mark" then
				p.Color = Color3.fromHex(Plan.INK[stars])
				p.Transparency = 1
				if not n or tonumber(n) < stars then table.insert(w.late, { p, Plan.DOWN + 0.05 }) end
			elseif p.Name == "last" then
				p.Transparency = 1
				table.insert(w.late, { p, 1.5 })
			end
		end
	end
	folder.Parent = workspace
	live = w
end
local function sound(at, name, vol, pitch) local A_ = Theme.audio() if A_ and A_.play then pcall(A_.play, name, at, { vol = vol, pitch = pitch }) end end
local BEATS = { { 0.95, "quill", 0.5, 1 }, { Plan.DOWN, "knock_wood", 0.9, 0.62 }, { 4.2, "page", 0.5, 1 } }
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
	local board, tool, what = Plan.place(L, R, face, t)
	local away = CF(0, -300, 0)
	local inv = board:Inverse()
	w.rig.pose.Pen = inv * (if what == "Pen" then tool else away)
	w.rig.pose.Stamp = inv * (if what == "Stamp" then tool else away)
	w.rig:apply(board)
	for _, q in w.late do if t >= q[2] and q[1].Transparency > 0 then q[1].Transparency = 0 end end
	while w.heard < #BEATS and t >= BEATS[w.heard + 1][1] do
		w.heard += 1
		local b = BEATS[w.heard]
		if t - b[1] < 0.4 then sound(board.Position, b[2], b[3], b[4]) end
	end
end
function Sheet.where(): Vector3? return live and live.seen and live.rig:boneCF("Root").Position or nil end
function Sheet.isOut(): boolean return live ~= nil end
function Sheet.start()
	RunService:BindToRenderStep("DaySheet", Enum.RenderPriority.Camera.Value + 8, function(dt)
		local ok, e = pcall(step, dt)
		if not ok then warn("[DaySheet] " .. tostring(e)) stop() end
	end)
end
return Sheet
