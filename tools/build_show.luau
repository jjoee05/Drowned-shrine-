--!nocheck
-- lune run tools/build_show <step> <t,t,t…> → build/maps/Grow<step>_<i>.json + the camera of each moment, for tools/render.mjs. Owner: shop. t = seconds after the room begins to rise
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local step, times = tonumber(process.args[1]), string.split(process.args[2] or "0.5,1.5,2.5,4.2", ",")
local env = { CFrame = R.CFrame, Vector3 = R.Vector3 }
local Show = luau.load(fs.readFile("src/shared/BuildShow.luau"), { debugName = "BuildShow", environment = env })()
local Kit = require("../world/lib/Kit")
require("../world/lib/shop_lib").init(Kit)
local One = require("../world/lib/shop_one")
local function n(v) return math.round(v * 1000) / 1000 end
for i, ts in times do
	local t = tonumber(ts)
	local model = One.build(Kit.new("Grow", 3), step)
	local groups, all, units = {}, {}, {}
	for _, g in model:GetChildren() do if g.Name == "Step_" .. step then groups[g] = true for _, c in g:GetChildren() do table.insert(all, c) end end end
	local function new(d) for g in groups do if d:IsDescendantOf(g) then return true end end return false end
	for _, c in all do
		local e, lo, hi = { parts = {} }, R.Vector3.new(1e9, 1e9, 1e9), R.Vector3.new(-1e9, -1e9, -1e9)
		local ps = c:IsA("BasePart") and { c } or {}
		for _, d in c:GetDescendants() do if d:IsA("BasePart") then table.insert(ps, d) end end
		for _, p in ps do if p.Transparency < 1 then
			table.insert(e.parts, p)
			local a, z = p.CFrame.Position, p.Size / 2 local x, y, w = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
			local s = R.Vector3.new(math.abs(x.X) * z.X + math.abs(y.X) * z.Y + math.abs(w.X) * z.Z, math.abs(x.Y) * z.X + math.abs(y.Y) * z.Y + math.abs(w.Y) * z.Z, math.abs(x.Z) * z.X + math.abs(y.Z) * z.Y + math.abs(w.Z) * z.Z) -- as it stands in the room: the boards of a wall are laid on their sides, and by their own measure a wall was a floor
			lo, hi = R.Vector3.new(math.min(lo.X, a.X - s.X), math.min(lo.Y, a.Y - s.Y), math.min(lo.Z, a.Z - s.Z)), R.Vector3.new(math.max(hi.X, a.X + s.X), math.max(hi.Y, a.Y + s.Y), math.max(hi.Z, a.Z + s.Z))
		end end
		if #e.parts > 0 then e.shell = string.find(c.Name, "vault_wall") or string.find(c.Name, "vault_end") or string.find(c.Name, "vault_roof") or string.find(c.Name, "room_wall") e.pos, e.size, e.prop, e.lamp = (lo + hi) / 2, hi - lo, c:IsA("Model"), string.find(c.Name, "lantern") or string.find(c.Name, "chandelier") or string.find(c.Name, "candle") e.flame = c:IsA("BasePart") and c.Material.Name == "Neon" and c.Size.Magnitude < 1 table.insert(units, e) end
	end
	local plan = Show.plan(units, step)
	local function lit(pos) -- as client/ShopBuild has it: a light burns when the lamp it hangs in has landed; one that hangs in nothing, near the end
		local best, bd = nil, 7
		for k, u in units do if u.lamp then local d = (u.pos - pos).Magnitude if d < bd then best, bd = k, d end end end
		if best then return t >= plan[best].delay + plan[best].len end
		return t > Show.RISE * 0.86
	end
	for k, q in plan do
		local seen, off = Show.at(q, t)
		local u = units[k]
		local at = R.CFrame.new(u.pos) * off * R.CFrame.new(-u.pos)
		for _, p in u.parts do p.CFrame = at * p.CFrame if seen <= 0 then p.Transparency = 1 end end
	end
	local parts, lights = {}, {}
	for _, d in model:GetDescendants() do if d:IsA("BasePart") and d.Parent.Name ~= "Markers" then
		local c = { d.CFrame:GetComponents() }
		for j, v in c do c[j] = n(v) end
		local shape = d.ClassName == "Part" and d.Shape.Name or d.ClassName
		if d:FindFirstChildOfClass("SpecialMesh") then shape = "Ball" elseif d:FindFirstChildOfClass("CylinderMesh") then shape = "Upright" end
		if d.Transparency < 1 then table.insert(parts, { s = shape, z = { n(d.Size.X), n(d.Size.Y), n(d.Size.Z) }, c = c, k = d.Color:ToHex(), m = d.Material.Name, t = n(d.Transparency), r = n(d.Reflectance), e = d:GetAttribute("Mesh"), q = d:GetAttribute("Skin"), sh = d.CastShadow, w = d.CastShadow and 1 or 0 }) end
		for _, l in d:GetChildren() do if l:IsA("Light") and (not new(d) or lit(d.CFrame.Position)) then table.insert(lights, { p = { c[1], c[2], c[3] }, d = { -c[6], -c[9], -c[12] }, k = l.Color:ToHex(), b = l.Brightness, r = l.Range, kind = l.ClassName, a = l:IsA("PointLight") and 0 or l.Angle, sh = l.Shadows, pl = l:GetAttribute("Planned"), n = l.Parent.Name, dm = l:GetAttribute("Dimmed"), wx = l:GetAttribute("Wax") }) end end
	end end
	fs.writeFile(`build/maps/Grow{step}_{i}.json`, serde.encode("json", { name = "Grow", parts = parts, lights = lights, markers = {} }))
	local cf, fov = Show.camera(step, 1.6 + t)
	local p, q = cf.Position, cf.Position + cf.LookVector * 10
	print(`Grow{step}_{i} s|{n(p.X)},{n(p.Y)},{n(p.Z)}|{n(q.X)},{n(q.Y)},{n(q.Z)} {math.round(fov)}`)
end
