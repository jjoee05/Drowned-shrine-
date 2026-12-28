--!nocheck
-- lune run tools/tests/feel_poses → every action of the hands is well formed, smooth and stays in front of the eye. Owner: controls.
local process = require("@lune/process")
local P = require("../../src/client/Feel/Poses")
local n, bad = 0, 0
local function ok(c, what)
	n += 1
	if not c then
		bad += 1
		print("FAIL " .. what)
	end
end
for k, s in P.shapes do ok(#s == #P.joints * 2, "shape " .. k .. " has " .. #s) end
for k, p in P.right do ok(#p == P.count, "pose " .. k) end
for name, a in P.actions do
	ok(a.R or a.L, name .. " moves something")
	ok(not a.loop or a.loop[2] <= a.dur, name .. " loop")
	ok(not a.hold or a.hold < a.dur, name .. " hold")
	if a.at then
		local found = false
		for _, e in a.ev or {} do if e[2] == a.at then found = true end end
		ok(found, name .. ": at names an event")
	end
	for _, e in a.ev or {} do ok(e[1] < a.dur, name .. " event in time") end
	for side, keys in { R = a.R or false, L = a.L or false } do
		if not keys then continue end
		local abs = if side == "R" then a.absR else a.absL
		for i = 2, #keys do ok(keys[i][1] > keys[i - 1][1], name .. " keys in order") end
		ok(keys[#keys][1] <= a.dur, name .. " last key within the action")
		if abs then for i, k in keys do ok(k.x and k.y and k.z, `{name} {side} key {i} has a place`) end end
		for _, base in { P.right.wand, P.right.haft, P.right.none } do
			local last, worst, near = nil, 0, -9
			for t = 0, a.dur, 1 / 240 do
				local p = P.track(keys, a.dur, t, base, abs)
				if last then for i = 1, 3 do worst = math.max(worst, math.abs(p[i] - last[i])) end end
				near = math.max(near, p[3])
				last = p
			end
			ok(worst < 0.21, `{name} {side} never teleports ({worst})`)
			ok(near < -0.45, `{name} {side} stays in front of the eye ({near})`)
		end
		local e = P.track(keys, a.dur, a.dur, P.right.wand, abs)
		if not a.loop or a.loop[2] < a.dur then for i = 1, 3 do ok(math.abs(e[i] - P.right.wand[i]) < 1e-6 or keys[#keys][1] == a.dur, name .. " comes back to rest") end end
	end
end
ok(P.heldFor("wand_c").kind == "wand" and P.heldFor(nil).kind == "none" and P.heldFor("jam_jar").kind == "item", "held kinds")
print(`feel_poses: {n - bad}/{n} passed`)
process.exit(if bad > 0 then 1 else 0)
