--!nonstrict
-- WATCH THEIR EYES, the part that is heard and felt: when the customer's face says "that one" (attribute Keen = 4, server/Customers) the wand in your own hand answers: one small clear note, and the pad gives once. For whoever cannot see a face well on a small screen. Owner: day.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Theme = require("./UI/Theme")
local Keen = {}
local was = setmetatable({}, { __mode = "k" })
local wait_, last = 0, 0
local function step(dt)
	wait_ -= dt
	if wait_ > 0 then return end
	wait_ = 0.1
	local actors = workspace:FindFirstChild("Actors")
	local ch = Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not actors or not root then return end
	for _, a in actors:GetChildren() do
		local k = a:GetAttribute("Keen")
		if k ~= was[a] then
			local before = was[a]
			was[a] = k
			if k and k >= 3 and (before or 0) < k and (a.Position - root.Position).Magnitude < 13 and os.clock() - last > 0.3 then
				last = os.clock()
				local A_ = Theme.audio()
				if A_ and A_.play then pcall(A_.play, "wisp", nil, { vol = if k == 4 then 0.4 else 0.16, pitch = if k == 4 then 1.5 else 1.15 }) end
				if k == 4 then
					local ok, H = pcall(require, script.Parent.Feel.Haptics)
					if ok and H.pulse then pcall(H.pulse, 0.15, 0.4, 0.12) end
				end
			end
		end
	end
end
function Keen.start()
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(step, dt)
		if not ok then warn("[DayKeen] " .. tostring(e)) wait_ = 5 end
	end)
end
return Keen
