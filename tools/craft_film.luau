--!nocheck
-- lune run tools/craft_film bench|core > build/film/craft_<name>.json. Moves the real benches (world/Bench.luau, world/CoreBench.luau) by the formulas in their headers and writes every part, frame by frame.
-- tools/craft_film.mjs draws them. For core: WAND=wand_f_fine WAND_CORE=core_plume. Film only: the game's own views live elsewhere.
local fs, process, serde, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local V, CF = R.Vector3.new, R.CFrame.new
local function A(x, y, z) return R.CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end
local FPS, name = 24, process.args[1] or "bench"
local Kit = require("../world/lib/Kit")
local map = if name == "bench" then require("../world/Bench")(Kit) else require("../world/CoreBench")(Kit)
local S = map:GetAttribute("Scale")
local function cl(x, a, b) return math.max(a or 0, math.min(b or 1, x)) end
local function ease(t) t = cl(t) return t * t * (3 - 2 * t) end
local function lerp(a, b, t) return a + (b - a) * t end
local function n3(v) return math.round(v * 1000) / 1000 end
local function find(n) return map:FindFirstChild(n, true) end
local movers = {}
local function mover(n)
	if not movers[n] then
		local g = find(n)
		local rest = {}
		for _, d in g:GetDescendants() do if d:IsA("BasePart") then table.insert(rest, { d, d.CFrame }) end end
		movers[n] = { g = g, pivot = g:GetAttribute("Pivot"), rest = rest }
	end
	return movers[n]
end
local function move(n, motion) local m = mover(n) local k = m.pivot * motion * m.pivot:Inverse() for _, r in m.rest do r[1].CFrame = k * r[2] end end
local function world(n, k) for _, r in mover(n).rest do r[1].CFrame = k * r[2] end end
local function show(n, on) for _, r in mover(n).rest do if r[3] == nil then r[3] = r[1].Transparency end r[1].Transparency = on and r[3] or 1 end end
local ids, list, last, frames = {}, {}, {}, {}
local function scan(f)
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.Parent.Name ~= "Markers" and d.Name ~= "Light" then
			local c = { d.CFrame:GetComponents() }
			for i, v in c do c[i] = n3(v) end
			local a = { c, { n3(d.Size.X), n3(d.Size.Y), n3(d.Size.Z) }, d.Color:ToHex(), d.Material.Name, n3(d.Transparency) }
			local k = ids[d]
			if not k then
				if d.Transparency >= 0.99 then continue end
				k = #list + 1
				ids[d] = k
				table.insert(list, { mesh = d:GetAttribute("Mesh"), shape = d.ClassName == "Part" and d.Shape.Name or "Block", refl = d.Reflectance, shadow = d.CastShadow })
			end
			local key = serde.encode("json", a)
			if last[k] ~= key then last[k] = key table.insert(f.d, { k, a[1], a[2], a[3], a[4], a[5] }) end
		end
	end
end
local function look(from, to) return R.CFrame.lookAt(from, to) end
local function comp(cf) return { cf:GetComponents() } end
local function p3(v) return { v.X, v.Y, v.Z } end
local out = { fps = FPS, S = S, parts = list, frames = frames }
-- the grip of the real hand (tools/hands_film), moved from the wand to whatever is held
local H = serde.decode("json", fs.readFile("build/film/hands.json")).frames[62]
local grip = CF(table.unpack(H.wand)):Inverse() * CF(table.unpack(H.wrist))

if name == "bench" then
	local bl = find("Blank")
	for _, n in { "Square", "Round", "Rough", "Finished", "Live" } do mover(n) for _, r in movers[n].rest do r[1].Transparency = 1 end end
	local ax, R0, L = bl:GetAttribute("Pivot"), bl:GetAttribute("R"), bl:GetAttribute("L")
	local prof = serde.decode("json", fs.readFile("build/film/profile.json"))
	local function edge(u) local x = cl(u) * (#prof - 1) + 1 local i = math.min(#prof - 1, math.floor(x)) return lerp(prof[i], prof[i + 1], x - i) end
	local tool = find("Tool")
	local tp, inn = tool:GetAttribute("Pivot"), tool:GetAttribute("In")
	-- the Tool was built part way along: undo that, so that rest = edge at u 0 on the full radius
	local built = V(-0.55 * L, 0, 0) + inn * (1 - 0.66) * R0
	for _, r in mover("Tool").rest do r[2] = r[2] - built end
	local tip0, tie0, wood1, wood2 = find("Pole"):GetAttribute("Tip"), find("Treadle"):GetAttribute("Tie"), find("CordUp"):GetAttribute("Wood"), find("CordDown"):GetAttribute("Wood")
	local down, bend = find("Treadle"):GetAttribute("Down"), find("Pole"):GetAttribute("Bend")
	local function cord(n, a, b)
		local up = (a - b).Unit
		local z = V(1, 0, 0):Cross(up).Unit
		for _, r in mover(n).rest do
			r[1].Size = V(r[1].Size.X, (a - b).Magnitude, r[1].Size.Z)
			r[1].CFrame = R.CFrame.fromMatrix((a + b) / 2, up:Cross(z), up, z)
		end
	end
	local P, D = 1.35, 0.56 -- one push and return of the pedal; the part of it that cuts
	local SHOTS = {
		{ 3.2, 0.10, 0.17, V(-7489, 85.5, 3949), V(-7497, 78.8, 3994), V(-7492, 83.5, 3957), V(-7497, 78.4, 3994), 36, 30 },
		{ 2.5, 0.20, 0.24, V(-7512, 71.5, 3965), V(-7499, 63.5, 3989), V(-7511, 70.5, 3967), V(-7498.5, 64, 3989), 36, 33 },
		{ 9.0, 0.30, 0.565 },
		{ 4.2, 0.90, 1.0, V(-7513.5, 81.2, 3981.5), V(-7499.5, 76.6, 3994.4), V(-7511, 80.2, 3982.6), V(-7497.5, 76.7, 3994.4), 30, 27 },
	}
	local t0 = 0
	for si, q in SHOTS do
		local n = math.floor(q[1] * FPS)
		local strokes = q[1] / P
		for i = 0, n - 1 do
			local t = i / FPS
			local T = t0 + t
			local c = t / P
			local ph = c % 1
			local s = if ph < D then ease(ph / D) else 1 - ease((ph - D) / (1 - D))
			local cutting = ph > 0.06 and ph < D - 0.04
			-- progress is made only on the push
			local done = math.floor(c) + cl(ph / D)
			local u = lerp(q[2], q[3], cl(done / math.floor(strokes + 0.4)))
			local lift = if si == 4 and t > 2.8 then ease((t - 2.8) / 1.0) else 0
			if lift > 0 then cutting = false s *= 1 - lift end
			local away = if cutting then 0 else 0.035
			local jig = cutting and 0.004 * math.sin(T * 71) + 0.003 * math.sin(T * 113) or 0
			local e = edge(u)
			local spin = -s * 15.5
			move("Treadle", A(-down * s, 0, 0))
			local acc = CF()
			for k = 1, 6 do
				local pv = mover("Pole" .. k).pivot
				acc = acc * pv * A(-bend * s, 0, 0) * pv:Inverse()
				world("Pole" .. k, acc)
			end
			local tv = mover("Treadle").pivot
			cord("CordUp", acc * tip0, wood1)
			cord("CordDown", wood2, tv * A(-down * s, 0, 0) * tv:Inverse() * tie0)
			move("Blank", CF() * R.CFrame.Angles(spin, 0, 0))
			local at = V(-u * L, 0, 0) + inn * ((1 - e) * R0 - (away + jig) * S - lift * 0.55 * S) + V(0, lift * 0.25 * S, 0)
			local pivot = tp + at
			local roll = CF(pivot.Position) * A(1.6 * math.sin(T * 1.1) + jig * 60, 0, 0) * CF(-pivot.Position)
			world("Tool", roll * CF(at))
			local f = { d = {}, fx = {}, snd = {}, flows = {} }
			scan(f)
			local tc = roll * pivot
			-- hand on the handle: thumb side up, knuckles to the turner
			local back = -tc.UpVector
			local held = look(tc.Position - back * 1.36 * S, tc.Position) * A(0, 0, tonumber(process.env.ROLL) or -70)
			f.hand = { wrist = comp(held * grip), pose = H.pose }
			local cp = ax.Position + V(1.4 * S - u * L, 0, 0) - inn * e * R0
			f.wood = { a = spin, u = u, h = cutting and 1 or 0 }
			f.cut = { p = p3(cp), on = cutting, d = p3(-inn) }
			if cutting then
				table.insert(f.flows, { "dust", "dust", p3(cp), { 0, 0.55, -1 }, 26 })
				if i % 5 == 0 then table.insert(f.fx, { "chip", p3(cp), { 0.1, 0.8, -1 }, 1 }) end
			end
			table.insert(f.snd, { "carve", cutting and 1 or 0, s, si })
			local cam, fov, foc
			if si == 3 then
				local k = ease(t / q[1])
				local eye = cp + V(lerp(9.5, 3.6, k), lerp(5.2, 3.0, k), lerp(-9.5, -6.6, k)) + V(0.06 * math.sin(T * 0.9), 0.05 * math.sin(T * 1.3), 0)
				cam, fov, foc = look(eye, cp + V(lerp(-0.6, -0.2, k), lerp(-1.3, -0.25, k), lerp(-2.0, -0.5, k))), lerp(36, 31, k), cp
			else
				local k = ease(t / q[1])
				cam, fov = look(q[4]:Lerp(q[6], k), q[5]:Lerp(q[7], k)), lerp(q[8], q[9], k)
				foc = if si == 2 then find("Treadle"):GetAttribute("Tie") elseif si == 4 then ax.Position + V(-1.2 * S, 0, 0) else ax.Position
			end
			f.cam, f.focus = { comp(cam), fov }, p3(foc)
			f.light = { 3.8 * (1 + 0.012 * math.sin(T * 9)), "ffc27a" }
			f.hot = { 0, 0, 0, 0 }
			f.shot = si
			table.insert(frames, f)
		end
		t0 += q[1]
	end
	out.wood = { cf = comp(ax), R = R0, L = L, x0 = 1.4 * S, prof = prof }
	local lp, fp = find("KeyLamp").CFrame, map:FindFirstChild("Fill"):FindFirstChildWhichIsA("BasePart", true).CFrame
	out.key, out.fill, out.hotR = { p = p3(lp), r = 60 }, { p = p3(fp), r = 60, b = 3, k = "b4c2f0" }, 10
	out.bench = { y = ax.Position.Y - (4.1 - 2.96) * S, z0 = ax.Position.Z - 0.62 * S, z1 = ax.Position.Z + 3 * S, floor = ax.Position.Y - 4.09 * S }
else
	local mouth = find("CoreMouth")
	local Dp = mouth:GetAttribute("Depth")
	local m = mouth.CFrame
	local reach = find("Brace"):GetAttribute("Reach")
	local x, z = m.X, m.Z
	local glow = find("DepthGlow")
	local LEN = 11.2
	for i = 0, LEN * FPS - 1 do
		local t = i / FPS
		local f = { d = {}, fx = {}, snd = {}, flows = {} }
		local bore = cl((t - 0.35) / 2.9)
		local boring = t < 3.7
		show("Brace", boring)
		show("Core", not boring and t < 9.2)
		if boring then
			local out_ = ease((t - 3.3) / 0.4)
			local d = lerp(0.6 * S, reach * 0.55, ease(bore)) + out_ * 2.2 * S
			move("Brace", CF(0, 0, -(0.6 * S) + d) * R.CFrame.Angles(0, 0, -t * 9.5))
			if bore > 0.12 and bore < 1 then table.insert(f.flows, { "saw", "curl", p3(m.Position + V(0, 0.12 * S, 0)), { 0.3, 1, 0.5 }, 34 }) end
		end
		-- the core: goes in, balks, is let back a little, then gives in all at once
		local c = t - 4.0
		local dep = if c < 0 then 0 elseif c < 1.7 then 0.42 * ease(c / 1.7) elseif c < 2.5 then 0.42 - 0.07 * math.sin((c - 1.7) / 0.8 * math.pi) + 0.012 * math.sin(c * 60) elseif c < 4.3 then lerp(0.42, 1, ease((c - 2.5) / 1.8) ^ 1.3) else 1
		local fight = if c > 1.4 and c < 2.9 then 1 else 0.25
		if not boring then move("Core", CF(0, 0, -dep * Dp) * A(3.2 * fight * math.sin(t * 11) + 1.2 * math.sin(t * 3), 3.4 * fight * math.cos(t * 8.3), 6 * math.sin(t * 2.1))) end
		local sealed = t - 9.2
		scan(f)
		local gy = m.Y - (0.3 + dep * 2.9) * S
		local pulse = if c < 0 then 0 else (0.75 + 0.25 * math.sin(t * 13)) * (0.5 + fight * 0.8)
		if sealed > 0 then pulse = 1.0 + 5 * math.exp(-sealed * 3.2) end
		f.glow = { x, gy, z, pulse, if sealed > 0 then lerp(1.2, 9, cl(sealed * 3)) else 0.9 + dep * 0.5 }
		f.hot = { x + 1.6, if sealed > 0 then m.Y - 1.4 * S else gy, z + 2.6, if c < 0 then 0 else pulse * 1.1 }
		if c > 0 and sealed < 0 then table.insert(f.flows, { "em", "ember", p3(m.Position + V(0, 0.05 * S, 0)), { 0.1, 1, 0.2 }, 10 + 22 * fight }) end
		if sealed > 0 and sealed < 0.05 then
			table.insert(f.fx, { "burst", p3(m.Position), { 0, 1, 0.1 }, 70 })
			for k = 0, 9 do table.insert(f.fx, { "magic", { x, m.Y - k * 0.32 * S, z + 0.3 }, { 0, 1, 0 }, 12 }) end
			f.shake = { 0.5, 0.5 }
		end
		table.insert(f.snd, { "core", boring and bore > 0 and bore < 1 and 1 or 0, dep, sealed })
		local cam, fov, foc
		if t < 3.7 then
			local k = ease(t / 3.7)
			cam, fov, foc = look(V(x + lerp(7.4, 5.4, k), m.Y + lerp(3.4, 2.4, k), z + lerp(9.4, 7.0, k)), V(x - 0.6, m.Y + lerp(1.7, 0.6, k), z)), 36, m.Position
		elseif t < 9.0 then
			local k = ease((t - 3.7) / 5.3)
			cam, fov, foc = look(V(x + lerp(5.0, 5.6, k), m.Y + lerp(3.4, -1.6, k), z + lerp(9.4, 9.2, k)), V(x - 0.5, m.Y + lerp(2.2, -3.4, k), z)), lerp(40, 40, k), V(x, math.max(gy, m.Y - 5), z)
		else
			local k = ease((t - 9.0) / 2.2)
			cam, fov, foc = look(V(x + lerp(5.6, 4.6, k), m.Y - 2.0, z + lerp(10.4, 9.6, k)), V(x - 0.4, m.Y - 3.9, z)), 46, V(x, m.Y - 4, z)
		end
		f.cam, f.focus = { comp(cam), fov }, p3(foc)
		f.light = { 5.2, "ffcf96" }
		f.shot = t < 3.7 and 1 or t < 9 and 2 or 3
		table.insert(frames, f)
	end
	out.key, out.fill, out.hotR = { p = p3(m.Position + V(-6, 5.5, 9)), r = 48 }, { p = p3(m.Position + V(13, 5, -7)), r = 46, b = 3.2, k = "8fa6e8" }, 14
end
if name == "core" then out.mouth = p3(find("CoreMouth").CFrame.Position) end
fs.writeFile("build/film/craft_" .. name .. ".json", serde.encode("json", out))
print(name, #frames, "frames", #list, "parts")
