--!nocheck
local S = "../../src/shared/Story/"
local m = {}
for _, n in { "Util", "Names", "Wants", "Covers", "Clues", "Papers", "Dialogue", "Newspaper", "Certificate", "Jobs", "Tips", "Toasts", "Journal", "Wrong", "Riddles", "Credits" } do
	local ok, e = pcall(require, S .. n)
	if not ok then print("FAIL", n, e) end
	m[n] = e
end
local x = m.Papers.person(math.random, m.Covers.list[1], 5)
print(x.name, x.papers.issued, m.Papers.today(100).text)
-- the scenes: every beat has a scene, every scene a way in, every line fits the sheet, every speaker and mood exists
local bad = 0
local function fail(...)
	bad += 1
	print("BAD", ...)
end
local D = m.Dialogue
local MOOD = {}
for w in string.gmatch("warm jolly dry worried sad angry cold sly proud frightened gentle flat wonder", "%a+") do MOOD[w] = true end
local function lines(id, l)
	for _, x in l do
		if not m.Names.speakers[x.speaker] then fail(id, "speaker", x.speaker) end
		if x.mood and not MOOD[x.mood] then fail(id, "mood", x.mood) end
		if #x.text > 135 then fail(id, #x.text, x.text) end
		if x.speaker == "hollow" and string.find(string.gsub(x.text, "'s", ""), "%a'%a") then fail(id, "Hollow uses a contraction", x.text) end
		local ids = {}
		for _, c in x.choices or {} do
			if ids[c.id] then fail(id, "choice twice", c.id) end
			ids[c.id] = true
			if #c.text > 60 then fail(id, "long choice", c.text) end
			lines(id, c.reply or {})
		end
	end
end
local used, ids = { ambrose_buys = true, apology = true }, {}
for _, b in D.beats do
	if ids[b.id] then fail("beat twice", b.id) end
	ids[b.id], used[b.scene] = true, true
	if not D.scenes[b.scene] then fail("no scene", b.scene) end
end
for id, l in D.scenes do
	if not used[id] then fail("nobody plays", id) end
	lines(id, l)
end
if bad > 0 then
	print("story_smoke FAILED", bad)
	require("@lune/process").exit(1)
end
print("story_smoke OK")
-- the journal: every flag it waits for is one something sets; every material has a maker's note
local FLAGS = { firstWand = true, dragonDone = true }
for _, b in D.beats do
	FLAGS["seen_" .. b.id] = true
	if b.sets then FLAGS[b.sets] = true end
end
local jbad = 0
for _, e in m.Journal.story do if e.flag and not FLAGS[e.flag] then jbad += 1 print("BAD journal flag", e.id, e.flag) end end
for id in require("../../src/shared/Items").materials do if not m.Journal.materials[id] then jbad += 1 print("BAD no note", id) end end
if jbad > 0 then require("@lune/process").exit(1) end
print("journal OK", #m.Journal.story)
-- the counter: every slip can be checked, every "extra" line landed on a real question
local cbad = 0
local facts = {}
for _, f in m.Journal.almanac do facts[f.id] = true end
for _, c in m.Covers.list do
	for _, q in c.questions do
		for _, sl in q.slip do
			local f = string.match(sl.against, "^fact:(.+)")
			local pf = string.match(sl.against, "^papers:(.+)")
			local known = f and facts[f] or pf or sl.against == "town" or sl.against == "trade" or sl.against == "self"
			if not known then cbad += 1 print("BAD slip cannot be checked", c.id, q.id, sl.against) end
		end
		if not c.special and #q.honest + #q.slip < 4 then cbad += 1 print("BAD extra line lost", c.id, q.id) end
	end
end
if cbad > 0 then require("@lune/process").exit(1) end
print("counter OK")
