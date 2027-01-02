--!nocheck
-- lune run tools/tests/folk_wait   who stands behind the bench at the cart while a wand is made (server/InspectStage.who): only people who are really there. Owner: characters.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local src = fs.readFile("src/server/InspectStage.luau")
local a = string.find(src, "function InspectStage.who", 1, true)
local b = string.find(src, "function InspectStage.waiting", a, true)
local who = luau.load("local InspectStage = {}\n" .. string.sub(src, a, b - 1) .. "\nreturn InspectStage.who")()
local bad = 0
local function is(what, d, want)
	local l = {}
	for i = 1, 4 do if who(d)[i] then table.insert(l, i) end end
	if table.concat(l, ",") ~= want then bad += 1 print("FAIL " .. what .. ": " .. table.concat(l, ",") .. " not " .. want) end
end
is("in the morning nobody", { phase = "Dawn", customersLeft = 4 }, "")
is("the first wand: Ambrose alone", { phase = "Day", customer = { id = "ambrose" }, customersLeft = 1 }, "1")
is("the second: one", { phase = "Day", customer = { id = "c1_7" }, customersLeft = 0 }, "2")
is("a full queue: three", { phase = "Day", customer = { id = "c1_7" }, customersLeft = 9 }, "2,3,4")
is("nobody left", { phase = "Day", customersLeft = 0 }, "")
local map = fs.readFile("world/Workcart.luau")
for _, n in { "still_ambrose", "still_baker", "still_lamplighter", "still_tinker" } do if not string.find(map, n, 1, true) then bad += 1 print("FAIL not in the map: " .. n) end end
print(if bad == 0 then "FOLK WAIT OK" else `folk_wait: {bad} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
