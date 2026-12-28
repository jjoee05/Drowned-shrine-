--!nocheck
-- lune run tools/tests/away_journal : the real notebook in the UI stub: every ribbon in every chapter on pad, touch and mouse, buttons on screen, focus kept, a private clue, no doodle missing. Owner: furnace chat.
local process = require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local bad, seenRows = 0, 0
local function check(ok, m) if not ok then bad += 1 if bad < 25 then print("FAIL " .. m) end end end
local cust = { id = "c1", name = "Osric Pell", want = { text = "Something for lighting the stove, that will not argue." }, stage = "talking", clues = { { id = "k1", channel = "look", text = "His breath smokes, and he is standing by the stove." }, { id = "k2", channel = "talk", text = "Says the coach came in on Thursday." } } }
local TABS = { "today", "signs", "people", "places", "story", "wands", "woods" }
local function state(ch, o)
	local s = { phase = "Day", day = 9, stage = math.min(ch, 6), chapter = ch, coins = 90, players = { ["1"] = { name = "Jo", coat = 1, hp = 100, maxHp = 100, where = "Shop" } }, customer = cust, wands = o and o.empty and {} or scenes.wands or {}, materials = { oak = 3, ash = 1, feather = 2, brass = 4 }, flags = { firstWand = true, list_found = true }, records = { { day = 8, name = "Mrs Pobjoy", wand = "The Patient Ash", outcome = "sold", truth = "honest" } }, upgrades = {} }
	for k, v in o or {} do s[k] = v end
	return s
end
for _, v in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } } do
	for ch = 1, 6 do
		local W = Stub.new({ w = v[2], h = v[3], device = v[1] })
		local UI = scenes.boot(W, state(ch))
		W.step(0.2)
		W.press("Journal")
		W.step(1)
		local tag = `{v[1]} chapter {ch}`
		check(UI.current == "Journal", tag .. ": J does not open it")
		if UI.current ~= "Journal" then print(W.errors[1]) break end
		local root = W.panel().root
		for i, t in TABS do
			local n = 0
			for _, d in root:GetDescendants() do
				if d.ClassName == "TextButton" and W.shown(d) then
					if string.find(d.Name, "^Row_") then n += 1 seenRows += 1 end
					local a, z = d.AbsolutePosition, d.AbsoluteSize
					if not d:FindFirstAncestorOfClass("ScrollingFrame") then check(a.X > -6 and a.Y > -6 and a.X + z.X < W.w + 6 and a.Y + z.Y < W.h + 6, `{tag} {t}: {d.Name} hangs off the screen`) end
					if v[1] == "touch" then check(math.min(z.X, z.Y) >= 22, `{tag} {t}: {d.Name} is only {math.floor(z.X)}x{math.floor(z.Y)}`) end
				end
			end
			check(n > 0 or t == "signs" or t == "wands" or t == "today", `{tag} {t}: an empty page`)
			if v[1] == "gamepad" then
				local s = W.gui.SelectedObject
				check(s and s:IsDescendantOf(root), `{tag} {t}: the pad has lost its place`)
			end
			W.press("Next")
			W.step(0.4)
		end
		W.fire("Clue", { id = "k9", channel = "look", text = "There is no shadow under him.", private = true })
		W.fire("State", { customer = cust }, false)
		W.step(0.4)
		check(root:FindFirstChild("Row_clue_k9", true) ~= nil, tag .. ": a clue only I have is not in my book")
		if ch >= 2 then check(root:FindFirstChild("Margin", true) ~= nil, tag .. ": no line in the margin on day nine") else check(root:FindFirstChild("Margin", true) == nil, tag .. ": a margin line too early") end
		W.press("Journal")
		W.step(0.6)
		check(UI.current == nil, tag .. ": J does not close it")
		check(#W.errors == 0, tag .. ": " .. tostring(W.errors[1]))
	end
end
do -- nothing at all: a new game, no customer
	local W = Stub.new({ w = 1920, h = 1080, device = "gamepad" })
	local UI = scenes.boot(W, { phase = "Dawn", players = {}, upgrades = {} })
	W.fire("Open", "Journal", { tab = "wands" })
	W.step(1)
	for _ = 1, 8 do W.press("Prev") W.step(0.3) end
	check(UI.current == "Journal" and #W.errors == 0, "a new game: " .. tostring(W.errors[1]))
end
do -- every entry the writer has made has its own doodle
	local D, J = scenes and require("../../src/shared/Story/Journal"), nil
	local fs = require("@lune/fs")
	local src = fs.readFile("src/client/UI/JournalDoodles.luau")
	local function has(id) return string.find(src, "\t" .. id .. " = ", 1, true) or string.find(src, `["{id}"] = `, 1, true) end
	for _, l in { D.signs, D.tools, D.towns } do for _, e in l do check(has(e.id), "no doodle for " .. e.id) end end
	for _, e in D.people do check(has("p_" .. e.id), "no doodle for " .. e.id) end
end
print((if bad == 0 then "away_journal: all good" else bad .. " failed") .. `, {seenRows} entries looked at`)
if bad > 0 then process.exit(1) end
