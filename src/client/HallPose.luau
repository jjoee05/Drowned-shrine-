--!nonstrict
-- PLAYERS AT THE TRADING TABLE AND AT THE CASES, as the others see them: on the stool, the seal pressed on the cloth, the hand across the table, bent to the glass. Owner: front.
-- Reads what server/HallSeats writes on the player. ActorRenderer asks once a frame for every friend: of(entry, cf, now, dt) → cf, anim, animT, lookAt (anim nil = nothing to say). Only the drawing moves; the character stays where it stands.
local M = { SHAKE = 2.5, SEAL = 1.1, BEND = 10.5, SLIDE = 3.2 }
local HEAD, CLOTH = CFrame.new(0, 4.35, -5.6), CFrame.new(0, 3.1, -2.5)
local function ease(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
function M.of(e, cf, now, dt)
	local a = e.attrs
	local chair = a:GetAttribute("Chair")
	local m = e.hall
	if not m then
		if not chair and not a:GetAttribute("AtCase") then return cf end
		m = { k = 0 }
		e.hall = m
	end
	if chair then m.chair = chair end
	local near = chair and (cf.Position - chair.Position).Magnitude < 9
	m.k = math.clamp(m.k + (if near then dt else -dt) * M.SLIDE, 0, 1)
	if m.k > 0 and m.chair then
		cf = cf:Lerp(m.chair, ease(m.k))
		if not near then return cf end
		local opp = a:GetAttribute("Opposite")
		local hand, t = a:GetAttribute("Hand"), now - (a:GetAttribute("HandAt") or 0)
		if hand == "shake" and t >= 0 and t < M.SHAKE then return cf, "tradeshake", t, m.chair * HEAD.Position end
		if (hand == "seal" or hand == "pull") and t >= 0 and t < M.SEAL then return cf, "tradeseal", t, m.chair * CLOTH.Position end
		m.sat = m.sat or now
		local q = (now + e.s.seed * 1.7) % 7 -- the cloth, and now and then the face across it
		return cf, "tradesit", now - m.sat, m.chair * (if opp and q > 4.4 then HEAD else CLOTH).Position
	end
	m.sat = nil
	local case = a:GetAttribute("AtCase")
	if case and (e.s.speed or 0) < 0.5 then
		m.bent = m.bent or now
		return cf, "casepeer", (now - m.bent) % M.BEND, case -- leans in, straightens, looks again
	end
	m.bent = nil
	return cf
end
return M
