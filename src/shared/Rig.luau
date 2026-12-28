--!nonstrict
-- Client-drawn characters made of rigid mesh pieces on a bone tree. Pure CFrame maths + parts. Owner: lead.
local Models = require("./gen/Models")
for name, d in require("./PeopleRigs") do Models[name] = Models[name] or d end -- skinned people: bones only, no pieces
local Rig = {}
Rig.__index = Rig
local ID = CFrame.identity
local cache = {}
local function def(name)
	if cache[name] then return cache[name] end
	local m = Models[name]
	if not m then return nil end
	local d = { bones = {}, order = {}, pieces = m.pieces, height = m.height }
	for i, b in m.bones do
		local pos = Vector3.new(b[3], b[4], b[5])
		local par = b[2] and d.bones[b[2]]
		d.bones[b[1]] = { name = b[1], parent = b[2], pos = pos, off = CFrame.new(par and (pos - par.pos) or pos) }
		d.order[i] = b[1]
	end
	cache[name] = d
	return d
end
Rig.def = def
function Rig.exists(name) return Models[name] ~= nil end
local function hex(s) return Color3.fromHex(s) end
-- one piece as a part. meshes = folder of MeshPart templates (names use "__" for "/"), may be nil
function Rig.makePart(model, pc, color, scale, meshes)
	local size = Vector3.new(pc.size[1], pc.size[2], pc.size[3]) * scale
	local tpl = meshes and meshes:FindFirstChild(model .. "__" .. pc.id)
	local p
	if tpl then
		p = tpl:Clone()
		p.TextureID = ""
	elseif pc.shape == "Ball" then
		p = Instance.new("Part")
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
	else
		p = Instance.new("Part")
		if pc.shape == "Cylinder" then
			local sm = Instance.new("CylinderMesh") -- upright cylinder that fills the box
			sm.Parent = p
		end
	end
	p.Name = pc.id
	p.Size = size
	p.Material = Enum.Material[pc.mat or "SmoothPlastic"]
	p.Color = color
	p.Reflectance = pc.refl or 0
	p.Transparency = pc.trans or 0
	p.CastShadow = pc.shadow ~= false
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	if pc.skin then p:SetAttribute("Skin", pc.skin) end -- a photograph of its own (client/RealSurfaces)
	return p
end
-- look = {groups={slot=option}, colors={slot="#hex"|Color3}, scale=n}
function Rig.new(name, look, parent, meshes)
	local d = def(name)
	if not d then return nil end
	look = look or {}
	local self = setmetatable({ name = name, d = d, look = look, scale = look.scale or 1, pose = {}, world = {}, mem = {}, items = {}, meshes = meshes, root = ID, _parts = {}, _cfs = {} }, Rig)
	self.model = Instance.new("Model")
	self.model.Name = name
	self:_rebuild()
	self.model.Parent = parent
	return self
end
function Rig:_visible(pc)
	if not pc.group then return true end
	local slot, opt = string.match(pc.group, "^(.-):(.+)$")
	return self.look.groups ~= nil and self.look.groups[slot] == opt
end
function Rig:_color(pc)
	local c = pc.slot and self.look.colors and self.look.colors[pc.slot]
	if typeof(c) == "Color3" then return c end
	local base = hex(c or pc.color)
	if pc.tint and c then -- slight per-piece shade so that one slot is not one flat colour
		return Color3.new(math.clamp(base.R * pc.tint, 0, 1), math.clamp(base.G * pc.tint, 0, 1), math.clamp(base.B * pc.tint, 0, 1))
	end
	return base
end
function Rig:_rebuild()
	for _, it in self.items do it.part:Destroy() end
	self.items = {}
	for _, pc in self.d.pieces do
		if self:_visible(pc) then
			local part = Rig.makePart(self.name, pc, self:_color(pc), self.scale, self.meshes)
			local b = self.d.bones[pc.bone]
			local rel = (Vector3.new(pc.pos[1], pc.pos[2], pc.pos[3]) - b.pos) * self.scale
			table.insert(self.items, { part = part, bone = pc.bone, off = CFrame.new(rel), pc = pc })
			part.Parent = self.model
		end
	end
	self._parts = table.create(#self.items)
	for i, it in self.items do self._parts[i] = it.part end
end
function Rig:showGroup(slot, opt)
	self.look.groups = self.look.groups or {}
	if self.look.groups[slot] ~= opt then
		self.look.groups[slot] = opt
		self:_rebuild()
	end
end
function Rig:setColor(slot, c)
	self.look.colors = self.look.colors or {}
	self.look.colors[slot] = c
	for _, it in self.items do
		if it.pc.slot == slot then it.part.Color = self:_color(it.pc) end
	end
end
function Rig:pieces(slotOrId)
	local r = {}
	for _, it in self.items do
		if it.pc.slot == slotOrId or it.pc.id == slotOrId or it.bone == slotOrId then table.insert(r, it.part) end
	end
	return r
end
function Rig:blend(bone, target, alpha)
	self.pose[bone] = (self.pose[bone] or ID):Lerp(target, math.clamp(alpha, 0, 1))
end
-- computes bone world CFrames. root = CFrame at the feet
function Rig:solve(root)
	self.root = root
	local w, s = self.world, self.scale
	for _, n in self.d.order do
		local b = self.d.bones[n]
		local off = b.off
		if s ~= 1 then off = CFrame.new(off.Position * s) end
		local base = (b.parent and w[b.parent] or root) * off
		local p = self.pose[n]
		w[n] = p and base * p or base
	end
end
function Rig:apply(root)
	self:solve(root)
	local cfs = self._cfs
	for i, it in self.items do cfs[i] = self.world[it.bone] * it.off end
	for i = #self.items + 1, #cfs do cfs[i] = nil end
	workspace:BulkMoveTo(self._parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Rig:boneCF(name) return self.world[name] end
function Rig:destroy() self.model:Destroy() end
return Rig
