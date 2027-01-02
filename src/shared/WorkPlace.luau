--!nonstrict
-- WHERE A WAND IS MADE: always the place the player really has (Jamie, 2 Jan 2027: "doesn't make sense bc u go in the house to do it"). Pure. Owner: hands.
-- world/Workcart = the side of the cart let down, in the forest; world/Workwagon = inside the wagon, its hatch open to the wood; world/Worklane = the same in town, the hatch down; world/Workroom = the back room of a real shop. They carry the same marks: nothing that moves knows the difference.
--   WorkPlace.of(data) → name of the map       WorkPlace.find(workspace, data?) → the one that stands in the world (the true one first)
local P = {}
P.ALL = { "Workcart", "Workwagon", "Worklane", "Workroom" }
P.HOUSE = 3 -- the first stage with a room of its own (Items.stages): before it there is a cart or a wagon
function P.of(d): string
	if type(d) ~= "table" then return "Workcart" end
	local n = d.stage or 1
	if n >= P.HOUSE then return "Workroom" end
	if n == 2 then return "Worklane" end -- the wagon, in town
	return if (d.upgrades or {}).cart3 then "Workwagon" else "Workcart"
end
-- the log in the morning: world/Stump = the stump on the verge, world/Bench = the shop's own corner
function P.stump(d): string return if P.of(d) == "Workroom" then "Bench" else "Stump" end
function P.findStump(ws, d) return ws:FindFirstChild(P.stump(d)) or ws:FindFirstChild("Bench") or ws:FindFirstChild("Stump") end
function P.find(ws, d)
	local m = ws:FindFirstChild(P.of(d))
	if m then return m end
	for _, n in P.ALL do
		m = ws:FindFirstChild(n)
		if m then return m end
	end
	return nil
end
return P
