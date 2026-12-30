--!nocheck
-- lune run tools/day_film <spec.json> <out dir>   spec = { who, kind, r, wrong?, times = {seconds from the snap}, map, aspect }  → <out>/f<i>.json { pose, parts, lights, cam, dim, bars, tip } for tools/day_film.py. Owner: day
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local E = { CFrame = R.CFrame, Vector3 = R.Vector3 }
local function pure(n) return luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = E })() end
local Wonder, Film = pure("DayWonder"), pure("DayFilm")
local Beasts = pure("DayBeast")
local Pose = require("./folk_pose")
local Models, Items = require("../src/shared/gen/Models"), require("../src/shared/Items")
local COLOR = { feather = "feather", unicorn = "unicorn_given", pale = "dragon_pale", cinder = "dragon_cinder", tempest = "dragon_tempest", phoenix = "phoenix", serpent = "serpent", whisker = "whisker", none = "none" }
local q = serde.decode("json", fs.readFile(process.args[1]))
local wind, hold = Film.WIND[q.r], Film.HOLD[q.r]
local owl = q.kind == "feather" and q.r >= 3 and not q.wrong
if owl then hold = Wonder.new({ kind = "feather", r = q.r }).long - 1 end
local col = (Items.materials[COLOR[q.kind]] or {}).color or "#ffd9a0"
local s = Wonder.new({ kind = q.kind, r = q.r, seed = 5, wrong = q.wrong, color = col })
s.wind = wind
local beast = not q.wrong and Beasts.new(q.kind, q.r, s.long, 1) or nil
local alive
if beast then
	local kind = beast.look.groups and beast.look.groups.type
	beast.file = if kind and kind ~= "cinder" then "dragon_" .. kind else beast.name
	alive = require("./day_beast")(beast)
end
local P = Pose.new(q.who, { attrs = { Holding = "wand", Wind = wind, Hold = hold, Perch = if owl then Beasts.touch(Wonder.new({ kind = "feather", r = q.r }).long) else nil } })
P.s.lookAt = R.Vector3.new(0.4, 5, -7)
local dt, snap = 1 / 60, wind + Film.HIT
P:play("take")
for _ = 1, math.floor((0.45 + Film.LOOK[q.r]) * 60) do P:step(dt) end
P:play("swish")
local trail, k, t = {}, 1, 0
local LEN = 2.76 * 0.66
while k <= #q.times do
	P:step(dt)
	t += dt
	if owl then beast.perch = P:solve().HandL.Position + R.Vector3.new(0, 0.13, -0.1) end
	local z = alive and t - snap >= 0 and alive.step(t - snap, dt) or nil
	local w = P:solve()
	local grip = w.GripR
	local tip = (grip * R.CFrame.new(0, 0, -LEN)).Position
	table.insert(trail, { t = t, tip = tip, back = (grip * R.CFrame.new(0, 0, -LEN * 0.72)).Position })
	if t - snap >= q.times[k] - 1e-6 or t > 30 then
		local parts, lights = {}, {}
		local now = q.times[k]
		local function add(cf, z, p, mesh, mat, tr)
			local c = {}
			for _, v in { cf:GetComponents() } do table.insert(c, math.round(v * 1e4) / 1e4) end
			table.insert(parts, { s = if p.rod then "Cylinder" elseif p.ball then "Ball" else "Part", z = { z.X, z.Y, z.Z }, c = c, k = string.sub(p.color, 2), m = mat, t = tr or p.trans or 0, r = 0, sh = false, e = mesh })
		end
		s.tipNow = tip
		local o = s:at(now, {})
		s.now = o
		for i, p in s.pieces do
			local a = o[i]
			if a.k < 0.01 then continue end
			if p.model then
				for _, pc in Models[p.model].pieces do if pc.id == p.id then add(a.cf, R.Vector3.new(pc.size[1], pc.size[2] * (a.long or 1), pc.size[3]) * p.size * a.k, p, p.model .. "__" .. pc.id, if p.neon then "Neon" else pc.mat or "SmoothPlastic") end end
			elseif p.rod then add(a.cf * R.CFrame.Angles(0, math.pi / 2, 0), R.Vector3.new(a.long, p.size * a.k, p.size * a.k), p, nil, "Neon")
			else add(a.cf, R.Vector3.new(1, 1, 1) * p.size * a.k, p, nil, if p.neon then "Neon" elseif p.glass then "Glass" else "SmoothPlastic") end
		end
		-- the ribbon of light behind the tip
		for i = 2, #trail do
			local a, b = trail[i - 1], trail[i]
			local age = (t - b.t) / 0.42
			local from = b.t - wind
			if age < 1 and from > -0.15 and from < 1.1 then
				local d = b.tip - a.tip
				if d.Magnitude > 0.01 then add(R.CFrame.lookAt((a.tip + b.tip) / 2, b.tip, R.Vector3.new(0.01, 0, 1)) * R.CFrame.Angles(0, math.pi / 2, 0), R.Vector3.new(d.Magnitude + 0.03, 0.028 * (1 - age), 0.028 * (1 - age)), { rod = true, color = col }, nil, "Neon", 0.25) end
			end
		end
		for _, pc in Models.wand_f_fine.pieces do -- the wand itself
			add(grip * R.CFrame.new(R.Vector3.new(pc.pos[1], pc.pos[2], pc.pos[3]) * 0.66), R.Vector3.new(pc.size[1], pc.size[2], pc.size[3]) * 0.66, { color = pc.color }, "wand_f_fine__" .. pc.id, pc.mat or "Wood")
		end
		local at, b, range = s:light(now)
		table.insert(lights, { a = 0, b = b, d = { 0, 0, -1 }, k = string.sub(col, 2), kind = "PointLight", n = "Light", p = { at.X, at.Y, at.Z }, r = math.min(60, range), sh = false })
		local f = { look = Film.LOOK[q.r], w = 1.6, side = 1, wind = wind, long = s.long, aspect = q.aspect or 16 / 9, tip = tip, r = q.r, beast = beast ~= nil, small = owl }
		local cam, fov = Film.shot(now, f)
		local there
		if z then
			there = { name = beast.file, see = z.see, pose = {}, fire = {}, glow = { color = { 1, 0.62, 0.25 }, burn = beast.burn, tint = beast.tint } }
			if q.kind == "unicorn" or q.kind == "pale" or q.kind == "tempest" then there.glow.color = { 0.8, 0.88, 1 } end
			local world = alive.rig.world
			for n, c in world do
				local x = { c:GetComponents() }
				for v = 4, 12 do x[v] *= beast.scale end
				there.pose[n] = x
			end
			for _, e in beast.fire or (if beast:breathes(now) then beast.breath else nil) or {} do
				local c = world[e[1]]
				if not c then continue end
				local at = c * (e[2] * beast.scale)
				local way = if type(e[3]) == "number" then c.LookVector * e[3] else R.Vector3.new(0, 1.5, 0)
				table.insert(there.fire, { p = { at.X, at.Y, at.Z }, v = { way.X, way.Y, way.Z }, size = e[4], rate = e[5], life = e[6], blown = type(e[3]) == "number" })
			end
			local lp, lb = beast:lamp(now)
			table.insert(lights, { a = 0, b = 2.6 * lb, d = { 0, 0, -1 }, k = string.sub(col, 2), kind = "PointLight", n = "Light", p = { lp.X, lp.Y, lp.Z }, r = 12, sh = false })
		end
		local smoke
		if q.kind == "none" and now > 0 then -- where the engine's smoke would be (Wonder.PUFF)
			local u, rnd = Wonder.PUFF, 7
			local function r() rnd = (rnd * 48271) % 2147483647 return rnd / 2147483647 end
			smoke = { color = u.color, thick = u.thick, p = {} }
			for _ = 1, u.n do
				local life, sp, a, b = u.life * (0.6 + 0.4 * r()), u.speed * (0.3 + 0.7 * r()), r() * 6.28, r() * 0.9
				local age = now / life
				local far = sp * (1 - math.exp(-u.drag * now)) / u.drag
				local d = R.Vector3.new(math.sin(b) * math.cos(a), math.sin(b) * math.sin(a) + 0.5, -math.cos(b))
				local at = s.tip + d * far + R.Vector3.new(0, u.rise * now * now * 0.35, 0)
				if age < 1 then table.insert(smoke.p, { at.X, at.Y, at.Z, u.from + (u.to - u.from) * age, if age < 0.06 then age / 0.06 elseif age < 0.5 then 1 - 0.5 * (age - 0.06) / 0.44 else 1 - age, r() }) end
			end
		end
		local bars = Film.bars(now, f)
		if q.still then -- a camera that stands still, to judge the move itself (tools/day_strip.sh)
			local n = {}
			for x in string.gmatch(q.still, "[^,|]+") do table.insert(n, tonumber(x)) end
			cam, fov, bars = R.CFrame.lookAt(R.Vector3.new(n[1], n[2], n[3]), R.Vector3.new(n[4], n[5], n[6])), n[7], 0
		end
		local pose, c = {}, {}
		for n, cf in w do pose[n] = { cf:GetComponents() } end
		fs.writeFile(`{process.args[2]}/f{k}.json`, serde.encode("json", { smoke = smoke, beast = there, t = now, who = q.who, pose = pose, parts = parts, lights = lights, cam = { cam:GetComponents() }, fov = fov, dim = s:dim(now), bars = bars, tip = { tip.X, tip.Y, tip.Z } }))
		k += 1
	end
end
