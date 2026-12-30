--!nonstrict
-- THE BINDING FURNACE, client side. Owner: forge. Map: world/Forge.luau (loaded by src/server/InspectStage.luau). Choreography: Shared/ForgeShow (pure). Parts: Shared/ForgeRig.
-- The furnace is magic and rather proud of it. It takes an iron and a dish of brass, wants air, shuts its door on the lot, chews, goes quiet, and spits the work out red-hot
-- over the wand. The iron brands the rune, the brass pours itself in.
--   ForgeView.show(wand, runeId, opts?) → bool   wand = a Wand record (Types.luau) or a design { wood, core, handle }. opts:
--        metal = false     no brass (a plain burnt rune)            short = true   the 4-second opening: already heating, two gulps, out it comes
--        eager, gulps, brisk, trace     see ForgeShow.new: how long and how loud; `trace` leaves the right of the picture free for a rune panel
--        own = true        handles the buttons itself: Cast = bellows, then hold Cast to brand, Back = leave
--   ForgeView.hide()                              back to the player's eyes, stage put back as it was
--   ForgeView.pump(strength 0..1) → quality 0..1  one squeeze of the bellows. A steady beat heats; hammering makes it sulk
--   ForgeView.heat(0..1)                          instead of pumping: how hot the iron is. At 1 (and the brass melted) the furnace takes over
--   ForgeView.brand(progress 0..1)                feed it BindSim's progress (sim.i / sim.n): iron down, press and trace, iron up. Then it finishes by itself
--   ForgeView.quench(wand, runeId, {metal, own, stay}) → bool   the bucket: steam, orange brass to gold. changed "quenched" when it is over
--        temper, sulky, depth, keepHot   from CraftChain.setup(work, "bind"): see ForgeShow.new
--   ForgeView.isOpen() → bool   ForgeView.act() → "arrive" "stoke" "swallow" "chew" "hush" "spit" "ready" "brand" "pour" "cool" "done" or nil
--   ForgeView.state() → { act, at, fire, iron, melt, metal, sulk, last } or nil
--   ForgeView.hints() → { {action, text}, ... }
--   ForgeView.changed:Connect(fn(what, data))     "open", "act" (data = its name), "ready" (call brand now), "sulk", "melted", "done", "close"
-- It never touches the BIND rules: UI/BindSim decides how well the rune was traced, this only shows it. If the stage is missing it warns once and does nothing.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Signal = require(Shared.Signal)
local Show = require(Shared.ForgeShow)
local ForgeRig = require(Shared.ForgeRig)
local Grip = require(Shared.ForgeGrip)

local ForgeView = {}
ForgeView.changed = Signal.new()
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", fire = "rbxasset://textures/particles/fire_main.dds" }
-- the furnace's own voice when the sound designer has made it ("forge_<name>"), otherwise the nearest thing already in the box: { name, volume, pitch }
local STAND_IN = {
	bellows = { "dodge", 0.7, 0.55 }, door_open = { "door_open", 0.7, 1.15 }, door_slam = { "gate", 0.9, 1.25 }, rattle = { "chain", 0.6, 1.2 }, iron_ring = { "bell_counter", 0.35, 0.7 }, clink = { "coin", 0.5, 1.1 },
	coal = { "chop", 0.4, 1.5 }, creak = { "creak", 0.5, 1 }, cough = { "troll_voice", 0.6, 0.8 }, inhale = { "cast_storm", 0.35, 1.4 }, glug = { "drip", 0.7, 0.8 }, gulp = { "hit", 0.7, 0.6 }, tick = { "clock_tick", 0.6, 1.3 },
	ptoo = { "wand_pop", 1, 0.7 }, brand = { "serpent_hiss", 0.7, 1.5 }, brand_off = { "serpent_hiss", 0.35, 1.9 }, pour = { "core_loop", 0, 1 }, quench = { "splash", 0.8, 1.1 }, bloom = { "sparkle", 0.8, 1 }, wood_set = { "step_wood", 0.4, 1.8 },
}
ForgeView.sounds = STAND_IN
local st: any = nil
local warned = false
local meshes: any = nil
local Camera, Controls, Audio
local last -- the wand that was here last: the bucket comes after the bench has closed the furnace

local function opt(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local function hex(c) return Color3.fromHex(c) end
local function sound(e)
	if not (Audio and Audio.play) then return end
	local own, s = "forge_" .. e.name, STAND_IN[e.name]
	local name, vol, pitch = own, 1, 1
	if not (Audio.has and Audio.has(own)) then
		if not s or s[2] <= 0 then return end
		name, vol, pitch = s[1], s[2], s[3]
	end
	pcall(Audio.play, name, nil, { vol = vol * (e.vol or 1), pitch = pitch * (e.pitch or 1) }) -- not placed in the world: the camera is a hand's width from all of it
end

-- ── particles, made from ForgeShow.FX ──────────────────────────────────────────────────────────────────────────────────
local function anchor(parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = true, false, false, false, false, 1, V3(0.2, 0.2, 0.2)
	p.Parent = parent
	return p
end
local function emitter(name, S, folder, tint)
	local f = Show.FX[name]
	local part = anchor(folder)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[f.tex]
	e.Color = ColorSequence.new(hex(tint or f.color), if tint then hex(tint):Lerp(hex(f.color2), 0.6) else hex(f.color2))
	e.LightEmission, e.LightInfluence = f.glow, if f.glow > 0.5 then 0 else 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, f.size[1] * 2 * S), NumberSequenceKeypoint.new(0.5, f.size[2] * 2 * S), NumberSequenceKeypoint.new(1, f.size[3] * 2 * S) })
	local thin = f.fade or 0
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, thin), NumberSequenceKeypoint.new(0.6, thin + (1 - thin) * 0.36), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(f.life[1], f.life[2])
	e.Speed = NumberRange.new(f.speed[1] * S, f.speed[2] * S)
	e.Acceleration = V3(f.accel[1], f.accel[2], f.accel[3]) * S
	e.Drag = f.drag
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-50, 50)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 0
	if f.flat then -- a ring: outward from the rim of a flat drum
		part.Size = V3(0.6 * S, 0.1, 0.6 * S)
		e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Outward
		e.SpreadAngle = Vector2.new(6, 6)
	else
		e.SpreadAngle = Vector2.new(f.spread, f.spread)
	end
	e.Parent = part
	return { part = part, e = e }
end
local function burst(s, name, at, n, tint)
	if not Show.FX[name] then return end
	-- a few of each kind in turn, so that two bursts in one breath do not drag each other about
	local key = name .. (tint or "")
	local pool = s.pool[key]
	if not pool then
		pool = { i = 0 }
		s.pool[key] = pool
	end
	pool.i = pool.i % 3 + 1
	pool[pool.i] = pool[pool.i] or emitter(name, s.S, s.folder, tint)
	local q = pool[pool.i]
	q.part.CFrame = if typeof(at) == "CFrame" then at else CF(at)
	q.e:Emit(math.max(1, math.floor(n * s.density + 0.5)))
end
local function flows(s)
	for _, f in s.show:flows() do
		local q = s.flow[f.id]
		if not q and f.rate > 0 then
			q = emitter(f.fx, s.S, s.folder)
			s.flow[f.id] = q
		end
		if q then
			q.part.CFrame = f.at
			q.e.Rate = f.rate * s.density
		end
	end
end

-- ── stage ─────────────────────────────────────────────────────────────────────────────────────────────────────────────
local function stage()
	local map = workspace:FindFirstChild("Forge")
	local marks = map and map:FindFirstChild("Markers")
	if map and marks and marks:FindFirstChild("WandRest") and map:FindFirstChild("Melt") and map:FindFirstChild("Irons") then return map end
	if not warned then
		warned = true
		warn("[ForgeView] the Forge map is not loaded: the furnace is switched off")
	end
	return nil
end
local function move(parts, cfs) workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end

local function handle(s, list)
	for _, e in list do
		if e.kind == "sound" then sound(e)
		elseif e.kind == "fx" then burst(s, e.name, e.at, e.n, e.tint)
		elseif e.kind == "view" then
			if Camera then
				local cf, fov = Show.camera(s.rig.stage.origin, s.S, e.name)
				Camera.lock(cf, e.seconds, fov)
			end
		elseif e.kind == "shake" then
			if Camera and Camera.shake then Camera.shake(e.amount, e.seconds) end
			if e.name == "spit" and Camera and Camera.punchFov then Camera.punchFov(3.2) end
		elseif e.kind == "rumble" then
			if Controls and Controls.rumble then Controls.rumble(e.low, e.high, e.seconds) end
		elseif e.kind == "act" then
			ForgeView.changed:Fire("act", e.name)
			if e.name == "ready" or e.name == "done" then ForgeView.changed:Fire(e.name) end
		elseif e.kind == "sulk" or e.kind == "melted" or e.kind == "quenched" then ForgeView.changed:Fire(e.kind)
		end
		if st ~= s then return end -- somebody closed it from inside a handler
	end
end

function ForgeView.isOpen() return st ~= nil end
function ForgeView.act() return st and st.show.act or nil end
-- for whoever draws a dial: fire 0..1.2 (coals), iron 0..1, melt 0..1, sulk seconds left, last = seconds since the last squeeze, at = seconds into this act
function ForgeView.state()
	local s = st and st.show
	return s and { act = s.act, at = s.at, fire = s.out.coal, iron = s.ironT, melt = s.melt, metal = s.metal, sulk = s.sulk, last = s.puffT } or nil
end
function ForgeView.hints()
	if not st then return {} end
	local a, h = st.show.act, {}
	if a == "stoke" then table.insert(h, { action = "Cast", text = if st.show.sulk > 0 then "Let it get over it" else "Pump, in a steady beat" })
	elseif a == "dunk" then table.insert(h, { action = "Cast", text = "Into the water" })
	elseif a == "ready" or a == "brand" then table.insert(h, { action = "Cast", text = "Hold to brand the rune" }) end
	table.insert(h, { action = "Back", text = if a == "done" then "Take the wand" else "Leave it" })
	return h
end
function ForgeView.pump(strength) return st and st.show:pump(strength or 1) or 0 end
function ForgeView.heat(x) if st then st.show:heat(x) end end
function ForgeView.plunge() if st then st.show:plunge() end end
-- the QUENCH beat by itself, 3 to 5 seconds: true if it is playing. When it is over: changed "quenched", then it closes unless opts.stay.
-- opts: metal (brass in the rune), depth, own = true (Cast plunges it; it waits for the player)
function ForgeView.quench(wand, runeId, o)
	o = table.clone(o or {})
	o.quench, o.wait = true, o.own == true
	return ForgeView.show(wand, runeId, o)
end
-- the crafting bench's hook between two games (CraftBeats: station.beat(id, hints, done)). Plays the wand that was last at the furnace.
-- Returns false if it can't, else a function for the button: the first press plunges the wand, the next one skips the rest.
function ForgeView.beat(id, hints, done)
	local l = last
	if id ~= "quench" or not l then return false end
	hints = type(hints) == "table" and hints or {}
	if not ForgeView.quench(l.wand, l.rune, { metal = l.metal, depth = l.depth, own = false }) then return false end
	local s, back, moved = st, nil, nil
	if ForgeView.lift then
		local a, _, m = ForgeView.lift()
		back, moved = a, m
	end
	s.moved = moved
	s.after = function()
		if back then back() end
		done()
	end
	return function()
		if st ~= s then return end
		if s.show.act == "dunk" and not s.show.wet then s.show:plunge() elseif s.show.act == "rest" or s.show.at > 1.6 then ForgeView.hide() end
	end
end
function ForgeView.brand(p) if st then st.show:brand(p) end end

function ForgeView.hide()
	local s = st
	if not s then return end
	st = nil
	for _, c in s.conns do c:Disconnect() end
	if s.bed then pcall(function() s.bed:stop(0.5) end) end
	if Camera then
		Camera.release(0.6)
		Camera.setUIMode(false, "forge")
	end
	for _, q in s.flow do q.e.Rate = 0 end
	-- put the stage back once the camera has left it
	task.delay(0.6, function()
		s.wand:destroy()
		s.folder:Destroy()
		if not st then s.rig:restore() end
	end)
	ForgeView.changed:Fire("close")
	if s.after then s.after() end
end

function ForgeView.show(wand, runeId, o)
	o = o or {}
	if st then ForgeView.hide() end
	local map = stage()
	if not map or type(wand) ~= "table" then return false end
	local Items = require(Shared.Items)
	runeId = runeId or wand.rune or "none"
	local glyph
	for _, r in Items.runes do if r.id == runeId then glyph = r.glyph end end
	if not glyph then return false end
	local plain = Items.wandModel(wand)
	local name = if Rig.exists(plain .. "_fine") then plain .. "_fine" else plain
	if not Rig.exists(name) then return false end
	local S = map:GetAttribute("Scale") or 4
	local folder = Instance.new("Folder")
	folder.Name = "ForgeView"
	folder.Parent = workspace
	local core = Items.materials[wand.core]
	local colors = {}
	if core and wand.core ~= "none" then colors.core = core.color end
	local body = Rig.new(name, { colors = colors, scale = S }, folder, meshes)
	if not body then
		folder:Destroy()
		return false
	end
	local rig = ForgeRig.bind(map, runeId, folder)
	local quality = 1
	pcall(function() quality = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	local s = { map = map, S = S, folder = folder, wand = body, rig = rig, pool = {}, flow = {}, conns = {}, density = if quality > 0 and quality < 4 then 0.5 else 1, p = 0 }
	s.show = Show.new(rig.stage, { metal = o.metal ~= false, short = o.short == true, eager = o.eager == true, gulps = o.gulps, brisk = o.brisk == true, trace = o.trace == true, temper = o.temper, sulky = o.sulky == true, depth = o.depth, keepHot = o.keepHot == true, quench = o.quench == true, wait = o.wait == true, glyph = glyph, grip = Grip[name] or Grip[plain], blend = o.blend or 0.8 })
	st = s
	last = { wand = wand, rune = runeId, metal = o.metal ~= false, depth = o.depth }
	if Camera then Camera.setUIMode(true, "forge") end
	if Audio and Audio.play then
		local ok, h = pcall(Audio.play, "amb_fire", nil, { loop = true, vol = 0.6 })
		if ok then s.bed = h end
	end
	local function frame(dt)
		if st ~= s then return end
		if s.own then
			local a = s.show.act
			if (a == "ready" and s.show.at > 0.3 or a == "brand") and Controls and Controls.isDown("Cast") then
				s.p = math.min(1, s.p + dt / 3)
				s.show:brand(s.p)
			end
		end
		if s.moved and s.moved() then return ForgeView.hide() end -- the bench skipped us: never play on top of the next game
		-- a long hitch must not skip a beat of the show: take it in small steps, and give up on more than a quarter of a second
		local left = math.min(dt, 0.25)
		repeat
			local h = math.min(left, 1 / 30)
			local ev = s.show:step(h)
			left -= h
			handle(s, ev)
			if st ~= s then return end
		until left <= 1e-4
		rig:draw(s.show.out, s.show, move)
		body:apply(s.show.out.wand)
		flows(s)
		if s.show.act == "rest" and not o.stay and s.show.at > 0.5 then ForgeView.hide() end
	end
	s.own = o.own == true
	if s.own then
		Controls = Controls or opt("Controls")
		if Controls and Controls.pressed then
			table.insert(s.conns, Controls.pressed:Connect(function(action)
				if st ~= s then return end
				if action == "Cast" then
					if s.show.act == "stoke" then ForgeView.pump(1) elseif s.show.act == "dunk" then ForgeView.plunge() end
				elseif action == "Back" then ForgeView.hide() end
			end))
		end
	end
	local bound = "ForgeView" .. tostring(s)
	RunService:BindToRenderStep(bound, Enum.RenderPriority.Camera.Value, frame) -- before the camera: its shakes and locks show in the same frame
	table.insert(s.conns, { Disconnect = function() RunService:UnbindFromRenderStep(bound) end })
	frame(1 / 60)
	ForgeView.changed:Fire("open", { rune = runeId, model = name })
	return true
end

function ForgeView.init()
	Camera, Controls, Audio = opt("Camera"), opt("Controls"), opt("Audio")
end
function ForgeView.start()
	task.spawn(function()
		meshes = RS:WaitForChild("Meshes", 30)
		local t = os.clock()
		while meshes and not meshes:GetAttribute("Ready") and os.clock() - t < 25 do task.wait(0.1) end
	end)
end
return ForgeView
