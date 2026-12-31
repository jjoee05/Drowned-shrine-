--!nonstrict
-- "LIGHT A LAMP ON LANTERN LANE" (Shared/Items, id lamp): what one gets for it. Pure: how many hang, where, in what order. Owner: day. Drawn by client/DayLanterns. Test: tools/tests/day_kinds
-- It could be bought from the great shop on, again and again, and nothing was to be seen for it. Now each one is a rope across the Lane, house to house, with paper lanterns on it, for good. The first before our own door.
local L = { MOST = 12, HIGH = 13.2, MID = -20, REACH = 24 }
L.X = { -5, 8, -18, 18, -28, 30, -44, 43, -56, 55, -67, 66 }
L.COLOR = { "#dc8f3a", "#c9632c", "#dfaa56", "#b84a32", "#d98436", "#cf7a48" } -- deeper than paper: the flame behind it whitens them
function L.count(flags: any): number return math.clamp((flags or {}).lamps or 0, 0, L.MOST) end
-- a rope from a to b that hangs through by `sag`; u = 0..1
function L.at(a: Vector3, b: Vector3, u: number): Vector3
	return a:Lerp(b, u) - Vector3.new(0, 4 * u * (1 - u) * (1.2 + (a - b).Magnitude * 0.055), 0)
end
return L
