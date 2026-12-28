--!strict
-- COMIC WAND MISMATCHES (pure). Owner: writer. What happens when the test flick goes wrong.
-- Wrong.list = { {id, aff? (the wand is too strong in this affinity), any?=true (fits every wand), text (what happens), say (customer's line), fx (FX name), sound (Sounds region), size 1..3 (how bad)} }
-- Wrong.pick(rng, wand?, badness 0..1) -> entry
local Util = require("./Util")
local Wrong = {}
Wrong.list = {
	{ id = "hat", aff = "nature", text = "Their hat takes root and flowers.", say = "It's never looked better, and I hate that.", fx = "leafburst", sound = "wand_nature", size = 1 },
	{ id = "boots", aff = "nature", text = "Their boots sprout. The left one is a leek.", say = "I'll have to be watered.", fx = "leafburst", sound = "wand_nature", size = 2 },
	{ id = "bees", aff = "nature", text = "A hive arrives, fully staffed, and looks round for somewhere to put it.", say = "Don't anybody be a flower.", fx = "leafburst", sound = "wand_nature", size = 3 },
	{ id = "warm", aff = "care", text = "It tucks them in. There was no blanket. There is now.", say = "I'm forty-six. I don't want to get up.", fx = "heal", sound = "wand_pop", size = 1 },
	{ id = "soup", aff = "care", text = "It makes soup. It has not made a bowl.", say = "It's very good soup.", fx = "splash", sound = "splash", size = 2 },
	{ id = "hug", aff = "care", text = "Everybody in the queue is suddenly hugging, and nobody can find the end of it.", say = "Who IS this? Don't let go.", fx = "heal", sound = "wand_pop", size = 3 },
	{ id = "spark", aff = "power", text = "A small, sincere explosion. One eyebrow leaves.", say = "Was it the good one? It was the good one.", fx = "soot", sound = "wand_pop", size = 1 },
	{ id = "pigeon", aff = "power", text = "A pigeon passing overhead is briefly the fastest thing in Crookwick.", say = "It didn't even look surprised.", fx = "feathers", sound = "wand_pop", size = 2 },
	{ id = "roof", aff = "power", text = "A tile leaves the roof. It is heard, some time later, in Saltmarrow.", say = "I only wanted it for candles.", fx = "explodeWand", sound = "explode", size = 3 },
	{ id = "buttons", aff = "precision", text = "All their buttons are now done up. All of them. To each other.", say = "I can't bend. I may never bend.", fx = "sparkle", sound = "wand_pop", size = 1 },
	{ id = "parting", aff = "precision", text = "It gives them a perfect centre parting. It goes down as far as the collar.", say = "I feel very organised.", fx = "sparkle", sound = "wand_pop", size = 2 },
	{ id = "sorted", aff = "precision", text = "It puts the queue in order of height, then age, then blame.", say = "Why am I at the end?", fx = "dust", sound = "wand_pop", size = 3 },
	{ id = "penny", aff = "luck", text = "They find a penny. Then a hole in the pocket. Then the penny.", say = "I'm exactly as rich as I was, and I'm exhausted.", fx = "coin", sound = "coin", size = 1 },
	{ id = "cards", aff = "luck", text = "Forty aces fall out of their sleeve.", say = "I don't even play! The vicar plays!", fx = "confetti", sound = "paper", size = 2 },
	{ id = "married", aff = "luck", text = "They have won a raffle, a goose and, it seems, a husband.", say = "I only came out for a stick.", fx = "confetti", sound = "wand_pop", size = 3 },
	{ id = "nose", aff = "mischief", text = "Their nose honks. It honks again when they touch it. They cannot stop touching it.", say = "Don't you DARE. Honk.", fx = "smoke", sound = "wand_pop", size = 1 },
	{ id = "voice", aff = "mischief", text = "They open their mouth to complain, and meow.", say = "Mrow. Mrow? MROW.", fx = "smoke", sound = "cat_meow", size = 2 },
	{ id = "trousers", aff = "mischief", text = "Their trousers leave. They go up the lane at a brisk walk and do not look back.", say = "They were always the clever ones.", fx = "smoke", sound = "wand_pop", size = 3 },
	{ id = "duck", any = true, text = "A duck arrives. It seems to have been expecting this.", say = "Is the duck included?", fx = "feathers", sound = "wand_pop", size = 1 },
	{ id = "nothing", any = true, text = "It says 'no'. Quite distinctly.", say = "Did that stick just say no to me?", fx = "smoke", sound = "wand_fizzle", size = 1 },
	{ id = "backwards", any = true, text = "It goes off at the other end. The other end was up their sleeve.", say = "It's quite warm in there now.", fx = "soot", sound = "wand_pop", size = 2 },
	{ id = "cloud", any = true, text = "A very small raincloud takes up residence over their hat.", say = "It'll pass. It's not passing. It's following me.", fx = "splash", sound = "thunder", size = 2 },
	{ id = "statue", any = true, text = "The bucket is now marble. It's a good likeness.", say = "I'd have paid extra for that.", fx = "dust", sound = "crack", size = 2 },
	{ id = "ducks", any = true, text = "There are nine ducks. Nobody saw it happen. The ducks have formed a queue.", say = "They were behind me. I'm letting them go first.", fx = "feathers", sound = "wand_pop", size = 3 },
	{ id = "choir", any = true, text = "Every teapot on the Lane sings one note. It's the wrong one.", say = "I shall put that down to the weather.", fx = "confetti", sound = "bell_tower", size = 3 },
} :: { any }
function Wrong.pick(rng: any, wand: any?, badness: number?): any
	local top, best = nil, -1
	for k, v in (wand and wand.aff) or {} do if v > best then top, best = k, v end end
	local want = 1 + math.floor((badness or 0.5) * 2.99)
	local good, ok = {}, {}
	for _, w in Wrong.list do
		if w.any or w.aff == top then
			table.insert(ok, w)
			if math.abs(w.size - want) <= 1 then table.insert(good, w) end
		end
	end
	return Util.pick(rng, if #good > 0 then good elseif #ok > 0 then ok else Wrong.list)
end
return Wrong
