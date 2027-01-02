--!nonstrict
-- WHAT A WAND DOES TO THE HAND THAT HOLDS IT (pure). Owner: hands. WandArts says what it does to others, FightSounds what it sounds like; this is the kick, the arm and the motors of the pad.
-- Every core has its own: a feather hardly stirs, slag throws your arm back, a storm comes in three stabs, water sways. Two things come on top, and both are made at the bench:
--   the WOOD: a slow, heavy wand sits heavier in the hand          the GRADE: a badly made one jumps aside, a masterpiece goes straight back and straight home
--   Feel.cast(element, { charge, beat, perfect, rate, grade }, rnd) → { pitch, yaw, roll, back, fov, arm, pulses }     degrees, studs, degrees, speed of the arm, { { low, high, seconds, after } }
--   Feel.hit(element, big) → { shake, secs, fov, push, pulses }     big 0.16 a light .. 1 a perfect heavy
--   Feel.hold(element, k, t) → { pitch, yaw, roll, low, high }      while it gathers, asked ten times a second
-- Aim is never touched: every kick comes home by itself (Camera.kick), and MAX is the most of each.
local Feel = {}
Feel.MAX = { light = 1.7, heavy = 5.5, yaw = 1.6, roll = 3, hold = 0.16 }
-- up, side, roll: of the kick of a light. back: the eye is pushed. arm: how fast the arm goes. low/high: what the motors do, as stabs. big: how much more a heavy is. hit: shake, push. hold: how it trembles { how much, how fast, low, high }
local E: { [string]: any } = {
	none = { up = 1, side = 0.5, roll = 0.7, back = 0, arm = 1, fov = 0.6, cast = { { 0.1, 0.35, 0.06, 0 } }, big = 2.4, hit = { 1, 1 }, land = { { 0.2, 0.35, 0.06, 0 } }, hold = { 0.5, 9, 0.05, 0.1 } },
	feather = { up = 0.45, side = 0.15, roll = -0.4, back = 0, arm = 1.24, fov = 0.3, cast = { { 0, 0.3, 0.035, 0 } }, big = 2.2, hit = { 0.55, 0.7 }, land = { { 0, 0.5, 0.035, 0 } }, hold = { 0.15, 14, 0, 0.08 } },
	whisker = { up = 1.25, side = 0.2, roll = 1, back = 0.16, arm = 0.88, fov = 1.1, cast = { { 0.5, 0.1, 0.13, 0 } }, big = 2.7, hit = { 1.6, 1.5 }, land = { { 0.8, 0.2, 0.14, 0 } }, hold = { 0.6, 4, 0.16, 0 } },
	unicorn_given = { up = 0.6, side = 0.1, roll = 0.2, back = 0, arm = 1.05, fov = 0.5, cast = { { 0.05, 0.25, 0.05, 0 }, { 0.05, 0.16, 0.08, 0.07 } }, big = 2.2, hit = { 0.5, 0.7 }, land = { { 0.1, 0.3, 0.1, 0 } }, hold = { 0.1, 3, 0.04, 0.06 } },
	unicorn_taken = { up = 1.15, side = 0.6, roll = 1.8, back = 0.04, arm = 1.08, fov = 0.9, cast = { { 0, 0.7, 0.03, 0 }, { 0.3, 0.1, 0.07, 0.05 } }, big = 3.1, hit = { 1.3, 1.2 }, land = { { 0.1, 0.9, 0.04, 0 }, { 0.6, 0.1, 0.1, 0.06 } }, hold = { 1, 11, 0.06, 0.2 } },
	serpent = { up = 0.35, side = 0.9, roll = 2, back = 0.05, arm = 0.94, fov = 0.5, cast = { { 0.14, 0.05, 0.1, 0 }, { 0.24, 0.05, 0.12, 0.08 } }, big = 2.1, hit = { 0.7, 1.1 }, land = { { 0.35, 0.08, 0.2, 0 } }, hold = { 0.8, 2, 0.12, 0.02 } },
	phoenix = { up = 0.95, side = 0.3, roll = 0.5, back = 0.03, arm = 1.06, fov = 1, cast = { { 0.1, 0.4, 0.05, 0 }, { 0.05, 0.25, 0.05, 0.06 }, { 0, 0.16, 0.05, 0.12 } }, big = 2.5, hit = { 0.9, 0.9 }, land = { { 0.2, 0.4, 0.06, 0 }, { 0.1, 0.25, 0.1, 0.08 } }, hold = { 0.5, 7, 0.05, 0.14 } },
	dragon_cinder = { up = 1.6, side = 0.3, roll = 0.8, back = 0.24, arm = 0.82, fov = 1.7, cast = { { 0.7, 0.15, 0.16, 0 }, { 0.3, 0, 0.12, 0.15 } }, big = 3.1, hit = { 1.9, 1.6 }, land = { { 1, 0.3, 0.16, 0 }, { 0.4, 0, 0.16, 0.16 } }, hold = { 0.9, 3, 0.22, 0 } },
	dragon_tempest = { up = 0.8, side = 0.9, roll = -1.4, back = 0, arm = 1.18, fov = 0.8, cast = { { 0, 0.6, 0.03, 0 }, { 0, 0.5, 0.03, 0.05 }, { 0, 0.4, 0.03, 0.1 } }, big = 2.7, hit = { 1.1, 0.9 }, land = { { 0.2, 0.9, 0.03, 0 }, { 0, 0.7, 0.03, 0.06 }, { 0, 0.5, 0.03, 0.12 } }, hold = { 0.9, 17, 0, 0.22 } },
	dragon_pale = { up = 0.3, side = 0, roll = 0, back = 0, arm = 1.3, fov = -0.7, cast = { { 0, 0.18, 0.03, 0 } }, big = 2.4, hit = { 1.2, 0.5 }, land = { { 0, 1, 0.03, 0 } }, hold = { 0.04, 1, 0, 0.05 } },
}
Feel.cores = E
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
local function of(element) return E[element or "none"] or E.none end
local function pulses(list, by, longer)
	local r = {}
	for i, p in list do r[i] = { clamp(p[1] * by, 0, 1), clamp(p[2] * by, 0, 1), p[3] * longer, p[4] * (0.6 + 0.4 * longer) } end
	return r
end
function Feel.cast(element, o, rnd: (() -> number)?)
	local e, r = of(element), rnd or math.random
	local heavy = (o.charge or 0) > 0
	local w = if heavy then o.charge else ((o.beat or 1) - 1) * 0.18 -- the third in time is half a heavy
	local weight = clamp(2.3 / (o.rate or 2.3), 0.85, 1.25)
	local rough = 1.5 - 1.2 * clamp((o.grade or 30) / 100, 0, 1)
	local m = weight * (1 + w * (e.big - 1))
	local cap = if heavy then Feel.MAX.heavy else Feel.MAX.light * 1.4
	local side = if r() < 0.5 then -1 else 1
	local p = if o.perfect then 0.7 else 1 -- a perfect release: all of it goes forward, hardly any comes back
	return {
		pitch = clamp(e.up * m * p, 0, cap),
		yaw = clamp(side * (e.side * 0.6 + rough * 0.35 * r()) * m * p, -Feel.MAX.yaw, Feel.MAX.yaw),
		roll = clamp((e.roll + side * rough * 0.4 * r()) * m * p, -Feel.MAX.roll, Feel.MAX.roll),
		back = e.back * m,
		fov = e.fov * m,
		arm = clamp(e.arm * (1.08 - 0.08 * weight) * (if heavy then 1 - 0.06 * (e.big - 2) else 1), 0.78, 1.35),
		pulses = pulses(e.cast, if heavy then 1 + 0.9 * w else 1 + w, if heavy then 1.3 + 0.7 * w else 1),
	}
end
function Feel.hit(element, big: number)
	local e = of(element)
	return {
		shake = (0.1 + 0.16 * big) * e.hit[1], secs = 0.13 + 0.05 * e.hit[1], fov = -1.5 * big * clamp(e.hit[1], 0.6, 1.5),
		push = clamp(e.hit[2], 0.6, 1.6),
		pulses = pulses(e.land, 0.5 + 0.6 * big, 0.8 + 0.5 * big),
	}
end
function Feel.hold(element, k: number, t: number)
	local h = of(element).hold
	local a = Feel.MAX.hold * h[1] * k * k
	local s = t * h[2]
	return { pitch = a * math.sin(s * 2.1), yaw = a * math.sin(s * 1.7 + 1), roll = a * 2 * math.sin(s * 1.3 + 2), low = h[3] * k, high = h[4] * k }
end
return Feel
