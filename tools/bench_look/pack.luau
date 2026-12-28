-- lune run tools/bench_look/pack <images.json> <meshes.json> <out.rbxm> : the scene as a Roblox model whose pieces wear SurfaceAppearances made of uploaded pictures. Owner: bench.
local fs, serde, R, process = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox"), require("@lune/process")
local a = process.args
local img, mesh, scene = serde.decode("json", fs.readFile(a[1])), serde.decode("json", fs.readFile(a[2])), serde.decode("json", fs.readFile("tools/bench_look/scene.json"))
local kindOf = { Wood = "wood", WoodPlanks = "wood", Brick = "brick", Concrete = "brick", Slate = "brick", Leather = "leather", Metal = "brass", Foil = "brass", CorrodedMetal = "iron" }
local root = R.Instance.new("Model")
root.Name = "BenchLook"
local function surface(kind, color)
	local s = R.Instance.new("SurfaceAppearance")
	s.Name = kind
	for prop, f in { ColorMap = "c", NormalMap = "n", RoughnessMap = "r", MetalnessMap = "m" } do
		local id = img[`surf_{kind}_{f}`]
		if id then s[prop] = R.Content and typeof(id) == "Content" and id or `rbxassetid://{id}` end
	end
	if color then s.Color = R.Color3.new(math.min(1, color.R * 1.3), math.min(1, color.G * 1.3), math.min(1, color.B * 1.3)) end
	return s
end
local n, miss = 0, 0
for _, e in scene do
	local q = mesh[e.k]
	if q then
		local p = R.Instance.new("MeshPart")
		p.Name = e.k
		p.MeshId = q.id
		p.InitialSize = R.Vector3.new(q.x, q.y, q.z)
		p.Size = R.Vector3.new(table.unpack(e.s))
		p.CFrame = R.CFrame.new(table.unpack(e.cf))
		p.Color = R.Color3.new(table.unpack(e.c))
		p.Material = R.Enum.Material[e.m]
		p.Anchored = true
		local kind = kindOf[e.m]
		if kind then surface(kind, p.Color).Parent = p end
		p.Parent = root
		n += 1
	else miss += 1 end
end
local shelf = R.Instance.new("Folder")
shelf.Name = "Surfaces"
for _, k in { "wood", "brick", "leather", "brass", "iron" } do surface(k).Parent = shelf end
shelf.Parent = root
fs.writeFile(a[3], R.serializeModel({ root }))
print("packed", n, "missing", miss)
