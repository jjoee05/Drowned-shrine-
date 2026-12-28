--!strict
-- NIGHT JOBS (pure). Owner: writer.
-- Jobs[id] = { id, kind="legend"|"forage"|"commission", title, blurb (Mother Tansy's words), area = map name, danger 0..5, reward (text), chapter, core? (material id),
--   goals = {[step]=objective line}, win = {lines}, lose = {lines} }     ids: oak wood bridge glade church cliffs dragon forage finale
-- Jobs.commissions = { {id, from, title, text, want (Wants id), minGrade, reward} }   Jobs.goal(id, step) -> string
local Jobs = {} :: { [string]: any }
Jobs.oak = { id = "oak", kind = "legend", title = "The Falling Oak", blurb = "It's been about to fall for ninety years. Help it make up its mind.", area = "Area_oak", danger = 1, reward = "Oak heart-grain", chapter = 1, core = "oak",
	goals = { grain = "Find the grain: walk round the oak and listen", notch = "Cut the notch on the side it should fall", saw = "Saw in time. Breathe with the blade", steer = "Steer the fall between the markers", wights = "Something was asleep in there. Fight!", leave = "Take the wood back to the lantern" }, win = { "Down like a gentleman." }, lose = { "The oak is still thinking about it." } }
Jobs.forage = { id = "forage", kind = "forage", title = "A Quiet Forage", blurb = "Sticks, feathers, resin. Nothing with a name. Take a basket and don't be clever.", area = "Area_wood", danger = 0, reward = "Woods, feathers, odds and ends", chapter = 1, goals = { find = "Fill the bag. Head for the lantern when you've had enough" }, win = { "Full bag, dry socks. That's a triumph." }, lose = { "Dawn caught you. It does that." } }
Jobs.wood = { id = "wood", kind = "legend", title = "The Walking Wood", blurb = "The trees move when nobody's looking. Look. There's more of them than there are of you.", area = "Area_wood", danger = 2, reward = "Walking heartwood", chapter = 2, core = "heartwood", goals = { find = "Find the tree with the light in its seam", follow = "Keep it in sight. It only walks when you don't look", leave = "Take the heartwood back to the lantern" } }
Jobs.bridge = { id = "bridge", kind = "legend", title = "The Bridge Troll", blurb = "He's in the way. He's been in the way since before there was a way. Take jam.", area = "Area_bridge", danger = 1, reward = "A troll's whisker", chapter = 2, core = "whisker", goals = { greet = "Speak to the bridge", riddle = "Answer the bridge", leave = "Back to the lantern, before he thinks of another one" } }
Jobs.glade = { id = "glade", kind = "legend", title = "The Unicorn's Trial", blurb = "It does what you do. So do something worth copying. Mind the men with nets.", area = "Area_glade", danger = 2, reward = "A unicorn's hair", chapter = 3, core = "unicorn_given", goals = { find = "Walk, don't run. Put your wand away", guard = "Keep the poachers off it. Quietly", leave = "Back to the lantern. Walk" } }
Jobs.church = { id = "church", kind = "legend", title = "The Drowned Bell", blurb = "Ring the bells, it comes. Ring the bells, it knows where you are. Same bells.", area = "Area_church", danger = 3, reward = "A drowned serpent's scale", chapter = 4, core = "serpent", goals = { bells = "Ring a bell to draw it away", gates = "Shut the gates behind it", leave = "Swim for the lantern" } }
Jobs.cliffs = { id = "cliffs", kind = "legend", title = "The Last Ember", blurb = "One ember, one cliff, a lot of wind. Cup your hands.", area = "Area_cliffs", danger = 4, reward = "A phoenix's plume", chapter = 5, core = "phoenix", goals = { carry = "Carry the ember up. Turn your back to the gusts", top = "Set it down at the top and stand well away", leave = "Back to the lantern. Mind the smoke" } }
Jobs.dragon = { id = "dragon", kind = "legend", title = "The Dragon", blurb = "There's no advice for this one. There's soup when you get back.", area = "Area_mountain", danger = 5, reward = "A dragon's heartstring", chapter = 6, core = "dragon_cinder", goals = { track = "Find where it sleeps", study = "Watch it. Find the old wound", prepare = "Choose the wand that answers it", fight = "Ground it. Break the scale over the wound", choose = "It has stopped. It is waiting for you", leave = "Go home" } }
Jobs.raid = { id = "raid", kind = "raid", title = "The Hushed Are In The Shop", blurb = "", area = "", danger = 3, reward = "", chapter = 1, goals = { fight = "Drive them out before they open the vault" } }
Jobs.finale = { id = "finale", kind = "finale", title = "The Unmaking", blurb = "", area = "", danger = 5, reward = "", chapter = 6, goals = { fight = "Keep the shop loud. Keep each other standing" } }
Jobs.commission = { id = "commission", kind = "commission", title = "Something For An Order", blurb = "", area = "", danger = 1, reward = "", chapter = 1, goals = { find = "Find what the order needs" } }
Jobs.rest = { id = "rest", kind = "rest", title = "Go To Bed", blurb = "Sleep's free. Shut the window. If somebody outside says your name, they can say it in the morning.", area = "Street", danger = 0, reward = "A night's sleep, most of it", chapter = 1, goals = {  } }
Jobs.commissions = {
	{ id = "vicar", from = "Reverend Dimmock", title = "A Light For The Vestry", text = "One candle at a time, please. The last wand did all of them, and a curate.", want = "candles", minGrade = 25 },
	{ id = "nurse", from = "Dulcie Rainbird", title = "For The Cottage Ward", text = "Something kind. They've got nine beds and they can all tell when a wand's in a mood.", want = "healing", minGrade = 35 },
	{ id = "widow", from = "Avis Mumby", title = "To Find A Ring", text = "It's in the garden. He said he'd buried it for a joke. Then he went and died, which was the other joke.", want = "finding", minGrade = 35 },
	{ id = "scare", from = "Jabez Hogsflesh", title = "Crows", text = "It needn't hurt them. It need only be more frightening than my wife's scarecrow, which waves.", want = "scare", minGrade = 30 },
	{ id = "allot", from = "Lettice Gotobed", title = "The Marrow Question", text = "Mrs Oddie's has a door in it now. I want mine to have a window.", want = "garden", minGrade = 35 },
	{ id = "clock", from = "Horace Twelvetrees", title = "For The Town Clock", text = "It's stopped again. Not broken. Stopped, like somebody listening.", want = "mending", minGrade = 38 },
	{ id = "theatre", from = "Percival Oddie", title = "A Vanishing Lady", text = "She vanished last season. I'd like something that brings her back at the end, this time.", want = "show", minGrade = 42 },
	{ id = "surgeon", from = "Edith Pardoe", title = "Steady Hands", text = "Mine shake. The patients have begun to notice, and one of them's a horse.", want = "steady", minGrade = 45 },
	{ id = "brigade", from = "Captain Uttley", title = "The Fire Brigade", text = "There's three of us, and the bucket's gone. A large woman bought it.", want = "douse", minGrade = 45 },
	{ id = "farmer", from = "Reuben Applegarth", title = "An Hour Without Rain", text = "I don't ask for sun. I've a daughter getting married in a field, and I ask for an hour.", want = "weather", minGrade = 45 },
	{ id = "locks", from = "Ottilie Clutterbuck", title = "The Attic Door", text = "It's been locked since I was a girl. Last night somebody tried the handle. From the inside.", want = "locks", minGrade = 48 },
	{ id = "gambler", from = "Silas Varley", title = "A Small Amount Of Luck", text = "I owe money to a goose. I don't want to discuss it.", want = "luck", minGrade = 48 },
	{ id = "mother", from = "Hester Mossop", title = "Over The Cradle", text = "He looks at the corner and laughs. I'd like to know that whatever's in the corner is outside.", want = "warding", minGrade = 55 },
	{ id = "library", from = "Miss Enid Fothergill", title = "Quiet In The Library", text = "Only the reading room. Only till five. I know how it sounds. I shall sign for it, and you may keep the key.", want = "silence", minGrade = 58 },
	{ id = "smith", from = "Gideon Hardcastle", title = "To Light The Forge", text = "My old one's gone cold on me. So has the forge. I don't care for the way they did it together.", want = "kindle", minGrade = 60 },
	{ id = "bridgejam", from = "G., care of The Bridge", title = "A WAND FOR A BRIDGE", text = "NOT FOR ME. FOR A FRIEND. I HAVE NOT GOT THE FRIEND YET. SOMETHING LUCKY.", want = "luck", minGrade = 50 },
} :: { any }
function Jobs.goal(id: string, step: string): string
	local j = Jobs[id]
	return j and j.goals and j.goals[step] or ""
end
return Jobs
