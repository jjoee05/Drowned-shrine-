--!nonstrict
-- WHOSE GAME IS THIS? The one who may flick through the levels and try the Guild Hall alone (server/Game.tour, server/Demo "hall"). Owner of this file: hands.
--   Owner.is(player) → boolean      Whoever is not gets one line in the server's log, once, with the numbers that were compared: so that one can read there why a button is missing.
local Owner = {}
local said: { [any]: boolean } = {}
function Owner.is(p: Player): boolean
	-- old PM, 2 Jan 16:08: Jamie stood at his own cart with no LEVELS tab: the account on his phone is not the one the game belongs to. So also: a name on Shared/Testers; and (Craft) the owner of the group, if the game is a group's
	local ok, yes = pcall(function()
		if game:GetService("RunService"):IsStudio() then return true end
		if (require(game:GetService("ReplicatedStorage").Shared.Testers) :: any).names[string.lower(p.Name)] then return true end
		if game.CreatorType == Enum.CreatorType.User then return p.UserId == game.CreatorId end
		return p:GetRankInGroup(game.CreatorId) == 255
	end)
	local is = ok and yes == true
	if not said[p] then
		said[p] = true
		pcall(function() print(`[Owner] {if is then "the owner" else "a guest"}: player {p.Name} {p.UserId}, the game's creator {game.CreatorId} ({tostring(game.CreatorType)}){if ok then "" else ", and the check failed: " .. tostring(yes)}`) end)
	end
	return is
end
function Owner.mark(p: Player) if Owner.is(p) then p:SetAttribute("TourOK", true) end end -- the client draws his buttons by this; the server asks again at every press
return Owner
