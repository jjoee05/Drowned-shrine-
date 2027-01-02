--!nocheck
-- lune run tools/kind_hold s,t,u [names] → build/film/kinds.json : each of these wands in the player's own hand (Shared/WandTricks, the same grip as in the game), at rest and as a spell leaves it. Then node tools/kind_view.mjs --scene build/film/kinds.json --out x.jpg. Owner: wands.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local Tricks, Items = load("WandTricks"), load("Items")
local function flat(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1e5) / 1e5 end return t end
local out, later = {}, {}
for _, letters in string.split(process.args[1], ",") do
	local name = "wand_" .. letters .. "_fine"
	local kind
	for _, q in Items.patterns do if q.model == "wand_" .. letters then kind = q end end
	local w = Tricks.new(name)
	assert(w, name .. ": run tools/hands_grip.mjs")
	while not w:prepare() do end
	for i, off in { false, { x = -0.42, y = 0.34, z = -0.62, rx = -34, ry = 12, rz = -14, lx = 0, ly = 0, lz = 0 } } do
		local o = w:pose(off or nil)
		local p = {}
		for k, c in o.pose do p[k] = flat(c) end
		local core = Items.materials[kind.home.core]
		table.insert(if i == 1 then out else later, { model = name, root = flat(o.root), pose = p, wand = flat(o.wand), title = kind.name .. (if i == 1 then ", in the hand" else ", casting"), glow = if i == 2 then 1.6 else nil, color = if kind.home.core == "none" then "#ffc98a" else core.color })
	end
end
for _, q in later do table.insert(out, q) end
if not fs.isDir("build/film") then fs.writeDir("build/film") end
fs.writeFile("build/film/kinds.json", serde.encode("json", out))
print(#out .. " pictures to draw")
