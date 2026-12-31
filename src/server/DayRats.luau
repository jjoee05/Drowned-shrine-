--!nonstrict
-- RATS IN THE LANE. Owner: day. On an alarm day that is about rats (Shared/DayKinds) they really are there: out of the drains, along the walls, over the boots of the queue. And they are work for whoever is not serving:
-- come near one and it runs for the next drain; with somebody behind it all the way it is gone for good. All of them gone = a purse from the Lane. Nobody has to; nothing is lost if they stay. Started by server/Game day()
local Shared = game:GetService("ReplicatedStorage").Shared
local Actor = require(Shared.Actor)
local Net = require(Shared.Net)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Cast = require("./Cast")
local D = State.data
local V3 = Vector3.new
local Rats = { FLEE = 6.5, NEED = 3 } -- so near and it runs; so many frights in a row and it leaves
-- where they come up and go down again: along the kerbs of the pitch, from the marker Customer (x along the lane, z towards us)
Rats.HOLES = { V3(-24, 0, 1.5), V3(-14, 0, -9), V3(-3, 0, -14), V3(9, 0, -12), V3(20, 0, -8), V3(27, 0, 1.2), V3(15, 0, 1.8) }
local live = nil
local function rand(a, b) return a + (b - a) * math.random() end
local function nearest(at)
	local best, who = 99, nil
	for _, p in Players.list() do
		local r = Players.isUp(p) and Players.root(p)
		if r then
			local d = ((r.Position - at) * V3(1, 0, 1)).Magnitude
			if d < best then best, who = d, p end
		end
	end
	return best, who
end
local function one(w, i)
	local here = (i * 3) % #Rats.HOLES + 1
	local rat = Actor.spawn("rat", CFrame.new(w.at + Rats.HOLES[here]), { Seed = i }, nil, "Rat")
	table.insert(w.list, rat)
	local frights, last, gone = 0, nil, false
	while w.on and rat.Parent and not gone do
		-- it sits, sniffs, listens
		Actor.anim(rat, if math.random() < 0.4 then "sit" else "idle")
		local t, long, fright = 0, rand(1.2, 4), nil
		while t < long and w.on do
			t += task.wait(0.12)
			local d, who = nearest(rat.Position)
			if d < Rats.FLEE then fright = who break end
		end
		if not w.on or not rat.Parent then break end
		if fright then
			frights += 1
			last = fright
			Actor.anim(rat, "squeak")
			Net.all("Sound", "rat", rat.Position, { vol = 0.7, pitch = rand(0.95, 1.25) })
			task.wait(0.12)
		else frights = math.max(0, frights - 1) end
		-- to the next hole; away from who comes
		local to, score = here, -1e9
		local r = last and fright and Players.root(last)
		for k, h in Rats.HOLES do
			if k == here then continue end
			local p = w.at + h
			local s = -((p - rat.Position).Magnitude) * 0.5 + rand(0, 8) + (if r then ((p - r.Position) * V3(1, 0, 1)).Magnitude else 0)
			if s > score then to, score = k, s end
		end
		here = to
		gone = frights >= Rats.NEED
		local a, b = rat.Position, w.at + Rats.HOLES[to]
		local way = (b - a) * V3(1, 0, 1)
		local side = V3(-way.Z, 0, way.X).Unit * rand(-2, 2)
		local speed = if fright then 15 else rand(6, 9)
		local n = math.max(6, math.floor(way.Magnitude / speed / 0.06))
		Actor.anim(rat, "run")
		for k = 1, n do
			if not rat.Parent or not w.on then break end
			local u = k / n
			local p = a:Lerp(b, u) + side * math.sin(u * math.pi)
			local q = a:Lerp(b, math.min(1, u + 0.04)) + side * math.sin(math.min(1, u + 0.04) * math.pi)
			local look = (q - p) * V3(1, 0, 1)
			Actor.move(rat, if look.Magnitude > 0.01 then CFrame.lookAt(p, p + look) else rat.CFrame, speed)
			task.wait(0.06)
		end
		if rat.Parent then rat:SetAttribute("Speed", 0) end
	end
	if gone and rat.Parent then -- down the drain with it
		Net.all("Sound", "rat", rat.Position, { vol = 0.5, pitch = 0.8 })
		rat:Destroy()
		w.left -= 1
		w.by = last
		Economy.coins(w.coin)
		if last then Economy.stat(last, "rats", 1) end
		if w.left > 0 then Cast.toast("rat_gone", { n = w.left, coins = w.coin }, "That one's gone. {n} to go. +{coins}", "good", "coin", if last then { last } else nil)
		else
			local n = w.coin * 6
			Economy.coins(n)
			Economy.rep(1)
			Net.all("Sound", "reveal_good")
			Cast.toast("rats_gone", { coins = n }, "Not one rat left in the Lane! A purse from the neighbours. +{coins}", "good", "star")
			if last then Economy.award(last.DisplayName, "Pied Piper", `{last.DisplayName} saw the last of the rats off, on foot.`) end
		end
	elseif rat.Parent then rat:Destroy() end
end
function Rats.stop()
	local w = live
	if not w then return end
	live = nil
	w.on = false
	for _, r in w.list do if r.Parent then r:Destroy() end end
end
function Rats.start()
	Rats.stop()
	if D.stage ~= 2 and D.stage < 3 or not Cast.has("Customer") then return end
	local c = Cast.spot("Customer").Position
	if D.stage >= 3 then c = V3(0, 0, -11.4) end -- from the first real shop on they are out in the Lane before the door
	local n = math.clamp(3 + #Players.list(), 4, 7)
	local w = { on = true, at = V3(c.X, 0.02, c.Z), list = {}, left = n, coin = math.max(1, math.floor(D.stage * D.stage * 0.8 + 0.5)) }
	live = w
	for i = 1, n do task.delay(2 + i * 1.7, function() if w.on then one(w, i) end end) end
	task.delay(12, function() if w.on then Cast.toast("rats", {}, "Rats in the Lane! Chase them back down the drains.", "info", "leaf") end end)
end
function Rats.count(): number return if live then live.left else 0 end
function Rats.all(): { any } return if live then live.list else {} end
return Rats
