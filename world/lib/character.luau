--!nocheck
-- the invisible physics body every player gets; ActorRenderer draws the apprentice over it
local r, fs = require("@lune/roblox"), require("@lune/fs")
local I, V, C = r.Instance, r.Vector3, r.CFrame
local m = I.new("Model")
m.Name = "StarterCharacter"
local function p(n, s, y)
	local q = I.new("Part")
	q.Name = n
	q.Size = s
	q.CFrame = C.new(0, y, 0)
	q.Transparency = 1
	q.CanCollide = n ~= "Head"
	q.CastShadow = false
	q.Parent = m
	return q
end
local root = p("HumanoidRootPart", V.new(2, 2, 1.4), 3)
local head = p("Head", V.new(1, 1, 1), 4.8)
local j = I.new("Motor6D")
j.Name = "Neck"
j.Part0 = root
j.Part1 = head
j.C0 = C.new(0, 1.8, 0)
j.Parent = root
local h = I.new("Humanoid")
h.RigType = r.Enum.HumanoidRigType.R15
h.HipHeight = 2
h.RequiresNeck = false
h.DisplayDistanceType = r.Enum.HumanoidDisplayDistanceType.None
h.HealthDisplayType = r.Enum.HumanoidHealthDisplayType.AlwaysOff
h.BreakJointsOnDeath = false
h.Parent = m
m.PrimaryPart = root
fs.writeFile("build/StarterCharacter.rbxm", r.serializeModel({ m }))
