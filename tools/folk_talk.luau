--!nocheck
-- lune run tools/folk_talk : do the hands and the head keep time with the words, and does he look at you while he speaks? Owner: characters.
local R = require("@lune/roblox")
local Pose = require("./folk_pose")
local FV, W, Way = Pose.load("src/client/FolkVoice.luau"), Pose.load("src/shared/FolkWords.luau"), Pose.load("src/shared/PeopleWay.luau")
local LINES = { { "Good evening. I would like a wand for my brother, please. He burns everything he cooks." }, { "Have you got one that doesn't argue? My last one never stopped talking!" }, { "How dare you! I have been standing here since noon.", "angry" }, { "Um, excuse me. If it's no trouble, I was wondering about the small one.", "shy" } }
local V, dt = R.Vector3.new, 1 / 60
local off, head, down, up, n, still = {}, {}, {}, 0, 0, 0
for i, who in Pose.people do
	local l = LINES[i % #LINES + 1]
	local P = Pose.new(who, { seed = i })
	P:play("idle")
	for _ = 1, 90 do P.s.lookAt = V(0.3, 5.1, -6) P:step(dt) end
	local plan = FV.plan(W, l[1], FV.person(Way[who], 1, who), FV.manner(l[1], l[2]), 6)
	local score, mem, tr = FV.score(plan), P.rig.mem, {}
	P:play("talk")
	for k = 0, math.floor((plan.len + 1) * 60) do
		local t = k * dt
		mem.voice, mem.line, mem.lineT, mem.tone, mem.asking = nil, nil, t, plan.manner, nil
		if t < plan.len then mem.voice = FV.at(plan, t) mem.line = score end
		P:step(dt)
		local S = P:solve()
		tr[k + 1] = { t = t, R = S.HandR.Position, L = S.HandL.Position, p = math.deg(math.asin(math.clamp(S.Head.LookVector.Y, -1, 1))), y = S.Head.Position.Y }
	end
	for _, q in tr do if q.t > 0.3 and q.t < plan.len then table.insert(down, { who, q.p, l[2] or "" }) end end
	for _, ph in score do
		n += 1
		-- the head's lowest point near the word
		local lo, at = 99, nil
		for _, q in tr do if math.abs(q.t - ph.hit) < 0.35 and q.p < lo then lo, at = q.p, q.t end end
		if at then table.insert(head, at - ph.hit) end
		-- the hand: when its quick way down ends
		for _, s in { "R", "L" } do
			local best, bt = 0, nil
			for k = 2, #tr do
				local v = (tr[k][s].Y - tr[k - 1][s].Y) / dt
				if math.abs(tr[k].t - ph.hit) < 0.35 and v < best then best, bt = v, tr[k].t end
			end
			if best < -0.8 and bt then up += 1 table.insert(off, bt - ph.hit) end
		end
	end
end
local function say(name, l)
	local m, s = 0, 0
	for _, x in l do m += x / #l end
	for _, x in l do s += (x - m) ^ 2 / #l end
	print(string.format("%-62s %6.3f  (+- %.3f, %d)", name, m, math.sqrt(s), #l))
end
say("the hand strikes, s after the hard word (a person: -0.1 to 0.05)", off)
say("the head dips, s after the hard word (a person: 0 to 0.1)", head)
print(string.format("%-62s %6.2f", "phrases with a gesture (a person: about half)", up / n))
local by = {}
for _, q in down do by[q[1]] = by[q[1]] or { 0, 0, q[3] } by[q[1]][1] += q[2] by[q[1]][2] += 1 end
local l = {}
for w, q in by do table.insert(l, { w, q[1] / q[2], q[3] }) end
table.sort(l, function(a, b) return a[2] < b[2] end)
local s = "head lowest while speaking, degrees:"
for i = 1, 10 do s ..= string.format(" %s %.0f%s", l[i][1], l[i][2], l[i][3] == "" and "" or "(" .. l[i][3] .. ")") end
print(s .. string.format("  ... %s %.0f", l[#l][1], l[#l][2]))
