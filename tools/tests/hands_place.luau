--!nocheck
-- ../bin/lune run tools/tests/hands_place : a wand is made where the player is (Shared/WorkPlace), and every place has the same marks at the same distances, so that no hand misses. Owner: hands
local process, fs, serde = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
local P = require("../../src/shared/WorkPlace")
local n, bad = 0, 0
local function ok(v, m) n += 1 if not v then bad += 1 print("FAIL " .. m) end end
ok(P.of({ stage = 1 }) ~= "Workroom" and P.of(nil) ~= "Workroom", "on the road there is no room")
ok(P.of({ stage = 2 }) ~= "Workroom", "the wagon in the lane has none either")
for s = 3, 6 do ok(P.of({ stage = s }) == "Workroom", "a shop has a back room: " .. s) end
local function ws(t) return { FindFirstChild = function(_, k) return t[k] end } end
ok(P.find(ws({ Workroom = 1, Workcart = 2 }), { stage = 1 }) == 2 and P.find(ws({ Workroom = 1, Workcart = 2 }), { stage = 4 }) == 1, "the true one first")
ok(P.find(ws({ Workroom = 1 }), { stage = 1 }) == 1 and P.find(ws({}), { stage = 1 }) == nil, "else what there is")
local function read(name)
	local m = serde.decode("json", fs.readFile(`build/maps/{name}.json`))
	local t, o = {}, nil
	for _, k in m.markers do if k.name == "Origin" then o = k.cf end end
	for _, k in m.markers do local c = table.clone(k.cf) for i = 1, 3 do c[i] -= o[i] end t[k.name] = c end
	return t, m
end
local base = read("Workroom")
for _, name in P.ALL do
	local t, m = read(name)
	for k, c in base do
		ok(t[k] ~= nil, `{name}: {k} is missing`)
		if t[k] then for i, v in c do ok(math.abs(v - t[k][i]) < 0.01, `{name}: {k} stands elsewhere`) end end
	end
	ok(#m.lights >= 8, name .. ": somebody lit it")
	local src = fs.readFile(`world/{if fs.isFile("world/" .. name .. ".luau") then name else "Workcart"}.luau`)
	ok(string.find(src, '"Coals"', 1, true) and string.find(src, '"Scale", S', 1, true), name .. ": coals and scale")
end
print(if bad == 0 then `hands_place: all good, {n} checks` else `hands_place: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
