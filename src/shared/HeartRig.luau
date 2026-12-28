--!nonstrict
-- Where everything is while the core goes in: pure places, worked out from world/CoreBench.luau and a running HeartSim. Used by UI/HeartView in the game and tools/bench_pose for pictures. Owner: bench.
--   local f = HeartRig.frames(map)     HeartRig.core(f, sim, clock) → CFrame of the core's model (head at the origin, tail towards +Z)     HeartRig.camera(f, sim, clock, aspect) → CFrame, fov
--   HeartRig.fold(sim) → how much of its width and length is still outside; HeartRig.place(parts, cf, scale, fold): it is drawn into the cup, never through the side of the wood
--   HeartRig.glow(f, sim) → CFrame, brightness, range of the light that shows through the wood     HeartRig.MODEL[kind], HeartRig.AWAY (groups of the stage that are not wanted)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, min, max, clamp, rad = math.sin, math.cos, math.min, math.max, math.clamp, math.rad
local Heart = {}
Heart.MODEL = { none = "core_string", feather = "core_feather", whisker = "core_whisker", unicorn_given = "core_hair", unicorn_taken = "core_hair", serpent = "core_scale", phoenix = "core_plume", dragon_cinder = "core_string", dragon_tempest = "core_string", dragon_pale = "core_string" }
Heart.AWAY = { "Brace", "Core", "Sample" }
-- how each one moves: how wide it swings, how fast, how much it shivers, how it turns on itself
local WAY = {
	none = { 0.02, 0.6, 0, 0 }, feather = { 0.34, 2.1, 0.04, 0.5 }, whisker = { 0.2, 4.6, 0.1, 0.2 }, unicorn_given = { 0.12, 1.1, 0.01, 0.3 }, unicorn_taken = { 0.3, 5, 0.08, 0.4 }, serpent = { 0.26, 2.4, 0.02, 2.6 },
	phoenix = { 0.2, 1.7, 0.05, 0.4 }, dragon_cinder = { 0.32, 5.5, 0.14, 0.2 }, dragon_tempest = { 0.24, 9, 0.2, 0.9 }, dragon_pale = { 0.18, 1.3, 0.12, 0.2 },
}
function Heart.frames(map)
	local marks = map:FindFirstChild("Markers", true)
	local function mark(n) local m = if marks then marks:FindFirstChild(n) else map:FindFirstChild(n, true) return m.CFrame, m end
	local mouth, m = mark("CoreMouth")
	return { S = map:GetAttribute("Scale") or 4, mouth = mouth, long = m:GetAttribute("Depth"), stand = (mark("WandStand")), side = (mark("CoreSide")) }
end
function Heart.core(f, sim, clock)
	local S, w = f.S, WAY[sim.kind] or WAY.feather
	local fear, free = sim.fear, 1 - 0.72 * sim.depth -- the more of it is inside, the less it can swing
	local swing = w[1] * (0.22 + 0.95 * fear) * free
	local t = clock * w[2] * (0.6 + 0.7 * fear)
	local beat = math.exp(-sim.pulse * 7) -- it jumps a little with its own heart
	local shy = fear * 0.05 * S * (1 - sim.depth * 0.6) + 0.016 * S * beat * (0.4 + fear)
	local hop = if sim.out > 0 then sin(sim.out / 0.7 * math.pi) * 0.55 * S else 0
	local jit = w[3] * fear * free
	-- the head sits in the cup; the rest leans from there
	local at = f.mouth * CF(0.02 * S, 0, 0.03 * S + shy + hop)
	return at * A(swing * sin(t) + jit * sin(clock * 47), swing * 0.8 * cos(t * 0.83 + 1) + jit * sin(clock * 39 + 2), w[4] * sin(t * 0.5) + rad(25))
end
function Heart.camera(f, sim, clock, aspect)
	local S = f.S
	local top = f.mouth.Position
	local k = sim.depth * sim.depth * (3 - 2 * sim.depth)
	local far = max(1, 1.5 / aspect)
	-- from beside the maker's shoulder: first the living thing above the cup, then lower and closer as it goes home
	local from = top + V3(1.5, 1 - 0.95 * k, 4.1 - 0.5 * k) * S * far
	local to = top + V3(0.1, 0.35 - 1.5 * k, 0) * S
	return CFrame.lookAt(from, to), 38
end
function Heart.fold(sim)
	local d = clamp(sim.depth, 0, 1)
	local w = 1 - 0.8 * d * d * (3 - 2 * d)
	return V3(w, w, max(0.004, 1 - d))
end
-- parts = { { part = Part, pos = Vector3, size = Vector3 } }, pos and size as the model was built (scale 1)
function Heart.place(parts, cf, scale, fold)
	for _, it in parts do
		it.part.Size = it.size * fold * scale
		it.part.CFrame = cf * CF(it.pos * fold * scale)
	end
end
-- the maker's own light on it: { offset from the mouth, colour, brightness, range }, in units of the stage
Heart.LIGHTS = { { V3(-1.5, 1.4, 2.2), "#ffd2a0", 1.7, 7 }, { V3(2.4, -0.6, 2.4), "#ffc890", 0.9, 6 }, { V3(1.7, 1.5, -1.5), "#9fb8ff", 1.3, 5 } }
function Heart.glow(f, sim)
	local beat = math.exp(-sim.pulse * 5)
	local home = if sim.home > 0 then 1 + 2.5 * math.exp(-sim.home * 2.2) else 1
	-- a hand's breadth in front of the wood, on the maker's side, or it would light nothing but the inside
	local at = f.mouth.Position + V3(0.12, 0, 0.3) * f.S - V3(0, min(sim.depth, 1) * f.long * 0.82, 0)
	return CF(at), (0.3 + 1.9 * sim.depth) * (0.55 + 0.45 * beat) * home, (1 + 1.4 * sim.depth) * f.S
end
return Heart
