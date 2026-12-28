--!strict
-- What the callers at the door give away on the LAST NIGHT, and nowhere else (the siege: _finale_siege). Owner: finale. Moved here by the cast chat on 28 Dec, when the same tests went out of the shop
-- (Jamie: "get rid of the anomalies completely"). The finale's owner decides whether the last night should keep them.
local Clues = {}
Clues.byId = {
	candle_behind = { sign = "absent", text = "The flame leans towards the empty air a pace behind them.", odd = "The flame leans towards them and steadies." },
	candle_blue = { sign = "cold", text = "The flame shrinks to a blue bead and leans away from them.", odd = "The flame ducks and gutters as the door swings to." },
	candle_flat = { sign = "false", text = "They give their name, and the flame bends flat as if blown.", odd = "They give their name and the flame bobs. They gave their nickname first." },
	candle_glass = { sign = "quiet", text = "The flame stops fluttering and stands like a painted one.", odd = "The flame stands very straight. For once somebody has shut the door properly." },
	candle_tall = { sign = "ash", text = "The flame jumps up tall and leans to them like a dog to its owner.", odd = "The flame flares. They are carrying lamp oil, and the stopper is loose." },
	talk_behind = { sign = "absent", text = "You ask them something. They answer the question before it.", odd = "They answer a question you did not ask. They are reading your sign." },
	talk_brazier = { sign = "ash", text = "They stop talking every time your brazier spits, and wait, as if it might say more.", odd = "They warm their hands at your brazier and tell you what coal costs now." },
	talk_coldtea = { sign = "cold", text = "You offer the pot. 'No. It would only go cold.' It is steaming.", odd = "'No tea, thank you. I have had four. I daren't.'" },
	talk_noecho = { sign = "quiet", text = "Your voice comes back off the shop front. Theirs stops at the counter.", odd = "They speak so low you have to lean in. 'Sore throat. Don't catch it.'" },
} :: { [string]: any }
Clues.clean = {
	talk = { "Nothing odd in that.", "They said it the way people say true things: badly.", "A dull answer. Dull is good." },
	candle = { "The flame stands straight.", "The candle takes no interest.", "It burns. That is all it does." },
} :: { [string]: { string } }
return Clues
