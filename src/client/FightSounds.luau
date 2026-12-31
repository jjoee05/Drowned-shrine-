--!nonstrict
-- What each core sounds like when it leaves and when it lands. Owner: hands. Every blow is two sounds: the THUD, which is the weight, and the VOICE, which is the core. Names from Shared/gen/Sounds, nothing new to upload.
--   Sounds.cast(element, k, pitch, perfect)     Sounds.hit(element, at, k, perfect)     k = 0 a light .. 1 a full heavy
local Me = require("./Feel/Me")
local S = {}
local V: { [string]: any } = { -- cast: { name, volume, pitch }; hit the same
	none = { cast = { "cast", 1, 1.05 }, hit = { "wood_crack", 0.35, 1.5 } },
	feather = { cast = { "bolt_pass", 1, 1.3 }, hit = { "bolt_hit", 0.7, 1.35 } },
	whisker = { cast = { "cast_power", 0.6, 0.8 }, hit = { "bench_thump", 1, 0.8 } },
	unicorn_given = { cast = { "cast_care", 0.45, 1.25 }, hit = { "unicorn_chime", 0.3, 1.2 } },
	unicorn_taken = { cast = { "cast_hushed", 0.4, 1.3 }, hit = { "ward_break", 0.45, 1.3 } },
	serpent = { cast = { "splash", 0.6, 1.3 }, hit = { "splash", 1, 0.95 } },
	phoenix = { cast = { "cast_fire", 0.6, 1.25 }, hit = { "match_light", 1, 0.8 } },
	dragon_cinder = { cast = { "cast_fire", 0.8, 0.85 }, hit = { "forge_bloom", 0.7, 0.9 } },
	dragon_tempest = { cast = { "cast_storm", 0.55, 1.3 }, hit = { "bolt_hit", 1, 0.85 } },
	dragon_pale = { cast = { "cast_precision", 0.45, 1.3 }, hit = { "hit_stone", 0.8, 1.35 } },
}
local BIG = { phoenix = { "dragon_breath", 0.35, 1.5 }, dragon_cinder = { "explode", 0.55, 0.9 }, dragon_tempest = { "thunder", 0.55, 1.35 }, serpent = { "serpent_move", 0.7, 1.1 }, whisker = { "slam", 0.9, 0.8 }, feather = { "birds_scatter", 0.35, 1.3 } }
S.voices, S.big = V, BIG
local function say(q, at, vol, pitch) Me.sound(q[1], at, { vol = q[2] * vol, pitch = q[3] * pitch }) end
function S.cast(element, k, pitch, perfect)
	local v = V[element] or V.none
	if k > 0 then Me.sound("cast_big", nil, { vol = 0.5 + 0.4 * k, pitch = if perfect then 1.08 else 0.95 }) else Me.sound("cast", nil, { vol = 0.75, pitch = pitch or 1 }) end
	say(v.cast, nil, 0.7 + 0.5 * k, (pitch or 1) * (1 - 0.12 * k))
	if perfect then Me.sound("bell_silver", nil, { vol = 0.35, pitch = 1.6 }) end
end
function S.hit(element, at, k, perfect)
	Me.sound("hit", at, { vol = 0.55 + 0.45 * k, pitch = 1.15 - 0.4 * k }) -- the thud
	say((V[element] or V.none).hit, at, 0.8 + 0.3 * k, 1.04 - 0.14 * k)
	if k > 0.3 then
		Me.sound("slam", at, { vol = 0.25 + 0.4 * k, pitch = 1.1 - 0.25 * k })
		if BIG[element] then say(BIG[element], at, k, 1) end
	end
	if perfect then Me.sound("hit_weak", at, { vol = 0.8, pitch = 0.9 }) end
end
return S
