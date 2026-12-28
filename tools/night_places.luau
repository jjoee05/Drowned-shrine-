--!nocheck
-- lune run tools/night_places   the other night jobs with their creatures in them, at rest, for tools/render.mjs: build/maps/NP_<wood|bridge|glade|church|cliffs|mountain>.json (needs world/build of each area first). Owner: night.
-- Look only: the render has no poses, so trees and beasts stand as they were modelled.
local fs, serde, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local Models = require("../src/shared/gen/Models")
local V, CF = roblox.Vector3.new, roblox.CFrame
local OFF = { wood = 2, bridge = 3, glade = 4, church = 5, cliffs = 6, mountain = 7 }
local function n(v) return math.round(v * 1000) / 1000 end
local function area(name, build)
	local d = serde.decode("json", fs.readFile("build/maps/Area_" .. name .. ".json"))
	local O = V(OFF[name] * 2500, 0, 4000)
	local mk = {}
	for _, m in d.markers do mk[m.name] = CF.new(table.unpack(m.cf)) end
	local S = { O = O, mk = mk }
	function S.add(model, cf, o)
		o = o or {}
		local s = o.s or 1
		for _, pc in Models[model].pieces do
			local ok = true
			if pc.group then
				local slot, opt = string.match(pc.group, "^(.-):(.+)$")
				ok = o.groups ~= nil and o.groups[slot] == opt
			end
			if ok then
				local c = { (cf * CF.new(pc.pos[1] * s, pc.pos[2] * s, pc.pos[3] * s)):GetComponents() }
				for i, v in c do c[i] = n(v) end
				local color = o.colors and pc.slot and o.colors[pc.slot] or pc.color
				table.insert(d.parts, { s = "Block", z = { n(pc.size[1] * s), n(pc.size[2] * s), n(pc.size[3] * s) }, c = c, k = string.gsub(color, "#", ""), m = pc.mat or "SmoothPlastic", t = pc.trans or 0, r = 0, e = model .. "__" .. pc.id, q = pc.skin, sh = pc.shadow ~= false })
			end
		end
	end
	function S.light(at, color, b, r, o)
		o = o or {}
		table.insert(d.lights, 1, { p = { at.X, at.Y, at.Z }, d = o.d or { 0, -1, 0 }, k = color, b = b, r = r, kind = o.kind or "PointLight", a = o.a or 0, sh = o.sh == true })
	end
	build(S)
	fs.writeFile("build/maps/NP_" .. name .. ".json", serde.encode("json", d))
	print("NP_" .. name)
end
local function look(a, b) return CF.lookAt(a, V(b.X, a.Y, b.Z)) end
area("wood", function(S)
	local me = S.mk.Path3.Position + V(-14, 0, 16)
	S.add("walking_tree", look(S.mk.Path3.Position, me), { s = 0.78, groups = { seam = "on" } })
	for i, o in { V(15, 0, -12), V(-17, 0, -10), V(24, 0, 6), V(-6, 0, -30), V(9, 0, -34) } do S.add("walking_tree", look(S.mk.Path3.Position + o, me) * CF.Angles(0, i * 0.4, 0), { s = 0.66 + 0.03 * i }) end
	S.add("walking_tree", look(S.mk.Path3.Position + V(-6, 0, 8), me), { s = 0.17 })
	S.light(S.mk.Path3.Position + V(-1, 5, 3.5), "ffb45e", 3, 26)
	S.light(me + V(0, 6, 0), "ffc48a", 1.6, 26)
end)
area("bridge", function(S)
	local near, far = S.mk.BridgeA.Position, S.mk.BridgeB.Position
	S.add("troll", look(far + V(0, 0, -9), near), { groups = { hold = "none" } })
	S.add("boulder_real_b", CF.new(near:Lerp(far, 0.32) + V(-4, 14, 0)) * CF.Angles(0.6, 1, 0.4), { s = 0.42 })
	S.add("boulder_real_c", CF.new(near + V(7, 0.2, 8)) * CF.Angles(0, 2, 0), { s = 0.4 })
	S.light(near + V(0, 7, 14), "ffc48a", 1.9, 32)
	S.light(far + V(0, 18, 4), "ffc48a", 2.2, 34)
end)
area("glade", function(S)
	local u = S.mk.Unicorn6.Position
	S.add("unicorn", look(u, u + V(6, 0, 20)), {})
	S.light(u + V(0, 6.5, 0), "dfe8ff", 2.2, 22)
	for i, o in { V(4, 0.6, 9), V(-3, 0.6, 19) } do S.light(u + o, "dfe8ff", 1.5, 15) end
	local m = S.mk.Pool.Position + V(-6, 1, -26)
	S.light(m + V(12, 58, 10), "bccdff", 5, 60, { kind = "SpotLight", a = 34, d = { -0.2, -0.965, -0.17 }, sh = true })
end)
area("church", function(S)
	S.add("church_bell", S.mk.Bell2 * CF.new(0, 0, 1))
	S.add("church_bell", S.mk.Bell1 * CF.new(0, 0, 1))
	S.add("serpent", look(S.O + V(15, 1.5, -6), S.O + V(2, 0, 40)), {})
	S.add("candle_cluster", S.mk.Dry2 * CF.new(2.1, 0, 1.8))
	S.light(S.mk.Dry2.Position + V(2, 1.6, 1.8), "ffb866", 1.4, 15)
	S.light(S.mk.Bell2.Position + V(0, 4.5, 0), "ffb866", 2.6, 24)
	S.light(S.O + V(-14, -1.5, 8), "69e0c8", 2.6, 15)
	S.light(S.O + V(2, 5, 32), "ffc48a", 1.7, 28)
end)
area("cliffs", function(S)
	for i = 1, 6 do
		local at = S.mk["Shelter" .. i].Position
		S.add("real_firepit", CF.new(at), { s = 0.8 })
		if i <= 3 then S.light(at + V(0, 2.4, 0), "ff8a3c", 3, 34) end
	end
	local e = S.mk.Shelter1.Position + V(-9, 2.6, 4)
	S.add("phoenix_ember", CF.new(e))
	S.light(e + V(0, 0.9, 0), "ff8a3c", 2.6, 24)
end)
area("mountain", function(S)
	local mid = S.mk.Arena.Position
	S.add("dragon", look(mid + V(0, 0, -8), mid + V(8, 0, 60)), { groups = { type = "cinder", wound = "plate" }, colors = { scales = "#8a746c", scales2 = "#7d6a66", membrane = "#8a3a26" } })
	S.light(mid + V(3, 13, 2), "ff7a2a", 4, 30)
	S.light(mid + V(6, 6, 44), "ffc48a", 1.6, 30)
end)
