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
	for _, h in { a.H or false, a.takesH and a.takesH[1] or false, a.takesH and a.takesH[2] or false } do -- the hand with a lantern in it
		if not h then continue end
		local last, worst = nil, 0
		for t = 0, a.dur, 1 / 240 do
			local p = P.track(h, a.dur, t, P.right.lantern, false)
			if last then for i = 1, 3 do worst = math.max(worst, math.abs(p[i] - last[i])) end end
			last = p
		end
		ok(worst < 0.1, `{name} H never teleports ({worst})`)
	end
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
-- a spell held: the hands live, never jump, and stay in front of the eye for as long as anybody holds it
local Hold = require("../../src/client/Feel/Hold")
for name in Hold.knows do
	local a = P.actions[name]
	ok(a.hold, name .. " can be held")
	for _, side in { 1, -1 } do
		if side == 1 and not a.R then continue end -- the other hand only goes along
		local base = P.track(if side == 1 then a.R else a.L, a.dur, a.hold, P.right[if side == 1 then "wand" else "none"], if side == 1 then a.absR else a.absL)
		local last, worst, turn, lo, hi, near = nil, 0, 0, 9, -9, -9
		for f = 0, 60 * 20 do
			local t = f / 60
			local p = table.clone(base)
			Hold.add(p, side, name, t, math.min(1, t / 0.3))
			for i = 1, P.count do ok(p[i] == p[i], name .. " NaN") end
			if last then
				for i = 1, 3 do worst = math.max(worst, math.abs(p[i] - last[i])) end
				for i = 4, 9 do turn = math.max(turn, math.abs(p[i] - last[i])) end
			end
			lo, hi, near = math.min(lo, p[2]), math.max(hi, p[2]), math.max(near, p[3])
			last = p
		end
		ok(worst < 0.06, `{name} {side} held: jumps {worst} in a frame`)
		ok(turn < 6.5, `{name} {side} held: turns {turn} degrees in a frame`)
		ok(hi - lo > 0.05, `{name} {side} held: a statue ({hi - lo})`)
		ok(near < -0.45, `{name} {side} held: in the eye ({near})`)
	end
end
-- the lantern while one stands: a minute of it never jumps, never freezes, keeps to its own side; and rests while there is something to do
do
	local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
	local function load(n) return luau.load(fs.readFile("src/client/Feel/" .. n .. ".luau"), { debugName = n, environment = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame, require = function(q) return load((string.gsub(q, "^%./", ""))) end }, { __index = getfenv() }) })() end
	local Carry = load("Carry")
	local seed = 5
	local function random() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
	local c = Carry.new(random)
	local last, worst, lo, hi, side, tilt = nil, 0, 9, -9, 9, 0
	local function run(seconds, quiet)
		for _ = 1, seconds * 60 do
			c:step(1 / 60, { phase = 0, amp = 0, run = 0, ahead = 0, side = 0, grounded = true, bob = 1 })
			local h = c:light(1 / 60, quiet)
			local p = table.clone(P.right.lantern)
			c:add(p, -1, 0.55, true)
			for i = 1, 9 do ok(p[i] == p[i], "lantern NaN") end
			if last then for i = 1, 3 do worst = math.max(worst, math.abs(p[i] - last[i])) end end
			lo, hi, side, tilt = math.min(lo, p[2]), math.max(hi, p[2]), math.min(side, p[1]), math.max(tilt, math.abs(h.X), math.abs(h.Z))
			last = p
		end
	end
	run(60)
	ok(worst < 0.03, `lantern jumps {worst}`)
	ok(hi - lo > 0.25, `lantern: a statue ({hi - lo})`)
	ok(side > 1.1, `lantern comes across to {side}`)
	ok(tilt > 0.05 and tilt < 0.5, `lantern swings {tilt}`)
	run(4, true)
	ok(math.abs(last[2] - P.right.lantern[2]) < 0.06, `lantern does not rest ({last[2]})`)
end
-- being carried: a gallop moves the arms, smoothly; one's own legs, a lift, standing and being put elsewhere do not count
do
	local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
	local function load(n) return luau.load(fs.readFile("src/client/Feel/" .. n .. ".luau"), { debugName = n, environment = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame, require = function(q) return load((string.gsub(q, "^%./", ""))) end }, { __index = getfenv() }) })() end
	local Riding = load("Riding")
	local function go(at, walking, seconds, rate)
		local r, last, worst, lo, hi, most = Riding.new(), nil, 0, 9, -9, 0
		for i = 1, seconds * rate do
			r:step(1 / rate, at(i / rate), walking)
			local p = table.clone(P.right.wand)
			r:add(p, 1)
			for q = 1, 9 do ok(p[q] == p[q], "riding NaN") end
			if last then for q = 1, 3 do worst = math.max(worst, math.abs(p[q] - last[q])) end end
			lo, hi, most, last = math.min(lo, p[2]), math.max(hi, p[2]), math.max(most, r.k), p
		end
		return worst, hi - lo, most, r
	end
	local function gallop(t) return R.CFrame.new(0, 5 + 0.42 * math.sin(t * 14.5), -62 * t) end
	for _, rate in { 60, 30, 20 } do
		local worst, swing, k = go(gallop, 0, 8, rate)
		ok(k > 0.95 and swing > 0.15, `a gallop at {rate}: {k}, moves {swing}`)
		ok(swing < 0.9 and worst < 0.14 * 60 / rate, `a gallop at {rate}: jumps {worst}, moves {swing}`)
	end
	local _, _, onFoot = go(function(t) return R.CFrame.new(0, 5, -22 * t) end, 22, 5, 60)
	local _, _, lift = go(function(t) return R.CFrame.new(0, 5 + 12 * t, 0) end, 0, 5, 60)
	local _, _, put = go(function(t) return R.CFrame.new(if t > 2 then 900 else 0, 5, 0) end, 0, 5, 60)
	ok(onFoot == 0 and lift == 0 and put < 0.05, `not riding: on foot {onFoot}, in a lift {lift}, put elsewhere {put}`)
end
-- what the hand does when a button is pressed on something (Hud): every prompt in the game finds a movement that exists
for text, want in { ["Pick up"] = "take", ["Take another wand"] = "take", ["Buy it: 40 coins"] = "take", ["Open the shop"] = "open", ["Go home"] = "open", ["Set off"] = "open", ["Speak to them"] = "greet", ["Stroke"] = "stroke", ["Read the label"] = "peer", ["Look closer"] = "peer", ["Give the wand"] = "", ["Make a wand"] = "reach" } do
	local got = P.handFor(text)
	ok(got == want, `{text}: {got}, not {want}`)
	ok(got == "" or P.actions[got], got .. " is a movement")
end
ok(P.heldFor("wand_c").kind == "wand" and P.heldFor(nil).kind == "none" and P.heldFor("jam_jar").kind == "item", "held kinds")
print(`feel_poses: {n - bad}/{n} passed`)
process.exit(if bad > 0 then 1 else 0)
