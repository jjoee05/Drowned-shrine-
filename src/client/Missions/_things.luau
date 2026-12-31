--!nonstrict
-- Things a night moves by hand: made once from the game's own models, used again and again, all moved in one go. Owner: nights.
--   local T = Things(C)   h = T.make(model, scale, {color, trans, light = {k, r, b}})   T.put(h, cf) (cf = its foot)   T.mid(h, cf) (cf = its middle)   T.free(h)   T.flush() once at the end of a frame
local RS = game:GetService("ReplicatedStorage")
local Rig = require(RS:WaitForChild("Shared").Rig)
local V3, CF = Vector3.new, CFrame.new
return function(C)
	local meshes = RS:FindFirstChild("Meshes")
	local pool, P, F = {}, {}, {}
	local T = { FAR = CF(0, -900, 0) }
	function T.make(model, scale, o)
		o = o or {}
		local key = model .. scale .. (o.color or "") .. (o.trans or 0)
		pool[key] = pool[key] or {}
		local h = table.remove(pool[key])
		if h then return h end
		local d = Rig.def(model)
		h = { key = key, parts = {}, rel = {}, by = {}, cf = T.FAR, up = CF(0, -(d and d.height or 0) * scale / 2, 0) }
		local box = Instance.new("Model")
		box.Name, box.Parent = model, C.folder
		for i, pc in d and d.pieces or {} do
			local p = Rig.makePart(model, pc, Color3.fromHex(o.color or pc.color), scale, meshes)
			if o.trans then p.Transparency = o.trans end
			p.Parent = box
			h.parts[i], h.rel[i], h.by[pc.id] = p, CF(V3(pc.pos[1], pc.pos[2], pc.pos[3]) * scale), p
		end
		if model == "night_star" and h.parts[1] then -- a star is a point too bright to look at: what you see is its glow (the rays are hairs in it)
			local c = Color3.fromHex(o.color or "#ffffff")
			C.Draw.halo(h.parts[1], c, scale * 1.35, 0.38)
			C.Draw.halo(h.parts[1], c:Lerp(Color3.new(1, 1, 1), 0.75), scale * 0.42, 0.05)
		end
		if o.light and h.parts[1] then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex(o.light.k), o.light.r, o.light.b, false
			l.Parent = h.parts[1]
			h.light = l
		end
		return h
	end
	function T.put(h, cf)
		h.cf = cf
		for i, p in h.parts do
			table.insert(P, p)
			table.insert(F, cf * h.rel[i])
		end
	end
	function T.mid(h, cf) T.put(h, cf * h.up) end
	function T.free(h)
		T.put(h, T.FAR)
		table.insert(pool[h.key], h)
	end
	function T.part(p, cf) -- a plain part, moved with the rest
		table.insert(P, p)
		table.insert(F, cf)
	end
	function T.flush()
		if #P == 0 then return end
		workspace:BulkMoveTo(P, F, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(P)
		table.clear(F)
	end
	return T
end
