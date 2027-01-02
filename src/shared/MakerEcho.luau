--!nonstrict
-- WHAT WAS LEFT BEHIND REMEMBERS ITS WORK. When somebody first stops at a dead maker's sign and its lamp takes, the thing that hangs under it does, once, what it did in its maker's hand. No ghost, no words: the thing and its sound.
-- Pure. Owner: front. Order: Shared/DayMakers.LIST. Played by client/MakerEcho on the models day_left_<n>.
--   Echo.LIST[i] = { len = seconds, cues = { { at, sound, pitch, vol } }, pose = fn(t) → nod, turn, sway (radians), lift (studs) }     about the hook it hangs from; all 0 before 0 and after len
--   Echo.pose(i, t)     the same with soft ends, so that it always starts and ends hanging still
local Echo = {}
local sin, cos, exp, abs, max, min, pi = math.sin, math.cos, math.exp, math.abs, math.max, math.min, math.pi
local function ss(a, b, x) local k = math.clamp((x - a) / (b - a), 0, 1) return k * k * (3 - 2 * k) end
local function bump(t, at, w) local k = (t - at) / w return if abs(k) < 1 then (1 - k * k) ^ 2 else 0 end
local function ring(t, at, hz, fade) return if t < at then 0 else exp(-(t - at) * fade) * sin((t - at) * hz * 2 * pi) end
Echo.LIST = {
	-- Glim: the fork is struck, and hums. She sang to the lathe; the third note is the one she held
	{ len = 5.2, cues = { { 0.3, "bell_silver", 1.0, 0.5 }, { 1.5, "bell_silver", 1.26, 0.5 }, { 2.7, "bell_silver", 1.5, 0.6 } },
		pose = function(t) local s = 0 for _, a in { 0.3, 1.5, 2.7 } do s += ring(t, a, 11, 1.9) end return 0, 0.35 * sin(t * 1.1) * ss(0, 1, t), 0.045 * s, 0 end },
	-- Ashlar: three strokes of the chisel, each a little further on
	{ len = 4.2, cues = { { 0.7, "carve", 1.1, 0.7 }, { 1.6, "carve", 1.0, 0.7 }, { 2.5, "carve", 0.9, 0.8 } },
		pose = function(t) local n, k = 0, 0 for j, a in { 0.7, 1.6, 2.5 } do n += bump(t, a, 0.32) * 0.5 k += ss(a - 0.2, a + 0.1, t) end return n, 0.16 * k, 0.05 * sin(t * 2), 0 end },
	-- Marrow: it swings, it argues with itself, and it comes to rest dead level
	{ len = 5.5, cues = { { 0.2, "forge_clink", 1.5, 0.3 }, { 0.95, "forge_clink", 1.6, 0.25 }, { 1.7, "forge_clink", 1.7, 0.2 }, { 4.2, "teacup", 1.4, 0.4 } },
		pose = function(t) return 0, 0.12 * sin(t * 0.9), if t < 4.2 then 0.42 * exp(-t * 0.62) * sin(t * 2 * pi * 0.66) * ss(4.2, 3.2, t) else 0, 0 end },
	-- Sallow: the spectacles lean out to look at whoever is there, over the top of themselves
	{ len = 4.6, cues = { { 0.3, "creak_soft", 1.6, 0.3 }, { 3.2, "ui_tick", 0.8, 0.4 } },
		pose = function(t) local k = ss(0.3, 1.2, t) * (1 - ss(3, 3.6, t)) return 0.5 * k, 0.5 * sin((t - 1.2) * 2.1) * ss(1.2, 1.6, t) * (1 - ss(2.7, 3.1, t)), 0, 0 end },
	-- Mother Pell: the twig was never straight, but it knows the way: it casts about, shivers, and points
	{ len = 5.2, cues = { { 0.4, "creak_soft", 1.2, 0.4 }, { 2.3, "wand_nature", 1.0, 0.45 } },
		pose = function(t) local k = ss(2, 2.5, t) return 0, (0.9 * sin(t * 2.4) * (1 - k) + 1.15 * k) * ss(0.2, 0.8, t) * (1 - ss(4.2, 5.1, t)), 0.03 * ring(t, 2.3, 9, 1.1) * 3, 0 end },
	-- Ffoulkes: two soft claps and a small bow. Gloves of that quality
	{ len = 4.4, cues = { { 0.6, "step_carpet", 1.5, 0.8 }, { 1.05, "step_carpet", 1.6, 0.8 } },
		pose = function(t) return 0.55 * bump(t, 2.5, 0.9), 0.5 * (bump(t, 0.6, 0.2) - bump(t, 1.05, 0.2)), 0.1 * (bump(t, 0.6, 0.25) - bump(t, 1.05, 0.25)), 0.05 * (bump(t, 0.6, 0.2) + bump(t, 1.05, 0.2)) end },
	-- Greenhalgh: knock, knock, and after a while the one that settles it
	{ len = 4.4, cues = { { 0.6, "knock_wood", 1.0, 0.8 }, { 1.2, "knock_wood", 1.0, 0.8 }, { 2.6, "knock_wood", 0.82, 1.0 } },
		pose = function(t) local s = 0 for j, a in { 0.6, 1.2, 2.6 } do local w = if j == 3 then 0.75 else 0.5 s += (if t < a then -0.35 * bump(t, a - w * 0.55, w * 0.55) else 0.62 * exp(-(t - a) * 8) * sin((t - a) * 17)) * (if j == 3 then 1.5 else 1) end return 0, 0, s, 0 end },
	-- Carraway: down the lane with the barrow, and everybody puts a shawl on
	{ len = 5.0, cues = { { 0.35, "bell_counter", 0.8, 0.7 }, { 0.95, "bell_counter", 0.84, 0.7 }, { 1.55, "bell_counter", 0.8, 0.7 }, { 2.15, "bell_counter", 0.84, 0.6 }, { 2.75, "bell_counter", 0.8, 0.4 } },
		pose = function(t) return 0, 0.15 * sin(t * 2), 0.62 * sin((t - 0.05) * 2 * pi / 1.2) * ss(0, 0.35, t) * exp(-max(0, t - 2.6) * 1.5), 0 end },
	-- Vane: a key with no lock turns all the same, and something, somewhere, opens
	{ len = 4.8, cues = { { 0.9, "ui_tick", 0.6, 0.7 }, { 1.5, "box_open", 0.8, 0.5 }, { 2.6, "door_open", 0.7, 0.25 } },
		pose = function(t) return 0, pi / 2 * (ss(0.4, 0.9, t) + ss(1.1, 1.5, t)) * (1 - ss(3.6, 4.7, t)), 0.03 * (ring(t, 0.9, 7, 6) + ring(t, 1.5, 7, 6)), 0.04 * ss(0.1, 0.4, t) * (1 - ss(1.5, 1.8, t)) end },
	-- Quince: the nephew is called in, comes, is scratched behind the ear, and goes
	{ len = 5.0, cues = { { 0.5, "unicorn_chime", 1.7, 0.35 }, { 1.1, "cat_meow", 1.05, 0.5 }, { 2.0, "cat_purr", 1.0, 0.5 }, { 4.0, "unicorn_chime", 1.9, 0.25 } },
		pose = function(t) return 0.12 * sin(t * 9) * ss(1.9, 2.2, t) * (1 - ss(3.6, 3.9, t)), 0.25 * sin(t * 1.6), 0.3 * ring(t, 0.5, 3.4, 2.4) + 0.22 * ring(t, 4, 4, 3.5), 0.06 * ss(1.9, 2.4, t) * (1 - ss(3.6, 3.9, t)) end },
	-- Farthing: nine pennies, counted
	{ len = 4.6, cues = (function() local l = {} for k = 1, 9 do l[k] = { 0.3 + k * 0.32, "coin", 0.92 + k * 0.03, 0.5 } end return l end)(),
		pose = function(t) local s = 0 for k = 1, 9 do s += bump(t, 0.3 + k * 0.32, 0.12) end return 0.05 * s, 0.9 * sin(t * 1.3) * ss(0.2, 1, t), 0.06 * s, 0 end },
	-- Thole: the left glove waves. Nobody has found the right one
	{ len = 4.4, cues = { { 0.5, "step_carpet", 1.7, 0.5 } },
		pose = function(t) return -0.1 * ss(0.2, 0.6, t), 0, 0.5 * sin((t - 0.4) * 2 * pi * 1.15) * ss(0.3, 0.7, t) * (1 - ss(2.9, 3.6, t)), 0 end },
	-- Wick: the half-carved wand turns as it turned in her hand, and is very nearly finished
	{ len = 6.4, cues = { { 0.6, "carve", 1.25, 0.5 }, { 1.5, "carve", 1.3, 0.5 }, { 2.4, "carve", 1.35, 0.5 }, { 3.3, "carve", 1.4, 0.4 }, { 4.5, "sparkle", 0.8, 0.5 } },
		pose = function(t) local n = 0 for _, a in { 0.6, 1.5, 2.4, 3.3 } do n += bump(t, a, 0.3) end return 0.1 * n, 2 * pi * ss(0.2, 4.3, t), 0.04 * sin(t * 3), 0.12 * bump(t, 4.7, 1.2) end },
}
function Echo.pose(i: number, t: number)
	local e = Echo.LIST[i]
	if t <= 0 or t >= e.len then return 0, 0, 0, 0 end
	local nod, turn, sway, lift = e.pose(t)
	local k = ss(0, 0.15, t) * (1 - ss(e.len - 0.5, e.len, t))
	local full = 2 * pi -- a whole turn is home already: only what is left over is eased away
	turn = turn - full * math.floor(turn / full + 0.5)
	return nod * k, turn * k, sway * k, lift * k
end
return Echo
