--!nonstrict
-- Everything a wand is, as pure maths. Owner: core. Used by the server (truth) and by the client (design preview).
-- design = {wood, core, rune, pattern} (wands from before patterns: {wood, core, rune, handle, length}); scores = {carve, core, bind, flick} each 0..1
local Items = require("./Items")
local WandMath = {}
local AFF = Items.affs
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
WandMath.minLength, WandMath.maxLength = 8, 15
WandMath.weights = { carve = 0.27, core = 0.27, bind = 0.23, flick = 0.23 }
-- the character of a design before anybody touches it with a knife
function WandMath.preview(d)
	local wood, core = Items.materials[d.wood], Items.materials[d.core or "none"]
	local rune, handle = Items.rune[d.rune or "none"], Items.handle[d.handle or "bare"]
	local pat = Items.pattern[d.pattern]
	if pat then handle = { aff = pat.aff, temper = pat.temper, grade = pat.finish } end -- the shape brings its own grip and length
	local len = clamp(if pat then pat.len else tonumber(d.length) or 11, WandMath.minLength, WandMath.maxLength)
	local t = (len - 11.5) / 3.5
	local a = {}
	for _, k in AFF do a[k] = wood.aff[k] + core.aff[k] * 1.05 + rune.aff[k] + handle.aff[k] end
	a.power = math.max(0, a.power + 0.18 * t)
	a.precision = math.max(0, a.precision - 0.18 * t)
	local temper = clamp(wood.temper * 0.5 + core.temper * 0.75 + rune.temper + handle.temper, -1, 1)
	local cap = 26 + 40 * wood.q + 34 * core.q + handle.grade -- best grade this design can reach (before the co-op bonus)
	return { aff = a, temper = temper, maxGrade = math.floor(math.min(cap, 98)), length = len }
end
function WandMath.tier(grade: number): string
	if grade < 20 then return "Dud" elseif grade < 40 then return "Poor" elseif grade < 60 then return "Decent"
	elseif grade < 78 then return "Fine" elseif grade < 92 then return "Superb" end
	return "Masterpiece"
end
function WandMath.skill(scores): number
	local s = 0
	for k, w in WandMath.weights do s += w * clamp(tonumber(scores[k]) or 0, 0, 1) end
	return s
end
function WandMath.lengthText(l: number): string
	local q = math.floor(l * 4 + 0.5)
	local w, f = q // 4, q % 4
	return w .. ({ [0] = "", "\u{00BC}", "\u{00BD}", "\u{00BE}" })[f] .. " inches"
end
function WandMath.strongest(aff): (string, number)
	local bk, bv = "care", -1
	for _, k in AFF do
		if (aff[k] or 0) > bv then bk, bv = k, aff[k] or 0 end
	end
	return bk, bv
end
local serial = 0
-- {wood,core,rune,pattern | handle,length,scores,maker,coop=n crafters|bool,id?,roll=0..1?} → Wand
function WandMath.make(o)
	local p = WandMath.preview(o)
	local wood, core, handle, rune = Items.materials[o.wood], Items.materials[o.core or "none"], Items.handle[o.handle or "bare"], Items.rune[o.rune or "none"]
	local pat = Items.pattern[o.pattern]
	if pat then handle = Items.handle[pat.grip] end
	local skill = WandMath.skill(o.scores)
	local hands = if type(o.coop) == "number" then o.coop elseif o.coop then 2 else 1
	local bonus = if hands > 1 then (2 + 2 * hands) * clamp((skill - 0.35) / 0.4, 0, 1) else 0
	local grade = clamp(p.maxGrade * (0.3 + 0.7 * skill ^ 0.9) + bonus, 1, 100)
	grade = math.floor(grade * 10 + 0.5) / 10
	serial += 1
	local roll = o.roll or (serial * 0.618) % 1
	local words = if p.temper > 0.45 then Items.nameWords.wild elseif p.temper < -0.45 then Items.nameWords.gentle else Items.nameWords[(WandMath.strongest(p.aff))]
	local word = words[math.floor(roll * #words) + 1] or words[1]
	local short = string.match(wood.name, "%a+$") or wood.name
	local wand = {
		id = o.id or ("w" .. serial), name = `The {word} {if pat then pat.noun else string.upper(string.sub(short, 1, 1)) .. string.sub(short, 2)}`, pattern = pat and pat.id,
		wood = wood.id, core = core.id, rune = rune.id, handle = handle.id, length = p.length,
		grade = grade, tier = WandMath.tier(grade), temper = p.temper, aff = p.aff, value = 0, power = 0,
		given = core.given == true, history = "", maker = o.maker or "?",
	}
	wand.history = `{wood.name}, {string.lower(core.name)}, {WandMath.lengthText(p.length)}`
	wand.value = WandMath.value(wand)
	wand.power = WandMath.combat(wand).dmg
	return wand
end
-- two wands on one shelf never have the same name: another word of the same temper, and if those are all taken, "The Other Stout Balance" (front, 2 Jan: three of them were sold in one day)
function WandMath.christen(wand: any, taken: { [string]: boolean }): string
	if not taken[wand.name] then return wand.name end
	for _, words in Items.nameWords do
		for _, w in words do
			local noun = string.match(wand.name, "^The " .. string.gsub(w, "%-", "%%-") .. " (.+)$")
			if noun then
				for _, x in words do if not taken[`The {x} {noun}`] then wand.name = `The {x} {noun}` return wand.name end end
				for _, n in { "Other", "Third", "Fourth", "Fifth" } do if not taken[`The {n} {w} {noun}`] then wand.name = `The {n} {w} {noun}` return wand.name end end
				return wand.name
			end
		end
	end
	return wand.name
end
-- honest worth in coins
function WandMath.value(wand): number return math.floor(3.2 * math.exp(wand.grade / 20.5) + 0.5) end
-- what an ordinary customer thinks it is worth: a good name helps (rep 0..100)
function WandMath.price(wand, rep: number?): number
	return math.max(1, math.floor(WandMath.value(wand) * (0.85 + 0.3 * clamp(rep or 50, 0, 100) / 100) + 0.5))
end
-- want = {aff={care=..}, temper=-1..1?}. → 0..1, reasons {{code, aff?, good, text}} strongest first
function WandMath.match(wand, want): (number, { any })
	local dot, a2, b2 = 0, 0, 0
	for _, k in AFF do
		local a, b = wand.aff[k] or 0, (want.aff or {})[k] or 0
		dot += a * b
		a2 += a * a
		b2 += b * b
	end
	if b2 <= 0 then return 0.8, { { code = "easy", good = true, text = "They would have been happy with anything." } } end
	local cos = if a2 > 0 then dot / math.sqrt(a2 * b2) else 0
	local m = clamp((cos - 0.4) / 0.5, 0, 1)
	local reasons = {}
	local la, lb = math.max(math.sqrt(a2), 0.01), math.sqrt(b2)
	local worst, worstK, extra, extraK = 0.18, nil, 0.3, nil
	local best, bestK = 0.3, nil
	for _, k in AFF do
		local a, b = (wand.aff[k] or 0) / la, ((want.aff or {})[k] or 0) / lb
		if b - a > worst then worst, worstK = b - a, k end
		if a - b > extra then extra, extraK = a - b, k end
		if math.min(a, b) > best then best, bestK = math.min(a, b), k end
	end
	if bestK then table.insert(reasons, { code = "has_" .. bestK, aff = bestK, good = true, text = `Plenty of {bestK}` }) end
	if worstK then table.insert(reasons, { code = "lacks_" .. worstK, aff = worstK, good = false, text = `Not enough {worstK}` }) end
	if extraK then table.insert(reasons, { code = "too_" .. extraK, aff = extraK, good = false, text = `Far too much {extraK}` }) end
	if want.temper then
		local d = wand.temper - want.temper
		if math.abs(d) > 0.45 then
			m = clamp(m - (math.abs(d) - 0.45) * 0.55, 0, 1)
			table.insert(reasons, { code = if d > 0 then "too_wild" else "too_gentle", good = false, text = if d > 0 then "Much too wild" else "Much too meek" })
		end
	end
	return m, reasons
end
-- how it fights: dmg per bolt, rate = bolts/s, speed = studs/s, ward = how much a raised ward soaks (20..160), charge = seconds to a full charge (0.35..2)
function WandMath.combat(wand)
	local a, g = wand.aff, wand.grade / 100
	local core = Items.materials[wand.core] or Items.materials.none
	local function r2(x) return math.floor(x * 100 + 0.5) / 100 end
	return {
		dmg = r2(clamp(6.5 + 21 * g + 5 * math.min(1.6, a.power) + 4 * math.max(0, wand.temper), 4, 40)),
		rate = r2(1.7 + 0.7 * math.min(1.4, a.precision) + 0.4 * g - 0.3 * math.max(0, wand.temper)),
		speed = math.floor(80 + 40 * math.min(1.5, a.precision) + 25 * g),
		color = core.color, ward = math.floor(38 + 55 * math.min(1.5, a.care) + 35 * g),
		charge = r2(clamp(1.35 - 0.3 * math.min(1.6, a.power) - 0.15 * math.min(1, a.mischief) - 0.2 * g, 0.35, 2)),
	}
end
return WandMath
