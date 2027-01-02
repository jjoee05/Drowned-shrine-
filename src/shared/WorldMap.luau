--!nonstrict
-- THE MAP, the part that only thinks: what is on it, how much of it we know, and where on it somebody stands. Pure. Owner: nights. The picture: tools/map_draw.py (assets/images/world_map.png, the same numbers). The panel: client/UI/Map.
local Balance = require("./Balance")
local WM = { W = 1024, H = 704 }
-- u, v = across and down, 0..1 · area = the map model one stands in there · below, side = where the name stands from the drawing's middle (points of the picture) · text = what is written on the slip when one looks at it
WM.LIST = {
	{ id = "road", u = 0.452, v = 0.600, area = { "Area_road", "Area_road2", "Area_road3" }, name = "The Forest Road", below = 24, side = -58, text = "Where we began: one cart, one lantern, and whoever happens to come by." },
	{ id = "lane", u = 0.612, v = 0.560, area = { "Street" }, name = "Lantern Lane", below = 40, side = 26, early = "A whole street of wandmakers, they say. One day.", text = "Thirteen wandmakers had their doors here. Ours is the one with a light in it." },
	{ id = "oak", u = 0.372, v = 0.440, area = { "Area_oak" }, name = "The Falling Oak", below = 26, text = "It has been about to fall for ninety years. Stand on the other side." },
	{ id = "wood", u = 0.245, v = 0.290, area = { "Area_wood" }, name = "The Walking Wood", below = 28, text = "They only move when you look away. Count them going in." },
	{ id = "bridge", u = 0.690, v = 0.345, area = { "Area_bridge" }, name = "Grumbold's Bridge", below = -6, side = 128, text = "He throws things. Throw them back. He likes the company." },
	{ id = "glade", u = 0.478, v = 0.245, area = { "Area_glade" }, name = "The Glade", below = 42, text = "A pool with one star in it. She comes when it's quiet." },
	{ id = "church", u = 0.560, v = 0.815, area = { "Area_church" }, name = "The Drowned Church", below = 42, text = "The river came in one night and never left. Mind what you ring." },
	{ id = "cliffs", u = 0.146, v = 0.655, area = { "Area_cliffs" }, name = "The Ember Cliffs", below = 34, text = "Something nests at the top that ought not to go out." },
	{ id = "dragon", u = 0.868, v = 0.215, area = { "Area_mountain" }, name = "The Mountain", below = 44, text = "That smoke isn't weather." },
}
WM.byId, WM.byArea = {}, {}
for _, p in WM.LIST do
	WM.byId[p.id] = p
	for _, a in p.area do WM.byArea[a] = p end
end
-- "fog" nobody has told us of it · "heard" we know it is there (the job has been offered) · "been" we have stood in it
function WM.known(id, d)
	d = d or {}
	local stage = d.stage or 1
	if id == "road" then return "been" end
	if id == "lane" then return if stage >= 2 then "been" else "heard" end
	local log = d.flags and d.flags.missions and d.flags.missions[id]
	if log and ((log.n or 0) > 0 or (log.tries or 0) > 0) then return "been" end
	if (Balance.jobs.chapter[id] or 99) <= stage then return "heard" end
	return "fog"
end
function WM.count(d) -- how many of the places we have stood in
	local n = 0
	for _, p in WM.LIST do if WM.known(p.id, d) == "been" then n += 1 end end
	return n, #WM.LIST
end
-- where a person is drawn. area = the model he stands in, x, z = studs from where one arrives there (for the lane: from its middle). He moves a little as he walks, never off his place
function WM.where(area, x, z)
	local p = WM.byArea[area] or (if string.sub(area or "", 1, 4) == "Shop" then WM.byId.lane else nil)
	if not p then return nil end
	local k = if p.id == "lane" then 0.058 else 0.022
	local a, b = math.clamp((x or 0) / 100, -1, 1), math.clamp((z or 0) / 100, -1, 1)
	return p.u + a * k, p.v + b * k * (if p.id == "lane" then 0.5 else 1), p
end
return WM
