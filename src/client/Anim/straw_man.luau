--!nonstrict
-- THE STRAW MAN (server/StrawMan). Owner: hands. He is a post with a spring in it: whatever happens to him, he comes back up.
-- Anim names (seconds): idle(loop) hurt(0.9 → idle; Force 0..1 how hard) windup(loop: the crossbar turns back, holds) swing(0.75 → idle: the spoon comes round; it passes in front at 0.16) stun(loop: spins, hat over his eye) bow(1.6 → idle)
local A, V3 = CFrame.Angles, Vector3.new
local sin, cos, rad, exp, min, max, pi = math.sin, math.cos, math.rad, math.exp, math.min, math.max, math.pi
local function ss(a, b, x) x = math.clamp((x - a) / (b - a), 0, 1) return x * x * (3 - 2 * x) end
return function(rig, s, now, dt)
	dt = min(dt, 0.1)
	local m, P = rig.mem, rig.pose
	local a, t, T = s.anim, s.animT or 0, os.clock() + (s.seed or 0) % 10
	m.lx, m.vx, m.lz, m.vz, m.turn = m.lx or 0, m.vx or 0, m.lz or 0, m.vz or 0, m.turn or 0
	if a ~= m.was or t < (m.wasT or 0) - 0.05 then -- something new has begun
		if a == "hurt" then
			local f = (s.root and rig.look and rig.look.force) or 0.7
			m.vx += -2.6 * f - 1.2 -- back, off the wind of it
			m.vz += (math.random() - 0.5) * 2.4
			m.hat = 1
		elseif a == "swing" then m.vz += 1.2 end
		m.was = a
	end
	m.wasT = t
	-- the post: a stiff spring, badly damped
	for _ = 1, 2 do
		local h = dt / 2
		m.vx += (-m.lx * 95 - m.vx * 3.6) * h
		m.lx += m.vx * h
		m.vz += (-m.lz * 80 - m.vz * 3.2) * h
		m.lz += m.vz * h
	end
	local wind = sin(T * 0.9) * 0.012 + sin(T * 2.3) * 0.006
	-- the crossbar, with the spoon at the end of it
	local goal, speed, tip = 0.05 * sin(T * 0.7), 7, 0
	if a == "windup" then
		local k = ss(0, 0.45, t)
		goal, speed, tip = -1.25 * k - 0.05 * sin(T * 26) * k, 12, 0.22 * k -- back, and it trembles
	elseif a == "swing" then
		local k = ss(0, 0.24, t)
		goal, speed, tip = -1.25 + 3.5 * k - 2.2 * ss(0.34, 0.75, t), 60, 0.22 - 0.3 * k
	elseif a == "stun" then goal, speed = (t * 5.2) % (2 * pi), 30
	elseif a == "bow" then goal = 0 end
	if a == "stun" then m.turn = goal else
		if m.turn > pi then m.turn -= 2 * pi end
		m.turn += (goal - m.turn) * (1 - exp(-speed * dt))
	end
	local bow = if a == "bow" then ss(0, 0.45, t) * (1 - ss(0.9, 1.5, t)) else 0
	m.hat = max(0, (m.hat or 0) - dt * 1.3)
	P.Post = A(-m.lx * 0.9 + wind + bow * 0.5, 0, m.lz * 0.9 + wind)
	P.Body = A(-m.lx * 0.7 + bow * 0.25, m.turn * (if a == "stun" then 0 else 0.13), m.lz * 0.6)
	P.Arms = A(m.lz * 0.8, m.turn, -m.vx * 0.012 + tip)
	P.Mitt = A(0, (if a == "swing" then -0.35 * (1 - ss(0.1, 0.3, t)) else 0) + m.vz * 0.03, sin(T * 1.7) * 0.02)
	-- the head follows late, and looks at whoever stands there, as far as a sack can
	local look = 0
	if s.lookAt and s.root then
		local v = s.root:PointToObjectSpace(s.lookAt)
		look = math.clamp(math.atan2(-v.X, -v.Z), -0.5, 0.5)
	end
	m.look = (m.look or 0) + (look - (m.look or 0)) * (1 - exp(-3 * dt))
	P.Head = A(m.vx * 0.03 + bow * 0.35, m.look, -m.vz * 0.035 + 0.05 * sin(T * 0.6) + (if a == "stun" then 0.25 * sin(t * 5.2) else 0))
	P.Hat = CFrame.new(0, 0.16 * sin(m.hat * pi) * m.hat, 0) * A(m.hat * 0.2 + (if a == "stun" then -0.45 else 0), 0, -m.lz * 0.8 + 0.12 * m.hat)
end
