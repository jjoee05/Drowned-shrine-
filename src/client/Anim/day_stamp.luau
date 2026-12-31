--!nonstrict
-- THE INSPECTOR AT WORK: the board on his left arm, pen, breath on the stamp, down, and round it goes for us to see. Owner: day (used by folk_acts, characters). Where the hands go: day_sheet
local Plan = require("./day_sheet")
local Stamp = { SHOWN = Plan.SHOWN }
-- from = seconds into it at the start: "stamped" is the same movement from where the board has come round, so that he can speak meanwhile
function Stamp.build(H: any, to: any, touch: any, A: any, from: number?)
	local ss, wrist, pulse, noise = H.ss, H.wrist, H.pulse, H.noise
	return function(T: any, c: any)
		c.carrying = true
		A.idle(T, c)
		local m, t = c.m, c.at + (from or 0)
		if not m.chestCF then return end
		local shR, shL = m.chestCF * m.sh.R, m.chestCF * m.sh.L
		local mid = shR:Lerp(shL, 0.5)
		local early = 0.09 -- the hand is a little behind what it is told
		local kL, pL = Plan.board(t + early)
		local real = nil
		if m.handL then real = CFrame.new(-mid + m.handL * Vector3.new(0, -0.10, 0)) * select(3, Plan.board(t)) * CFrame.new(-Plan.hold(t)) end -- where the board has got to: the stamp comes down on that
		local kR, pR = Plan.right(t + 0.15, if t > 0.5 then real else nil)
		touch(T, m, "L", kL, m.chestCF:PointToObjectSpace(mid + pL), 0.55, -1, 0.35)
		wrist(T, "L", 0.10 * kL, 1.15 * kL, 0.12 + 0.30 * kL)
		if kR > 0 then
			touch(T, m, "R", kR, m.chestCF:PointToObjectSpace(mid + pR + Vector3.new(0, 0.08, 0.03)), 0.9, -0.7, 0.35)
			wrist(T, "R", -0.15 * kR, 0.05, 0.12 + 0.68 * kR)
		end
		local work = ss(0.2, 0.8, t) * (1 - ss(4.0, 4.6, t))
		local breath = pulse(t, 2.66, 2.80, 2.92, 3.02)
		local hit = pulse(t, 3.38, 3.54, 3.62, 3.95)
		-- eyes on the paper; then on us, to see how we take it
		T.nrx -= 0.34 * work * (1 - 0.7 * breath)
		T.glanceP, T.glanceY = -0.42 * work * (1 - breath), 0.05 * work
		T.crx -= 0.07 * work + 0.10 * hit
		T.cry -= 0.10 * hit
		T.hy -= 0.03 * hit
		T.shR += 0.06 * pulse(t, 3.05, 3.25, 3.34, 3.48) - 0.05 * hit
		T.jaw = math.max(T.jaw, 0.40 * breath)
		T.brR += 0.35 * breath + 0.45 * pulse(t, 4.6, 5.0, 5.8, 6.4)
		T.lid -= 0.12 * work + 0.5 * pulse(t, 3.48, 3.54, 3.58, 3.70)
		T.nrz += 0.05 * noise(t * 0.5, 4) + 0.07 * pulse(t, 4.6, 5.1, 7.5, 8.4)
		T.stiff = 1.4 + 2.4 * pulse(t, 2.98, 3.06, 3.45, 3.7) + 0.7 * pulse(t, 0.85, 0.95, 1.85, 2.0)
	end
end
return Stamp
