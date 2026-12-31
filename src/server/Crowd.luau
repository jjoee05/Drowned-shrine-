--!nonstrict
-- THE QUEUE WATCHES YOU PRACTISE (31 Dec). A blow sent back by day, on the straw man (server/StrawMan) or anybody else who is not a real fight: they clap. The spoon lands on you: they laugh. Three sent back without a spoon between them, and they have
-- seen what your wands can do: offers are a little better for the rest of the day, once a day. Listens only; costs nothing while nobody fights. Owner: cast.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Combat = require("./Combat")
local Visitors = require("./Visitors")
local Cast = require("./Cast")
local D = State.data
local Crowd: any = {}
local OPEN = { Dawn = true, Day = true, Closing = true }
local BUSY = { walk = true, run = true, jig = true, jigclap = true, jigplay = true }
local SAID = {
	parry = { "Did you SEE that? He sent it back!", "Again! Do the one where it comes back!", "I came for a candle. I'm staying for this.", "My money's on the straw. No, it isn't. It isn't any more.", "That's how you want a wand to go. Hear that? THAT." },
	spoon = { "Ooh. Right on the ear.", "I felt that. I'm over here and I felt it.", "The straw one's very good, isn't he?", "Duck! Oh. Well. Next time, duck." },
	three = { "Three! That's not the arm, that's the WAND. I'll have one of those.", "Three in a row! Right. How much are they?" },
}
local rng = Cast.rng
local last, row, hp, prized = 0, {}, {}, -1
local function around(at: Vector3)
	local t = {}
	for _, a in Actor.folder():GetChildren() do
		if a:IsA("BasePart") and a:GetAttribute("Model") == "customer" and not BUSY[a:GetAttribute("Anim") or "idle"] and not a:GetAttribute("Guard") and (a.Position - at).Magnitude < 48 then table.insert(t, a) end
	end
	table.sort(t, function(x, y) return (x.Position - at).Magnitude < (y.Position - at).Magnitude end)
	return t
end
function Crowd.react(kind: string, player: Player)
	local r = Players.root(player)
	if not r then return 0 end
	local at, list = r.Position, around(r.Position)
	for i, a in list do
		if i > 1 and rng() < 0.25 then continue end -- somebody always looks the other way
		local name = if kind == "spoon" then (if rng() < 0.7 then "laugh" else "startle") elseif kind == "three" and rng() < 0.6 then "cheer" else "clap"
		task.delay(0.15 + rng() * 0.7, function()
			if a.Parent and not BUSY[a:GetAttribute("Anim") or "idle"] then
				a:SetAttribute("Mood", "jolly")
				Actor.anim(a, name)
			end
		end)
	end
	local now = os.clock()
	if list[1] and (kind == "three" or now - last > 9) then
		last = now
		local says = SAID[kind]
		local text = says[math.floor(rng() * #says) + 1]
		task.delay(0.6, function()
			if not list[1].Parent then return end
			Actor.say(list[1], text)
			Net.fire(player, "Toast", { text = "“" .. text .. "”", tone = "info", icon = "heart" }) -- it is read by the one it is about, and stands in nobody's way
		end)
	end
	return #list
end
local function free() return OPEN[D.phase] and D.mission == nil and Visitors.live == nil end
function Crowd.start()
	Combat.onParry:Connect(function(player)
		if not free() then return end
		row[player] = (row[player] or 0) + 1
		local n = Crowd.react(if row[player] == 3 then "three" else "parry", player)
		if row[player] == 3 and n > 0 and prized ~= D.day then
			prized = D.day
			Economy.boon("offer", 0.05)
			Net.all("Toast", { text = `The queue has seen what {player.DisplayName} can do with a wand. They'll pay a little more today`, tone = "good", icon = "coin" })
		end
	end)
	task.spawn(function()
		while true do
			task.wait(if Combat.active then 0.25 else 1)
			if not (Combat.active and free()) then
				if next(hp) then table.clear(hp) table.clear(row) end
				continue
			end
			for _, p in Players.list() do
				local i = Players.info(p)
				if i then
					if hp[p] and i.hp < hp[p] - 1 then
						row[p] = 0
						Crowd.react("spoon", p)
					end
					hp[p] = i.hp
				end
			end
		end
	end)
end
return Crowd
