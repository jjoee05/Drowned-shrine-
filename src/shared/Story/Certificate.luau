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
Certificate.grades = {
	{ id = "legendary", min = 92, title = "Legendary", line = "The Guild had to look the word up." },
	{ id = "splendid", min = 82, title = "Splendid", line = "There is a tear on this certificate. It may be rain." },
	{ id = "capable", min = 70, title = "Really Quite Capable", line = "Said aloud, to nobody, with surprise." },
	{ id = "respectable", min = 58, title = "Respectable", line = "You could be shown to an aunt." },
	{ id = "promising", min = 46, title = "Promising", line = "A word used of fog, and of small boys." },
	{ id = "sticks", min = 34, title = "Good With Sticks", line = "The sticks have asked to be mentioned." },
	{ id = "alarming", min = 20, title = "Mildly Alarming", line = "Still, everybody has most of their fingers." },
	{ id = "troll", min = 0, title = "Troll-brained", line = "With apologies to trolls." },
}
function Certificate.gradeFor(score: number)
	for _, g in Certificate.grades do if score >= g.min then return g end end
	return Certificate.grades[#Certificate.grades]
end
Certificate.awards = {
	{ id = "exploder", stat = "exploded", min = 1, title = "Most Wands Exploded", text = "{player}: {n}. The ceiling asks for a word." },
	{ id = "seller", stat = "sold", min = 2, title = "Silver Tongue", text = "{player} sold {n}, some of them on purpose." },
	{ id = "eyes", stat = "clues", min = 2, title = "Sharpest Eyes", text = "{player} noticed {n} things that would rather not have been." },
	{ id = "asker", stat = "questions", min = 4, title = "What's It For?", text = "{player} asked {n} questions and listened to at least two answers." },
	{ id = "whistle", stat = "guardsRight", min = 1, title = "Rang At The Right Time", text = "{player} rang, and it really was one." },
	{ id = "sack", stat = "guardsWrong", min = 1, title = "Put A Person In A Sack", text = "{player}. An ordinary person. They had a pie in the oven." },
	{ id = "no", stat = "refused", min = 1, title = "Said No, Nicely", text = "{player} turned {n} away and still slept." },
	{ id = "maker", stat = "made", min = 2, title = "Busiest Knife", text = "{player} made {n} wands and a great deal of kindling." },
	{ id = "careful", stat = "perfect", min = 1, title = "Not A Hair Out", text = "{player} did one step so well the wood said thank you." },
	{ id = "cracker", stat = "cracked", min = 1, title = "Heard It Go", text = "{player} cracked {n}. It is a very particular sound." },
	{ id = "best", stat = "bestGrade", min = 60, title = "Finest Wand Of The Day", text = "{player} made it, and has mentioned it." },
	{ id = "charmer", stat = "charm", min = 1, title = "Eyelashes", text = "{player} fluttered {n} times. The customers have asked for a fan." },
	{ id = "haggler", stat = "haggled", min = 3, title = "Would Not Budge", text = "{player} went {n} rounds over the price of a stick." },
	{ id = "wrong", stat = "mismatch", min = 1, title = "That Wasn't Meant To Happen", text = "{player}, {n}. There is still a duck." },
	{ id = "early", stat = "early", min = 1, title = "First Up", text = "{player} was ready before the kettle was." },
	{ id = "walker", stat = "walked", min = 900, title = "Wore Out A Cobble", text = "{player} was asked to sit down, and did not." },
	{ id = "forager", stat = "forage", min = 4, title = "Deepest Pockets", text = "{player} brought home {n} things, and a beetle." },
	{ id = "medic", stat = "revives", min = 1, title = "Would Not Leave Anybody", text = "{player} went back for {n}. In the dark. Without being asked." },
	{ id = "floor", stat = "downs", min = 1, title = "Closest To The Floor", text = "{player} lay down {n} times and says it was tactics." },
	{ id = "there", stat = "idle", min = 0, title = "Was Also There", text = "{player}. Somebody had to be. It helped." },
} :: { any }
Certificate.remarks = {
	{ id = "r1_1", chapter = 1, text = "A promising beginning. Do keep going." },
	{ id = "r1_2", chapter = 1, needs = "exploded", text = "The loud one went up at ten past nine. I was three streets away. I put down my pen." },
	{ id = "r1_3", chapter = 1, needs = "accused", text = "An innocent person, in a sack. You were sure, I expect. One always is." },
	{ id = "r1_4", chapter = 1, needs = "down", text = "You fell in the dark last night, and lay looking up for a while. It is peaceful, is it not." },
	{ id = "r1_5", chapter = 1, text = "You hum while you carve. I noticed it from the corner." },
	{ id = "r1_6", chapter = 1, text = "{name} looked up tonight before I had made any sound. That is unusual. I shall come from the other side." },
	{ id = "r2_1", chapter = 2, text = "You have begun to ask people where they have come from. I approve. So few are asked." },
	{ id = "r2_2", chapter = 2, needs = "missed", text = "One of today's customers was not what they said. They thought you were charming. They told me so." },
	{ id = "r2_3", chapter = 2, needs = "caught", text = "You were quite right about that one. I had thought the gloves were a good touch." },
	{ id = "r2_4", chapter = 2, needs = "accused", text = "Oddness is not guilt. I should know. I am not in the least odd." },
	{ id = "r2_5", chapter = 2, needs = "best", text = "{best} is honest work. It would go through a wall, or a promise." },
	{ id = "r2_6", chapter = 2, needs = "exploded", text = "Another explosion. I do wish you would not. Everything in the street jumps, and then it starts to talk." },
	{ id = "r2_7", chapter = 2, text = "I count {n} at the bench and {n} shadows. I always check. It is a habit of the trade." },
	{ id = "r3_1", chapter = 3, text = "The third stair of a shop like this will generally creak. You have not found the stairs yet. No matter." },
	{ id = "r3_2", chapter = 3, needs = "missed", text = "You sold to somebody today without liking them. You wrapped it, even so. It is an old custom here." },
	{ id = "r3_3", chapter = 3, needs = "caught", text = "You counted the lamps on the seal. Six would have been wiser. I shall mention it to the engraver." },
	{ id = "r3_4", chapter = 3, needs = "core", text = "I am told you came home with a {core}. Do lock the door. I say that as a friend of locks." },
	{ id = "r3_5", chapter = 3, needs = "accused", text = "The constable is very loud with the innocent. With the other sort, she hardly has the chance." },
	{ id = "r3_6", chapter = 3, text = "{name} sleeps on the left side. There is a crease in the cheek until about noon." },
	{ id = "r3_7", chapter = 3, needs = "best", text = "{best}. I held it a moment longer than was necessary." },
	{ id = "r4_1", chapter = 4, text = "A window is a fine thing. It works in both directions." },
	{ id = "r4_2", chapter = 4, needs = "core", text = "A {core}. That is another. I have a list somewhere; I seem to have put it down." },
	{ id = "r4_3", chapter = 4, needs = "caught", text = "They do not know my name, the ones you catch. They only know that it begins." },
	{ id = "r4_4", chapter = 4, needs = "missed", text = "Two things did not agree about that customer, and you let them not agree. It will come back. They do." },
	{ id = "r4_5", chapter = 4, needs = "accused", text = "You had one clue, and you were frightened, and you called it two. I have done it myself." },
	{ id = "r4_6", chapter = 4, text = "You have started looking at my hands. They are quite clean." },
	{ id = "r4_7", chapter = 4, text = "The page is burnt, but the page beneath it has kept the dent of the pen. I would not trouble to look." },
	{ id = "r5_1", chapter = 5, text = "Good evening. It reads the same as all the others, does it not? That is the nice thing about handwriting." },
	{ id = "r5_2", chapter = 5, needs = "caught", text = "Another. You need not send them back to me through the constable. I do see the reports. I write them." },
	{ id = "r5_3", chapter = 5, needs = "core", text = "A {core}. I find I am quite moved. Please keep it out of the damp." },
	{ id = "r5_4", chapter = 5, needs = "missed", text = "You know precisely what to look for, now, and still one walked out with a parcel. I did not enjoy that as I had expected to." },
	{ id = "r5_5", chapter = 5, needs = "accused", text = "You see me everywhere. It is flattering. That one was a baker." },
	{ id = "r5_6", chapter = 5, text = "Seven of my certificates are missing from the stairs. The constable has them on a table. She has jam on the third." },
	{ id = "r5_7", chapter = 5, text = "You asked me nothing tonight. I noticed. I had an answer ready." },
	{ id = "r6_1", chapter = 6, text = "It is the finest shop on the Lane. It is the only one, but it would have been the finest." },
	{ id = "r6_2", chapter = 6, needs = "core", text = "A {core}. I had thought that I should feel something louder." },
	{ id = "r6_3", chapter = 6, needs = "caught", text = "They were getting quite good. You are better. That was always the arrangement." },
	{ id = "r6_4", chapter = 6, needs = "missed", text = "Do not be cast down. I got past the best man on the Lane once, and he had a book." },
	{ id = "r6_5", chapter = 6, needs = "best", text = "{best}. I should have liked to be the sort of person who came in for that." },
	{ id = "r6_6", chapter = 6, text = "I shall not need many more of these. The nib is nearly done. So, I think, am I." },
	{ id = "r6_7", chapter = 6, text = "If you should wish to ask me something, I have found that I would rather like to be asked." },
} :: { any }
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
