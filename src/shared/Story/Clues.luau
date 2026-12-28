--!strict
-- CLUES (pure). Owner: writer.
-- Clues.channels[channel] = { name, stage (shop stage that unlocks it), tool (UseTool id or nil), verb, blurb }
--   channels: look | talk | papers | lens | candle | bell | wandtest | records
-- Clues.signs[sign] = { name, line }   the five Marks of the Hushed: cold | quiet | absent | ash | false.  A Hushed customer's 2-4 clues should mostly share one sign ("agreeing").
-- Clues.list = { Clue }, Clues.byId, Clues.byChannel[channel]
-- Clue = { id, channel, sign, strength 1..3, chapter,
--   text  (shown when a HUSHED customer has it), why  (recap line, once they have gone),
--   odd   (shown when an INNOCENT has the look-alike; believable, and a careful reader can hear the difference), oddWhy (recap: the harmless reason),
--   private? = true (only one player notices; they must say it aloud), tells? = client tell name to add to the Actor (guilty only unless oddTells = true),
--   forgery? = id in Papers.forgeries to apply (channel papers), slip? = true (channel talk: use a Covers slip; text is a frame around it) }
-- Clues.clean[channel] = { lines when a tool finds nothing at all }
local Clues = {}
Clues.channels = {
	look = { name = "Look", stage = 1, verb = "Look closely", blurb = "Eyes, hands, shadow, breath." },
	talk = { name = "Talk", stage = 1, verb = "Ask", blurb = "A lie has to be remembered." },
	papers = { name = "Papers", stage = 2, tool = "papers", verb = "Check papers", blurb = "Seal, dates, registrar, signature." },
	lens = { name = "Revealing lens", stage = 3, tool = "lens", verb = "Use the lens", blurb = "Shows what is worn on top of what." },
	candle = { name = "Truth candle", stage = 4, tool = "candle", verb = "Light the candle", blurb = "It leans. It does not explain." },
	records = { name = "Records book", stage = 4, tool = "records", verb = "Look them up", blurb = "Everyone who ever bought a wand here." },
	bell = { name = "Silver bell", stage = 5, tool = "bell", verb = "Ring the bell", blurb = "Rings true for the living." },
	wandtest = { name = "Test flick", stage = 1, verb = "Watch the test", blurb = "A wand knows who is holding it." },
}
Clues.signs = {
	cold = { name = "The Cold", line = "They gave up their warmth." }, quiet = { name = "The Quiet", line = "They gave up their noise." },
	absent = { name = "The Absence", line = "They are not altogether there." }, ash = { name = "The Ash", line = "Something burned, and they stood in it." },
	["false"] = { name = "The Lie", line = "Somebody wrote them a life." },
}
Clues.list = {
	{ id = "look_noshadow", channel = "look", sign = "absent", strength = 3, chapter = 2, text = "The lamp is behind them. There is no shadow in front.", why = "The Hushed leave their shadows with Someone Else.", odd = "Hardly any shadow. Then again, hardly any sun.", oddWhy = "It was cloudy.", tells = "NoShadow" },
	{ id = "talk_slip", channel = "talk", sign = "false", strength = 2, chapter = 2, slip = true, text = "That answer didn't sit right.", why = "The story had a hole in it.", odd = "A muddled answer, but a cheerful one.", oddWhy = "Just nervous." },
}
Clues.clean = { look = { "Two eyes, one nose, the usual arrangement." }, talk = { "Nothing odd in that." }, papers = { "All in order. Boring, even." }, lens = { "Just a person, larger." }, candle = { "The flame stands straight." }, records = { "In the book. Paid in full." }, bell = { "It rings, clean and silly." }, wandtest = { "The wand behaves." } }
Clues.byId, Clues.byChannel = {} :: { [string]: any }, {} :: { [string]: { any } }
for _, c in Clues.list do
	Clues.byId[c.id] = c
	Clues.byChannel[c.channel] = Clues.byChannel[c.channel] or {}
	table.insert(Clues.byChannel[c.channel], c)
end
return Clues
