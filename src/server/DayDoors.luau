--!nonstrict
-- THE LAST PICTURE: while the thirteen lamps come home (client/UI/Ending, client/DayEnding) people have come out and stand under them, their hats off, every second one with a lantern. In the middle of the Lane Ambrose, his first twig in his hands. Owner: day.
-- Doors.open(rng, D) at the start of the end, Doors.close() when the shop opens again. Where they stand: Shared/DayMakers.STAND. Nobody speaks.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Actor = require(Shared.Actor)
local Plan = require(Shared.DayMakers)
local CaseGen = require(Shared.CaseGen)
local Items = require(Shared.Items)
local Doors = {}
local here = {}
function Doors.close()
	for _, a in here do if a.Parent then a:Destroy() end end
	here = {}
end
function Doors.open(rng, D)
	Doors.close()
	local now = workspace:GetServerTimeNow()
	local mem = {} -- thirteen different people
	for i, at in Plan.STAND do
		local ok, e = pcall(function()
			local c = CaseGen.new(rng, 6, D.day, 6, nil, { memory = mem, people = D.flags.regulars })
			local side = Plan.LIST[i].side
			local cf = CFrame.lookAt(at, Vector3.new(at.X + (rng() - 0.5) * 9, 0, if side < 0 then -18 else -24))
			table.insert(here, Actor.spawn("customer", cf, { Look = c.look, Who = "neighbour", Lamp = if i % 2 == 0 then "hand" else nil, Breath = true, Anim = if i % 2 == 0 then "idle" else "hatheart", AnimT0 = now + i * 0.7 }, nil, "Neighbour"))
		end)
		if not ok then warn("[DayDoors] " .. tostring(e)) end
	end
	local first = D.flags.firstWand
	table.insert(here, Actor.spawn("ambrose", Plan.AMBROSE, { Who = "ambrose", Holding = if type(first) == "table" then Items.wandModel(first) else nil, Anim = "cradle" }, nil, "ambrose"))
end
function Doors.count(): number return #here end
return Doors
