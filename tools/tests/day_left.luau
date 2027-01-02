--!nocheck
-- lune run tools/tests/day_left : a film everybody has left is over for the server too (Cast.untilLeft, Hooks.play). Owner: day
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
for _, leave in { 0, 1, 2 } do
	local S = Mock.new({ seed = 5, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	Bots.add(S, team, "Ada", { skill = 0.8 }) Bots.add(S, team, "Ben", { skill = 0.8 })
	S.run(30)
	local Cast, Hooks = S.require("src/server/Cast.luau"), S.require("src/server/Hooks.luau")
	local over, t = false, 0
	S.task.spawn(function() Hooks.play(Cast, 1) over = true end)
	S.run(2)
	for i = 1, leave do S.send(team.bots[i].player, "FilmLeft", "Unseen") end
	while not over and t < 30 do S.run(0.25) t += 0.25 end
	check(over, "it never ends")
	check(if leave == 2 then t < 1 else t > 5, `{leave} of two have left: it goes on for {t} s`)
	local still = 0
	for _, a in S.workspace:FindFirstChild("Actors"):GetChildren() do if a:GetAttribute("Who") == "ambrose" and a:GetAttribute("Lamp") == "down" then still += 1 end end
	check(still == 0, "he is still standing there")
end
print(if bad == 0 then `day_left: all good ({n} checks)` else `day_left: {bad} of {n} wrong`)
if bad > 0 then error("day_left") end
