--!nonstrict
-- The last night as you see and feel it: roots over the door, water under it, the thirteen shadows of the true Hollow, the stillness, the rings of silence, the twig in your hands. Owner: finale.
-- Buttons: only in the silence. The one with the twig holds Ward to cup it; everybody else presses Cast to shout. Works the same on pad, keys and touch (C:grab puts the buttons on the screen).
local Players = game:GetService("Players")
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local RS = game:GetService("ReplicatedStorage")
local Rig = require(RS:WaitForChild("Shared").Rig)
local BARK, INK, HUSH, GOLD = Color3.fromHex("#4a3524"), Color3.fromHex("#0d0b14"), Color3.fromHex("#8d93b8"), Color3.fromHex("#ffcf8a")
return function(C)
	local Draw = C.Draw
	local meId = Players.LocalPlayer.UserId
	local meshes = RS:FindFirstChild("Meshes")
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
		local f = { Draw.wisp(color, 0.34, 1), Draw.wisp(color:Lerp(Color3.new(1, 1, 1), 0.7), 0.15, 1) } -- a flame: a soft skin and a white heart
		local hand = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(at + V3(0, 0.15, 0)) })
		local hl = Instance.new("PointLight")
		hl.Color, hl.Range, hl.Brightness, hl.Shadows = color, 7, 1.6, false
		hl.Parent = hand
		local halo = Draw.halo(hand, color, 1.3, 0.55)
		local t0 = C:now()
		local back = -d.a.CFrame.LookVector
		local stop
		stop = C:frame(function(_, t)
			local k = t - t0
			if k > 3.2 then
				for _, p in f do p.free() end
				hand:Destroy()
				stop()
				return
			end
			local h = if d.mark == "cold" then 0.12 elseif d.mark == "ash" then 0.75 else 0.32
			local flick = if d.mark == "quiet" then 0 else math.sin(t * 17) * 0.05 + math.sin(t * 29) * 0.03
			local lean = (if d.mark == "cold" then -0.28 elseif d.mark == "ash" then 0.35 elseif d.mark == "absent" then 0.4 elseif d.mark == "lie" then -0.55 else 0) * math.min(1, k * 2)
			h *= if d.mark == "lie" then 0.3 else 1
			local tip = at + V3(flick, h, 0) + back * lean
			local fade = math.clamp(k * 6, 0, 1) * math.clamp((3.2 - k) * 4, 0, 1)
			f[1].set(at - V3(0, h * 0.35, 0), tip + (tip - at) * 0.35, lean * 0.8, fade) -- (a wisp is clear at both ends: it starts under the wick)
			f[2].set(at - V3(0, h * 0.2, 0), at:Lerp(tip, 0.75), lean * 0.6, fade)
			hl.Brightness = (1.4 + 6 * flick) * fade * (0.5 + h)
		end)
	end)
	local roots, rootsK, rootsGoal = nil, 0, 0
	C:on("fin_roots", function(d)
		rootsGoal = if d.on then 1 else 0
		if d.on and not roots then
			roots = { p = {}, door = d.door, dir = d.inwards }
			for i = 1, 6 do
				local rig = Rig.new("night_root_" .. ({ "a", "b", "c" })[(i - 1) % 3 + 1], { scale = 0.86 + 0.07 * (i % 3) }, C.folder, meshes)
				if rig then
					table.insert(roots.p, rig)
					C:keep(function() rig:destroy() end)
				end
			end
			C:sound("tree_split", d.door)
			C:rumble(0.6, 0.2, 0.7)
		end
	end)
	C:frame(function(dt)
		if not roots or not roots.p[1] then return end
		rootsK += (rootsGoal - rootsK) * math.min(1, dt * 1.6)
		local side = V3(-roots.dir.Z, 0, roots.dir.X)
		for i, rig in roots.p do -- six roots across the doorway like fingers over a face, each in its own time
			local r = i - 1
			local from = if r % 2 == 0 then -1 else 1
			local k = math.clamp(rootsK * 1.7 - r * 0.12, 0, 1)
			local feel = math.sin(C:now() * 1.3 + r * 2) * (1 - 0.6 * k) -- it feels its way
			local at = roots.door - roots.dir * (1.9 + 0.35 * math.sin(r * 2)) + side * from * (5.2 + 8.5 * (1 - k)) + V3(0, 0.7 + r * 1.32, 0)
			local x = -side * from
			rig:apply(CFrame.fromMatrix(at, x, Vector3.yAxis, x:Cross(Vector3.yAxis)) * CFrame.Angles(0.5 * r + 0.12 * feel, 0.03 * feel, 0.06 * math.sin(r * 1.7) + 0.05 * feel))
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
	-- what he is about, and what one does about it, each time as it comes: three rules at once in the top line were three too many
	local ACT = { bow = { "Ward", "He bows: raise your ward", 2.2 }, sign = { "Move", "He signs: get off the lines", 2 }, open = { "Cast", "Now! Hit him", 2.6 } }
	local acts = 0
	C:on("fin_act", function(d)
		local a = ACT[d.act]
		if not a then return end
		acts += 1
		local mine = acts
		C:hint(a[1], a[2])
		C:after(a[3], function() if acts == mine then C:hint(nil) end end)
	end)
	C:on("fin_hush", function(d)
		hushOff()
		hushD = d
		hush = C:ui("hush", { label = "He has a finger to his lips" })
		acts += 1
		C:hint("Move", "Not a step, not a sound")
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
		acts += 1
		if next(d) == nil then C:hint(nil) else C:hint("Cast", "Every false one fails somewhere. Cast at the true one") end
		C:after(6, function() C:hint(nil) end)
		truth = d.a
		if not shades and truth then
			shades = {}
			for i = 1, 13 do shades[i] = Draw.streak(truth.Position, truth.Position + V3(0, 0, 1), INK, 1.1, true) end -- soft, as shadows are
			C:keep(function() for _, p in shades do p.free() end end)
		end
		if not truth and shades then for _, p in shades do p.set(0) end end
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
			p.move(feet + V3(0, 0.06 + i * 0.002, 0) - dir * 0.8, feet + V3(0, 0.06 + i * 0.002, 0) + dir * (len + 1.2))
			p.set(0.85)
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
		if not ringP then ringP = { Draw.ring(HUSH, 10), Draw.ring(HUSH, 10) } C:keep(function() for _, p in ringP do p.free() end end) end
	end)
	C:on("fin_twig", function(d)
		holding = d.who
		C:hold(if d.who == meId then d.model else nil)
		buttons()
	end)
	C:on("fin_ring", function(d)
		ring = if d.t0 then d else nil
		if not ring and ringP then for _, p in ringP do p.set(V3(0, -60, 0), 1, 0, 1) end end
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
				for _, p in ringP do p.set(V3(0, -60, 0), 1, 0, 1) end
			elseif r > 0.5 then
				local mid = ring.from + V3(0, 0.35, 0)
				ringP[1].set(mid, r, 0.95, 2) -- two hoops, floor and chest: you can see it coming between the furniture
				ringP[2].set(mid + V3(0, 2.6 + 0.1 * math.sin(t * 9), 0), r, 0.7, 1.2)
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
