--!nonstrict
-- THE COLLECTOR AT THE COUNTER. What he says, by how rare the wand is, and the case he puts it in: set down on our side of the counter, opened, the wand laid in beside those he had from us before, shut, taken away. Pure. Owner: day.
-- Server: server/DayCoach (who he is, what he remembers: flags.collector). Client: client/DayCase (State.case). Model: art/models/day_case.mjs. Test: tools/tests/away_day. Strip: tools/day_caseshot
--   Case.line(r, best) → what he says when he has tried it      Case.hello(past) → his greeting      Case.opens(r)      Case.at(t) → { up, lid, wand (0 = over it, 1 = lies in it), glow }      Case.SLOTS
local clamp, exp, sin, abs, max = math.clamp, math.exp, math.sin, math.abs, math.max
local Case = {}
Case.SLOTS = { 0.33, 0.11, -0.11, -0.33 } -- ours first
Case.LONG = 6.4
Case.LAID = 2.2 -- the wand has left his hand
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
function Case.opens(r: number): boolean return r >= 3 end
function Case.at(t: number)
	local down = sm(0, 0.42, t)
	local land = if t > 0.42 then 0.035 * exp(-(t - 0.42) * 9) * abs(sin((t - 0.42) * 16)) else 0
	local gone = sm(5.55, 6.2, t)
	local lid = sm(0.85, 1.55, t) + (if t > 1.55 and t < 3 then 0.035 * exp(-(t - 1.55) * 5) * sin((t - 1.55) * 17) else 0) -- it falls the last bit by itself, and gives
	lid *= 1 - sm(4.55, 5.15, t)
	local k = max(1 - down, gone) -- 1 = down at his side, behind the counter: it comes over the edge and goes back over it, never past his face
	return { up = 0.62 * sin(math.pi * math.min(1, k * 1.15)) - 2.1 * k * k + land, back = 1.75 * k, see = sm(0, 0.12, t) * (1 - sm(5.95, 6.2, t)), lid = lid, wand = sm(1.6, Case.LAID, t), glow = sm(1.0, 1.7, t) * (1 - sm(4.4, 5.0, t)) }
end
-- few words. A plain one he still pays for; he is not unkind
local SAY = {
	{ "A stick. An honest one. It can hold my window open.", "Hm. My coachman might have liked it, if I had one." },
	{ "Well made. I have a drawer for well made." , "Good. Not rare. Good is rarer than people think." },
	{ "Ah. Now I'm awake. That goes in the case.", "There. Eleven shops, and it was here." },
	{ "Don't speak. Let me just hold it.", "I shall drive slowly tonight. I don't want to jolt it." },
	{ "Nine years I've looked for one. I'd stopped telling people." , "Shut the door. I know there's no door. Shut it." },
	{ "There are four of these in the world. I have the other three.", "I came for a wand. I'll be leaving with a reason." },
	{ "I shan't come again. What would I come for? ... Same time in three days?", "Oh. So that's what they were all for." },
}
function Case.line(rng, r: number, best: number?): string
	local l = SAY[clamp(r, 1, 7)]
	local s = l[clamp(math.floor(rng() * #l) + 1, 1, #l)]
	if best and r > best and r >= 3 and best >= 3 then s = "It makes the last one look like firewood. " .. (if #s < 48 then s else "Into the case.") end
	return s
end
function Case.hello(past: any?): string
	if not past or not past.met then return "I have come nineteen miles past eleven wandshops." end
	if (past.n or 0) == 0 then return "Last time you kept your best one back. I noticed." end
	local b = past.best or 1
	return if b >= 5 then "I've not slept. I keep getting up to look at the last one." elseif b >= 3 then "Your last one has the good place, by the lamp. It's lonely." else "I told everyone you had promise. Don't make a liar of me."
end
Case.REFUSED = "You're keeping it. Good. I would."
Case.NOTHING = "Nothing rare today. The coach will come again. It always finds the way."
return Case
