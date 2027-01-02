--!strict
-- THE JOURNAL (pure). Owner: writer.
-- Journal.people / towns / almanac = { {id, title, text, chapter?} }     almanac = things everybody knows. The regulars are in Story/Regulars; the notebook draws them itself
-- Journal.story = { {id, chapter, flag? (unlocked when State.flags[flag]), title, text} }    Journal.unlocked(chapter, flags) -> story entries
-- Journal.materials[materialId] = { note }  one-line maker's note per wood/core
local Journal = {}
Journal.people = {
	{ id = "ambrose", title = "Ambrose Wick", text = "Our first customer. Bought the worst wand we had and thanked us for it. Always gone before the lamps are lit.", chapter = 1 },
	{ id = "hollow", title = "Inspector Hollow", text = "From the Guild. Comes at six. Signs, pays, and says one thing we think about in bed. We have never heard him arrive.", chapter = 1, flag = "seen_hollow_first" },
	{ id = "pip", title = "Pip Sorrel", text = "Sells the Candle, writes the Candle, is very nearly the whole of the Candle. Keeps accounts. Forgives nobody.", chapter = 1 },
	{ id = "tansy", title = "Mother Tansy", text = "Keeps the night board. Has a jar for everything, and one jar for what happens after the others.", chapter = 1, flag = "seen_c1_night" },
	{ id = "brack", title = "Constable Brack", text = "The Watch. All of it. Can be heard coming, which she says is the point.", chapter = 2 },
	{ id = "crake", title = "Isidor Crake", text = "Puts out every light on the road, and then says good evening. Has a hundred and nine wands on a wall, one from each person he has beaten. Counts to two.", chapter = 2 },
	{ id = "grumbold", title = "Grumbold", text = "Lives under the bridge, and is under the impression that he is the bridge. Throws rocks. Would like them back.", chapter = 2 },
} :: { any }
Journal.towns = {
	{ id = "Crookwick", title = "Crookwick", text = "Nine miles on, where the road comes out of the trees. Built on a slope, so everything rolls down to Lantern Lane in the end. Market on Thursday." },
	{ id = "Saltmarrow", title = "Saltmarrow", text = "On the sea, a day east. Salt pans, gulls, widows' walks. No tree taller than a man: the wind sees to that." },
	{ id = "Oakhanger", title = "Oakhanger", text = "In the woods, half a day north. Charcoal burners and sawyers. No river, one well, and everybody knows whose turn it is." },
	{ id = "High Tarn", title = "High Tarn", text = "Up the cliff road, a day and a half. Sheep, slate, and snow on the tops before anybody is ready." },
}
Journal.almanac = {
	{ id = "market", title = "Market day", text = "Thursday. It has never been any other day." },
	{ id = "coach", title = "The coach", text = "From Saltmarrow on Tuesdays and Fridays. Nothing comes down from High Tarn on wheels: you walk, or you ride a sheep." },
	{ id = "tide", title = "The tide", text = "Saltmarrow harbour dries right out at low water. The boats go on the morning tide or not at all." },
	{ id = "lamps", title = "The lamps", text = "Lantern Lane has thirty-one, lit at dusk from the bridge end up. Never before dusk: oil costs money." },
	{ id = "shoplamps", title = "The shop lamps", text = "Thirteen, over the old wandmakers' doors. They are not the Lane's, nor on the lamplighter's round. They have not taken a flame since 297.", chapter = 2 },
	{ id = "guild", title = "The Guild", text = "The Wandmakers' Guild Hall has been shut since the Quiet Night in 297. No examinations, no licences, no dinners." },
	{ id = "frost", title = "First frost", text = "High Tarn by October. Crookwick by the end of November. Saltmarrow hardly at all." },
	{ id = "bells", title = "The bells", text = "St Bride's-under-Water flooded in 301. Nobody has rung its bells on purpose since." },
	{ id = "shearing", title = "Shearing", text = "June. A sheep shorn in winter is a dead sheep and a talked-about shepherd." },
	{ id = "registry", title = "The registry", text = "Open mornings. Shut Wednesdays. Hester Quill takes her dinner at twelve and nobody has ever seen her take it." },
}
Journal.story = {
	{ id = "s1", title = "The Stool", text = "One stool, one knife, one bag of twigs. It's a start. It's barely a start.", chapter = 1 },
	{ id = "s_twig", title = "The Worst One", text = "Sold: one hedge twig, to a man in a very large hat. It coughed. He said it was for company.", chapter = 1, flag = "firstWand" },
	{ id = "s_cert", title = "The First Certificate", text = "It has a letterhead, an address and the most beautiful signature: a V with a long hooked tail. We're pinning it up.", chapter = 1, flag = "seen_hollow_first" },
	{ id = "s2", title = "The Wagon", text = "Four wheels, one of them square. People have started coming back. One of them brought a bun.", chapter = 2 },
	{ id = "s_hand", title = "Lamps", text = "Brack says that they put lamps out. She says they come at night, for the quiet. We have bought more oil.", chapter = 2, flag = "seen_c2_dawn1" },
	{ id = "s_back", title = "It Came Back", text = "A wand we sold put out every candle in a house. We remember who took it off us. We remember how politely.", chapter = 2, flag = "seen_wand_back" },
	{ id = "s_letter", title = "For The Watch", text = "An order came in the Constable's name. She never wrote it. It was a lovely hand, with something very small in the corner.", chapter = 2, flag = "forgedOver" },
	{ id = "s_gent", title = "One of Everything", text = "A gentleman keeps asking Tansy for seven cores. Her lantern goes out when he does it.", chapter = 2, flag = "seen_c2_night1" },
	{ id = "s_jam", title = "A Letter in Jam", text = "Thirteen people went over the bridge in one night without a footstep. One came back, and wiped his boots. The jam is plum.", chapter = 2, flag = "seen_won_bridge" },
	{ id = "s3", title = "A Door of Our Own", text = "It was Ambrose's shop. It has been shut for fifteen years. The key works if you're sorry.", chapter = 3 },
	{ id = "s_twelve", title = "Thirteen", text = "Glim, Ashlar, Marrow, Sallow, Pell, Ffoulkes, Greenhalgh, Carraway, Vane, Quince, Farthing, Thole. He said thirteen. Count them. We did.", chapter = 3, flag = "seen_c3_dawn1" },
	{ id = "s_board", title = "The Loose Board", text = "By the door. Everybody who comes in trips on it, once. Nearly everybody.", chapter = 3, flag = "seen_c3_closing1" },
	{ id = "s_pigeon", title = "Number One, Tallow Street", text = "Pip has delivered there daily for years, and nobody has ever paid. There is a tree growing out of it. Where have we seen that address?", chapter = 3, flag = "seen_c3_dawn2" },
	{ id = "s4", title = "The Proper Shop", text = "A window, a vault, and a book with a burnt corner. He says it was a pipe.", chapter = 4 },
	{ id = "s_list", title = "Seven Things", text = "Oak. Walking heartwood. Whisker. Unicorn. Serpent. Phoenix. Dragon. In a lovely hand, with a V at the bottom like a fish-hook.", chapter = 4, flag = "list_found" },
	{ id = "s_sing", title = "Flat", text = "Something sings between the bells at St Bride's. Mrs Pobjoy says it's Perpetua Glim. Perpetua Glim has been gone fifteen years.", chapter = 4, flag = "seen_won_church" },
	{ id = "s5", title = "Two Floors", text = "There was a workroom upstairs, behind the plaster. The bench is low and the stool is lower. It was never made for a man in a hat that size.", chapter = 5 },
	{ id = "s_truth", title = "Quiet for Whom", text = "He sold a polite stranger a wand, and asked what length. The stranger was Hollow. The thirteenth name is Wilhelmina Wick.", chapter = 5, flag = "confessed" },
	{ id = "s_manners", title = "Six O'Clock", text = "He knows that we know. He came anyway, and signed, and paid. We said good evening. It was the bravest thing we did all week.", chapter = 5, flag = "seen_c5_closing1" },
	{ id = "s6", title = "The Emporium", text = "Wilhelmina drew it once, on the back of a bill for glue. Ambrose showed us after it was built. We'd put the ladders in the right place.", chapter = 6 },
	{ id = "s_seventh", title = "The Seventh", text = "It's in the vault. It's warm through the door. He'll come in by the front, and he'll ask nicely.", chapter = 6, flag = "dragonDone" },
	{ id = "s_names", title = "Names First", text = "Thirteen of them, all alight. There's humming upstairs. We've left a lamp on.", chapter = 6, flag = "names_home" },
} :: { any }
-- WHAT WE KNOW (talk/10_STORY.md, 3): the whole story in six lines, one a chapter, learnt when it is found out and not before. Who has skipped every word can read these. thing = its engraving (UI/JournalFaces)
Journal.known = {
	{ thing = "k_stool", text = "Nobody has made a wand on this road or at the end of it for fifteen years. We are the first." },
	{ thing = "k_snuff", text = "A wand we sold put out every light in a house. Somebody is using them.", flag = "seen_wand_back" },
	{ thing = "k_door", text = "Thirteen wandmakers vanished in one night. Our shop was Ambrose's.", flag = "seen_c3_dawn1" },
	{ thing = "k_list", text = "The list of seven cores is in the Inspector's own hand.", flag = "list_found" },
	{ thing = "k_sign", text = "There is no Guild. Look: one hand signed everything. Hollow took them.", flag = "confessed" },
	{ thing = "k_case", text = "He needs the seventh, and he is coming for it himself.", flag = "dragonDone" },
} :: { any }
function Journal.knows(flags: { [string]: any }?): { any } -- all six, those we have not found out yet without their words
	local r = {}
	for i, e in Journal.known do r[i] = if not e.flag or (flags and flags[e.flag]) then e else {} end
	return r
end
Journal.materials = {
	twig = { note = "It was on the floor. Now it's stock." },
	ash = { note = "Does as it's told. Good for a first wand, or a tired Friday." },
	oak = { note = "Lean on it slowly. Shove, and it shoves." },
	birch = { note = "Light hand. Keep the peelings; some of them have writing on." },
	willow = { note = "Never hurry it. If it weeps, stop, and talk about something else." },
	yew = { note = "Wear gloves. Not for the splinters. For the manners." },
	heartwood = { note = "Clamp it, or it will be at the other end of the bench when you turn round." },
	stormpine = { note = "Your hair stands up while you carve. Take off anything brass. Take away the teapot." },
	emberwood = { note = "Can't be scorched. We've tried, by accident, four times." },
	ghostwood = { note = "Look at the wall and carve by feel. If you stare, you're only carving the bench." },
	none = { note = "A stick with ambitions." },
	feather = { note = "Goes in like a letter under a door. The owls never ask for them back." },
	whisker = { note = "Cut without asking. It sulks in the wood and kicks on the way in." },
	whisker_given = { note = "He plucked it himself. It goes in curled up, like something asleep." },
	unicorn_given = { note = "Hold it near the wood and wait. It likes to be the one who decides." },
	unicorn_taken = { note = "Very strong. It pulls toward the glade, always. You could use it for a compass, if you could stand to." },
	serpent = { note = "Keep a towel by. It drips on the bench, and the drips go uphill." },
	phoenix = { note = "Oven glove. Do NOT blow on it to cool it. We have new eyebrows on order." },
	dragon_cinder = { note = "It beats while you thread it. Work between the beats." },
	dragon_tempest = { note = "Rain on the inside of the window all afternoon. Thread it on the thunder." },
	dragon_pale = { note = "Not a sound at the bench. It's listening for you." },
	dragon_cinder_given = { note = "Warm as a hand. It was held out to us like one." },
	dragon_tempest_given = { note = "It laughs when it goes in. So did we." },
	dragon_pale_given = { note = "Work with your eyes shut. She did." },
	jam = { note = "Not a wand ingredient. We have checked." },
	rope = { note = "For handles, hauling and regret." },
	resin = { note = "Glue with a sense of humour." },
	moonwater = { note = "One drop. It takes the shouting out of a wand." },
	brass = { note = "Ferrules, mostly. Count your thimbles." },
} :: { [string]: any }
function Journal.unlocked(chapter: number, flags: { [string]: any }?): { any }
	local r = {}
	for _, e in Journal.story do if e.chapter <= chapter and (not e.flag or (flags and flags[e.flag])) then table.insert(r, e) end end
	return r
end
return Journal
