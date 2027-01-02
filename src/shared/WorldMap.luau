--!nonstrict
-- THE MAP, the part that only thinks: what is on it, how much of it we know, and where on it somebody stands. Pure. Owner: nights. The picture: tools/map_draw.py (assets/images/world_map.png, the same numbers). The panel: client/UI/Map.
local Balance = require("./Balance")
local WM = { W = 1024, H = 704 }
-- way = how one gets there · u, v = across and down, 0..1 · area = the map model one stands in there · below, side = where the name stands from the drawing's middle (points of the picture) · text = what is written on the slip when one looks at it
WM.LIST = {
	{ id = "road", u = 0.452, v = 0.600, area = { "Area_road", "Area_road2", "Area_road3" }, name = "The Forest Road", below = 24, side = -58, text = "Where we began: one cart, one lantern, and whoever happens to come by." },
	{ id = "lane", u = 0.612, v = 0.560, area = { "Street" }, name = "Lantern Lane", below = 40, side = 26, early = "A whole street of wandmakers, they say. One day.", text = "Thirteen wandmakers had their doors here. Ours is the one with a light in it." },
	{ id = "hall", u = 0.800, v = 0.575, area = { "Area_hall" }, name = "The Guild Hall", below = 34, early = "The Guild of Wandmakers meets there. They don't open to a stool and a knife: bring a better cart.", way = "Over the river from the Lane. The carriage knows it.", text = "Wandmakers from everywhere, each with the best they have made. Come and look, and take somebody home to help." },
	{ id = "oak", u = 0.372, v = 0.440, area = { "Area_oak" }, name = "The Falling Oak", below = 26, way = "Up the forest road past our cart, then right, where the leaves lie deep.", after = "It fell. We were on it. There is a stump now, and a great deal of sky.", text = "It has been about to fall for ninety years. Stand on the other side." },
	{ id = "wood", u = 0.245, v = 0.290, area = { "Area_wood" }, name = "The Walking Wood", below = 28, way = "Past the oak and keep on north. When the trees look familiar, you are there.", text = "They only move when you look away. Count them going in." },
	{ id = "bridge", u = 0.690, v = 0.345, area = { "Area_bridge" }, name = "Grumbold's Bridge", below = -6, side = 128, way = "Out of the Lane by the top end, and follow the river up to the gorge.", after = "It went into the gorge, and he with it. He has put it back. There were planks left over.", text = "He throws things. Throw them back. He likes the company." },
	{ id = "glade", u = 0.478, v = 0.245, area = { "Area_glade" }, name = "The Glade", below = 42, way = "Behind the oak there is a deer path. Go quietly.", after = "She is there some evenings. Stand still.", wronged = "A pool with one star in it. Nobody comes to drink.", who = "unicorn", text = "A pool with one star in it. She comes when it's quiet." },
	{ id = "church", u = 0.560, v = 0.815, area = { "Area_church" }, name = "The Drowned Church", below = 42, way = "Down from the Lane to the marsh. When your boots are wet, you are close.", after = "It goes round and rings them itself now.", wronged = "No bell rings in there any more.", who = "serpent", text = "The river came in one night and never left. Mind what you ring." },
	{ id = "cliffs", u = 0.146, v = 0.655, area = { "Area_cliffs" }, name = "The Ember Cliffs", below = 34, way = "The forest road, all the way west, until it runs out of ground.", after = "Seven fires up the cliff, and one in the sky.", wronged = "Seven cold fires.", who = "phoenix", text = "Something nests at the top that ought not to go out." },
	{ id = "dragon", u = 0.868, v = 0.215, area = { "Area_mountain" }, name = "The Mountain", below = 44, way = "Over Grumbold's bridge and up. Follow the smoke.", text = "That smoke isn't weather." },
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
	if id == "hall" then return if stage >= 2 or (d.upgrades and (d.upgrades.cart2 or d.upgrades.cart3)) then "been" else "heard" end -- the Guild writes when the first cart is better than a stool
	local log = d.flags and d.flags.missions and d.flags.missions[id]
	if log and ((log.n or 0) > 0 or (log.tries or 0) > 0) then return "been" end
	if (Balance.jobs.chapter[id] or 99) <= stage then return "heard" end
	return "fog"
end
-- free time: the shop is shut, or not open yet. (By day one may go if somebody else stays in: WM.can)
function WM.free(d)
	if (d.day or 0) < 2 and not (d.phase == "Closing" and (d.day or 0) >= 1) then return false end -- the first day has one way through it
	return d.phase == "Dawn" or d.phase == "Closing" or d.phase == "Day"
end
-- may one walk there now? → true, or false and why, in the words the map uses. others = somebody else is in the shop
function WM.can(id, d, others)
	local how = WM.known(id, d)
	if id == "road" or id == "lane" then return true end
	if id == "hall" and how == "heard" then return false, "Not with that cart. The Guild will write." end
	if how == "fog" then return false, "Nobody has told us the way." end
	if how == "heard" then return false, "Not been yet. Ask at the night board, after dark." end
	if d.phase == "Night" then return false, "Not tonight: the night board says where." end
	if not WM.free(d) then return false, "Not now." end
	if d.phase == "Day" and not others then return false, if (d.stage or 1) == 1 then "We are open, and there is nobody else at the cart. Later." else "The shop is open and nobody else is in it. After closing." end
	return true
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
