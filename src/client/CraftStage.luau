--!nonstrict
-- A WAND IS MADE IN YOUR OWN HANDS. Owner: next chat. Map: world/Workcart.luau on the road, world/Workroom.luau in a shop (Shared/WorkPlace says which; loaded by server/InspectStage). Choreography: Shared/CraftWalk (pure). Panels: UI/CraftWalkView (the four games), UI/Bench (the order of things).
-- One long bench, four stations. The eye, both hands, the knife, the plume and the iron all come from CraftWalk at one time T; the hand games move T on as the player works, and between them the eye walks to the next station.
--   CraftStage.open(job) → bool    job = { wood, core, rune, handle, pattern, id }      false = no room, no hands or no wand to show: the bench then uses its old pictures
--   CraftStage.go(id)              the station of "carve" | "core" | "bind" | "flick": walks there if it is the next one, else cuts to it
--   CraftStage.work(id, k)         that game is k (0..1) done. T follows it, never backwards, never in a jump
--   CraftStage.done(id) → bool     true when the picture has caught up with a finished game
--   CraftStage.beat(id, hints, done) → skip     the breath between two games is the walk itself (the shape UI/CraftBeats asks of a station)
--   CraftStage.play(id, kind, game)   that station's hand game (Shared/CraftPlay, UI/PlayView): the walk stops at Play.HOLD[id], from there the game moves the hands, the props and the eye until CraftStage.over()
--   CraftStage.live() → bool       the hands are the player's now
--   CraftStage.burst(p, n, color?, smoke?), CraftStage.say(name, vol, pitch)      sparks at a place of the game (wand units), a sound
--   CraftStage.pixel(name) → Vector3?    "tip" | "grip" of the wand in the world
--   CraftStage.close()
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local V3, CF = Vector3.new, CFrame.new
local Stage = {}
local Camera, Audio, meshes
local st: any = nil
local started = false
local made = -1 -- wands made in this visit: somebody who knows the way walks it faster
local function opt(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local ORDER = { "carve", "core", "bind", "flick" }
local NEXT = { bore = "core", seal = "bind", quench = "flick" }
local SAY = { step = { "step_wood_", 4, 0.5 }, carve = { "carve_", 4, 0.8 }, roll = { "creak_soft", 0, 0.5 }, land = { "knock_wood_", 2, 0.5 }, cloth = { "paper_", 3, 0.3 }, ember = { "sparkle", 0, 0.4 }, bloom = { "forge_bloom", 0, 0.8 }, seal = { "bench_thump", 0, 0.8 },
	bellows = { "forge_bellows", 0, 0.9 }, iron = { "forge_iron_ring", 0, 0.5 }, brand = { "forge_brand", 0, 1 }, hiss = { "forge_brand_off", 0, 0.7 }, quench = { "forge_quench", 0, 1 }, touch = { "ui_move", 0, 0.4 }, lift = { "whoosh_", 3, 0.4 }, whoosh = { "whoosh_", 3, 1 }, spark = { "sparkle", 0, 1 }, light = { "candle", 0, 0.8 } }
local function hex(c) return if typeof(c) == "Color3" then c else Color3.fromHex(c) end
local HOT, WARM = Color3.fromHex("#ffb04a"), Color3.fromHex("#ff5a14")
local HEAT = { face = 1, head = 0.8, rim = 0.9, back = 0.7, plate = 0.74, heat1 = 0.7, heat2 = 0.66, heat3 = 0.5, heat4 = 0.34, heat5 = 0.2, heat6 = 0.1, heat7 = 0.04 } -- from the face up to the handle

local function map()
	local CS = opt("ClientState")
	local m = require(Shared.WorkPlace).find(workspace, CS and CS.data) -- the cart or the shop: where it is truly made
	local marks = m and m:FindFirstChild("Markers")
	if marks and marks:FindFirstChild("Origin") and marks:FindFirstChild("WandRest") then return m, marks end
	return nil
end
function Stage.isOpen() return st ~= nil end
function Stage.map() return st and st.map end -- the place this wand is made in
function Stage.time() return st and st.t end

-- one set of parts that share a frame. It is moved, shown and hidden as a whole, and only touched when something changes
local function set(name, colors)
	local rig = Rig.exists(name) and Rig.new(name, { scale = st.S, colors = colors }, st.folder, meshes)
	return rig and { rig = rig, seen = true, base = nil } or nil
end
-- the player's own hand: one skin that bends (people/hands.py), over the cuff and sleeve of the old one. nil while that body is not loaded: the old hand of eighteen pieces then stays
local FINGERS = { "Thumb", "Index", "Middle", "Ring", "Pinky" }
local function hand(side)
	local q = set("hand_fine_" .. side)
	local ok, Beast = pcall(require, script.Parent.BeastRig)
	local okS, skin = pcall(function() return ok and Beast.made("hand_" .. side) and Beast.new("hand_" .. side, { scale = st.S }, st.folder) or nil end)
	if not q or not okS or not skin then return q end
	q.skin = skin
	for _, it in q.rig.items do
		if it.pc.slot == "skin" or it.pc.slot == "nail" then it.gone = true it.part.LocalTransparencyModifier = 1 it.part.CastShadow = false end
	end
	return q
end
local function bend(q, h) -- each joint has a bone that turns half as far: a bent knuckle stays round
	local pose = table.clone(h.pose)
	for _, n in FINGERS do
		for k = 1, 3 do
			local c = h.pose[n .. k]
			if c then pose[n .. "H" .. k] = CFrame.identity:Lerp(c, 0.5) end
		end
	end
	q.skin.pose = pose
	q.skin:apply(h.wrist)
end
local function show(s, on)
	if not s or s.seen == on then return end
	s.seen = on
	for _, it in s.rig.items do if not it.gone then it.part.LocalTransparencyModifier = if on then 0 else 1 end end
	if s.skin then for _, p in s.skin.skin do p.LocalTransparencyModifier = if on then 0 else 1 end end
end
local function put(s, cf, scale) -- scale = Vector3?, along the frame's own axes
	if not s then return end
	if scale then
		s.base = s.base or {}
		for i, it in s.rig.items do
			local b = s.base[i]
			if not b then b = { size = it.part.Size, at = it.off.Position } s.base[i] = b end
			it.part.Size = Vector3.new(math.max(b.size.X * scale.X, 0.02), math.max(b.size.Y * scale.Y, 0.02), math.max(b.size.Z * scale.Z, 0.02))
			it.off = CF(b.at * scale) * it.off.Rotation
		end
	end
	s.rig:apply(cf)
end

-- the loose pieces of a hand game: balls, blocks, rods and small models, taken from a pool and only touched when they change
local function pooled(s, k)
	local pool = s.pool[k]
	if not pool then pool = { n = 0 } s.pool[k] = pool end
	pool.n += 1
	local q = pool[pool.n]
	if q then return q end
	if k == "ball" or k == "disc" or k == "block" or k == "cyl" then
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Play", true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if k == "ball" then p.Shape = Enum.PartType.Ball elseif k == "cyl" then p.Shape = Enum.PartType.Cylinder elseif k == "disc" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		p.Parent = s.folder
		q = { parts = { p }, size = true }
	else
		local rig = Rig.new(k, { scale = s.S }, s.folder, meshes)
		q = { parts = {}, rig = rig }
		for i, it in rig.items do
			q.parts[i] = it.part
			it.part.CastShadow = false
		end
	end
	pool[pool.n] = q
	return q
end
local function pieces(s, list)
	for _, pool in s.pool do pool.n = 0 end
	for _, e in list do
		local q = pooled(s, e.model or e.k)
		if q.rig then q.rig:apply(e.cf) else q.parts[1].CFrame = e.cf end
		local sig = e.color[1] + e.color[2] * 3.1 + e.color[3] * 9.7 + (if e.neon then 50 elseif e.wood then 90 else 0)
		if q.sig ~= sig then
			q.sig = sig
			local c = Color3.new(e.color[1], e.color[2], e.color[3])
			local mat = if e.neon then Enum.Material.Neon elseif e.glass then Enum.Material.Glass elseif e.metal then Enum.Material.Metal elseif e.skin then Enum.Material.Fabric elseif e.wood then Enum.Material.Wood else Enum.Material.SmoothPlastic
			for _, p in q.parts do p.Color, p.Material, p.Reflectance = c, mat, if e.shine then 0.06 else 0 end
		end
		local tr = e.tr or 0
		if q.tr ~= tr then q.tr = tr for _, p in q.parts do p.Transparency = tr end end
		if q.off then q.off = false for _, p in q.parts do p.LocalTransparencyModifier = 0 end end
		if q.size and e.size and q.was ~= e.size then q.was = e.size q.parts[1].Size = Vector3.new(math.max(e.size.X, 0.02), math.max(e.size.Y, 0.02), math.max(e.size.Z, 0.02)) end
	end
	for _, pool in s.pool do
		for i = pool.n + 1, #pool do
			local q = pool[i]
			if not q.off then q.off = true for _, p in q.parts do p.LocalTransparencyModifier = 1 end end
		end
	end
end
-- a hand at work is alive: the fingers that hold least let go a little and take hold again, one after the other, more when the hand hurries. They only ever open, so nothing goes through anything
local Bones = require(Shared.HandBones)
local HandLife = require(Shared.HandLife)
local Flow = require(Shared.CraftFlow)
local EASE = { 0.02, 0.05, 0.03, 0.1, 0.17 }
local function alive(side, h, t, hurry)
	local pose = table.clone(h.pose)
	for i, f in Bones do
		local n = f.name
		local w = math.max(0, math.sin(t * 1.25 - i * 0.75 + (if side == "left" then 2.2 else 0))) ^ 2
		local open = EASE[i] * (0.55 * w + 0.9 * hurry)
		if i == 2 then open += 0.09 * math.max(0, math.sin(t * 0.83 + (if side == "left" then 1 else 3))) ^ 14 end -- now and then the first finger taps
		if open > 0.002 then
			for k = 1, 3 do
				local a = f.axis[k]
				if side == "left" then a = V3(a.X, -a.Y, -a.Z) end
				local c = pose[n .. k]
				if c then pose[n .. k] = c * CFrame.fromAxisAngle(a, -open * (if k == 1 then 0.6 elseif k == 2 then 1 else 0.7)) end
			end
		end
	end
	return { wrist = h.wrist, pose = pose }
end
local function sound(e)
	local q = SAY[e[2]]
	if not q or not Audio or not Audio.play then return end
	pcall(Audio.play, if q[2] > 0 then q[1] .. math.random(1, q[2]) else q[1], nil, { vol = q[3] * e[3], pitch = e[4] })
end
local function puff(part, o)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/" .. (if o.smoke then "smoke_main.dds" else "sparkles_main.dds")
	e.Color = ColorSequence.new(hex(o.color))
	e.LightEmission, e.LightInfluence = if o.smoke then 0.1 else 0.9, if o.smoke then 0.8 else 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size), NumberSequenceKeypoint.new(1, if o.smoke then o.size * 5 else 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if o.smoke then 0.72 else 0.05), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(o.life[1], o.life[2]), NumberRange.new(o.speed[1], o.speed[2]), Vector2.new(o.spread or 180, o.spread or 180)
	e.Acceleration, e.Drag, e.Rate, e.Rotation = V3(0, o.g or -10, 0), 1.6, 0, NumberRange.new(0, 360)
	e.Parent = part
	return e
end

-- ── the picture at time T ──
local function draw(dt)
	local s = st
	local o = Flow.kit(s.walk, s.walk:at(s.t), s.byHand)
	if s.walked and s.t - s.walkedT > 1e-4 then s.stir = s.walk:stir(s.walked, o, s.t - s.walkedT) end
	if not s.walked or s.t ~= s.walkedT then s.walked, s.walkedT = { cam = o.cam, right = o.right, left = o.left, props = table.clone(o.props) }, s.t end
	local g = s.game
	if g and g.live then
		o = s.Play.show(s.walk, o, g.g:picture())
		if not s.mix and g.kind ~= "reveal" and Flow.leaps(s.raw, o, s.S) then s.mix = { o = s.o, k = 0, len = 0.5, inside = true } end -- between two parts of a game
	end
	s.raw = if g and g.live then o else nil
	if s.mix then -- from the walk into the game and back: nothing jumps
		s.mix.k += dt / (s.mix.len or Flow.LEN)
		if s.mix.k >= 1 then s.mix = nil else o = Flow.between(s.mix.o, o, s.mix.k, s.S, s.mix.inside) end
	end
	-- a game may put a hand somewhere else from one frame to the next (a new blow, a new thread): Shared/HandLife takes it there in a bow
	if dt > 0 then Flow.keep(s.o, o, dt) end
	s.o = o
	o = table.clone(o) -- what follows is only for the eye: s.o stays what the rules say
	s.shine = s.shine or {}
	Flow.light(s.shine, o, dt)
	if dt > 0 then s.life:step(dt, o) end
	local list = table.clone(o.extra or {}) -- not into the picture itself: that is kept for the next change
	for _, q in s.worn do -- what has been put on the wand stays on it: the cord, the collar
		local wf = o.props.wand.cf
		local l = s.walk.origin:Inverse() * wf
		for _, e in s.Play.place(s.walk, q:worn(CF(l.Position / s.S) * l.Rotation)) do table.insert(list, e) end
	end
	s.wake = (s.wake or 0) + ((s.streak or 0) - (s.wake or 0)) * math.min(1, dt * 2)
	if s.wake > 0.05 then -- good work wakes it: each step done well and there is more light about the wood, winding round it
		local wf, c = o.props.wand.cf, s.coreColor
		for i = 1, math.floor(5.5 * s.wake) do
			local k = (i * 0.618 + s.clock * (0.05 + 0.02 * s.wake)) % 1
			local a = i * 2.4 + s.clock * (0.7 + 0.35 * s.wake)
			local r = 0.21 + 0.05 * math.sin(s.clock * 2 + i)
			local z = 0.016 + 0.011 * math.sin(s.clock * 5 + i * 1.7)
			table.insert(list, { k = "ball", cf = wf * CF(math.cos(a) * r * s.S, math.sin(a) * r * s.S, (0.4 - 3.1 * k) * s.S), size = V3(z, z, z) * 2 * s.S, color = { c.R + (1 - c.R) * 0.35, c.G + (1 - c.G) * 0.35, c.B + (1 - c.B) * 0.35 }, neon = true, tr = 0.1 })
		end
	end
	if #list > 0 or s.dirty then
		pieces(s, list)
		s.dirty = #list > 0
	end
	-- hands
	for side, h in { right = o.right or false, left = o.left or false } do
		local q = s[side]
		show(q, h ~= false)
		if h then
			local was = s["was" .. side]
			local v = if was and dt > 0 then (h.wrist.Position - was).Magnitude / dt / s.S else 0
			s["was" .. side] = h.wrist.Position
			local hv = s["hurry" .. side] or 0
			hv += (math.clamp(v / 5, 0, 1) - hv) * math.min(1, dt * 8)
			s["hurry" .. side] = hv
			h = alive(side, h, s.clock, hv)
			q.rig.pose = h.pose
			q.rig:apply(h.wrist)
			if q.skin then bend(q, h) end
		end
	end
	-- the wood: bark, then the pale wood under it, then the wand itself
	local wand = o.props.wand.cf
	s.wandCF = wand
	put(s.wand, wand)
	for i, it in s.wand.rig.items do
		local id = it.pc.id
		if it.pc.slot == "core" then it.part.LocalTransparencyModifier = if o.oil > 0.9 and (o.core > 0.02 or s.hadCore) then 0 else 1
		elseif id ~= "wood" and id ~= "shaft" then it.part.LocalTransparencyModifier = if o.oil > 0.1 then 0 else 1 end
	end
	for j, it in s.bark.rig.items do it.part.LocalTransparencyModifier = if j + 1 > o.bark then 0 else 1 end
	for j, it in s.pale.rig.items do it.part.LocalTransparencyModifier = if j + 1 >= o.pale and j < o.bark then 0 else 1 end
	if o.bark < 29 then put(s.bark, wand) end
	if o.turn then -- it is on the lathe (Shared/CraftCarve): only what is left of the bark, a little thicker than on the stick
		for _, it in s.wand.rig.items do it.part.LocalTransparencyModifier = 1 end
		for j, it in s.bark.rig.items do it.part.LocalTransparencyModifier = if o.turn.bark[j] then 0 else 1 end
		put(s.bark, o.turn.cf, if s.barkK ~= o.turn.k then V3(o.turn.k, o.turn.k, 1) else nil)
		s.barkK = o.turn.k
	elseif s.barkK then
		put(s.bark, wand, V3(1, 1, 1))
		s.barkK = nil
	end
	if o.pale < 29 then
		put(s.pale, wand, if s.paleK ~= o.paleK then V3(o.paleK, o.paleK, 1) else nil)
		s.paleK = o.paleK
	end
	local mark = s.rune
	if mark then
		local on, hot = o.rune > 0.02, o.runeHot > 0.12
		if mark.on ~= on or mark.hot ~= hot then
			mark.on, mark.hot = on, hot
			for _, p in mark.parts do
				p.LocalTransparencyModifier = if on then 0 else 1
				p.Material = if hot then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
		if on then
			local c = Color3.fromHex("#1a0c07"):Lerp(WARM, math.clamp(o.runeHot * 1.6, 0, 1)):Lerp(HOT, o.runeHot ^ 2)
			for i, p in mark.parts do
				mark.cfs[i] = wand * mark.offs[i]
				p.Color = c
			end
			workspace:BulkMoveTo(mark.parts, mark.cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	for name, q in s.props do
		local p = o.props[name]
		local on = p ~= nil and (p.show or 1) > 0.01
		show(q, on)
		if on then put(q, p.cf, p.scale) end
	end
	-- the iron cools from its face
	if s.props.iron and s.props.iron.seen then
		for _, it in s.props.iron.rig.items do
			local k = HEAT[it.pc.id]
			if k then
				local h = math.clamp(k * o.heat - (1 - o.heat) * 0.15, 0, 1)
				local hot = h > 0.25
				if it.hot ~= hot then
					it.hot = hot
					it.part.Material = if hot then Enum.Material.Neon else Enum.Material[it.pc.mat or "Metal"]
				end
				it.part.Color = if hot then WARM:Lerp(HOT, h * h):Lerp(hex("#3a0c04"), 1 - math.clamp(h * 1.25, 0, 1)) else hex(it.pc.color)
			end
		end
	end
	-- light: the two nearest stations burn, the rest are out. The rune, the core and the iron light the hands
	for i, g in s.lamps do
		local k = math.clamp(1.3 - math.abs(o.station - (i - 1)), 0, 1)
		k = k * k * (3 - 2 * k) * (o.dim or 1)
		local fire = if i == 3 then o.atFire or 0 else 0
		if g.k ~= k or g.fire ~= fire then
			g.k, g.fire = k, fire
			for _, l in g.list do
				l.light.Brightness = l.base * k * (if l.base > 1.5 then 1 - 0.45 * fire else 1)
				l.light.Enabled = k > 0.02
			end
		end
	end
	local flick = 0.86 + 0.09 * math.sin(s.clock * 11.3) + 0.07 * math.sin(s.clock * 17.1 + 1)
	local glow, at, col = 0, wand.Position, s.coreColor
	if o.runeHot > 0.02 then glow, col = 2.4 * o.runeHot, WARM elseif o.core > 0 and s.t < s.STEP.core[2] then glow, at = 1.6 * (1 - 0.6 * o.sealed), (wand * CF(0, 0, (0.42 - 3.1 * o.core) * s.S)).Position end
	local sink = o.sink
	if sink then glow, at = 3.4 * sink.b, (wand * CF(0, 0, sink.z * s.S)).Position + V3(0, -0.3 * s.S, -0.02 * s.S) end -- only light: it runs down just before the wood, so that the grain itself lights up as it passes (a thing that shines looked stuck on)
	if s.props.iron and s.props.iron.seen and o.props.iron and s.t > s.STEP.bind[1] and o.heat > 0.3 then glow, at, col = 2 * o.heat * (1 - 0.5 * (o.atFire or 0)), (o.props.iron.cf * CF(0, -1.6 * s.S, -0.4 * s.S)).Position, WARM end
	if o.lamp then
		s.glowPart.CFrame = CF(o.lamp.p)
		s.glow.Brightness, s.glow.Color = o.lamp.b * (0.93 + 0.07 * flick), Color3.new(o.lamp.color[1], o.lamp.color[2], o.lamp.color[3])
	else
	s.glowPart.CFrame = CF(at + V3(0, 0.3 * s.S, 0.3 * s.S))
	s.glow.Brightness, s.glow.Color = glow * flick, col
	end
	for i, f in s.flames do
		local k = o.flames[i] or 0
		f.flame.LocalTransparencyModifier = if k > 0.02 then 0 else 1
		if k > 0.02 then f.flame.Size = f.size * V3(k, k * (1 + 0.08 * math.sin(s.clock * 13 + i * 2)), k) end
		if f.light then f.light.Brightness = 1.1 * k * flick end
	end
	-- chips from under the blade, embers from the coals, steam from the bucket
	s.smoke.Rate = (o.smoky or 0) * 9
	s.fx.CFrame = o.lamp and CF(o.lamp.p) or s.o.props.knife and s.t < s.STEP.carve[2] and wand * CF(0.02 * s.S, 0.13 * s.S, -1.4 * s.S) or CF(at)
	local cutting = false
	for _, q in s.walk.strokes do
		local u = (s.t - q[1]) / q[2]
		if u > 0.04 and u < 0.96 and s.moved then
			cutting = true
			local e = u * u * (3 - 2 * u)
			s.fx.CFrame = wand * CF(0.02 * s.S, 0.13 * s.S, (q[3] + (q[4] - q[3]) * e) * s.S)
		end
	end
	s.chips.Rate = if cutting then 38 else 0
	for _, e in s.walk:events(s.told, s.t) do
		sound(e)
		if e[2] == "bloom" then s.sparks:Emit(46) elseif e[2] == "seal" then s.sparks:Emit(18) elseif e[2] == "brand" then s.sparks:Emit(26) s.smoke:Emit(8) elseif e[2] == "quench" then s.smoke:Emit(24) elseif e[2] == "spark" then
			s.fx.CFrame = wand * CF((s.walk.tip or Vector3.new(0, 0, -2.78)) * s.S)
			s.sparks:Emit(30)
		end
		if e[2] == "seal" or e[2] == "brand" then if Camera and Camera.shake then pcall(Camera.shake, 0.12, 0.25) end end
	end
	s.told = s.t
	for _, c in s.coals do c.part.Color = c.color:Lerp(Color3.new(1, 0.78, 0.4), math.clamp(o.blow * 0.6 + 0.12 * math.sin(s.clock * 2.1 + c.seed), 0, 1)) end
end

local function tick(dt)
	local s = st
	if not s then return end
	dt = math.min(dt, 1 / 15)
	s.clock += dt
	-- the last station's fingers are worked out a moment at a time while the first ones are played
	if not s.ready and s.walk.hand and s.walk.hand.work then
		local from = os.clock()
		repeat s.ready = s.walk.hand:work() until s.ready or os.clock() - from > 0.0012
	end
	local g0 = s.game
	local gap = s.want - s.t
	local v = 0
	local wait = s.mix ~= nil and s.mix.len == nil -- what the hands are on their way to must not run off meanwhile
	-- what is only looked at gets shorter with every wand, and a press hurries it along (Stage.hurry)
	s.hurried = math.max(0, (s.hurried or 0) - dt)
	local quick = (1 + 0.28 * math.min(3, made)) * (if s.hurried > 0 then 1.8 else 1)
	if gap > 0 and not wait then v = if s.pace == "walk" then math.min(quick, gap * 6 + 0.1) else math.clamp(gap * 1.6, 0.25, 1.9) * quick end
	if wait then s.v = 0 end
	s.v += (v - s.v) * math.min(1, dt * 7) -- hands do not start or stop at once
	local before = s.t
	-- where nothing stirs, nobody has to wait: such a moment goes by up to 2.6 times as fast. It slows down at once when something happens, and speeds up gently
	local h = if s.pace == "walk" and not (g0 and g0.live) then s.walk.haste(s.stir or 9) else 1
	s.haste = if h < (s.haste or 1) then h else (s.haste or 1) + (h - (s.haste or 1)) * math.min(1, dt * 5)
	s.t = math.min(s.want, s.t + s.v * s.haste * dt)
	s.moved = s.t - before > 1e-4
	local g = s.game
	if g and not g.live and s.t >= g.hold - 0.02 and s.o then
		g.live = true
		s.mix = { o = s.o, k = 0, len = if g.kind == "reveal" then 0.6 else nil } -- the reveal (RevealStage) has a clock of its own
	end
	local ok, err = pcall(draw, dt)
	if not ok and not s.warned then
		s.warned = true
		warn("[CraftStage] " .. tostring(err))
	end
	if s.onArrive and s.t >= s.want - 0.02 then
		local f = s.onArrive
		s.onArrive = nil
		f()
	end
end

function Stage.open(job)
	if st then Stage.close(true) end
	local m, marks = map()
	if not m then return false end
	local okW, Walk = pcall(require, Shared.CraftWalk)
	if not okW then return false end
	for _, n in { "hand_fine_right", "hand_fine_left", "craft_bark", "craft_pale", "bench_knife" } do if not Rig.exists(n) then return false end end
	-- the hands must be the real ones, never their stand-in blocks: until the model packs of this version are in, the bench keeps its old pictures
	if started then for _, n in { "hand_fine_right__palm", "hand_fine_left__palm", "craft_bark__b12", "craft_pale__p12" } do if not (meshes and meshes:FindFirstChild(n)) then return false end end end
	local Items = require(Shared.Items)
	local S = m:GetAttribute("Scale") or 4
	local plain = Items.wandModel({ pattern = job.pattern, wood = job.wood, core = job.core, handle = job.handle, rune = job.rune, id = job.id })
	local name = if Rig.exists(plain .. "_fine") then plain .. "_fine" else Walk.WAND
	local okN, walk = pcall(Walk.new, marks.Origin.CFrame, marks.WandRest.CFrame, S, name)
	if okN and not walk.hand and name ~= Walk.WAND then okN, walk = pcall(Walk.new, marks.Origin.CFrame, marks.WandRest.CFrame, S) end
	if not okN or not walk.hand then
		warn("[CraftStage] " .. tostring(walk))
		return false
	end
	local folder = Instance.new("Folder")
	folder.Name = "CraftStage"
	folder.Parent = workspace
	local core = Items.materials[job.core]
	local coreColor = if core and job.core ~= "none" and core.color then core.color else "#ffb45a"
	st = { map = m, name = name, S = S, walk = walk, STEP = Walk.STEP, folder = folder, t = 0, want = 0, v = 0, told = -1, clock = 0, pace = "walk", props = {}, lamps = {}, flames = {}, coals = {}, coreColor = hex(coreColor), hadCore = job.core ~= "none", undo = {}, pool = {}, worn = {}, Play = require(Shared.CraftPlay) }
	st.right, st.left = hand("right"), hand("left")
	st.life = HandLife.new(S)
	st.wand = set(name, { core = coreColor })
	st.bark, st.pale = set("craft_bark"), set("craft_pale")
	-- the rune they chose, stroke by stroke where the furnace burns it on this wand (Shared/ForgeMark)
	local okM, strokes = pcall(function() return require(Shared.ForgeMark).strokes(name, job.rune or "none", S, 1) end)
	if okM and #strokes > 0 then
		st.rune = { parts = {}, offs = {}, cfs = {} }
		for i, q in strokes do
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.LocalTransparencyModifier = "Burn", true, false, false, false, false, 1
			p.Size = V3(0.03 * S, 0.008 * S, q.len + 0.02 * S)
			p.Parent = folder
			st.rune.parts[i], st.rune.offs[i] = p, q.cf
		end
	end
	st.props.knife, st.props.plume, st.props.iron = set("bench_knife"), set(if Rig.exists(st.Play.coreModel(job.core)) then st.Play.coreModel(job.core) else "core_plume", { core = coreColor, glow = coreColor }), set(if Rig.exists("forge_iron_" .. tostring(job.rune)) then "forge_iron_" .. job.rune else "forge_iron_leaf")
	for n, m in { hammer = "craft_hammer", die = "craft_die", lathe = "craft_lathe", gouge = "craft_gouge", pot = "craft_pot" } do st.props[n] = set(m) end
	for i = 1, 6 do st.props["ribbon" .. i] = set("craft_ribbon_" .. (if i > 4 then 1 elseif i < 3 then 2 else 3)) end
	for i = 0, 3 do
		local g, list = m:FindFirstChild("Light" .. i, true), {}
		if g then for _, d in g:GetDescendants() do if d:IsA("Light") then
			local base = d:GetAttribute("Base") or d.Brightness
			d:SetAttribute("Base", base)
			table.insert(list, { light = d, base = base })
		end end end
		st.lamps[i + 1] = { list = list }
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and (string.find(d.Name, "coals") or string.find(d.Name, "grateglow")) and d.Material == Enum.Material.Neon then
			table.insert(st.coals, { part = d, color = d.Color, seed = #st.coals * 1.3 })
			local was = d.Color
			table.insert(st.undo, function() if d.Parent then d.Color = was end end)
		end
	end
	local function air(name_)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = name_, true, false, false, false, false, 1, V3(0.1, 0.1, 0.1)
		p.Parent = folder
		return p
	end
	st.glowPart, st.fx = air("Glow"), air("Fx")
	st.glow = Instance.new("PointLight")
	st.glow.Range, st.glow.Brightness = 3.2 * S, 0
	st.glow.Parent = st.glowPart
	st.chips = puff(st.fx, { color = "#e8c08c", size = 0.05 * S, life = { 0.4, 0.8 }, speed = { 1 * S * 0.4, 5 * S * 0.4 }, g = -26 })
	st.chips.LightEmission, st.chips.LightInfluence = 0, 1
	st.sparks = puff(st.fx, { color = "#ffb45a", size = 0.05 * S, life = { 0.5, 1.4 }, speed = { 2, 10 }, g = -7 })
	st.smoke = puff(st.fx, { smoke = true, color = "#c8c4c0", size = 0.18 * S, life = { 0.9, 2 }, speed = { 1, 4 }, spread = 40, g = 3 })
	for i = 1, 6 do
		local w = marks:FindFirstChild("Wick" .. i)
		if w then
			local f = air("Flame" .. i)
			f.Transparency, f.Material, f.Color, f.Shape = 0, Enum.Material.Neon, Color3.fromHex("#ffd27a"), Enum.PartType.Ball
			local size = V3(0.05 * S, 0.16 * S, 0.05 * S)
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Sphere
			sm.Parent = f
			f.CFrame = CF(w.CFrame.Position + V3(0, 0.08 * S, 0))
			local l = nil
			if i % 3 == 2 then
				l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = Color3.fromHex("#ffb060"), 3 * S, 0
				l.Parent = f
			end
			st.flames[i] = { flame = f, size = size, light = l }
		end
	end
	local okD, err = pcall(draw, 0)
	if not okD then
		warn("[CraftStage] " .. tostring(err))
		Stage.close(true)
		return false
	end
	if Camera then
		pcall(Camera.setUIMode, true, "walk")
		pcall(Camera.cutscene, function()
			local s = st or Stage._last
			return s.o.cam, s.o.fov
		end, { hold = true, sway = 0, blend = 0.7 })
	end
	-- before the camera is set (GameCamera is Camera + 1): hands and eye are then of the same moment. On RenderStepped they were a frame apart, and trembled in every walk
	RunService:BindToRenderStep("CraftStage", Enum.RenderPriority.Camera.Value, tick)
	st.con = { Disconnect = function() RunService:UnbindFromRenderStep("CraftStage") end }
	made += 1
	return true
end

function Stage.go(id)
	local s = st
	local q = s and s.STEP[id]
	if not q then return end
	s.pace, s.at = "walk", id
	if s.t > q[1] + 0.5 or s.t < q[1] - 4.2 then
		s.t = math.max(q[1] - 1.2, 0)
		s.told, s.v = s.t, 0
	end
	s.want = math.max(s.want, s.t, q[1])
	if s.want > q[2] then s.want = q[1] end
end
function Stage.work(id, k)
	local s = st
	local q = s and s.STEP[id]
	if not q then return end
	if s.at ~= id then Stage.go(id) end
	s.pace = if s.t < q[1] - 0.05 then "walk" else "work"
	s.want = math.max(s.want, q[1] + (q[2] - q[1]) * math.clamp(k, 0, 1))
end
-- the player's own hands. false = these pieces are not in this version: the bench plays the old game
function Stage.play(id, kind, g)
	local s = st
	if not s or s.warned then return false end
	for _, n in { "craft_hammer", "craft_die", "craft_lathe", "craft_gouge", "craft_pot", "craft_bird", "craft_wing", "craft_leaf", "craft_bud", "craft_flower", "craft_thimble", "craft_shard_1", "craft_seam_6" } do if not Rig.exists(n) then return false end end
	s.at, s.pace = id, "walk"
	local hold = s.Play.hold(id, kind)
	if s.t > hold or s.t < hold - 8 then
		s.t = hold - 0.6
		s.told, s.v = s.t, 0
	end
	s.want = hold
	s.game = { id = id, kind = kind, g = g, hold = hold }
	s.byHand = true
	return true
end
-- a step is over: was it well done? → how many in a row
function Stage.good(score)
	local s = st
	if not s then return 0 end
	s.streak = if score >= 0.85 then math.min(4, (s.streak or 0) + 1) else math.max(0, (s.streak or 0) - 1)
	if score >= 0.85 then
		local wf = s.o.props.wand.cf
		local l = s.walk.origin:Inverse() * (wf * CF(0, 0, -1.2 * s.S)).Position
		Stage.burst(l / s.S, 12 * s.streak, s.coreColor)
		Stage.say("sparkle", 0.35 + 0.1 * s.streak, 0.8 + 0.12 * s.streak)
	end
	return s.streak
end
function Stage.live() return st ~= nil and st.game ~= nil and st.game.live == true and (st.mix == nil or st.mix.len ~= nil) end -- not before the hands are there
function Stage.hurry() if st and not Stage.live() then st.hurried = 1.1 end end -- pressed while there is nothing to do: on with it
function Stage.shape() return st and st.name end
function Stage.walker() return st and st.walk, st and st.coreColor end
function Stage.over()
	local s = st
	local g = s and s.game
	if not g then return end
	s.game = nil
	if g.g.worn and g.g.done and #g.g:worn(CF()) > 0 then table.insert(s.worn, g.g) end
	s.mix = { o = s.o, k = 0 }
	s.t = math.max(s.t, math.min(s.Play.EXIT(g.id, g.kind), s.STEP[g.id][2]))
	s.want, s.told, s.v, s.pace = s.t, s.t, 0, "work"
end
function Stage.burst(p, n, color, smoke)
	local s = st
	if not s or not p then return end
	s.air = s.air or {}
	local k = (if smoke then "smoke" else "spark") .. tostring(color or "")
	local q = s.air[k]
	if not q then
		local part = Instance.new("Part")
		part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency, part.Size = "Air", true, false, false, false, false, 1, V3(0.1, 0.1, 0.1)
		part.Parent = s.folder
		q = { part = part, e = puff(part, if smoke then { smoke = true, color = color or "#c8c4c0", size = 0.12 * s.S, life = { 0.6, 1.5 }, speed = { 1, 5 }, spread = 60, g = 3 } else { color = color or "#ffb45a", size = 0.05 * s.S, life = { 0.35, 1 }, speed = { 3, 14 }, g = -14 }) }
		s.air[k] = q
	end
	q.part.CFrame = s.walk.origin * CF(p * s.S)
	q.e:Emit(n)
end
function Stage.say(name, vol, pitch)
	if Audio and Audio.play then pcall(Audio.play, name, nil, { vol = vol or 1, pitch = pitch or 1 }) end
end
function Stage.shake(a, t) if Camera and Camera.shake then pcall(Camera.shake, a, t) end end
function Stage.done(id)
	local s = st
	local q = s and s.STEP[id]
	return not q or s.t >= q[2] - 0.05 or s.warned == true
end
function Stage.beat(id, _, done)
	local s = st
	local to = s and NEXT[id]
	if not to then return false end
	Stage.go(to)
	s.onArrive = done
	return function() -- any button: the rest of the walk is quick, not cut
		if st == s and s.onArrive then
			s.onArrive = nil
			s.pace = "work"
			done()
		end
	end
end
function Stage.pixel(what)
	local s = st
	if not s then return nil end
	return (s.wandCF * CF((if what == "tip" then s.walk.tip or Vector3.new(0, 0, -2.78) else Vector3.new(0, 0, -0.2)) * s.S)).Position
end
function Stage.close(now)
	local s = st
	if not s then return end
	st = nil
	Stage._last = s
	if s.con then s.con:Disconnect() end
	if Camera and s.con then
		pcall(Camera.release, 0.6)
		pcall(Camera.setUIMode, false, "walk")
	end
	local function clear()
		for _, f in s.undo do f() end
		for _, g in s.lamps do for _, l in g.list do if l.light.Parent then l.light.Brightness, l.light.Enabled = l.base, true end end end
		s.folder:Destroy()
	end
	if now then clear() else task.delay(0.6, clear) end -- once the eye has left
end
Stage.ORDER = ORDER
function Stage.init() Camera, Audio = opt("Camera"), opt("Audio") end
function Stage.start()
	started = true
	task.spawn(function()
		meshes = RS:WaitForChild("Meshes", 30)
	end)
end
return Stage
