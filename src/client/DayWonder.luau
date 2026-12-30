--!nonstrict
-- WHEN A WAND IS TRIED, on this screen: feathers, spring, snow, a storm, a bird of embers... round the customer, bigger for a rarer wand. Owner: day. Picture: Shared/DayWonder. Server: server/DayWonder (State.wonder).
-- Everything is a loose, still part of this screen only, made for the moment and gone after it. The light in the room sinks for a rare one, and the goods on the counter jump. Started by client/Hud.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Show = require(Shared.DayWonder)
local DayFilm = require("./DayFilm")
local Beasts = require(Shared.DayBeast)
local BeastRig = require("./BeastRig")
local Actors = require("./ActorRenderer")
local Rig = require(Shared.Rig)
local ClientState = require("./ClientState")
local Controls = require("./Controls")
local Theme = require("./UI/Theme")
local V3, CF = Vector3.new, CFrame.new
local Wonder = {}
local live = nil
local hush
local SOUND = { -- { name, volume, pitch }: the first at the flick, the second at the end of the breath in
	feather = { { "flick", 0.5, 0.7 }, { "sparkle", 0.4, 0.8 } }, unicorn = { { "sparkle", 0.7, 0.9 }, { "reveal_good", 0.4, 1.1 } }, pale = { { "sparkle", 0.4, 1.4 } }, cinder = { { "match_light", 0.9, 0.7 }, { "explode", 0.25, 1.5 } },
	tempest = { { "cast_storm", 0.8, 0.8 }, { "cast_storm", 0.6, 0.65 } }, phoenix = { { "match_light", 0.8, 0.9 }, { "reveal_good", 0.5, 0.9 } }, serpent = { { "sparkle", 0.3, 0.6 } }, whisker = { { "explode", 0.35, 0.6 }, { "explode", 0.25, 0.55 } }, none = { { "wand_pop", 0.4, 0.8 } },
}
local function noise(q, at)
	local A = Theme.audio()
	if A and A.play and (not A.has or A.has(q[1])) then pcall(A.play, q[1], at, { vol = q[2], pitch = q[3] }) end
end
local function build(s, folder)
	local meshes = RS:FindFirstChild("Meshes")
	local list = {}
	for i, p in s.pieces do
		local part, base
		if p.model then
			local d = Rig.def(p.model)
			local pc
			for _, q in d and d.pieces or {} do if q.id == p.id then pc = q end end
			if pc then
				part = Rig.makePart(p.model, pc, Color3.fromHex(p.color), p.size, meshes)
				base = part.Size
			end
		end
		if not part then
			part = Instance.new("Part")
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Shape = if p.rod then Enum.PartType.Cylinder else Enum.PartType.Ball
			local z = if type(p.size) == "number" and not p.model then p.size else 0.12
			base = V3(z, z, z)
			part.Color = Color3.fromHex(p.color)
			part.Size = base
		end
		part.CastShadow = false
		part.Material = if p.neon then Enum.Material.Neon elseif p.glass then Enum.Material.Glass elseif p.model then part.Material else Enum.Material.SmoothPlastic
		part.Transparency = p.trans or 0
		part.CFrame = CF(0, -400, 0)
		part.Parent = folder
		list[i] = { part = part, base = base, rod = p.rod, k = -1, trans = p.trans or 0 }
	end
	return list
end
-- a soft layer of the engine's own small particles under the big pieces: snow that is too fine to be parts, sparks, motes, drips
local AIR = { pale = { "#f4f8ff", 60, 0.09, -1.1, 7, 0 }, cinder = { "#ff9a3c", 26, 0.12, 2.2, 1.6, 0.9 }, unicorn = { "#fff0c0", 16, 0.12, 0.5, 2, 0.8 }, phoenix = { "#ffb050", 30, 0.14, -0.8, 4, 0.9 }, feather = { "#f2e8d4", 12, 0.1, -0.5, 7, 0 }, serpent = { "#a8e0f0", 20, 0.09, -4, 5, 0.3 }, tempest = { "#c8d6ff", 40, 0.07, -9, 9, 0.2 } }
local function air(s, folder, root, lead)
	local q = AIR[s.kind]
	if not q or s.wrong then return end
	local p = Instance.new("Part")
	p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = V3(s.wide * 1.6, 1, s.wide * 1.3), 1, true, false, false, false, false
	p.CFrame = root * CF(0, q[5], 2)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(Color3.fromHex(q[1])), q[6]
	e.Rate, e.Size = q[2] * (0.5 + 0.25 * s.r) * (if Controls.device == "touch" then 0.5 else 1), NumberSequence.new(q[3])
	e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(1.4, 3.2), NumberRange.new(0, 0.5), V3(0, q[4] * 0.5, 0)
	e.SpreadAngle, e.Transparency = Vector2.new(180, 180), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = p
	p.Parent = folder
	e.Enabled = false
	task.delay(lead, function() e.Enabled = true end)
	task.delay(lead + math.max(0.5, s.long - 1.6), function() e.Enabled = false end)
end
-- a wand that can do nothing coughs
local function cough(w)
	local q = Show.PUFF
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(Color3.fromHex(q.color)), 0, 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, q.from), NumberSequenceKeypoint.new(1, q.to) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 1 - q.thick), NumberSequenceKeypoint.new(0.5, 1 - q.thick * 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Drag, e.Acceleration = NumberRange.new(q.life * 0.6, q.life), NumberRange.new(q.speed * 0.3, q.speed), q.drag, V3(0, q.rise, 0)
	e.SpreadAngle, e.Rotation, e.RotSpeed, e.Enabled = Vector2.new(55, 55), NumberRange.new(0, 360), NumberRange.new(-25, 25), false
	local at = Instance.new("Attachment")
	at.Parent = w.lamp
	at.WorldCFrame = w.root * CF(w.last or w.s.tip) * CFrame.Angles(-math.pi / 3, 0, 0)
	e.Parent = at
	e:Emit(q.n)
end
-- WHO COMES: the creature whose gift is in the wand, its real body moved by its real Anim (Shared/DayBeast says where). Nobody, if its body is not loaded on this device: then only the air round him changes
local function flames(parent, list, breath)
	local out = {}
	for i, q in list or {} do
		local a = Instance.new("Attachment")
		local e = Instance.new("ParticleEmitter")
		local size, life = q[4], q[6]
		e.Texture = "rbxasset://textures/particles/fire_main.dds"
		e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#fff0b0")), ColorSequenceKeypoint.new(0.3, Color3.fromHex("#ffa838")), ColorSequenceKeypoint.new(1, Color3.fromHex("#c22a08")) })
		e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, 1.6
		e.Size = if breath then NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size * 2) }) else NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 0.2) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.Rate = q[5] * (if Controls.device == "touch" then 0.5 else 1)
		e.Lifetime, e.Rotation, e.RotSpeed = NumberRange.new(life * 0.7, life), NumberRange.new(-25, 25), NumberRange.new(-40, 40)
		e.EmissionDirection = Enum.NormalId.Front
		e.Speed, e.SpreadAngle, e.Acceleration = NumberRange.new((q[3] or 0.3) * 0.85, q[3] or 0.5), if breath then Vector2.new(5, 5) else Vector2.new(60, 60), V3(0, if breath then 3 else 2.6, 0)
		e.Enabled = false
		e.Parent = a
		a.Parent = parent
		out[i] = { a = a, e = e, bone = q[1], off = q[2] }
	end
	return out
end
local function summon(s, folder, root, side)
	local b = not s.wrong and Beasts.new(s.kind, s.r, s.long, side)
	if not b then return nil end
	local ok, rig = pcall(BeastRig.new, b.name, { scale = b.scale, groups = b.look.groups and table.clone(b.look.groups) }, folder)
	if not ok or not rig then return nil end
	local anims = script.Parent:FindFirstChild("Anim")
	local got, fn = pcall(require, anims and anims:FindFirstChild(b.name))
	if not got then rig:destroy() return nil end
	local w = { b = b, rig = rig, fn = fn, see = -1, skin = {}, s = { anim = "", animT = 0, speed = 0, tells = {}, seed = 3 } }
	w.s.attr = function(n) return w.attrs and w.attrs[n] end
	for piece, part in rig.skin do
		local n = string.match(piece, "^coat(%d)")
		if part.Transparency < 1 and not (Controls.device == "touch" and n and tonumber(n) >= 3 and b.name == "unicorn") then table.insert(w.skin, part) end -- a phone: fewer layers of coat
		part.Transparency = 1
		for _, x in b.burn do if string.find(piece, x, 1, true) then part.Material, part.Color, part.CastShadow = Enum.Material.Neon, Color3.new(b.tint[1], b.tint[2], b.tint[3]), false end end
	end
	local holder = Instance.new("Part")
	holder.Name, holder.Size, holder.Transparency, holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = "Fire", V3(0.1, 0.1, 0.1), 1, true, false, false, false, false
	holder.CFrame = root
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex(s.color or "#ffd9a0"):Lerp(Color3.new(1, 1, 1), 0.2), 13, 0, false
	local at = Instance.new("Attachment")
	at.Parent = holder
	l.Parent = at
	w.lamp, w.light = at, l
	w.fire, w.breath = flames(holder, b.fire, false), flames(holder, b.breath, true)
	holder.Parent = folder
	return w
end
local function live_(w, t, dt, root)
	if t < 0 then return end
	if w.hand then -- the hand it lands on moves, and it moves with it
		local rig = Actors.rigOf and Actors.rigOf(w.hand)
		local c = rig and rig:boneCF("HandL")
		if c then
			local p = root:PointToObjectSpace(c.Position) + V3(0, 0.13, -0.1)
			w.b.perch = if w.b.perch then w.b.perch:Lerp(p, 1 - math.exp(-dt * 14)) else p
		end
	end
	local q = w.b:at(t)
	local s = w.s
	if s.anim ~= q.anim then s.anim, s.animT = q.anim, 0 else s.animT += dt end
	if q.since then s.animT = q.since end
	local cf = root * q.cf
	local stride = if w.b.name == "dragon" or w.b.name == "troll" then w.b.scale else 1 -- those two count their steps in their own size
	s.root, s.speed, w.attrs = cf, q.speed / stride, q.attrs
	s.lookAt, s.aim = q.eye and (root * CF(q.eye)).Position, q.aim and (root * CF(q.aim)).Position
	local ok, err = pcall(w.fn, w.rig, s, workspace:GetServerTimeNow(), math.min(dt, 0.1))
	if not ok and not w.warned then w.warned = true warn("[DayWonder] " .. w.rig.name .. ": " .. tostring(err)) end
	w.rig:apply(cf * (w.rig.mem.rootOffset or CFrame.identity))
	if math.abs(q.see - w.see) > 0.01 or q.see >= 1 and w.see < 1 or q.see <= 0 and w.see > 0 then
		w.see = q.see
		for _, part in w.skin do part.Transparency = 1 - q.see end
	end
	local p, k = w.b:lamp(t)
	w.lamp.WorldPosition = (root * CF(p)).Position
	w.light.Brightness = 2.6 * k * (if #w.fire > 0 then 0.9 + 0.1 * math.sin(t * 17) * math.sin(t * 7) else 1)
	local blow = w.b:breathes(t)
	for _, list in { w.fire, w.breath } do
		for _, f in list do
			local on = if list == w.breath then blow else q.see > 0.5
			if f.e.Enabled ~= on then f.e.Enabled = on end
			local c = w.rig.world[f.bone]
			if on and c then
				local at = c * CF(f.off * w.b.scale)
				f.a.WorldCFrame = if list == w.breath then at else CFrame.lookAt(at.Position, at.Position + V3(0, 1, 0), V3(1, 0, 0))
			end
		end
	end
	if w.breath[1] and blow and not w.roared then w.roared = true noise({ "explode", 0.35, 0.5 }, cf.Position) end
end
-- small things standing about near the customer: they are whole props of the map, and go back to the hair where they stood
local function goods(at)
	local list = {}
	local stage = ClientState.data.stage or 1
	for _, n in if stage == 1 then { "Area_road", "Area_road2", "Area_road3" } else { "Shop" .. stage } do
		local map = workspace:FindFirstChild(n)
		for _, m in if map then map:GetDescendants() else {} do
			if m:IsA("Model") and #list < 26 then
				local parts, low, high, mid = {}, 1e9, -1e9, V3(0, 0, 0)
				for _, q in m:GetChildren() do
					if q:IsA("BasePart") and #parts < 13 then
						table.insert(parts, { q, q.CFrame })
						low, high = math.min(low, q.Position.Y - q.Size.Y / 2), math.max(high, q.Position.Y + q.Size.Y / 2)
						mid += q.Position
						if math.max(q.Size.X, q.Size.Z) > 2.6 then low = -1e9 end
					end
				end
				if #parts > 0 and #parts < 13 and high - low < 2 and low - at.Y > 1.6 and low - at.Y < 6 and (mid / #parts - at).Magnitude < 15 then
					table.insert(list, { parts = parts, y = 0, v = 0, mid = mid / #parts, a = 0.6 + (#list * 0.37) % 0.8, turn = 0 })
				end
			end
		end
	end
	return list
end
local function stop()
	local w = live
	if not w then return end
	live = nil
	w.conn:Disconnect()
	for _, g in w.goods do for _, q in g.parts do if q[1].Parent then q[1].CFrame = q[2] end end end
	if w.beast then pcall(w.beast.rig.destroy, w.beast.rig) end
	if w.beast and w.beast.hand and w.beast.hand.Parent then w.beast.hand:SetAttribute("Perch", nil) end
	w.folder:Destroy()
	hush.Enabled = false
	DayFilm.stop()
end
Wonder.stop = stop
local function step(dt)
	local w = live
	w.t += dt
	local s, t = w.s, w.t
	if t >= s.long then return stop() end
	local tip = DayFilm.tip(w.q.actor, w.root)
	s.tipNow = tip
	if t < 0 and tip then w.last = tip elseif t >= 0 and not w.fired then
		w.fired = true
		noise(SOUND[s.kind][1], w.root.Position)
		if s.kind == "none" then cough(w) end
	end
	DayFilm.step(t, tip)
	s:at(t, w.out)
	if w.beast then live_(w.beast, t, dt, w.root) end
	s.now = w.out
	local parts, cfs = w.parts, w.cfs
	for i, p in w.list do
		local o = w.out[i]
		local k = o.k
		if k < 0.01 then
			if p.k ~= 0 then p.part.Transparency = 1 end
			p.k = 0
			cfs[i] = w.away
			continue
		end
		if p.k <= 0 then p.part.Transparency = p.trans end
		if p.rod then
			p.part.Size = V3(o.long or 0.1, p.base.Y * k, p.base.Z * k)
			cfs[i] = w.root * o.cf * CFrame.Angles(0, math.pi / 2, 0)
		else
			if math.abs(k - p.k) > 0.02 or o.long then p.part.Size = V3(p.base.X * k, p.base.Y * k * (o.long or 1), p.base.Z * k) end
			cfs[i] = w.root * o.cf
		end
		p.k = k
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	local at, b, range = s:light(t)
	w.lamp.CFrame = w.root * CF(at)
	w.light.Brightness, w.light.Range = b * (if Theme.calm and s.kind == "tempest" then 0.4 else 1), math.min(60, range)
	local d = s:dim(t)
	hush.Enabled = d > 0.01
	hush.Brightness, hush.Saturation, hush.Contrast = -0.11 * d, -0.16 * d, 0.2 * d
	if s:jump(t) > 0 then
		if not w.jumped then
			local k = s:jump(t) * (if Theme.calm then 0.3 else 1)
			for _, g in w.goods do g.v += (2.2 + 5 * k) * k * g.a g.spin = (g.a - 1) * 5 * k end
			if t > 0.2 or s.wrong then noise({ "teacup", 0.35 * k, 0.9 }, w.root.Position) end
		end
		w.jumped = true
	else w.jumped = false end
	for _, g in w.goods do
		if g.v ~= 0 or g.y ~= 0 then
			g.v -= 22 * dt
			g.y += g.v * dt
			g.turn += (g.spin or 0) * dt
			if g.y <= 0 then
				g.y = 0
				g.v = if g.v < -1 then -g.v * 0.32 else 0
				g.spin = 0
				g.turn *= 0.5
				if g.v == 0 then g.turn = 0 end
			end
			local m = CF(g.mid + V3(0, g.y, 0)) * CFrame.Angles(0, g.turn, 0) * CF(-g.mid)
			for _, q in g.parts do q[1].CFrame = m * q[2] end
		end
	end
	local late = SOUND[s.kind][2]
	if late and not w.second and t > math.min(1.2, s.long * 0.3) and not s.wrong then
		w.second = true
		noise(late, w.root.Position)
	end
end
function Wonder.play(q)
	stop()
	local s = Show.new({ kind = q.kind, r = q.r, wrong = q.wrong, seed = q.n, few = Controls.device == "touch", color = q.color })
	s.wind = q.wind or 1
	local folder = Instance.new("Folder")
	folder.Name = "DayWonder"
	local root = q.cf
	if (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > 120 then return folder:Destroy() end -- somebody is off at the bench: it is not for them
	local w = { s = s, q = q, t = -((q.look or 0) + (q.wind or 0) + 0.4), folder = folder, root = root, out = {}, cfs = {}, parts = {}, away = CF(root.Position - V3(0, 60, 0)), goods = goods(root.Position) }
	w.list = build(s, folder)
	for i, p in w.list do w.parts[i], w.cfs[i] = p.part, w.away end
	w.lamp = Instance.new("Part")
	w.lamp.Size, w.lamp.Transparency, w.lamp.Anchored, w.lamp.CanCollide, w.lamp.CanQuery, w.lamp.CanTouch, w.lamp.CastShadow = V3(0.1, 0.1, 0.1), 1, true, false, false, false, false
	w.light = Instance.new("PointLight")
	w.light.Color, w.light.Shadows, w.light.Brightness = Color3.fromHex(q.color or "#ffd9a0"):Lerp(Color3.new(1, 1, 1), 0.25), false, 0
	w.light.Parent = w.lamp
	w.lamp.Parent = folder
	air(s, folder, root, -w.t)
	folder.Parent = workspace
	live = w
	s.color = q.color
	local comes = not s.wrong and not (q.quick and s.r < 3) and Beasts.new(s.kind, s.r, s.long, 1) ~= nil
	s.beast = comes and BeastRig.made(Beasts.WHO[s.kind].name) or nil
	local side = DayFilm.play(q, s, root) or 1
	if comes then w.beast = summon(s, folder, root, side) end
	if w.beast and w.beast.b.name == "owl" and q.actor then
		w.beast.hand = q.actor
		q.actor:SetAttribute("Perch", Beasts.touch(s.long)) -- Anim/day_swish: he holds his hand out for it
	end
	w.conn = RunService.RenderStepped:Connect(function(dt)
		local ok, e = pcall(step, math.min(dt, 0.1))
		if not ok then
			warn("[DayWonder] " .. tostring(e))
			stop()
		end
	end)
end
function Wonder.live() return live end
function Wonder.start()
	hush = Instance.new("ColorCorrectionEffect")
	hush.Name, hush.Enabled = "DayHush", false
	hush.Parent = Lighting
	DayFilm.start()
	local last = ClientState.data.wonder and ClientState.data.wonder.n
	ClientState.changed:Connect(function(patch)
		local q = patch.wonder
		if type(q) == "table" and q.n ~= last then
			last = q.n
			local ok, e = pcall(Wonder.play, q)
			if not ok then warn("[DayWonder] " .. tostring(e)) stop() end
		end
		if patch.phase and live then stop() end -- the shop may be about to change under it
	end)
end
return Wonder
