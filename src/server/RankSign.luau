--!nonstrict
-- The owner's Guild rank in his own shop, where no hall save is open: one attribute on the player, Rank = 1..5, read by client/RankView and the lockets. In the hall server/HallRoom does the same. Owner: craft.
-- RankSign.start(host) once his game has begun. Helpers show none here: their own saves are not open in this shop.
local RS = game:GetService("ReplicatedStorage")
local Rank = require(RS.Shared.GuildRank)
local State = require("./State")
local Economy = require("./Economy")
local Sign = {}
function Sign.now(): number
	local d = State.data
	return Rank.of({ stage = d.stage, flags = d.flags, guild = Economy.hall and Economy.hall.guild }).n
end
function Sign.start(host: Player?)
	if not host then return end
	task.spawn(function()
		while host.Parent do
			local n = Sign.now()
			if host:GetAttribute("Rank") ~= n then host:SetAttribute("Rank", n) end
			task.wait(4)
		end
	end)
end
return Sign
