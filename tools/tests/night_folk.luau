--!nocheck
-- lune run tools/tests/night_folk : whom one meets on a walk (server/StrollFolk), in the seven built places: they are there, they answer, nothing is left behind. Owner: nights.
local Mock, Bots = require("./mock"), require("./core_bots")
local process, R = require("@lune/process"), require("@lune/roblox")
local V3 = R.Vector3.new
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
local w = Mock.new({ seed = 5, modules = Bots.missions(nil, 0.85) })
w.boot()
local S, Maps, P, Cast = w.require("src/server/Stroll.luau"), w.require("src/server/Maps.luau"), w.require("src/server/Players.luau"), w.require("src/server/Cast.luau")
local State = w.require("src/server/State.luau")
local D = State.data
local team = Bots.team()
Bots.add(w, team, "Ada", { skill = 0.8 })
local p = team.bots[1].player
local t = 0
while not (D.phase == "Dawn" and D.day >= 2) and t < 4000 do w.run(0.5) t += 0.5 end
team.bots[1].afk = true
w.require("src/server/Game.luau").ready = function() end
D.flags.missions = {}
local function actors() local r = {} local f = w.workspace:FindFirstChild("Actors") for _, a in if f then f:GetChildren() else {} do if a.Position.Z > 2000 and (a.Position - P.root(p).Position).Magnitude < 900 and not string.find(a.Name, "customer") then r[a.Name] = a end end return r end
local function look(at, to) P.root(p).CFrame = R.CFrame.lookAt(at, V3(to.X, at.Y, to.Z)) end
for _, e in { { "bridge", "grumbold" }, { "glade", "unicorn" }, { "cliffs", "phoenix" }, { "church", "serpent" }, { "wood", "tree" }, { "oak", "owl" }, { "dragon", "dragon" } } do
	local id, who = e[1], e[2]
	State.patch({ phase = "Closing" })
	D.flags.missions[id] = { n = 1, tries = 1 }
	local board = Maps.marker("NightBoard", Cast.shop()) or Maps.marker("NightBoard", "Street")
	if not S.away[p] then P.root(p).CFrame = board + V3(0, 3, 0) end
	local ok = nil
	w.spawn(function() ok = S.go(p, id) end)
	w.run(6)
	check(ok == true, id .. ": there")
	local function find() for k, a in actors() do if string.find(k, "^" .. who) then return a end end end
	local a = find()
	check(a ~= nil, id .. ": nobody to meet")
	if not a then continue end
	local from = a.Position
	if id == "bridge" then
		look(from + V3(0, 0, 70), from)
		w.run(1)
		check(a:GetAttribute("Anim") == "wave" and a:GetAttribute("Say") ~= nil, "Grumbold waves and says something")
		w.run(8)
		check(a:GetAttribute("Anim") == "sit", "and sits down again")
		look(from + V3(0, 0, 18), from)
		w.run(1)
		check(string.sub(a:GetAttribute("Say"), 1, 2) ~= "1|" , "closer to, he has another thing to say")
	elseif id == "glade" then
		check(a:GetAttribute("Anim") == "graze", "she grazes")
		look(from + V3(0, 0, 40), from)
		w.run(1)
		check(a:GetAttribute("Anim") == "idle" and a:GetAttribute("LookAt") ~= nil, "she has seen you")
		look(from + V3(0, 0, 15), from)
		w.run(3)
		check((a.Position - from).Magnitude > 8, "too near: she goes")
		w.run(6)
		check(a.Parent == nil, "and is gone")
	elseif id == "wood" then
		local arrive = P.root(p).Position
		local function all() local r = {} for k, x in actors() do if string.find(k, "^tree") then r[k] = x.CFrame end end return r end
		local was = all()
		local count = 0
		for _ in was do count += 1 end
		check(count == 6, count .. " trees")
		local moved = 0
		for turn = 1, 10 do
			local dir = V3(math.cos(turn * 1.3), 0, math.sin(turn * 1.3))
			look(arrive, arrive + dir)
			w.run(0.2)
			local before = all()
			w.run(5)
			for k, cf in all() do
				if (cf.Position - before[k].Position).Magnitude > 0.5 or cf.LookVector:Dot(before[k].LookVector) < 0.99 then
					moved += 1
					local d = (before[k].Position - arrive) * V3(1, 0, 1)
					check((d.Unit:Dot(dir) < 0.36 or d.Magnitude > 149) and d.Magnitude >= 15, k .. " moved while she was looking at it")
				end
			end
		end
		check(moved >= 4, "they have moved " .. moved .. " times behind her back")
	elseif id == "cliffs" or id == "church" then
		w.run(4)
		check((a.Position - from).Magnitude > 10, id .. ": it does not move")
	end
	w.run(2)
end
w.spawn(function() S.home(p) end)
w.run(S.LINGER + 12)
-- and when one was unkind: nobody waits for us there
D.flags.allies = { troll = "wronged", unicorn = "wronged", phoenix = "wronged", serpent = "wronged", dragon = "wronged" }
for _, e in { { "bridge", "grumbold", true }, { "glade", "unicorn", false }, { "cliffs", "phoenix", false }, { "church", "serpent", true }, { "dragon", "dragon", false } } do
	State.patch({ phase = "Closing" })
	local board = Maps.marker("NightBoard", Cast.shop()) or Maps.marker("NightBoard", "Street")
	P.root(p).CFrame = board + V3(0, 3, 0)
	w.spawn(function() S.go(p, e[1]) end)
	w.run(7)
	local there, pits = false, 0
	for k in actors() do if string.find(k, "^" .. e[2]) then there = true end if string.find(k, "^beacon") then pits += 1 end end
	check(there == e[3], `{e[1]} after an unkind end: {e[2]} {if there then "is" else "is not"} there`)
	if e[1] == "cliffs" then check(pits == 7, pits .. " cold pits") end
	w.spawn(function() S.home(p) end)
	w.run(S.LINGER + 12)
end
local left = 0
for _ in actors() do left += 1 end
for _, a in w.workspace.Actors:GetChildren() do for _, k in { "grumbold", "phoenix", "serpent", "owl", "dragon", "tree" } do if string.find(a.Name, "^" .. k) then check(false, a.Name .. " is still about") end end end
for _, x in w.problems do print("  PROBLEM " .. string.sub(tostring(x), 1, 300)) end
check(#w.problems == 0, #w.problems .. " warnings")
print(if bad == 0 then `night_folk: all good ({n} checks)` else `night_folk: {bad} of {n} failed`)
process.exit(if bad == 0 then 0 else 1)
