--!nonstrict
-- THE CARVING BENCH, client side. Owner: carve. Map: world/Bench.luau (loaded by src/server/InspectStage.luau). Choreography: Shared/BenchShow (pure). Parts: Shared/BenchRig.
--   BenchView.show(woodColor, sim, opts?) → bool   sim = a CarveSim. opts: quick, calm (see BenchShow), seed
--   BenchView.step(dt, live)                       one frame; the CARVE panel calls it, so that game and picture share one clock
--   BenchView.event(e)                             every event CarveSim returns
--   BenchView.slip(kind, u)                        leave a slip in the wood where it happened
--   BenchView.act() → "arrive" "work" "finish" "done" or nil        BenchView.long() → length of the best shaving, life-size studs
--   BenchView.hide()                               back to the player's eyes, the bench put back as it was
-- It never touches the rules. If the stage is missing it returns false and the old CarveView is used.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Show = require(Shared.BenchShow)
local Rig = require(Shared.BenchRig)
local BenchView = {}
local V3, CF = Vector3.new, CFrame.new
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", fire = "rbxasset://textures/particles/fire_main.dds" }
-- the bench's own voice when the sound designer has made it ("bench_<name>"), otherwise the nearest thing already in the box: { name, volume, pitch }
local STAND_IN = {
	treadle = { "step_wood", 0.35, 0.72 }, pole = { "creak", 0.22, 1.35 }, shave = { "shave", 0.8, 1 }, knot = { "knot", 1, 1 }, chatter = { "knot", 0.4, 1.7 }, shaved = { "perfect", 0.8, 1 }, crack = { "crack", 1, 1 },
	bolt = { "bolt", 1, 1 }, strain = { "creak", 0.7, 0.8 }, ease = { "good", 0.4, 1 }, shaving_snap = { "chop", 0.3, 1.9 }, shaving_drop = { "paper", 0.3, 1.5 }, blow = { "dodge", 0.8, 1.25 },
}
BenchView.sounds = STAND_IN
local st, warned = nil, false
local Camera, Controls, Audio
local function opt(name)
	local m = script.Parent:FindFirstChild(name)
	local ok, r = pcall(require, m)
	return m and ok and r or nil
end
local function sound(e)
	if not (Audio and Audio.play) then return end
	local own, s = "bench_" .. e.name, STAND_IN[e.name]
	local name, vol, pitch = own, 1, 1
	if not (Audio.has and Audio.has(own)) then
		if not s then return end
		name, vol, pitch = s[1], s[2], s[3]
	end
	pcall(Audio.play, name, nil, { vol = vol * e.vol, pitch = pitch * e.pitch })
end
local function emitter(name, S, folder)
	local f = Show.FX[name]
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency, part.Size = true, false, false, false, false, 1, V3(0.2, 0.2, 0.2)
	part.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[f.tex]
	e.Color = ColorSequence.new(Color3.fromHex(f.color), Color3.fromHex(f.color2))
	e.LightEmission, e.LightInfluence = f.glow, if f.glow > 0.5 then 0 else 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, f.size[1] * 2 * S), NumberSequenceKeypoint.new(0.5, f.size[2] * 2 * S), NumberSequenceKeypoint.new(1, f.size[3] * 2 * S) })
	local thin = f.fade or 0
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, thin), NumberSequenceKeypoint.new(0.6, thin + (1 - thin) * 0.36), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(f.life[1], f.life[2])
	e.Speed = NumberRange.new(f.speed[1] * S, f.speed[2] * S)
	e.Acceleration = V3(f.accel[1], f.accel[2], f.accel[3]) * S
	e.Drag = f.drag
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(f.spread, f.spread)
	e.Rate = 0
	e.Parent = part
	return { part = part, e = e }
end
local function burst(s, name, at, n)
	if not Show.FX[name] then return end
	local pool = s.pool[name]
	if not pool then
		pool = { i = 0 }
		s.pool[name] = pool
	end
	pool.i = pool.i % 4 + 1
	pool[pool.i] = pool[pool.i] or emitter(name, s.S, s.folder)
	local q = pool[pool.i]
	q.part.CFrame = at
	q.e:Emit(math.max(1, math.floor(n * s.density + 0.5)))
end
local function stage()
	local map = workspace:FindFirstChild("Bench")
	local blank = map and map:FindFirstChild("Blank", true)
	if map and map:FindFirstChild("Markers") and blank and blank:FindFirstChild("Live") and map:FindFirstChild("Tool", true) then return map end
	if not warned then
		warned = true
		warn("[BenchView] the Bench map is not loaded: carving falls back to the flat view")
	end
	return nil
end
local function move(parts, cfs) workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
function BenchView.act() return st and st.show.act or nil end
function BenchView.long() return st and st.show.long or 0 end
function BenchView.event(e) if st then st.show:event(e) end end
function BenchView.slip(kind, u) if st then st.show:slip(kind, u) end end
function BenchView.step(dt, live)
	local s = st
	if not s then return end
	local left = math.min(dt, 0.1)
	repeat
		local h = math.min(left, 1 / 30)
		for _, e in s.show:step(h, live) do
			if e.kind == "sound" then sound(e)
			elseif e.kind == "fx" then burst(s, e.name, e.at, e.n)
			elseif e.kind == "shake" then if Camera and Camera.shake then Camera.shake(e.amount, e.seconds) end
			elseif e.kind == "rumble" then if Controls and Controls.rumble then Controls.rumble(e.low, e.high, e.seconds) end end
		end
		left -= h
	until left <= 1e-4
	s.rig:draw(s.show, move)
	local seen = {}
	for _, f in s.show:flows() do
		local q = s.flow[f.id]
		if not q then
			q = emitter(f.fx, s.S, s.folder)
			s.flow[f.id] = q
		end
		q.part.CFrame = f.at
		q.e.Rate = f.rate * s.density
		seen[f.id] = true
	end
	for id, q in s.flow do if not seen[id] then q.e.Rate = 0 end end
end
function BenchView.show(color, sim, o)
	if st then BenchView.hide(true) end
	local map = stage()
	if not map then return false end
	local folder = Instance.new("Folder")
	folder.Name = "BenchView"
	folder.Parent = workspace
	local ok, rig = pcall(Rig.bind, map, color, folder)
	if not ok then
		folder:Destroy()
		warn("[BenchView] " .. tostring(rig))
		return false
	end
	local quality = 1
	pcall(function() quality = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	local s = { S = rig.S, rig = rig, folder = folder, pool = {}, flow = {}, density = if quality > 0 and quality < 4 then 0.5 else 1 }
	s.show = Show.new(rig.stage, sim, o)
	st = s
	if Camera then
		Camera.setUIMode(true, "bench")
		s.shot = Camera.cutscene(function() return s.show.out.camera, s.show.out.fov end, { hold = true, blend = 0.5, sway = 0 })
	end
	BenchView.step(1 / 60, false)
	return true
end
function BenchView.hide(now)
	local s = st
	if not s then return end
	st = nil
	if Camera then
		Camera.release(0.6)
		Camera.setUIMode(false, "bench")
	end
	for _, q in s.flow do q.e.Rate = 0 end
	local function clear() -- put the stage back once the camera has left it; if it is already in use again, the next show has restored it itself
		if s.cleared then return end
		s.cleared = true
		s.rig:restore()
		s.folder:Destroy()
	end
	BenchView.last = clear
	if now then clear() else task.delay(0.6, function() if not st then clear() end end) end
end
local show = BenchView.show
function BenchView.show(...)
	if BenchView.last then BenchView.last() end -- a second wand straight after the first
	return show(...)
end
function BenchView.init() Camera, Controls, Audio = opt("Camera"), opt("Controls"), opt("Audio") end
return BenchView
