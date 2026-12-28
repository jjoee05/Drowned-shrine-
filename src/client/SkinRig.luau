--!nonstrict
-- A real, skinned person (people/crowd.py + pack.py → ReplicatedStorage.People.<id>; their cloth and skin are the shared SurfaceAppearances in People.Pages, see PeopleBook) that wears the old rig's clothes: same bone names, same poses, so every anim in client/Anim plays on it. Owner: people.
--   SkinRig.new(person, look, parent, meshes) → a Rig, or nil when that person is not loaded
--   rig.skin = { Skin, Cloth, Hair = MeshPart }     what the old model still lends: puffs of breath, scorched prints, moths and things in the hand
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Book = require(Shared.PeopleBook)
local SkinRig = setmetatable({}, { __index = Rig })
SkinRig.__index = SkinRig
local CF, PI = CFrame.new, math.pi
local HALF = CFrame.Angles(0, PI, 0) -- the importer turns the whole model round
local defs = {}
local function def(name, tpl)
	if defs[name] then return defs[name] end
	local base = tpl:FindFirstChild("RootPart", true)
	local first = base and base:FindFirstChildWhichIsA("Bone")
	if not first then return nil end
	local d = { bones = {}, order = {}, pieces = {}, height = 5.6 }
	local function walk(b, parent)
		d.bones[b.Name] = { name = b.Name, parent = parent, pos = Vector3.zero, off = CF(b.Position) }
		table.insert(d.order, b.Name)
		for _, c in b:GetChildren() do if c:IsA("Bone") then walk(c, b.Name) end end
	end
	walk(first, nil)
	d.bones[first.Name].off = CFrame.identity
	for n, b in d.bones do -- places in the resting body, for the pieces that hang on a bone
		local p, at = b, Vector3.zero
		while p do
			at += p.off.Position
			p = p.parent and d.bones[p.parent]
		end
		b.pos = at
	end
	local old = Rig.def("customer")
	if old then
		for _, n in old.order do
			local b = old.bones[n]
			if not d.bones[n] and (string.find(n, "^Puff") or string.find(n, "^Print") or string.find(n, "^Moth") or string.find(n, "^Grip")) then
				local par = d.bones[b.parent] and b.parent or "Chest"
				d.bones[n] = { name = n, parent = par, pos = d.bones[par].pos + (if old.bones[par] then b.pos - old.bones[par].pos else Vector3.zero), off = CF(if old.bones[par] then b.pos - old.bones[par].pos else Vector3.zero) }
				table.insert(d.order, n)
			end
		end
		for _, pc in old.pieces do
			local b = d.bones[pc.bone]
			if b and pc.group and (string.find(pc.group, "^puff:") or string.find(pc.group, "^prints:") or string.find(pc.group, "^moth:") or string.find(pc.group, "^held:")) then
				local q = table.clone(pc) -- the piece keeps its place on the bone, the bone has moved
				local move = b.pos - old.bones[pc.bone].pos
				q.pos = { pc.pos[1] + move.X, pc.pos[2] + move.Y, pc.pos[3] + move.Z }
				table.insert(d.pieces, q)
			end
		end
	end
	defs[name] = d
	return d
end
function SkinRig.new(person, look, parent, meshes)
	local folder = RS:FindFirstChild("People")
	local tpl = folder and folder:FindFirstChild(person)
	local d = tpl and def(person, tpl)
	if not d then return nil end
	look = look or {}
	local self = setmetatable({ name = "customer", person = person, d = d, look = look, scale = 1, pose = {}, world = {}, mem = {}, items = {}, meshes = meshes, root = CFrame.identity, _parts = {}, _cfs = {}, skin = {}, bones = {} }, SkinRig)
	self.model = Instance.new("Model")
	self.model.Name = person
	local body = tpl:Clone()
	for _, x in body:GetDescendants() do
		if x.Name == "InitialPoses" or x:IsA("AnimationController") then x:Destroy() end
	end
	for _, x in body:GetDescendants() do
		if x:IsA("BasePart") then
			x.Anchored = x.Name == "RootPart"
			x.CanCollide, x.CanQuery, x.CanTouch, x.Massless = false, false, false, true
			if x:IsA("MeshPart") then self.skin[x.Name] = x else
				x.Transparency = 1
				self.base = x
			end
		end
	end
	if self.scale ~= 1 then body:ScaleTo(self.scale) end
	for _, x in self.base:GetDescendants() do
		if x:IsA("Bone") then table.insert(self.bones, { b = x, name = x.Name, parent = if x.Parent:IsA("Bone") then x.Parent.Name else nil, rest = x.CFrame }) end
	end
	table.sort(self.bones, function(a, b) return (table.find(d.order, a.name) or 0) < (table.find(d.order, b.name) or 0) end)
	body.Parent = self.model
	self:tint()
	self:_rebuild()
	self.model.Parent = parent
	return self
end
-- every piece takes its page of cloth, skin or hair from the shared ones, and its own colour on top
function SkinRig:tint()
	local book = Book[self.person]
	local pages = RS.People:FindFirstChild("Pages")
	for name, part in self.skin do
		local p = book and book.pieces[name]
		local sa = part:FindFirstChildWhichIsA("SurfaceAppearance")
		if p and not sa and pages then
			local page = pages:FindFirstChild(p[1])
			if page then
				sa = page:Clone()
				sa.Parent = part
			end
		end
		local hex = type(self.look.tint) == "table" and self.look.tint[name] or p and p[2]
		if sa and hex then pcall(function() sa.Color = Color3.fromHex(hex) end) end
		part.DoubleSided = name == "cloak" or name == "lining" or name == "hat" or name == "apron" or name == "shawl" or name == "skirt" -- cloth has two sides
		if name == "lash" or name == "brow" or name == "clasp" or name == "band" then part.CastShadow = false end
	end
end
function SkinRig:shadow(on) for n, p in self.skin do p.CastShadow = on and n ~= "lash" and n ~= "brow" and n ~= "clasp" and n ~= "band" end end
function SkinRig:apply(root)
	Rig.apply(self, root)
	local w = self.world
	local base = root * HALF
	self.base.CFrame = base
	for _, q in self.bones do
		local want = w[q.name]
		if want then
			local up = if q.parent then w[q.parent] else base
			q.b.Transform = (up * q.rest):Inverse() * want
		end
	end
end
return SkinRig
