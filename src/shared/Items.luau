--!nonstrict
-- Materials, runes, handles, shop stages, upgrades, supplies. Pure data (loads in Lune). Owner: core.
-- Items.materials[id] = {id, name, kind="wood"|"core"|"misc", tier=1..6, q=0..1 quality, aff, temper, color="#", desc, area, wild? , given?}
local Items = {}
-- JAMIE, 28 Dec 18:50: "I've made the decision to get rid of the anomalies completely, focus way more into the other aspects of the game such as progression and the wand making
-- and selling and the night time." So: no customer hides anything, there are no tests to run on them and nobody to ring the watch for. The code went out on wandshop-cast the same night.
Items.affs = { "care", "power", "precision", "luck", "nature", "mischief" }
local function aff(t)
	local r = {}
	for _, k in Items.affs do r[k] = t[k] or 0 end
	return r
end
local M = {}
Items.materials = M
local function add(kind, id, name, tier, q, temper, color, area, a, desc, extra)
	local m = { id = id, name = name, kind = kind, tier = tier, q = q, temper = temper, color = color, area = area, aff = aff(a), desc = desc }
	for k, v in extra or {} do m[k] = v end
	M[id] = m
end
-- woods -----------------------------------------------------------------------------------------------------
add("wood", "twig", "Twig", 1, 0.05, 0.1, "#8a6a48", "street", { mischief = 0.3, nature = 0.3 }, "Fell off a tree. The tree has not asked for it back.")
add("wood", "ash", "Ash", 1, 0.3, -0.1, "#c9b48a", "Area_oak", { care = 0.45, precision = 0.45 }, "Straight, honest and a little dull, like a good uncle.")
add("wood", "oak", "Fallen oak", 2, 0.46, 0.15, "#9a6c3f", "Area_oak", { power = 0.8, nature = 0.25 }, "Dense and stubborn. Carve it slowly or it will argue.")
add("wood", "birch", "Birch", 2, 0.44, 0.0, "#e4dcc8", "Area_wood", { precision = 0.75, luck = 0.35 }, "Peels like a letter you were not meant to open.")
add("wood", "willow", "Willow", 3, 0.56, -0.55, "#b7a878", "Area_bridge", { care = 0.85, nature = 0.35 }, "Bends to everyone. Weeps if you rush it.")
add("wood", "yew", "Yew", 4, 0.68, 0.5, "#a4502f", "Area_church", { power = 0.6, mischief = 0.7 }, "Grown in the churchyard. Has opinions about the living.")
add("wood", "heartwood", "Walking heartwood", 3, 0.64, 0.3, "#c0602c", "Area_wood", { nature = 1.0, luck = 0.35 }, "Still warm. Still, on quiet nights, taking small steps.", { wild = true })
add("wood", "stormpine", "Stormpine", 5, 0.82, 0.6, "#5d6f66", "Area_cliffs", { power = 0.85, luck = 0.5 }, "Struck nine times by lightning and rather smug about it.")
add("wood", "emberwood", "Emberwood", 6, 0.92, 0.45, "#7a2f1e", "Area_mountain", { power = 0.8, care = 0.6 }, "Burnt once, and decided never again.")
add("wood", "ghostwood", "Ghostwood", 6, 1.0, -0.3, "#dfe3e6", "Area_mountain", { precision = 0.9, mischief = 0.55 }, "You can feel the grain, but only when you look away.")
-- cores -----------------------------------------------------------------------------------------------------
add("core", "none", "No core", 1, 0, 0, "#5a4632", "street", {}, "A stick, strictly speaking.")
add("core", "feather", "Owl feather", 1, 0.28, -0.1, "#b99c74", "Area_oak", { precision = 0.4, luck = 0.35, care = 0.2 }, "Left behind by a barn owl who was late for something.")
add("core", "whisker", "Troll whisker", 2, 0.5, 0.45, "#6f8a4a", "Area_bridge", { power = 0.6, mischief = 0.6 }, "Snipped without asking. It twitches when anyone says 'bridge'.", { taken = true })
add("core", "whisker_given", "Troll whisker (a gift)", 2, 0.46, -0.05, "#93ad62", "Area_bridge", { luck = 0.6, power = 0.45, mischief = 0.25 }, "Grumbold plucked it himself, and only cried a bit.", { given = true, of = "whisker" })
add("core", "unicorn_given", "Unicorn hair (given)", 4, 0.72, -0.85, "#f4f0ff", "Area_glade", { care = 1.0, nature = 0.5 }, "Laid across your palm. It hums to the sick and the sad.", { given = true })
add("core", "unicorn_taken", "Unicorn hair (taken)", 4, 0.8, 0.7, "#c9b8dc", "Area_glade", { power = 0.95, precision = 0.45 }, "It was cut. It knows it was cut.", { taken = true })
add("core", "serpent", "Drowned serpent scale", 5, 0.82, 0.15, "#2f7f86", "Area_church", { precision = 0.95, mischief = 0.55 }, "Never quite dries. Whispers the depth of nearby water.")
add("core", "phoenix", "Phoenix ember-plume", 5, 0.9, 0.2, "#ff8a3c", "Area_cliffs", { care = 0.85, luck = 0.8 }, "Warm as a kettle that is about to say something.", { given = true })
add("core", "dragon_cinder", "Cinder heartstring", 6, 1.0, 1.0, "#d43a1c", "Area_mountain", { power = 1.3 }, "It is still angry. You would be.", { taken = true })
add("core", "dragon_tempest", "Tempest heartstring", 6, 1.0, 0.9, "#4c7bd9", "Area_mountain", { power = 0.95, luck = 0.7 }, "Hold it to your ear and you can hear next Thursday's weather.", { taken = true })
add("core", "dragon_pale", "Pale heartstring", 6, 1.0, 0.6, "#cfd6dc", "Area_mountain", { precision = 1.0, power = 0.7 }, "Taken from something old that could not see you coming.", { taken = true })
add("core", "dragon_cinder_given", "Cinder strand (given)", 6, 0.97, 0.2, "#ff6a3a", "Area_mountain", { power = 1.0, care = 0.6 }, "Offered. Nobody has been offered one in three hundred years.", { given = true, of = "dragon_cinder" })
add("core", "dragon_tempest_given", "Tempest strand (given)", 6, 0.97, 0.15, "#86a8f2", "Area_mountain", { luck = 1.0, power = 0.6 }, "It crackles when you are about to be lucky.", { given = true, of = "dragon_tempest" })
add("core", "dragon_pale_given", "Pale strand (given)", 6, 0.97, -0.4, "#f0f3f5", "Area_mountain", { precision = 0.9, care = 0.7 }, "She gave it by touch, and by touch it works.", { given = true, of = "dragon_pale" })
-- misc ------------------------------------------------------------------------------------------------------
add("misc", "jam", "Pot of jam", 1, 0, 0, "#8c1f3a", "street", {}, "Plum. Bridge trolls have been known to weep.")
add("misc", "rope", "Coil of rope", 1, 0, 0, "#b8935a", "street", {}, "Forty feet. Smells of boats and bad decisions.")
add("misc", "resin", "Pine resin", 1, 0, 0, "#d08a2a", "Area_oak", {}, "Sticks to everything except the thing you want.")
add("misc", "moonwater", "Moonwater", 2, 0, 0, "#a8c4ea", "Area_glade", {}, "Dipped from a pond at the exact wrong hour.")
add("misc", "brass", "Brass fittings", 2, 0, 0, "#d9a648", "street", {}, "A handful of ferrules. One is a thimble.")
Items.woods = { "twig", "ash", "oak", "birch", "willow", "heartwood", "yew", "stormpine", "emberwood", "ghostwood" }
Items.cores = { "none", "feather", "whisker", "whisker_given", "unicorn_given", "unicorn_taken", "serpent", "phoenix", "dragon_cinder", "dragon_tempest", "dragon_pale", "dragon_cinder_given", "dragon_tempest_given", "dragon_pale_given" }
-- the mesh that shows a wand of this wood (art/models wand_a..wand_j)
for i, id in Items.woods do M[id].model = "wand_" .. string.char(96 + i) end
function Items.wandModel(wand): string -- the pattern gives the shape; wands from before patterns (and shapes without art) keep the shape of their wood
	local p = wand and wand.pattern and Items.pattern[wand.pattern]
	return if p and p.art then p.model else (M[wand and wand.wood or "twig"] or M.twig).model
end
-- runes: glyph = polyline in a 0..1 square (y down) for the BIND step --------------------------------------------
Items.runes = {
	{ id = "none", name = "No rune", cost = 0, stage = 1, aff = aff({}), temper = 0, desc = "Leave it plain. Let the stick speak for itself.", glyph = { { 0.5, 0.1 }, { 0.5, 0.9 } } },
	{ id = "mending", name = "Mending", stage = 1, aff = aff({ care = 0.7 }), temper = -0.15, desc = "Two lines leaning on each other.", glyph = { { 0.2, 0.85 }, { 0.5, 0.15 }, { 0.8, 0.85 }, { 0.5, 0.55 }, { 0.2, 0.85 } } },
	{ id = "spark", name = "Spark", stage = 1, aff = aff({ power = 0.7 }), temper = 0.2, desc = "Quick, sharp, and usually your own fault.", glyph = { { 0.1, 0.62 }, { 0.3, 0.24 }, { 0.42, 0.64 }, { 0.58, 0.2 }, { 0.7, 0.68 }, { 0.9, 0.34 } } }, -- a crackle running sideways. Redrawn 28 Dec: the old single upright bolt must never come back
	{ id = "needle", name = "Needle", stage = 1, aff = aff({ precision = 0.7 }), temper = -0.05, desc = "For people who measure twice.", glyph = { { 0.15, 0.5 }, { 0.85, 0.5 }, { 0.6, 0.25 }, { 0.85, 0.5 }, { 0.6, 0.75 } } },
	{ id = "clover", name = "Clover", stage = 1, aff = aff({ luck = 0.7 }), temper = 0, desc = "Three loops and a hope.", glyph = { { 0.5, 0.95 }, { 0.5, 0.5 }, { 0.2, 0.4 }, { 0.3, 0.12 }, { 0.5, 0.35 }, { 0.7, 0.12 }, { 0.8, 0.4 }, { 0.5, 0.5 } } },
	{ id = "leaf", name = "Leaf", stage = 1, aff = aff({ nature = 0.7 }), temper = -0.05, desc = "Makes the shop smell faintly of rain.", glyph = { { 0.5, 0.95 }, { 0.2, 0.55 }, { 0.5, 0.06 }, { 0.8, 0.55 }, { 0.5, 0.95 }, { 0.5, 0.3 } } },
	{ id = "grin", name = "Grin", stage = 1, aff = aff({ mischief = 0.7 }), temper = 0.15, desc = "Do not leave it alone with the cutlery.", glyph = { { 0.12, 0.35 }, { 0.3, 0.75 }, { 0.5, 0.86 }, { 0.7, 0.75 }, { 0.88, 0.35 } } },
	{ id = "moon", name = "Quiet moon", stage = 3, aff = aff({ care = 0.45, precision = 0.45 }), temper = -0.6, needs = { moonwater = 1 }, desc = "Takes the wildness out of almost anything.", glyph = { { 0.7, 0.1 }, { 0.35, 0.25 }, { 0.22, 0.5 }, { 0.35, 0.76 }, { 0.7, 0.9 }, { 0.5, 0.5 }, { 0.7, 0.1 } } },
	{ id = "crown", name = "Crown", stage = 5, aff = aff({ power = 0.5, luck = 0.5 }), temper = 0.35, needs = { brass = 1 }, desc = "Vulgar, loud, and worth every penny.", glyph = { { 0.1, 0.8 }, { 0.14, 0.25 }, { 0.34, 0.55 }, { 0.5, 0.12 }, { 0.66, 0.55 }, { 0.86, 0.25 }, { 0.9, 0.8 }, { 0.1, 0.8 } } },
}
Items.handles = {
	{ id = "bare", name = "Bare", stage = 1, aff = aff({}), temper = 0, grade = 0, desc = "Splinters included." },
	{ id = "cord", name = "Cord-wrapped", stage = 1, aff = aff({ care = 0.12, nature = 0.12 }), temper = -0.12, grade = 1.5, needs = { rope = 1 }, desc = "For nervous hands." },
	{ id = "resin", name = "Resin grip", stage = 1, aff = aff({ mischief = 0.12, luck = 0.12 }), temper = 0.05, grade = 2, needs = { resin = 1 }, desc = "You will never drop it. You may never put it down." },
	{ id = "brass", name = "Brass-capped", stage = 2, aff = aff({ precision = 0.15, power = 0.1 }), temper = 0, grade = 3.5, needs = { brass = 1 }, desc = "Adds weight, dignity, and a small dent in the table." },
	{ id = "carved", name = "Carved spiral", stage = 4, aff = aff({ precision = 0.12, mischief = 0.12 }), temper = -0.05, grade = 5, needs = { brass = 1, resin = 1 }, desc = "Two evenings' work that everyone will mistake for a screw." },
}
-- wand patterns: the SHAPE of a wand, learned as recipes, never bought (docs/drafts/CRAFTING.md, approved 28 Dec). Owner: crafting. ------------------------
-- learn = {} from the start | {stage=n} | {sold=n} | {duels=n} | {job=id} | {fine=1}; ch = the shop it belongs to (two shops later it turns up by itself)
-- art = false: the model is not finished, so nobody can learn or make it yet. When wand_x and wand_x_fine exist, set art = true and nothing else.
-- grip = the old handle that looks most like it (for views that draw a handle)
Items.patternRows = { -- finish: added to the best grade; wood: lowest wood tier that holds the shape
	{ name = "Sticks", finish = 0, wood = 0 }, { name = "Trade", finish = 1.5, wood = 1 }, { name = "Country", finish = 3, wood = 2 },
	{ name = "Fine", finish = 4, wood = 3 }, { name = "High", finish = 5, wood = 4 }, { name = "Masterwork", finish = 6, wood = 5 },
}
Items.patterns = {
	{ id = "twig", name = "Street Twig", noun = "Twig", row = 1, ch = 1, model = "wand_a", art = true, len = 9, grip = "bare", aff = aff({ nature = 0.1 }), temper = 0, turns = 1, needs = {}, learn = {}, desc = "It fell off a tree. You have improved it slightly.",
		trick = "Sell one, and the whole road hears that we have something for everybody.", weak = "When it has thrown its own end, there is less of it for a while.", story = { "The first one went to an old man, who held it as if it were glass.", "Every shop on Lantern Lane began with one of these. Nobody kept theirs." } },
	{ id = "butter", name = "Butter-Knife", noun = "Butter-Knife", row = 1, ch = 1, model = "wand_b", art = true, len = 10, grip = "cord", aff = aff({ luck = 0.2 }), temper = 0.05, turns = 1, needs = {}, learn = { sold = 1 }, desc = "Five flat sides, none of them on speaking terms.",
		trick = "Opens the morning log clean: one good length more than you earned.", weak = "Six paces. Past that it is a stick.", story = { "Whittled at a kitchen table, with the knife that was there.", "There is still butter in the grain, if you know where to look." } },
	{ id = "chair", name = "Chair Leg", noun = "Chair Leg", row = 2, ch = 1, model = "wand_c", art = true, len = 13, grip = "bare", aff = aff({ power = 0.35 }), temper = 0.1, turns = 2, needs = {}, maker = "Corbin Ashlar", learn = { job = "oak" }, desc = "Was holding up an uncle until Tuesday.", gift = { haggle = 0.2 },
		trick = "Somebody tired sits down on it, and stops arguing about the price.", weak = "You stand still while it swings.", story = { "Corbin Ashlar made chairs until somebody asked him for a wand.", "His last chair stands in the boarded shop, on three legs." } },
	{ id = "penny", name = "Penny Wand", noun = "Penny Wand", row = 2, ch = 2, model = "wand_k", art = true, len = 9, grip = "bare", aff = aff({ care = 0.2, precision = 0.2 }), temper = -0.1, turns = 2, needs = {}, maker = "Isolde Farthing", learn = { stage = 2 }, desc = "A penny each, and worth two.",
		trick = "Every morning there is a penny or two under the counter.", weak = "Small blows: armour shrugs them off.", story = { "Isolde Farthing sold a wand for a penny to any child who could carry it home.", "Under her sign hang nine pennies on a string. She was waiting for the tenth." } },
	{ id = "twins", name = "Twin Shoots", noun = "Twin Shoots", row = 2, ch = 2, model = "wand_d", art = true, len = 11, grip = "cord", aff = aff({ luck = 0.25, nature = 0.25 }), temper = 0, turns = 3, needs = {}, maker = "Jethro Sallow", learn = { job = "wood" }, desc = "There was only ever one Sallow. He made these in pairs.",
		trick = "A second wand out of the same branch comes more often.", weak = "Only at one distance do both of them hit.", story = { "The sign said Sallow and Sallow. There was one pair of spectacles.", "He always laid the table for two, and always made the other one's wand first." } },
	{ id = "left", name = "Left-Hander", noun = "Left-Hander", row = 2, ch = 2, model = "wand_l", art = true, len = 11, grip = "resin", aff = aff({ mischief = 0.35 }), temper = 0.1, turns = 3, needs = { resin = 1 }, maker = "Marcus Thole", learn = { job = "bridge" }, desc = "The grip twists the other way, and so does the magic.", gift = { bag = 1 },
		trick = "It reaches the pocket nobody else can find: one more thing comes home from a night.", weak = "You have to aim beside them.", story = { "Marcus Thole had a right hand. He never said what he had done with it.", "The glove under his sign is a left one. It is worn through at the thumb." } },
	{ id = "fern", name = "Fern Crook", noun = "Fern Crook", row = 3, ch = 3, model = "wand_e", art = true, len = 12, grip = "carved", aff = aff({ nature = 0.35, care = 0.1 }), temper = -0.15, turns = 3, needs = {}, maker = "Annis Greenhalgh", learn = { stage = 3 }, desc = "Uncurls a little in spring.", gift = { patience = 0.2 },
		trick = "The shop smells of rain on leaves, and nobody is in such a hurry.", weak = "Roots take a moment. Who keeps moving is never caught.", story = { "Annis Greenhalgh planted a stick by her back door, for a joke.", "It is taller than the shop now. It leans toward the lamp." } },
	{ id = "acorn", name = "Acorn Knuckles", noun = "Acorn Knuckles", row = 3, ch = 3, model = "wand_f", art = true, len = 11, grip = "brass", aff = aff({ luck = 0.35 }), temper = -0.05, turns = 4, needs = { brass = 1 }, maker = "Old Mother Pell", learn = { job = "glade" }, desc = "Sold by weight.",
		trick = "One is always planted by the door: every third morning there is a length of oak.", weak = "They wait for somebody who moves. Stand still, and they only look at you.", story = { "Old Mother Pell threw one over her shoulder each time she sold a wand.", "There is an oak in the middle of Lantern Lane. Nobody remembers it being planted." } },
	{ id = "point", name = "Marrow's Balance", noun = "Balance", row = 3, ch = 3, model = "wand_m", art = true, len = 10, grip = "brass", aff = aff({ precision = 0.4 }), temper = -0.05, turns = 3, needs = { brass = 1 }, maker = "Theodora Marrow", learn = { fine = 1 }, desc = "Lies across one finger and stays there." },
	{ id = "barrow", name = "Barrow Bell", noun = "Barrow Bell", row = 3, ch = 3, model = "wand_n", art = true, len = 12, grip = "cord", aff = aff({ care = 0.35 }), temper = -0.2, turns = 4, needs = { rope = 1 }, maker = "Dob Carraway", learn = { sold = 30 }, desc = "Something inside it rings when you mean well." },
	{ id = "cat", name = "Cat's Tail", noun = "Cat's Tail", row = 3, ch = 3, model = "wand_o", art = true, len = 13, grip = "resin", aff = aff({ mischief = 0.3, precision = 0.1 }), temper = 0.1, turns = 4, needs = { resin = 1 }, maker = "Hobart Quince", learn = { sold = 45 }, desc = "Designed by the nephew. The nephew was a cat." },
	{ id = "duel", name = "Duellist", noun = "Duellist", row = 4, ch = 4, model = "wand_g", art = true, len = 11, grip = "brass", aff = aff({ power = 0.25, precision = 0.3 }), temper = 0.05, turns = 4, needs = { brass = 1 }, maker = "Septima Vane", learn = { stage = 4 }, desc = "Do not ask the price first." },
	{ id = "song", name = "Songbird", noun = "Songbird", row = 4, ch = 4, model = "wand_p", art = true, len = 10, grip = "brass", aff = aff({ care = 0.3, luck = 0.2 }), temper = -0.2, turns = 5, needs = { brass = 1 }, maker = "Perpetua Glim", learn = { job = "church" }, desc = "She sang while she cut it. It has not stopped." },
	{ id = "thorn", name = "Thorn", noun = "Thorn", row = 4, ch = 4, model = "wand_h", art = true, len = 13, grip = "resin", aff = aff({ power = 0.3, mischief = 0.25 }), temper = 0.3, turns = 5, needs = { resin = 1 }, learn = { duels = 1 }, desc = "Nobody signed this one." },
	{ id = "mina", name = "The Wilhelmina", noun = "Wilhelmina", row = 5, ch = 5, model = "wand_q", art = true, len = 12, grip = "carved", aff = aff({ care = 0.25, precision = 0.25 }), temper = -0.15, turns = 5, needs = { brass = 1 }, maker = "Wilhelmina Wick", learn = { stage = 5 }, desc = "She did the carving. He says so at last." },
	{ id = "cathedral", name = "Cathedral", noun = "Cathedral", row = 5, ch = 5, model = "wand_i", art = true, len = 14, grip = "brass", aff = aff({ power = 0.3, care = 0.2 }), temper = 0, turns = 6, needs = { brass = 1 }, maker = "Wilhelmina Wick", learn = { job = "cliffs" }, desc = "The last one sold with Ambrose's name on it." },
	{ id = "inside", name = "Inside Job", noun = "Inside Job", row = 5, ch = 5, model = "wand_r", art = true, len = 11, grip = "carved", aff = aff({ precision = 0.25, mischief = 0.25 }), temper = 0, turns = 5, needs = { brass = 1 }, maker = "Lucius Ffoulkes", learn = { sold = 110 }, desc = "Signed inside, where nobody would look." },
	{ id = "master", name = "Our Masterwork", noun = "Masterwork", row = 6, ch = 6, model = "wand_j", art = true, len = 12, grip = "carved", aff = aff({ care = 0.12, power = 0.12, precision = 0.12, luck = 0.12, nature = 0.12, mischief = 0.12 }), temper = -0.05, turns = 6, needs = { brass = 1, moonwater = 1 }, learn = { job = "dragon" }, desc = "No maker's mark on the back. There is a space for yours." },
	-- THE FIFTY (talk/12_WANDS.md, owner: wands). step = the step of luck it belongs to (Luck.RARITY), home = the wood and core it is made of seven times in ten, gift = what it does for the shop while somebody carries it
	-- (the keys of the upgrades: Economy.effect), trick, weak, story = said on its page. Its fight: WandArts.kinds
	{ id = "candle", name = "Candle-End", noun = "Candle-End", row = 1, ch = 1, model = "wand_s", art = true, len = 9, grip = "cord", aff = aff({ care = 0.2 }), temper = 0, turns = 1, needs = {}, learn = { day = 2 }, desc = "The candle won.",
		trick = "It burns. Whoever carries it needs no lantern.", weak = "A block puts it out for three seconds.", story = { "Ambrose pushed a candle down its holder with this, every night for a year.", "One night it came up lit. He did not tell anybody. He told Pip." } },
	{ id = "spoon", name = "Porridge Spoon", noun = "Spoon", row = 1, ch = 1, model = "wand_t", art = true, len = 10, grip = "bare", aff = aff({ care = 0.3 }), temper = -0.1, turns = 2, needs = {}, learn = { sold = 3 }, desc = "Ash, and boiled ten thousand times.",
		trick = "Stirs the tea: once a day, somebody who has had enough of waiting finds he has not.", weak = "So slow in the air that anybody can walk out from under it.", story = { "The Bent Twig fed its apprentices before it taught them anything.", "Fifteen years in a drawer, and it still smells of a warm kitchen." } },
	{ id = "whistle", name = "Tin Whistle", noun = "Whistle", row = 1, ch = 1, model = "wand_u", art = true, len = 11, grip = "resin", aff = aff({ mischief = 0.3 }), temper = 0.1, turns = 2, needs = {}, learn = { cart = 2 }, desc = "Out of tune in a way people remember.", gift = { customers = 1 },
		trick = "One blast down the road before you open, and one more customer comes.", weak = "It hardly hurts. You cannot hit a man with a tune.", story = { "On the Quiet Night one tune was heard on Lantern Lane, and then half of it.", "Somebody bored six holes in an ash stick to remember the first half." } },
	{ id = "peg", name = "Tent Peg", noun = "Peg", row = 1, ch = 1, model = "wand_v", art = true, len = 8, grip = "cord", aff = aff({ power = 0.3 }), temper = 0.05, turns = 2, needs = {}, learn = { cart = 2 }, desc = "Hit on the head for forty summers.", gift = { robbery = 0.3 },
		trick = "Holds the cart down: what is nailed to the ground is hard to steal from.", weak = "Its block stands where you put it. Walk away, and you have none.", story = { "Dob Carraway's barrow never rolled, not on the steepest yard of Fish Steps.", "They found the barrow after the Quiet Night. It was still pegged." } },
	{ id = "broom", name = "Hearth Besom", noun = "Besom", row = 2, ch = 1, model = "wand_w", art = true, len = 12, grip = "cord", aff = aff({ care = 0.2, nature = 0.15 }), temper = -0.1, turns = 3, needs = {}, learn = { cart = 2 }, desc = "Ninety twigs, and two of them in bud.", gift = { offer = 0.04 },
		trick = "Sweeps up before you open, by itself. People pay a little more in a tidy shop.", weak = "It never lands one blow worth the name.", story = { "Annis Greenhalgh's apprentice swept her floor the night she vanished.", "He swept until morning. There was no dust, and he could not stop." } },
	{ id = "quill", name = "Clerk's Quill", noun = "Quill", row = 1, ch = 1, model = "wand_x", art = true, len = 11, grip = "bare", aff = aff({ precision = 0.3 }), temper = -0.05, turns = 2, needs = {}, learn = { cart = 3 }, desc = "Inked to the second knuckle.", gift = { pay = 0.1 },
		trick = "Reads the small print: the certificate pays a little more.", weak = "Turn to somebody else, and it starts again from nothing.", story = { "The Guild had a clerk once, and the clerk had a quill. It signed for thirteen shops.", "The hand that wrote with it last pressed too hard on the V." } },
	{ id = "rolling", name = "Rolling Pin", noun = "Rolling Pin", row = 2, ch = 1, model = "wand_y", art = true, len = 11, grip = "bare", aff = aff({ power = 0.25, care = 0.15 }), temper = 0, turns = 3, needs = {}, learn = { cart = 3 }, desc = "Forty years of flour in the grain.", gift = { skill_carve = 0.06 },
		trick = "Flattens what the knife got wrong: carving goes a little better.", weak = "What rolls stops at the first step.", story = { "Mother Pell sold wands by weight and buns by the dozen, off the same table.", "The buns were never found either." } },
	{ id = "crook", name = "Goose Crook", noun = "Crook", row = 2, ch = 1, model = "wand_z", art = true, len = 13, grip = "bare", aff = aff({ nature = 0.25, care = 0.15 }), temper = -0.05, turns = 3, needs = {}, learn = { cart = 3 }, desc = "Worn bright on the inside, by geese.",
		trick = "Once a day, it fetches back somebody who has had enough and is walking off.", weak = "What it pulls arrives angry.", story = { "Greenhalgh's geese still come to the back door of the shop at dusk.", "Nobody has fed them there for fifteen years. They look at the door, and go." } },
	{ id = "lamp", name = "Lamplighter", noun = "Lamplighter", row = 2, ch = 2, model = "wand_aa", art = true, len = 14, grip = "cord", aff = aff({ care = 0.2, precision = 0.15 }), temper = -0.05, turns = 3, needs = {}, learn = { stage = 2 }, desc = "It has lit a whole street, and put it out again.",
		trick = "On the map, it shows what lies under each old sign that you have not lit yet.", weak = "The light is on you as well: blows find you a little harder.", story = { "The man who lit Lantern Lane went round at ten that night, as always.", "In the morning every lamp was out, and his pole stood by the thirteenth." } },
	{ id = "key", name = "Latchkey", noun = "Latchkey", row = 2, ch = 2, model = "wand_ab", art = true, len = 12, grip = "brass", aff = aff({ precision = 0.3, mischief = 0.1 }), temper = 0, turns = 3, needs = {}, learn = { lamps = 1 }, desc = "It fits something.", gift = { night = 30 },
		trick = "It knows a short way home: the night lasts half a minute longer.", weak = "Turned out of order, it jams.", story = { "Under Vane's sign hangs a key, and no lock. This is the other half of the joke.", "Septima Vane locked thirteen doors that night, from the outside. She was asked to." } },
	{ id = "knot", name = "Granny Knot", noun = "Knot", row = 2, ch = 2, model = "wand_ac", art = true, len = 11, grip = "cord", aff = aff({ care = 0.25, luck = 0.1 }), temper = -0.1, turns = 3, needs = {}, learn = { orders = 1 }, desc = "Eleven times round, and through itself.",
		trick = "Holds together what wants to burst: once a day, a wand that would have blown up does not.", weak = "It ties his feet and not his hands.", story = { "Ambrose tied this one the week after. He needed something to do with his hands.", "Eleven knots. He could not bring himself to tie the other two." } },
	{ id = "hinge", name = "The Hinge", noun = "Hinge", row = 3, ch = 2, model = "wand_ad", art = true, len = 11, grip = "brass", aff = aff({ power = 0.2, mischief = 0.2 }), temper = 0.1, turns = 4, needs = {}, learn = { cart = 3 }, desc = "Open. For now.", gift = { wards = 1 },
		trick = "Hung on the door at night it shuts by itself, on whoever should not be there.", weak = "Open, it stops only half a blow.", story = { "It came off the door of the first shop that closed. Nobody had opened that door.", "It still closes, a little, when somebody says his name." } },
}
Items.pattern = {}
local HOME = { -- { step of luck, wood, core }
	twig = { 1, "twig", "none" }, butter = { 1, "ash", "none" }, penny = { 1, "ash", "feather" }, chair = { 2, "oak", "whisker" }, twins = { 2, "birch", "feather" }, left = { 2, "ash", "whisker" }, fern = { 3, "willow", "whisker_given" }, acorn = { 3, "oak", "whisker_given" }, point = { 3, "birch", "whisker_given" }, barrow = { 3, "heartwood", "whisker_given" }, cat = { 3, "birch", "whisker" }, duel = { 4, "yew", "unicorn_taken" }, song = { 4, "willow", "unicorn_given" }, thorn = { 4, "yew", "unicorn_taken" }, mina = { 5, "stormpine", "phoenix" }, cathedral = { 5, "stormpine", "phoenix" }, inside = { 5, "yew", "serpent" }, master = { 6, "emberwood", "dragon_cinder" }, candle = { 1, "twig", "feather" }, spoon = { 1, "ash", "none" }, whistle = { 1, "ash", "none" }, peg = { 1, "twig", "none" }, broom = { 2, "birch", "feather" }, quill = { 1, "ash", "feather" }, rolling = { 2, "oak", "whisker" }, crook = { 2, "ash", "feather" }, lamp = { 2, "ash", "feather" }, key = { 2, "oak", "feather" }, knot = { 2, "birch", "whisker" }, hinge = { 3, "oak", "whisker" },
}
local JOBNAME = { oak = "The Falling Oak", wood = "The Walking Wood", bridge = "The Bridge Troll", glade = "The Unicorn's Trial", church = "The Drowned Bell", cliffs = "The Last Ember", dragon = "The Dragon" }
for _, p in Items.patterns do
	Items.pattern[p.id] = p
	local row, l = Items.patternRows[p.row], p.learn
	p.finish, p.rowName = row.finish, row.name
	local q = HOME[p.id]
	if q then p.step, p.home = q[1], { wood = q[2], core = q[3] } end
	p.how = if l.stage then "Move into the next kind of shop" elseif l.job then "Night job: " .. JOBNAME[l.job] elseif l.duels then "Win a duel at your own counter" elseif l.fine then "Make your first Fine wand"
		elseif l.lamps then (if l.lamps == 1 then "Light the lamp of a dead shop" else `Light the lamps of {l.lamps} dead shops`) elseif l.orders then (if l.orders == 1 then "Fill an order for the Guild" else `Fill {l.orders} orders for the Guild`)
		elseif l.cart then (if l.cart == 2 then "Buy the market cart" else "Buy the wagon") elseif l.day then "Open again tomorrow"
		elseif l.sold == 1 then "Sell your first wand" elseif l.sold then `Sell {l.sold} wands` else "You have always known this one"
end
-- shop stages -----------------------------------------------------------------------------------------------
Items.stages = {
	{ id = 1, name = "The forest road", cost = 0, desc = "One handcart, one stool, one bag of twigs.", unlocks = { "A light on the forest road" } },
	{ id = 2, name = "The wagon in Lantern Lane", cost = 30, desc = "A pitch in town, and thirteen dead shops to look at. Somebody has to be the first light.", unlocks = { "New faces in the queue", "The bridge at night" } },
	{ id = 3, name = "The shop on the Lane", cost = 260, desc = "A door of our own, a workshop behind it and a hall of shelves. Mind the third floorboard.", unlocks = { "Neighbours", "Back-room workshop" } },
	{ id = 4, name = "The second room", cost = 750, desc = "We knock through the wall: more shelves, a chair to try a wand in, and a vault underneath.", unlocks = { "Vault", "Finer customers" } },
	{ id = 5, name = "Two floors", cost = 1700, desc = "The stairs lead somewhere at last.", unlocks = { "An assistant", "Fitting room" } },
	{ id = 6, name = "Grand emporium", cost = 3600, desc = "Balconies, moving ladders and a dragon hung from the ceiling.", unlocks = { "The Emporium" } },
}
-- upgrades: effect = {key=amount}; core adds them up with Economy.effect(key) ------------------------------------
-- the carts of the forest road (talk/09_LADDER.md): bought in order, each a map of its own (Items.roads), drawn up as soon as it is paid for. The wagon is what goes to town
Items.roads = { "Area_road", "Area_road2", "Area_road3" }
function Items.cart(upgrades: any): number return if upgrades and upgrades.cart3 then 3 elseif upgrades and upgrades.cart2 then 2 else 1 end
Items.upgrades = {
	{ id = "cart2", name = "The market cart", cost = 16, stage = 1, only = 1, effect = { patience = 0.1 }, desc = "A roof over the counter. New things to put in a wand, and more luck." },
	{ id = "cart3", name = "The wagon", cost = 28, stage = 1, only = 1, after = "cart2", effect = { customers = 1 }, desc = "Four wheels and a hatch. It can go to town. New wands to make, more luck." },
	{ id = "whetstone", name = "Proper whetstone", cost = 22, stage = 1, effect = { skill_carve = 0.07 }, desc = "The knife stops chewing and starts cutting. Easier carving." },
	{ id = "sandwich_board", name = "Sandwich board", cost = 34, stage = 1, effect = { customers = 1 }, desc = "WANDS. Pip insisted on the full stop. One more customer a day." },
	{ id = "teapot", name = "Chipped teapot", cost = 28, stage = 1, effect = { patience = 0.25 }, desc = "People will wait a long time for tea, even this tea." },
	{ id = "cushion", name = "Velvet wand cushion", cost = 60, stage = 2, effect = { haggle = 0.25 }, desc = "The same twig, but on velvet. Customers haggle more kindly." },
	{ id = "satchel", name = "Bottomless-ish satchel", cost = 75, stage = 2, effect = { bag = 2 }, desc = "Two more pockets at night. The third one bites." },
	{ id = "lantern_oil", name = "Whale-free lantern oil", cost = 90, stage = 2, effect = { night = 60 }, desc = "One more minute before dawn." },
	{ id = "loupe", name = "Clerk's loupe", cost = 150, stage = 3, effect = { offer = 0.04 }, desc = "Customers may look at the joins up close. They pay for what they can see." },
	{ id = "quilted_coat", name = "Quilted night coats", cost = 180, stage = 3, effect = { hp = 25 }, desc = "Padded against claws, branches and remarks. You last longer at night." },
	{ id = "cat_basket", name = "Basket for the cat", cost = 120, stage = 3, effect = { cat = 1, patience = 0.1 }, desc = "He has moved in. People forget that they are waiting. So does he." },
	{ id = "vault_lock", name = "Seven-lever vault lock", cost = 420, stage = 4, effect = { robbery = 0.7 }, desc = "Burglars get three levers in and lose heart." },
	{ id = "owl_post", name = "Owl post box", cost = 480, stage = 4, effect = { orders = 1 }, desc = "Commissions come more often, and pay better." },
	{ id = "window_display", name = "Window display", cost = 560, stage = 4, effect = { customers = 1, offer = 0.04 }, desc = "A heron holding your third-best wand. One more customer, better prices." },
	{ id = "brack_whistle", name = "Brack's second whistle", cost = 340, stage = 4, effect = { robbery = 0.2 }, desc = "One blast of it, and nobody on the Lane has thought about your till since." },
	{ id = "assistant_training", name = "Lessons for the assistant", cost = 950, stage = 5, effect = { assistant = 1 }, desc = "Now holds the knife by the right end. Better wands each dawn." },
	{ id = "treadle_lathe", name = "Treadle lathe", cost = 1200, stage = 5, effect = { skill_carve = 0.05, skill_core = 0.05, skill_bind = 0.05, skill_flick = 0.05 }, desc = "Steadier hands, by way of tired feet." },
	{ id = "door_charms", name = "Iron door charms", cost = 1000, stage = 5, effect = { wards = 1 }, desc = "Curses slide off. Raiders arrive one fewer and already sneezing." },
	{ id = "gilded_sign", name = "Gilded sign", cost = 2400, stage = 6, effect = { offer = 0.1 }, desc = "People pay more under gold leaf. It is a sort of weather." },
	{ id = "first_aid", name = "Mother Tansy's shelf", cost = 1900, stage = 6, effect = { hp = 25, night = 60 }, desc = "You last longer at night, and the night lasts longer. Mind the ninth jar." },
	{ id = "guild_ledger", name = "Ledger with a lock", cost = 2800, stage = 6, effect = { pay = 0.3 }, desc = "The certificate pays better when the sums are legible." },
	{ id = "lamp", name = "Light a lamp on Lantern Lane", cost = 1500, stage = 6, effect = { offer = 0.02, rep = 4 }, repeatable = 1.35, desc = "One of the dead ones. The street remembers who lit it." },
}
-- supplies sold through the catalogue; max = per day. Only what does something: since luck makes the wand (30 Dec) rope, resin, brass and moonwater were good for nothing, and sold all the same until 2 Jan
Items.supplies = {
	{ id = "s_ash", mat = "ash", n = 2, cost = 8, stage = 1, max = 4, name = "Two lengths of ash" },
	{ id = "s_feather", mat = "feather", n = 2, cost = 9, stage = 1, max = 4, name = "Two owl feathers" },
	{ id = "s_jam", mat = "jam", n = 1, cost = 7, stage = 2, max = 2, name = "A pot of plum jam" },
	{ id = "s_birch", mat = "birch", n = 2, cost = 26, stage = 2, max = 3, name = "Two lengths of birch" },
	{ id = "s_oak", mat = "oak", n = 2, cost = 28, stage = 2, max = 3, name = "Two lengths of oak" },
	{ id = "s_willow", mat = "willow", n = 2, cost = 64, stage = 3, max = 3, name = "Two lengths of willow" },
	{ id = "s_whisker", mat = "whisker", n = 1, cost = 48, stage = 4, max = 3, name = "A whisker, no questions" },
	{ id = "s_yew", mat = "yew", n = 1, cost = 70, stage = 4, max = 4, name = "A length of churchyard yew" },
	{ id = "s_serpent", mat = "serpent", n = 1, cost = 210, stage = 5, max = 3, name = "A scale in wet paper" },
	{ id = "s_stormpine", mat = "stormpine", n = 1, cost = 190, stage = 6, max = 4, name = "A length of stormpine" },
	{ id = "s_phoenix", mat = "phoenix", n = 1, cost = 380, stage = 6, max = 3, name = "One plume, in an oven glove" },
}
-- words for wand names, picked by temper and strongest affinity (data, not prose)
Items.nameWords = {
	gentle = { "Patient", "Drowsy", "Soft-spoken", "Kindly" }, wild = { "Bristling", "Unruly", "Quarrelsome", "Furious" },
	care = { "Tender", "Mending", "Motherly" }, power = { "Thundering", "Stout", "Heavy-handed" }, precision = { "Exact", "Particular", "Needle-eyed" },
	luck = { "Lucky", "Winking", "Fourth-leaf" }, nature = { "Mossy", "Green", "Rain-fed" }, mischief = { "Sly", "Sideways", "Giggling" },
}
Items.tierNames = { "Dud", "Poor", "Decent", "Fine", "Superb", "Masterpiece" }
local function index(list)
	local r = {}
	for _, e in list do r[e.id] = e end
	return r
end
Items.rune, Items.handle, Items.upgrade, Items.supply = index(Items.runes), index(Items.handles), index(Items.upgrades), index(Items.supplies)
-- everything one wand uses up: {[matId]=n}; design = {wood, core, rune, pattern} (or the old handle)
function Items.costOf(design): { [string]: number }
	local r = {}
	local function use(id, n) if id and id ~= "none" then r[id] = (r[id] or 0) + n end end
	use(design.wood, 1)
	use(design.core, 1)
	for id, n in (Items.rune[design.rune] or {}).needs or {} do use(id, n) end
	local p = Items.pattern[design.pattern]
	for id, n in (p or Items.handle[design.handle] or {}).needs or {} do use(id, n) end
	return r
end
-- is this wood strong enough for that shape?
function Items.holds(wood: string, pattern: string): boolean
	local w, p = M[wood], Items.pattern[pattern]
	if not w or w.kind ~= "wood" or not p then return false end
	local need = Items.patternRows[p.row].wood
	return need == 0 or (wood ~= "twig" and w.tier >= need)
end
function Items.weakest(pattern: string): string -- the name of the first wood that holds it
	for _, id in Items.woods do if Items.holds(id, pattern) then return M[id].name end end
	return "?"
end
function Items.patternState(id: string, known: any): string
	local p = Items.pattern[id]
	return if not p or not p.art then "hidden" elseif known and known[id] then "known" else "locked"
end
-- how far along a pattern is that is learned by counting. flags = State.flags
function Items.patternProgress(p, flags): (number?, number?)
	local l = p.learn
	if l.sold then return math.min(flags.sold or 0, l.sold), l.sold end
	if l.orders then return math.min(flags.guildOrders or 0, l.orders), l.orders end
	if l.duels then return math.min(flags.duels or 0, l.duels), l.duels end
	return nil, nil
end
-- has the shop earned it? (art or not). A third try at a night job always finds it; two shops later it turns up by itself
-- more = { day, cart }: the day it is, and which of the three carts of the forest road is ours (Items.cart; in town all three are behind us)
function Items.patternEarned(p, flags, stage: number, more: any?): boolean
	local l = p.learn
	local job = l.job and (flags.missions or {})[l.job]
	if l.lamps or l.orders or l.quiet then -- these do not turn up by themselves two shops later: a dead shop has to be found
		local n = 0
		for i = 1, 13 do if flags.makers and flags.makers["m" .. i] then n += 1 end end
		return l.lamps ~= nil and n >= l.lamps or l.orders ~= nil and (flags.guildOrders or 0) >= l.orders
	end
	return next(l) == nil or p.ch <= stage - 2 or (l.cart ~= nil and (stage >= 2 or more ~= nil and (more.cart or 1) >= l.cart)) or (l.day ~= nil and more ~= nil and (more.day or 1) >= l.day) or (l.stage ~= nil and stage >= l.stage) or (l.sold ~= nil and (flags.sold or 0) >= l.sold) or (l.duels ~= nil and (flags.duels or 0) >= l.duels)
		or (p.maker ~= nil and stage >= p.ch and (flags.taught or {})[p.maker] == true) -- its maker's lamp has been lit (Shared/DayMakers, day)
		or (l.fine ~= nil and flags.fine == true) or (job ~= nil and ((job.n or 0) >= 1 or (job.tries or 0) >= 3))
end
return Items
