--!nocheck
-- lune run tools/folk_stop : what happens when somebody walks up and stops. A person sets the last foot beside the other, the weight runs on a little and comes back, the arms swing out, and only then he stands. Owner: characters.
local R = require("@lune/roblox")
local Pose = require("./folk_pose")
local dt, sum, V = 1 / 60, {}, R.Vector3.new
local function note(k, x) sum[k] = sum[k] or {} table.insert(sum[k], x) end
for i, w in { "wat", "bess", "granny", "hob", "strake", "nib", "moll", "avery" } do for off = 0, 3 do
	local P = Pose.new(w, { seed = i * 5 + off })
	local pace, stop = P.s.who.pace, 2.2 + off * 0.13
	P:play("walk")
	local tr = {}
	for n = 1, 60 * 5 do
		local t = n * dt
		local left = stop - t
		P.s.speed = if left > 0 then pace * math.clamp(left / 0.55, 0.12, 1) else math.max(0, P.s.speed - 14 * dt)
		if left <= 0 and P.s.anim == "walk" then P:play("idle") end
		P.s.lookAt = P.s.root * V(0.4, 5, -7)
		P:step(dt)
		local W = P:solve()
		local x = P.rig.mem.x
		tr[n] = { t = t - stop, root = P.s.root.Position, chest = (P.s.root * W.Chest).Position, hand = (P.s.root * W.HandR).Position, fr = (P.s.root * W.FootR).Position, fl = (P.s.root * W.FootL).Position, lean = -select(1, W.Chest:ToEulerAnglesYXZ()) }
	end
	local e = tr[#tr]
	-- the chest: how far past its resting place it runs (forward is -Z)
	local over, hands, feet, gap, lastStep = -9, 0, 0, 0, 0
	for n, q in tr do if q.t > -0.05 and q.t < 1.5 then
		over = math.max(over, e.chest.Z - q.chest.Z)
		local p = tr[n - 1]
		for _, k in { "fr", "fl" } do if (q[k] - p[k]).Magnitude / dt > 0.35 then feet = math.max(feet, q.t) end end
		if (q.hand - p.hand).Magnitude / dt > 0.3 then hands = q.t end
	end end
	note("chest runs on past its place, studs (a person 0.10 to 0.20)", over)
	note("last foot set down, s after he has stopped (a person 0 to 0.3)", feet)
	note("hands come to rest, s after (a person 0.4 to 0.8)", hands)
	note("feet end one before the other by, studs (a person under 0.5)", math.abs(e.fr.Z - e.fl.Z))
end end
for k, l in sum do
	local m, lo, hi = 0, 99, -99
	for _, x in l do m += x / #l lo, hi = math.min(lo, x), math.max(hi, x) end
	print(string.format("%-66s %6.2f  (%.2f to %.2f)", k, m, lo, hi))
end
