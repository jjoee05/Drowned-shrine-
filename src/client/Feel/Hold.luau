--!nonstrict
-- HOLDING A SPELL: what the hands do while the button stays down. Owner: hands. Pure: no Roblox services, so tools/feel_pose.luau shows exactly this ({ "action": "ward", "held": 1, "t": seconds }).
-- Until 31 Dec both hands stood like a photograph from the moment the ward was up or the charge was full.
--   Hold.add(p, side, name, t, k)    t = seconds held, k = 0..1 how much of it (it fades in and out). Written into a pose of Feel/Poses (right-hand numbers; the left is the mirror)
-- Ward: something leans on it. The palm is pushed back and shoves out again, never in step; the fingers brace one after another; after a second the arm starts to shake.
-- Charge: the left hand winds the light onto the tip, round and round, closer and quicker, the fingers drawing it in; the wand is dragged after it.
local Hold = { knows = { ward = true, charge = true, offer = true, reach = true, peer = true, stroke = true } }
local sin, cos, exp, min = math.sin, math.cos, math.exp, math.min
local JOINT = { 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5 } -- which finger a joint is on
local function fingers(p, f) -- f(finger, joint) → curl, spread
	for j, q in JOINT do
		local curl, spread = f(q, j)
		p[9 + j * 2] += curl
		p[8 + j * 2] += spread or 0
	end
end
function Hold.add(p, side, name, t, k)
	if k <= 0 then return end
	if name == "ward" then
		k *= 1.6
		local tired = 1 - exp(-t / 1.6)
		-- two pushes that never meet: one gives way, one shoves back
		local give = (0.5 + 0.5 * sin(t * 2.9 - 1.4)) * (0.6 + 0.4 * sin(t * 1.13 + 0.6))
		local late = (0.5 + 0.5 * sin(t * 2.9 - 1.9)) * (0.6 + 0.4 * sin(t * 1.13 + 0.3)) -- the wrist hears it after the arm
		local shake = (sin(t * 47) + sin(t * 61 + 1.7)) * 0.5 * tired
		if side == -1 then
			p[1] += (0.05 * sin(t * 1.7) - 0.05 * give) * k
			p[2] += (0.05 * sin(t * 2.3 + 1) - 0.08 * give + 0.006 * shake) * k
			p[3] += (0.3 * give - 0.1) * k
			p[4] += (7 * give - 3) * k
			p[5] += 5 * sin(t * 1.7 + 0.5) * k
			p[6] += (6 * sin(t * 1.9 + 2) + 0.9 * shake) * k
			p[7] += (20 * late - 6 + 0.8 * shake) * k
			p[8] += 5 * sin(t * 2.1) * k
			fingers(p, function(q, j)
				local b = sin(t * 2.9 - 1.6 - q * 0.42)
				return (0.13 * b + 0.05 + 0.02 * shake) * k, if j == 1 or j % 3 == 0 then (q - 3) * -0.045 * (1 + b) * k else 0
			end)
		else -- the wand hand steadies it from the side
			p[1] += (0.03 * sin(t * 1.7 + 2.2)) * k
			p[2] += (0.045 * sin(t * 2.3 + 2.4) - 0.04 * give) * k
			p[3] += 0.1 * give * k
			p[4] += (6 * late - 2) * k
			p[6] += (5 * sin(t * 1.9) + 0.7 * shake) * k
			p[7] += (8 * late - 3 + 0.6 * shake) * k
		end
	elseif name == "offer" then
		-- held out and waiting: it breathes, it is weighed, turned a little to the light, nudged an inch nearer; the longer they think, the lower it sinks and is lifted again
		local wait = 1 - exp(-t / 3)
		local sink = (0.5 - 0.5 * cos(t * 1.05)) * wait
		local near = math.max(0, sin(t * 1.55 - 0.9)) ^ 4 -- "go on"
		local turn = sin(t * 0.83 + 0.4) * 0.7 + sin(t * 1.9) * 0.3
		local after = sin((t - 0.35) * 0.83 + 0.4) * 0.7 + sin((t - 0.35) * 1.9) * 0.3 -- the hand under it follows
		local q = if side == 1 then turn else after
		p[1] += 0.035 * q * side * k
		p[2] += (0.03 * sin(t * 1.9 - (if side == 1 then 0 else 0.4)) - 0.11 * sink + 0.05 * near) * k
		p[3] += (0.07 * sink - 0.2 * near) * k
		p[4] += (-4 * sink + 5 * near + 2 * q) * k
		p[5] += 4 * q * side * k
		p[6] += (if side == 1 then 7 * turn else -5 * after) * k
		p[7] += (6 * near - 5 * sink) * k
		if side == -1 then fingers(p, function(f) return (0.1 * sin(t * 1.3 - f * 0.5) - 0.12 * near) * k, 0 end) end
	elseif name == "reach" then
		-- hands at work on something: feel for it, get a grip, turn it, let go, again; never the same length twice
		local q = t * 5.4 + 0.9 * sin(t * 1.7)
		local grip = 0.5 - 0.5 * cos(q)
		if side == -1 then
			p[1] += 0.09 * sin(q * 0.5 + 0.4) * k
			p[2] += (0.05 * sin(q - 0.6) - 0.05 * grip) * k
			p[3] += (0.1 * grip - 0.05) * k
			p[5] += 7 * sin(q * 0.5) * k
			p[6] += (24 * sin(q - 0.9) - 8) * k
			p[7] += 10 * sin(q - 0.4) * k
			fingers(p, function(f) return (0.75 * math.clamp(0.5 - 0.5 * cos(q - f * 0.28), 0, 1)) * k, 0 end)
		else
			p[1] += 0.015 * sin(q * 0.5) * k
			p[2] += 0.015 * sin(q - 1) * k
			p[6] += 1.6 * sin(q - 1.2) * k
		end
	elseif name == "peer" then
		-- the finger goes along the line, comes back for the next, stops at a word
		if side == -1 then
			local u = (t * 0.55) % 1
			local along = if u < 0.75 then 0.5 - 0.5 * cos(u / 0.75 * math.pi) else 0.5 + 0.5 * cos((u - 0.75) / 0.25 * math.pi)
			if u < 0.75 then along += 0.05 * sin(t * 7) * sin(u / 0.75 * math.pi) end
			p[1] -= (0.42 * along - 0.16) * k -- to the right, as one reads
			p[2] += (0.03 * sin(t * 2.1) - 0.06 * (0.5 - 0.5 * cos(t * 1.3)) + (if u > 0.75 then 0.05 * sin((u - 0.75) / 0.25 * math.pi) else 0)) * k
			p[3] += (if u > 0.75 then 0.08 * sin((u - 0.75) / 0.25 * math.pi) else 0) * k
			p[5] -= 9 * along * k
			p[6] += 5 * sin(t * 2.6) * k
			p[7] += 6 * sin(t * 3.4) * k
		end
	elseif name == "stroke" then
		-- along the coat and back over it in the air
		if side == -1 then
			local q = t * 3.1
			local s0, c0 = sin(q), cos(q)
			p[1] += 0.05 * c0 * k
			p[2] += (0.12 * math.max(0, -s0) - 0.05 * math.max(0, s0)) * k
			p[3] += (0.32 - 0.32 * c0) * k
			p[4] += (7 - 7 * c0) * k
			p[7] += (12 * sin(q - 0.7) + 6) * k
			fingers(p, function(f) return (0.2 + 0.16 * sin(q - 0.5 - f * 0.3)) * k, 0 end)
		end
	elseif name == "charge" then
		k *= 1.5
		local full = 1 - exp(-t / 0.55)
		local turn = 5.2 * t + 2.1 * t * min(t, 1.4) * 0.6 -- winding faster and faster, up to a point
		local r = 0.2 - 0.07 * full
		local shake = (sin(t * 53) + sin(t * 67 + 0.9)) * 0.5 * full
		if side == -1 then
			p[1] += (cos(turn) * r * 1.25 - 0.1 * full) * k
			p[2] += (sin(turn) * r + 0.12 * full) * k
			p[3] += (0.1 * sin(turn - 0.9) + 0.006 * shake) * k
			p[4] += (sin(turn - 0.5) * 11 + 6 * full) * k
			p[5] += cos(turn - 0.5) * 9 * k
			p[6] += (cos(turn - 0.8) * 16 + 1.2 * shake) * k
			p[7] += (sin(turn - 1.1) * 17 + 8 * full) * k
			p[8] += cos(turn - 1.1) * 8 * k
			fingers(p, function(q) -- one after another they take hold of it and let it slide on
				return (0.32 * full + 0.3 * sin(turn - 1.2 - q * 0.55)) * k * (if q == 1 then 0.5 else 1), 0
			end)
		else
			p[1] += (cos(turn - 0.7) * 0.03) * k
			p[2] += (sin(turn - 0.7) * 0.035 + 0.04 * full) * k
			p[4] += (sin(turn - 1) * 3.5 + 4 * full) * k
			p[6] += (cos(turn - 1) * 5 + 0.8 * shake) * k
			p[7] += (sin(turn - 1.4) * 6 + 0.8 * shake) * k
		end
	end
end
return Hold
