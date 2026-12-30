--!nocheck
-- lune run tools/tests/folk_gaze : what people notice (client/FolkGaze). Owner: characters.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local G = luau.load(fs.readFile("src/client/FolkGaze.luau"), { debugName = "FolkGaze", environment = setmetatable({ Vector3 = R.Vector3 }, { __index = getfenv() }) })()
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local V = R.Vector3.new
local function person(x, z, at, seed)
	return { cf = R.CFrame.lookAt(V(x, 0, z), at), rig = { person = "wat" }, s = { speed = 0, seed = seed }, attrs = { at = {}, GetAttribute = function(self, k) return self.at[k] end } }
end
local till = V(0, 0, 0)
local first, second, third = person(0, 8, till, 3), person(4, 10, till, 14), person(8, 12, till, 27)
local live = { a = first, b = second, c = third }
first.attrs.at.Wants = "Lights candles"
local me = { { eyes = V(0, 4.7, 0), hand = V(0.7, 3.3, 1.6), wand = true } }
local function watch(e, s)
	local seen = {}
	for i = 1, s * 7 do
		now = (now or 100) + 1 / 7
		G.think(live, me, now)
		local w = G.what(e)
		seen[w] = (seen[w] or 0) + 1
	end
	for k, v in seen do seen[k] = v / (s * 7) end
	return seen
end
local w = watch(first, 90)
check((w.wand or 0) > 0.2 and (w.wand or 0) < 0.6 and (w.you or 0) > 0.35, `at the counter: wand {w.wand}, you {w.you}`)
me[1].wand = false check(watch(first, 20).wand == nil, "looks at a wand that is not there") me[1].wand = true
w = watch(second, 90) check((w.about or 0) > 0.15 and (w.you or 0) < 0.75, "the queue stares") 
G.talking("a") w = watch(second, 200) check((w.speaker or 0) > 0.55, "nobody listens to who is speaking: " .. tostring(w.speaker)) G.talking(nil)
local was = third.cf third.cf = R.CFrame.new(-6, 0, 4) third.s.speed = 4 w = watch(second, 200) check((w.comer or 0) > 0.1, "nobody sees who is coming") third.s.speed, third.cf = 0, was
G.think(live, me, now) check(not G.start(second, now), "frightened of nothing")
first.attrs.at.Anim = "hurt" now += 0.1 G.think(live, me, now)
local jumps = {}
for i = 1, 60 do local t = now + i / 60 for k, e in live do if not jumps[k] and G.start(e, t) then jumps[k] = i / 60 end end end
check(jumps.b and jumps.c and jumps.b < 0.5 and jumps.c < 0.6 and jumps.b ~= jumps.c, "they do not jump, or all at once") check(jumps.a == nil, "he jumps at himself")
now += 1 G.think(live, me, now) check(G.what(second) == "bang", "nobody looks where the bang was")
now += 5 G.think(live, me, now) check(G.what(second) ~= "bang" and not G.start(second, now), "still frightened")
print(if bad == 0 then `FOLK GAZE OK ({n} checks)` else `{bad} of {n} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
