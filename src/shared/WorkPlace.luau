--!nonstrict
-- WHERE A WAND IS MADE: always the place the player really has (Jamie, 2 Jan 2027: "doesn't make sense bc u go in the house to do it"). Pure. Owner: hands.
-- world/Workcart = the side of the cart let down, in the forest; world/Workroom = the back room of a real shop. They carry the same marks: nothing that moves knows the difference.
--   WorkPlace.of(data) → name of the map       WorkPlace.find(workspace, data?) → the one that stands in the world (the true one first)
local P = {}
P.ALL = { "Workcart", "Workroom" }
P.OUTSIDE = { Workcart = true } -- under the sky: the hour and the air of the road, not of a dark room
P.HOUSE = 3 -- the first stage with a room of its own (Items.stages): before it there is a cart or a wagon
function P.of(d): string return if type(d) ~= "table" or (d.stage or 1) < P.HOUSE then "Workcart" else "Workroom" end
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
