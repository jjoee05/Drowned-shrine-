--!nonstrict
-- THE COLLECTOR COMES BY COACH, server side: when it comes, where he gets out, when it goes. Owner: day. Called by server/Customers (enter, leave). The picture is client/DayCoach (State.coach); the numbers are Shared/DayCoach.
--   Coach.fetch(case, line) yields until he can get out, and fills in case.from, case.out, case.back, case.home      Coach.watch(e) after he is there: it waits for him, and leaves with him in it
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.DayCoach)
local State = require("./State")
local Cast = require("./Cast")
local Coach = {}
local n = 0
local function now() return workspace:GetServerTimeNow() end
function Coach.points(): { Vector3 }?
	local s = State.data.stage
	if s == 2 then return { Vector3.new(-100, 0, -18), Vector3.new(-55, 0, -18.5), Vector3.new(-20, 0, -19), Vector3.new(20, 0, -19.5), Vector3.new(60, 0, -19.5), Vector3.new(110, 0, -19.5) } elseif s ~= 1 then return nil end
	local l = {}
	for _, m in { "WalkA1", "WalkA2", "WalkA3", "Door", "WalkA4", "WalkA5", "WalkA6" } do
		local ok, cf = pcall(Cast.spot, m)
		if not ok or not cf then return nil end
		table.insert(l, cf.Position + (if m == "Door" then Vector3.new(0, 0, 0.6) else Vector3.new(0, 0, 0)))
	end
	table.insert(l, 1, l[1] - Vector3.new(34, 0, -1))
	table.insert(l, l[#l] + Vector3.new(34, 0, 0))
	return l
end
function Coach.fetch(case, line: any?)
	local ok, w = pcall(function()
		local p = Coach.points()
		return p and Plan.way(p, Cast.spot("Customer").Position)
	end)
	if not ok or not w then return end
	n += 1
	State.patch({ coach = { n = n, come = now(), points = Coach.points() } })
	local at = Plan.at(w, Plan.STOP + 9).coach
	for i, e in line or {} do -- everybody has ears
		if e.actor and e.actor.Parent then task.delay(2.2 + 0.5 * i, function() if e.actor.Parent then e.actor:SetAttribute("LookAt", at.Position + Vector3.new(0, 4, 0)) end end) end
	end
	task.wait(Plan.STOP + 1.05)
	case.from, case.out, case.back, case.home = at * Plan.inside, (at * CFrame.new(Plan.step)).Position, (at * CFrame.new(Plan.step)).Position, at * Plan.inside * CFrame.Angles(0, math.pi, 0)
end
function Coach.watch(e)
	local me = n
	if not e.case.from then return end
	task.spawn(function()
		local function mine() local c = State.data.coach return type(c) == "table" and c.n == me end
		local function patch(k, v)
			if not mine() then return end
			local c = table.clone(State.data.coach)
			c[k] = v
			State.patch({ coach = c })
		end
		while mine() and e.actor.Parent and not e.gone do task.wait(0.2) end
		local home = e.case.home.Position
		while mine() and e.actor.Parent and (e.actor.Position - home).Magnitude > 9 do task.wait(0.1) end
		patch("board", now())
		while mine() and e.actor.Parent do task.wait(0.1) end
		patch("go", now() + 1.3)
		task.wait(1.3 + Plan.AWAY)
		if mine() then State.patch({ coach = State.NIL }) end
	end)
end
function Coach.clear() if State.data.coach then State.patch({ coach = State.NIL }) end end
return Coach
