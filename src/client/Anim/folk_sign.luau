--!nonstrict
-- HOLLOW SIGNS: the board is turned to you, and he puts his name to it from behind, upside down, without once looking at the paper. A man who has done it ten thousand times.
-- It is always the same V with a tail that hooks back (UI/Draw.hookV has the same points): the clue of the whole story, drawn in front of you every evening. Nobody says so.
-- Pure numbers and his body. The ink and the pen: client/FolkSign. The board, its clock and its places: Anim/day_sheet (day). Owner: characters.
local Plan = require("./day_sheet")
local V3 = Vector3.new
local sm = Plan.sm
local Sign = { REACH = 5.05, FROM = 5.70, OFF = 7.45, DONE = 8.20 }
local X0, Z0, S = -0.215, 0.030, 0.165 -- across the foot of the stamp, as one signs over a seal; the stars stay clear
local V = { { 0, 0.12 }, { 0.1, 0.02 }, { 0.2, 0.1 }, { 0.44, 0.98 }, { 0.5, 1 }, { 0.58, 0.9 }, { 0.88, 0.1 }, { 1.02, 0 }, { 1.14, 0.1 }, { 1.1, 0.3 } }
local TAIL = { { 0.5, 1 }, { 0.8, 1.16 }, { 1.3, 1.24 }, { 1.9, 1.22 }, { 2.5, 1.12 }, { 3, 0.98 }, { 3.28, 1.04 }, { 3.34, 1.24 }, { 3.2, 1.42 }, { 2.98, 1.4 } }
local function paper(x, z) -- the sheet does not lie flat (art/models/day_sheet.mjs)
	local e = sm(0.30, 0.62, (x / 0.66 + z / 0.90) * 0.62)
	return 0.0135 + 0.010 * sm(0.10, 0.45, z) * (0.5 + 0.5 * math.sin(x * 6 + 1)) + 0.055 * e * e + 0.004 * math.sin(z * 14 + x * 5)
end
Sign.paper = paper
-- every bit of ink: { a, b, how broad, when it is there }
Sign.ink = {}
local path = {} -- where the nib is: { when, place }
local function stroke(q, from, to, lo, hi, thin)
	local n, last, all = #q, nil, {}
	for i = 1, n - 1 do
		local a, b, c, d = q[math.max(1, i - 1)], q[i], q[i + 1], q[math.min(n, i + 2)]
		local steps = if math.abs(c[1] - b[1]) + math.abs(c[2] - b[2]) > 0.4 then 4 else 2
		for k = (if i == 1 then 0 else 1), steps do
			local t = k / steps
			local function f(j) return 0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t * t * t) end
			local x, z = X0 + f(1) * S, Z0 + f(2) * S
			table.insert(all, V3(x, paper(x, z), z))
		end
	end
	local long = 0
	for i = 2, #all do long += (all[i] - all[i - 1]).Magnitude end
	local gone = 0
	table.insert(path, { from, all[1] })
	for i = 2, #all do
		local d = all[i] - all[i - 1]
		gone += d.Magnitude
		local when = from + (to - from) * gone / long
		local down = math.clamp((d.Z * 0.8 + d.X * 0.35) / math.max(d.Magnitude, 1e-6), 0, 1)
		table.insert(Sign.ink, { all[i - 1], all[i], (lo + (hi - lo) * down ^ 1.4) * S * (if thin then 1 - 0.55 * gone / long else 1), when })
		table.insert(path, { when, all[i] })
	end
end
stroke(V, Sign.FROM, 6.50, 0.045, 0.135)
stroke(TAIL, 6.66, Sign.OFF, 0.060, 0.105, true)
function Sign.tip(t: number): Vector3 -- where the nib is on the board; y = how far off the paper
	local p = path[1][2]
	for i = 2, #path do
		local a, b = path[i - 1], path[i]
		if t >= b[1] then p = b[2]
		elseif t > a[1] then p = a[2]:Lerp(b[2], (t - a[1]) / (b[1] - a[1])) break
		else break end
	end
	local up = 0.30 * (1 - sm(Sign.REACH + 0.35, Sign.FROM - 0.02, t)) + 0.05 * sm(6.48, 6.55, t) * (1 - sm(6.60, 6.67, t)) + 0.13 * sm(Sign.OFF, Sign.OFF + 0.25, t)
	return p + V3(0, up, 0)
end
Sign.ALONG = V3(0.92, 0, 0.38)
Sign.POLE = V3(1, -0.4, 0) -- where the elbow is
Sign.GRIP = V3(-0.17, 0.66, 0.40) -- from the nib to the middle of his fist, on the board: his hand comes round from his own side
Sign.NEAR = V3(0.52, 0.04, 0.60)
function Sign.busy(t: number): number return sm(Sign.REACH, Sign.REACH + 0.5, t) * (1 - sm(Sign.OFF + 0.30, Sign.DONE + 0.15, t)) end
-- wraps what he does while the board is shown (Anim/day_stamp); only his own name is signed
function Sign.build(H: any, touch: any, before: any, from: number)
	local wrist, pulse = H.wrist, H.pulse
	return function(T: any, c: any)
		before(T, c)
		local m, t = c.m, c.at + from
		if m.person ~= "hollow" or not m.chestCF or not m.handL then return end
		local k = Sign.busy(t + 0.07)
		if t < Sign.REACH - 0.4 or t > Sign.DONE + 0.4 then return end
		local mid = (m.chestCF * m.sh.R):Lerp(m.chestCF * m.sh.L, 0.5)
		local board = CFrame.new(-mid + m.handL * V3(0, -0.10, 0)) * select(3, Plan.board(t)) * CFrame.new(-Plan.hold(t))
		-- his arm does not reach round it where he holds it out to you: he brings it in front of himself, signs, and holds it out again
		local near = sm(Sign.REACH - 0.25, Sign.REACH + 0.35, t + 0.09) * (1 - sm(Sign.OFF + 0.25, Sign.DONE + 0.25, t + 0.09))
		local kL, pL = Plan.board(t + 0.09)
		touch(T, m, "L", kL, m.chestCF:PointToObjectSpace(mid + pL + Sign.NEAR * near), 0.55, -1, 0.35)
		touch(T, m, "R", k, m.chestCF:PointToObjectSpace(mid + board * (Sign.tip(t + 0.15) + Sign.GRIP)), Sign.POLE.X, Sign.POLE.Y, Sign.POLE.Z)
		wrist(T, "R", 0, 0, 0.12 + 0.35 * k)
		local r = board.Rotation -- palm to the paper, the fingers along the line and a little down it, thumb on top where the pen is
		local along = (r * Sign.ALONG).Unit
		local up = r.YVector
		T.holdR = { CFrame.fromMatrix(Vector3.zero, up, -along, up:Cross(-along)), k }
		T.penR = k
		-- not one look at the paper: he looks at you, and is pleased
		T.glanceP, T.glanceY = 0, 0
		T.cry += 0.24 * k -- the shoulder goes round with the arm
		T.nry -= 0.24 * k
		T.nrz += 0.05 * k
		T.brR += 0.25 * pulse(t, 6.5, 6.9, 7.4, 8.0)
		local glad = 0.30 * pulse(t, 7.2, 7.7, 8.4, 9.2)
		T.smR += glad
		T.smL += glad * 0.6
		T.stiff = 1.4 + 1.2 * k
	end
end
return Sign
