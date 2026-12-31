--!nonstrict
-- THE INSPECTOR'S WORD, at the counter instead of on a page: he has the day on a board on his arm, writes the last line, breathes on his stamp, brings it down, and turns the board round so that we can see. Pure numbers. Owner: day.
-- His body: client/Anim/day_stamp. The things in his hands: client/DaySheet. When: Shared/DaySheet. Model: art/models/day_sheet.mjs. Strip: tools/day_sheetshot
--   places are measured from the middle between his shoulders, in studs of a body of ordinary size: x = his right, y = up, z = behind him. The board: lying flat its writing looks up, its top is away from him
local Sheet = { DOWN = 3.55, SHOWN = 4.75, LOWER = 9.0, LONG = 10.0, HOLD = Vector3.new(-0.10, -0.09, 0.22) }
local clamp, exp, sin, pi = math.clamp, math.exp, math.sin, math.pi
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
Sheet.sm = sm
Sheet.INK = { "#5b3a2a", "#2c4660", "#1f5a3b", "#7a1f24", "#9a6410" } -- by stars: brown, blue, green, red, gold
-- the board: how much of him is busy with it (k), where his left hand is, how it is turned
function Sheet.board(t: number): (number, Vector3, CFrame)
	local up, down = sm(0.05, 0.75, t), sm(Sheet.LOWER, Sheet.LOWER + 0.8, t)
	local show = sm(3.95, Sheet.SHOWN, t)
	local hit = if t > Sheet.DOWN then 0.075 * exp(-(t - Sheet.DOWN) * 9) * math.cos((t - Sheet.DOWN) * 15) else 0 -- his arm gives under the stamp
	local p = V3(-0.16, -1.02 - hit, -0.92):Lerp(V3(-0.30, -0.86 + 0.10 * sin(pi * show) * (1 - show), -1.18), show)
	local pitch = 0.42 + (1.36 - 0.42) * sm(3.95, 4.35, t)
	return up * (1 - down), p, A(0, -pi * sm(4.15, Sheet.SHOWN, t) + 0.22 * show, 0) * A(pitch, 0, 0.05 * (1 - show))
end
function Sheet.hold(t: number): Vector3 return Sheet.HOLD:Lerp(V3(-0.06, -0.42, 0.37), sm(3.95, 4.4, t)) end -- where on the board that hand is: under it, then at its foot, behind
-- his right hand, in the board's own space (true) or in the room's (false); and what is in it
local POCKET, MOUTH = V3(0.30, -1.30, -0.34), V3(0.10, 0.10, -0.66)
function Sheet.right(t: number, board: CFrame?): (number, Vector3, string?) -- board = where it really is
	local _, p, r = Sheet.board(t)
	local B = board or CF(p) * r * CF(-Sheet.hold(t))
	if t < 2.0 then -- the pen: along the last line, and a stroke under it
		local w = sm(0.95, 1.65, t)
		local x = -0.20 + 0.36 * w + 0.018 * sin(t * 31) * sm(0.9, 1, t) * (1 - sm(1.6, 1.7, t)) - 0.30 * sm(1.66, 1.74, t) + 0.30 * sm(1.76, 1.92, t)
		local lift = 0.16 * (1 - sm(0.7, 0.93, t)) + 0.04 * sm(1.63, 1.67, t) * (1 - sm(1.74, 1.77, t)) + 0.012 * math.abs(sin(t * 23)) + 0.22 * sm(1.9, 2.0, t)
		return sm(0.25, 0.8, t), B * V3(x - 0.10, 0.13 + lift, 0.40 + 0.02 * sin(t * 27)), "Pen"
	end
	local on = B * V3(-0.20, 0.17, -0.12)
	local over = B * V3(0.05, 0.86, 0.0)
	local q
	if t < 2.35 then q = (B * V3(0.22, 0.33, 0.13)):Lerp(POCKET, sm(2.0, 2.35, t))
	elseif t < 2.85 then q = POCKET:Lerp(MOUTH, sm(2.4, 2.78, t))
	elseif t < 3.22 then q = MOUTH:Lerp(over, sm(2.98, 3.2, t))
	elseif t < 3.66 then q = over:Lerp(on, clamp((t - 3.22) / 0.14, 0, 1) ^ 1.6)
	else q = on:Lerp(over, sm(3.66, 3.84, t)):Lerp(POCKET, sm(3.76, 4.2, t)) end
	return 1 - sm(4.15, 4.6, t), q, if t > 2.36 and t < 4.16 then "Stamp" else nil
end
-- the things, from where his hands really are (they are never quite where they were told to be). face = how he is turned
function Sheet.place(handL: CFrame, handR: CFrame, face: CFrame, t: number): (CFrame, CFrame, string?)
	local k, _, r = Sheet.board(t)
	local hang = A(0, 0.1, 0) * A(1.45, 0, 0) * A(0, 0, -1.5) -- before and after: down at his side, by its edge
	local turn = face * hang:Lerp(r, k)
	local board = CF(handL * V3(0, -0.10, 0)) * turn * CF(-(V3(-0.30, 0, 0.1):Lerp(Sheet.hold(t), k)))
	local _, _, what = Sheet.right(t)
	if what == nil then return board, CF(0, -300, 0), nil end
	local p = board:PointToObjectSpace(handR * V3(0, -0.12, 0)) -- the middle of his fist, seen from the board
	local near = 1 - Sheet.sm(0.35, 0.75, p.Y)
	if what == "Pen" then
		local tip = V3(p.X - 0.06, math.max(0.012, p.Y - 0.10), p.Z - 0.10)
		return board, board * CF(tip), what
	end
	local foot = V3(p.X, math.max(0.012, p.Y - 0.30), p.Z):Lerp(V3(0.02, math.max(0.012, p.Y - 0.30), -0.10), near) -- it comes down where the mark will be
	local press = Sheet.sm(Sheet.DOWN - 0.13, Sheet.DOWN, t) * (1 - Sheet.sm(3.72, 3.84, t)) -- whoever it is and however long his arm: when it is down it is DOWN
	foot = V3(foot.X, foot.Y + (0.010 - foot.Y) * press, foot.Z)
	local breath = Sheet.sm(2.5, 2.78, t) * (1 - Sheet.sm(2.98, 3.14, t))
	return board, board * CF(foot + V3(0, 0.30, 0)) * A(1.25 * breath, 0, 0) * CF(0, -0.30, 0), what
end
return Sheet
