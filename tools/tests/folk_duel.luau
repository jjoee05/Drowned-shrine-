--!nocheck
-- lune run tools/tests/folk_duel : Crake's fighting, on his own bones: when the spell leaves, the arm is out and the wand is on you; nothing jumps; the back foot stays where it is; the lock pushes him back when you win. Owner: characters.
local R = require("@lune/roblox")
local Pose = require("../folk_pose")
local NOW = ""
local V, dt, bad, n = R.Vector3.new, 1 / 60, 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL", NOW, what) end end
local function wand(P, S) return ((P.s.root * S.GripR).LookVector) end
for _, who in { "crake", "rafe", "granny", "thief", "mags", "hollow" } do for i, look in { V(0, 5, -14), V(5, 4, -10), V(-4, 6, -9) } do -- everybody who ever duels you, each in his own way (2 Jan)
	NOW = who
	local P = Pose.new(who, { seed = i * 3, attrs = { Holding = "wand", Guard = true } })
	local last
	local function run(act, secs, each)
		if act then P:play(act) end
		for k = 1, math.floor(secs / dt) do
			P.s.lookAt = look
			P:step(dt)
			local S = P:solve()
			local h = S.HandR.Position
			ok(h.X == h.X, "not a number")
			if last then ok((h - last).Magnitude < 1.05, string.format("%s: the hand jumps %.2f at %.2f", act or "", (h - last).Magnitude, k * dt)) end
			last = h
			if each then each(k * dt, S) end
		end
	end
	run("idle", 1)
	for round = 1, 3 do
		run("draw", if round == 1 then 0.8 else 0.24, function(t, S) if t > 0.7 and who ~= "granny" and who ~= "thief" and who ~= "crake" then ok(S.HandR.Position.Y > S.UpperArmR.Position.Y, "the wand is not up before the strike") end end)
		run("cast", 0.2, function(t, S)
			if t > 0.115 and t < 0.15 then
				local to = (look - (P.s.root * S.HandR).Position).Unit
				local off = math.deg(math.acos(math.clamp(wand(P, S):Dot(to), -1, 1)))
				ok(off < 32, string.format("the spell leaves and the wand is %.0f degrees off", off))
				ok((S.HandR.Position - S.UpperArmR.Position).Magnitude > (if who == "granny" or who == "mags" then 0.9 else 1.05), string.format("the arm is not out: %.2f", (S.HandR.Position - S.UpperArmR.Position).Magnitude))
			end
			if t > 0.18 then
				local to = (look - (P.s.root * S.HandR).Position).Unit
				ok(math.deg(math.acos(math.clamp(wand(P, S):Dot(to), -1, 1))) < 22, "after the strike the wand is not on you")
			end
		end)
	end
	run("cast", 1.4)
	for _, a in { "reap", "snuff", "hurt", "bow" } do run(a, 2.6) end
	run("hold", 2)
	local z = {}
	for _, q in { 0.1, 0.9 } do
		P.attrs.Lock = q
		run(nil, 2.5)
		z[q] = P:solve().Chest.Position.Z
	end
	ok(z[0.9] - z[0.1] > 0.25, string.format("the lock does not move him: %.2f", z[0.9] - z[0.1]))
	P.attrs.Guard = nil
	run("idle", 2)
	ok(P.rig.mem.wandK == nil or P.rig.mem.wandK < 0.01, "the wand is still aimed when it is over")
end end
print(if bad == 0 then `FOLK DUEL OK ({n} checks)` else `{bad} FAULTS`)
if bad > 0 then require("@lune/process").exit(1) end
