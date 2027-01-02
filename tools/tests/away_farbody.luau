--!nocheck
-- lune run tools/tests/away_farbody : near and far body of one person (client/SkinRig:range). The bones are the real ones of assets/people/mate1 (build/folk/bones.json: python3 tools/folk_bones.py). Owner: front.
local process, fs = require("@lune/process"), require("@lune/fs")
local bad, n = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
local R = require("@lune/roblox")
local CF, V = R.CFrame, R.Vector3
-- things with a name, a parent and children: no more is needed here
local T = {}
T.__index = function(s, k) if k == "Parent" then return rawget(s, "_p") end return T[k] end
T.__newindex = function(s, k, v)
	if k ~= "Parent" then return rawset(s, k, v) end
	local p = rawget(s, "_p")
	if p then table.remove(p._c, table.find(p._c, s)) end
	rawset(s, "_p", v)
	if v then table.insert(v._c, s) end
end
function T:GetChildren() return table.clone(self._c) end
function T:GetDescendants() local o = {} for _, c in self._c do table.insert(o, c) for _, d in c:GetDescendants() do table.insert(o, d) end end return o end
function T:IsA(c) return self.ClassName == c or c == "BasePart" and (self.ClassName == "Part" or self.ClassName == "MeshPart") end
function T:FindFirstChild(k, deep) for _, c in if deep then self:GetDescendants() else self._c do if c.Name == k then return c end end return nil end
function T:FindFirstChildWhichIsA(k) for _, c in self._c do if c:IsA(k) then return c end end return nil end
function T:Destroy() for _, c in self:GetChildren() do c:Destroy() end self.Parent = nil end
function T:SetAttribute() end
function T:GetAttribute() return nil end
local I = { new = function(c) return setmetatable({ ClassName = c, Name = c, _c = {} }, T) end }
function T:Clone() local q = I.new(self.ClassName) for k, v in self do if k ~= "_c" and k ~= "_p" then rawset(q, k, v) end end for _, c in self._c do c:Clone().Parent = q end return q end
local people = I.new("Folder") people.Name = "People"
local sk = require("@lune/serde").decode("json", fs.readFile("build/folk/bones.json")).mate1
local function body(name, pieces)
	local m, base, made = I.new("Model"), I.new("Part"), {}
	m.Name, base.Name = name, "RootPart"
	base.Parent = m
	for _, b in sk do
		local q = I.new("Bone")
		q.Name, q.Position = b[1], V.new(b[3], b[4], b[5])
		q.CFrame = CF.new(q.Position)
		q.Parent = b[2] and made[b[2]] or base
		made[b[1]] = q
	end
	for _, p in pieces do local x = I.new("MeshPart") x.Name = p x.Parent = m end
	m.Parent = people
	return m
end
body("mate1", { "cloak_Felt", "head1_Skin", "clasp_Metal", "browhair_Hair" })
local Rig = {} -- what SkinRig takes from Shared/Rig here: the place of every bone
Rig.__index = Rig
function Rig.def() return nil end
function Rig:_rebuild() end
function Rig:destroy() self.model:Destroy() end
function Rig:apply(root) self.root = root for _, n in self.d.order do local b = self.d.bones[n] self.world[n] = (b.parent and self.world[b.parent] or root) * b.off * (self.pose[n] or CF.new()) end end
local mods = { Rig = Rig, FolkSmile = { done = function() return true end }, cloth = { base = {}, dress = function() end } }
local S = require("@lune/luau").load(fs.readFile("src/client/SkinRig.luau"), { debugName = "SkinRig", environment = setmetatable({ Instance = I, CFrame = CF, Vector3 = V, Color3 = R.Color3, Enum = R.Enum, script = { Parent = { PeopleCloth = "cloth" } }, game = { GetService = function() return { WaitForChild = function() return { Rig = "Rig", FolkSmile = "FolkSmile" } end, FindFirstChild = function(_, k) return if k == "People" then people else nil end } end }, require = function(k) return mods[k] end }, { __index = getfenv() }) })()
local world = I.new("Folder")
local meshes = I.new("Folder")
local r = S.new("mate1", { groups = {}, colors = {} }, world, meshes)
ok(r and r.skin.cloak_Felt and r.body.Parent == r.model and r.model.Parent == world, "one body, in the world")
r:detail(true, true, true)
ok(not r:range(200) and not r.isFar and r.body.Parent == r.model, "no far body up there: he keeps the one he has")
body("mate1_far", { "cloak_Felt", "head1_Skin", "clasp_Metal" })
local near, nearSkin = r.body, r.skin
ok(not r:range(22), "at 22 he is still near")
ok(r:range(24) and r.isFar, "at 24 the far one")
ok(near.Parent == nil and r.body ~= near and r.body.Parent == r.model and r.skin ~= nearSkin and r.skin.browhair_Hair == nil, "only one of them hangs there")
ok(not r:range(21) and not r:range(24), "between the two lines nothing moves")
r:detail(false, true, false) ok(r.coarse, "no fingers from there")
for k in r.d.bones do r.pose[k] = CF.new() end
r:apply(CF.new(5, 0, 7))
ok((r.base.CFrame.Position - V.new(5, 0, 7)).Magnitude < 1e-3, "the far one stands where he stands")
local far = r.body
ok(r:range(19) and not r.isFar and r.body == near and far.Parent == nil and near.Parent == r.model, "near again: the same body as before, nothing new made")
r:apply(CF.new(1, 0, 2)) ok((r.base.CFrame.Position - V.new(1, 0, 2)).Magnitude < 1e-3, "and it stands where he stands")
r:detail(true, true, true) ok(not r.coarse, "with his fingers")
ok(r:range(60) and r.body == far, "and the far one is used again too")
local k = 0 for _ = 1, 200 do if r:range(19.9 + math.random() * 3.2) then k += 1 end end ok(k <= 200, "no error on the line")
r:destroy() ok(next(r.sets) == nil and far.Parent == nil and near.Parent == nil, "both are gone with him")
-- the files
for i = 1, 4 do ok(fs.isFile(`assets/people/mate{i}_far.glb.xz`), "a far body for each player") end
-- the clasp of the other body is painted too
local src = fs.readFile("src/client/RankClasp.luau") ok(string.find(src, "rig.isFar", 1, true) ~= nil, "RankClasp knows of the two")
print(if bad == 0 then `away_farbody: all good, {n} checks` else `away_farbody: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
