--!nocheck
-- the wands every night test plays with: what somebody has made by night one, two, and much later. Owner: night
local function w(id, name, wood, core, grade, temper, aff)
	local a = { care = 0, power = 0, precision = 0, luck = 0, nature = 0, mischief = 0 }
	for k, v in aff do a[k] = v end
	return { id = id, name = name, wood = wood, core = core, rune = "none", grade = grade, temper = temper, aff = a }
end
return {
	twig = w("a", "Street Twig", "twig", "none", 14, 0.1, { nature = 0.4, mischief = 0.3 }),
	ash = w("b", "Ash wand", "ash", "feather", 36, -0.1, { care = 0.66, precision = 0.87, luck = 0.36 }),
	oak = w("c", "Oak wand", "oak", "none", 44, 0.2, { power = 1.5, nature = 0.25 }),
	whisker = w("e", "Troll wand", "willow", "whisker_given", 55, 0, { care = 0.7, luck = 0.6, power = 0.45, mischief = 0.25 }),
	serpent = w("f", "Deep wand", "yew", "serpent", 74, 0.3, { power = 0.6, precision = 0.9, mischief = 0.6 }),
	cinder = w("d", "Late wand", "emberwood", "dragon_cinder", 90, 0.9, { care = 0.6, power = 2.4, precision = 0.1, luck = 0.5 }),
	tempest = w("g", "Storm wand", "stormpine", "dragon_tempest_given", 88, 0.2, { luck = 1.2, power = 1.2 }),
}
