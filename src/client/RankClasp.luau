--!nonstrict
-- THE CLASPS OF OTHER PLAYERS' CLOAKS, in the colour of their Guild rank (attribute Rank, set by the server; colours UI/RankLook, the same as the wax on HUD and case). Owner: front.
-- The bodies mate1..4 (tools/player_bodies.py) have a white piece clasp_Metal; whoever has no rank yet wears plain iron. Looked at a few times a second, set only when something changed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Look = require("./UI/RankLook")
local M = {}
local IRON = Color3.fromRGB(122, 118, 112)
M.METAL = {} -- rank → colour of the clasp: the wax, as enamel, so that it reads from across the hall
for n, c in Look.WAX do M.METAL[n] = c:Lerp(Color3.new(1, 1, 1), if n == 1 then 0.25 else 0.18) end
local AR
local done: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local wait = 0
function M.step(dt)
	wait -= dt
	if wait > 0 then return end
	wait = 0.4
	local all = {}
	for _, p in Players:GetPlayers() do if p ~= Players.LocalPlayer and p.Character then table.insert(all, { p, p.Character }) end end
	local f = workspace:FindFirstChild("Actors")
	for _, a in f and f:GetChildren() or {} do if string.sub(a.Name, 1, 5) == "mate_" then table.insert(all, { a, a }) end end -- the stand-ins of the test hall
	for _, q in all do
		local p, rig = q[1], AR.rigOf(q[2])
		if rig and rig.skin then
			local n = p:GetAttribute("Rank")
			local key = (n or 0) + (if rig.isFar then 10 else 0) -- his other body is white again
			if done[rig] ~= key then
				done[rig] = key
				for name, part in rig.skin do
					if string.find(name, "^clasp") then
						part.Color = M.METAL[n] or IRON
						part.Reflectance = if n and n >= 4 then 0.28 elseif n and n >= 2 then 0.16 else 0.06
					end
				end
			end
		end
	end
end
function M.init() AR = require("./ActorRenderer") end
function M.start() local warned RunService.Heartbeat:Connect(function(dt) local ok, e = pcall(M.step, dt) if not ok and not warned then warned = true warn("[RankClasp] " .. tostring(e)) end end) end
return M
