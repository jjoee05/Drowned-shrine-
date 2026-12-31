--!nonstrict
-- THE COLLECTOR AT THE COUNTER. What he says, by how rare the wand is, and the case he puts it in: set down on our side of the counter, opened, the wand laid in beside those he had from us before, shut, taken away. Pure. Owner: day.
-- Server: server/DayCoach (who he is, what he remembers: flags.collector). Client: client/DayCase (State.case). Model: art/models/day_case.mjs. Test: tools/tests/away_day. Strip: tools/day_caseshot
--   Case.line(r, best) → what he says when he has tried it      Case.hello(past) → his greeting      Case.opens(r)      Case.at(t) → { up, back, turn, lid, wand (0 = over it, 1 = lies in it), glow }      Case.hands(t) → where his hands are (client/Anim/day_case)
local clamp, exp, sin, abs, max = math.clamp, math.exp, math.sin, math.abs, math.max
local Case = {}
Case.SLOTS = { 0.33, 0.11, -0.11, -0.33 } -- ours first: nearest to him while he lays it in, nearest to us when he has turned the case
Case.STEP = 1.65 -- he comes this much nearer to the counter for it
Case.FAR = 3.6 -- the middle of the case, from where a customer stands
Case.TAKEN = 1.75 -- until then it is in his fist (attribute Holding), then it is ours to move
Case.LAID = 2.35 -- the wand has left his hand
Case.LONG = 7.9
local V3, CF, A, pi = Vector3.new, CFrame.new, CFrame.Angles, math.pi
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
Case.sm = sm
function Case.opens(r: number): boolean return r >= 3 end
-- set down with its back to us; he opens it towards himself, lays the wand in, and turns it round for us to look; then he shuts it over them and takes it away
function Case.at(t: number)
	local down = sm(0.05, 0.62, t)
	local land = if t > 0.6 then 0.03 * exp(-(t - 0.6) * 9) * abs(sin((t - 0.6) * 16)) else 0
	local gone = sm(7.15, 7.8, t)
	local lid = sm(0.98, 1.62, t) + (if t > 1.62 and t < 3 then 0.035 * exp(-(t - 1.62) * 5) * sin((t - 1.62) * 17) else 0) -- it falls the last bit by itself, and gives
	lid *= (0.76 + 0.52 * sm(3.2, 4.0, t)) * (1 - sm(6.05, 6.75, t) ^ 1.3) -- upright towards us; once it is on his side it leans right back, so that we see him over it
	local k = max(1 - down, gone) -- 1 = down in front of him, behind the counter: it comes over the edge and goes back over it
	return { up = 0.50 * sin(pi * math.min(1, k * 1.15)) - 1.9 * k * k + land, back = 1.12 * k, see = sm(0, 0.10, t) * (1 - sm(7.65, 7.8, t)), lid = lid, wand = sm(2.05, Case.LAID, t), glow = sm(1.1, 1.8, t) * (1 - sm(6.2, 6.7, t)),
		turn = pi * (1 - sm(2.85, 3.75, t)) }
end
-- what stands in the way of it on the counter (the ink and its quill) is moved towards us before it comes, and back afterwards
Case.ASIDE = 0.42
function Case.aside(t: number): number return Case.ASIDE * sm(-0.35, 0.1, t) * (1 - sm(7.2, 7.7, t)) end
function Case.inWay(p: Vector3): boolean return abs(p.X) < 1.0 and p.Z > 0.45 and p.Z < 1.15 and abs(p.Y) < 1.5 end -- p from the middle of the case, +Z = our side
function Case.where(q): CFrame return CF(0, q.up, -q.back) * A(0, q.turn, 0) end -- in the counter's space: +Z = our side, so he is at -Z, his right hand at -X
-- his hands, in the same space: how much of each is busy with it, and where
local function grip(q, side) return CF(0, q.up, -q.back) * V3(side * 1.03, 0.17, -0.20) end
local function edge(q, x) -- the free edge of the lid
	local a = 2.1 * q.lid
	local M = Case.where(q)
	return M * V3(x, 0.245 + 0.17 * math.cos(a) + 1.10 * sin(a), -0.545 + 1.10 * math.cos(a) - 0.17 * sin(a))
end
function Case.hands(t: number): (number, Vector3, number, Vector3) -- right, left
	local q = Case.at(t)
	local R, L = grip(q, -1), grip(q, 1)
	local kR, kL = sm(0, 0.15, t), sm(0, 0.15, t)
	-- both thumbs under the lid, up with it, and a push
	local o = sm(0.68, 0.95, t) * (1 - sm(1.16, 1.42, t))
	R, L = R:Lerp(edge(q, 0.46), o), L:Lerp(edge(q, -0.46), o)
	-- the right one lays the wand in; the left waits at the rim
	local slot = V3(-0.16, 0.30, -0.36)
	local w = sm(1.45, 1.8, t) * (1 - sm(2.6, 2.85, t))
	R = R:Lerp(V3(-0.20, 0.95, -0.95):Lerp(slot, sm(1.65, 2.1, t)):Lerp(V3(-0.2, 0.75, -0.8), sm(2.42, 2.65, t)), w)
	L = L:Lerp(V3(0.80, 0.30, -0.60), w)
	-- round it goes: the right pushes its corner away, the left draws the other one in
	local g = sm(2.72, 2.88, t) * (1 - sm(3.75, 4.1, t))
	local p = sm(2.85, 3.6, t)
	R, L = R:Lerp(V3(-0.95 - 0.18 * sin(pi * p), 0.22, -0.52 + 0.55 * p), g), L:Lerp(V3(0.95 - 0.40 * p, 0.20, -0.62 - 0.12 * sin(pi * p)), g)
	-- while we look, his hands lie on the top of the lid
	local h = sm(3.85, 4.4, t) * (1 - sm(6.22, 6.5, t))
	R, L = R:Lerp(edge(q, -0.80), h), L:Lerp(edge(q, 0.80), h)
	local off = 1 - sm(7.6, 7.9, t)
	return kR * off, R, kL * off, L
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
-- where wand i lies; the new one comes out of his hand (hand = where his fist is, in the case's own space)
function Case.wand(i: number, q, hand: Vector3?): CFrame
	local lies = CF(-0.62, 0.185, Case.SLOTS[i]) * A(0, -pi / 2, 0)
	if i > 1 or q.wand >= 1 or not hand then return lies end
	local k = q.wand
	return (CF(hand + V3(-0.30, 0.02, 0)) * A(0.35 * (1 - k), -pi / 2, 0)):Lerp(lies, k)
end
return Case
