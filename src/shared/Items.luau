--!nonstrict
-- Materials, runes, handles, shop stages, upgrades, supplies, tools. Pure data (loads in Lune). Owner: core.
-- Items.materials[id] = {id, name, kind="wood"|"core"|"misc", tier=1..6, q=0..1 quality, aff, temper, color="#", desc, area, wild? , given?}
local Items = {}
-- JAMIE, 28 Dec 18:50: "I've made the decision to get rid of the anomalies completely, focus way more into the other aspects of the game such as progression and the
-- wand making and selling and the night time." So: no customer is a dark wizard, there are no tests to run on them and nobody to ring the watch for. This one switch
-- turns the whole of that off wherever it is read (CaseGen, toolsFor below, server/Customers, server/Game, UI/Customer). The machinery behind it is still in the files,
-- to be cut out by its owners; nothing may switch this back on without Jamie's word.
Items.anomalies = false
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
-- learn = {} from the start | {stage=n} | {sold=n} | {caught=n} | {job=id} | {fine=1}; ch = the shop it belongs to (two shops later it turns up by itself)
-- art = false: the model is not finished, so nobody can learn or make it yet. When wand_x and wand_x_fine exist, set art = true and nothing else.
-- grip = the old handle that looks most like it (for views that draw a handle); shady = a shape the Hushed like to ask for
Items.patternRows = { -- finish: added to the best grade; wood: lowest wood tier that holds the shape
	{ name = "Sticks", finish = 0, wood = 0 }, { name = "Trade", finish = 1.5, wood = 1 }, { name = "Country", finish = 3, wood = 2 },
	{ name = "Fine", finish = 4, wood = 3 }, { name = "High", finish = 5, wood = 4 }, { name = "Masterwork", finish = 6, wood = 5 },
}
Items.patterns = {
	{ id = "twig", name = "Street Twig", noun = "Twig", row = 1, ch = 1, model = "wand_a", art = true, len = 9, grip = "bare", aff = aff({ nature = 0.1 }), temper = 0, turns = 1, needs = {}, learn = {}, desc = "It fell off a tree. You have improved it slightly." },
	{ id = "butter", name = "Butter-Knife", noun = "Butter-Knife", row = 1, ch = 1, model = "wand_b", art = true, len = 10, grip = "cord", aff = aff({ luck = 0.2 }), temper = 0.05, turns = 1, needs = {}, learn = { sold = 1 }, desc = "Five flat sides, none of them on speaking terms." },
	{ id = "chair", name = "Chair Leg", noun = "Chair Leg", row = 2, ch = 1, model = "wand_c", art = true, len = 13, grip = "bare", aff = aff({ power = 0.35 }), temper = 0.1, turns = 2, needs = {}, maker = "Corbin Ashlar", shady = true, learn = { job = "oak" }, desc = "Was holding up an uncle until Tuesday." },
	{ id = "penny", name = "Penny Wand", noun = "Penny Wand", row = 2, ch = 2, model = "wand_k", art = false, len = 9, grip = "bare", aff = aff({ care = 0.2, precision = 0.2 }), temper = -0.1, turns = 2, needs = {}, maker = "Isolde Farthing", learn = { stage = 2 }, desc = "A penny each, and worth two." },
	{ id = "twins", name = "Twin Shoots", noun = "Twin Shoots", row = 2, ch = 2, model = "wand_d", art = true, len = 11, grip = "cord", aff = aff({ luck = 0.25, nature = 0.25 }), temper = 0, turns = 3, needs = {}, maker = "Jethro Sallow", learn = { job = "wood" }, desc = "There was only ever one Sallow. He made these in pairs." },
	{ id = "left", name = "Left-Hander", noun = "Left-Hander", row = 2, ch = 2, model = "wand_l", art = false, len = 11, grip = "resin", aff = aff({ mischief = 0.35 }), temper = 0.1, turns = 3, needs = { resin = 1 }, maker = "Marcus Thole", learn = { job = "bridge" }, desc = "The grip twists the other way, and so does the magic." },
	{ id = "fern", name = "Fern Crook", noun = "Fern Crook", row = 3, ch = 3, model = "wand_e", art = true, len = 12, grip = "carved", aff = aff({ nature = 0.35, care = 0.1 }), temper = -0.15, turns = 3, needs = {}, maker = "Annis Greenhalgh", learn = { stage = 3 }, desc = "Uncurls a little in spring." },
	{ id = "acorn", name = "Acorn Knuckles", noun = "Acorn Knuckles", row = 3, ch = 3, model = "wand_f", art = true, len = 11, grip = "brass", aff = aff({ luck = 0.35 }), temper = -0.05, turns = 4, needs = { brass = 1 }, maker = "Old Mother Pell", learn = { job = "glade" }, desc = "Sold by weight." },
	{ id = "point", name = "Marrow's Balance", noun = "Balance", row = 3, ch = 3, model = "wand_m", art = false, len = 10, grip = "brass", aff = aff({ precision = 0.4 }), temper = -0.05, turns = 3, needs = { brass = 1 }, maker = "Theodora Marrow", learn = { fine = 1 }, desc = "Lies across one finger and stays there." },
	{ id = "barrow", name = "Barrow Bell", noun = "Barrow Bell", row = 3, ch = 3, model = "wand_n", art = false, len = 12, grip = "cord", aff = aff({ care = 0.35 }), temper = -0.2, turns = 4, needs = { rope = 1 }, maker = "Dob Carraway", learn = { sold = 30 }, desc = "Something inside it rings when you mean well." },
	{ id = "cat", name = "Cat's Tail", noun = "Cat's Tail", row = 3, ch = 3, model = "wand_o", art = false, len = 13, grip = "resin", aff = aff({ mischief = 0.3, precision = 0.1 }), temper = 0.1, turns = 4, needs = { resin = 1 }, maker = "Hobart Quince", shady = true, learn = { sold = 45 }, desc = "Designed by the nephew. The nephew was a cat." },
	{ id = "duel", name = "Duellist", noun = "Duellist", row = 4, ch = 4, model = "wand_g", art = true, len = 11, grip = "brass", aff = aff({ power = 0.25, precision = 0.3 }), temper = 0.05, turns = 4, needs = { brass = 1 }, maker = "Septima Vane", shady = true, learn = { stage = 4 }, desc = "Do not ask the price first." },
	{ id = "song", name = "Songbird", noun = "Songbird", row = 4, ch = 4, model = "wand_p", art = false, len = 10, grip = "brass", aff = aff({ care = 0.3, luck = 0.2 }), temper = -0.2, turns = 5, needs = { brass = 1 }, maker = "Perpetua Glim", learn = { job = "church" }, desc = "She sang while she cut it. It has not stopped." },
	{ id = "thorn", name = "Thorn", noun = "Thorn", row = 4, ch = 4, model = "wand_h", art = true, len = 13, grip = "resin", aff = aff({ power = 0.3, mischief = 0.25 }), temper = 0.3, turns = 5, needs = { resin = 1 }, shady = true, learn = { caught = 12 }, desc = "Nobody signed this one." },
	{ id = "mina", name = "The Wilhelmina", noun = "Wilhelmina", row = 5, ch = 5, model = "wand_q", art = false, len = 12, grip = "carved", aff = aff({ care = 0.25, precision = 0.25 }), temper = -0.15, turns = 5, needs = { brass = 1 }, maker = "Wilhelmina Wick", learn = { stage = 5 }, desc = "She did the carving. He says so at last." },
	{ id = "cathedral", name = "Cathedral", noun = "Cathedral", row = 5, ch = 5, model = "wand_i", art = true, len = 14, grip = "brass", aff = aff({ power = 0.3, care = 0.2 }), temper = 0, turns = 6, needs = { brass = 1 }, maker = "Wilhelmina Wick", learn = { job = "cliffs" }, desc = "The last one sold with Ambrose's name on it." },
	{ id = "inside", name = "Inside Job", noun = "Inside Job", row = 5, ch = 5, model = "wand_r", art = false, len = 11, grip = "carved", aff = aff({ precision = 0.25, mischief = 0.25 }), temper = 0, turns = 5, needs = { brass = 1 }, maker = "Lucius Ffoulkes", shady = true, learn = { sold = 110 }, desc = "Signed inside, where nobody would look." },
	{ id = "master", name = "Our Masterwork", noun = "Masterwork", row = 6, ch = 6, model = "wand_j", art = true, len = 12, grip = "carved", aff = aff({ care = 0.12, power = 0.12, precision = 0.12, luck = 0.12, nature = 0.12, mischief = 0.12 }), temper = -0.05, turns = 6, needs = { brass = 1, moonwater = 1 }, learn = { job = "dragon" }, desc = "No maker's mark on the back. There is a space for yours." },
}
Items.pattern = {}
local JOBNAME = { oak = "The Falling Oak", wood = "The Walking Wood", bridge = "The Bridge Troll", glade = "The Unicorn's Trial", church = "The Drowned Bell", cliffs = "The Last Ember", dragon = "The Dragon" }
for _, p in Items.patterns do
	Items.pattern[p.id] = p
	local row, l = Items.patternRows[p.row], p.learn
	p.finish, p.rowName = row.finish, row.name
	p.how = if l.stage then "Move into the next kind of shop" elseif l.job then "Night job: " .. JOBNAME[l.job] elseif l.caught then `Catch {l.caught} of the Hushed` elseif l.fine then "Make your first Fine wand"
		elseif l.sold == 1 then "Sell your first wand" elseif l.sold then `Sell {l.sold} wands` else "You have always known this one"
end
-- shop stages -----------------------------------------------------------------------------------------------
Items.stages = {
	{ id = 1, name = "Stool in the street", cost = 0, desc = "One stool, one knife, one bag of twigs.", unlocks = { "Look and talk" } },
	{ id = 2, name = "Market cart", cost = 60, desc = "It has wheels. Two of them match.", unlocks = { "Check papers" } },
	{ id = 3, name = "Tiny shop", cost = 260, desc = "A door of our own. Mind the third floorboard.", unlocks = { "Revealing lens", "Back-room workshop" } },
	{ id = 4, name = "Proper wandshop", cost = 750, desc = "A window, a vault, and customers who wipe their feet.", unlocks = { "Truth candle", "Records book", "Vault" } },
	{ id = 5, name = "Two floors", cost = 1700, desc = "Stairs! Nobody on Lantern Lane has stairs.", unlocks = { "Silver bell", "An assistant", "Fitting room" } },
	{ id = 6, name = "Grand emporium", cost = 3600, desc = "Balconies, moving ladders and a dragon hung from the ceiling.", unlocks = { "The Emporium" } },
}
-- examination tools: opened by shop stage
Items.tools = {
	{ id = "papers", name = "Ask for papers", stage = 2, prop = "ledger", patience = 0.08, desc = "Name, trade, address, seal and signature." },
	{ id = "lens", name = "Revealing lens", stage = 3, prop = "mirror_tool", patience = 0.12, desc = "Shows what the light is being polite about." },
	{ id = "candle", name = "Truth candle", stage = 4, prop = "truth_candle", patience = 0.12, desc = "Burns oddly near a lie. Also near draughts." },
	{ id = "records", name = "Records book", stage = 4, prop = "records_book", patience = 0.09, desc = "Everyone who ever bought a wand on this lane." },
	{ id = "bell", name = "Silver bell", stage = 5, prop = "silver_bell", patience = 0.12, desc = "Its note goes sour around the Hushed. And around dentists." },
}
function Items.toolsFor(stage: number): { string }
	local r = {}
	if not Items.anomalies then return r end
	for _, t in Items.tools do
		if stage >= t.stage then table.insert(r, t.id) end
	end
	return r
end
-- upgrades: effect = {key=amount}; core adds them up with Economy.effect(key) ------------------------------------
Items.upgrades = {
	{ id = "whetstone", name = "Proper whetstone", cost = 22, stage = 1, effect = { skill_carve = 0.07 }, desc = "The knife stops chewing and starts cutting. Easier carving." },
	{ id = "sandwich_board", name = "Sandwich board", cost = 34, stage = 1, effect = { customers = 1 }, desc = "WANDS. Pip insisted on the full stop. One more customer a day." },
	{ id = "teapot", name = "Chipped teapot", cost = 28, stage = 1, effect = { patience = 0.25 }, desc = "People will wait a long time for tea, even this tea." },
	{ id = "cushion", name = "Velvet wand cushion", cost = 60, stage = 2, effect = { haggle = 0.25 }, desc = "The same twig, but on velvet. Customers haggle more kindly." },
	{ id = "satchel", name = "Bottomless-ish satchel", cost = 75, stage = 2, effect = { bag = 2 }, desc = "Two more pockets at night. The third one bites." },
	{ id = "lantern_oil", name = "Whale-free lantern oil", cost = 90, stage = 2, effect = { night = 60 }, desc = "One more minute before dawn." },
	{ id = "loupe", name = "Clerk's loupe", cost = 150, stage = 3, effect = { loupe = 1 }, desc = "Reading papers no longer annoys anyone." },
	{ id = "quilted_coat", name = "Quilted night coats", cost = 180, stage = 3, effect = { hp = 25 }, desc = "Padded against claws, branches and remarks." },
	{ id = "cat_basket", name = "Basket for the cat", cost = 120, stage = 3, effect = { cat = 1 }, desc = "He has moved in. He hisses at people. He is sometimes right." },
	{ id = "vault_lock", name = "Seven-lever vault lock", cost = 420, stage = 4, effect = { robbery = 0.7 }, desc = "Burglars get three levers in and lose heart." },
	{ id = "owl_post", name = "Owl post box", cost = 480, stage = 4, effect = { orders = 1 }, desc = "Commissions come more often, and pay better." },
	{ id = "window_display", name = "Window display", cost = 560, stage = 4, effect = { customers = 1, offer = 0.04 }, desc = "A stuffed heron holding your third-best wand." },
	{ id = "brack_whistle", name = "Brack's second whistle", cost = 340, stage = 4, effect = { forgive = 1 }, desc = "Once a day she will pretend a false alarm was a drill." },
	{ id = "assistant_training", name = "Lessons for the assistant", cost = 950, stage = 5, effect = { assistant = 1 }, desc = "Now holds the knife by the right end. Better wands each dawn." },
	{ id = "treadle_lathe", name = "Treadle lathe", cost = 1200, stage = 5, effect = { skill_carve = 0.05, skill_core = 0.05, skill_bind = 0.05, skill_flick = 0.05 }, desc = "Steadier hands, by way of tired feet." },
	{ id = "door_charms", name = "Iron door charms", cost = 1000, stage = 5, effect = { wards = 1 }, desc = "Curses slide off. Raiders arrive one fewer and already sneezing." },
	{ id = "gilded_sign", name = "Gilded sign", cost = 2400, stage = 6, effect = { offer = 0.1 }, desc = "People pay more under gold leaf. It is a sort of weather." },
	{ id = "first_aid", name = "Mother Tansy's shelf", cost = 1900, stage = 6, effect = { hp = 25, night = 60 }, desc = "Eleven jars. Do not open the ninth." },
	{ id = "guild_ledger", name = "Ledger with a lock", cost = 2800, stage = 6, effect = { pay = 0.3 }, desc = "The certificate pays better when the sums are legible." },
	{ id = "lamp", name = "Light a lamp on Lantern Lane", cost = 1500, stage = 6, effect = { offer = 0.02, rep = 4 }, repeatable = 1.35, desc = "One of the dead ones. The street remembers who lit it." },
}
-- supplies sold through the catalogue; max = per day
Items.supplies = {
	{ id = "s_ash", mat = "ash", n = 2, cost = 8, stage = 1, max = 4, name = "Two lengths of ash" },
	{ id = "s_feather", mat = "feather", n = 2, cost = 9, stage = 1, max = 4, name = "Two owl feathers" },
	{ id = "s_rope", mat = "rope", n = 1, cost = 4, stage = 1, max = 3, name = "A coil of rope" },
	{ id = "s_resin", mat = "resin", n = 2, cost = 6, stage = 1, max = 3, name = "Two lumps of resin" },
	{ id = "s_jam", mat = "jam", n = 1, cost = 7, stage = 2, max = 2, name = "A pot of plum jam" },
	{ id = "s_brass", mat = "brass", n = 2, cost = 14, stage = 2, max = 3, name = "A handful of brass" },
	{ id = "s_birch", mat = "birch", n = 2, cost = 26, stage = 2, max = 3, name = "Two lengths of birch" },
	{ id = "s_oak", mat = "oak", n = 2, cost = 28, stage = 2, max = 3, name = "Two lengths of oak" },
	{ id = "s_moonwater", mat = "moonwater", n = 2, cost = 30, stage = 3, max = 2, name = "Two vials of moonwater" },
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
Items.rune, Items.handle, Items.upgrade, Items.supply, Items.tool = index(Items.runes), index(Items.handles), index(Items.upgrades), index(Items.supplies), index(Items.tools)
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
	if l.caught then return math.min(flags.caught or 0, l.caught), l.caught end
	return nil, nil
end
-- has the shop earned it? (art or not). A third try at a night job always finds it; two shops later it turns up by itself
function Items.patternEarned(p, flags, stage: number): boolean
	local l = p.learn
	local job = l.job and (flags.missions or {})[l.job]
	return next(l) == nil or p.ch <= stage - 2 or (l.stage ~= nil and stage >= l.stage) or (l.sold ~= nil and (flags.sold or 0) >= l.sold) or (l.caught ~= nil and (flags.caught or 0) >= l.caught)
		or (l.fine ~= nil and flags.fine == true) or (job ~= nil and ((job.n or 0) >= 1 or (job.tries or 0) >= 3))
end
return Items
