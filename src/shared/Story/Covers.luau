--!strict
-- COVER STORIES (pure). Owner: writer. Everyone in the queue has one; the Hushed borrow one and slip.
-- Covers.list = { Cover }, Covers.byId[id]
-- Cover = { id, chapter, trade (goes on the papers), town? (fixed home town; nil = any from Papers.towns), wants = {want ids that suit},
--   look = {outfit?, hat?, extra?} hints for Looks.random, greeting = {lines when they reach the counter}, purpose = text for the papers,
--   questions = { { id, text (what the player asks), honest = {answers}, slip = { {text, why, against} } } }   5-6 per cover }
-- Honest customer: pick an honest answer for every question. Hushed with a "talk_slip" clue: ONE question answers with a slip; all others honest.
--   slip.why = plain explanation for the recap/notebook AFTER the customer has gone. slip.against = what exposes it:
--   "papers:<field>" (compare with the papers) | "town" (Journal.towns) | "fact:<id>" (Journal.almanac) | "trade" (common sense) | "self" (contradicts another answer or the want)
-- Texts hold {vars}: fill with Util.fill(text, person.vars) where person comes from Papers.person(rng, cover, day).
local Covers = {}
Covers.list = {
	{ id = "baker", chapter = 1, trade = "Baker", wants = { "candles" }, look = { outfit = "apron", hat = "cap" }, purpose = "Oven lighting",
		greeting = { "Morning. Excuse the flour, it's structural." },
		questions = {
			{ id = "hours", text = "When does a baker start work?", honest = { "Four. You learn to hate larks." }, slip = { { text = "Oh, after a good breakfast. Nine-ish.", why = "Bread is baked before dawn. Nobody buys it at noon.", against = "trade" } } },
			{ id = "from", text = "Come far?", honest = { "{town}. My feet have opinions about it." }, slip = { { text = "{otherTown}. Born and bred.", why = "The papers say {town}.", against = "papers:town" } } },
		} },
}
Covers.byId = {} :: { [string]: any }
for _, c in Covers.list do Covers.byId[c.id] = c end
return Covers
