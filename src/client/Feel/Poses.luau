--!nonstrict
-- Pure data and maths for the first-person hands: where each hand rests for every kind of thing it holds, and every action as a few keys. Owner: controls.
-- Space: the player's eye is the origin, -Z ahead, studs at true size. One pose = {x,y,z (middle of the palm), rx,ry,rz (degrees, whole hand), wx,wy,wz (wrist, degrees), 28 finger numbers}.
-- Everything is written for the RIGHT hand; the left hand is the mirror image (x, ry, rz, wy, wz change sign), so a left pose with x = 0.7 sits on the left.
-- Rig bones used (art/models/props_hands.mjs, models hands_right / hands_left): Root > Forearm > Hand > Thumb1>Thumb2, Index1>2>3, Middle1>2>3, Ring1>2>3, Pinky1>2>3, Grip.
-- No Roblox globals. Tested by tools/tests/feel_poses.luau, looked at with tools/feel_view.mjs.
local Maths = require("./Maths")
local Poses = {}
Poses.joints = { "Thumb1", "Thumb2", "Index1", "Index2", "Index3", "Middle1", "Middle2", "Middle3", "Ring1", "Ring2", "Ring3", "Pinky1", "Pinky2", "Pinky3" }
local N = 9 + #Poses.joints * 2
Poses.count = N

-- finger shapes, radians {x, y} per joint in the order above (y = curl towards the palm)
local shapes = {
	rest = { -.1, .05, -.05, .15, .02, .28, 0, .38, 0, .22, 0, .36, 0, .45, 0, .26, -.02, .42, 0, .5, 0, .3, -.05, .48, 0, .52, 0, .32 },
	wand = { -.18, -.1, -.1, .05, 0, .55, 0, .75, 0, .45, 0, 1, 0, 1.25, 0, .7, 0, 1.1, 0, 1.35, 0, .75, 0, 1.15, 0, 1.35, 0, .7 },
	fist = { -.35, .35, -.35, .55, 0, 1, 0, 1.35, 0, .7, 0, 1.05, 0, 1.4, 0, .75, 0, 1.1, 0, 1.4, 0, .75, 0, 1.15, 0, 1.35, 0, .7 },
	open = { .15, -.35, 0, 0, .12, -.2, 0, -.12, 0, 0, .02, -.22, 0, -.12, 0, 0, -.08, -.2, 0, -.12, 0, 0, -.2, -.15, 0, -.12, 0, 0 },
	point = { -.3, .3, -.3, .4, 0, .05, 0, .06, 0, .05, 0, 1.05, 0, 1.4, 0, .75, 0, 1.1, 0, 1.4, 0, .75, 0, 1.15, 0, 1.35, 0, .7 },
	pinch = { -.25, .25, -.2, .3, 0, .75, 0, .7, 0, .35, 0, .7, 0, .75, 0, .4, 0, .85, 0, .8, 0, .5, 0, .95, 0, .85, 0, .5 },
	cradle = { .1, -.1, 0, .1, .06, .3, 0, .35, 0, .2, .01, .34, 0, .38, 0, .22, -.05, .38, 0, .4, 0, .24, -.12, .42, 0, .42, 0, .25 },
}
Poses.shapes = shapes
local FIELD = { x = 1, y = 2, z = 3, rx = 4, ry = 5, rz = 6, wx = 7, wy = 8, wz = 9 }
local function make(t)
	local p = table.create(N, 0)
	for k, i in FIELD do p[i] = t[k] or 0 end
	for i, v in shapes[t.shape or "rest"] do p[9 + i] = v end
	return p
end

-- resting poses by what the hand holds. "none" is below the frame: an empty hand shows itself only when it moves or runs.
Poses.right = {
	none = make({ x = 1.0, y = -2.3, z = -1.35, rx = 12, ry = 14, rz = -10 }),
	wand = make({ x = 0.98, y = -0.98, z = -1.95, rx = 10, ry = 15, rz = 22, wx = 8, wy = 4, shape = "wand" }),
	haft = make({ x = 0.98, y = -1.0, z = -1.9, rx = 2, ry = 20, rz = 10, wx = -14, shape = "fist" }), -- axe, saw, bell, lens: an upright handle in a fist
	bell = make({ x = 0.92, y = -0.42, z = -2.0, rx = 2, ry = 20, rz = 10, wx = -14, shape = "fist" }), -- held by the top, so that the bell itself is seen under the fist
	lantern = make({ x = 1.42, y = -0.2, z = -2.05, rx = 22, ry = 12, rz = 62, wy = 6, shape = "fist" }),
	mug = make({ x = 1.0, y = -0.98, z = -1.85, rx = 14, ry = 26, rz = -4, wx = -12, shape = "fist" }),
	item = make({ x = 0.86, y = -1.08, z = -1.9, rx = 22, ry = 20, rz = -78, wx = 8, shape = "cradle" }),
}

-- actions. R / L = keys {t, offsets from the resting pose…, shape?, ease?}; abs = true means the numbers are the pose itself (used when the resting hand is out of sight).
-- ease into the key: "soft" (default), "in" (gathers speed), "out" (arrives gently), "snap" (overshoots a little). loop = {from, to}: keeps going until stopped.
-- hold = t: waits there until stopped. ev = {{t, name}}: "hit", "release", … fired through Viewmodel.event. kick = camera {pitch, yaw, roll}, buzz = {low, high, s}, both at the ev named by `at`.
Poses.actions = {
	-- out of the pocket: elbow first, the wand dragged after it; it clears the coat, whips over, dips past its place and is caught. Now and then with a turn of the wrist
	draw = { dur = 0.86, R = { { 0, x = -0.1, y = -1.5, z = 0.62, rx = 54, ry = -8, rz = -34, wx = 34 }, { 0.17, x = 0.12, y = -0.1, z = 0.44, rx = 58, ry = -6, rz = -30, wx = 44, ease = "in" }, { 0.3, x = -0.08, y = 0.3, z = -0.12, rx = 16, ry = 6, rz = 6, wx = 8, ease = "in" }, { 0.41, x = -0.1, y = 0.06, z = -0.3, rx = -14, ry = 4, rz = 14, wx = -24 }, { 0.58, x = 0.02, y = -0.07, z = -0.04, rx = 4, rz = -5, wx = 9 }, { 0.72, y = 0.015, rx = -1, rz = 1, wx = -2 } },
		takes = { { { 0, x = -0.1, y = -1.5, z = 0.62, rx = 54, ry = -8, rz = 40, wx = 34 }, { 0.18, x = -0.2, y = 0.0, z = 0.3, rx = 46, ry = 20, rz = 76, wx = 30, wy = 20, ease = "in" }, { 0.34, x = -0.16, y = 0.28, z = -0.1, rx = 14, ry = 16, rz = 20, wx = 4, wy = -14, ease = "in" }, { 0.46, x = 0.06, y = 0.06, z = -0.24, rx = -12, ry = -6, rz = -26, wx = -20, wy = -8 }, { 0.62, x = 0.02, y = -0.06, z = -0.03, rx = 4, rz = 7, wx = 8 }, { 0.75, y = 0.015, rx = -1, rz = -1, wx = -2 } } },
		ev = { { 0.22, "whoosh" } } },
	-- a cast is five things: the arm gathers, throws, the wrist cracks after it, the wand dips past where it aimed, the hand comes back a little too high and settles. Three of them, never the same twice (Viewmodel.play)
	-- and what makes it an arm and not a lever: after the crack nothing holds it up. It falls on across the body with its own weight, the wrist and the wand dragging behind, swings through the bottom and is brought back up
	cast = { dur = 1.02,
		R = { { 0.07, x = 0.12, y = 0.22, z = 0.32, rx = 38, ry = 10, rz = -16, wx = 40, ease = "out" }, { 0.14, x = -0.2, y = 0.16, z = -0.66, rx = -4, ry = -9, rz = 10, wx = -10, ease = "in" }, { 0.21, x = -0.28, y = 0.04, z = -0.62, rx = -14, ry = -12, rz = 20, wx = -34 }, { 0.33, x = -0.44, y = -0.3, z = -0.34, rx = -10, ry = 16, rz = 40, wx = -14 }, { 0.48, x = -0.24, y = -0.3, z = 0.04, rx = -8, ry = 20, rz = 34, wx = 24 }, { 0.7, x = 0.04, y = 0.07, z = 0.06, rx = 9, ry = -3, rz = -8, wx = 12 }, { 0.87, x = 0, y = -0.02, z = 0, rx = -2, rz = 2, wx = -5 } },
		takes = {
			-- across the body, back of the hand first: it runs out to the right and hangs there
			{ { 0.07, x = -0.3, y = 0.16, z = 0.26, rx = 22, ry = 32, rz = 46, wx = 30, wy = 16, ease = "out" }, { 0.14, x = 0.02, y = 0.2, z = -0.6, rx = -2, ry = -6, rz = -10, wx = -8, wy = -6, ease = "in" }, { 0.22, x = 0.18, y = 0.1, z = -0.52, rx = -10, ry = -30, rz = -38, wx = -28, wy = -24 }, { 0.35, x = 0.34, y = -0.1, z = -0.2, rx = -16, ry = -44, rz = -52, wx = -16, wy = -30 }, { 0.5, x = 0.22, y = -0.2, z = 0.08, rx = 6, ry = -22, rz = -30, wx = 26, wy = 6 }, { 0.72, x = -0.03, y = 0.06, z = 0.04, rx = 8, ry = 4, rz = 7, wx = 10 }, { 0.89, x = 0, y = -0.02, z = 0, rx = -2, rz = -2, wx = -5 } },
			-- from the shoulder, down like a whip: the elbow opens and the hand swings past the hip
			{ { 0.07, x = 0.2, y = 0.42, z = 0.34, rx = 50, ry = 2, rz = -6, wx = 46, ease = "out" }, { 0.14, x = -0.12, y = 0.2, z = -0.7, rx = -3, ry = -7, rz = 6, wx = -10, ease = "in" }, { 0.22, x = -0.14, y = -0.06, z = -0.62, rx = -18, ry = -7, rz = 12, wx = -34 }, { 0.36, x = -0.1, y = -0.46, z = -0.24, rx = -16, ry = -2, rz = 6, wx = -16 }, { 0.52, x = 0.04, y = -0.32, z = 0.16, rx = -10, ry = 4, rz = -6, wx = 30 }, { 0.75, x = 0, y = 0.08, z = 0.04, rx = 10, ry = 0, rz = 3, wx = 12 }, { 0.92, x = 0, y = -0.02, z = 0, rx = -2, wx = -6 } },
		},
		ev = { { 0.19, "release" } }, kick = { 0.7, 0.15, -0.25 }, buzz = { 0.12, 0.45, 0.11 }, at = "release" },
	-- the big one throws the arm back at him: up and over the shoulder, a stagger, and then it is too heavy to hold up
	castbig = { dur = 1.4, R = { { 0.06, x = 0.16, y = 0.32, z = 0.46, rx = 38, wx = 32, rz = -10, ease = "out" }, { 0.14, x = -0.28, y = 0.24, z = -0.88, rx = -6, ry = -10, rz = 12, wx = -10, ease = "in" }, { 0.2, x = -0.26, y = 0.3, z = -0.7, rx = 4, ry = -8, rz = 14, wx = 6 }, { 0.34, x = 0.08, y = 0.56, z = 0.06, rx = 40, ry = 4, rz = -12, wx = 38, ease = "out" }, { 0.6, x = -0.16, y = -0.24, z = -0.22, rx = -26, ry = -4, rz = 16, wx = -34 }, { 0.8, x = -0.1, y = -0.32, z = 0.04, rx = -8, ry = 4, rz = 10, wx = 16 }, { 1.06, x = 0.02, y = 0.06, z = 0.04, rx = 8, rz = -4, wx = 9 }, { 1.24, x = 0, y = -0.02, z = 0, rx = -1.5, wx = -4 } },
		ev = { { 0.19, "release" } }, kick = { 2.4, 0.4, -0.9 }, buzz = { 0.6, 0.7, 0.24 }, at = "release" },
	charge = { dur = 0.5, hold = 0.42, R = { { 0.42, x = 0.12, y = 0.34, z = 0.34, rx = 22, ry = 8, rz = -16, wx = 26, ease = "out" } }, L = { { 0.42, x = 0.32, y = -0.7, z = -1.95, rx = 34, ry = 26, rz = -40, wx = 18, shape = "open", ease = "out" } }, absL = true },
	ward = { dur = 0.45, hold = 0.2, R = { { 0.2, x = -0.16, y = 0.36, z = -0.12, rx = 26, ry = 30, rz = 30, wx = 16, ease = "snap" } }, L = { { 0.2, x = 0.8, y = -0.5, z = -2.15, rx = 50, ry = 8, rz = 82, wx = 24, shape = "open", ease = "snap" } }, absL = true },
	-- a blow on the ward: it comes through into the arms. The palm is driven back to the shoulder, the wrist folds over it, and he leans it out again
	wardhit = { dur = 0.62, layer = true,
		R = { { 0.045, x = 0.1, y = -0.02, z = 0.36, rx = 14, ry = -8, rz = -10, wx = 20, ease = "in" }, { 0.16, x = 0.08, y = -0.2, z = 0.34, rx = -4, ry = -4, rz = 5, wx = -14 }, { 0.36, x = -0.04, y = 0.05, z = -0.14, rx = 3, ry = 3, rz = 4, wx = 5 } },
		L = { { 0.05, x = -0.08, y = 0.04, z = 0.62, rx = 20, ry = 6, rz = 4, wx = 34, ease = "in" }, { 0.17, x = -0.1, y = -0.2, z = 0.6, rx = 10, ry = 12, rz = -12, wx = 24 }, { 0.38, x = 0.03, y = 0.05, z = -0.24, rx = -7, ry = -3, rz = 5, wx = -8 } },
		kick = { 0.9, 0, 0.6 }, buzz = { 0.5, 0.4, 0.16 } },
	-- caught at the very moment: it does not push him, he throws it back
	parry = { dur = 0.72, layer = true,
		R = { { 0.03, x = 0.05, z = 0.1, rx = 8, rz = -8, wx = 10, ease = "in" }, { 0.12, x = -0.34, y = 0.46, z = -0.5, rx = 0, ry = 16, rz = 30, wx = -10, ease = "in" }, { 0.26, x = -0.38, y = 0.42, z = -0.42, rx = -6, ry = 20, rz = 38, wx = -22 }, { 0.5, x = 0.04, y = 0.05, z = 0.02, rx = 4, ry = -3, rz = -5, wx = 7 } },
		L = { { 0.035, x = -0.04, z = 0.16, rx = 6, wx = 12, ease = "in" }, { 0.12, x = 0.12, y = 0.12, z = -0.62, rx = -14, ry = -8, rz = 6, wx = 30, shape = "open", ease = "in" }, { 0.27, x = 0.3, y = -0.02, z = -0.56, rx = -18, ry = -16, rz = 16, wx = 18, shape = "open" }, { 0.52, x = -0.03, y = 0.03, z = 0.05, rx = 3, ry = 2, wx = -4, shape = "open" } } },
	-- and when it breaks, both hands are thrown up and apart, and come down empty of it
	wardbreak = { dur = 1.0, layer = true,
		R = { { 0.06, x = 0.5, y = 0.34, z = 0.5, rx = 38, ry = -22, rz = -52, wx = 40, ease = "in" }, { 0.24, x = 0.4, y = -0.1, z = 0.44, rx = 6, ry = -12, rz = -30, wx = -26 }, { 0.5, x = 0.1, y = -0.34, z = 0.2, rx = -14, rz = 4, wx = -18 }, { 0.76, x = -0.02, y = 0.05, z = 0, rx = 4, rz = -3, wx = 5 } },
		L = { { 0.07, x = 0.42, y = 0.46, z = 0.7, rx = 34, ry = -14, rz = 28, wx = 40, shape = "open", ease = "in" }, { 0.26, x = 0.42, y = 0, z = 0.7, rx = 10, ry = -8, rz = 6, wx = -16, shape = "rest" }, { 0.52, x = 0.2, y = -0.6, z = 0.5, rx = -8, ry = 6, rz = -30, wx = -22, shape = "rest" }, { 0.8, x = 0.1, y = -1.1, z = 0.4, rx = -14, rz = -40, shape = "rest" } },
		kick = { 2, 0, 1.2 } },
	flick = { dur = 0.75, R = { { 0.2, x = 0.16, y = 0.16, z = 0.16, rx = 14, ry = -18, rz = -14, wx = 20 }, { 0.32, x = -0.28, y = 0.2, z = -0.3, rx = 2, ry = 30, rz = 26, wx = -20, ease = "in" }, { 0.48, x = -0.12, y = 0.2, z = -0.22, rx = 12, ry = 10, wx = 6 } }, ev = { { 0.31, "release" } }, buzz = { 0.05, 0.3, 0.08 }, at = "release" },
	-- up over the shoulder, a breath at the top, down with the whole body; the head bites straight ahead, sticks, is wrenched loose and comes back heavy
	chop = { dur = 0.98, firm = 0.85,
		R = { { 0.24, x = 0.26, y = 0.66, z = 0.4, rx = 44, ry = -12, rz = -18, wx = 34, ease = "out" }, { 0.32, x = 0.3, y = 0.72, z = 0.44, rx = 50, ry = -14, rz = -20, wx = 42 }, { 0.44, x = -0.44, y = 0.06, z = -0.5, rx = -58, ry = -10, rz = 2, wx = -66, ease = "in" }, { 0.56, x = -0.43, y = 0.04, z = -0.48, rx = -56, ry = -10, rz = 2, wx = -50 }, { 0.64, x = -0.4, y = 0.16, z = -0.32, rx = -44, ry = -10, rz = -4, wx = -34 }, { 0.78, x = -0.16, y = 0.06, z = -0.1, rx = -10, ry = -2, rz = -2, wx = -6 } },
		takes = {
			{ { 0.24, x = 0.1, y = 0.74, z = 0.42, rx = 46, ry = -2, rz = 4, wx = 36, ease = "out" }, { 0.32, x = 0.12, y = 0.8, z = 0.46, rx = 52, ry = -3, rz = 6, wx = 43 }, { 0.44, x = -0.52, y = 0, z = -0.5, rx = -62, ry = -4, rz = -10, wx = -69, ease = "in" }, { 0.57, x = -0.51, y = -0.02, z = -0.48, rx = -60, ry = -4, rz = -10, wx = -53 }, { 0.66, x = -0.42, y = 0.14, z = -0.3, rx = -42, ry = -6, rz = -14, wx = -32 }, { 0.8, x = -0.14, y = 0.05, z = -0.1, rx = -9, ry = 0, rz = -4, wx = -5 } },
		},
		L = { { 0.16, x = 0.1, y = -1.2, z = -1.6, rx = 34, ry = 34, rz = -10, wx = 10, shape = "fist", ease = "out" }, { 0.3, x = 0.05, y = -0.8, z = -1.7, rx = 40, ry = 36, rz = 22, wx = 24, shape = "fist" }, { 0.44, x = -0.2, y = -1.2, z = -1.7, rx = 10, ry = 44, rz = -22, wx = -20, shape = "fist", ease = "in" }, { 0.66, x = 0, y = -1.2, z = -1.6, rx = 16, ry = 40, rz = -14, wx = -10, shape = "fist" }, { 0.8, x = 0.1, y = -1.75, z = -1.7, rx = 24, ry = 40, rz = -14, wx = -14, shape = "fist" } }, absL = true, two = { 0.12, 0.76, 0.85 }, -- from, to: the left hand is on the haft, this far below the right
		ev = { { 0.32, "whoosh" }, { 0.46, "hit" } }, kick = { -2.2, 0.5, 1.1 }, buzz = { 0.75, 0.35, 0.17 }, at = "hit" },
	-- the push cuts: it leans in and bites, slows as the blade fills; the pull is lighter and longer, a little lifted. No two strokes the same length (Viewmodel: size)
	saw = { dur = 1.02, loop = { 0.12, 0.98 }, R = { { 0.12, x = -0.14, y = 0.06, z = 0.2, rx = -7, ry = 11, rz = 6, wx = 5 }, { 0.44, x = -0.27, y = -0.11, z = -0.78, rx = -20, ry = 13, rz = 10, wx = -9, ease = "in" }, { 0.52, x = -0.27, y = -0.1, z = -0.76, rx = -18, ry = 13, rz = 10, wx = -6 }, { 0.74, x = -0.21, y = 0.02, z = -0.26, rx = -11, ry = 11, rz = 7, wx = 3 }, { 0.98, x = -0.14, y = 0.06, z = 0.2, rx = -7, ry = 11, rz = 6, wx = 5 } }, ev = { { 0.16, "push" }, { 0.54, "pull" } }, kick = { -0.25, 0, 0.2 }, buzz = { 0.18, 0.1, 0.22 }, at = "push" },
	-- a wand is not poked at people: it is swung round and laid across the open left hand
	offer = { dur = 1.0, hold = 0.5, R = { { 0.14, x = 0.04, y = -0.12, z = 0.14, rx = -5, rz = 6 }, { 0.32, x = -0.2, y = 0.54, z = -0.2, rx = 8, ry = 28, rz = 44, wx = 6, ease = "out" }, { 0.5, x = -0.24, y = 0.33, z = -0.34, rx = -8, ry = 48, rz = 58, wx = -8 } }, L = { { 0.2, x = 0.72, y = -1.6, z = -1.4, rx = 20, ry = 20, rz = -60, shape = "cradle" }, { 0.42, x = 0.6, y = -0.86, z = -2.36, rx = 12, ry = 24, rz = -88, wx = 8, shape = "open", ease = "out" }, { 0.52, x = 0.6, y = -0.8, z = -2.36, rx = 8, ry = 24, rz = -92, shape = "cradle" } }, absL = true },
	-- and then it is gone: the hands come up as the weight leaves them, open, stay a moment where it was, and are taken back one after the other (Viewmodel.give)
	given = { dur = 1.25,
		R = { { 0, x = 0.74, y = -0.58, z = -2.29, rx = 2, ry = 63, rz = 90, wy = 4, shape = "wand" }, { 0.13, x = 0.78, y = -0.5, z = -2.3, rx = 9, ry = 58, rz = 84, wx = 8, shape = "pinch", ease = "out" }, { 0.32, x = 0.9, y = -0.52, z = -2.2, rx = 22, ry = 44, rz = 66, wx = 16, shape = "open" }, { 0.58, x = 0.97, y = -0.74, z = -2.08, rx = 18, ry = 30, rz = 50, wx = 4, shape = "rest" }, { 0.97, x = 1.02, y = -1.5, z = -1.7, rx = 6, ry = 18, rz = 24, wx = -12, shape = "rest" } },
		L = { { 0, x = 0.6, y = -0.8, z = -2.36, rx = 8, ry = 24, rz = -92, shape = "cradle" }, { 0.18, x = 0.58, y = -0.66, z = -2.42, rx = 15, ry = 24, rz = -90, wx = 8, shape = "open", ease = "out" }, { 0.45, x = 0.57, y = -0.76, z = -2.38, rx = 10, ry = 23, rz = -86, wx = 2, shape = "cradle" }, { 0.74, x = 0.58, y = -1.0, z = -2.16, rx = 12, ry = 21, rz = -68, wx = -4, shape = "rest" }, { 1.08, x = 0.72, y = -1.7, z = -1.6, rx = 14, ry = 20, rz = -36, wx = -10, shape = "rest" } }, absR = true, absL = true },
	-- S = the other hand while this one works: the shoulders turn with the reach, so it is drawn back and comes forward again. Not a hand in use, only a body
	-- take: the open hand goes out in a bow, closes finger by finger, feels the weight, brings it in
	take = { dur = 0.94, L = { { 0.1, x = 0.66, y = -1.1, z = -1.7, rx = 26, ry = 18, rz = -46, wx = 12, shape = "rest" }, { 0.27, x = 0.2, y = -0.68, z = -2.52, rx = 16, ry = 14, rz = -64, wx = 4, shape = "open", ease = "out" }, { 0.39, x = 0.21, y = -0.72, z = -2.46, rx = 14, ry = 16, rz = -61, wx = 2, shape = "fist", ease = "in" }, { 0.5, x = 0.25, y = -0.86, z = -2.3, rx = 8, ry = 18, rz = -58, wx = -8, shape = "fist" }, { 0.72, x = 0.5, y = -1.02, z = -1.6, rx = 28, ry = 24, rz = -50, wx = 8, shape = "fist" } },
		S = { { 0.1, x = -0.02, y = 0.02, z = -0.05, rx = 1, ry = 2 }, { 0.3, x = 0.13, y = -0.07, z = 0.24, rx = 5, ry = -9, rz = -9, wx = 7, ease = "out" }, { 0.5, x = 0.1, y = -0.11, z = 0.2, rx = 2, ry = -7, rz = -7, wx = 1 }, { 0.74, x = -0.03, y = 0.03, z = -0.05, rx = 3, ry = 3, rz = 3, wx = 3 } }, absL = true, ev = { { 0.38, "hit" } }, buzz = { 0.05, 0.25, 0.07 }, at = "hit" },
	reach = { dur = 0.56, hold = 0.22, L = { { 0.07, x = 0.72, y = -1.0, z = -1.8, rx = 22, ry = 18, rz = 50, wx = 12, shape = "rest" }, { 0.22, x = 0.55, y = -0.72, z = -2.55, rx = 14, ry = 14, rz = 58, wx = 6, shape = "open", ease = "out" } },
		S = { { 0.22, x = 0.11, y = -0.05, z = 0.2, rx = 4, ry = -8, rz = -7, wx = 6, ease = "out" } }, absL = true, ev = { { 0.2, "hit" } }, buzz = { 0, 0.2, 0.05 }, at = "hit" },
	-- to somebody: a hand comes up, open, tips once each way
	greet = { dur = 1.05, L = { { 0.12, x = 0.8, y = -1.15, z = -1.6, rx = 26, ry = 12, rz = 56, wx = 14, shape = "rest" }, { 0.3, x = 0.66, y = -0.5, z = -1.98, rx = 60, ry = 8, rz = 84, wx = 8, shape = "open", ease = "out" }, { 0.44, x = 0.72, y = -0.47, z = -2.0, rx = 60, ry = 2, rz = 100, wx = 4, shape = "rest" }, { 0.6, x = 0.6, y = -0.49, z = -2.0, rx = 60, ry = 14, rz = 76, wx = 6, shape = "open" }, { 0.78, x = 0.7, y = -0.8, z = -1.8, rx = 40, ry = 12, rz = 70, wx = -10, shape = "rest" } },
		S = { { 0.3, x = 0.06, y = -0.08, z = 0.1, rx = -4, ry = -4, rz = -4, wx = -4, ease = "out" }, { 0.7, x = 0.03, y = -0.03, z = 0.03, rx = -2 } }, absL = true },
	-- to look closely: a finger goes to it (and along it, Feel/Hold)
	peer = { dur = 0.86, hold = 0.34, L = { { 0.1, x = 0.72, y = -1.0, z = -1.8, rx = 22, ry = 18, rz = 44, wx = 12, shape = "rest" }, { 0.34, x = 0.62, y = -0.54, z = -2.4, rx = 26, ry = 14, rz = 36, wx = -2, shape = "point", ease = "out" }, { 0.52, x = 0.62, y = -0.7, z = -2.2, rx = 24, ry = 20, rz = 42, wx = 6, shape = "rest" } },
		S = { { 0.34, x = 0.1, y = -0.1, z = 0.14, rx = -6, ry = -6, rz = -6, wx = -4, ease = "out" } }, absL = true, ev = { { 0.32, "hit" } }, buzz = { 0, 0.12, 0.04 }, at = "hit" },
	-- to something with a coat: laid on it, drawn along it, lifted off
	stroke = { dur = 2.5, hold = 0.32,
		L = { { 0.14, x = 0.7, y = -0.86, z = -1.8, rx = 18, ry = 14, rz = 92, wx = 20, shape = "rest" }, { 0.32, x = 0.52, y = -0.5, z = -2.62, rx = 14, ry = -6, rz = 76, wx = -22, shape = "open", ease = "out" }, { 0.78, x = 0.56, y = -0.64, z = -1.82, rx = 22, ry = 4, rz = 82, wx = 6, shape = "rest" }, -- laid on, and all along the back
			{ 0.95, x = 0.6, y = -0.4, z = -2.1, rx = 28, ry = 0, rz = 80, wx = 18, shape = "rest" }, { 1.12, x = 0.5, y = -0.5, z = -2.6, rx = 14, ry = -6, rz = 76, wx = -22, shape = "open", ease = "out" }, { 1.5, x = 0.54, y = -0.62, z = -1.98, rx = 21, ry = 2, rz = 80, wx = 4, shape = "rest" }, -- and again
			{ 1.68, x = 0.44, y = -0.42, z = -2.5, rx = 22, ry = -12, rz = 68, wx = -8, shape = "cradle", ease = "out" }, { 1.78, x = 0.44, y = -0.45, z = -2.42, rx = 24, ry = -12, rz = 68, wx = 6, shape = "fist" }, { 1.88, x = 0.45, y = -0.42, z = -2.5, rx = 22, ry = -12, rz = 70, wx = -8, shape = "cradle" }, { 1.98, x = 0.45, y = -0.45, z = -2.42, rx = 24, ry = -12, rz = 68, wx = 6, shape = "fist" }, { 2.08, x = 0.46, y = -0.43, z = -2.48, rx = 22, ry = -12, rz = 70, wx = -6, shape = "cradle" }, -- behind the ear
			{ 2.3, x = 0.62, y = -0.75, z = -1.95, rx = 22, ry = 8, rz = 88, wx = 14, shape = "rest" } },
		S = { { 0.32, x = 0.2, y = -0.24, z = 0.3, rx = -8, ry = -12, rz = -14, wx = -10, ease = "out" }, { 0.8, x = 0.14, y = -0.2, z = 0.2, rx = -6, ry = -8, rz = -10, wx = -8 }, { 1.12, x = 0.19, y = -0.24, z = 0.28, rx = -8, ry = -11, rz = -13, wx = -10 }, { 1.7, x = 0.17, y = -0.22, z = 0.26, rx = -7, ry = -10, rz = -12, wx = -8 }, { 2.1, x = 0.17, y = -0.22, z = 0.26, rx = -7, ry = -10, rz = -12, wx = -8 } }, absL = true, ev = { { 0.31, "hit" } }, buzz = { 0, 0.1, 0.4 }, at = "hit" },
	-- a door: the flat hand lands, the arm gives, then the whole body goes behind it
	open = { dur = 1.08, L = { { 0.22, x = 0.62, y = -0.6, z = -2.3, rx = 34, ry = 4, rz = 84, wx = 30, shape = "open", ease = "out" }, { 0.32, x = 0.6, y = -0.62, z = -2.16, rx = 38, ry = 6, rz = 84, wx = 38, shape = "open" }, { 0.62, x = 0.48, y = -0.48, z = -2.72, rx = 32, ry = -2, rz = 87, wx = 30, shape = "open", ease = "in" }, { 0.8, x = 0.66, y = -0.9, z = -2.4, rx = 22, ry = 8, rz = 52, wx = 12, shape = "rest" } },
		S = { { 0.24, x = 0.08, y = -0.05, z = 0.16, rx = 4, ry = -6, rz = -6, wx = 5, ease = "out" }, { 0.36, x = 0.09, y = -0.09, z = 0.22, rx = 7, ry = -7, rz = -8, wx = 8 }, { 0.62, x = 0.15, y = 0.03, z = 0.1, rx = 1, ry = -12, rz = -12, wx = -4 }, { 0.84, x = 0.02, y = -0.03, z = -0.04, rx = 3, ry = 2, rz = 3, wx = 3 } }, absL = true, ev = { { 0.24, "hit" } }, kick = { -0.4, 0, 0 }, buzz = { 0.22, 0.08, 0.14 }, at = "hit" },
	inspect = { dur = 1.1, hold = 0.6, R = { { 0.6, x = -0.52, y = 0.44, z = 0.12, rx = -6, ry = 52, rz = 4, wx = -8, ease = "out" } }, L = { { 0.6, x = 0.7, y = -0.22, z = -2.2, rx = 20, ry = 30, rz = -76, wx = 6, shape = "pinch", ease = "out" } }, absL = true, turn = true },
	write = { dur = 1.4, loop = { 0.3, 1.1 }, R = { { 0.3, x = -0.42, y = 0.02, z = -0.2, rx = -26, ry = 18, rz = -22, wx = -14, shape = "pinch" }, { 0.5, x = -0.34, y = 0.05, z = -0.24, rx = -22, ry = 14, rz = -20, wx = -10, shape = "pinch" }, { 0.7, x = -0.27, y = 0.01, z = -0.2, rx = -27, ry = 12, rz = -24, wx = -16, shape = "pinch" }, { 0.9, x = -0.2, y = 0.05, z = -0.25, rx = -22, ry = 8, rz = -20, wx = -9, shape = "pinch" }, { 1.1, x = -0.42, y = 0.02, z = -0.2, rx = -26, ry = 18, rz = -22, wx = -14, shape = "pinch" } } },
	drink = { dur = 1.9, R = { { 0.5, x = -0.44, y = 0.42, z = 0.36, rx = 6, ry = 22, rz = 14, wx = 2, ease = "soft" }, { 0.8, x = -0.56, y = 0.56, z = 0.66, rx = 44, ry = 30, rz = 26, wx = 18 }, { 1.25, x = -0.56, y = 0.58, z = 0.68, rx = 54, ry = 30, rz = 26, wx = 22 }, { 1.55, x = -0.2, y = 0.14, z = 0.14, rx = 8, ry = 8 } }, ev = { { 0.85, "sip" } }, kick = { 1.6, 0, 0 }, at = "sip" },
	-- a blow is somebody else's movement: it throws the arms away from where it came, the wand whips after them, they sag, and are gathered again. Takes: 1 from the front, 2 from the left, 3 from the right (Hud.hurt knows)
	hurt = { dur = 0.85, layer = true,
		R = { { 0.055, x = 0.14, y = 0.14, z = 0.52, rx = 30, ry = -8, rz = -20, wx = 40, ease = "in" }, { 0.17, x = 0.12, y = -0.28, z = 0.36, rx = -10, ry = -4, rz = -4, wx = -30 }, { 0.36, x = 0.04, y = -0.24, z = 0.12, rx = -12, rz = 9, wx = -14 }, { 0.6, x = -0.02, y = 0.05, z = -0.04, rx = 4, rz = -3, wx = 6 } },
		L = { { 0.115, x = 0.4, y = -0.42, z = -1.7, rx = 58, ry = 14, rz = 74, wx = 30, shape = "open", ease = "out" }, { 0.23, x = 0.34, y = -0.56, z = -1.55, rx = 52, ry = 26, rz = 82, wx = 4, shape = "rest" }, { 0.42, x = 0.4, y = -0.95, z = -1.45, rx = 36, ry = 30, rz = 66, wx = -10, shape = "cradle" }, { 0.66, x = 0.7, y = -1.6, z = -1.4, rx = 16, ry = 18, rz = 20, shape = "rest" } },
		takes = {
			{ { 0.055, x = 0.42, y = 0.1, z = 0.22, rx = 12, ry = -20, rz = -40, wx = 18, wy = -16, ease = "in" }, { 0.18, x = 0.36, y = -0.2, z = 0.2, rx = -8, ry = -12, rz = -20, wx = -24, wy = 10 }, { 0.38, x = 0.08, y = -0.2, z = 0.06, rx = -9, ry = 5, rz = 12, wx = -10 }, { 0.62, x = -0.03, y = 0.04, z = -0.02, rx = 3, rz = -4, wx = 5 } },
			{ { 0.055, x = -0.46, y = 0.05, z = 0.1, rx = 8, ry = 24, rz = 40, wx = 14, wy = 18, ease = "in" }, { 0.18, x = -0.36, y = -0.24, z = 0.2, rx = -14, ry = 14, rz = 26, wx = -28, wy = -8 }, { 0.38, x = -0.08, y = -0.22, z = 0.1, rx = -8, ry = -4, rz = -8, wx = -8 }, { 0.62, x = 0.03, y = 0.04, z = -0.02, rx = 4, rz = 3, wx = 5 } },
		},
		H = { { 0.06, x = 0.08, y = 0.1, z = 0.4, rx = 16, rz = -10, wx = 10, ease = "in" }, { 0.2, x = 0.06, y = -0.26, z = 0.24, rx = -8, wx = -10 }, { 0.44, y = -0.12, z = 0.06, rx = -3 }, { 0.64, y = 0.04 } },
		takesL = {
			-- it came from this side: the arm goes up between
			{ { 0.12, x = 0.92, y = -0.36, z = -1.75, rx = 66, ry = 6, rz = 96, wx = 26, shape = "open", ease = "out" }, { 0.25, x = 0.74, y = -0.4, z = -1.62, rx = 62, ry = 14, rz = 100, wx = 2, shape = "fist" }, { 0.44, x = 0.7, y = -0.85, z = -1.5, rx = 44, ry = 20, rz = 76, wx = -8, shape = "cradle" }, { 0.68, x = 0.8, y = -1.6, z = -1.4, rx = 16, ry = 14, rz = 20, shape = "rest" } },
			-- from the other side: it comes across to the arm that was hit
			{ { 0.12, x = 0.2, y = -1.12, z = -1.7, rx = 30, ry = 24, rz = 40, wx = 14, shape = "open", ease = "out" }, { 0.24, x = -0.42, y = -1.1, z = -1.5, rx = 24, ry = 34, rz = 24, wx = -6, shape = "pinch" }, { 0.46, x = -0.34, y = -1.16, z = -1.45, rx = 22, ry = 34, rz = 22, wx = -10, shape = "pinch" }, { 0.7, x = 0.6, y = -1.6, z = -1.4, rx = 14, ry = 18, rz = 10, shape = "rest" } },
		},
		absL = true },
	-- what the body does to the arms (Viewmodel.body). H = the left hand when it has a lantern in it: from where it is, not from nowhere
	jump = { dur = 0.62, layer = true,
		R = { { 0.07, y = -0.16, z = 0.1, rx = -10, wx = -14, ease = "in" }, { 0.2, x = 0.2, y = 0.24, z = -0.04, rx = 16, ry = -8, rz = -20, wx = 20, ease = "out" }, { 0.4, x = 0.1, y = 0.12, z = 0, rx = 6, rz = -8, wx = -6 } },
		L = { { 0.09, x = 0.95, y = -1.7, z = -1.5, rx = 10, ry = 10, rz = 40, shape = "rest" }, { 0.24, x = 1.12, y = -0.78, z = -1.85, rx = 34, ry = -4, rz = 66, wx = 16, shape = "open", ease = "out" }, { 0.44, x = 1.05, y = -1.15, z = -1.7, rx = 24, ry = 4, rz = 56, wx = -4, shape = "rest" } },
		H = { { 0.09, y = -0.18, z = 0.08, rx = -8, ease = "in" }, { 0.24, x = 0.12, y = 0.3, z = -0.06, rx = 10, rz = -8, wx = 8, ease = "out" }, { 0.44, x = 0.05, y = 0.12, rx = 3 } }, absL = true },
	land = { dur = 0.56, layer = true,
		R = { { 0.07, x = 0.04, y = -0.42, z = 0.1, rx = -16, rz = 8, wx = -34, ease = "in" }, { 0.2, x = 0.02, y = -0.2, z = 0.06, rx = 2, wx = 14 }, { 0.38, y = 0.05, z = -0.02, rx = 3, wx = -4 } },
		L = { { 0.08, x = 1.0, y = -1.0, z = -1.8, rx = 6, ry = 0, rz = 80, wx = -16, shape = "open", ease = "out" }, { 0.24, x = 0.96, y = -1.3, z = -1.7, rx = 14, ry = 4, rz = 70, wx = 10, shape = "rest" }, { 0.42, x = 0.95, y = -1.8, z = -1.5, rx = 12, ry = 8, rz = 40, shape = "rest" } },
		H = { { 0.08, y = -0.44, z = 0.06, rx = -12, wx = -14, ease = "in" }, { 0.22, y = -0.16, rx = 3, wx = 6 }, { 0.4, y = 0.05, rx = 1 } }, absL = true },
	-- a step aside: the body is gone already, the arms come after. Takes: 1 back, 2 to the left, 3 to the right
	sidestep = { dur = 0.6, layer = true,
		R = { { 0.06, x = -0.04, y = 0.05, z = -0.36, rx = 4, wx = 18, ease = "in" }, { 0.2, x = 0.04, y = -0.12, z = -0.14, rx = -6, rz = -6, wx = -16 }, { 0.38, y = 0.04, z = 0.08, rx = 3, wx = 5 } },
		L = { { 0.09, x = 0.78, y = -0.8, z = -2.2, rx = 26, ry = 8, rz = 80, wx = 10, shape = "open", ease = "out" }, { 0.26, x = 0.8, y = -1.05, z = -1.9, rx = 24, ry = 10, rz = 70, wx = -8, shape = "rest" }, { 0.44, x = 0.9, y = -1.8, z = -1.5, rx = 12, ry = 10, rz = 40, shape = "rest" } },
		H = { { 0.07, z = -0.34, rx = 6, y = 0.04, ease = "in" }, { 0.22, y = -0.12, z = -0.1, rx = -4 }, { 0.4, y = 0.04, z = 0.06, rx = 2 } }, absL = true,
		takes = {
			{ { 0.06, x = 0.4, y = -0.06, z = 0.04, rx = 2, ry = -16, rz = -34, wx = 10, wy = -14, ease = "in" }, { 0.2, x = 0.14, y = -0.16, z = 0.08, rx = -6, ry = -4, rz = 8, wx = -14, wy = 8 }, { 0.4, x = -0.05, y = 0.04, rx = 3, ry = 2, rz = 5, wx = 4 } },
			{ { 0.06, x = -0.44, y = 0.02, z = 0.02, rx = 4, ry = 18, rz = 34, wx = 8, wy = 14, ease = "in" }, { 0.2, x = -0.16, y = -0.14, z = 0.08, rx = -6, ry = 4, rz = -8, wx = -14, wy = -8 }, { 0.4, x = 0.05, y = 0.04, rx = 3, ry = -2, rz = -5, wx = 4 } },
		},
		takesL = {
			{ { 0.09, x = 0.5, y = -0.86, z = -1.9, rx = 20, ry = 24, rz = 50, wx = 10, shape = "open", ease = "out" }, { 0.26, x = 0.8, y = -1.05, z = -1.75, rx = 20, ry = 12, rz = 66, wx = -8, shape = "rest" }, { 0.44, x = 0.95, y = -1.8, z = -1.5, rx = 12, ry = 10, rz = 40, shape = "rest" } },
			{ { 0.09, x = 1.25, y = -0.62, z = -1.8, rx = 40, ry = -8, rz = 92, wx = 16, shape = "open", ease = "out" }, { 0.26, x = 1.1, y = -1.0, z = -1.75, rx = 26, ry = 2, rz = 76, wx = -6, shape = "rest" }, { 0.44, x = 0.95, y = -1.8, z = -1.5, rx = 12, ry = 10, rz = 40, shape = "rest" } },
		},
		takesH = {
			{ { 0.07, x = -0.34, y = -0.04, rz = 14, ry = 10, ease = "in" }, { 0.22, x = -0.1, y = -0.14, z = 0.06, rz = -4 }, { 0.4, x = 0.04, y = 0.03, rz = -2 } },
			{ { 0.07, x = 0.34, y = 0.02, rz = -14, ry = -8, ease = "in" }, { 0.22, x = 0.1, y = -0.14, z = 0.06, rz = 4 }, { 0.4, x = -0.04, y = 0.03, rz = 2 } },
		} },
	climb = { dur = 1.1, loop = { 0, 1.1 }, absR = true, absL = true,
		R = { { 0, x = 0.72, y = 0.12, z = -2.15, rx = 30, ry = 4, rz = 84, wx = -18, shape = "fist" }, { 0.45, x = 0.72, y = -1.25, z = -1.8, rx = 26, ry = 6, rz = 80, wx = -14, shape = "fist" }, { 0.8, x = 0.8, y = -0.35, z = -1.8, rx = 50, ry = 4, rz = 82, wx = 10, shape = "open", ease = "out" }, { 1.1, x = 0.72, y = 0.12, z = -2.15, rx = 30, ry = 4, rz = 84, wx = -18, shape = "fist" } },
		L = { { 0, x = 0.72, y = -1.25, z = -1.8, rx = 26, ry = 6, rz = 80, wx = -14, shape = "fist" }, { 0.25, x = 0.8, y = -0.35, z = -1.8, rx = 50, ry = 4, rz = 82, wx = 10, shape = "open", ease = "out" }, { 0.55, x = 0.72, y = 0.12, z = -2.15, rx = 30, ry = 4, rz = 84, wx = -18, shape = "fist" }, { 1.1, x = 0.72, y = -1.25, z = -1.8, rx = 26, ry = 6, rz = 80, wx = -14, shape = "fist" } },
		ev = { { 0.02, "hit" }, { 0.56, "hit" } }, kick = { 0.3, 0, 0.7 }, buzz = { 0.2, 0.1, 0.08 }, at = "hit" },
	nudge = { dur = 0.42, layer = true, R = { { 0.14, x = -0.12, y = 0.1, z = -0.34, rx = -4, ease = "out" }, { 0.24, x = -0.1, y = 0.08, z = -0.3 } }, ev = { { 0.14, "hit" } }, buzz = { 0, 0.2, 0.05 }, at = "hit" }, -- a small push when both hands are full
	-- a quiet moment, one of three, never the same twice: he sights along the wand to see whether it is straight, turning it; taps it in his palm, thinking; holds it up to the light, rolls it in the fingers, knocks the dust off.
	fidget = { dur = 3.1, layer = true,
		R = { { 0.18, x = 0.03, y = -0.05, z = 0.03, rx = -3, wx = -5 }, { 0.75, x = -0.66, y = 0.5, z = 0.14, rx = -15, ry = -32, rz = -14, wx = -16, ease = "out" }, { 1.25, x = -0.65, y = 0.52, z = 0.16, rx = -14, ry = -30, rz = 14, wx = -15 }, { 1.8, x = -0.67, y = 0.5, z = 0.13, rx = -16, ry = -33, rz = -42, wx = -17 }, { 2.1, x = -0.66, y = 0.51, z = 0.14, rx = -15, ry = -32, rz = -38, wx = -16 }, { 2.65, x = 0.03, y = -0.06, z = 0.02, rx = -5, rz = 4, wx = -7 }, { 2.86, x = -0.01, y = 0.02, rx = 2, wx = 2 } },
		takes = {
			{ { 0.35, x = -0.3, y = 0.16, z = -0.1, rx = 12, ry = 26, rz = 20, wx = 14, ease = "out" }, { 0.62, x = -0.32, y = 0.02, z = -0.16, rx = -14, ry = 30, rz = 26, wx = -14, ease = "in" }, { 0.86, x = -0.3, y = 0.1, z = -0.12, rx = 2, ry = 28, rz = 23, wx = 8 }, { 1.06, x = -0.32, y = 0.01, z = -0.16, rx = -15, ry = 30, rz = 26, wx = -15, ease = "in" }, { 1.32, x = -0.29, y = 0.14, z = -0.1, rx = 6, ry = 27, rz = 22, wx = 12 }, { 1.54, x = -0.32, y = -0.01, z = -0.17, rx = -17, ry = 30, rz = 27, wx = -17, ease = "in" }, { 2.1, x = -0.32, y = -0.01, z = -0.16, rx = -16, ry = 30, rz = 27, wx = -15 }, { 2.6, x = 0.02, y = 0.05, rx = 4, wx = 5 } },
			{ { 0.5, x = -0.34, y = 0.42, z = 0.1, rx = 18, ry = 34, rz = 46, wx = 6, ease = "out" }, { 1.0, x = -0.36, y = 0.45, z = 0.12, rx = 20, ry = 40, rz = -30, wx = -4 }, { 1.5, x = -0.33, y = 0.43, z = 0.1, rx = 17, ry = 32, rz = 40, wx = 6 }, { 1.72, x = -0.1, y = 0.3, z = 0.12, rx = 34, ry = 12, rz = 14, wx = 34, ease = "soft" }, { 1.82, x = -0.12, y = 0.06, z = -0.12, rx = -8, ry = 8, rz = 10, wx = -26, ease = "in" }, { 2.0, x = -0.1, y = 0.16, z = -0.02, rx = 14, ry = 8, rz = 10, wx = 20 }, { 2.1, x = -0.11, y = 0.02, z = -0.12, rx = -9, ry = 6, rz = 9, wx = -24, ease = "in" }, { 2.5, x = 0.02, y = -0.04, rx = 3, wx = 6 }, { 2.75, y = 0.02, rx = -1, wx = -2 } },
		},
		takesEv = { { { 0.62, "pat" }, { 1.06, "pat" }, { 1.54, "pat" } } },
		takesL = { { { 0.12, x = 0.7, y = -1.3, z = -1.8, rx = 20, ry = 16, rz = -60, wx = 6, shape = "rest" }, { 0.45, x = 0.42, y = -0.74, z = -2.38, rx = 16, ry = 8, rz = -84, wx = 2, shape = "open", ease = "out" }, { 0.64, x = 0.42, y = -0.79, z = -2.36, rx = 13, ry = 8, rz = -84, wx = -4, shape = "cradle", ease = "in" }, { 0.88, x = 0.42, y = -0.73, z = -2.38, rx = 16, ry = 8, rz = -84, wx = 3, shape = "open" }, { 1.08, x = 0.42, y = -0.79, z = -2.36, rx = 13, ry = 8, rz = -84, wx = -4, shape = "cradle", ease = "in" }, { 1.34, x = 0.42, y = -0.73, z = -2.38, rx = 16, ry = 8, rz = -84, wx = 3, shape = "open" }, { 1.56, x = 0.42, y = -0.8, z = -2.35, rx = 12, ry = 8, rz = -84, wx = -5, shape = "cradle", ease = "in" }, { 1.75, x = 0.42, y = -0.77, z = -2.36, rx = 14, ry = 8, rz = -82, wx = 0, shape = "fist" }, { 2.1, x = 0.43, y = -0.78, z = -2.26, rx = 14, ry = 9, rz = -80, wx = 0, shape = "fist" }, { 2.3, x = 0.46, y = -0.84, z = -2.2, rx = 14, ry = 10, rz = -78, shape = "open" }, { 2.75, x = 0.7, y = -1.5, z = -1.7, rx = 20, ry = 16, rz = -60, shape = "rest" } } }, absL = true },
}

local eases = {
	soft = Maths.smooth,
	["in"] = function(t) return t * t * (1.4 * t - 0.4) end,
	out = function(t) return 1 - (1 - t) ^ 3 end,
	snap = Maths.outBack,
}
-- key → full pose array, given the resting pose
local function resolve(key, base, abs)
	if key.p then return key.p end
	local p
	if abs then
		p = make(key)
		key.p = p -- does not depend on the resting pose: keep it
	else
		p = table.clone(base)
		for k, i in FIELD do p[i] += key[k] or 0 end
		if key.shape then for i, v in shapes[key.shape] do p[9 + i] = v end end
	end
	return p
end
Poses.resolve = resolve
function Poses.lerp(a, b, k, out)
	out = out or table.create(N)
	for i = 1, N do out[i] = a[i] + (b[i] - a[i]) * k end
	return out
end
-- the pose of one hand at time t of a track (keys), coming from and going back to `base`
function Poses.track(keys, dur, t, base, abs, out)
	local n = #keys
	local a, ta, b, tb, ease = base, 0, base, dur, "soft"
	if t < keys[1][1] then
		b, tb, ease = resolve(keys[1], base, abs), keys[1][1], keys[1].ease or "soft"
	else
		for i = n, 1, -1 do
			if t >= keys[i][1] then
				a, ta = resolve(keys[i], base, abs), keys[i][1]
				if i < n then b, tb, ease = resolve(keys[i + 1], base, abs), keys[i + 1][1], keys[i + 1].ease or "soft" end
				break
			end
		end
	end
	local k = if tb > ta then Maths.clamp01((t - ta) / (tb - ta)) else 1
	return Poses.lerp(a, b, eases[ease](k), out)
end
-- how each prop sits in the fist: kind (resting pose), grip = {x,y,z, rx,ry,rz} of the prop's origin in the Grip bone (whose -Z runs along the held stick)
-- A prop modelled upright needs no turning: the fist holds it along +Y. A prop with a bone called Grip is held there and its numbers here are ignored.
local HELD = {
	wand = { kind = "wand", grip = { 0, 0, 0, 0, 0, 0 } },
	axe = { kind = "haft", grip = { 0, -1.35, 0, 0, 0, 0 } },
	saw = { kind = "haft", grip = { 0, -0.4, -0.4, 0, 0, 0 } },
	lantern_hand = { kind = "lantern", grip = { 0, -1.3, 0, 0, 0, 0 }, hang = true },
	mug = { kind = "mug", grip = { -0.28, -0.25, 0, 0, 0, 0 } },
	mirror_tool = { kind = "haft", grip = { 0, -0.5, 0, 0, 0, 0 } },
	silver_bell = { kind = "bell", grip = { 0, -0.78, 0, 0, 0, 0 } },
	truth_candle = { kind = "haft", grip = { 0, -0.35, 0, 0, 0, 0 } },
}
Poses.held = HELD
function Poses.heldFor(name)
	if not name then return { kind = "none", grip = { 0, 0, 0, 0, 0, 0 } } end
	if string.match(name, "^wand_%a%a?$") or string.match(name, "^wand_%a%a?_fine$") then -- the fine one too: consoles had it lying on an open palm until 30 Dec
		 return HELD.wand end
	return HELD[name] or { kind = "item", grip = { 0, 0, 0, 0, 0, 0 }, flat = true }
end
-- which of them a prompt wants, by its first words. A prompt can say so itself: attribute Hand = "take" and so on. "" = none (handing a wand over has its own, client/Viewmodel)
local HANDS = {
	{ "", { "Give" } }, { "take", { "Pick up", "Take", "Buy", "Get", "Lift", "Help up", "Grab", "Gather", "Catch", "Pull", "Split" } }, { "open", { "Open", "Close", "Push", "Go ", "Enter", "Leave", "Set off", "Lock", "Knock", "Unlock" } },
	{ "greet", { "Speak", "Talk", "Greet", "Ask", "Listen", "Wave", "Thank" } }, { "stroke", { "Stroke", "Pet", "Pat", "Calm" } }, { "peer", { "Read", "Look", "Count", "Browse", "Check", "Decide", "Inspect", "Examine", "Search" } },
}
function Poses.handFor(action)
	for _, h in HANDS do for _, w in h[2] do if string.sub(action, 1, #w) == w then return h[1] end end end
	return "reach"
end
return Poses
