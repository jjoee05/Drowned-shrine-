--!nonstrict
-- FIRE AND FLOOD, and what one can do about them. Owner: day. On an alarm day (Shared/DayKinds) that is not about rats the Lane has work for whoever does not serve:
--   flood  the three drains are stopped up and the water stands in the road: clear them, and it runs off, a third at a time      fire  sparks come over from Tallow Street and catch on what lies about: stamp them out
-- Each is a part in workspace.DayChores with a prompt; the look of it all is client/DayStorm, which reads this folder. Coins for each, a purse for the last. Nothing is lost if they are left. Started by server/Game day()
local Shared = game:GetService("ReplicatedStorage").Shared
local Prompt = require(Shared.Prompt)
local Net = require(Shared.Net)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Cast = require("./Cast")
local D = State.data
local Chores = {}
Chores.KIND = {
	snow = { at = { { -7, -12.6 }, { 6, -14 }, { -19, -16.5 }, { 17, -19 }, { -2, -24 } }, n = 5, action = "Clear the snow", object = "A heap as high as Pip", hold = 1.1, sound = "splash", one = "A way through! {n} heaps to go. +{coins}", last = "You can see the cobbles again! A purse from the neighbours. +{coins}", say = "Snow before the door! Clear a way through.", award = "Snow Plough", why = "cleared the last heap, and found a hat in it." },
	flood = { at = { { 21, -11.6 }, { -36, -11.6 }, { 58, -11.6 } }, n = 3, action = "Clear the drain", object = "Leaves, a boot, a fish", hold = 1.5, sound = "splash", one = "Down it goes! {n} drains to go. +{coins}", last = "The Lane has a road again! A purse from the neighbours. +{coins}", say = "The drains are stopped up! Clear them and the water goes.", award = "Plumber Royal", why = "cleared the last drain in the Lane. It was a boot." },
	fire = { at = { { -12, -16 }, { 4, -20.5 }, { 13, -13.5 }, { -21, -23 }, { 19, -24.5 }, { -3, -27 }, { 27, -17 } }, n = 5, action = "Stamp it out", object = "A spark from Tallow Street", hold = 0.5, sound = "wand_fizzle", one = "Out! {n} to go. +{coins}", last = "Every spark is out. The Lane can breathe. A purse for it! +{coins}", say = "Sparks are coming over the roofs! Stamp them out!", award = "Hot Foot", why = "stamped out the last spark. Boots will be needed." },
}
local live = nil
function Chores.stop()
	local w = live
	live = nil
	if w then w.folder:Destroy() end
end
function Chores.start(want: string)
	Chores.stop()
	local id = if want == "douse" then "fire" elseif want == "weather" then "flood" elseif want == "snow" then "snow" else nil
	local q = id and Chores.KIND[id]
	if not q or D.stage < 2 then return end
	local f = Instance.new("Folder")
	f.Name = "DayChores"
	f:SetAttribute("Kind", id)
	local list = table.clone(q.at)
	if id == "fire" then for i = #list, 2, -1 do local j = math.random(i) list[i], list[j] = list[j], list[i] end end
	local w = { folder = f, left = q.n, all = q.n }
	live = w
	f:SetAttribute("Left", 1)
	f.Parent = workspace
	local coin = math.max(2, math.floor(D.stage * D.stage * 1.2 + 0.5))
	for i = 1, q.n do
		task.delay(if id == "fire" then 3 + i * 4 else 0, function() -- the sparks come one after another
			if live ~= w then return end
			local p = Instance.new("Part")
			p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Chore", Vector3.new(0.4, 0.4, 0.4), 1, true, false, false, false, false
			p.CFrame = CFrame.new(list[i][1], 0.3, list[i][2])
			p.Parent = f
			Prompt.make(p, { action = q.action, object = q.object, hold = q.hold, dist = 8, name = "Do_chore" }, function(who)
				if live ~= w or not p.Parent then return end
				Players.touch(who)
				Net.all("Sound", q.sound, p.Position)
				p:Destroy()
				w.left -= 1
				f:SetAttribute("Left", w.left / w.all)
				Economy.stat(who, "chores", 1)
				if w.left > 0 then
					Economy.coins(coin)
					Cast.toast("chore_" .. id, { n = w.left, coins = coin }, q.one, "good", "coin", { who })
				else
					local n = coin * 5
					Economy.coins(n)
					Economy.rep(1)
					Net.all("Sound", "reveal_good")
					Cast.toast("chore_done_" .. id, { coins = n }, q.last, "good", "star")
					Economy.award(who.DisplayName, q.award, `{who.DisplayName} {q.why}`)
				end
			end)
		end)
	end
	task.delay(10, function() if live == w and w.left > 0 then Cast.toast("chore_say_" .. id, {}, q.say, "info", "leaf") end end)
end
function Chores.left(): number return if live then live.left else 0 end
return Chores
