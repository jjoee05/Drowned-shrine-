--!strict
-- IS THE GUILD HALL A WAY IN? (talk/11_GUILD_HALL.md: only when it has been tested with twelve and Jamie has walked it.) ONLY THE OLD PM TURNS THIS. Owner: hands.
--   TITLE = false: the title is as it always was. true: whoever has a shop in town chooses "Straight to my shop" or "To the Guild Hall"
local HallWay = { TITLE = false }
function HallWay.may(save: any): boolean -- the Guild does not open to a stool and a knife (Shared/WorldMap says the same)
	return HallWay.TITLE and type(save) == "table" and (save.stage or 1) >= 2
end
return HallWay
