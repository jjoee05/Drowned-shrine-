--!nocheck
-- lune run tools/tests/away_noanomalies : Jamie, 28 Dec 18:50: "get rid of the anomalies completely". The code is out; this keeps it out: no file of the game may speak of the tests, the papers,
-- the watch's bell or a guilty customer again. (The last night, Missions/_finale_*, has lines of its own: its owner's.) Owner: cast.
local fs = require("@lune/fs")
local WORDS = { "Items%.anomalies", "guilty", "CallGuards", "UseTool", "toolsFor", "Story%.Clues", "honestPapers", "hushed_caught", "innocentsAccused", "\"Clue\"", "catHiss", "case%.flinch" }
local fails, files = 0, 0
local function walk(dir)
	for _, n in fs.readDir(dir) do
		local p = dir .. "/" .. n
		if fs.isDir(p) then if n ~= "gen" then walk(p) end
		elseif string.sub(n, -5) == ".luau" and not string.find(n, "^_finale") then
			files += 1
			local s = fs.readFile(p)
			for _, w in WORDS do if string.find(s, w) then fails += 1 print("FAIL " .. p .. " still has " .. w) end end
		end
	end
end
walk("src")
print(if fails == 0 then `away_noanomalies: all good, {files} files` else "away_noanomalies: " .. fails .. " FAILED")
if fails > 0 then require("@lune/process").exit(1) end
