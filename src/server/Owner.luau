--!nonstrict
-- WHOSE GAME IS THIS? The one who may flick through the levels and try the Guild Hall alone (server/Game.tour, server/Demo "hall"). Owner of this file: hands.
--   Owner.is(player) → boolean      Whoever is not gets one line in the server's log, once, with the numbers that were compared: so that one can read there why a button is missing.
local Owner = {}
local said: { [any]: boolean } = {}
function Owner.is(p: Player): boolean
	local ok, yes = pcall(function()
		local list = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):FindFirstChild("Testers") -- old PM's list (version 104): the maker of the game or a name on it. It alone decides, wherever it is there
		if list then return (require(list) :: any).is(p) end
		return game:GetService("RunService"):IsStudio() or (game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId)
	end)
	local is = ok and yes == true
	if not is then -- or one of the PM's list (Shared/Testers, 2 Jan 16:15): the account on Jamie's phone is not the one that made the game
		pcall(function()
			local T = game:GetService("ReplicatedStorage").Shared:FindFirstChild("Testers")
			is = T ~= nil and (require(T) :: any).is(p) == true
		end)
	end
	if not said[p] then
		said[p] = true
		pcall(function() print(`[Owner] {if is then "the owner" else "a guest"}: player {p.UserId}, the game's creator {game.CreatorId} ({tostring(game.CreatorType)}){if ok then "" else ", and the check failed: " .. tostring(yes)}`) end)
	end
	return is
end
function Owner.mark(p: Player) if Owner.is(p) then p:SetAttribute("TourOK", true) end end -- the client draws his buttons by this; the server asks again at every press
return Owner
