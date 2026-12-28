--!nocheck
-- Tiny test helper for the mission tests. T.case(name, worldOptions, missionId, setup(W), check(result, W), minutes?)
local process = require("@lune/process")
local Mock = require("./missions_mock")
local T = { bad = 0, n = 0 }
local cur = ""
function T.ok(v, what)
	T.n += 1
	if not v then
		T.bad += 1
		print("  FAIL " .. cur .. ": " .. what)
	end
end
function T.case(name, o, id, setup, check, minutes)
	local only = process.args[1]
	if only and not string.find(name, only, 1, true) then return end
	cur = name
	o.talk = process.args[2] ~= nil
	local t0 = os.clock()
	local W = Mock.world(o)
	W.flags = o.flags or {}
	o.flags = W.flags
	setup(W)
	local r = W.mission(id, minutes)
	local w = {}
	for _, x in W.warnings do table.insert(w, x) end
	T.ok(r ~= nil, "mission returned")
	T.ok(#w == 0, "no warnings, got " .. #w .. (w[1] and (": " .. string.sub(w[1], 1, 700)) or ""))
	if r then
		local m = {}
		for k, v in r.materials do table.insert(m, k .. "×" .. v) end
		for k, v in W.given do table.insert(m, "+" .. k .. "×" .. v) end
		table.sort(m)
		print(string.format("%-52s %3ds  %-8s %-5s dmg %3d  %s  [%.1fs]", name, W.took, r.success and "success" or "fail", r.why, W.dmgTaken, table.concat(m, " "), os.clock() - t0))
		if check then check(r, W) end
	end
	-- nothing left behind
	for _, p in W.players do T.ok(not W.root(p).Anchored, "player left anchored") end
	T.ok(#W.prompts == 0, "prompts left: " .. #W.prompts)
end
function T.done()
	print(string.format("%d checks, %d failed", T.n, T.bad))
	process.exit(T.bad > 0 and 1 or 0)
end
return T
