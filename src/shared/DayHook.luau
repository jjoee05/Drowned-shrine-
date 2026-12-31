--!nonstrict
-- ALONE: what the Inspector does when he thinks nobody is there. Nobody speaks. Pure. Owner: day. The hook of every chapter is server/Hooks (characters), on its first night; these come beside it: two evenings later, and once at the finale.
-- Server: server/Game (alone, finale). Film: client/Story films.Alone. Strip: tools/day_hookshot        Hook[n], n = the chapter that has ended (6 = the last day)
--   who, act (what he does), at = where in the Lane (feet), yaw (which way he looks, degrees, 0 = towards -Z), from/to = the camera, from him (x = his right, z = behind him, y up), aim from/to, fov from/to, long
local V3 = Vector3.new
local Hook = {
	-- his case, and how his hand lies on the empty place in the middle
	[4] = { who = "hollow", act = "seven", seven = "none", skip = 1.1, at = V3(-60, 0, -17), yaw = 200, from = V3(-3.4, 7.0, -0.2), to = V3(-2.2, 6.9, -0.3), aimA = V3(0, 4.3, -0.9), aimB = V3(0, 4.0, -1.0), fovA = 48, fovB = 40, long = 4.6 },
	-- the Guild at work: one man, one stamp, no Guild
	[5] = { who = "hollow", act = "stamp", skip = 0.4, at = V3(-60, 0, -17), yaw = 200, from = V3(-3.8, 5.9, -7.2), to = V3(-2.1, 5.7, -5.2), aimA = V3(0, 4.2, 0), aimB = V3(0, 4.3, -0.5), fovA = 44, fovB = 38, long = 4.5 },
	-- the last day: he has come as a customer. Before anybody understands it he opens the case once more: six lie in it, and his finger is on the one that is left (played where he stands)
	[6] = { who = "hollow", act = "seven", seven = "none", skip = 1.1, from = V3(-3.4, 7.0, -0.2), to = V3(-2.2, 6.9, -0.3), aimA = V3(0, 4.3, -0.9), aimB = V3(0, 4.0, -1.0), fovA = 48, fovB = 38, long = 3.8 },
}
return Hook
