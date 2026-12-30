--!nonstrict
-- WHEN A WAND IS TRIED: tells every player's screen what to show (State.wonder), lets the queue see it, and lets a rare one pay. Owner: day. Listens to Customers.given (characters chat).
--   DayWonder.start(Customers) once      DayWonder.left() → seconds until the air is clear: the customer stays for his own wonder, the next one waits
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Show = require(Shared.DayWonder)
local Film = require(Shared.DayFilm)
local Items = require(Shared.Items)
local Balance = require(Shared.Balance)
local Actor = require(Shared.Actor)
local State = require("./State")
local Cast = require("./Cast")
local Economy = require("./Economy")
local Players = require("./Players")
local Wonder = {}
local D = State.data
local n, clear = 0, 0
-- the clock of one trying, in seconds: { look, wind, snap (from the wand in their hand to the snap), hold (how long they stand under it before they say thank you) }. server/Customers.test keeps the same time
function Wonder.clock(wand: any, quick: boolean?, wrong: boolean?): any
	local r = math.clamp(wand.rarity or 1, 1, 7)
	local look, wind = if quick then 0.25 else Film.LOOK[r], if quick then 0.45 else Film.WIND[r]
	local owl = not quick and not wrong and r >= 3 and Show.kind(wand.core) == "feather" and Show.new({ kind = "feather", r = r }).long - 1 or 0 -- he does not put his hand down while somebody sits on it
	return { look = look, wind = wind, snap = look + wind + Film.HIT, hold = if quick then 0.4 elseif wrong then 0.5 else math.max(owl, Film.HOLD[r]) }
end
Wonder.TIP = { 0, 0, 0.15, 0.4, 1, 2, 4 } -- what the people who saw it throw, in ordinary purses
local WATCH = { feather = { "lift", "laugh", "lift" }, unicorn = { "lift", "nod", "laugh" }, pale = { "lift", "breathe", "laugh" }, cinder = { "warm", "shade", "warm" }, tempest = { "shade", "shade", "lookback" }, phoenix = { "lift", "shade", "lift" }, serpent = { "lift", "lookback", "shade" }, whisker = { "shake", "lookback", "laugh" }, none = { "shake", "think" } }
local function thrown(actor, coins)
	Net.all("FX", "coin", CFrame.new(actor.Position + Vector3.new(0, 4, 0)), { n = math.clamp(coins, 6, 30) })
	Cast.toast("wonder_tip", { coins = coins }, "They throw coins! +{coins}", "good", "coin")
end
function Wonder.left(): number return math.max(0, clear - os.clock()) end
function Wonder.play(player, actor: BasePart, wand: any, m: number, line: any, quick: boolean?)
	local kind, r = Show.kind(wand.core), math.clamp(wand.rarity or 1, 1, 7)
	local wrong = m < 0.3
	local c = Wonder.clock(wand, quick, wrong)
	local s = Show.new({ kind = kind, r = r, wrong = wrong, seed = n })
	clear = os.clock() + c.snap + s.long * 0.85
	n += 1
	local core = Items.materials[wand.core]
	State.patch({ wonder = { n = n, actor = actor, cf = actor.CFrame, kind = kind, r = r, wrong = wrong, quick = quick == true or nil, look = c.look, wind = c.wind, by = Players.uid(player), color = core and core.color or "#ffd9a0" } })
	task.wait(c.snap)
	if not actor.Parent then clear = 0 return end
	local list = WATCH[kind] or WATCH.none
	for i, e in line or {} do -- everybody else in the queue has eyes
		if e.actor ~= actor and e.actor.Parent and e.at == e.goal then
			task.delay(0.25 + 0.3 * i, function() if e.actor.Parent and not e.gone then Actor.anim(e.actor, if wrong then "laugh" else list[(i + n) % #list + 1]) end end)
		end
	end
	local coins = if wrong then 0 else math.floor(Wonder.TIP[r] * Balance.stage[D.stage].budget + 0.5)
	if coins > 0 then
		task.wait(math.min(2.4, s.long * 0.5))
		Economy.coins(coins)
		thrown(actor, coins)
	end
end
function Wonder.start(Customers)
	Customers.given:Connect(function(player, actor, wand, m)
		if D.phase ~= "Day" then return end
		local ok, e = pcall(Wonder.play, player, actor, wand, m, Customers.queue and Customers.queue() or {}, Customers.hurry and Customers.hurry())
		if not ok then warn("[DayWonder] " .. tostring(e)) end
	end)
end
return Wonder
