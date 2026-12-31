--!nonstrict
-- FINGERS: five of them, each with a knuckle and a middle joint, and none doing quite what its neighbour does (tools/folk_hand.py puts them on). Bodies that have none are left alone. Owner: characters.
-- Fingers.set(set, side, e, curl, o): curl 0 open .. 1 round something thin. o.point = the first finger stays out (0..1), o.pinch = thumb and first two on a pen (0..1), o.life = a little of its own (radians)
local Fingers = {}
local V3, AX = Vector3.new, CFrame.fromAxisAngle
local ANG = CFrame.Angles
-- how a hand hangs when nobody thinks of it, how it closes: { knuckle at rest, knuckle more when closed, middle at rest, middle more }
local F = {
	{ "Index", 0.10, 1.00, 0.16, 1.22, 0.05 },
	{ "Middle", 0.17, 1.03, 0.22, 1.25, 0.00 },
	{ "Ring", 0.23, 1.02, 0.28, 1.22, -0.035 },
	{ "Pinky", 0.27, 1.00, 0.30, 1.12, -0.08 },
}
-- the thumb's own axes (Shared/HandBones), turned into a hanging hand's: towards the fingers
local T1, T2 = V3(-0.846, 0.016, 0.534).Unit, V3(-0.689, 0.180, 0.702).Unit
function Fingers.set(set: any, side: string, e: number, curl: number, o: any)
	local g = math.clamp(curl, -0.15, 1.05)
	local life, point, pinch = o.life or 0, o.point or 0, o.pinch or 0
	for i, f in F do
		local a = g
		if i == 1 then a = g * (1 - point) - 0.10 * point else a = g + (0.95 - g) * point * 0.92 end
		local k1, k2 = f[2] + f[3] * a, f[4] + f[5] * a
		if pinch > 0 then
			local p1 = if i == 1 then 0.80 elseif i == 2 then 0.92 elseif i == 3 then 1.05 else 1.10
			local p2 = if i == 1 then 0.62 elseif i == 2 then 0.85 elseif i == 3 then 1.10 else 1.15
			k1, k2 = k1 + (p1 - k1) * pinch, k2 + (p2 - k2) * pinch
		end
		local w = life * math.sin(o.t * (0.53 + 0.11 * i) + i * 1.9 + (if e > 0 then 0 else 2.6))
		local open = f[6] * (1 - math.clamp(g * 1.4, 0, 1)) -- they spread a little when the hand is open
		set(f[1] .. "1" .. side, ANG(open, 0, 0) * ANG(0, 0, -e * (k1 + w)))
		set(f[1] .. "2" .. side, ANG(0, 0, -e * math.max(0, k2 + w * 0.7)))
	end
	local t1, t2 = -0.42 + 0.95 * g + 0.30 * point, 0.02 + 0.72 * g + 0.40 * point -- at rest it stands off a little
	t1, t2 = t1 + (0.55 - t1) * pinch, t2 + (0.40 - t2) * pinch
	local a1, a2 = T1, T2
	if e < 0 then a1, a2 = V3(T1.X, -T1.Y, -T1.Z), V3(T2.X, -T2.Y, -T2.Z) end
	set("Thumb1" .. side, AX(a1, t1))
	set("Thumb2" .. side, AX(a2, t2))
end
return Fingers
