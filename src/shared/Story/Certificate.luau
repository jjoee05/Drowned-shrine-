--!strict
-- THE CERTIFICATE (pure). Owner: writer. Payload of Net "Certificate":
-- { day, date, stage, takings, costs, pay, sold, refused, hushedCaught, hushedMissed, innocentsAccused, bestWand? = {name,tier,grade,maker}, happiest? = {name,text},
--   grade = {id,title,line}, awards = { {player, title, text} }, remark (Hollow's handwritten line), postscript?, letterhead, signature = "Vesper Hollow", players = {names} }
-- Certificate.gradeFor(score 0..100) -> {id,title,line,min}      Certificate.grades (ordered, best first)
-- Certificate.awards = { {id, title, text, stat, min, low?} }    stat = per-player counter for the day (see STATS); highest (or lowest if low) >= min wins it. Text may hold {player} {n}
--   STATS core counts per player: made exploded sold coins clues questions refused guardsRight guardsWrong downs revives casts forage cracked perfect bestGrade walked early missed haggled charm
-- Certificate.pickAwards(rng, stats {[player]={[stat]=n}}, max?) -> awards list
-- Certificate.remark(day, chapter, facts, seen) -> text, id     facts = {name,best,sold,missed,caught,accused,exploded,down,core,n,hour}; seen = {[id]=true} (persist in flags)
local Util = require("./Util")
local Certificate = {}
Certificate.letterhead = "The Guild of Wandmakers  ·  The Guildhall, Tallow Street, Crookwick"
Certificate.grades = { { id = "legendary", min = 92, title = "Legendary", line = "The Guild had to look the word up." },
	{ id = "distinguished", min = 80, title = "Distinguished", line = "Somebody at the Guild has underlined it. In ink." },
	{ id = "creditable", min = 66, title = "Creditable", line = "Wands left the shop and mostly stayed left." },
	{ id = "passable", min = 52, title = "Passable", line = "Passable, in the sense that it has been passed." },
	{ id = "wobbly", min = 38, title = "Wobbly", line = "The Guild suggests holding on to something." },
	{ id = "singed", min = 22, title = "Singed", line = "The paper arrived a little burnt. It seemed fitting." },
	{ id = "troll", min = 0, title = "Troll-brained", line = "With apologies to trolls." },
}
function Certificate.gradeFor(score: number)
	for _, g in Certificate.grades do if score >= g.min then return g end end
	return Certificate.grades[#Certificate.grades]
end
Certificate.awards = { { id = "exploder", title = "Most Wands Exploded", text = "{player}: {n}. The ceiling asks for a word.", stat = "exploded", min = 1 }, { id = "seller", title = "Silver Tongue", text = "{player} sold {n}, some of them on purpose.", stat = "sold", min = 2 } } :: { any }
Certificate.remarks = { { id = "r1_1", chapter = 1, text = "A promising beginning. Do keep going." }, { id = "r1_2", chapter = 1, text = "You hum while you carve. I noticed it from the corner." } } :: { any }
function Certificate.pickAwards(rng: any, stats: { [string]: { [string]: number } }, max: number?)
	local out = {}
	for _, a in Util.shuffle(rng, Certificate.awards) do
		if #out >= (max or 4) then break end
		local who, best = nil, nil
		for name, st in stats do
			local v = st[a.stat]
			if v and v >= a.min and (best == nil or (if a.low then v < best else v > best)) then who, best = name, v end
		end
		if who then table.insert(out, { id = a.id, player = who, title = a.title, text = Util.fill(a.text, { player = who, n = best }) }) end
	end
	return out
end
function Certificate.remark(day: number, chapter: number, facts: { [string]: any }?, seen: { [string]: any }?): (string, string)
	local f, s = facts or {}, seen or {}
	local pick: any = nil
	for _, r in Certificate.remarks do
		if r.chapter == chapter and not s[r.id] and (not r.needs or f[r.needs]) then
			pick = r
			break
		end
	end
	if not pick then
		local pool = {}
		for _, r in Certificate.remarks do if r.chapter == chapter and not r.needs then table.insert(pool, r) end end
		if #pool == 0 then return "", "" end
		pick = pool[day % #pool + 1]
	end
	return Util.fill(pick.text, f), pick.id
end
return Certificate
