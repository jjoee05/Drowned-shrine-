--!strict
-- COMIC WAND MISMATCHES (pure). Owner: writer. What happens when the test flick goes wrong.
-- Wrong.list = { {id, aff? (the wand is too strong in this affinity), any?=true (fits every wand), text (what happens), say (customer's line), fx (FX name), sound (Sounds region), size 1..3 (how bad)} }
-- Wrong.pick(rng, wand?, badness 0..1) -> entry
local Util = require("./Util")
local Wrong = {}
Wrong.list = {
	{ id = "hat", aff = "nature", text = "Their hat takes root and flowers.", say = "It's never looked better, and I hate that.", fx = "leafburst", sound = "wand_nature", size = 1 },
	{ id = "duck", any = true, text = "A duck arrives. It seems to have been expecting this.", say = "Is the duck included?", fx = "feathers", sound = "wand_pop", size = 1 },
} :: { any }
function Wrong.pick(rng: any, wand: any?, badness: number?): any
	local top, best = nil, -1
	for k, v in (wand and wand.aff) or {} do if v > best then top, best = k, v end end
	local want = 1 + math.floor((badness or 0.5) * 2.99)
	local good, ok = {}, {}
	for _, w in Wrong.list do
		if w.any or w.aff == top then
			table.insert(ok, w)
			if math.abs(w.size - want) <= 1 then table.insert(good, w) end
		end
	end
	return Util.pick(rng, if #good > 0 then good elseif #ok > 0 then ok else Wrong.list)
end
return Wrong
