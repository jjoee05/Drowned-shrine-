--!strict
-- What a wand does when it is tested on the maker's board (pure data, no Roblox globals). Owner: away team (shop look). Used by client/WandInspect.luau.
-- WandPower.of(wand, Items) → style = { id, color, color2 (hex), power 0..1 (from grade), wild 0..1 (temper, and whether the core was taken),
--   sounds = {{name, vol, pitch}}, emit = {{tex="spark"|"smoke"|"fire", size, life={a,b}, speed={a,b}, spread, accel={x,y,z}, burst, rate, glow, lit, grow, along, color?, color2?, fade?, drag?, spin?}},
--   arcs = n lightning jumps?, ring = floor pulse?, dim = lamp level while it lasts, flicker, lampLean (degrees the lamp turns toward (+) or away (-)), bob, spin,
--   move = { hop, hopRate, shiver, turn, float } how the curios on the bench answer }
-- The family comes from the core; the wood tints it; grade decides whether it is a cough or a marvel. Add a row to FAMILY for a new core.
local WandPower = {}
type Style = { [string]: any }
local function mix(a: string, b: string, k: number): string
	local function ch(s: string, i: number): number return tonumber(string.sub(s, i, i + 1), 16) or 0 end
	local out = "#"
	for i = 2, 6, 2 do out ..= string.format("%02x", math.floor(ch(a, i) + (ch(b, i) - ch(a, i)) * k + 0.5)) end
	return out
end
WandPower.mix = mix
local FAMILY: { [string]: Style } = {
	plain = { color = "#d8c8a8", color2 = "#a08460", dim = 0.8, flicker = 0.2, bob = 3, spin = 0, sounds = { { "flick_1", 0.4, 0.8 } }, move = { shiver = 0.01 },
		emit = { { tex = "smoke", size = 0.3, life = { 0.8, 1.4 }, speed = { 0.3, 1 }, spread = 40, accel = { 0, 1, 0 }, burst = 5, glow = 0, lit = 1, grow = true, fade = { { 0, 0.6 }, { 1, 1 } } },
			{ tex = "spark", size = 0.05, life = { 0.3, 0.6 }, speed = { 1, 3 }, spread = 60, accel = { 0, -6, 0 }, burst = 8 } } },
	owl = { color = "#efe6cf", color2 = "#9fb4d8", dim = 0.4, flicker = 0.3, bob = 2.2, spin = 0.5, lampLean = 3, sounds = { { "owl_1", 0.5, 1 }, { "dragon_wing_2", 0.25, 1.6 } }, move = { float = 0.06, turn = 0.25, shiver = 0.015 },
		emit = { { tex = "smoke", size = 0.22, life = { 2.2, 3.4 }, speed = { 0.4, 1.2 }, spread = 70, accel = { 0.5, 0.7, 0.3 }, burst = 10, rate = 5, glow = 0.3, lit = 0.6, grow = true, fade = { { 0, 0.75 }, { 0.5, 0.85 }, { 1, 1 } }, spin = 90 },
			{ tex = "spark", size = 0.05, life = { 1.6, 2.8 }, speed = { 0.3, 1 }, spread = 180, accel = { 0, 0.5, 0 }, burst = 14, rate = 8, drag = 0.4 } } },
	troll = { color = "#a9c46a", color2 = "#e0b060", dim = 0.5, flicker = 0.5, bob = 6, spin = 0, ring = true, lampLean = -4, sounds = { { "troll_voice_2", 0.4, 0.9 }, { "hit_2", 0.5, 0.6 } }, move = { hop = 0.11, hopRate = 6.5, shiver = 0.03 },
		emit = { { tex = "smoke", size = 0.4, life = { 0.9, 1.6 }, speed = { 1.5, 3.5 }, spread = 85, accel = { 0, -1, 0 }, burst = 12, glow = 0, lit = 1, grow = true, color = "#6f6a4a", fade = { { 0, 0.5 }, { 1, 1 } } },
			{ tex = "spark", size = 0.07, life = { 0.6, 1.1 }, speed = { 2, 5 }, spread = 80, accel = { 0, -9, 0 }, burst = 26 } } },
	moon = { color = "#f4f7ff", color2 = "#bcd0ff", dim = 0.3, flicker = 0.15, bob = 1.6, spin = 0.25, lampLean = 5, sounds = { { "bell_counter_2", 0.3, 1.9 }, { "hoof_2", 0.2, 1.5 } }, move = { float = 0.1, turn = 0.15 },
		emit = { { tex = "spark", size = 0.06, life = { 2.4, 4 }, speed = { 0.3, 0.9 }, spread = 180, accel = { 0, 0.6, 0 }, burst = 40, rate = 22, drag = 0.2, spin = 20 },
			{ tex = "spark", size = 0.3, life = { 0.5, 0.8 }, speed = { 0, 0.1 }, spread = 0, burst = 2, rate = 2, glow = 1, fade = { { 0, 0.6 }, { 1, 1 } }, grow = true } } },
	wound = { color = "#ffeef4", color2 = "#c2446e", dim = 0.2, flicker = 1.2, bob = 9, spin = 0.2, lampLean = -7, sounds = { { "bell_counter_2", 0.3, 1.5 }, { "crack_2", 0.5, 1.2 }, { "wight_screech_1", 0.12, 1.8 } }, move = { float = 0.05, shiver = 0.05, turn = 0.1 },
		emit = { { tex = "spark", size = 0.07, life = { 0.8, 1.8 }, speed = { 1, 4 }, spread = 180, accel = { 0, 0.4, 0 }, burst = 46, rate = 26, drag = 1, spin = 200 },
			{ tex = "spark", size = 0.12, life = { 0.2, 0.4 }, speed = { 4, 8 }, spread = 180, burst = 10, color = "#c2446e", color2 = "#5a1030" } } },
	deep = { color = "#7fe0d0", color2 = "#2c6f8f", dim = 0.3, flicker = 0.6, bob = 2.6, spin = 0, ring = true, lampLean = -6, sounds = { { "serpent_hiss_1", 0.45, 1 }, { "drip_2", 0.5, 0.8 }, { "step_water_2", 0.3, 0.7 } }, move = { turn = 0.3, shiver = 0.02, float = 0.02 },
		emit = { { tex = "smoke", size = 0.7, life = { 2.5, 4 }, speed = { 0.2, 0.8 }, spread = 90, burst = 9, rate = 6, glow = 0.25, lit = 0.5, grow = true, along = true, fade = { { 0, 0.8 }, { 0.5, 0.86 }, { 1, 1 } }, spin = 15 },
			{ tex = "spark", size = 0.05, life = { 0.7, 1.3 }, speed = { 1, 3 }, spread = 50, accel = { 0, -8, 0 }, burst = 24, rate = 10 } } },
	ember = { color = "#ffb04a", color2 = "#ff5a2a", dim = 0.5, flicker = 0.8, bob = 3.5, spin = 0.3, lampLean = 8, sounds = { { "phoenix_cry_1", 0.4, 1 }, { "reveal_good", 0.3, 1 } }, move = { float = 0.04, shiver = 0.015, turn = 0.1 },
		emit = { { tex = "spark", size = 0.06, life = { 1.4, 2.6 }, speed = { 0.6, 2 }, spread = 40, accel = { 0, 2.2, 0 }, burst = 30, rate = 26, drag = 0.3, along = true },
			{ tex = "fire", size = 0.3, life = { 0.5, 0.9 }, speed = { 0.6, 1.4 }, spread = 12, accel = { 0, 1.5, 0 }, burst = 6, rate = 14, glow = 1 } } },
	cinder = { color = "#ff7a2a", color2 = "#d43a1c", dim = 0.35, flicker = 1.3, bob = 7, spin = 0, lampLean = -9, sounds = { { "dragon_roar_1", 0.35, 1.35 }, { "explode_2", 0.3, 0.7 } }, move = { shiver = 0.06, hop = 0.035, hopRate = 11 },
		emit = { { tex = "fire", size = 0.34, life = { 0.4, 0.8 }, speed = { 0.8, 2.2 }, spread = 25, accel = { 0, 2.5, 0 }, burst = 16, rate = 46, glow = 1, along = true },
			{ tex = "spark", size = 0.06, life = { 0.6, 1.4 }, speed = { 3, 9 }, spread = 180, accel = { 0, -5, 0 }, burst = 44, rate = 12 },
			{ tex = "smoke", size = 0.5, life = { 1.5, 2.6 }, speed = { 0.5, 1.4 }, spread = 30, accel = { 0, 1.2, 0 }, burst = 4, rate = 5, glow = 0, lit = 1, grow = true, color = "#2a2420", color2 = "#4a403a", fade = { { 0, 0.55 }, { 1, 1 } } } } },
	tempest = { color = "#d6e8ff", color2 = "#4c7bd9", dim = 0.15, flicker = 1.8, bob = 12, spin = 0, arcs = 4, lampLean = -5, sounds = { { "thunder_1", 0.5, 1.2 }, { "crack_1", 0.5, 1.4 } }, move = { shiver = 0.08, float = 0.045 },
		emit = { { tex = "spark", size = 0.08, life = { 0.15, 0.4 }, speed = { 5, 12 }, spread = 180, burst = 40, rate = 30, drag = 3, spin = 400 },
			{ tex = "spark", size = 0.04, life = { 1.5, 2.5 }, speed = { 0.2, 0.6 }, spread = 180, accel = { 0, 0.4, 0 }, burst = 10, rate = 12, along = true } } },
	pale = { color = "#e4f6ea", color2 = "#8fb3a0", dim = 0.04, flicker = 0.05, bob = 0.8, spin = 0, lampLean = 0, sounds = { { "tree_groan_2", 0.2, 0.5 }, { "drip_1", 0.4, 0.5 } }, move = { turn = -0.12, float = 0.015 },
		emit = { { tex = "smoke", size = 0.8, life = { 3, 5 }, speed = { 0.1, 0.4 }, spread = 180, burst = 6, rate = 4, glow = 0.5, lit = 0, grow = true, along = true, fade = { { 0, 0.86 }, { 0.5, 0.9 }, { 1, 1 } }, spin = 8 },
			{ tex = "spark", size = 0.035, life = { 3, 5 }, speed = { 0.05, 0.3 }, spread = 180, accel = { 0, -0.25, 0 }, burst = 30, rate = 14, drag = 0 } } },
}
WandPower.FAMILY = FAMILY
local CORE: { [string]: string } = { none = "plain", feather = "owl", whisker = "troll", whisker_given = "troll", unicorn_given = "moon", unicorn_taken = "wound", serpent = "deep", phoenix = "ember",
	dragon_cinder = "cinder", dragon_cinder_given = "cinder", dragon_tempest = "tempest", dragon_tempest_given = "tempest", dragon_pale = "pale", dragon_pale_given = "pale" }
WandPower.CORE = CORE
function WandPower.of(wand: any, Items: any): Style
	local fam = CORE[wand.core or "none"] or "plain"
	local f = FAMILY[fam]
	local s: Style = table.clone(f)
	s.id = fam
	local mats = Items and Items.materials or {}
	local core, wood = mats[wand.core or "none"], mats[wand.wood or "twig"]
	local grade = type(wand.grade) == "number" and wand.grade or 40
	s.power = math.clamp((grade - 8) / 84, 0, 1)
	local given = wand.given == true or (core ~= nil and core.given == true)
	local taken = core ~= nil and core.taken == true and not given
	local temper = type(wand.temper) == "number" and wand.temper or 0
	s.wild = math.clamp(0.45 + temper * 0.4 + (taken and 0.25 or 0) - (given and 0.2 or 0), 0, 1)
	if core and type(core.color) == "string" and fam ~= "plain" then s.color = mix(f.color, core.color, 0.35) end
	if wood and type(wood.color) == "string" then s.color2 = mix(f.color2, wood.color, fam == "plain" and 0.7 or 0.25) end
	if given and fam ~= "moon" then
		-- a core that was offered behaves: warmer, steadier, and the lamp leans in to look
		s.color2 = mix(s.color2, "#ffe2b0", 0.35)
		s.flicker = f.flicker * 0.5
		s.lampLean = math.abs(f.lampLean or 4)
	end
	return s
end
return WandPower
