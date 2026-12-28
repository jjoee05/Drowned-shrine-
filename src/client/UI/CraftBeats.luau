--!nonstrict
-- The breath between two games: bore, seal, quench, label. Nothing to win or lose; about two seconds, any button skips it. Owner: crafting.
-- Beats.play(o) -> skip()   o = { id, area, w, h, wand = the part record Draw.wand wants, hints = Chain.setup(...), marks = marks this step just left, motes, kit, station?, done }
-- station = a table with .beat(id, hints, done) -> true if a real close-up (threading desk, furnace) takes the beat over; then nothing is drawn here.
local RunService = game:GetService("RunService")
local Theme = require("./Theme")
local Draw = require("./Draw")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local Beats = {}
-- x = where on the drawn wand it happens (-0.5 grip .. 0.5 tip); hit = when it lands (0..1)
Beats.list = {
	bore = { time = 2, x = -0.5, hit = 0.7, title = "Boring it", say = "Stand it up. Bit, brace, and a straight eye.", mote = "shaving", trickle = 26, sound = "wood", loud = "thump" },
	seal = { time = 1.6, x = -0.5, hit = 0.6, title = "Sealing it in", say = "Wax. Thumb. Hold on: it kicks.", mote = "wax", trickle = 0, sound = "tick", loud = "seal" },
	quench = { time = 2, x = -0.28, hit = 0.3, title = "Into the bucket", say = "Steam. Let it finish complaining.", mote = "dust", trickle = 40, sound = "tick", loud = "splash" },
	label = { time = 1.6, x = 0.1, hit = 0.5, title = "The label", say = "Its name, and yours. Tie it on.", mote = "scrap", trickle = 0, sound = "paper", loud = "tick" },
}
function Beats.play(o)
	local b = Beats.list[o.id]
	local over, con, f = false, nil, nil
	local function leave()
		if over then return end
		over = true
		if con then con:Disconnect() end
		if f then f:Destroy() end
		o.done()
	end
	if not b then
		leave()
		return leave
	end
	if o.station and o.station.beat then
		local ok, taken = pcall(o.station.beat, o.id, o.hints or {}, leave)
		if ok and taken then return if type(taken) == "function" then taken else leave end -- a station may hand back its own "next press" (furnace: first press plunges, the next one skips)
	end
	local cx, cy, len = o.w / 2, o.h * 0.5, math.min(1150, o.w * 0.66)
	f = box(o.area, cx, cy, 1, 1, { z = 6, name = "Beat" })
	Draw.wand(f, 0, 0, len, o.wand, { thick = 92, rot = -1.5, z = 4 })
	text(f, b.title, -500, -o.h * 0.42, 1000, 90, { font = F.title, size = 66, color = C.honey, align = "c", v = "m", stroke = 4, strokeColor = C.shadow, strokeTrans = 0.2 })
	local note = b.say
	if o.marks and #o.marks > 0 then note = o.marks[#o.marks].text end -- what the last game left on the wood is said once, here, while you look at it
	text(f, note, -600, o.h * 0.26, 1200, 80, { font = F.hand, size = 44, color = C.waxCandle, align = "c", v = "m", scaled = true })
	for _, m in o.marks or {} do
		if m.at then box(f, (m.at - 0.5) * len, 0, 5, 74, { color = C.wax, trans = 0.15, corner = 0.5, anchor = { 0.5, 0.5 }, rot = 14, z = 9 }) end
	end
	Theme.pop(f, 1.04)
	Theme.sound(b.sound)
	local t, landed, owed = 0, false, 0
	local hx = cx + b.x * len
	con = RunService.RenderStepped:Connect(function(dt)
		if not f.Parent then return leave() end
		t += dt
		local k = t / b.time
		if k < b.hit then
			-- gather: a tremble that grows
			f.Position = UDim2.fromOffset(cx + math.sin(t * 60) * 3 * k, cy)
			if o.id == "bore" then
				owed += dt * b.trickle
				while owed >= 1 do
					owed -= 1
					o.motes:burst(b.mote, hx, cy, 1)
				end
			end
		elseif not landed then
			landed = true
			Theme.sound(b.loud)
			o.motes:burst(b.mote, hx, cy, if o.id == "quench" then 26 else 14)
			o.kit.rumble(0.5, 0.25, 0.1)
			o.kit.shake(if o.id == "seal" then 12 else 6, 0.22)
		else
			-- settle: one swing that dies away
			local s = (k - b.hit) / (1 - b.hit)
			f.Position = UDim2.fromOffset(cx, cy + math.sin(s * 14) * 10 * math.exp(-s * 5))
			if o.id == "quench" then
				owed += dt * b.trickle * (1 - s)
				while owed >= 1 do
					owed -= 1
					o.motes:burst("dust", hx, cy - 30, 1)
				end
			end
		end
		if k >= 1 then leave() end
	end)
	return leave
end
return Beats
