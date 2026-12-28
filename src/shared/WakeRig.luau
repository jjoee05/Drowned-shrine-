--!nonstrict
-- Where everything is at the first flick: pure places over world/CoreBench.luau (the desk, tidied) and a running WakeSim. Used by UI/WakeView in the game and tools/bench_pose for pictures. Owner: bench.
--   local f = Wake.frames(map)     Wake.camera(f, sim, look, aspect) → CFrame, fov  (look = 1..3, eased by the caller)     Wake.wand(f, cam, sim, look, clock) → CFrame, scale     Wake.tip(cf, scale) → Vector3
--   Wake.THINGS[i] = { model, at (stage units, from the desk's middle), scale, yaw }     Wake.rest(f, i) → CFrame, scale
--   Wake.act(i, how, t) → CFrame offset (stage units), { flame = 0.., tilt.. }  what the thing does t seconds after it is hit
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, exp, abs, min, max, clamp, rad, pi = math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.clamp, math.rad, math.pi
local Wake = {}
Wake.AWAY = { "Brace", "Core", "Sample", "Prop_core_cup", "Prop_core_vice", "Tray", "Prop_core_tools" }
Wake.THINGS = {
	{ model = "candle", at = V3(0.75, 0.03, -0.75), scale = 1, yaw = 20 },
	{ model = "silver_bell", at = V3(1.95, 0.03, -1), scale = 0.82, yaw = 0 },
	{ model = "mug", at = V3(3.1, 0.03, -0.75), scale = 1.35, yaw = -35 },
}
Wake.LIGHTS = { { V3(-0.2, 2.6, 2.4), "#ffd2a0", 1.9, 8 }, { V3(4.6, 1.8, 1.6), "#ffc890", 0.9, 7 }, { V3(3.4, 2.4, -2), "#9fb8ff", 1.1, 6 } }
local function smooth(x) x = clamp(x, 0, 1) return x * x * (3 - 2 * x) end
Wake.smooth = smooth
function Wake.frames(map)
	local marks = map:FindFirstChild("Markers", true)
	local m = if marks then marks:FindFirstChild("CoreMouth") else map:FindFirstChild("CoreMouth", true)
	local S = map:GetAttribute("Scale") or 4
	-- the middle of the desk, from the cup: the wand's stand is at (-0.25, 3.52, -0.1) in stage units
	return { S = S, desk = m.CFrame.Position - V3(-0.25, 3.52, -0.1) * S }
end
function Wake.rest(f, i)
	local t = Wake.THINGS[i]
	return CF(f.desk + t.at * f.S) * A(0, rad(t.yaw), 0), t.scale * f.S
end
local function spot(look)
	local a = clamp(math.floor(look), 1, 3)
	local b = min(3, a + 1)
	return Wake.THINGS[a].at:Lerp(Wake.THINGS[b].at, smooth(look - a))
end
function Wake.camera(f, sim, look, aspect)
	local far = max(1, 1.45 / aspect)
	local at = spot(look)
	local mid = V3(1.95, 0, 0)
	local lean = if sim.state == "draw" then 0.12 * sim.fill else 0
	local to = mid:Lerp(at, 0.55) + V3(0, 0.62, -0.75)
	local from = V3(mid.X + (at.X - mid.X) * 0.4, 1.45, 3.05 * far - lean)
	return CFrame.lookAt(f.desk + from * f.S, f.desk + to * f.S), 40
end
Wake.LONG = 2.74 -- grip to tip of a wand at scale 1
function Wake.wand(f, cam, sim, look, clock)
	local S = f.S * 0.62
	local grip = cam * CF(0.62 * f.S, -0.5 * f.S, -0.95 * f.S)
	local aim = f.desk + (spot(look) + V3(0, 0.75, 0)) * f.S
	local pitch, back, yaw = 0, 0, 0
	if sim.state == "draw" then
		local k = 1 - exp(-sim.held * 5)
		pitch, back = rad(27) * k + rad(5) * sim.fill, 0.14 * k * f.S
		local shake = 0.004 + 0.035 * sim.over * sim.over + (if sim.fill >= 1 and sim.over <= 0 then 0 else 0.004)
		pitch += sin(clock * 53) * shake
		yaw += cos(clock * 47) * shake
	elseif sim.state == "flown" then
		local t = sim.flown
		-- the snap: over the top in a tenth of a second, a little too far, and home again
		pitch = if t < 0.08 then rad(32) * (1 - t / 0.08) - rad(11) * (t / 0.08) else -rad(11) * exp(-(t - 0.08) * 7) * cos((t - 0.08) * 16)
		back = if t < 0.08 then 0.14 * f.S * (1 - t / 0.08) - 0.16 * f.S * (t / 0.08) else -0.16 * f.S * exp(-(t - 0.08) * 8)
	else
		pitch = rad(3) + sin(clock * 1.3) * 0.012
		yaw = cos(clock * 0.9) * 0.012
	end
	return CFrame.lookAt(grip.Position, aim) * A(pitch, yaw, 0) * CF(0, 0, back), S
end
function Wake.tip(cf, scale) return (cf * CF(0, 0, -Wake.LONG * scale)).Position end
-- what they do. Offsets are in stage units, about the foot of the thing (the bell turns about its own crown)
local function hop(t, high, long) local u = t / long return if u < 0 or u > 1 then 0 else 4 * high * u * (1 - u) end
function Wake.act(i, how, t)
	if t < 0 then return CF(), { flame = 0 } end
	if i == 1 then
		if how == "neat" then return CF(), { flame = smooth(t / 0.25) * (1 + 0.5 * exp(-t * 4)) }
		elseif how == "fair" then return CF(), { flame = if t < 0.5 then max(0, sin(t * 25)) * 0.5 else smooth((t - 0.5) / 0.3) } -- it catches at the second try
		elseif how == "weak" then return CF(), { flame = 0, smoke = t < 0.5 } end
		-- a flame as tall as your arm, and a candle that is a good deal shorter afterwards
		local burn = smooth(t / 0.1) * (1 - smooth((t - 0.9) / 0.5))
		return CF(0, hop(t, 0.12, 0.3), 0) * A(sin(t * 30) * 0.05 * burn, 0, 0), { flame = max(burn * (4.6 + 0.5 * sin(t * 37)), smooth((t - 1) / 0.4) * 0.8), melt = 0.5 * smooth(t / 1.1) }
	elseif i == 2 then
		local h = 0.9 -- turns about its crown
		if how == "wild" then -- round and round on its rim, ringing its head off
			local k = 1 - smooth((t - 0.9) / 0.6)
			local tilt = rad(32) * k * smooth(t / 0.12)
			return CF(cos(t * 17) * 0.13 * k, 0.17 * k * smooth(t / 0.12), sin(t * 17) * 0.13 * k) * A(0, -t * 17, 0) * A(tilt, 0, 0) * A(0, t * 17, 0), { ring = k }
		end
		local w = if how == "neat" then 0.42 elseif how == "fair" then 0.24 else 0.05
		return CF(0, hop(t, w * 0.35, 0.3) + (if how == "neat" then 0.1 * smooth(t / 0.15) * (1 - smooth((t - 0.8) / 0.4)) else 0), 0) * CF(0, h, 0) * A(0, 0, sin(t * 15) * w * exp(-t * 2.3)) * CF(0, -h, 0), { ring = w }
	end
	if how == "neat" then -- up it goes, turns once about, and sets itself down as if nothing had happened, and does a little step
		local u = clamp(t / 0.95, 0, 1)
		local step = if t > 0.95 then abs(sin((t - 0.95) * 17)) * 0.07 * exp(-(t - 0.95) * 2.6) else 0
		return CF(0, 0.62 * sin(pi * smooth(u)) + step, 0) * A(0, smooth(u) * 2 * pi, 0) * A(0, 0, sin(t * 17) * 0.1 * (if t > 0.95 then exp(-(t - 0.95) * 2.6) else 0)), {}
	elseif how == "fair" then return CF(0, hop(t, 0.3, 0.42) + hop(t - 0.42, 0.1, 0.25), 0) * A(0, 0, sin(t * 14) * 0.2 * exp(-t * 3)), {}
	elseif how == "weak" then return A(sin(t * 60) * 0.03 * exp(-t * 4), 0, cos(t * 52) * 0.05 * exp(-t * 4)), {} end
	-- it leaves. It comes back, when it has seen enough, the wrong way up
	if t < 1.15 then return CF(0, 9 * t * t + 3 * t, 0) * A(t * 9, 0, t * 6), { gone = t > 0.7 } end
	local d = t - 1.15
	local y = if d < 0.22 then 3 * (1 - (d / 0.22) ^ 2) else hop(d - 0.22, 0.16, 0.3) + hop(d - 0.52, 0.04, 0.16)
	return CF(0.05, y + 0.66, 0) * A(pi, 0, 0) * A(0, 0, sin(d * 30) * 0.12 * exp(-d * 4)), {}
end
return Wake
