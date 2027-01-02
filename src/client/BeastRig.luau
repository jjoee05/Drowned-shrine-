--!nonstrict
-- (also the player's own hands, people/hands.py: hand_right, hand_left, worn by client/CraftStage)
-- The animals with real bodies (beasts/*.py → ReplicatedStorage.People.<name>): one skin on one skeleton, coat and all, colours painted on. Same calls as Shared/Rig, so client/Anim/<name> moves them. Owner: creatures chat.
--   BeastRig.new(name, look, parent) → a rig, or nil while that body is not loaded       BeastRig.made(name) → is there such a body at all
--   BeastRig.start()   the animals that only stood about in the maps (Prop_cat_sit, Prop_crow, Prop_rat) come to life
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Models = require(Shared.gen.Models)
local IDS = require(Shared.gen.AssetIds).people or {}
local Beast = setmetatable({}, { __index = Rig })
Beast.__index = Beast
local ANIMALS = { cat = true, owl = true, crow = true, rat = true, dragon = true, unicorn = true, phoenix = true, troll = true, serpent = true, bark_wight = true, walking_tree = true, hand_right = true, hand_left = true }
local HALF = CFrame.Angles(0, math.pi, 0) -- the importer turns the whole model round
local LOOK = { Hair = { "Fabric", 0 }, Feather = { "Fabric", 0 }, Skin = { "SmoothPlastic", 0 }, Scale = { "SmoothPlastic", 0.02 }, Horn = { "SmoothPlastic", 0.02 }, Web = { "Leather", 0 }, Glow = { "Neon", 0 }, Bark = { "Wood", 0 }, Eyes = { "Glass", 0.12 } }
local THIN = { whisker = true, hair = true, coat = true, down = true, face = true, scales = true, moss = true, flakes = true, leaves = true, coverts = true, lids = true }
local Cloth = require(script.Parent.PeopleCloth)
local GRAIN = { phoenix = { { "reborn_coat%d*_", "Hair" }, { "reborn_quills%d*_", "Hair" }, { "reborn_coverts%d*_", "Hair" } }, unicorn = { { "^hair%d*_", "Hair" } }, owl = { { "^coat%d*_", "Hair" }, { "^coverts%d*_", "Hair" }, { "^quills%d*_", "Hair" } }, walking_tree = { { "^bark%d*_", "Hair" }, { "^plates%d*_", "Hair" } }, bark_wight = { { "^wood%d*_", "Hair" }, { "^flakes%d*_", "Hair" } }, troll = { { "^hide%d*_", "Leather" }, { "^hair%d*_", "Hair" }, { "^cloth%d*_", "Linen" } }, serpent = { { "^scales%d*_", "Leather" }, { "^belly%d*_", "Leather" } }, dragon = { { "^scales%d*_", "Leather" }, { "^face%d*_", "Leather" } } }
local GROUP = { wound = "plate", form = "reborn", hold = "cup", hurt = "off", seam = "off" } -- how they come when Look says nothing
local defs = {}
local function def(name, tpl)
	if defs[name] then return defs[name] end
	local base = tpl:FindFirstChild("RootPart", true)
	local first = base and base:FindFirstChildWhichIsA("Bone")
	if not first then return nil end
	local d = { bones = {}, order = {}, pieces = {}, height = 1 }
	local function walk(b, parent)
		local off = if parent then b.Position else Vector3.zero
		d.bones[b.Name] = { name = b.Name, parent = parent, pos = (if parent then d.bones[parent].pos else Vector3.zero) + off, off = CFrame.new(off) }
		table.insert(d.order, b.Name)
		for _, c in b:GetChildren() do if c:IsA("Bone") then walk(c, b.Name) end end
	end
	walk(first, nil)
	defs[name] = d
	return d
end
function Beast.made(name) return ANIMALS[name] == true and IDS[name] ~= nil end
function Beast.new(name, look, parent)
	if not ANIMALS[name] then return nil end
	local folder = RS:FindFirstChild("People")
	local kindOf = look and look.groups and look.groups.type -- a dragon of another colour is a body of its own: dragon_pale
	local tpl = folder and ((kindOf and folder:FindFirstChild(name .. "_" .. kindOf)) or folder:FindFirstChild(name))
	local d = tpl and def(name, tpl)
	if not d then return nil end
	look = look or {}
	local self = setmetatable({ name = name, d = d, look = look, scale = look.scale or 1, pose = {}, world = {}, mem = {}, items = {}, root = CFrame.identity, _parts = {}, _cfs = {}, skin = {}, bones = {} }, Beast)
	self.model = Instance.new("Model")
	self.model.Name = name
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
	for piece, part in self.skin do
		local kind = string.match(piece, "_(%a+)$") or "Skin"
		local q = LOOK[kind] or LOOK.Skin
		part.Material, part.Reflectance = (Enum.Material :: any)[q[1]], q[2]
		part.Color = Color3.new(1, 1, 1)
		-- what lies close on the skin throws the same shadow as the skin under it, and hanging hair is most of a unicorn: only skin, wings, horns and claws are drawn again for every lamp
		part.CastShadow = kind ~= "Eyes" and kind ~= "Glow" and not (THIN[string.match((string.gsub(piece, "^%a+%-%a+_", "")), "^%a+") or ""] and not string.find(piece, "^face%d*_Scale"))
		for _, g in GRAIN[name] or {} do -- strands along every lock of mane and tail and every feather, hide on every scale; only near the eye
			if string.find(piece, g[1]) then pcall(Cloth.dress, part, g[2]) end
		end
		if kind == "Web" and string.match(piece, "^web%d*_") then part.Transparency = 0.16 end -- wing and fin: skin so thin that the moon comes through it
		if kind == "Hair" or kind == "Feather" or kind == "Web" or kind == "Glow" then part.DoubleSided = true end
	end
	local given = look.groups or {}
	for piece in self.skin do -- until told otherwise, the first of each group
		local g, v = string.match(piece, "^(%a+)%-(%a+)")
		if g then self:showGroup(g, given[g] or GROUP[g] or v) end
	end
	self.model.Parent = parent
	return self
end
function Beast:_rebuild() end -- nothing to change: one body
function Beast:setColor(slot, c) -- only what glows changes: pieces <slot>_Glow
	for piece, part in self.skin do
		local own = string.gsub(piece, "^%a+%-%a+_", "")
		if string.match(own, "^(.-)%d*_Glow$") == slot then part.Color = c end
	end
end
function Beast:showGroup(group, value) -- pieces <group>-<value>_Kind: only the one that is asked for is seen
	self.look.groups = self.look.groups or {}
	self.look.groups[group] = value
	for piece, part in self.skin do
		local g, v = string.match(piece, "^(%a+)%-(%a+)")
		if g == group then part.Transparency = if v == value then 0 else 1 end
	end
end
function Beast:apply(root)
	self:solve(root)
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
-- ── the ones the maps put down as still models ──
local STILL = { Prop_cat_sit = { "cat", "sit" }, Prop_crow = { "crow", "idle" }, Prop_rat = { "rat", "idle" } }
local alive, home = {}, nil
-- in the lane and the shops a model goes by the name of its twin in real materials (Prop_town_is_cat_sit, world/lib/ground): without this every cat, crow and rat of the town stayed a statue, and the shop's cat one twice her size (front, 2 Jan)
function Beast.still(name: string) return STILL[(string.gsub(name, "^Prop_town_is_", "Prop_"))] end
local function wake(prop)
	local q = Beast.still(prop.Name)
	if not q or not Beast.made(q[1]) then return end
	local people = RS:WaitForChild("People", 60)
	if not people or not people:WaitForChild(q[1], 120) or not prop:IsDescendantOf(workspace) then return end
	-- where it stood: any of its pieces knows its own place in the old model
	local at, scale
	for _, pc in (Models[string.sub(prop.Name, 6)] or { pieces = {} }).pieces do
		local p = prop:FindFirstChild(pc.id)
		if p and p:IsA("BasePart") then
			scale = p.Size.X / pc.size[1]
			at = p.CFrame * CFrame.new(Vector3.new(pc.pos[1], pc.pos[2], pc.pos[3]) * -scale)
			break
		end
	end
	local rig = at and Beast.new(q[1], {}, home)
	if not rig then return end
	for _, p in prop:GetDescendants() do if p:IsA("BasePart") then p.Transparency, p.CastShadow = 1, false end end
	local ok, fn = pcall(require, script.Parent.Anim:FindFirstChild(q[1]))
	alive[prop] = { rig = rig, at = at, fn = if ok then fn else nil, s = { anim = q[2], animT = 0, speed = 0, tells = {}, seed = math.random(1, 1000), attr = function() return nil end } }
	rig:apply(at)
end
function Beast.start()
	home = Instance.new("Folder")
	home.Name = "Critters"
	home.Parent = workspace
	workspace.DescendantAdded:Connect(function(x) if Beast.still(x.Name) then task.delay(0.5, wake, x) end end)
	for _, x in workspace:GetDescendants() do if Beast.still(x.Name) then task.spawn(wake, x) end end
	local n = 0
	RunService:BindToRenderStep("Critters", Enum.RenderPriority.Camera.Value + 6, function(dt)
		local eye = workspace.CurrentCamera.CFrame.Position
		local now = workspace:GetServerTimeNow()
		n += 1
		for prop, e in alive do
			if not prop:IsDescendantOf(workspace) then
				e.rig:destroy()
				alive[prop] = nil
				continue
			end
			e.wait = (e.wait or 0) + dt
			local far = (e.at.Position - eye).Magnitude
			if far > 45 and n % (if far > 90 then 20 else 4) ~= 0 then continue end
			local s = e.s
			s.root, s.animT = e.at, s.animT + e.wait
			s.lookAt = if far < 11 then eye else nil -- it has noticed you
			if e.fn then
				local ok, err = pcall(e.fn, e.rig, s, now, math.min(e.wait, 0.2))
				if not ok and not e.warned then
					e.warned = true
					warn("[Beast] " .. e.rig.name .. ": " .. tostring(err))
				end
			end
			e.wait = 0
			e.rig:apply(e.at * (e.rig.mem.rootOffset or CFrame.identity))
		end
	end)
end
return Beast
