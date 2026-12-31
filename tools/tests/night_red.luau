--!nocheck
-- lune run tools/tests/night_red [plain]   runs every night's own test under a red moon: can it still be won? Owner: nights.
local process = require("@lune/process")
local fs = require("@lune/fs")
local s = fs.readFile("tools/tests/missions_mock.luau")
fs.writeFile("tools/tests/_red_mock.luau", (string.gsub(s, "mod%.run%(ctx%)", "(function() ctx.flags = ctx.flags or {} ctx.flags.redMoon = \"now\" return mod.run(ctx) end)()")))
local u = string.gsub(fs.readFile("tools/tests/missions_util.luau"), "missions_mock", "_red_mock")
fs.writeFile("tools/tests/_red_util.luau", u)
for _, n in { "oak", "wood", "bridge", "church", "cliffs", "glade", "dragon" } do
	local t = string.gsub(fs.readFile("tools/tests/missions_" .. n .. ".luau"), "missions_util", "_red_util")
	fs.writeFile("tools/tests/_red_" .. n .. ".luau", t)
	local r = process.exec("lune", { "run", "tools/tests/_red_" .. n })
	local won, lost = select(2, string.gsub(r.stdout, "s  success", "")), select(2, string.gsub(r.stdout, "s  fail", ""))
	print(string.format("%-8s won %2d  lost %2d", n, won, lost))
	for l in string.gmatch(r.stdout, "[^\n]+") do if string.find(l, "THREAD ERROR") or string.find(l, "no warnings") then print("   ", string.sub(l, 1, 240)) end end
	fs.removeFile("tools/tests/_red_" .. n .. ".luau")
end
fs.removeFile("tools/tests/_red_mock.luau")
fs.removeFile("tools/tests/_red_util.luau")
