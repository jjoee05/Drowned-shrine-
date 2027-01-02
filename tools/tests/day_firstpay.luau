--!nocheck
-- lune run tools/tests/day_firstpay : THE FIRST MONEY (Shared/FirstPay, Customers.serveAmbrose): ten coins on the cloth, ours when we take them, once, and never lost when nobody does. Owner: day
local Mock, Bots, fs, luau, R = require("./mock"), require("./core_bots"), require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local P = luau.load(fs.readFile("src/shared/FirstPay.luau"), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3, math = math } })()
local at, from = R.CFrame.new(3, 4, 5), R.Vector3.new(3, 5, 2)
for i = 1, 10 do
	local a = P.rest(i, 10).Position
	for j = i + 1, 10 do check((a - P.rest(j, 10).Position).Magnitude > P.SIZE * 0.85, `coins {i} and {j} lie in one another`) end
	check(P.fly(from, at, i, 10, P.leaves(i, 10) - 0.01) == nil, "a coin before its time")
	local still = P.fly(from, at, i, 10, P.long(10) + 1)
	check(math.abs(still.Position.Y - 4 - P.THICK / 2) < 0.01 and still.UpVector.Y > 0.999, `coin {i} does not lie flat on the cloth`)
	local was = nil
	for t = 0, P.long(10), 1 / 60 do
		local c = P.fly(from, at, i, 10, t)
		if c then check(c.Position.Y >= 4, "through the cloth") if was then check((c.Position - was).Magnitude < 0.45, "a jump") end was = c.Position end
	end
end
check(P.leaves(10, 10) - P.leaves(9, 10) > 1, "he does not think about the tenth")
for _, press in { true, false } do
	local S = Mock.new({ seed = 5, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	Bots.add(S, team, "Ada", { skill = 0.8 })
	local D = S.require("src/server/State.luau").data
	local laid, took, seen, t, had, lay = 0, 0, nil, 0, nil, nil
	S.tap = function(_, name, m) if name == "FirstPay" then if m == "take" then took += 1 else laid += 1 lay = m end end end
	while D.tut ~= "sold" and t < 600 do
		S.run(0.1) t += 0.1
		if S.prompt("Take your coins") and not seen then
			seen, had = t, D.coins
			check(D.objective == "Take your coins", "the goal says " .. tostring(D.objective))
		end
		if seen and not (press and t > seen + 1) and took == 0 then check(D.coins == had, "paid before they were taken") end
		if seen and press and t > seen + 1 and S.prompt("Take your coins") then S.trigger(team.bots[1].player, "Take your coins") end
	end
	check(seen ~= nil and laid == 1 and took == 1, `laid {laid}, taken {took}`)
	check(lay and lay.n == 10 and typeof(lay.at) == "CFrame", "what the client is told")
	S.run(0.2)
	check(had and D.coins - had == 10 , `ten coins became {had and D.coins - had}`)
	check(S.prompt("Take your coins") == nil, "the prompt stays")
	check(seen and (if press then t - seen < 2.5 else t - seen > 12 and t - seen < 17), `taken after {seen and t - seen} s`)
	S.run(20)
	check(laid == 1, "counted out twice")
end
print(if bad == 0 then `day_firstpay: all good ({n} checks)` else `day_firstpay: {bad} of {n} wrong`)
if bad > 0 then error("day_firstpay") end
