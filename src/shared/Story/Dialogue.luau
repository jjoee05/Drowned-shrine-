--!strict
-- STORY SCENES (pure). Owner: writer.
-- Dialogue.scenes[id] = { Line }   Line = { speaker (key of Names.speakers), text (<=110 chars), mood?, anim?, choices? }
--   choices = { { id, text, reply = {Line}, flag? (story flag to set true), ends? = true (stop the scene) } } : after the reply the scene carries on.
--   moods: warm | jolly | dry | worried | sad | angry | cold | sly | proud | frightened | gentle | flat | wonder
-- Dialogue.beats = ordered { { id, scene, chapter, at, nth?, needs?, sets?, who } }  when the story happens. Play each once.
--   at = "Dawn" | "Day" | "Closing" | "Night" (start of that phase; nth = n-th day in this chapter, default 1) or an event name:
--   "first_customer" "first_certificate" "stage2".."stage6" "raid" "job:<id>" (Tansy/arrival) "won:<id>" "lost:<id>" "finale" "ending". needs/sets = flag names.
-- Dialogue.forEvent(at, chapter, nth, flags) -> { Beat } due now (skips beats whose flag "seen_<id>" is set; core sets that flag)
-- Dialogue.barks[key] = { one-line strings, may contain {first} {coins} {offer} }   Dialogue.bark(rng, key, vars) -> string
local Util = require("./Util")
local Dialogue = {}
Dialogue.scenes = {
	ambrose_first = {
		{ speaker = "ambrose", mood = "jolly", text = "Is that a wand stall? An actual wand stall? Well, bless my hat." },
		{ speaker = "ambrose", mood = "warm", text = "I'll take the worst one you have. Good ones get lonely; nobody ever buys them a drink.", choices = {
			{ id = "honest", text = "They're all the worst one.", reply = { { speaker = "ambrose", mood = "jolly", text = "Honest! In a wandseller! You'll starve, but beautifully." } } },
			{ id = "sell", text = "This one only bites a bit.", reply = { { speaker = "ambrose", mood = "warm", text = "So does my knee. We'll get on." } } },
		} },
	},
	hollow_first = { { speaker = "hollow", mood = "cold", text = "Good evening. Hollow. I am from the Guild. Please don't get up." } },
} :: { [string]: { any } }
Dialogue.beats = {
	{ id = "ambrose_first", scene = "ambrose_first", chapter = 1, at = "first_customer", who = "ambrose", sets = "ambrose_met" },
	{ id = "hollow_first", scene = "hollow_first", chapter = 1, at = "first_certificate", who = "hollow", sets = "hollow_met" },
} :: { any }
Dialogue.barks = { sold = { "Lovely. Don't wrap it, I'll only want to wave it." }, refused = { "Well! I shall tell my sister." } } :: { [string]: { string } }
function Dialogue.bark(rng: any, key: string, vars: { [string]: any }?): string
	local l = Dialogue.barks[key]
	return if l and #l > 0 then Util.fill(Util.pick(rng, l), vars) else ""
end
function Dialogue.forEvent(at: string, chapter: number, nth: number?, flags: { [string]: any }?): { any }
	local r, f = {}, flags or {}
	for _, b in Dialogue.beats do
		if b.at == at and (b.chapter or chapter) == chapter and (not b.nth or b.nth == (nth or 1)) and not f["seen_" .. b.id] and (not b.needs or f[b.needs]) and not (b.unless and f[b.unless]) then table.insert(r, b) end
	end
	return r
end
return Dialogue
