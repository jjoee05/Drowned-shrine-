--!nonstrict
-- The last night as you see and feel it: roots over the door, water under it, the thirteen shadows of the true Hollow, the stillness, the rings of silence, the twig in your hands. Owner: finale.
-- Buttons: only in the silence. The one with the twig holds Ward to cup it; everybody else presses Cast to shout. Works the same on pad, keys and touch (C:grab puts the buttons on the screen).
local Players = game:GetService("Players")
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local BARK, INK, HUSH, GOLD = Color3.fromHex("#4a3524"), Color3.fromHex("#0d0b14"), Color3.fromHex("#8d93b8"), Color3.fromHex("#ffcf8a")
return function(C)
	local Draw = C.Draw
	local meId = Players.LocalPlayer.UserId
	local ok, Audio = pcall(function() return require("../Audio") :: any end)
	if not ok or type(Audio) ~= "table" then Audio = nil end
	local function quiet(on) -- the music and the room's own noises stop. That is most of the fright
		if Audio and Audio.music then pcall(Audio.music, if on then "" else nil, 0.15) end
		if Audio and Audio.ambience then pcall(Audio.ambience, if on then {} else nil) end
	end
	C:keep(function() quiet(false) end)
	local function strokes(n, thick, color, o)
		local l = {}
		for i = 1, n do l[i] = Draw.stroke(V3(0, -50, 0), V3(0, -49, 0), thick, color, o) end
		C:keep(function() for _, p in l do Draw.free(p) end table.clear(l) end)
		return l
	end
	local function ground(at) return (Draw.ground(at + V3(0, 1.5, 0), 1, 8)) end

	-- ── the street ──
	C:on("fin_begin", function(d)
		C:sound("wind_gust", d.door, { vol = 0.6 })
		C:sound("amb_hush", nil, { vol = 0.35, fade = 1.5 })
	end)
	C:on("fin_candle", function(d) -- the flame does what the words say; look at it as well
		if not d.a or not d.a.Parent then return end
		local at = d.a.Position + d.a.CFrame.LookVector * 1.6 + V3(0, 3.7, 0)
		local color = if d.mark == "cold" then Color3.fromHex("#5f8fe0") else GOLD
		local f = strokes(3, 0.09, color, { light = 6 })
		local t0 = C:now()
		local back = -d.a.CFrame.LookVector
		local stop
		stop = C:frame(function(_, t)
			local k = t - t0
			if k > 3.2 or not f[1] then
				for _, p in f do p.CFrame = CFrame.new(0, -60, 0) end
				stop()
				return
			end
			local h = if d.mark == "cold" then 0.12 elseif d.mark == "ash" then 0.75 else 0.32
			local flick = if d.mark == "quiet" then 0 else math.sin(t * 17) * 0.05 + math.sin(t * 29) * 0.03
			local lean = (if d.mark == "cold" then -0.28 elseif d.mark == "ash" then 0.35 elseif d.mark == "absent" then 0.4 elseif d.mark == "lie" then -0.55 else 0) * math.min(1, k * 2)
			for i, p in f do
				local a, b = (i - 1) / 3, i / 3
				local function pt(u) return at + V3(flick * u, h * u * (if d.mark == "lie" then 0.3 else 1), 0) + back * lean * u * u end
				Draw.setStroke(p, pt(a), pt(b), 0.1 * (1.15 - b))
			end
		end)
	end)
	local roots, rootsK, rootsGoal = nil, 0, 0
	C:on("fin_roots", function(d)
		rootsGoal = if d.on then 1 else 0
		if d.on and not roots then
			roots = { p = strokes(24, 0.5, BARK, { mat = "Wood" }), door = d.door, dir = d.inwards }
			C:sound("tree_split", d.door)
			C:rumble(0.6, 0.2, 0.7)
		end
	end)
	C:frame(function(dt)
		if not roots or not roots.p[1] then return end
		rootsK += (rootsGoal - rootsK) * math.min(1, dt * 1.6)
		local side = V3(-roots.dir.Z, 0, roots.dir.X)
		for i, p in roots.p do -- six roots of four pieces, across the doorway like fingers over a face
			local r, s = (i - 1) // 4, (i - 1) % 4
			local from = if r % 2 == 0 then -1 else 1
			local function pt(u)
				local x = from * (5.5 - 10.5 * u)
				return roots.door - roots.dir * (0.9 + 0.35 * math.sin(r * 2 + u * 5)) + side * x + V3(0, 0.6 + r * 1.35 + math.sin(u * 4 + r * 1.7) * 0.8, 0)
			end
			local a, b = math.min(rootsK * 1.05, s / 4), math.min(rootsK * 1.05, (s + 1) / 4)
			Draw.setStroke(p, pt(a), pt(math.max(b, a + 0.004)), 0.62 - 0.11 * s)
		end
	end)
	local river
	C:on("fin_river", function(d)
		river = if d.on then d else nil
		if d.on and d.soft and d.door and not C.riverLight then -- green light off the water, so that you can see who has come
			C.riverLight = C:part({ Name = "RiverLight", Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(d.door + V3(0, 7.5, -3)) })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex("#8fe8d0"), 18, 0, false
			l.Parent = C.riverLight
			local t0 = C:now()
			C:frame(function(_, t) l.Brightness = 2.2 * math.clamp((t - t0) / 3, 0, 1) * math.clamp((t0 + 26 - t) / 3, 0, 1) * (0.9 + 0.1 * math.sin(t * 2.3)) end)
		end
		if d.on then C:sound("amb_river", d.door, { vol = if d.soft then 0.35 else 0.8, fade = 1 }) end
	end)
	C:every(0.5, function()
		if not river or not river.door then return end
		local me = C:me()
		if river.soft or not me then C:fx("mist", CFrame.new(river.door + V3(math.random(-9, 9), 0.6, -4)), { n = 2 }) return end
		C:fx("splash", CFrame.new(ground(me.Position) + V3(math.random(-6, 6), 0.1, math.random(-6, 6))), { n = 4, size = 0.5 })
	end)
	C:on("fin_ash", function(d)
		local n = 0
		C:every(0.6, function()
			n += 1
			C:fx("soot", CFrame.new(d.at + V3(math.random(-10, 10), 11, math.random(-10, 10))), { n = 5 })
			return n < 50
		end)
	end)
	C:on("fin_eye", function() C:rumble(0.7, 0.1, 0.9) end)

	-- ── "a moment's quiet" ──
	local hush, hushD
	local function hushOff()
		if hush then hush.destroy() end
		hush, hushD = nil, nil
		C:hint(nil)
	end
	C:on("fin_hush", function(d)
		hushOff()
		hushD = d
		hush = C:ui("hush", { label = "He has a finger to his lips" })
		C:hint(nil, nil)
		C:sound("amb_hush", nil, { vol = 0.5, fade = 0.3 })
	end)
	local loud = 0
	C:frame(function(dt, t)
		if not hushD then return end
		local me = C:me()
		local v = me and (me.AssemblyLinearVelocity * FLAT).Magnitude or 0
		loud += (math.clamp(v / 17, 0, 1) ^ 1.25 - loud) * math.min(1, dt * 9)
		if hush then hush.set(loud, hushD.limit or 0.42, math.clamp((hushD.t0 - t) / 1.1, 0, 1)) end
		if t > hushD.t0 + hushD.time then hushOff() end
	end)

	-- ── the true one: thirteen shadows, very neatly behind one another. Walk round him and they fan out ──
	local truth, shades, noiseT = nil, nil, 0
	local LITTLE = { "creak_soft", "lathe_loop", "murmur", "step_wood", "paper", "carve", "quill", "teacup" }
	C:on("fin_true", function(d)
		truth = d.a
		if not shades and truth then shades = strokes(13, 0.5, INK, { trans = 0.45, mat = "SmoothPlastic" }) end
		if not truth and shades then for _, p in shades do p.CFrame = CFrame.new(0, -60, 0) end end
	end)
	C:frame(function(_, t)
		if not truth or not shades or not shades[1] then return end
		if not truth.Parent then truth = nil return end
		local feet, look = truth.Position, truth.CFrame.LookVector
		local eye = C:eye()
		local to = (eye - feet) * FLAT
		if to.Magnitude < 0.5 then return end
		local side = math.abs(math.acos(math.clamp(look:Dot(to.Unit), -1, 1))) / math.pi -- 0 in front of him, 1 behind
		local spread = 0.012 + 0.16 * math.clamp((side - 0.12) * 1.6, 0, 1)
		local away = -to.Unit
		for i, p in shades do
			local a = (i - 7) * spread + math.sin(t * 0.6 + i) * 0.006
			local dir = (CFrame.fromAxisAngle(V3(0, 1, 0), a) * CFrame.new(away)).Position
			local len = 5.2 - math.abs(i - 7) * 0.16
			Draw.setStroke(p, feet + V3(0, 0.05 + i * 0.002, 0) + dir * 0.4, feet + V3(0, 0.05 + i * 0.002, 0) + dir * len, 0.42)
			p.Size = V3(p.Size.X, 0.02, p.Size.Z)
		end
		if t > noiseT and to.Magnitude < 15 then -- near him the room is full of other people's small noises
			noiseT = t + 0.5 + math.random() * 0.7
			C:sound(LITTLE[math.random(#LITTLE)], feet + V3(math.random(-3, 3), math.random(0, 4), math.random(-3, 3)), { vol = 0.5 * (1 - to.Magnitude / 16), pitch = 0.8 + math.random() * 0.4, rolloff = 14 })
		end
	end)
	C:on("fin_bones", function(d)
		C:shake(0.15, 0.8)
		C:fx("dust", CFrame.new(d.at + V3(0, 9, 0)), { n = 10 })
		C:fx("dust", CFrame.new(d.at + V3(0, 5, 0)), { n = 8 })
	end)

	-- ── the silence ──
	local holding, release, ring, ringP, twigP, glow = nil, nil, nil, nil, nil, 0
	local cupping, shoutT = false, -9
	local function letGo()
		if release then release() end
		release = nil
		cupping = false
		C:hint(nil)
	end
	local function buttons()
		letGo()
		if holding == meId then
			C:hint("Ward", "Cup your hands as the ring arrives")
			release = C:grab({ "Ward" }, function(_, down)
				cupping = down == true
				C:send("cup", { on = cupping })
				if cupping then C:rumble(0.08, 0.05, 0.1) end
			end)
		elseif holding and Players.LocalPlayer.Parent and #Players:GetPlayers() > 1 then
			C:hint("Cast", "Shout, just before the ring arrives")
			release = C:grab({ "Cast" }, function(_, down)
				if down and C:now() - shoutT > 5 then
					shoutT = C:now()
					C:send("shout", {})
					C:gesture("cast")
					C:shake(0.2, 0.3)
				end
			end)
		end
	end
	C:on("fin_silence", function(d)
		quiet(d.on)
		C:shake(0.7, 1.2)
		C:rumble(0.9, 0.4, 0.8)
		C:after(1.4, function() C:rumble(0.2, 0, 0.1) end)
		if not twigP then twigP = strokes(2, 0.12, GOLD, { light = 7 }) end
		if not ringP then ringP = strokes(40, 0.24, HUSH, { trans = 0.35 }) end
	end)
	C:on("fin_twig", function(d)
		holding = d.who
		C:hold(if d.who == meId then d.model else nil)
		buttons()
	end)
	C:on("fin_ring", function(d)
		ring = if d.t0 then d else nil
		if not ring and ringP then for _, p in ringP do p.CFrame = CFrame.new(0, -60, 0) end end
	end)
	C:on("fin_cup", function(d)
		if d.ok then
			glow = 1
			C:sound("hit_tick", nil, { vol = 0.4, pitch = 1.4 })
			C:rumble(0.15, 0.3, 0.12)
		else
			glow = -0.6
			C:shake(0.4, 0.5)
			C:rumble(0.7, 0.2, 0.3)
		end
	end)
	C:on("fin_numb", function()
		cupping = false
		C:rumble(0, 0.5, 0.4)
	end)
	C:on("fin_shout", function(d) if d.who ~= meId then C:sound("wand_fizzle", nil, { vol = 0.15, pitch = 0.5 }) end end)
	C:frame(function(dt, t)
		if ring and ringP and ringP[1] then
			local r = (t - ring.t0) * ring.speed
			if r > 34 then
				ring = nil
				for _, p in ringP do p.CFrame = CFrame.new(0, -60, 0) end
			elseif r > 0.5 then
				local n = #ringP
				local mid = ring.from + V3(0, 0.35, 0)
				for i, p in ringP do -- two hoops, floor and chest: you can see it coming between the furniture
					local hoop = if i <= n / 2 then 0 else 1
					local m = n / 2
					local a, b = (i - 1) / m * 2 * math.pi, i / m * 2 * math.pi
					local y = V3(0, hoop * 2.6 + math.sin(a * 5 + t * 9) * 0.08, 0)
					Draw.setStroke(p, mid + y + V3(math.cos(a), 0, math.sin(a)) * r, mid + y + V3(math.cos(b), 0, math.sin(b)) * r, 0.14 + 0.1 * (1 - hoop))
				end
			end
		end
		glow += ((if cupping then 0.5 else 0) - glow) * math.min(1, dt * 3)
		if not twigP or not twigP[1] then return end
		local r = nil
		if holding then
			for _, p in Players:GetPlayers() do
				if p.UserId == holding and p.Character then r = p.Character:FindFirstChild("HumanoidRootPart") end
			end
		end
		if r and holding ~= meId then -- somebody else has it: a small warm light in their hands
			local at = r.Position + r.CFrame.LookVector * 1.4 + r.CFrame.RightVector * 0.4 + V3(0, 0.4, 0)
			Draw.setStroke(twigP[1], at, at + r.CFrame.LookVector * 0.7 + V3(0, 0.35, 0), 0.1)
			Draw.setStroke(twigP[2], at + V3(0, 0.36, 0), at + V3(0, 0.5 + math.sin(t * 3) * 0.04, 0), 0.06)
		else
			for _, p in twigP do p.CFrame = CFrame.new(0, -60, 0) end
		end
	end)
	C:on("fin_breath", function(d) -- the last thing before the cough
		letGo()
		C:fx("embers", CFrame.new(d.at), { n = 6, size = 0.5 })
		C:after(3.4, function() C:rumble(0.25, 0.1, 0.35) end)
	end)
end
