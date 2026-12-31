--!nonstrict
-- THE CASE WITH SEVEN HOLLOWS: the Inspector takes it out, opens it on his arm, holds the new sliver to the light longer than he needs to, lays it in its place, and turns the case round: this many, and this many still empty. Owner: day.
-- Pure. His body: Case.build (used by folk_acts, characters). The things: client/DaySeven. What it counts: Shared/DaySeven. Strip: tools/day_sevenshot. Places as in day_sheet: from the middle between his shoulders, x = his right, y = up, z = behind him
local Sheet = require("./day_sheet")
local sm = Sheet.sm
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, clamp = math.sin, math.pi, math.clamp
local Case = { LAID = 3.62, SHOWN = 4.95, LOWER = 10.1, LONG = 11 }
Case.SLOT = { dragon = V3(0, 0.045, 0), none = V3(0, 0.045, 0) } -- none: there is nothing new; his fingers lie on the one in the middle
for i, id in { "oak", "wood", "bridge", "glade", "church", "cliffs" } do local a = (i - 1) * pi / 3 - pi / 2 Case.SLOT[id] = V3(0.262 * math.cos(a), 0.045, 0.262 * sin(a)) end
function Case.board(t: number): (number, Vector3, CFrame) -- how much of his left arm it takes, where that hand is, how the case is turned
	local up, down = sm(0.05, 0.8, t), sm(Case.LOWER, Case.LOWER + 0.8, t)
	local show = sm(4.0, Case.SHOWN, t)
	local p = V3(-0.16, -0.90, -0.92):Lerp(V3(-0.56, -1.02 + 0.10 * sin(pi * show) * (1 - show), -1.14), show)
	local pitch = 0.30 + 0.72 * sm(4.0, 4.5, t)
	return up * (1 - down), p, A(0, -pi * sm(4.15, Case.SHOWN, t) + 0.20 * show, 0) * A(pitch, 0, 0.04 * (1 - show))
end
function Case.lid(t: number): number -- radians
	local o = sm(0.95, 1.45, t) * (1 + (if t > 1.45 and t < 3 then 0.05 * math.exp(-(t - 1.45) * 5) * sin((t - 1.45) * 17) else 0))
	return (1.95 + 0.60 * sm(4.2, 5.0, t)) * o * (1 - sm(9.55, 9.9, t) ^ 1.5)
end
function Case.hold(t: number): Vector3 return V3(-0.08, -0.13, 0.12):Lerp(V3(-0.05, -0.42, 0.24), sm(4.0, 4.5, t)) end
local COAT, LIGHT = V3(-0.02, -0.62, -0.46), V3(0.34, -0.10, -0.92)
function Case.right(t: number, slot: Vector3, board: CFrame?, still: boolean?): (number, Vector3) -- still: nothing new. One finger goes round the hollows, counting, and stays on the one in the middle
	local _, p, r = Case.board(t)
	local B = board or CF(p) * r * CF(-Case.hold(t))
	local q
	if t < 1.55 then -- the lid: under its free edge, up with it, let go
		local a = math.min(1.1, Case.lid(t))
		q = B * V3(0.10, 0.10 + 0.80 * sin(a), -0.40 + 0.84 * math.cos(a))
		return sm(0.35, 0.85, t), if still then q else q:Lerp(COAT, sm(1.35, 1.85, t))
	end
	local at = B * (slot + V3(0, 0.10, 0.02))
	if still and t <= 5 then
		local a = 0.5 * pi - 1.55 * pi * sm(1.75, 3.05, t) -- from the nearest one round to the far side
		local ring = V3(0.262 * math.cos(a), 0.10 + 0.018 * math.abs(sin(a * 3)), 0.262 * sin(a)) -- it dips into each
		local over = (B * V3(0.10, 0.10 + 0.80 * sin(1.1), -0.40 + 0.84 * math.cos(1.1))):Lerp(B * ring, sm(1.5, 1.85, t))
		return 1 - sm(3.9, 4.4, t), over:Lerp(B * V3(0, 0.105, 0.01), sm(3.05, 3.4, t))
	end
	if t < 1.9 then q = (B * V3(0.10, 0.8, 0)):Lerp(COAT, sm(1.4, 1.9, t))
	elseif t < 2.95 then q = COAT:Lerp(LIGHT, sm(1.98, 2.45, t)) + V3(0, 0.02 * sin(t * 2.2), 0)
	elseif t < 3.72 then q = LIGHT:Lerp(at + V3(0, 0.25, 0), sm(2.95, 3.3, t)):Lerp(at, sm(3.22, 3.5, t))
	else q = at:Lerp(at + V3(0.12, 0.35, 0.1), sm(3.72, 3.95, t)) end
	local close = sm(9.2, 9.5, t) * (1 - sm(9.9, 10.2, t)) -- and one hand comes back to shut it
	if t > 5 then return close, B * V3(0.0, 0.30, -0.42) end
	return 1 - sm(3.9, 4.4, t), q
end
-- the case and the new sliver, from where his hands really are
function Case.place(handL: CFrame, handR: CFrame, face: CFrame, t: number, slot: Vector3): (CFrame, CFrame?)
	local k, _, r = Case.board(t)
	local hang = A(0, 0.1, 0) * A(1.45, 0, 0) * A(0, 0, -1.5)
	local board = CF(handL * V3(0, -0.10, 0)) * (face * hang:Lerp(r, k)) * CF(-(V3(-0.30, 0, 0.1):Lerp(Case.hold(t), k)))
	if t < 1.95 then return board, nil end
	local lies = CF(slot)
	if t >= Case.LAID then return board, lies end
	local p = board:PointToObjectSpace(handR * V3(-0.02, -0.40, -0.04)) -- between finger and thumb
	local near = sm(3.3, Case.LAID, t)
	return board, (CF(p) * A(0.9 * sm(2.2, 2.5, t) * (1 - sm(2.95, 3.4, t)), 0.9 * sin(t * 1.4) * (1 - near), 0)):Lerp(lies, near)
end
function Case.build(H: any, to: any, touch: any, A_: any, from: number?)
	local ss, wrist, pulse, noise = H.ss, H.wrist, H.pulse, H.noise
	return function(T: any, c: any)
		c.carrying = true
		A_.idle(T, c)
		local m, t = c.m, c.at + (from or 0)
		if not m.chestCF then return end
		local still = c.s.attr("Seven") == "none"
		local slot = Case.SLOT[c.s.attr("Seven") or "oak"] or Case.SLOT.oak
		local mid = (m.chestCF * m.sh.R):Lerp(m.chestCF * m.sh.L, 0.5)
		local kL, pL = Case.board(t + 0.09)
		local real = nil
		if m.handL and t > 0.5 then real = CF(-mid + m.handL * V3(0, -0.10, 0)) * select(3, Case.board(t)) * CF(-Case.hold(t)) end
		local kR, pR = Case.right(t + 0.14, slot, real, still)
		touch(T, m, "L", kL, m.chestCF:PointToObjectSpace(mid + pL), 0.55, -1, 0.35)
		wrist(T, "L", 0.10 * kL, 1.15 * kL, 0.12 + 0.24 * kL)
		if kR > 0 then
			touch(T, m, "R", kR, m.chestCF:PointToObjectSpace(mid + pR + V3(0, 0.10, 0.04)), 0.9, -0.7, 0.35)
			wrist(T, "R", -0.10 * kR, 0.05, 0.12 + 0.60 * kR)
		end
		local work = ss(0.3, 0.8, t) * (1 - ss(4.0, 4.6, t))
		local fond = if still then 0.6 * pulse(t, 3.1, 3.4, 3.8, 4.2) else pulse(t, 2.1, 2.45, 2.95, 3.2) -- it is held to the light longer than anybody needs
		T.nrx -= 0.30 * work * (1 - 0.8 * fond)
		T.nrz += 0.10 * fond + 0.05 * noise(t * 0.5, 4)
		T.glanceP = -0.40 * work * (1 - 0.7 * fond)
		T.crx -= 0.06 * work
		T.lid += 0.20 * fond
		T.brR += 0.5 * fond
		T.brL += 0.3 * fond
		T.jaw = math.max(T.jaw, 0.16 * fond)
		T.smR += 0.35 * fond + 0.25 * ss(4.8, 5.4, t) * (1 - ss(8.6, 9.2, t))
		T.stiff = 1.6 + 0.5 * pulse(t, 0.9, 1.0, 1.5, 1.7)
	end
end
return Case
