--!strict
-- THE JOURNAL (pure). Owner: writer.
-- Journal.signs / tools / people / towns / almanac = { {id, title, text, chapter?} }     almanac = common knowledge a liar gets wrong (Covers slip.against = "fact:<id>")
-- Journal.story = { {id, chapter, flag? (unlocked when State.flags[flag]), title, text} }    Journal.unlocked(chapter, flags) -> story entries
-- Journal.materials[materialId] = { note }  one-line maker's note per wood/core
local Journal = {}
Journal.signs = {
	{ id = "cold", title = "The Cold", text = "They gave up their warmth. Breath that smokes beside a stove. Gloves that stay on to count money. Coins like ice, and tea they won't take, because it would only go cold.", chapter = 2 },
	{ id = "quiet", title = "The Quiet", text = "They gave up their noise. Boots you never heard. A chest that forgets to rise. The cat notices before you do, and leaves.", chapter = 2 },
	{ id = "absent", title = "The Absence", text = "They are not altogether here. No shadow, or a late one. They blink after you've finished being surprising. Ask two questions and see which one they answer.", chapter = 2 },
	{ id = "ash", title = "The Ash", text = "Something burned, and they stood in it. House smoke, not hearth smoke. Fires lean toward them, like dogs.", chapter = 2 },
	{ id = "false", title = "The Lie", text = "Somebody wrote them a life and they learned it on the way here. New clothes, wrong hands, lovely papers. The papers are the best thing about them.", chapter = 2 },
} :: { any }
Journal.tools = {
	{ id = "look", title = "Looking", text = "Free, and hardly anybody does it. Hands, feet, breath, shadow. Then the hands again.", chapter = 1 },
	{ id = "talk", title = "Asking", text = "What's it for? Then ask something dull. People prepare for the clever questions.", chapter = 1 },
	{ id = "test", title = "The test flick", text = "Let them hold it before they pay for it. A wand knows whose hand it's in, and it's a terrible gossip.", chapter = 1 },
	{ id = "papers", title = "Papers", text = "Six lanterns on the seal. A date that exists. Letters that match the town. And look at how it's signed, not just who by.", chapter = 2 },
	{ id = "lens", title = "The revealing lens", text = "Shows what's worn on top of what. Found in a drawer, with a splinter and a toffee.", chapter = 3 },
	{ id = "candle", title = "The truth candle", text = "It leans. Away from a lie, usually. Also away from the door, so shut the door.", chapter = 4 },
	{ id = "records", title = "The records book", text = "Everyone who bought a wand here up to the winter of 297, with remarks. One corner is burnt.", chapter = 4 },
	{ id = "bell", title = "The silver bell", text = "Rings true for the living. Goes sour near the Hushed, and near the dentist. We've stopped inviting the dentist.", chapter = 5 },
} :: { any }
Journal.people = {
	{ id = "ambrose", title = "Ambrose Wick", text = "Our first customer. Bought the worst wand we had and thanked us for it. Always gone before the lamps are lit.", chapter = 1 },
	{ id = "hollow", title = "Inspector Hollow", text = "From the Guild. Comes at six. Signs, pays, and says one thing we think about in bed. We have never heard him arrive.", chapter = 1 },
	{ id = "pip", title = "Pip Sorrel", text = "Sells the Candle, writes the Candle, is very nearly the whole of the Candle. Keeps accounts. Forgives nobody.", chapter = 1 },
	{ id = "tansy", title = "Mother Tansy", text = "Keeps the night board. Has a jar for everything, and one jar for what happens after the others.", chapter = 1 },
	{ id = "brack", title = "Constable Brack", text = "The Watch. All of it. Can be heard coming, which she says is the point.", chapter = 2 },
	{ id = "grumbold", title = "Grumbold", text = "Lives under the bridge, and is under the impression that he is the bridge. Likes plum jam, riddles, and being asked.", chapter = 2 },
} :: { any }
Journal.towns = {
	{ id = "Crookwick", title = "Crookwick", text = "Here. Built on a slope, so everything rolls down to Lantern Lane in the end. Market on Thursday." },
	{ id = "Saltmarrow", title = "Saltmarrow", text = "On the sea, a day east. Salt pans, gulls, widows' walks. No tree taller than a man: the wind sees to that." },
	{ id = "Oakhanger", title = "Oakhanger", text = "In the woods, half a day north. Charcoal burners and sawyers. No river, one well, and everybody knows whose turn it is." },
	{ id = "High Tarn", title = "High Tarn", text = "Up the cliff road, a day and a half. Sheep, slate, and snow on the tops before anybody is ready." },
}
Journal.almanac = {
	{ id = "market", title = "Market day", text = "Thursday. It has never been any other day." },
	{ id = "coach", title = "The coach", text = "From Saltmarrow on Tuesdays and Fridays. Nothing comes down from High Tarn on wheels: you walk, or you ride a sheep." },
	{ id = "tide", title = "The tide", text = "Saltmarrow harbour dries right out at low water. The boats go on the morning tide or not at all." },
	{ id = "lamps", title = "The lamps", text = "Lantern Lane has thirty-one, lit at dusk from the bridge end up. Never before dusk: oil costs money." },
	{ id = "shoplamps", title = "The shop lamps", text = "Thirteen, over the old wandmakers' doors. They are not the Lane's, nor on the lamplighter's round. They have not taken a flame since 297." },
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
	{ id = "s2", title = "The Cart", text = "Four wheels, one of them square. Some of our customers now have something wrong with them that isn't just being customers.", chapter = 2 },
	{ id = "s_hand", title = "A Lovely Hand", text = "Brack says one person writes all the bad papers. Somebody educated. Somebody with time.", chapter = 2, flag = "seen_c2_dawn1" },
	{ id = "s_back", title = "It Came Back", text = "A wand we sold put out every candle in a house. We remember the customer. We remember thinking how well he paid.", chapter = 2, flag = "seen_wand_back" },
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
