--!nonstrict
-- What the night missions say (mission-specific lines and objectives; anything missing falls back to Story/Jobs goals). Owner: missions.
-- Lines.get("oak.knock", vars, rng) → string ("" if unknown)     Lines.goal(missionId, step, vars) → objective line     {name} in a text is filled from vars
local Story = game:GetService("ReplicatedStorage").Shared:FindFirstChild("Story")
local Lines = {}
local function story(name)
	local m = Story and Story:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local Jobs = story("Jobs")
local T: any = {}
Lines.text = T
T.oak = {
	goals = {
		grain = "Walk round the oak. Slide your lantern along the bark until the grain shows",
		notch = "Stand where the notch should go, and chalk it. The oak leans one way: cut the other",
		chop = "Swing as the axe comes true",
		saw = "Take an end of the saw. Pull on the beat, never push",
		steer = "It's going! Haul a rope to bring the shadow between the stakes",
		clear = "Stand clear!",
		wights = "Something was asleep in there. It isn't now",
		cradle = "Look in the stump",
		leave = "Take the wood back to the lantern",
	},
	read1 = "The grain pulls to the {side} of the stakes. It's made up its mind, this tree.",
	read2_much = "It wants to go {side}, and badly. You'll need a good few paces the other way.",
	read2_little = "It favours the {side}, but only politely. A small step to the {other} would settle it.",
	read3 = "Three sides read. Chalk it {paces} paces {other} of the stakes and it should fall like a gentleman.",
	notch_clean = "A notch you could post a letter through.",
	notch_ragged = "It's a notch in the sense that some of the tree is missing.",
	bind = "The oak has sat down on the saw. It needs a wedge knocking in behind.",
	knock = "Three knocks. From the inside.",
	knock_polite = "Whoever it is knows the rest of the tune. There is a very small round of applause.",
	knock_rude = "You knocked {n}. The silence in there is now offended.",
	hang = "One long groan. The oak is thinking about it.",
	gust = "The wind has an opinion!",
	timber = "TIMBER!",
	land_perfect = "Dead between the stakes. One acorn rolls to your boot and stops.",
	land_good = "Between the stakes, near enough. The oak would like it known it was pushed.",
	land_split = "It lands on its elbow and splits from end to end. Somebody was in bed in there.",
	wights_done = "The last of them goes back to being bark.",
	wights_bored = "The wights lose interest, and go to be cross in a different tree.",
	wight_bows = "It bows. You have excellent manners, for a person with a saw.",
	cradle = "In the middle of the stump, curled round the heart-grain like a cat round a teapot, is a very small bark-wight. It is snoring.",
	cradle_leave = "Tuck a leaf over it, and leave the heart-grain",
	cradle_take = "Slide the heart-grain out. It's the best bit",
	cradle_left = "It holds on to your finger for a moment. It has the grip of a clothes-peg.",
	cradle_taken = "It wakes, looks at its empty arms, and goes off into the leaves without a sound.",
	best_perfect = "Felled dead between the stakes", best_good = "Felled between the stakes", best_split = "Felled, technically",
	award_under = "Stood Under The Tree", award_saw = "Twelve Strokes Without A Wobble",
}
function Lines.fill(s, vars)
	return (string.gsub(s, "{(%w+)}", function(k) return if vars and vars[k] ~= nil then tostring(vars[k]) else "" end))
end
local function num(rng) return if type(rng) == "function" then rng() elseif rng ~= nil then rng:NextNumber() else math.random() end
function Lines.get(key, vars, rng)
	local m, k = string.match(key, "^([^%.]+)%.(.+)$")
	local v = T[m] and T[m][k]
	if v == nil then return "" end
	if type(v) == "table" then v = v[math.min(#v, 1 + math.floor(num(rng) * #v))] end
	return Lines.fill(v, vars)
end
function Lines.goal(id, step, vars)
	local g = T[id] and T[id].goals and T[id].goals[step]
	if g then return Lines.fill(g, vars) end
	local s = Jobs and Jobs.goal and Jobs.goal(id, step) or ""
	return if s ~= "" then s else "Finish the job, then head for the lantern"
end
return Lines
