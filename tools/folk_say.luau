--!nocheck
-- lune run tools/folk_say <out.json> : the words and times of a few lines, for tools/folk_say.py (so that the voices can be heard without Roblox). Owner: characters.
local fs, luau, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/serde")
local function mod(p) return luau.load(fs.readFile(p), { debugName = p })() end
local F, W, Way = mod("src/client/FolkVoice.luau"), mod("src/shared/FolkWords.luau"), mod("src/shared/PeopleWay.luau")
local out = {}
for _, l in {
	{ "wat", "Good evening. I'd like a wand, please.", nil }, { "nib", "Lovely! It's glowing! Thank you!", "jolly" }, { "strake", "How dare you! I have been standing here since noon.", "angry" }, { "ivy", "Um, excuse me. If it's no trouble.", "shy" },
	{ "nan", "Is that oak? Is it warm?", nil }, { "hob", "I'm sorry. I used to have one just like it.", "sad" }, { "bess", "Have you got one that doesn't argue?", nil }, { "sim", "Fine. That will do.", nil },
} do table.insert(out, F.plan(W, l[2], F.person(Way[l[1]], 1, l[1]), F.manner(l[2], l[3]), 6)) end
fs.writeFile(require("@lune/process").args[1], serde.encode("json", out))
