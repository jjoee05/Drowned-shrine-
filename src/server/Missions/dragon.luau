--!nonstrict
-- 7 THE DRAGON HUNT, over three nights kept in flags.dragonHunt = { stage 1..3, type, signs = {id = true}, learned = {id = true}, plate 0..1, lost, met = {type = "given"|"taken"} }.  Owner: dragon.
--   night 1 track (_dragon_track)   night 2 study it asleep (_dragon_study)   night 3 counter-wand, fight, choice (_dragon_fight)      texts and type data: _dragon_lines
-- Nights 1 and 2 return success = false with result.progress = "track" | "study": the dragon is only done when it is done.
-- Cues: dr_type dr_sign dr_prints dr_over dr_lair dr_stir dr_freeze dr_stones dr_stone dr_ear · dr_things dr_thing dr_lane dr_lanes_out dr_strike dr_gust dr_breath · dr_bal dr_bal_me dr_bal_k dr_bolt dr_bolt_end · dr_holds dr_ride_me dr_ride dr_buck dr_strike_hit · dr_plate dr_end
-- Inputs: stone {d} · crank {} · loose {d} · letgo {} · climb {} · grip {on}
local Kit = require("./_kit")
local D = require("./_dragon_lines")
local nights = { require("./_dragon_track"), require("./_dragon_study"), require("./_dragon_fight") }
local function open(M)
	local old = M.flags.dragonHunt
	local hunt = if type(old) == "table" then table.clone(old) else {}
	hunt.met = table.clone(hunt.met or {})
	if not hunt.type or not D.kind[hunt.type] then -- a kind we have not met yet, if there is one
		local new = {}
		for _, k in D.types do if not hunt.met[k] then table.insert(new, k) end end
		hunt.type = M:pick(if #new > 0 then new else D.types)
	end
	hunt.stage = math.clamp(hunt.stage or 1, 1, 3)
	hunt.signs, hunt.learned, hunt.lost, hunt.plate = table.clone(hunt.signs or {}), table.clone(hunt.learned or {}), hunt.lost or 0, hunt.plate or 1
	M.data.hunt = hunt
	return hunt
end
local function save(M) M:flag("dragonHunt", M.data.hunt) end
local function play(M)
	local hunt = open(M)
	local d = M.data
	d.K, d.save, d.stage = D.kind[hunt.type], function() save(M) end, hunt.stage
	d.mercy = math.min(3, hunt.lost)
	M:flag("dragonType", hunt.type)
	save(M)
	M:keep("dr_type", { type = hunt.type, stage = hunt.stage, color = d.K.color })
	return nights[hunt.stage].play(M, hunt)
end
local function finish(M, why)
	local d = M.data
	local hunt = d.hunt
	if not hunt then return { success = false, materials = {} } end
	return nights[d.stage].finish(M, hunt, why)
end
return Kit.mission({ id = "dragon", area = "Area_mountain", minutes = 10, play = play, finish = finish })
