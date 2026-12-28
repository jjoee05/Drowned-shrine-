--!strict
-- COVER STORIES (pure). Owner: writer. Everyone in the queue has one; the Hushed borrow one and slip.
-- Covers.list = { Cover }, Covers.byId[id]
-- Cover = { id, chapter, trade (goes on the papers), town? (fixed home town; nil = any from Papers.towns), wants = {want ids that suit},
--   look = {outfit?, hat?, extra?} hints for Looks.random, greeting = {lines when they reach the counter}, purpose = text for the papers,
--   questions = { { id, text (what the player asks), honest = {answers}, slip = { {text, why, against} } } }   5-6 per cover }
-- Honest customer: pick an honest answer for every question. Hushed with a "talk_slip" clue: ONE question answers with a slip; all others honest.
--   slip.why = plain explanation for the recap/notebook AFTER the customer has gone. slip.against = what exposes it:
--   "papers:<field>" (compare with the papers) | "town" (Journal.towns) | "fact:<id>" (Journal.almanac) | "trade" (common sense) | "self" (contradicts another answer or the want)
-- Texts hold {vars}: fill with Util.fill(text, person.vars) where person comes from Papers.person(rng, cover, day).
local Covers = {}
Covers.list = {
	{ id = "baker", chapter = 1, trade = "Baker", wants = { "candles", "mending", "scare" }, look = { outfit = "apron", hat = "cap" }, purpose = "Oven lighting",
		greeting = { "Morning. Excuse the flour, it's structural.", "Don't mind the smell of yeast. I've stopped noticing; my wife hasn't." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. My feet have opinions about it.", "From {town}, and I'd like to be back before the second batch." }, slip = { { text = "{otherTown}. Born and bred.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "hours", text = "When does a baker start work?", honest = { "Four. You learn to hate larks.", "Half past three, with the fire. The bread waits for nobody." }, slip = { { text = "Oh, after a good breakfast. Nine-ish.", why = "Bread is baked before dawn. Nobody buys it at noon.", against = "trade" } } },
			{ id = "best", text = "What sells best?", honest = { "The penny cob. Always the penny cob.", "Lardy cake on a Thursday, when the market crowd is in." }, slip = { { text = "Sundays. The market crowd clears me out on a Sunday.", why = "Market day is Thursday. It has never been any other day.", against = "fact:market" } } },
			{ id = "rise", text = "What do you raise it with?", honest = { "Barm from the brewer. Smells like a wet dog, works like a miracle.", "Yesterday's dough. It's older than my eldest." }, slip = { { text = "Nothing. I find it rises if you leave it be.", why = "Dough left alone stays flat. Any baker's child knows that.", against = "trade" } } },
			{ id = "oven", text = "Who's minding the oven?", honest = { "My lad. He'll have burnt something. He always has.", "My wife, and she'll tell me about it for a week." }, slip = { { text = "Nobody. It looks after itself till noon.", why = "An oven left alone for a morning is a house fire.", against = "trade" } } },
		} },
	{ id = "midwife", chapter = 1, trade = "Midwife", wants = { "healing", "mending", "warding" }, look = { outfit = "dress", hat = "bonnet", extra = "basket" }, purpose = "Easing births",
		greeting = { "Sit down if you like. No? People never do, round me.", "I've been up since yesterday. Be quick and be kind." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}, and half the people in it came through my hands.", "{town}. I could walk it asleep. I have." }, slip = { { text = "{otherTown}. You'll not know it.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "night", text = "Busy night?", honest = { "Twins, in a house with one candle.", "Quiet. I don't trust quiet." }, slip = { { text = "I don't work nights. Babies come in office hours.", why = "Babies come at three in the morning. Everybody knows that except babies.", against = "trade" } } },
			{ id = "count", text = "How many have you delivered?", honest = { "Four hundred and six. I stopped counting. Then I started again.", "Enough that I'm godmother to a street." }, slip = { { text = "Oh, I couldn't say. Three? Four?", why = "A midwife knows her number the way a miser knows his.", against = "trade" } } },
			{ id = "basket", text = "What's in the basket?", honest = { "String, scissors, gin. The gin is for me.", "Clean linen and a boiled sweet for the father." }, slip = { { text = "A hammer, mostly.", why = "Nobody wants to know what the hammer is for.", against = "trade" } } },
			{ id = "fee", text = "What do you charge?", honest = { "A shilling, or a hen, or a promise. I've a lot of hens.", "What they have. It's never much. It's always something." }, slip = { { text = "I never take anything. I do it for the quiet.", why = "There is no quiet at a birth. She has not been to one.", against = "self" } } },
		} },
	{ id = "shepherd", chapter = 1, trade = "Shepherd", town = "High Tarn", wants = { "finding", "weather", "scare" }, look = { outfit = "traveller", hat = "wide", extra = "staff" }, purpose = "Finding strays",
		greeting = { "Don't mind the smell. That's lanolin. Mostly.", "Afternoon. Is that door always that low?" },
		questions = {
			{ id = "from", text = "Come far?", honest = { "High Tarn. A day and a half, and my knees counted every step.", "Down from High Tarn. First time off the hill since the spring." }, slip = { { text = "{otherTown}. The sheep prefer it.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "shear", text = "When do you shear?", honest = { "June. Any earlier and they catch their death.", "Midsummer, with every cousin I've got and a barrel." }, slip = { { text = "Christmas, when there's nothing else to do.", why = "A sheep shorn in winter is a dead sheep. Shearing is June.", against = "fact:shearing" } } },
			{ id = "count", text = "How many in the flock?", honest = { "Two hundred and twelve. Two hundred and eleven. Bother.", "Ten score and a few I'm not admitting to." }, slip = { { text = "One. But she's very good.", why = "One sheep is a pet.", against = "trade" } } },
			{ id = "hill", text = "What's it like up there?", honest = { "Slate and wind. Snow on the tops before you've your hay in.", "Bare. You can see weather coming a day off, and it still gets you." }, slip = { { text = "Lovely. All those tall trees.", why = "High Tarn is bare slate and sheep. There are no tall trees.", against = "town" } } },
			{ id = "dog", text = "Good dog?", honest = { "Better than me. She'd run the flock herself if she could count.", "Old Fly. Deaf now. Still knows before I do." }, slip = { { text = "I don't hold with dogs. The sheep come when I whistle.", why = "Sheep do not come when anybody whistles.", against = "trade" } } },
		} },
	{ id = "fishwife", chapter = 1, trade = "Fishwife", town = "Saltmarrow", wants = { "mending", "weather", "luck" }, look = { outfit = "apron", hat = "bonnet", extra = "basket" }, purpose = "Keeping the catch fresh",
		greeting = { "Mind the basket. It bites, some of it.", "You'll want the window open after I've gone. No offence taken." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Saltmarrow, on the Tuesday coach, next to a man with a goose.", "Saltmarrow. You can tell by the gulls following me." }, slip = { { text = "{otherTown}. Fine fishing there.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "tide", text = "When do the boats go out?", honest = { "Morning tide, or not at all. The harbour's mud by noon.", "First light, on the flood. Miss it and you've a day to mend nets." }, slip = { { text = "Any time they like. It's the sea, it's always there.", why = "Saltmarrow harbour dries right out at low water.", against = "fact:tide" } } },
			{ id = "coach", text = "How did you get here?", honest = { "The coach. Tuesdays and Fridays, and it finds every hole in the road.", "Coach. I walked once. Once." }, slip = { { text = "The coach. It runs every day, very handy.", why = "The Saltmarrow coach runs Tuesdays and Fridays only.", against = "fact:coach" } } },
			{ id = "knife", text = "Can you gut a herring?", honest = { "Forty a minute. Thirty if I'm talking. I'm usually talking.", "Before you can say it. Before the herring can." }, slip = { { text = "I don't touch them. I have a girl for that.", why = "A fishwife's hands are her trade.", against = "trade" } } },
			{ id = "home", text = "What's Saltmarrow like?", honest = { "Wind. Salt in your tea. Not a tree taller than my husband.", "Grey, loud and honest. I miss it already." }, slip = { { text = "Sheltered. Lovely orchards along the front.", why = "Nothing grows taller than a man in Saltmarrow. The wind sees to it.", against = "town" } } },
		} },
	{ id = "lamplighter", chapter = 1, trade = "Lamplighter", town = "Crookwick", wants = { "candles", "douse", "steady" }, look = { outfit = "coat", hat = "top", extra = "staff" }, purpose = "Lighting the Lane",
		greeting = { "Evening. Or it will be, once I've done my round.", "I know your stool. I light the one above it." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Crookwick. Bridge end. I can see my own lamps from bed.", "Here. Never been further than the last lamp, and never wanted to." }, slip = { { text = "{otherTown}. I come in for the work.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "lamps", text = "How many lamps on the Lane?", honest = { "Thirty-one. Thirty, when number twelve's sulking.", "Thirty-one, and I know each by her cough." }, slip = { { text = "Oh, a dozen or so.", why = "Lantern Lane has thirty-one lamps. He lights them every night.", against = "fact:lamps" } } },
			{ id = "hour", text = "When do you light them?", honest = { "Dusk. Not a minute before: the oil comes out of my wages.", "When the bats come out. They're never wrong." }, slip = { { text = "Noon. Get it done early, I say.", why = "The lamps are lit at dusk. Oil costs money.", against = "fact:lamps" } } },
			{ id = "order", text = "Which end do you start?", honest = { "Bridge end, and up. Downhill with a full can is how my father died.", "From the bridge. You light towards home." }, slip = { { text = "Whichever I'm nearest. It varies.", why = "The lamps are always lit from the bridge end up.", against = "fact:lamps" } } },
			{ id = "snuff", text = "And in the morning?", honest = { "Round again at dawn with the snuffer. Nobody thanks you for that half.", "Out they all go, same order. I've seen more sunrises than a cockerel." }, slip = { { text = "They burn out on their own.", why = "Somebody has to put thirty-one lamps out. It is him.", against = "trade" } } },
		} },
	{ id = "schoolmaster", chapter = 1, trade = "Schoolmaster", wants = { "steady", "silence", "finding" }, look = { outfit = "coat", hat = "none", extra = "glasses" }, purpose = "Classroom demonstrations",
		greeting = { "Good day. Is that how you spell 'wands'? Just asking.", "Forgive the chalk. It gets into everything, including the soup." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. The schoolhouse with the leak.", "{town}. I teach there, in the sense that I am present." }, slip = { { text = "{otherTown}. A fine academy.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "pupils", text = "How many pupils?", honest = { "Twenty-three, and one who comes for the stove.", "Nineteen today. It's blackberry season." }, slip = { { text = "None, at the moment. It's very peaceful.", why = "A schoolmaster without pupils is a man in a room.", against = "trade" } } },
			{ id = "sums", text = "Quick: seven nines?", honest = { "Sixty-three. Don't test me, I do it for a living.", "Sixty-three. Next you'll want the kings." }, slip = { { text = "Fifty-six. No. Sixty. It's been a long day.", why = "He teaches the nine times table every morning.", against = "trade" } } },
			{ id = "age", text = "Long at it?", honest = { "Since I was twenty. You can work it out; I'd rather not.", "Longer than the desks." }, slip = { { text = "Forty years, man and boy.", why = "Forty years' teaching, and the papers say he is {age}.", against = "papers:age" } } },
			{ id = "holiday", text = "When do they break up?", honest = { "Harvest. You can't teach a child who's in a field.", "When the corn's ready. The corn decides." }, slip = { { text = "They don't. I keep them all year.", why = "Every school empties for harvest.", against = "trade" } } },
		} },
	{ id = "charcoal", chapter = 2, trade = "Charcoal burner", town = "Oakhanger", wants = { "douse", "kindle", "weather" }, look = { outfit = "traveller", hat = "hood" }, purpose = "Managing the burn",
		greeting = { "Don't shake hands. You'll never get it off.", "'Scuse the black. It's clean dirt." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Oakhanger. Half a day through the trees.", "The Oakhanger woods. I don't come out often. Too bright." }, slip = { { text = "{otherTown}. Good timber there.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "clamp", text = "How long does a burn take?", honest = { "Five days, and you don't sleep for any of them.", "Five days and nights. Let it flare once and you've made ash." }, slip = { { text = "An afternoon. You just set it going.", why = "A charcoal clamp smoulders for days and is watched every hour.", against = "trade" } } },
			{ id = "water", text = "Where do you get your water out there?", honest = { "The one well. Tuesdays are mine.", "There's a well. There's a rota. There's been words about the rota." }, slip = { { text = "The river. Runs right past the door.", why = "Oakhanger has no river. One well, and turns at it.", against = "town" } } },
			{ id = "wood", text = "What burns best?", honest = { "Alder for powder, oak for the smith. Never elder: bad luck and worse charcoal.", "Coppice hazel. Seven years' growth, cut in winter." }, slip = { { text = "Anything. Wood's wood.", why = "A burner can tell six woods by the smell of the smoke.", against = "trade" } } },
			{ id = "cough", text = "That's a cough.", honest = { "That's thirty years of smoke. It's not catching.", "I'd be worried if it stopped." }, slip = { { text = "I've never coughed in my life.", why = "Nobody burns charcoal and keeps clean lungs.", against = "self" } } },
		} },
	{ id = "coachman", chapter = 2, trade = "Coachman", town = "Saltmarrow", wants = { "finding", "weather", "luck" }, look = { outfit = "coat", hat = "top", extra = "scarf" }, purpose = "Calming horses",
		greeting = { "Ten minutes, then I'm due on the box.", "Whoa. Sorry. Habit." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Saltmarrow. Well, the road between. I live on the road.", "Saltmarrow end. The horses know the way better than I do." }, slip = { { text = "{otherTown}. I drive that run.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "days", text = "Which days do you run?", honest = { "Tuesdays and Fridays, and God help you on a Wednesday.", "Tuesday out, Friday out. The rest is mending harness." }, slip = { { text = "Every day but Sunday.", why = "The Saltmarrow coach runs Tuesdays and Fridays.", against = "fact:coach" } } },
			{ id = "team", text = "How many horses?", honest = { "Four. Two that pull and two that think about it.", "Four in hand, and I know which one's lying." }, slip = { { text = "Just the one. He's very strong.", why = "Nobody draws a coach over that road with one horse.", against = "trade" } } },
			{ id = "tarn", text = "Ever take her up to High Tarn?", honest = { "On wheels? You've not seen the road. There isn't one.", "Nothing goes up there that hasn't got its own legs." }, slip = { { text = "Twice a week. Lovely run.", why = "Nothing on wheels goes to High Tarn.", against = "fact:coach" } } },
			{ id = "fare", text = "What's the fare?", honest = { "Sixpence inside, threepence on top, nothing if you're sick.", "Sixpence, and you hold your own hat." }, slip = { { text = "I never ask. People give what they like.", why = "A coachman who does not know his fare is not a coachman.", against = "trade" } } },
		} },
	{ id = "clerk", chapter = 2, trade = "Registry clerk", town = "Crookwick", wants = { "steady", "mending", "locks" }, look = { outfit = "coat", hat = "none", extra = "glasses" }, purpose = "Sealing documents",
		greeting = { "Good morning. I shall need a receipt.", "Is there a form for this? There ought to be a form." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Crookwick. I can see the registry from my lodgings, which is a mixed blessing.", "Here. I have never seen the point of elsewhere." }, slip = { { text = "{otherTown}. I am on loan.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "who", text = "Who's registrar now?", honest = { "Miss Quill. Since 310. Before her, Mr Plumb, who could not spell.", "Hester Quill. I sharpen her pens. She notices." }, slip = { { text = "Old Mr Plumb, bless him. Still at his desk.", why = "Odo Plumb retired in 309. Hester Quill has been registrar since 310.", against = "papers:registrar" } } },
			{ id = "hours", text = "When's the registry open?", honest = { "Mornings. Shut Wednesdays. People try anyway.", "Nine till twelve. At twelve Miss Quill dines, and the door knows it." }, slip = { { text = "All day, every day. We never close.", why = "The registry opens mornings and shuts on Wednesdays.", against = "fact:registry" } } },
			{ id = "seal", text = "How many lanterns on the town seal?", honest = { "Six, round a crooked key. I press it forty times a morning.", "Six. I see them when I shut my eyes." }, slip = { { text = "Seven. I ought to know.", why = "The town seal has six lanterns.", against = "papers:seal" } } },
			{ id = "year", text = "Anything on file from 297?", honest = { "Nothing. Not a sheet. We did not open. Nobody was in a state to.", "The shelf for 297 is empty. I dust it anyway." }, slip = { { text = "Shelves of it. A very busy year.", why = "Nothing was issued in 297. The registry never opened.", against = "fact:guild" } } },
		} },
	{ id = "apothecary", chapter = 2, trade = "Apothecary", wants = { "healing", "steady", "garden" }, look = { outfit = "robe", hat = "none", extra = "satchel" }, purpose = "Compounding remedies",
		greeting = { "Don't touch the satchel. Half of it is medicine.", "You're pale. Liver. No charge for that." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. The shop with the green bottle in the window.", "{town}. Under the sign of the pestle. It's been stolen twice." }, slip = { { text = "{otherTown}. A much better class of invalid.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "remedy", text = "What's good for a cough?", honest = { "Honey, horehound and stopping talking.", "Coltsfoot, taken hot. Or moving away from the charcoal burners." }, slip = { { text = "Leeches. Leeches for everything.", why = "Nobody leeches a cough. Not even a bad apothecary.", against = "trade" } } },
			{ id = "poison", text = "Sell much poison?", honest = { "Rats only, and I write the name down. Your name.", "I keep it locked, and I keep a book. People forget about the book." }, slip = { { text = "As much as anybody wants. I don't pry.", why = "Every apothecary keeps a poison book. It is the law, and their neck.", against = "trade" } } },
			{ id = "garden", text = "Grow your own?", honest = { "Foxglove, feverfew, far too much mint.", "Everything but the mandrake. The neighbours complained." }, slip = { { text = "I buy it all in. Can't abide plants.", why = "An apothecary who cannot abide plants has nothing to sell.", against = "self" } } },
			{ id = "hours", text = "Do you open Thursdays?", honest = { "Thursday's my best day. The whole market has a headache by three.", "Market day? I don't shut till the last drunk's been seen to." }, slip = { { text = "I shut Thursdays. Nobody's about.", why = "Thursday is market day. The whole town is about.", against = "fact:market" } } },
		} },
	{ id = "gravedigger", chapter = 3, trade = "Gravedigger", wants = { "warding", "silence", "finding" }, look = { outfit = "coat", hat = "wide", extra = "none" }, purpose = "Settling the restless",
		greeting = { "Don't get up. They never do.", "I'm told I've a calming manner. It's the practice." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. The low end, by the yews.", "{town} churchyard. I've a cottage in it. The neighbours are no trouble." }, slip = { { text = "{otherTown}. Lovely soil.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "depth", text = "How deep?", honest = { "Six foot. Five if I liked them less. Don't write that down.", "Six, and square at the corners. They can't complain, but I'd know." }, slip = { { text = "Oh, a couple of foot does it.", why = "Six feet. Everybody knows that who has ever heard a joke.", against = "trade" } } },
			{ id = "bells", text = "Do they still ring St Bride's for a burying?", honest = { "Not since the water came up in 301. Nobody rings those on purpose.", "Those bells? You'd have to swim. And you'd not like what answered." }, slip = { { text = "Every time. Lovely peal.", why = "St Bride's-under-Water flooded in 301. Its bells are not rung.", against = "fact:bells" } } },
			{ id = "night", text = "Work nights?", honest = { "Never. You dig by day so you can see what you're standing on.", "Day work. At night I lock the gate and mind my own business." }, slip = { { text = "Only nights. It's cooler.", why = "No honest gravedigger digs at night.", against = "trade" } } },
			{ id = "quiet", text = "Quiet year?", honest = { "Fifteen years ago there was a night I'd nothing to bury and thirteen to mourn. That was the bad one.", "Steady. It's a steady trade. I've said so on the sign." }, slip = { { text = "Since '97? Can't say I noticed anything that year.", why = "Thirteen wandmakers vanished in one night in 297. A gravedigger noticed.", against = "fact:guild" } } },
		} },
	{ id = "ratcatcher", chapter = 3, trade = "Ratcatcher", wants = { "scare", "finding", "locks" }, look = { outfit = "traveller", hat = "cap", extra = "satchel" }, purpose = "Driving out vermin",
		greeting = { "Don't mind the bag moving.", "You've got mice. I can hear them. No, it's the bag." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. Wherever there's a cellar.", "{town}, cellar by cellar. I know it from underneath." }, slip = { { text = "{otherTown}. Terrible rats there. Wonderful.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "method", text = "How do you catch them?", honest = { "Terrier, ferret, patience. In that order.", "You don't catch a rat. You out-think him. Then the dog catches him." }, slip = { { text = "I ask them to leave.", why = "Rats do not leave when asked.", against = "trade" } } },
			{ id = "pay", text = "How are you paid?", honest = { "By the tail. Twopence a dozen. I've been cheated with string.", "Tails. The town clerk counts them. He hates it." }, slip = { { text = "By the hour. Whether I catch any or not.", why = "Ratcatchers are paid by the tail everywhere.", against = "trade" } } },
			{ id = "dog", text = "What's the dog called?", honest = { "Mercy. She hasn't any.", "Bishop. He's thorough and he never forgives." }, slip = { { text = "I don't use one. Filthy animals.", why = "A ratcatcher who calls dogs filthy has never met his own trade.", against = "self" } } },
			{ id = "worst", text = "Worst job you've had?", honest = { "The Guild Hall cellar, the year after it shut. They'd eaten the minutes.", "Under the bridge. I don't work under the bridge now. He was polite about it." }, slip = { { text = "The Guild Hall, last week. Very busy in there.", why = "The Guild Hall has been shut since 297.", against = "fact:guild" } } },
		} },
	{ id = "bargee", chapter = 3, trade = "Bargee", wants = { "weather", "douse", "luck" }, look = { outfit = "coat", hat = "cap", extra = "scarf" }, purpose = "Easing lock gates",
		greeting = { "I'll stand. I roll if I sit.", "Is the floor moving? No. That's me. Carry on." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}, when I'm tied up. The cut, otherwise.", "{town}'s where the boat's registered. I'm registered wherever she is." }, slip = { { text = "{otherTown}. You get a better mooring.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "cargo", text = "What are you carrying?", honest = { "Slate down, coal up. One's dirty and the other's heavy.", "Salt, this trip. Don't lick the boat." }, slip = { { text = "Passengers. In first class.", why = "There is no first class on a coal barge.", against = "trade" } } },
			{ id = "horse", text = "Who pulls her?", honest = { "A horse called Admiral. He's never seen the sea and I've not told him.", "Old horse, long rope, no hurry." }, slip = { { text = "She's got a sail. We fairly fly.", why = "Nobody sails a canal. The horse walks the towpath.", against = "trade" } } },
			{ id = "bridge", text = "Do you pass under the troll's bridge?", honest = { "Twice a week. You leave a jar of jam on the parapet and you don't look up.", "I do. I've a standing order with the jam woman." }, slip = { { text = "Troll? There's no troll. Old wives' talk.", why = "Everybody who works that water knows what lives under the bridge.", against = "town" } } },
			{ id = "swim", text = "Can you swim?", honest = { "Not a stroke. None of us can. It encourages care.", "No. And the boat knows it." }, slip = { { text = "Like a fish. I go in every morning.", why = "Bargees famously cannot swim, and the cut is not for bathing.", against = "trade" } } },
		} },
	{ id = "tinker", chapter = 3, trade = "Tinker", wants = { "mending", "locks", "luck" }, look = { outfit = "traveller", hat = "wide", extra = "satchel" }, purpose = "Mending pots",
		greeting = { "Any pots? Pans? Kettles with opinions?", "I heard a lid rattle. Was that you?" },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}, this month. Ask me again in the spring.", "{town}'s where they wrote it down. I'm from the road." }, slip = { { text = "{otherTown}. Fine folk. Terrible pots.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "mend", text = "What can you mend?", honest = { "Anything that held water once. And one thing that never did.", "Pots, pans, a clock if it's not proud." }, slip = { { text = "Nothing, really. I just carry the tools.", why = "A tinker who mends nothing is a man with a heavy bag.", against = "trade" } } },
			{ id = "tin", text = "What's solder made of?", honest = { "Tin and lead, and a bit of luck you don't mention.", "Two of tin to one of lead. My father's hand shook; his was half and half." }, slip = { { text = "Silver. Pure silver. I use nothing else.", why = "Nobody mends a saucepan in silver.", against = "trade" } } },
			{ id = "market", text = "Will you stay for the market?", honest = { "Thursday? Wouldn't miss it. Every dropped kettle in the county.", "I'll be by the horse trough Thursday, where the shouting is." }, slip = { { text = "Saturday's market? I might.", why = "Market day is Thursday.", against = "fact:market" } } },
			{ id = "road", text = "Which way did you come in?", honest = { "Over the bridge, quick, with my hat off. You know why.", "Down the Lane with the lamps coming on. Prettiest thing I'll see this year." }, slip = { { text = "Down from High Tarn in the cart.", why = "Nothing on wheels comes down from High Tarn.", against = "fact:coach" } } },
		} },
	{ id = "sweep", chapter = 2, trade = "Chimney sweep", wants = { "douse", "scare", "mending" }, look = { outfit = "coat", hat = "top", extra = "staff" }, purpose = "Clearing flues",
		greeting = { "I'll not sit. Nor lean. Nor touch anything.", "Lucky to shake hands with a sweep. Unlucky for your cuffs." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. Every roof of it.", "{town}. I know it by its chimneys: who burns coal, who burns the furniture." }, slip = { { text = "{otherTown}. Taller stacks there.", why = "The papers say {town}.", against = "papers:town" } } },
			{ id = "brush", text = "What do you use?", honest = { "Brush and rods. Hazel rods: they bend where the flue does.", "A brush like a hedgehog on a stick, and my own two knees." }, slip = { { text = "A goose. You drop it down and it does the rest.", why = "He is joking, or he has never swept anything.", against = "trade" } } },
			{ id = "soot", text = "What do you do with the soot?", honest = { "Sell it. Gardeners swear by it. That's how I've a marrow this size.", "Sixpence a sack to the allotments. Nothing's wasted." }, slip = { { text = "Leave it. It's the householder's.", why = "Soot is half a sweep's income.", against = "trade" } } },
			{ id = "season", text = "Busy now?", honest = { "First frost, and suddenly everyone remembers they've a chimney.", "Autumn's mad. Summer I do weddings. You kiss the sweep. It's a living." }, slip = { { text = "Never. People don't have fires this time of year.", why = "It is October. Every grate in the county is lit.", against = "self" } } },
			{ id = "lamp", text = "Up early?", honest = { "Before the lamps go out. I like the roofs to myself.", "I'm on the tiles while the lamplighter's still snuffing." }, slip = { { text = "I start about noon, when the lamps are lit.", why = "The lamps are lit at dusk, not noon.", against = "fact:lamps" } } },
		} },
	-- the last customer: never in the ordinary queue (special). All four questions are always there to ask; he answers at least three of them truthfully.
	{ id = "hollow", special = true, chapter = 6, trade = "Inspector", town = "Crookwick", wants = { "unmaking" }, look = { outfit = "robe", hat = "none" },
		person = { name = "Vesper Hollow", first = "Vesper", surname = "Hollow", kind = "m" }, papers = { seal = "seven", hand = "hook" }, purpose = "A little quiet",
		greeting = { "Good afternoon. I am not here about the certificate. I believe I am next.", "Good afternoon. I have queued. I hope that was correct." },
		questions = {
			{ id = "what", text = "What's it for?", honest = { "To make a little quiet. I said so the last time, too." }, slip = { { text = "Nothing in particular. I like to have one by me.", why = "He has never once done a thing for nothing in particular.", against = "self" } } },
			{ id = "whom", text = "Quiet for whom?", honest = { "Do you know, you are the first to ask me that. For me. And then, to be fair, for everybody." }, slip = { { text = "For a sick friend.", why = "There is no friend. That may be the truest thing about him.", against = "self" } } },
			{ id = "from", text = "Come far?", honest = { "Tallow Street. The pigeons and I have an understanding." }, slip = { { text = "Straight from a meeting at the Guildhall. It ran on.", why = "The Guild Hall has been shut since 297. The meeting was pigeons.", against = "fact:guild" } } },
			{ id = "last", text = "What became of the last one you bought?", honest = { "It broke. Thirteen was rather more than it was made for." }, slip = { { text = "I have never had occasion to use it.", why = "Thirteen dead lamps say he used it once.", against = "self" } } },
		} },
}
-- A second layer for every cover. honest = innocent people who sound guilty; slip = lies that nearly pass and can always be checked (papers, almanac, common sense).
local more: { [string]: any } = {
	baker = { greeting = { "I've been told I stare. It's the ovens. I'm waiting for you to rise." }, honest = { from = "Why, who's asking? Sorry. {town}. I've been up since three and everything sounds like an accusation.", oven = "Nobody. It's out. It's been out since Tuesday. I don't want to talk about Tuesday." }, slip = {
		hours = { text = "Six, with the sun. You need the light to see the dough.", why = "Bread is on the counter by six. It is made in the dark.", against = "trade" },
		rise = { text = "Salt. The more salt, the higher it goes.", why = "Salt holds dough down. That is what it is for.", against = "trade" },
		best = { text = "Wednesday's market cobs. I bake double.", why = "Market day is Thursday.", against = "fact:market" },
	} },
	midwife = { greeting = { "Don't tell me your birthday. I'll only remember it." }, honest = { from = "{town}. Or I was this morning. I've been in four kitchens since.", night = "I haven't slept since Sunday, I can see colours round you, and I've just put salt in my own tea. So, yes.", basket = "I'd sooner not say. No. It's cake. I was hoping nobody would ask." }, slip = {
		count = { text = "Four hundred and six. All of them boys.", why = "Four hundred and six births, and not one girl. That is not a career. That is a number somebody gave her.", against = "trade" },
		fee = { text = "A guinea, in advance.", why = "A guinea is half a year's rent. Nobody who has been in those kitchens would ask it.", against = "trade" },
	} },
	shepherd = { greeting = { "You're standing on my shadow. No, you're all right. Stay there. It's company." }, honest = { from = "High Tarn. I've not spoken to a person since August. Am I doing it right?", count = "Two hundred and twelve. I say goodnight to them by name. It takes until morning.", dog = "She died in March. I still whistle. Something comes. I don't look round." }, slip = {
		shear = { text = "April, soon as the lambs are down.", why = "April in High Tarn is still snow. Shearing is June.", against = "fact:shearing" },
		hill = { text = "Quiet, once you're above the trees.", why = "There are no trees at High Tarn to get above.", against = "town" },
	} },
	fishwife = { greeting = { "I'm cold to the elbow, dear, don't shake. Forty years in a bucket of ice." }, honest = { from = "Saltmarrow. Sniff. There. Nobody'd forge that.", knife = "I could do you in four seconds. A herring, I mean. I meant a herring." }, slip = {
		tide = { text = "Four o'clock, every afternoon. You could set your watch.", why = "The tide moves on by the best part of an hour each day. No two days have the same four o'clock.", against = "trade" },
		coach = { text = "Yesterday's coach. Monday's always half empty.", why = "The Saltmarrow coach runs Tuesdays and Fridays. There is no Monday coach.", against = "fact:coach" },
		home = { text = "Very pretty from up in the elms.", why = "Nothing at Saltmarrow grows taller than a man.", against = "town" },
	} },
	lamplighter = { greeting = { "I counted thirty-two coming up here. I don't like that. There's thirty-one." }, honest = { from = "Crookwick. I talk to them, you know. The lamps. They're better listeners than some.", hour = "When it's time. I don't have a watch. I get a feeling in this tooth." }, slip = {
		lamps = { text = "Thirty-one. Forty-four, with the shops.", why = "The thirteen shop lamps have not been lit since 297. Nobody on the round counts them any more.", against = "fact:shoplamps" },
		order = { text = "Top of the Lane, down to the bridge. Saves the legs.", why = "The lamps are lit from the bridge end up. He would be walking home in the dark.", against = "fact:lamps" },
		snuff = { text = "I leave them for the day man.", why = "There is no day man. There is him.", against = "trade" },
	} },
	schoolmaster = { greeting = { "Don't slouch. Oh, I am sorry. I can't turn it off." }, honest = { from = "{town}. Is that right? Yes. It's been a long term.", pupils = "Thirty-one on the register. Thirty in the room. One I've never seen, but the work comes in." }, slip = {
		sums = { text = "Sixty-three. And eight eights are sixty-six.", why = "Eight eights are sixty-four. He offered it, too. He wanted to look like a schoolmaster.", against = "trade" },
		age = { text = "I taught your registrar her letters. Miss Quill sat at the front.", why = "Hester Quill has been registrar since 310, and the papers say he is {age}. Ask him when.", against = "papers:age" },
		holiday = { text = "August, for the seaside.", why = "The children of this county spend August in a field. They break up for harvest.", against = "trade" },
	} },
	charcoal = { greeting = { "I'll stand by the door. I smoulder." }, honest = { from = "Oakhanger. I've not been in a room since Easter. How do you stand it, with the lid on?", wood = "You can hear which is which when they burn. Oak complains. Birch laughs. I'm on my own a lot.", cough = "It stopped in the night once. I lay there waiting for it. Worst hour of my life." }, slip = {
		clamp = { text = "Two days, if you keep it burning bright.", why = "A clamp that burns bright is a bonfire. It smoulders for five days or you have ash.", against = "trade" },
		water = { text = "I fetch it up from the mill.", why = "A mill needs a river. Oakhanger has one well.", against = "town" },
	} },
	coachman = { greeting = { "Don't stand behind me. Sorry. That's for horses." }, honest = { from = "Saltmarrow. I think. I've been asleep since the milestone. The horses brought me.", team = "Four. There were five this morning, when I counted in the fog. I didn't harness five.", fare = "Sixpence. A gentleman gave me a gold piece on Friday. It burnt my hand, it was so cold. I threw it off the bridge." }, slip = {
		days = { text = "Tuesdays and Thursdays. I'm in for the market.", why = "The coach runs Tuesdays and Fridays. It misses the market, and everyone complains of it.", against = "fact:coach" },
		tarn = { text = "Only in summer, when the road's dry.", why = "There is no coach road to High Tarn, wet or dry.", against = "fact:coach" },
	} },
	clerk = { greeting = { "I have brought my own pen. One hears things." }, honest = { from = "Crookwick. Is that a trap? It says so on the paper. I wrote the paper.", seal = "Six. I dreamed there were seven. I woke up and went and counted. At the office. In my nightshirt." }, slip = {
		who = { text = "Miss Quill. She took over from Mr Plumb in 305.", why = "Odo Plumb signed until 309. Hester Quill began in 310. A clerk would know it in his sleep.", against = "papers:registrar" },
		hours = { text = "Mornings. Wednesday's our busy day.", why = "The registry is shut on Wednesdays.", against = "fact:registry" },
		year = { text = "There's the one drawer. January, before it all happened.", why = "Nothing was issued in 297. The registry never opened, January or any other month.", against = "papers:issued" },
	} },
	apothecary = { greeting = { "Your left eye's bigger. Has it always been? Good. I'll stop looking." }, honest = { from = "{town}. Forgive me if I sway. I test everything myself.", remedy = "For yours or for the one behind you? My mistake. That's a coat.", garden = "Everything. I sing to the nightshade. It's coming on beautifully, and the cat won't go near me." }, slip = {
		poison = { text = "A little arsenic, for the rats. Nobody's ever asked me to write it down.", why = "The poison book is the law. Every ounce, every name.", against = "trade" },
		hours = { text = "Mornings, except market day. Wednesday, isn't it?", why = "Market day is Thursday, and it is the best day an apothecary has.", against = "fact:market" },
	} },
	gravedigger = { greeting = { "Eleven inches round the collar. Sorry. I measure. It isn't personal." }, honest = { from = "{town}. I live with four hundred people and I've not had a cross word in years.", night = "I've been asked to. Gentleman, very polite. Wanted thirteen dug and nothing put in them. I said no. He thanked me.", quiet = "Too quiet. I put my ear to the ground last week. I know it's quiet DOWN there. It was quieter." }, slip = {
		depth = { text = "Six foot. Four in winter, when the ground's hard.", why = "It is six in every weather. That is why he has a pickaxe.", against = "trade" },
		bells = { text = "They did for my grandfather. Three years back, that'd be.", why = "St Bride's flooded in 301. Nobody has rung those bells on purpose since.", against = "fact:bells" },
	} },
	ratcatcher = { greeting = { "They like me. That's the awful part." }, honest = { from = "{town}. Underneath it. I came up for you specially. It's very bright, isn't it?", pay = "Twopence a dozen. I've been paid not to come back, too. That was a wedding.", dog = "Bishop. He won't come in. He's never not come in. No, no, I'm sure it's the cat." }, slip = {
		method = { text = "Poison down, and home for my tea.", why = "Poisoned rats die in the wall and he'd not get a tail for one of them. He is paid by the tail.", against = "trade" },
		worst = { text = "The Guild Hall, last winter. They left me a good dinner out.", why = "The Guild Hall has been shut since 297. There was nobody to leave a dinner.", against = "fact:guild" },
	} },
	bargee = { greeting = { "I've not blinked since the lock. You get out of the way of it." }, honest = { from = "{town}, it says. I can't read it. Does it say {town}? Then that's me.", cargo = "Coal. And a box I was paid to carry and not to ask. I asked. It's hats.", swim = "No. I fell in once. It was very quiet. I don't care to talk about how nice it was." }, slip = {
		horse = { text = "Two of them, one each bank.", why = "There is one towpath. The other bank is hedges.", against = "trade" },
		bridge = { text = "Twice a week. You drop a penny in for him.", why = "What he takes is jam. A penny goes in the water, and he throws it back.", against = "town" },
	} },
	tinker = { greeting = { "I'll pay in coins. Real ones. Why did I say real?" }, honest = { from = "Depends who's asking and what they're owed. {town}. It's {town}. Put it down as {town}.", mend = "I'd a kettle once that screamed when it was empty. I couldn't mend that. I buried it.", road = "Over the bridge. He asked me a riddle and I got it right, and he looked so sad I went back and got it wrong." }, slip = {
		tin = { text = "Lead, mostly, and brass to make it run.", why = "Brass melts far hotter than any tinker's fire. It is tin that makes solder run.", against = "trade" },
		market = { text = "I'll stop on for it. Wednesday, they told me.", why = "Market day is Thursday. A tinker lives by it.", against = "fact:market" },
	} },
	sweep = { greeting = { "I leave footprints. They're only soot. Rub one if you like. People have started asking me to." }, honest = { from = "{town}. I came over the roofs. Is that not how people come?", soot = "I keep some. In jars. By street. Don't look at me like that, it's a hobby.", season = "Too busy. Everybody wants a fire, and then they want it bigger. Nobody says what they've heard." }, slip = {
		brush = { text = "Holly bush on a rope, same as everybody.", why = "Holly on a rope takes two people, one on the roof and one at the hearth. He works alone.", against = "trade" },
		lamp = { text = "About six. I wave to the lamplighter on his way out to light them.", why = "At six in the morning he is putting them out.", against = "fact:lamps" },
	} },
}
for _, c: any in Covers.list do
	local m = more[c.id]
	if m then
		for _, g in m.greeting do table.insert(c.greeting, g) end
		for _, q in c.questions do
			if m.honest[q.id] then table.insert(q.honest, m.honest[q.id]) end
			if m.slip[q.id] then table.insert(q.slip, m.slip[q.id]) end
		end
	end
end
Covers.byId = {} :: { [string]: any }
for _, c in Covers.list do Covers.byId[c.id] = c end
return Covers
