--!nonstrict
-- A real, skinned person (people/crowd.py + pack.py → ReplicatedStorage.People.<id>; their cloth and skin are the shared SurfaceAppearances in People.Pages, see PeopleBook) that wears the old rig's clothes: same bone names, same poses, so every anim in client/Anim plays on it. Owner: people.
--   SkinRig.new(person, look, parent, meshes) → a Rig, or nil when that person is not loaded
--   rig.skin = { Skin, Cloth, Hair = MeshPart }     what the old model still lends: puffs of breath, scorched prints, moths and things in the hand
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Smile = require(Shared.FolkSmile)
local Cloth = require(script.Parent.PeopleCloth)
local SkinRig = setmetatable({}, { __index = Rig })
SkinRig.__index = SkinRig
local CF, PI = CFrame.new, math.pi
local ID = CFrame.identity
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
	if look.groups and look.groups.extra ~= "none" and look.groups.extra ~= "staffL" then -- a made body carries no staff, cane or basket: its hands are free, not closed round nothing
		look = table.clone(look)
		look.groups = table.clone(look.groups)
		look.groups.extra = "none"
	end
	local self = setmetatable({ name = "customer", person = person, corners = Smile.done(person), d = d, look = look, scale = 1, pose = {}, world = {}, mem = {}, items = {}, meshes = meshes, root = CFrame.identity, _parts = {}, _cfs = {}, skin = {}, bones = {} }, SkinRig)
	self.model = Instance.new("Model")
	self.model.Name = person
	self.tpl, self.sets = tpl, {}
	self:wear("near")
	self:_rebuild()
	self.model.Parent = parent
	return self
end
-- TWO BODIES OF ONE PERSON (front, 2 Jan): People.<id> has 50,000 triangles, People.<id>_far (people/far.py, craft) 9,000 with the same bones and the same names of pieces. Only one of them hangs in the world at a time.
-- range(dist) → true when he has just changed: whoever painted the pieces (FaceLight, RankClasp) paints again. No far body up there: everything stays as it was.
SkinRig.NEAR, SkinRig.FAR = 20, 23 -- studs; between the two he stays as he is, so nobody flickers on the line
local function put(self, tpl)
	self.skin, self.bones, self.base = {}, {}, nil
	local d = self.d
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
		if x:IsA("Bone") then table.insert(self.bones, { b = x, name = x.Name, parent = if x.Parent:IsA("Bone") then x.Parent.Name else nil, rest = x.CFrame, small = SkinRig.small(x.Name) }) end
	end
	table.sort(self.bones, function(a, b) return (table.find(d.order, a.name) or 0) < (table.find(d.order, b.name) or 0) end)
	self:tint()
	return { body = body, skin = self.skin, bones = self.bones, base = self.base }
end
function SkinRig:wear(which: string): boolean
	local s = self.sets[which]
	if not s then
		local tpl = self.tpl
		if which == "far" then
			local folder = RS:FindFirstChild("People")
			tpl = folder and folder:FindFirstChild(self.person .. "_far")
			if not tpl or not tpl:FindFirstChild("RootPart", true) then return false end
		end
		s = put(self, tpl)
		self.sets[which] = s
	end
	if self.body and self.body ~= s.body then self.body.Parent = nil end
	self.body, self.skin, self.bones, self.base = s.body, s.skin, s.bones, s.base
	self.isFar, self.key = which == "far", nil
	s.body.Parent = self.model
	return true
end
function SkinRig:range(dist: number): boolean
	local far = dist > (if self.isFar then SkinRig.NEAR else SkinRig.FAR)
	if far == (self.isFar == true) then return false end
	return self:wear(if far then "far" else "near")
end
function SkinRig:destroy()
	for _, s in self.sets or {} do s.body:Destroy() end
	self.sets = {}
	Rig.destroy(self)
end
-- Every piece brings its colours painted on its own corners (people/plain.py: no pictures leave the workshop); its name says what it is made of: suit_Tweed, head2_Skin, hair_Hair. The weave itself is laid over by client/PeopleCloth
function SkinRig:tint()
	for name, part in self.skin do
		local kind = string.match(name, "_(%a+)$") or "SmoothPlastic"
		local ok, m = pcall(function() return (Enum.Material :: any)[Cloth.base[kind] or kind] end)
		part.Material = if ok then m else Enum.Material.SmoothPlastic -- Skin, Hair and Eyes
		if self.scale == 1 then Cloth.dress(part, kind) end
		part.Color = Color3.new(1, 1, 1)
		part.Reflectance = if kind == "Eyes" then 0.06 else 0 -- wet
		if kind == "Hair" or string.find(name, "^cloak") or string.find(name, "^apron") or string.find(name, "^shawl") or string.find(name, "^skirt") or string.find(name, "^hat") or string.find(name, "^lining") or string.find(name, "^bib") or string.find(name, "^tunic") then pcall(function() part.DoubleSided = true end) end -- cloth and hair have two sides
	end
	self:shadow(true)
end
local FLAT = { brow = true, button = true, clasp = true, band = true, eyes = true, fringe = true, tie = true, tash = true, locks = true, sash = true, edge = true, hem = true, belt = true, buckle = true, placket = true }
function SkinRig:shadow(on) for n, p in self.skin do p.CastShadow = on and not FLAT[string.match(n, "^%a+")] end end
-- NEAR AND FAR (31 Dec, client/Speed): a person is 47,000 triangles, a third of them hair, fingers and brows nobody can see across the lane, and every shadow drew them all again.
-- near = within arm's reach and a bit: every piece throws its shadow. Further off the clothes and the hat do it. fine = fingers, single hairs, a face that moves. shade = throws a shadow at all
local BODY = { suit = true, robe = true, robetop = true, skirt = true, trousers = true, breeches = true, jumper = true, costume = true, waist = true, tunic = true, cloak = true, shawl = true, hat = true, boots = true, vboots = true, ladyboots = true, dungaree = true, bodice = true, sleeve = true, coat = true, wool = true }
local TINY = { browhair = true, button = true, locks = true, cuffr = true, cuffl = true, tape = true, fringe = true, placket = true, buckle = true, edge = true }
local FACE = { Jaw = true, EyeR = true, EyeL = true, LidR = true, LidL = true, BrowR = true, BrowL = true, MouthR = true, MouthL = true, CheekR = true, CheekL = true }
function SkinRig.small(n: string): boolean return FACE[n] == true or string.find(n, "^Thumb") ~= nil or string.find(n, "^Index") ~= nil or string.find(n, "^Middle") ~= nil or string.find(n, "^Ring") ~= nil or string.find(n, "^Pinky") ~= nil end
function SkinRig:detail(near: boolean, fine: boolean, shade: boolean)
	local key = (if near then 4 else 0) + (if fine then 2 else 0) + (if shade then 1 else 0)
	if self.key == key then return end
	self.key = key
	local hat = false
	for n in self.skin do if string.find(n, "^hat") then hat = true end end
	for n, p in self.skin do
		local w = string.match(n, "^%a+")
		p.CastShadow = shade and (if near then not FLAT[w] and not TINY[w] else BODY[w] == true or (not hat and (w == "hair" or n == "head2_Skin")))
		if TINY[w] then p.LocalTransparencyModifier = if fine then 0 else 1 end
	end
	self.coarse = not fine or self.isFar == true
end
function SkinRig:apply(root)
	Rig.apply(self, root)
	local base = root * HALF
	self.base.CFrame = base
	local coarse = self.coarse
	for _, q in self.bones do
		if coarse and q.small then continue end
		-- where a bone is in the world, seen from its parent at rest, is always (rest⁻¹ · off) · pose: the first half never changes, so it is worked out once. And a bone that has not moved is not touched: most fingers, most of the time (front, 2 Jan)
		local k = q.k
		if not k then
			local d = self.d.bones[q.name]
			if not d then continue end
			local off = if self.scale ~= 1 then CF(d.off.Position * self.scale) else d.off
			k = (if q.parent then q.rest else HALF * q.rest):Inverse() * off
			q.k = k
		end
		local p = self.pose[q.name] or ID
		if p ~= q.p then
			q.p = p
			q.b.Transform = k * p
		end
	end
end
return SkinRig
