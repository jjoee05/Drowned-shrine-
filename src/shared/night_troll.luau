--!nonstrict
-- The Bridge Troll: the numbers both sides need (pure). Owner: nights.
--   Troll.whirl(p) → { time = how long the whirlwind can be held, cap = how much it holds, power = what one thing does when it goes back }     p = NightWand.of(...)
--   Troll.KIND[kind] = { r = how near is a hit, hurt, model(s), scale, up = how high it is thrown, spin, weight = room it takes in the whirl, dmg = times power when it goes back }
--   Troll.at(from, to, up, k) → where a thrown thing is
local Troll = {}
Troll.KIND = {
	rock = { r = 4.6, hurt = 7, models = { "boulder_real_a", "boulder_real_b", "boulder_real_c" }, scale = 0.34, up = 9, spin = 3, weight = 1, dmg = 1 },
	barrel = { r = 4.6, hurt = 6, models = { "real_barrel" }, scale = 1.15, up = 7, spin = 5, weight = 1, dmg = 1 },
	jar = { r = 4, hurt = 2, models = { "night_jam" }, scale = 1.7, up = 11, spin = 7, weight = 0.5, dmg = 0.5 },
	sheep = { r = 4.4, hurt = 3, models = { "night_sheep" }, scale = 1, up = 13, spin = 1.6, weight = 1, dmg = 1.6 },
	lantern = { r = 4.2, hurt = 6, models = { "lantern_hang" }, scale = 1, up = 8, spin = 4, weight = 0.7, dmg = 1.3 },
	wheel = { r = 4.6, hurt = 7, models = { "cart_wheel_a" }, scale = 1.25, up = 3, spin = 9, weight = 1, dmg = 1.2 },
	plank = { r = 4, hurt = 5, models = { "bridge_plank" }, scale = 0.62, up = 6, spin = 8, weight = 0.6, dmg = 0.7 },
	margaret = { r = 11, hurt = 18, models = { "boulder_real_a" }, scale = 1.35, up = 0, spin = 0.7, weight = 0, dmg = 30 },
}
function Troll.whirl(p)
	return {
		color = p.color,
		time = 1.9 + 1.3 * p.force + (if p.neat then 0.35 else 0) + (if p.trick == "deep" then 0.5 else 0),
		cap = 3 + math.floor(4 * p.force + 0.5) + (if p.trick == "light" then 3 else 0) + (if p.wide > 0 then 1 else 0),
		power = 1 + 0.55 * p.force + (if p.trick == "burn" then 0.35 else 0),
		reach = 8 + (if p.wide > 0 then 2.5 else 0),
		again = p.trick == "shake" or p.trick == "jump", -- it bounces off his nose and hits him again
	}
end
function Troll.at(from, to, up, k) return from:Lerp(to, k) + Vector3.new(0, 4 * up * k * (1 - k), 0) end
return Troll
