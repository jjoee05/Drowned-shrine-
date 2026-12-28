-- lune run tools/bench_surfaces [size] then python3 tools/bench_surfaces.py : the game's own surface maps (Shared/SurfaceGen) as ordinary pictures, assets/surfaces/surf_<kind>_<c|n|r>.png,
-- so that Roblox needs no "Mesh / Image APIs" switch to show them. Owner: bench. The deploy uploads that folder.
local fs, process = require("@lune/fs"), require("@lune/process")
local Gen = require("../src/shared/SurfaceGen")
local n = tonumber(process.args[1]) or 1024
fs.writeDir("build/surf")
local meta = { tostring(n) }
for _, k in Gen.kinds do
	local m = Gen.make(k, n)
	for key, b in { c = m.color, n = m.normal, r = m.rough } do fs.writeFile(`build/surf/{k}_{key}.rgba`, buffer.tostring(b)) end
	table.insert(meta, `{k} {m.metal}`)
end
fs.writeFile("build/surf/meta.txt", table.concat(meta, "\n"))
