--!nonstrict
-- The older gentleman in tweed (people/gent.py): the shared acting of _human, tuned for a real body. Owner: people.
local Human = require("./_human")
local CF, ANG = CFrame.new, CFrame.Angles
local function ss(a, b, x)
	x = math.clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
-- real arms work from the elbow: elbows stay by the ribs, hands meet at waist height, palms turn in or up
local function tweak(T, c, a)
	if a == "offer" then
		local k = ss(0, 0.55, c.at)
		T.axR, T.ayR, T.azR = T.axR + (-0.16 - T.axR) * k, T.ayR + (-0.80 - T.ayR) * k, T.azR + (-1.12 - T.azR) * k
		T.pxR, T.pyR, T.pzR = 0.22, -1, 0.75
		T.twR = -1.25 * k
		T.wrR = 0.16 * k
		T.grR = 0.02
	elseif a == "talk" then
		for _, h in { "R", "L" } do
			local up = math.clamp((T["ay" .. h] + 1.25) / 0.7, 0, 1) -- how far this hand is into a gesture
			T["ay" .. h] -= 0.34 * up
			T["px" .. h], T["py" .. h], T["pz" .. h] = 0.28, -1, 0.7
			T["tw" .. h] = T["tw" .. h] * (1 - up) - 0.55 * up
		end
	end
end
local persona = { breath = 1, energy = 0.8, sway = 0.8, stride = 0.95, swing = 0.8, fidgets = { "chin", "cuff", "hands" }, tweak = tweak }
local animate = Human.new(persona)
return function(rig, s, t, dt)
	rig.mem.persona = rig.mem.persona or persona
	animate(rig, s, t, dt)
	local P = rig.pose
	for _, h in { "R", "L" } do -- a turning palm turns the whole forearm, not only the wrist
		local hp = P["Hand" .. h]
		if hp then
			local _, tw = hp:ToEulerAnglesYXZ()
			P["LowerArm" .. h] = (P["LowerArm" .. h] or CF()) * ANG(0, tw * 0.5, 0)
			P["Hand" .. h] = ANG(0, -tw * 0.5, 0) * hp
		end
	end
	if s.attr("Held") and s.anim == "offer" then P.GripR = CF(0.02, 0.04, 0.02) * ANG(1.45, 0, 0.12) end -- laid across the open palm
end
