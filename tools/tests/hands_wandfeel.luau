--!nocheck
-- lune run tools/tests/hands_wandfeel : what a wand does to the hand (Shared/WandFeel): every core that exists has its own, no two are alike, nothing is too much, the grade and the wood are felt
local process, fs, luau, R = require("@lune/process"), require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local Mock = require("./mock")
local bad, n = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
local w = Mock.new({ quiet = true })
local Feel, Arts, Items = w.require("src/shared/WandFeel.luau"), w.require("src/shared/WandArts.luau"), w.require("src/shared/Items.luau")
local function half() return 0.5 end
local seen, count = {}, 0
for id, m in Items.materials do
	if m.kind == "core" or id == "none" then
		count += 1
		local a = Arts.of({ id = id, core = id, wood = "oak", rune = "none", grade = 50, temper = 0, aff = { power = 0, precision = 0, care = 0, mischief = 0, nature = 0 } })
		ok(Feel.cores[a.element] ~= nil, `{id}: no feel of its own ({a.element})`)
		seen[a.element] = true
	end
end
for e in Feel.cores do ok(seen[e], e .. ": nobody has it") end
local function sign(e) -- what a hand can tell apart, each on a scale of about 1
	local c, h, k = Feel.cast(e, { charge = 0, beat = 1, rate = 2.3, grade = 90 }, half), Feel.hit(e, 0.5), Feel.cores[e].hold
	local lo, hi, len = 0, 0, 0
	for _, p in c.pulses do lo += p[1] hi += p[2] len = math.max(len, p[3] + p[4]) end
	return { c.pitch, c.roll, c.back * 4, c.fov, c.arm * 2, lo * 1.5, hi, #c.pulses * 0.5, len * 5, h.shake * 4, #h.pulses * 0.5, k[2] / 8 }
end
local list = {}
for e in Feel.cores do table.insert(list, e) end
table.sort(list)
local least, pair = 9, ""
for i, a in list do for j = i + 1, #list do
	local p, q, d = sign(a), sign(list[j]), 0
	for k = 1, #p do d += (p[k] - q[k]) ^ 2 end
	d = math.sqrt(d)
	if d < least then least, pair = d, a .. " and " .. list[j] end
end end
ok(least > 0.75, string.format("too alike: %s (%.2f)", pair, least))
for _, e in list do
	local sum = { 0, 0 }
	for _, grade in { 5, 50, 99 } do for _, rate in { 0.8, 2.3, 6 } do for _, o in { { 0, 1 }, { 0, 2 }, { 0, 3 }, { 0.3, 0 }, { 1, 0 }, { 1, 0, true } } do for _ = 1, 20 do
		local c = Feel.cast(e, { charge = o[1], beat = o[2], perfect = o[3], rate = rate, grade = grade })
		ok(c.pitch >= 0 and c.pitch <= (if o[1] > 0 then Feel.MAX.heavy else Feel.MAX.light * 1.4) and math.abs(c.yaw) <= Feel.MAX.yaw and math.abs(c.roll) <= Feel.MAX.roll, e .. ": kicks too much")
		ok(c.arm >= 0.78 and c.arm <= 1.35 and c.back < 1, e .. ": the arm")
		for _, p in c.pulses do ok(p[1] >= 0 and p[1] <= 1 and p[2] >= 0 and p[2] <= 1 and p[3] > 0.02 and p[3] + p[4] < 0.7, e .. ": the motors") end
	end end end
		if grade ~= 50 then for _ = 1, 400 do sum[if grade == 5 then 1 else 2] += math.abs(Feel.cast(e, { charge = 0.5, rate = 2.3, grade = grade }).yaw) end end
	end
	ok(sum[1] > sum[2] * 1.1, e .. ": a bad wand jumps aside, a good one does not")
	local l, h, p = Feel.cast(e, { charge = 0, beat = 1, grade = 60 }, half), Feel.cast(e, { charge = 1, grade = 60 }, half), Feel.cast(e, { charge = 1, grade = 60, perfect = true }, half)
	ok(h.pitch > l.pitch * 1.5 and p.pitch < h.pitch, e .. ": a heavy is heavier, a perfect one cleaner")
	local m = 0
	for t = 0, 5, 0.05 do local q = Feel.hold(e, 1, t) m = math.max(m, math.abs(q.pitch), math.abs(q.yaw)) ok(q.low < 0.25 and q.high < 0.25, e .. ": hums too loud") end
	ok(m <= Feel.MAX.hold, e .. ": trembles too much to aim")
end
print(`   {count} cores, {#list} feels; the two most alike: {pair} ({string.format("%.2f", least)})`)
print(if bad == 0 then `hands_wandfeel: all good, {n} checks` else `hands_wandfeel: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
