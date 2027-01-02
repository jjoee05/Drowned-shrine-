--!nonstrict
-- The five ranks of the Guild as they look and what is said of them: one place for the HUD, the case, the board and the moment. The rules are Shared/GuildRank (craft). Owner: hands.
local hex = Color3.fromHex
return {
	NAME = { "Apprentice", "Journeyman", "Maker", "Master", "Grand Master" },
	NUM = { "I", "II", "III", "IV", "V" },
	WAX = { hex("#6d6258"), hex("#9a5a34"), hex("#2f6b58"), hex("#8c1f2b"), hex("#2c3f86") }, -- ash, copper, bottle green, Guild red, midnight
	SAY = {
		"Everybody starts with a broom.",
		"You have earned your travelling boots. Other shops will be glad of you.",
		"People have begun to ask for your wands by their number.",
		"Apprentices go quiet when you pick up the knife.",
		"There is a chair by the hearth with your name burnt into it.",
	},
}
