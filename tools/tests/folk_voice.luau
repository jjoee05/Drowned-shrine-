--!nocheck
-- lune run tools/tests/folk_voice : the made-up language. No speech engine anywhere; every line in the game gets a voice that fits its time, is never two at once, ends with the line, and goes the way it is meant. Owner: characters.
local fs = require("@lune/fs")
local Pose = nil
local luau = require("@lune/luau")
local function load(p) return luau.load(fs.readFile(p), { debugName = p })() end
local F, W, Way = load("src/client/FolkVoice.luau"), load("src/shared/FolkWords.luau"), load("src/shared/PeopleWay.luau")
local bad, n = 0, 0
local function check(ok, what)
	n += 1
	if not ok then
		bad += 1
		if bad < 25 then print("FAIL " .. what) end
	end
end
for _, dir in { "src/client", "src/server", "src/shared" } do
	local function walk(d)
		for _, f in fs.readDir(d) do
			local p = d .. "/" .. f
			if fs.isDir(p) then walk(p) elseif string.find(p, "%.luau$") then check(not string.find(fs.readFile(p), "AudioTextToSpeech"), p .. " still speaks with Roblox's voice") end
		end
	end
	walk(dir)
end
local lines = {}
for _, f in fs.readDir("src/shared/Story") do
	if string.find(f, "%.luau$") then for t in string.gmatch(fs.readFile("src/shared/Story/" .. f), '"([^"\n]+)"') do if #t > 8 and string.find(t, " ") then table.insert(lines, t) end end end
end
local ids = {}
for id in Way do table.insert(ids, id) end
table.sort(ids)
local kinds, throats = {}, {}
for i, t in lines do
	local id = ids[i % #ids + 1]
	local v = F.person(Way[id], 1, id)
	throats[v.throat] = (throats[v.throat] or 0) + 1
	local m = F.manner(t, nil, nil)
	kinds[m] = (kinds[m] or 0) + 1
	local room = math.clamp(1.7 + #t * 0.052, 2.4, 7.5) - 0.45
	local p = F.plan(W, t, v, m, room)
	check(#p.words > 0, "nothing said: " .. t)
	check(p.len <= room + 0.01, `longer than its line by {p.len - room}: {t}`)
	for k = 2, #p.words do check(p.words[k].at >= p.words[k - 1].at + p.words[k - 1].len - 0.03, "two words at once: " .. t) end
	for _, w in p.words do check(w.pitch * w.from > 0.62 and w.pitch * w.from < 1.5, `pitch {w.pitch} for {id}`) end
	if string.find(t, "%?$") and p.words[#p.words] then check(string.find(p.words[#p.words].name, "_ask"), "a question that does not go up: " .. t) end
	if string.find(t, "[^%.]%.$") then check(string.find(p.words[#p.words].name, "_fin"), "a statement that does not come down: " .. t) end
	local top, quiet = 0, true
	for q = 0, p.len, 1 / 60 do top = math.max(top, (F.at(p, q))) end
	check(top > 0.3, "the mouth stays shut: " .. t)
	check(F.at(p, p.len + 0.1) == 0, "the mouth is open after the end")
end
-- no two people sound the same
local seen = {}
for _, id in ids do
	local v = F.person(Way[id], 1, id)
	for o, u in seen do check(not (u.throat == v.throat and math.abs(u.pitch - v.pitch) < 0.004 and math.abs(u.pace - v.pace) < 0.02 and math.abs(u.lively - v.lively) < 0.05), id .. " sounds like " .. o) end
	seen[id] = v
end
check(F.manner("How dare you!", nil, nil) == "cross", "cross") check(F.manner("Um, is this the wand shop?", nil, nil) == "shy", "shy") check(F.manner("Lovely. Thank you.", nil, nil) == "happy", "happy") check(F.manner("A drum, please.", nil, nil) == "plain", "a drum is not an um")
check(F.manner("A wand.", "angry", nil) == "cross", "the server's mood wins")
local s = ""
for k, v in kinds do s ..= ` {k} {v}` end
for k, v in throats do s ..= ` {k} {v}` end
print(`{#lines} lines:{s}`)
print(if bad == 0 then `FOLK VOICE OK ({n} checks)` else `{bad} of {n} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
