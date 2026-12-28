--!strict
-- WHAT CUSTOMERS WANT (pure). Owner: writer.
-- Wants.list = { Want }, Wants.byId[id]
-- Want = { id, chapter (first chapter it may appear), text (short, for the notebook: "A gentle wand, for healing"),
--   aff = {care,power,precision,luck,nature,mischief}  each 0..1: what the wand should be strong in,
--   temper = -1..1 wished temper (nil = does not mind), minGrade? (0..100, fussy buyers), budgetMul (0.6..2.2),
--   lines = {3 ways of saying it aloud, no jargon}, thanks = {after a good sale}, hush? = true (a want the Hushed love; innocents may have it too) }
local Wants = {}
Wants.list = {
	{ id = "healing", chapter = 1, text = "Something gentle, for healing", aff = { care = 1, power = 0.1, precision = 0.5, luck = 0.2, nature = 0.5, mischief = 0 }, temper = -0.7, budgetMul = 1,
		lines = { "Something gentle. It'll be pointed at people who are already having a bad day." }, thanks = { "Oh, that's warm. Like a mug. Thank you." } },
	{ id = "candles", chapter = 1, text = "Lights candles, nothing more", aff = { care = 0.3, power = 0.2, precision = 0.8, luck = 0.2, nature = 0.1, mischief = 0 }, temper = -0.3, budgetMul = 0.7,
		lines = { "It must light candles. It must not light curtains. I can't stress the second part enough." }, thanks = { "Neat as a pin. The curtains thank you." } },
}
Wants.byId = {} :: { [string]: any }
for _, w in Wants.list do Wants.byId[w.id] = w end
return Wants
