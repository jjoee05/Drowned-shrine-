--!nocheck
-- lune run tools/fx_film <out.json> <t0,t1,…> name[:paramsJSON] …   what the effects would show at those moments, from the emitters' real settings. tools/fx_film.py draws it. Owner: core fixes.
-- An approximation (Roblox's own textures and drag differ a little): good for shape, timing, amount and colour, not for the last word.
local fs, process, serde, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local World = require("./tests/fx_world")
local V3, CF = R.Vector3.new, R.CFrame.new
local times = {}
for t in string.gmatch(process.args[2], "[^,]+") do table.insert(times, tonumber(t)) end
local function at(seq, k)
	local l = seq.Keypoints
	for i = 1, #l - 1 do
		local a, b = l[i], l[i + 1]
		if k <= b.Time then
			local f = (k - a.Time) / math.max(b.Time - a.Time, 1e-6)
			if typeof(a.Value) == "Color3" then return a.Value:Lerp(b.Value, f), 0 end
			return a.Value + (b.Value - a.Value) * f, a.Envelope
		end
	end
	return l[#l].Value, 0
end
local function wcf(a)
	if a.ClassName ~= "Attachment" then return a.CFrame end
	local ok, v = pcall(function() return a.WorldCFrame end) -- Lune only knows it once it has been set
	return if ok then v else a.Parent.CFrame * a.CFrame
end
local out = {}
for a = 3, #process.args do
	local name, ps = string.match(process.args[a], "^([%a]+):?(.*)$")
	local W = World.new({ fakes = { ["src/client/Camera.luau"] = { shake = function() end } } })
	local FX = W.require("src/client/FX/init.luau")
	FX.init()
	local par = ps ~= "" and serde.decode("json", ps) or {}
	local y = par.y or 3
	local parts, rate = {}, {}
	local function born(e, cf)
		local ax, ay = math.rad(math.min(e.SpreadAngle.X, 180)), math.rad(math.min(e.SpreadAngle.Y, 180))
		local dir = (cf * R.CFrame.Angles((math.random() * 2 - 1) * ax, 0, (math.random() * 2 - 1) * ay)).UpVector
		local sp = e.Speed.Min + math.random() * (e.Speed.Max - e.Speed.Min)
		table.insert(parts, { e = e, p = cf.Position, v = dir * sp, t = 0, life = e.Lifetime.Min + math.random() * (e.Lifetime.Max - e.Lifetime.Min), r = math.random() * 6.28, w = math.random(), col = e.Color, size = e.Size, tr = e.Transparency })
	end
	FX.play(name, CF(0, y, 0) * R.CFrame.Angles(0, math.rad(par.yaw or -90), 0), par)
	local seen, shots, ti = 0, {}, 1
	W.run(times[#times] + 0.05, function(t, dt)
		while seen < #W.puffs do seen += 1 local q = W.puffs[seen] for _ = 1, q.n do born(q.e, q.cf) end end
		for _, e in W.emitters do
			if pcall(function() return e.Enabled end) and e.Enabled and e.Parent then
				rate[e] = (rate[e] or 0) + e.Rate * dt
				while rate[e] >= 1 do rate[e] -= 1 local pcf = wcf(e.Parent) born(e, pcf) end
			end
		end
		for i = #parts, 1, -1 do
			local q = parts[i]
			q.t += dt
			if q.t >= q.life then table.remove(parts, i) else
				q.v = (q.v + q.e.Acceleration * dt) * math.exp(-q.e.Drag * 0.69 * dt)
				q.p += q.v * dt
			end
		end
		if ti <= #times and t >= times[ti] then
			local s = { parts = {}, bits = {}, lines = {}, light = {} }
			for _, q in parts do
				local k = q.t / q.life
				local size, env = at(q.size, k)
				local c = at(q.col, k)
				local stretch = if q.e.Orientation == R.Enum.ParticleOrientation.VelocityParallel then 1 + at(q.e.Squash, k) * 2 else 1
				table.insert(s.parts, { q.p.X, q.p.Y, q.p.Z, size + env * (q.w * 2 - 1), at(q.tr, k), c.R, c.G, c.B, q.e.LightEmission, q.e.Brightness, stretch, q.v.X, q.v.Y, if string.find(q.e.Texture, "fire") then 2 elseif string.find(q.e.Texture, "spark") then 1 else 0, q.r, q.e.LightInfluence })
			end
			for _, c in W.workspace:FindFirstChild("FX"):GetDescendants() do
				if string.sub(c.Name, 1, 4) == "Bit_" and c.CFrame.Y < 5000 then
					local cs = {}
					for _, x in { -1, 1 } do for _, yy in { -1, 1 } do for _, z in { -1, 1 } do local p = c.CFrame * V3(x * c.Size.X / 2, yy * c.Size.Y / 2, z * c.Size.Z / 2) table.insert(cs, { p.X, p.Y, p.Z }) end end end
					table.insert(s.bits, { c = cs, col = { c.Color.R, c.Color.G, c.Color.B }, t = c.Transparency })
				elseif c.ClassName == "Beam" and c.Enabled then
					local a0, a1 = wcf(c.Attachment0), wcf(c.Attachment1)
					local pts, p0, p3 = {}, a0.Position, a1.Position
					local p1, p2 = p0 + a0.RightVector * c.CurveSize0, p3 - a1.RightVector * c.CurveSize1
					for i = 0, 16 do local u = i / 16 local p = p0 * (1 - u) ^ 3 + p1 * (3 * u * (1 - u) ^ 2) + p2 * (3 * u * u * (1 - u)) + p3 * u ^ 3 table.insert(pts, { p.X, p.Y, p.Z }) end
					local col = c.Color.Keypoints[1].Value
					table.insert(s.lines, { p = pts, w = c.Width0, t = c.Transparency.Keypoints[1].Value, col = { col.R, col.G, col.B }, b = c.Brightness })
				elseif c.ClassName == "PointLight" and c.Enabled then
					local p = wcf(c.Parent).Position
					table.insert(s.light, { p.X, p.Y, p.Z, c.Brightness, c.Range, c.Color.R, c.Color.G, c.Color.B })
				elseif c.Name == "Comet" and c.CFrame.Y < 5000 then table.insert(s.parts, { c.CFrame.X, c.CFrame.Y, c.CFrame.Z, 0.35, 0, c.Color.R, c.Color.G, c.Color.B, 1, 5, 1, 0, 0, 0, 0, 0 }) end
			end
			table.insert(shots, s)
			ti += 1
		end
	end)
	table.insert(out, { name = process.args[a], shots = shots, wide = par.wide or 11, y = y })
	for _, w in W.warnings do print("warning " .. w) end
end
fs.writeFile(process.args[1], serde.encode("json", { times = times, list = out }))
