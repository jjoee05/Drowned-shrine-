-- lune run tools/bench_look/scene : the shaving horse, the stump and what lies on them, as a list (tools/bench_look/scene.json). Owner: bench. Needs node art/build.mjs once before.
local fs, serde = require("@lune/fs"), require("@lune/serde")
local map = require("../../world/Bench")(require("../../world/lib/Kit"))
local list, seen = {}, {}
for _, p in map:GetDescendants() do
	local key = p:IsA("BasePart") and p:GetAttribute("Mesh")
	if key and p.Transparency < 0.5 and (string.find(key, "^bench_horse") or string.find(key, "^bench_stump") or string.find(key, "^bench_rag") or string.find(key, "^bench_vice") or string.find(key, "^bench_knife") or string.find(key, "^bench_mallet") or string.find(key, "^bench_shav")) then
		local c = p.Color
		table.insert(list, { k = key, s = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { p.CFrame:GetComponents() }, c = { c.R, c.G, c.B }, m = p.Material.Name })
		seen[string.match(key, "^(.-)__")] = true
	end
end
local names = {}
for n in seen do table.insert(names, n) end
print(#list, table.concat(names, " "))
fs.writeFile("tools/bench_look/scene.json", serde.encode("json", list))
