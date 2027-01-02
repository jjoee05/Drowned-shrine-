--!nocheck
-- World building kit, runs in Lune at build time. Units: studs. local kit = Kit.new("Shop3") -- model with Markers folder
-- kit:box(cf, size, material, color, opts) kit:cyl(cf, diameter, length, ...) (axis = X like Roblox) kit:post(cf,d,h,...) (upright) kit:ball(cf,size,...) kit:wedge(cf,size,...) kit:corner(cf,size,...)
--   opts: trans, refl, shadow=false, collide=false, name, tilt=degrees (random small tilt), vary=0..1 (random shade)
-- kit:light(cf, {color, brightness, range, shadow, kind="Point"|"Spot"|"Surface", angle, face})  kit:emitter(cf, propsTable, size?)
-- kit:prop(name, cf, look?, scale?)       -- a mesh model from art/models at rest pose; its pieces are tagged and swapped for real meshes at runtime
-- kit:solid(cf,size) invisible collider   kit:marker(name, cf)    kit:text(cf,size,text,{font,color,face,back,mat,pps}) SurfaceGui sign
-- kit:group("Name", fn) puts everything made inside fn in a sub-model (for things code toggles). kit:tag(tagName, inst)  kit:attr(inst, k, v)
-- kit.R() seeded random 0..1, kit.r(a,b), kit.pick(list).  Kit.V(x,y,z), Kit.CF(x,y,z), Kit.A(degX,degY,degZ), Kit.look(from,to), kit.model
-- Kit.offset(areaName) = Vector3 world offset of a night area (build the area AT that offset).
-- Mission markers: Area_oak: Oak, FallL, FallR, Notch, Wight1-4. Area_wood: Tree1-14, Heart, Path1-6. Area_bridge: TrollSpot, BridgeA, BridgeB, Rope1-2, Jam, Under1-3.
--   Area_glade: Unicorn1-8, Poacher1-4, Pool, Hide1-6. Area_church: Bell1-4, Gate1-2, Lever1-2, Serpent1-8, Altar, Dry1-6. Area_cliffs: Nest, Climb1-12, Shelter1-6, Top.
--   Area_mountain: Track1-6, Farm, Cave, Perch1-4, Ballista1-2, Lair, Arena, Rock1-6.  Every area also: Forage1-8 (basic pick-ups).
local roblox = require("@lune/roblox")
local I, V3, CFr, C3 = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3
local Enum = roblox.Enum
local Kit = {}
Kit.__index = Kit
Kit.V = V3.new
Kit.CF = CFr.new
Kit.Enum = Enum
Kit.roblox = roblox
function Kit.A(x, y, z) return CFr.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end
function Kit.look(a, b) return CFr.new(a, b) end
function Kit.hex(s) return C3.fromHex(s) end
local AREAS = { "Area_oak", "Area_wood", "Area_bridge", "Area_glade", "Area_church", "Area_cliffs", "Area_mountain", "Area_road", "Area_road2", "Area_road3", "Area_hall" }
Kit.areas = AREAS
function Kit.offset(name) return V3.new((table.find(AREAS, name) or 0) * 2500, 0, 4000) end
local Models
function Kit.new(name, seed)
	local self = setmetatable({}, Kit)
	self.model = I.new("Model")
	self.model.Name = name
	self.cur = self.model
	self.markers = I.new("Folder")
	self.markers.Name = "Markers"
	self.markers.Parent = self.model
	local s = seed or 7
	for i = 1, #name do s = (s * 31 + string.byte(name, i)) % 2147483647 end
	self.R = function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
	self.r = function(a, b) return a + (b - a) * self.R() end
	self.pick = function(l) return l[math.floor(self.R() * #l) + 1] end
	return self
end
local function col(c) return type(c) == "string" and C3.fromHex(c) or c or C3.new(0.6, 0.5, 0.4) end
function Kit:_part(class, cf, size, mat, color, o)
	o = o or {}
	if self.real and class == "WedgePart" and o.name == "Ground" then mat, color, o = self.real.land(mat, color, o) end -- world/lib/ground: photographed ground
	local p = I.new(class)
	if o.name then p.Name = o.name end
	if o.tilt then cf = cf * Kit.A(self.r(-o.tilt, o.tilt), self.r(-o.tilt, o.tilt), self.r(-o.tilt, o.tilt)) end
	p.Size = V3.new(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
	p.CFrame = cf
	p.Anchored = true
	p.Material = Enum.Material[mat or "Wood"]
	local c = col(color)
	if o.vary then
		local k = 1 + self.r(-o.vary, o.vary)
		c = C3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
	end
	p.Color = c
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if o.skin then p:SetAttribute("Skin", o.skin) end
	if o.trans then p.Transparency = o.trans end
	if o.refl then p.Reflectance = o.refl end
	if o.shadow == false then p.CastShadow = false end
	if o.collide == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
	end
	p.Parent = self.cur
	return p
end
function Kit:box(cf, size, mat, color, o) return self:_part("Part", cf, size, mat, color, o) end
function Kit:wedge(cf, size, mat, color, o) return self:_part("WedgePart", cf, size, mat, color, o) end
function Kit:corner(cf, size, mat, color, o) return self:_part("CornerWedgePart", cf, size, mat, color, o) end
function Kit:cyl(cf, d, len, mat, color, o)
	local p = self:_part("Part", cf, V3.new(len, d, d), mat, color, o)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function Kit:post(cf, d, h, mat, color, o) return self:cyl(cf * Kit.A(0, 0, 90), d, h, mat, color, o) end
function Kit:ball(cf, size, mat, color, o)
	if type(size) == "number" then size = V3.new(size, size, size) end
	local p = self:_part("Part", cf, size, mat, color, o)
	if size.X == size.Y and size.Y == size.Z then p.Shape = Enum.PartType.Ball
	else
		local m = I.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	return p
end
function Kit:anchor(cf, name)
	return self:_part("Part", cf, V3.new(0.2, 0.2, 0.2), "SmoothPlastic", "#000000", { trans = 1, collide = false, shadow = false, name = name or "Fix" })
end
function Kit:light(cf, o)
	local p = self:anchor(cf, o.name or "Light")
	local l = I.new((o.kind or "Point") .. "Light")
	l.Color = col(o.color or "#ffc48a")
	l.Brightness = o.brightness or 1
	l.Range = o.range or 16
	l.Shadows = o.shadow == true
	if o.kind == "Spot" or o.kind == "Surface" then
		l.Angle = o.angle or 90
		l.Face = Enum.NormalId[o.face or "Front"]
	end
	l.Parent = p
	return p, l
end
function Kit:emitter(cf, props, size)
	local p = self:anchor(cf, "Emitter")
	if size then p.Size = size end
	local e = I.new("ParticleEmitter")
	for k, v in props do e[k] = v end
	e.Parent = p
	return p, e
end
function Kit:solid(cf, size) return self:_part("Part", cf, size, "SmoothPlastic", "#ffffff", { trans = 1, shadow = false, name = "Solid" }) end
function Kit:marker(name, cf)
	local p = self:_part("Part", cf, V3.new(1, 1, 1), "SmoothPlastic", "#ffffff", { trans = 1, shadow = false, collide = false, name = name })
	p.Parent = self.markers
	return p
end
function Kit:text(cf, size, text, o)
	o = o or {}
	local p = self:_part("Part", cf, size, o.mat or "Wood", o.back or "#80583a", { shadow = false, trans = o.trans })
	local g = I.new("SurfaceGui")
	g.Face = Enum.NormalId[o.face or "Front"]
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = o.pps or 60
	g.LightInfluence = 1
	local t = I.new("TextLabel")
	t.Size = roblox.UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.TextWrapped = true
	t.FontFace = roblox.Font.fromEnum(Enum.Font[o.font or "Fondamento"])
	t.TextColor3 = col(o.color or "#f3e1b8")
	t.Parent = g
	g.Parent = p
	return p
end
function Kit:group(name, fn)
	local old = self.cur
	local m = I.new("Model")
	m.Name = name
	m.Parent = old
	self.cur = m
	fn(m)
	self.cur = old
	return m
end
function Kit:tag(tag, inst) inst:AddTag(tag) return inst end
function Kit:attr(inst, k, v) inst:SetAttribute(k, v) return inst end
function Kit:prop(name, cf, look, scale)
	Models = Models or require("../../src/shared/gen/Models")
	local tint = nil
	if self.real then name, look, scale, tint = self.real.prop(self, Models, name, cf, look, scale) end -- world/lib/ground: the real twin of a plant, a rock, a tree
	local m = Models[name]
	scale = scale or 1
	if not m then
		print("  ! missing prop " .. name .. " (placeholder)")
		return self:box(cf * CFr.new(0, 0.5 * scale, 0), V3.new(scale, scale, scale), "Wood", "#ab8054", { name = "MissingProp_" .. name })
	end
	look = look or {}
	return self:group("Prop_" .. name, function()
		for _, pc in m.pieces do
			local ok = true
			if pc.group then
				local s, op = string.match(pc.group, "^(.-):(.+)$")
				ok = look.groups ~= nil and look.groups[s] == op
			end
			if ok then
				local size = V3.new(pc.size[1], pc.size[2], pc.size[3]) * scale
				local at = cf * CFr.new(pc.pos[1] * scale, pc.pos[2] * scale, pc.pos[3] * scale)
				local color = (pc.slot and look.colors and look.colors[pc.slot]) or pc.color
				if tint and pc.skin then color = if pc.slot and tint[pc.slot] then tint[pc.slot] else pc.color end
				local p
				if pc.shape == "Ball" then p = self:ball(at, size, pc.mat, color, { collide = false })
				else
					p = self:box(at, size, pc.mat, color, { collide = false })
					if pc.shape == "Cylinder" then
						local cm = I.new("CylinderMesh")
						cm.Parent = p
					end
				end
				p.Name = pc.id
				if pc.refl then p.Reflectance = pc.refl end
				if pc.trans then p.Transparency = pc.trans end
				if pc.shadow == false or size.Magnitude < 0.8 then p.CastShadow = false end
				p:SetAttribute("Mesh", name .. "__" .. pc.id)
				if pc.skin then p:SetAttribute("Skin", pc.skin) end -- a photo sheet of its own (Shared/MaterialSet.skins)
				p:AddTag("MeshSwap")
			end
		end
	end)
end
return Kit
