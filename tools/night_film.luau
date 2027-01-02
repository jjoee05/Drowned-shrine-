--!nocheck
-- Stills of a night as the REAL client code draws it, for the tools/night_*_film scripts. Owner: nights.
-- local F = require("./night_film")   F.start(W, map) → film   film.still(k, name, cf, fov, near?)   film.write()     then tools/night_film.sh turns them into build/shots/ride.jpg
local fs, serde, R = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local Models = require("../src/shared/gen/Models")
local V3, CF = R.Vector3.new, R.CFrame.new
local F = { Models = Models }
local function comps(c) local t = { c:GetComponents() } for k, v in t do t[k] = math.round(v * 1000) / 1000 end return t end
local piece = {}
for name, m in Models do piece[name] = {} for _, pc in m.pieces do piece[name][pc.id] = pc end end
-- a creature in the body it really has in the game (BeastRig, assets/people): its own skeleton under the same rig calls. film.beasts = { { rig, when = fn → bool } }      python3 tools/beast_skel.py first
function F.beast(Rig, name, look)
	F.own = F.own or {}
	local own = F.own[name] or serde.decode("json", fs.readFile("build/beast/" .. name .. "_skel.json")) -- (reading a file while a mission runs stops its clock: ask for each creature once before it starts)
	F.own[name] = own
	local d = { bones = {}, order = {}, pieces = {}, height = 1 }
	local function add(n)
		if d.bones[n] then return end
		local q = own[n]
		if q[1] ~= "" then add(q[1]) end
		local pos = V3(q[2], q[3], q[4])
		d.bones[n] = { name = n, parent = if q[1] ~= "" then q[1] else nil, pos = pos, off = R.CFrame.new(if q[1] ~= "" then pos - d.bones[q[1]].pos else pos) }
		table.insert(d.order, n)
	end
	for n in own do add(n) end
	look = look or {}
	look.groups = look.groups or {}
	return setmetatable({ name = name, d = d, look = look, scale = look.scale or 1, pose = {}, world = {}, mem = {}, items = {}, root = R.CFrame.new(), _parts = {}, _cfs = {}, skin = {}, glow = {}, setColor = function(self, slot, c) self.glow[slot] = c:ToHex() end, showGroup = function(self, g, v) self.look.groups[g] = v end, pieces = function() return {} end, apply = function(self, root) self:solve(root) end }, Rig)
end
function F.start(W, map, mood)
	rawget(W.map.Parent, "_r").BulkMoveTo = function(_, parts, cfs) for i, q in parts do q.CFrame = cfs[i] end end
	local base = serde.decode("json", fs.readFile("build/maps/" .. map .. ".json"))
	local film = { list = {}, extra = {}, hide = {} }
	function film.still(k, name, cf, fov, lampsOff)
		local look = require("@lune/process").env.LOOK -- LOOK="x,y,z": from the same eyes, but this way (to see the sky)
		if look then
			local x, y, z = string.match(look, "([^,]+),([^,]+),([^,]+)")
			cf = R.CFrame.lookAt(cf.Position, cf.Position + R.Vector3.new(tonumber(x), tonumber(y), tonumber(z)))
		end
		local parts, lights, eye = {}, {}, cf.Position
		for _, q in base.parts do
			if film.moved and film.moved[q] then continue end
			local dx, dz = q.c[1] - eye.X, q.c[3] - eye.Z
			if (dx * dx + dz * dz < 230 ^ 2 or q.z[1] > 60) and not (q.e and film.hide[string.match(q.e, "^(.-)__")]) then table.insert(parts, q) end
		end
		for _, q in base.lights do table.insert(lights, q) end
		local function put(d, m)
			local pc = m and piece[m] and piece[m][d.Name]
			if pc then
				if (d.LocalTransparencyModifier or 0) < 0.5 and (d.Transparency or 0) < 0.99 then table.insert(parts, { s = pc.shape, z = { d.Size.X, d.Size.Y, d.Size.Z }, c = comps(d.CFrame), k = d.Color:ToHex(), m = pc.mat, t = d.Transparency or 0, r = 0, e = m .. "__" .. d.Name, q = pc.skin, sh = pc.shadow ~= false }) end
			elseif (d.Transparency or 0) < 0.9 and (d.Size.Magnitude > 20 or d.Material == R.Enum.Material.Neon) then
				table.insert(parts, { s = if d.Shape == R.Enum.PartType.Ball then "Ball" else "Block", z = { d.Size.X, d.Size.Y, d.Size.Z }, c = comps(d.CFrame), k = d.Color:ToHex(), m = d.Material.Name, t = d.Transparency, r = d.Reflectance or 0, sh = false })
			end
		end
		local real = { unicorn = true, dragon = true, serpent = true, phoenix = true, troll = true }
		local function walk(x, model)
			for _, d in x:GetChildren() do
				if real[d.Name] and d.ClassName == "Model" then continue end
				local m = if string.sub(d.Name, 1, 5) == "Prop_" then string.sub(d.Name, 6) elseif Models[d.Name] and d.ClassName == "Model" then d.Name else model
				if (d.ClassName == "Part" or d.ClassName == "MeshPart") and d.CFrame then
					local at = d.CFrame.Position
					if (at - eye).Magnitude < 460 then
						put(d, m or (function() for _, n in film.loose or {} do if piece[n][d.Name] then return n end end end)())
						for _, l in d:GetChildren() do
							if (l.ClassName == "PointLight" or l.ClassName == "SpotLight") and l.Enabled ~= false and l.Brightness > 0.02 then
								local v = d.CFrame.LookVector
								table.insert(lights, { p = { at.X, at.Y, at.Z }, d = { v.X, v.Y, v.Z }, k = l.Color:ToHex(), b = l.Brightness, r = l.Range, kind = l.ClassName, a = l.ClassName == "SpotLight" and l.Angle or 0, an = l.ClassName == "SpotLight" and (l.Angle or 90) or nil, sh = l.Shadows == true, n = "Night" })
							end
						end
					end
				end
				walk(d, m)
			end
		end
		local sprites = {}
		local function beams(x) -- ribbons of light or air (Beam): a chain of slips that turn to the eye, each as clear as the ribbon is there
			for _, d in x:GetChildren() do
				if d.ClassName == "Beam" and d.Enabled ~= false and d.Attachment0 and d.Attachment1 and d.Parent and d.Parent.CFrame then
					local h = d.Parent.CFrame
					local function frame(q) local c = q.CFrame return { CFrame = c or CF(q.Position or V3(0, 0, 0)) } end -- (one that was only ever given a place)
					local A0, A1 = frame(d.Attachment0), frame(d.Attachment1)
					local p0, p3 = (h * A0.CFrame).Position, (h * A1.CFrame).Position
					if string.sub(d.Name, 1, 3) == "fx_" and (p0 - eye).Magnitude < 900 then -- a soft picture drawn out along the ribbon, turned to the eye: exactly that, in one piece or in slices round a bend
						local p1, p2 = p0 + (h * A0.CFrame).RightVector * (d.CurveSize0 or 0), p3 - (h * A1.CFrame).RightVector * (d.CurveSize1 or 0)
						local N = if (d.CurveSize0 or 0) == 0 then 1 else 10
						local tr = d.Transparency.Keypoints[1].Value
						local function at(t) return p0 * (1 - t) ^ 3 + p1 * 3 * t * (1 - t) ^ 2 + p2 * 3 * t * t * (1 - t) + p3 * t ^ 3 end
						for i = 1, if tr < 0.985 then N else 0 do
							local a, b = cf:PointToObjectSpace(at((i - 1) / N)), cf:PointToObjectSpace(at(i / N))
							local near = -0.6 -- what is behind the eye is cut off
							if a.Z > near and b.Z > near then continue end
							local ua, ub = (i - 1) / N, i / N
							if a.Z > near then local k = (near - a.Z) / (b.Z - a.Z) a, ua = a:Lerp(b, k), ua + (ub - ua) * k elseif b.Z > near then local k = (near - b.Z) / (a.Z - b.Z) b, ub = b:Lerp(a, k), ub + (ua - ub) * k end
							local z = math.min(math.max(-a.Z, 0.6), math.max(-b.Z, 0.6)) * 0.5 + math.max(-a.Z, -b.Z) * 0.5
							local x0, y0, x1, y1 = a.X / -a.Z * z, a.Y / -a.Z * z, b.X / -b.Z * z, b.Y / -b.Z * z
							local L = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
							local w = d.Width0 + (d.Width1 - d.Width0) * (ua + ub) / 2
							if L < 0.02 then continue end
							local m = cf * V3((x0 + x1) / 2, (y0 + y1) / 2, -z)
							table.insert(sprites, { img = "assets/images/" .. d.Name .. ".png", r = { ua, 0, ub - ua, 1 }, p = { m.X, m.Y, m.Z }, s = { L * (if N > 1 then 1.04 else 1), w }, k = d.Color.Keypoints[1].Value:ToHex(), t = tr, a = math.atan2(y1 - y0, x1 - x0) })
						end
					elseif string.sub(d.Name, 1, 3) ~= "fx_" and (p0 - eye).Magnitude < 260 and (p3 - p0).Magnitude > 0.05 then
						local p1, p2 = p0 + (h * A0.CFrame).RightVector * (d.CurveSize0 or 0), p3 - (h * A1.CFrame).RightVector * (d.CurveSize1 or 0)
						local N, last = 12, p0
						for i = 1, N do
							local t = i / N
							local q = p0 * (1 - t) ^ 3 + p1 * 3 * t * (1 - t) ^ 2 + p2 * 3 * t * t * (1 - t) + p3 * t ^ 3
							local at, u, tr = (q + last) / 2, t - 0.5 / N, 0
							local K = d.Transparency.Keypoints
							for j = 1, #K - 1 do if u >= K[j].Time and u <= K[j + 1].Time then tr = K[j].Value + (K[j + 1].Value - K[j].Value) * (u - K[j].Time) / math.max(1e-4, K[j + 1].Time - K[j].Time) end end
							local w = d.Width0 + (d.Width1 - d.Width0) * u
							if d.Name == "fx_glow" then
								if tr < 0.97 then
									local L = (p3 - p0).Magnitude / N
									table.insert(sprites, { img = "assets/images/fx_glow.png", r = { 0, 0, 1, 1 }, p = { at.X, at.Y, at.Z }, s = { math.max(w, L * 1.9), w }, k = d.Color.Keypoints[1].Value:ToHex(), t = 1 - (1 - tr) * 0.55 * math.sin(math.pi * u), a = 0 })
								end
							elseif tr < 0.985 and (q - last).Magnitude > 1e-3 then
								local cf = R.CFrame.lookAt(at, q, (eye - at).Unit)
								table.insert(parts, { s = "Block", z = { w, 0.01, (q - last).Magnitude }, c = comps(cf), k = d.Color.Keypoints[1].Value:ToHex(), m = if d.LightEmission > 0.6 then "Neon" else "SmoothPlastic", t = tr, r = 0, sh = false })
							end
							last = q
						end
					end
				end
				beams(d)
			end
		end
		beams(W.map.Parent)
		local function bills(x) -- flat pictures that face the eye
			for _, d in x:GetChildren() do
				if d.ClassName == "SurfaceGui" and d.Enabled ~= false and d.Parent and d.Parent.CFrame and string.sub(d.Name, 1, 3) == "fx_" then -- a picture lying on the top of a plate
					local i, q = d:FindFirstChildOfClass("ImageLabel"), d.Parent
					if i and i.ImageTransparency < 0.98 and (q.CFrame.Position - eye).Magnitude < 420 then
						table.insert(sprites, { img = "assets/images/" .. d.Name .. ".png", r = { 0, 0, 1, 1 }, p = { 0, 0, 0 }, s = { q.Size.X, q.Size.Z }, flat = comps(q.CFrame * CF(0, q.Size.Y / 2, 0)), k = i.ImageColor3:ToHex(), t = i.ImageTransparency })
					end
				end
				if d.ClassName == "BillboardGui" and d.Enabled ~= false and d.Parent then
					local i = d:FindFirstChildOfClass("ImageLabel")
					if not d.Parent.CFrame then continue end
					local at = d.Parent.CFrame.Position
					if i and i.ImageTransparency < 0.98 and (at - eye).Magnitude < 1400 then
						local o, z = rawget(i, "_r").ImageRectOffset, rawget(i, "_r").ImageRectSize
						table.insert(sprites, { img = if d.Name == "night_moon" or d.Name == "fx_glow" then "assets/images/" .. d.Name .. ".png" else film.sheet, r = if z and z.X > 0 then { o.X / 1024, o.Y / 1024, z.X / 1024, z.Y / 1024 } else { 0, 0, 1, 1 }, p = { at.X, at.Y, at.Z }, s = { d.Size.X.Scale, d.Size.Y.Scale }, k = i.ImageColor3:ToHex(), t = i.ImageTransparency, a = -math.rad(i.Rotation or 0) })
					end
				end
				bills(d)
			end
		end
		bills(W.map.Parent)
		if require("@lune/process").env.DBG then local n = {} for _, s in sprites do n[s.img] = (n[s.img] or 0) + 1 end for a, b in n do print("SPR", a, b) end end
		walk(W.map.Parent, nil)
		for q, inst in film.moved or {} do
			if inst.Transparency < 0.99 then
				local n = table.clone(q)
				n.c = comps(inst.CFrame)
				table.insert(parts, n)
			end
		end
		film.now = {} -- creatures of this one picture
		for _, fn in film.extra do fn(put, lights, eye) end
		if lampsOff then lights = { { p = { eye.X, -900, eye.Z }, d = { 0, -1, 0 }, k = "000000", b = 0, r = 1, kind = "PointLight", a = 0, sh = false, n = "None" } } end
		local beasts = {}
		for _, l in { film.beasts or {}, film.now } do for _, b in l do
			if not b.when or b.when() then
				local w = {}
				for n, c in b.rig.world do w[n] = comps(c) end
				table.insert(beasts, { name = b.body or b.rig.name, scale = b.rig.scale, groups = b.rig.look.groups, glow = b.rig.glow, b = w })
			end
		end end
		table.insert(film.list, { k = k, out = { beasts = if #beasts > 0 then beasts else nil, name = map, parts = parts, lights = lights, markers = {}, sprites = if #sprites > 0 then sprites else nil, stars = film.stars or 2600 } })
		local l = eye + cf.LookVector * 30
		print(string.format("%s %s fov %d|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f", mood .. k, name, fov or 84, eye.X, eye.Y, eye.Z, l.X, l.Y, l.Z) .. (if film.roll then string.format("|%.3f,%.3f,%.3f", cf.UpVector.X, cf.UpVector.Y, cf.UpVector.Z) else ""))
	end
	function film.follow(group) -- a group of the map that the client moves: drawn where it is now
		film.moved = film.moved or {}
		local at = {}
		for _, q in base.parts do at[string.format("%.0f %.0f %.0f", q.c[1] * 4, q.c[2] * 4, q.c[3] * 4)] = at[string.format("%.0f %.0f %.0f", q.c[1] * 4, q.c[2] * 4, q.c[3] * 4)] or {} table.insert(at[string.format("%.0f %.0f %.0f", q.c[1] * 4, q.c[2] * 4, q.c[3] * 4)], q) end
		local n, all = 0, 0
		for _, p in W.map:FindFirstChild(group, true):GetDescendants() do
			if p.ClassName == "Part" or p.ClassName == "MeshPart" then
				all += 1
				local v = p.CFrame.Position
				for _, q in at[string.format("%.0f %.0f %.0f", v.X * 4, v.Y * 4, v.Z * 4)] or {} do
					if not film.moved[q] and math.abs(q.z[1] - p.Size.X) < 0.05 and math.abs(q.z[3] - p.Size.Z) < 0.05 then film.moved[q] = p n += 1 break end
				end
				if p.Transparency < 1 and n < all then for _, q in base.parts do if not film.moved[q] and (V3(q.c[1], q.c[2], q.c[3]) - v).Magnitude < 0.2 and math.abs(q.z[1] - p.Size.X) < 0.05 then film.moved[q] = p n += 1 break end end end
			end
		end
		print("follows", group, n, "of", all)
	end
	function film.write() for _, q in film.list do fs.writeFile("build/maps/" .. mood .. q.k .. ".json", serde.encode("json", q.out)) end end
	return film
end
return F
