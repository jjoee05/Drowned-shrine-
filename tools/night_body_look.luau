--!nocheck
-- lune run tools/night_body_look <creature> <anim> "x,y,z|tx,ty,tz" ... : the real body, and beside it the still model of the same name, in the glade's own light → build/maps/Area_glade<k>.json (render with tools/night_film.sh night_body_look …)
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, WANDS = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_wands")
local V3, CF = R.Vector3.new, R.CFrame.new
local a = process.args
local W = Mock.world({ map = "Area_glade", players = 1, seed = 3, wand = WANDS.oak, flags = {} })
local film = F.start(W, "Area_glade", "Area_glade")
local cl = W.client(W.players[1])
local Rig, Anim = cl.load("src/shared/Rig.luau"), cl.load("src/client/Anim/" .. a[1] .. ".luau")
local real, still = F.beast(Rig, a[1], if a[1] == "dragon" then { groups = { type = "cinder", wound = "plate" }, colors = { scales = "#a8483a", scales2 = "#96402f", membrane = "#a53b22", belly = "#e2c48e", horn = "#8d8078" } } else {}), Rig.new(a[1], {}, nil, nil)
local at = W.origin + V3(0, 0, 0)
local function pose(rig, cf) for n = 1, 40 do pcall(Anim, rig, { anim = a[2], animT = n * 0.05, speed = 0, seed = 1, mood = process.env.MOOD, tells = {}, root = cf, attr = function(k) return ({ Glow = 0.8, Trust = 1 })[k] end }, W.t + n * 0.05, 0.05) end rig:apply(cf) end
local GAP = tonumber(process.env.GAP) or 12
pose(real, CF(at)) pose(still, CF(at + V3(GAP, 0, 0)))
film.beasts = { { rig = real } }
table.insert(film.extra, function(put, lights, eye)
	for _, q in still.items do put(q.part, a[1]) end
	table.insert(lights, { p = { eye.X, eye.Y + 1, eye.Z }, d = { 0, -1, 0 }, k = process.env.LAMP or "eceefa", b = tonumber(process.env.LAMPB) or 1.0, r = 30, kind = "PointLight", a = 0, sh = false, n = "Lantern" })
end)
for i = 3, #a do
	local x, y, z, p, q, r = string.match(a[i], "([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)|([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)")
	film.still((i - 3) * 2 + 1, "real", R.CFrame.lookAt(at + V3(x, y, z), at + V3(p, q, r)), 60)
	film.still((i - 3) * 2 + 2, "still", R.CFrame.lookAt(at + V3(GAP + x, y, z), at + V3(GAP + p, q, r)), 60)
end
film.write()
