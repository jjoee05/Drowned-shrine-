--!nonstrict
-- THE LETTER FROM THE GUILD (talk/11_GUILD_HALL.md, change 7): comes the first morning after the first cart was bettered, once, and tells the player that there is a hall. Pure. Owner: craft.
-- ON = false: nobody gets it until the hall has been tested with twelve and Jamie has walked it. Only the old PM turns it.
-- State.flags.guildLetter: nil = not come yet | "here" = lies there unread | "read".   Server: server/GuildLetter.  Screen: client/GuildLetterView, UI/GuildLetter
local L = {}
L.ON = false
L.HEAD = "To whoever owns the cart with the new roof"
L.LINES = {
	"The Wandmakers' Guild has been shut since the Quiet Night. Last week I opened one of its doors. It took some pushing.",
	"There is a fire, a long table, and a wall of glass cases with nothing in them. I hear you have begun to make wands people come back for. Bring the best one. I should like to see something in a case again.",
	"There is a table for trading, and work pinned to the board. Our carriage stops for anybody who asks. The way is on your map.",
}
L.NAME = "The Clerk"
L.PS = "There are no dinners. There is soup."
function L.due(d): boolean
	if not L.ON or type(d) ~= "table" or type(d.flags) ~= "table" or d.flags.guildLetter ~= nil then return false end
	local up = d.upgrades or {}
	return d.phase == "Dawn" and (d.day or 0) >= 2 and ((d.stage or 1) >= 2 or up.cart2 == true or up.cart3 == true)
end
function L.lies(d): boolean return L.ON and type(d) == "table" and type(d.flags) == "table" and d.flags.guildLetter == "here" end
return L
