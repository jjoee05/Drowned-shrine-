--!nonstrict
-- The coin that is flipped to whoever sold (Shared/DayToss). The screen says when it was caught, this counts how long that can have taken, and pays. Called by server/Customers sell. Owner: day
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Plan = require(Shared.DayToss)
local Economy = require("./Economy")
local Cast = require("./Cast")
local Toss = {}
local out = {} :: { [any]: any } -- player → { id, at, price }
local rows = {} :: { [any]: number }
local serial = 0
function Toss.throw(player: Player?, actor: BasePart, price: number)
	if not player or not player.Parent or not actor.Parent then return end
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if not r or (r.Position - actor.Position).Magnitude > 22 or out[player] then return end
	serial += 1
	local me = { id = serial, at = os.clock(), price = price }
	out[player] = me
	local h = (actor.CFrame * CFrame.new(0.5, 3.4, -1)).Position
	player:SetAttribute("Toss", string.format("%d|%.2f|%.2f|%.2f", serial, h.X, h.Y, h.Z))
	task.delay(Plan.FLY + 1.6, function()
		if out[player] ~= me then return end
		out[player], rows[player] = nil, nil -- it rolled away: the row begins again
		if player.Parent then player:SetAttribute("Toss", nil) end
	end)
end
local function caught(player, t)
	local me = out[player]
	if not me or type(t) ~= "number" or t ~= t then return end
	local real = os.clock() - me.at
	if real < Plan.FROM - 0.1 or t > real + 0.15 then return end -- it cannot be here yet
	local how = Plan.judge(t)
	out[player] = nil
	player:SetAttribute("Toss", nil)
	if how == 0 then rows[player] = nil return end
	local row = rows[player] or 0
	local n = Plan.worth(me.price, how, row)
	rows[player] = row + 1
	Economy.coins(n)
	Economy.stat(player, "coins", n)
	Net.all("Sound", "coin", nil, { vol = 0.5, pitch = 1.1 + 0.05 * math.min(row, 6) })
	Cast.toast("caught", { coins = n, n = row + 1 }, if row >= 2 then "{n} caught in a row! +{coins}" elseif how == 2 then "Right out of the air! +{coins}" else "Caught! +{coins}", "good", "coin", { player })
end
function Toss.start()
	Net.on("MissionInput", function(player, kind, payload)
		if kind == "toss" then caught(player, type(payload) == "table" and payload.t) end
	end)
end
return Toss
