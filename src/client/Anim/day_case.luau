--!nonstrict
-- THE COLLECTOR AND HIS CASE: he sets it on our counter, opens it, lays the wand in with two fingers, turns it round for us, shuts it, takes it away. Owner: day (used by folk_acts, characters).
-- Where his hands go: Shared/DayCase.hands, handed in by client/DayCase as Case.plan (this folder is pure and does not load Shared). attribute CaseAt = the middle of the case in his own space
local Case = { plan = nil :: any }
function Case.build(H: any, to: any, touch: any, A: any)
	local ss, wrist, pulse, noise = H.ss, H.wrist, H.pulse, H.noise
	return function(T: any, c: any)
		c.carrying = true
		A.idle(T, c)
		local m, t = c.m, c.at
		local spot = c.s.attr("CaseAt")
		if not m.chestCF or not spot or not Case.plan then return end
		local base = CFrame.new(spot) * CFrame.Angles(0, math.pi, 0)
		local kR, pR, kL, pL = Case.plan(t + 0.15 + 0.09 * (1 - ss(0.6, 0.9, t)))
		pR, pL = base * pR, base * pL
		local shR, shL = m.chestCF * m.sh.R, m.chestCF * m.sh.L
		-- an arm is as long as it is: for what is further he leans over the counter
		local far = math.max((pR - shR).Magnitude * kR, (pL - shL).Magnitude * kL)
		m.caseLean = (m.caseLean or 0) + (math.clamp((far - 1.30 * m.k) * 0.75 + (m.caseLean or 0) * 0.7, 0, 0.62) - (m.caseLean or 0)) * 0.12
		local lean = m.caseLean * (1 - 0.8 * ss(3.8, 4.4, t) * (1 - ss(5.9, 6.2, t))) -- he stands up straight behind it while we look
		T.hrx -= 0.35 * lean
		T.crx -= 0.75 * lean
		T.nrx += 0.55 * lean
		local up = Vector3.new(0, -0.14 + 0.12 * ss(1.5, 1.8, t) * (1 - ss(2.5, 2.8, t)), 0.04) -- measured (tools/day_caseshot): the arm of a real body ends a little above where it is sent
		touch(T, m, "R", kR, m.chestCF:PointToObjectSpace(pR + up), 0.8, -0.8, 0.35)
		touch(T, m, "L", kL, m.chestCF:PointToObjectSpace(pL + up), 0.8, -0.8, 0.35)
		local wand = pulse(t, 1.5, 1.8, 2.3, 2.45)
		local rest = ss(4.0, 4.5, t) * (1 - ss(6.0, 6.2, t))
		wrist(T, "R", 0.10 * kR, 0.15 * kR, 0.12 + (0.45 + 0.25 * wand - 0.25 * rest) * kR)
		wrist(T, "L", 0.10 * kL, 0.15 * kL, 0.12 + (0.45 - 0.25 * rest) * kL)
		-- eyes: on his work; on the wand a moment longer than he needs; then on us, to see whether we see
		local work = ss(0, 0.4, t) * (1 - ss(3.9, 4.4, t)) + ss(6.0, 6.3, t) * (1 - ss(7.3, 7.7, t))
		local fond = pulse(t, 2.35, 2.6, 2.85, 3.1) + pulse(t, 4.9, 5.2, 5.7, 6.0)
		T.nrx -= 0.26 * work + 0.16 * fond
		T.glanceP = -0.36 * work - 0.20 * fond
		T.smR += 0.55 * fond + 0.3 * rest
		T.smL += 0.55 * fond + 0.3 * rest
		T.brR += 0.35 * rest
		T.brL += 0.25 * rest
		T.nrx += 0.30 * rest * (1 - fond)
		T.nrz += 0.06 * fond + 0.04 * noise(t * 0.4, 3)
		T.hz -= 0.03 * pulse(t, 0.45, 0.6, 0.7, 0.9)
		T.shR -= 0.05 * pulse(t, 0.5, 0.62, 0.7, 0.9)
		T.shL -= 0.05 * pulse(t, 0.5, 0.62, 0.7, 0.9)
		T.stiff = 1.9
	end
end
return Case
