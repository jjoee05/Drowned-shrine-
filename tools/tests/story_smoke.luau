--!nocheck
local S = "../../src/shared/Story/"
local m = {}
for _, n in { "Util", "Names", "Wants", "Covers", "Papers", "Regulars", "Remarks", "Crake", "Dialogue", "Newspaper", "Certificate", "Jobs", "Tips", "Toasts", "Journal", "Wrong", "Riddles", "Credits" } do
	local ok, e = pcall(require, S .. n)
	if not ok then print("FAIL", n, e) end
	m[n] = e
end
local x = m.Papers.person(math.random, m.Covers.list[1], 5)
print(x.name, x.town, m.Papers.today(100).text)
-- the scenes: every beat has a scene, every scene a way in, every line fits the sheet, every speaker and mood exists
local bad = 0
local function fail(...)
	bad += 1
	print("BAD", ...)
end
local D = m.Dialogue
local MOOD = {}
for w in string.gmatch("warm jolly dry worried sad angry cold sly proud frightened gentle flat wonder", "%a+") do MOOD[w] = true end
local ACT = {}
for n in string.gmatch(require("@lune/fs").readFile("src/client/Anim/folk_acts.luau"), "function A%.(%w+)%(") do ACT[n] = true end
local THING = {} -- what can be shown (server/Cast THINGS), and people
for n in string.gmatch(string.match(require("@lune/fs").readFile("src/server/Cast.luau"), "local THINGS = (%b{})"), "(%w+) = {") do THING[n] = true end
local function lines(id, l)
	for _, x in l do
		if not m.Names.speakers[x.speaker] then fail(id, "speaker", x.speaker) end
		if x.mood and not MOOD[x.mood] then fail(id, "mood", x.mood) end
		for _, a in { x.anim or "idle", x.first and x.first.anim or "idle" } do if not ACT[a] then fail(id, "nobody can act", a) end end
		if x.show and not (THING[x.show] or m.Names.speakers[x.show]) then fail(id, "nothing to show", x.show) end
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
local used, ids = { ambrose_buys = true }, {}
for _, b in D.beats do
	if ids[b.id] then fail("beat twice", b.id) end
	ids[b.id] = true
	if b.hook then continue end -- server/Hooks
	used[b.scene] = true
	if not D.scenes[b.scene] then fail("no scene", b.scene) end
end
for id, l in D.scenes do
	if not used[id] then fail("nobody plays", id) end
	if #l > 3 and not ({ finale = true, ending = true })[id] then fail(id, #l, "lines: three are enough, the rest is an answer to a question") end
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
for _, f in require("@lune/fs").readDir("src/server") do -- and those the server sets by itself (Customers: forgedOver)
	if string.match(f, "%.luau$") then for k in string.gmatch(require("@lune/fs").readFile("src/server/" .. f), "flags%.(%w+) = true") do FLAGS[k] = true end end
end
local jbad = 0
for _, e in m.Journal.story do if e.flag and not FLAGS[e.flag] then jbad += 1 print("BAD journal flag", e.id, e.flag) end end
for id in require("../../src/shared/Items").materials do if not m.Journal.materials[id] then jbad += 1 print("BAD no note", id) end end
if jbad > 0 then require("@lune/process").exit(1) end
print("journal OK", #m.Journal.story)
-- the counter: every "extra" line landed on a real question
local cbad = 0
for _, c in m.Covers.list do for _, q in c.questions do if #q.honest < 1 then cbad += 1 print("BAD question without an answer", c.id, q.id) end end end
if cbad > 0 then require("@lune/process").exit(1) end
print("counter OK")
-- certificates, mishaps, toasts: right ids, no raw {holes}, Hollow never uses a contraction
local xbad = 0
local function xfail(...)
	xbad += 1
	print("BAD", ...)
end
for _, r in m.Certificate.remarks do
	if #r.text > 150 then xfail("remark long", r.id, #r.text) end
	if string.find(string.gsub(r.text, "'s", ""), "%a'%a") then xfail("remark contraction", r.id) end
end
local facts1 = { name = "Ada", best = "The Damp Ash", sold = 3, n = 2, core = "Unicorn hair (given)", duels = 1, exploded = 1, down = 1 }
for ch = 1, 6 do
	local seen = {}
	for d = 1, 12 do
		local t, id = m.Certificate.remark(d, ch, facts1, seen)
		seen[id] = true
		if t == "" or string.find(t, "[{}]") then xfail("remark", id, t) end
	end
end
local FXN = {}
for w in string.gmatch("cast castHit ward wardBreak chop woodchips sparkle explodeWand soot coin levelup wax smoke confetti splash fire breathFire breathStorm lightning dust snow leafburst glowrune heal revive ghost curse mist embers feathers ringPulse shadowBurst footstepDust bell magicTrail", "%a+") do FXN[w] = true end
local okS, Snd = pcall(require, "../../src/shared/gen/Sounds")
local sndText = require("@lune/fs").readFile("src/shared/gen/Sounds.luau")
for _, w in m.Wrong.list do
	if not FXN[w.fx] then xfail("fx", w.id, w.fx) end
	if not string.find(sndText, "\t" .. w.sound .. " =") and not string.find(sndText, "\t" .. w.sound .. "_1 =") then xfail("sound", w.id, w.sound) end
end
for a in { care = 1, power = 1, precision = 1, luck = 1, nature = 1, mischief = 1 } do for _, b in { 0, 0.5, 1 } do m.Wrong.pick(math.random, { aff = { [a] = 1 } }, b) end end
if xbad > 0 then require("@lune/process").exit(1) end
print("certificate, wrong OK", #m.Certificate.remarks, #m.Wrong.list, #m.Tips.list)
-- riddles: four different answers, the right one is accepted when typed, a hint for each; every group of lines is there
local rbad = 0
for _, r in m.Riddles.list do
	local s, n = {}, 0
	for _, o in r.options do if not s[o] then n += 1 end s[o] = true end
	if n ~= 4 or not r.hint or not m.Riddles.check(r, r.options[r.answer]) then rbad += 1 print("BAD riddle", r.id) end
end
for k in string.gmatch("greet again jam_ask jam_yes jam_no sneak_caught ropes_cut all_right all_wrong bye friend whisker", "[%a_]+") do if not m.Riddles.lines[k] then rbad += 1 print("BAD no lines", k) end end
if rbad > 0 then require("@lune/process").exit(1) end
print("riddles OK", #m.Riddles.list, "credits", #m.Credits.list)
-- wishes: every wand shape can be asked for (Items.patterns arrives with the crafting branch)
for _, p in require("../../src/shared/Items").patterns or {} do if m.Wants.wish(math.random, p.id) == "" then print("BAD no wish for", p.id) require("@lune/process").exit(1) end end
assert(m.Wants.wish(math.random, "twig") ~= "" and m.Wants.wish(math.random, "nope") == "")
