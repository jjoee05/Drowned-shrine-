--!strict
-- THE CROOKWICK CANDLE (pure). Owner: writer.
-- Newspaper.issue(day, chapter, opts?) -> { number, date, price, headline, lead, articles = { {title, text}, {title, text} }, ad, weather, hint, sign, clue? }
--   opts = { sign? = force a hint about this sign (cold|quiet|absent|ash|false), event? = key of Newspaper.special (e.g. "raid"), rng? }
--   sign = the Mark of the Hushed that today's hint is about: core should favour that sign for today's Hushed customers, so the paper is worth reading.
-- Newspaper.days = 40+ written issues (used by day number, wraps round after the last), Newspaper.hints = { {chapter, sign, text} }, Newspaper.special[event] = {headline, lead}
local Papers = require("./Papers")
local Util = require("./Util")
local Newspaper = {}
Newspaper.days = {
	{ headline = "STOOL SEEN IN STREET", lead = "Persons unknown are selling twigs on Lantern Lane. Some people have bought one.", articles = { { title = "Duck News", text = "Ducks on the Tallow Street pond remain ducks." }, { title = "Clock Mended", text = "The town clock is right again. It says it always was." } }, ad = "LOST: one eyebrow. Sentimental value. Apply Pobjoy, over the chandler's." },
	{ headline = "CAT MADE DEPUTY MAYOR", lead = "Turnout was low. The cat did not attend either.", articles = { { title = "Fog Expected", text = "It has been expected since Tuesday and tea is going cold." }, { title = "Choir Practice", text = "It is hoped they will keep practising." } }, ad = "FOR SALE: ladder. One careful owner, one other." },
}
Newspaper.hints = { { chapter = 1, sign = "cold", text = "Mind how you go: a neighbour reports a visitor whose breath smoked beside a lit stove." }, { chapter = 2, sign = "false", text = "The Registrar reminds readers that the town seal has SIX lanterns. Count them." } } :: { any }
Newspaper.special = { raid = { headline = "WANDSHOP RAIDED", lead = "Doors broken, nerves broken, teapot survives." } } :: { [string]: any }
function Newspaper.issue(day: number, chapter: number, opts: any?)
	local o = opts or {}
	local d = Newspaper.days[(day - 1) % #Newspaper.days + 1]
	local pool: { any }, any: { any } = {}, {}
	for _, h: any in Newspaper.hints do
		if h.chapter <= chapter then
			table.insert(any, h)
			if not o.sign or h.sign == o.sign then table.insert(pool, h) end
		end
	end
	if #pool == 0 then pool = any end
	local h: any = if o.rng then Util.pick(o.rng, pool) else pool[(day * 7) % #pool + 1]
	local s = o.event and Newspaper.special[o.event]
	return { number = 5470 + day, date = Papers.today(day).text, price = "One penny", headline = s and s.headline or d.headline, lead = s and s.lead or d.lead, articles = d.articles, ad = d.ad, weather = (d :: any).weather or "Changeable, like everyone.", hint = h.text, sign = h.sign, clue = h.clue }
end
return Newspaper
