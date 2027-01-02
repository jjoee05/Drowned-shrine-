--!strict
-- WHO MAY USE THE TEST THINGS (the LEVELS tab, the test hall, the Guild Hall button on the first screen). Owner: old PM.
-- Jamie, 2 Jan 16:08, standing at his own cart with no LEVELS tab: the only test was "is this the account that made the game", and for him it said no.
-- Now: the account that made the game, OR a name on this list (Roblox names are one of a kind; written small). Add a name only when Jamie gives it (JoeMan2004564: his, 2 Jan 16:27).
local Testers = { names = { jimponio = true, joeman2004564 = true } }
function Testers.is(p: Player): boolean
	local ok, yes = pcall(function()
		return game:GetService("RunService"):IsStudio() or (game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId) or Testers.names[string.lower(p.Name)] == true
	end)
	return ok and yes == true
end
return Testers
