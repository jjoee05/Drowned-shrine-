--!nonstrict
-- THE LAST THING YOU SEE: the evening after we have moved to a bigger shop, when the lamp is out, one short look at what somebody does who thinks he is alone. Nobody speaks. It is seen, not said. Pure. Owner: day.
-- Server: server/Game (evening). Film: client/Story films.Hook. Strip: tools/day_hookshot        Hook[n] = the chapter that has just ended
--   who, act (what he does), at = where in the Lane (feet), yaw (which way he looks, degrees, 0 = towards -Z), from/to = the camera, from him (x = his right, z = behind him, y up), aim from/to, fov from/to, long
local V3 = Vector3.new
local Hook = {
	-- Ambrose, alone before a dead shop, has our first twig out. He holds it like glass
	{ who = "ambrose", act = "take", admire = 9, wand = "first", at = V3(-41, 0, -16.5), yaw = 150, from = V3(3.6, 5.3, -7.6), to = V3(1.9, 5.0, -5.4), aimA = V3(0, 4.3, 0), aimB = V3(0, 4.35, -0.4), fovA = 44, fovB = 36, long = 6.4 },
	-- Hollow has one of our wands. We sold it to somebody else
	{ who = "hollow", act = "take", admire = 9, wand = "sold", at = V3(-60, 0, -17), yaw = 200, from = V3(-4.0, 5.4, -7.6), to = V3(-2.0, 5.2, -5.4), aimA = V3(0, 4.5, 0), aimB = V3(0, 4.55, -0.4), fovA = 44, fovB = 36, long = 6.4 },
	-- somebody walks down the Lane, stops at one door, and goes on
	{ who = "hollow", act = "stop", at = V3(-8, 0, -5.5), yaw = 180, walk = 10, from = V3(4.6, 2.5, 9.5), to = V3(3.0, 2.9, 7.6), aimA = V3(-0.6, 4.4, -2), aimB = V3(-0.4, 4.3, -2), fovA = 50, fovB = 42, long = 8.2 },
	-- his case, and how his hand lies on the empty place in the middle
	{ who = "hollow", act = "seven", seven = "none", skip = 1.1, at = V3(-60, 0, -17), yaw = 200, from = V3(-3.4, 7.0, -0.2), to = V3(-2.2, 6.9, -0.3), aimA = V3(0, 4.3, -0.9), aimB = V3(0, 4.0, -1.0), fovA = 48, fovB = 40, long = 4.6 },
	-- the Guild at work: one man, one stamp, no Guild
	{ who = "hollow", act = "stamp", skip = 0.4, at = V3(-60, 0, -17), yaw = 200, from = V3(-3.8, 5.9, -7.2), to = V3(-2.1, 5.7, -5.2), aimA = V3(0, 4.2, 0), aimB = V3(0, 4.3, -0.5), fovA = 44, fovB = 38, long = 4.5 },
	-- the last day: he has come as a customer. Before anybody understands it he opens the case once more: six lie in it, and his finger is on the one that is left (server/Game finale, played where he stands)
	{ who = "hollow", act = "seven", seven = "none", skip = 1.1, from = V3(-3.4, 7.0, -0.2), to = V3(-2.2, 6.9, -0.3), aimA = V3(0, 4.3, -0.9), aimB = V3(0, 4.0, -1.0), fovA = 48, fovB = 38, long = 3.8 },
}
return Hook
