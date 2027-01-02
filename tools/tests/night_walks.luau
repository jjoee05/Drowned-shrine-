--!nocheck
-- lune run tools/tests/night_walks : the player's own half of a walk (client/Missions/stroll), in all seven places: no errors, and the seven fires on the cliff burn or are cold by how that night ended
local Mock, process, R = require("./missions_mock"), require("@lune/process"), require("@lune/roblox")
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
for _, e in { { "oak", "Area_oak" }, { "wood", "Area_wood" }, { "bridge", "Area_bridge" }, { "glade", "Area_glade" }, { "church", "Area_church" }, { "cliffs", "Area_cliffs", 7 }, { "cliffs", "Area_cliffs", 0, "wronged" }, { "dragon", "Area_mountain" } } do
	local W = Mock.world({ map = e[2], players = 1, seed = 4 })
	local cl = W.client(W.players[1])
	local D = cl.load("src/client/ClientState.luau").data
	D.flags = { missions = { [e[1]] = { n = 1 } }, allies = { phoenix = e[4] or "kind" } }
	local Actor = W.require("src/shared/Actor.luau")
	if e[1] == "cliffs" then for i = 1, 7 do Actor.spawn("real_firepit", R.CFrame.new(W.markers.Arrive1.Position + R.Vector3.new(i * 5, 0, 0)), {}, nil, "beacon" .. i) end end
	local Net = W.require("src/shared/Net.luau")
	local done = false
	W.task.spawn(function()
		W.task.wait(0.2)
		Net.fire(W.players[1], "MissionCue", "begin", { id = "stroll", area = e[2], place = e[1] })
		W.task.wait(12)
		local lit = 0
		for _, x in W.workspace:GetDescendants() do if x.ClassName == "PointLight" and x.Range == 34 then lit += 1 check(x.Brightness > 1.5 and x.Brightness < 3, "a fire's light: " .. tostring(x.Brightness)) end end
		check(lit == (e[3] or 0), `{e[1]} {e[4] or ""}: {lit} fires burn, {e[3] or 0} should`)
		if e[1] == "cliffs" then check(((W.fxNames or {}).fire ~= nil) == (e[3] > 0), "flames") end
		Net.fire(W.players[1], "MissionCue", "over", {})
		W.task.wait(1)
		local left = 0
		for _, x in W.workspace:GetDescendants() do if x.ClassName == "PointLight" and x.Range == 34 then left += 1 end end
		check(left == 0, "the fires go with the walk")
		done = true
	end)
	W.run(function() return done end, 20)
	check(done, e[1] .. ": it ends")
	for _, q in W.warnings do check(false, e[1] .. ": " .. string.sub(tostring(q), 1, 300)) end
end
print(`night_walks: {n} checks, {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 then 0 else 1)
