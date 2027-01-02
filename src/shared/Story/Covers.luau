--!strict
-- TRADES (pure). Owner: cast. The strangers in the queue: a wardrobe, two ways of saying hello and five or six ordinary questions each. The regulars (Story/Regulars) borrow only the wardrobe.
-- Covers.list = { Cover }, Covers.byId[id]
-- Cover = { id, chapter, trade, town? (fixed home town; nil = any from Papers.towns), wants = {want ids that suit},
--   look = {outfit?, hat?, extra?} hints for Looks.random, greeting = {lines when they reach the counter}, purpose,
--   questions = { { id, text (what the player asks), honest = {answers} } } }
-- Texts hold {vars}: fill with Util.fill(text, person.vars) where person comes from Papers.person(rng, cover, day).
local Covers = {}
Covers.list = {
	{ id = "baker", chapter = 1, trade = "Baker", wants = { "candles", "mending", "scare" }, look = { outfit = "apron", hat = "cap" }, purpose = "Oven lighting",
		greeting = { "Evening. Excuse the flour, it's structural.", "Don't mind the smell of yeast. I've stopped noticing; my wife hasn't." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. My feet have opinions about it.", "From {town}, and I'd like to be back before the second batch." } },
			{ id = "hours", text = "When does a baker start work?", honest = { "Four. You learn to hate larks.", "Half past three, with the fire. The bread waits for nobody." } },
			{ id = "best", text = "What sells best?", honest = { "The penny cob. Always the penny cob.", "Lardy cake on a Thursday, when the market crowd is in." } },
			{ id = "rise", text = "What do you raise it with?", honest = { "Barm from the brewer. Smells like a wet dog, works like a miracle.", "Yesterday's dough. It's older than my eldest." } },
			{ id = "oven", text = "Who's minding the oven?", honest = { "My lad. He'll have burnt something. He always has.", "My wife, and she'll tell me about it for a week." } },
		} },
	{ id = "midwife", chapter = 1, trade = "Midwife", wants = { "healing", "mending", "warding" }, look = { outfit = "dress", hat = "bonnet", extra = "basket" }, purpose = "Easing births",
		greeting = { "Sit down if you like. No? People never do, round me.", "I've been up since yesterday. Be quick and be kind." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}, and half the people in it came through my hands.", "{town}. I could walk it asleep. I have." } },
			{ id = "night", text = "Busy night?", honest = { "Twins, in a house with one candle.", "Quiet. I don't trust quiet." } },
			{ id = "count", text = "How many have you delivered?", honest = { "Four hundred and six. I stopped counting. Then I started again.", "Enough that I'm godmother to a street." } },
			{ id = "basket", text = "What's in the basket?", honest = { "String, scissors, gin. The gin is for me.", "Clean linen and a boiled sweet for the father." } },
			{ id = "fee", text = "What do you charge?", honest = { "A shilling, or a hen, or a promise. I've a lot of hens.", "What they have. It's never much. It's always something." } },
		} },
	{ id = "shepherd", chapter = 1, trade = "Shepherd", town = "High Tarn", wants = { "finding", "weather", "scare" }, look = { outfit = "traveller", hat = "wide", extra = "staff" }, purpose = "Finding strays",
		greeting = { "Don't mind the smell. That's lanolin. Mostly.", "Evening. Is that door always that low?", "I'm not used to people. You'll have to go slowly." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "High Tarn. A day and a half, and my knees counted every step.", "Down from High Tarn. First time off the hill since the spring." } },
			{ id = "shear", text = "When do you shear?", honest = { "June. Any earlier and they catch their death.", "Midsummer, with every cousin I've got and a barrel." } },
			{ id = "count", text = "How many in the flock?", honest = { "Two hundred and twelve. Two hundred and eleven. Bother.", "Ten score and a few I'm not admitting to." } },
			{ id = "hill", text = "What's it like up there?", honest = { "Slate and wind. Snow on the tops before you've your hay in.", "Bare. You can see weather coming a day off, and it still gets you." } },
			{ id = "dog", text = "Good dog?", honest = { "Better than me. She'd run the flock herself if she could count.", "Old Fly. Deaf now. Still knows before I do." } },
		} },
	{ id = "fishwife", chapter = 1, trade = "Fishwife", town = "Saltmarrow", wants = { "mending", "weather", "luck" }, look = { outfit = "apron", hat = "bonnet", extra = "basket" }, purpose = "Keeping the catch fresh",
		greeting = { "Mind the basket. It bites, some of it.", "You'll want the window open after I've gone. No offence taken.", "You'll want to stand upwind. No offence taken." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Saltmarrow, on the Tuesday coach, next to a man with a goose.", "Saltmarrow. You can tell by the gulls following me." } },
			{ id = "tide", text = "When do the boats go out?", honest = { "Morning tide, or not at all. The harbour's mud by noon.", "First light, on the flood. Miss it and you've a day to mend nets." } },
			{ id = "coach", text = "How did you get here?", honest = { "The coach. Tuesdays and Fridays, and it finds every hole in the road.", "Coach. I walked once. Once." } },
			{ id = "knife", text = "Can you gut a herring?", honest = { "Forty a minute. Thirty if I'm talking. I'm usually talking.", "Before you can say it. Before the herring can." } },
			{ id = "home", text = "What's Saltmarrow like?", honest = { "Wind. Salt in your tea. Not a tree taller than my husband.", "Grey, loud and honest. I miss it already." } },
		} },
	{ id = "lamplighter", chapter = 1, trade = "Lamplighter", town = "Crookwick", wants = { "candles", "douse", "steady" }, look = { outfit = "coat", hat = "top", extra = "staff" }, purpose = "Lighting the Lane",
		greeting = { "Evening. Or it will be, once I've done my round.", "I saw yours from the hill. Who does your wick? It's very even." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Crookwick. Bridge end. I can see my own lamps from bed.", "Here. Never been further than the last lamp, and never wanted to." } },
			{ id = "lamps", text = "How many lamps on the Lane?", honest = { "Thirty-one. Thirty, when number twelve's sulking.", "Thirty-one, and I know each by her cough." } },
			{ id = "hour", text = "When do you light them?", honest = { "Dusk. Not a minute before: the oil comes out of my wages.", "When the bats come out. They're never wrong." } },
			{ id = "order", text = "Which end do you start?", honest = { "Bridge end, and up. Downhill with a full can is how my father died.", "From the bridge. You light towards home." } },
			{ id = "snuff", text = "And in the morning?", honest = { "Round again at dawn with the snuffer. Nobody thanks you for that half.", "Out they all go, same order. I've seen more sunrises than a cockerel." } },
		} },
	{ id = "schoolmaster", chapter = 1, trade = "Schoolmaster", wants = { "steady", "silence", "finding" }, look = { outfit = "coat", hat = "none", extra = "glasses" }, purpose = "Classroom demonstrations",
		greeting = { "Good day. Is that how you spell 'wands'? Just asking.", "Forgive the chalk. It gets into everything, including the soup." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. The schoolhouse with the leak.", "{town}. I teach there, in the sense that I am present." } },
			{ id = "pupils", text = "How many pupils?", honest = { "Twenty-three, and one who comes for the stove.", "Nineteen today. It's blackberry season." } },
			{ id = "sums", text = "Quick: seven nines?", honest = { "Sixty-three. Don't test me, I do it for a living.", "Sixty-three. Next you'll want the kings." } },
			{ id = "age", text = "Long at it?", honest = { "Since I was twenty. You can work it out; I'd rather not.", "Longer than the desks." } },
			{ id = "holiday", text = "When do they break up?", honest = { "Harvest. You can't teach a child who's in a field.", "When the corn's ready. The corn decides." } },
		} },
	{ id = "charcoal", chapter = 2, trade = "Charcoal burner", town = "Oakhanger", wants = { "douse", "kindle", "weather" }, look = { outfit = "traveller", hat = "hood" }, purpose = "Managing the burn",
		greeting = { "Don't shake hands. You'll never get it off.", "'Scuse the black. It's clean dirt." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Oakhanger. Half a day through the trees.", "The Oakhanger woods. I don't come out often. Too bright." } },
			{ id = "clamp", text = "How long does a burn take?", honest = { "Five days, and you don't sleep for any of them.", "Five days and nights. Let it flare once and you've made ash." } },
			{ id = "water", text = "Where do you get your water out there?", honest = { "The one well. Tuesdays are mine.", "There's a well. There's a rota. There's been words about the rota." } },
			{ id = "wood", text = "What burns best?", honest = { "Alder for powder, oak for the smith. Never elder: bad luck and worse charcoal.", "Coppice hazel. Seven years' growth, cut in winter." } },
			{ id = "cough", text = "That's a cough.", honest = { "That's thirty years of smoke. It's not catching.", "I'd be worried if it stopped." } },
		} },
	{ id = "coachman", chapter = 2, trade = "Coachman", town = "Saltmarrow", wants = { "finding", "weather", "luck" }, look = { outfit = "coat", hat = "top", extra = "scarf" }, purpose = "Calming horses",
		greeting = { "Ten minutes, then I'm due on the box.", "Whoa. Sorry. Habit." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Saltmarrow. Well, the road between. I live on the road.", "Saltmarrow end. The horses know the way better than I do." } },
			{ id = "days", text = "Which days do you run?", honest = { "Tuesdays and Fridays, and God help you on a Wednesday.", "Tuesday out, Friday out. The rest is mending harness." } },
			{ id = "team", text = "How many horses?", honest = { "Four. Two that pull and two that think about it.", "Four in hand, and I know which one's lying." } },
			{ id = "tarn", text = "Ever take her up to High Tarn?", honest = { "On wheels? You've not seen the road. There isn't one.", "Nothing goes up there that hasn't got its own legs." } },
			{ id = "fare", text = "What's the fare?", honest = { "Sixpence inside, threepence on top, nothing if you're sick.", "Sixpence, and you hold your own hat." } },
		} },
	{ id = "clerk", chapter = 2, trade = "Registry clerk", town = "Crookwick", wants = { "steady", "mending", "locks" }, look = { outfit = "coat", hat = "none", extra = "glasses" }, purpose = "Sealing documents",
		greeting = { "Good evening. I shall need a receipt.", "Is there a form for this? There ought to be a form." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "Crookwick. I can see the registry from my lodgings, which is a mixed blessing.", "Here. I have never seen the point of elsewhere." } },
			{ id = "who", text = "Who's registrar now?", honest = { "Miss Quill. Since 310. Before her, Mr Plumb, who could not spell.", "Hester Quill. I sharpen her pens. She notices." } },
			{ id = "hours", text = "When's the registry open?", honest = { "Mornings. Shut Wednesdays. People try anyway.", "Nine till twelve. At twelve Miss Quill dines, and the door knows it." } },
			{ id = "year", text = "Anything on file from 297?", honest = { "Nothing. Not a sheet. We did not open. Nobody was in a state to.", "The shelf for 297 is empty. I dust it anyway." } },
		} },
	{ id = "apothecary", chapter = 2, trade = "Apothecary", wants = { "healing", "steady", "garden" }, look = { outfit = "robe", hat = "none", extra = "satchel" }, purpose = "Compounding remedies",
		greeting = { "Don't touch the satchel. Half of it is medicine.", "You're pale. Liver. No charge for that." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. The shop with the green bottle in the window.", "{town}. Under the sign of the pestle. It's been stolen twice." } },
			{ id = "remedy", text = "What's good for a cough?", honest = { "Honey, horehound and stopping talking.", "Coltsfoot, taken hot. Or moving away from the charcoal burners." } },
			{ id = "poison", text = "Sell much poison?", honest = { "Rats only, and I write the name down. Your name.", "I keep it locked, and I keep a book. People forget about the book." } },
			{ id = "garden", text = "Grow your own?", honest = { "Foxglove, feverfew, far too much mint.", "Everything but the mandrake. The neighbours complained." } },
			{ id = "hours", text = "Do you open Thursdays?", honest = { "Thursday's my best day. The whole market has a headache by three.", "Market day? I don't shut till the last drunk's been seen to." } },
		} },
	{ id = "gravedigger", chapter = 3, trade = "Gravedigger", wants = { "warding", "silence", "finding" }, look = { outfit = "coat", hat = "wide", extra = "none" }, purpose = "Settling the restless",
		greeting = { "Don't get up. They never do.", "I'm told I've a calming manner. It's the practice." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. The low end, by the yews.", "{town} churchyard. I've a cottage in it. The neighbours are no trouble." } },
			{ id = "depth", text = "How deep?", honest = { "Six foot. Five if I liked them less. Don't write that down.", "Six, and square at the corners. They can't complain, but I'd know." } },
			{ id = "bells", text = "Do they still ring St Bride's for a burying?", honest = { "Not since the water came up in 301. Nobody rings those on purpose.", "Those bells? You'd have to swim. And you'd not like what answered." } },
			{ id = "night", text = "Work nights?", honest = { "Never. You dig by day so you can see what you're standing on.", "Day work. At night I lock the gate and mind my own business." } },
			{ id = "quiet", text = "Quiet year?", honest = { "Fifteen years ago there was a night I'd nothing to bury and thirteen to mourn. That was the bad one.", "Steady. It's a steady trade. I've said so on the sign." } },
		} },
	{ id = "ratcatcher", chapter = 3, trade = "Ratcatcher", wants = { "scare", "finding", "locks" }, look = { outfit = "traveller", hat = "cap", extra = "satchel" }, purpose = "Driving out vermin",
		greeting = { "Don't mind the bag moving.", "You've got mice. I can hear them. No, it's the bag." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. Wherever there's a cellar.", "{town}, cellar by cellar. I know it from underneath." } },
			{ id = "method", text = "How do you catch them?", honest = { "Terrier, ferret, patience. In that order.", "You don't catch a rat. You out-think him. Then the dog catches him." } },
			{ id = "pay", text = "How are you paid?", honest = { "By the tail. Twopence a dozen. I've been cheated with string.", "Tails. The town clerk counts them. He hates it." } },
			{ id = "dog", text = "What's the dog called?", honest = { "Mercy. She hasn't any.", "Bishop. He's thorough and he never forgives." } },
			{ id = "worst", text = "Worst job you've had?", honest = { "The Guild Hall cellar, the year after it shut. They'd eaten the minutes.", "Under the bridge. I don't work under the bridge now. He was polite about it." } },
		} },
	{ id = "bargee", chapter = 3, trade = "Bargee", wants = { "weather", "douse", "luck" }, look = { outfit = "coat", hat = "cap", extra = "scarf" }, purpose = "Easing lock gates",
		greeting = { "I'll stand. I roll if I sit.", "Is the ground moving? No. That's me. Carry on." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}, when I'm tied up. The cut, otherwise.", "{town}'s where the boat's registered. I'm registered wherever she is." } },
			{ id = "cargo", text = "What are you carrying?", honest = { "Slate down, coal up. One's dirty and the other's heavy.", "Salt, this trip. Don't lick the boat." } },
			{ id = "horse", text = "Who pulls her?", honest = { "A horse called Admiral. He's never seen the sea and I've not told him.", "Old horse, long rope, no hurry." } },
			{ id = "bridge", text = "Do you pass under the troll's bridge?", honest = { "Twice a week. You leave a jar of jam on the parapet and you don't look up.", "I do. I've a standing order with the jam woman." } },
			{ id = "swim", text = "Can you swim?", honest = { "Not a stroke. None of us can. It encourages care.", "No. And the boat knows it." } },
		} },
	{ id = "tinker", chapter = 3, trade = "Tinker", wants = { "mending", "locks", "luck" }, look = { outfit = "traveller", hat = "wide", extra = "satchel" }, purpose = "Mending pots",
		greeting = { "Any pots? Pans? Kettles with opinions?", "I heard a lid rattle. Was that you?" },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}, this month. Ask me again in the spring.", "{town}'s where they wrote it down. I'm from the road." } },
			{ id = "mend", text = "What can you mend?", honest = { "Anything that held water once. And one thing that never did.", "Pots, pans, a clock if it's not proud." } },
			{ id = "tin", text = "What's solder made of?", honest = { "Tin and lead, and a bit of luck you don't mention.", "Two of tin to one of lead. My father's hand shook; his was half and half." } },
			{ id = "market", text = "Will you stay for the market?", honest = { "Thursday? Wouldn't miss it. Every dropped kettle in the county.", "I'll be by the horse trough Thursday, where the shouting is." } },
			{ id = "road", text = "Which way did you come in?", honest = { "Over the bridge, quick, with my hat off. You know why.", "Down the Lane with the lamps coming on. Prettiest thing I'll see this year." } },
		} },
	{ id = "sweep", chapter = 2, trade = "Chimney sweep", wants = { "douse", "scare", "mending" }, look = { outfit = "coat", hat = "top", extra = "staff" }, purpose = "Clearing flues",
		greeting = { "I'll not sit. Nor lean. Nor touch anything.", "Lucky to shake hands with a sweep. Unlucky for your cuffs." },
		questions = {
			{ id = "from", text = "Come far?", honest = { "{town}. Every roof of it.", "{town}. I know it by its chimneys: who burns coal, who burns the furniture." } },
			{ id = "brush", text = "What do you use?", honest = { "Brush and rods. Hazel rods: they bend where the flue does.", "A brush like a hedgehog on a stick, and my own two knees." } },
			{ id = "soot", text = "What do you do with the soot?", honest = { "Sell it. Gardeners swear by it. That's how I've a marrow this size.", "Sixpence a sack to the allotments. Nothing's wasted." } },
			{ id = "season", text = "Busy now?", honest = { "First frost, and suddenly everyone remembers they've a chimney.", "Autumn's mad. Summer I do weddings. You kiss the sweep. It's a living." } },
			{ id = "lamp", text = "Up early?", honest = { "Before the lamps go out. I like the roofs to myself.", "I'm on the tiles while the lamplighter's still snuffing." } },
		} },
	-- the last customer: never in the ordinary queue (special). All four questions are always there to ask; he answers at least three of them truthfully.
	{ id = "hollow", special = true, chapter = 6, trade = "Inspector", town = "Crookwick", wants = { "unmaking" }, look = { outfit = "robe", hat = "none" },
		person = { name = "Vesper Hollow", first = "Vesper", surname = "Hollow", kind = "m" }, purpose = "A little quiet",
		greeting = { "Good afternoon. I am not here about the certificate. I believe I am next.", "Good afternoon. I have queued. I hope that was correct." },
		questions = {
			{ id = "what", text = "What's it for?", honest = { "To make a little quiet. I said so the last time, too." } },
			{ id = "whom", text = "Quiet for whom?", honest = { "Do you know, you are the first to ask me that. For me. And then, to be fair, for everybody." } },
			{ id = "from", text = "Come far?", honest = { "Tallow Street. The pigeons and I have an understanding." } },
			{ id = "last", text = "What became of the last one you bought?", honest = { "It broke. Thirteen was rather more than it was made for." } },
		} },
}
-- More to say for every trade: another way of coming in, and a second answer to some of the questions.
local more: { [string]: any } = {
	baker = { greeting = { "I've been told I stare. It's the ovens. I'm waiting for you to rise." }, honest = { from = "Why, who's asking? Sorry. {town}. I've been up since three and everything sounds like an accusation.", oven = "Nobody. It's out. It's been out since Tuesday. I don't want to talk about Tuesday." }, },
	midwife = { greeting = { "Don't tell me your birthday. I'll only remember it." }, honest = { from = "{town}. Or I was this morning. I've been in four kitchens since.", night = "I haven't slept since Sunday, I can see colours round you, and I've just put salt in my own tea. So, yes.", basket = "I'd sooner not say. No. It's cake. I was hoping nobody would ask." }, },
	shepherd = { greeting = { "You're standing on my shadow. No, you're all right. Stay there. It's company." }, honest = { from = "High Tarn. I've not spoken to a person since August. Am I doing it right?", count = "Two hundred and twelve. I say goodnight to them by name. It takes until morning.", dog = "She died in March. I still whistle. Something comes. I don't look round." }, },
	fishwife = { greeting = { "I'm cold to the elbow, dear, don't shake. Forty years in a bucket of ice." }, honest = { from = "Saltmarrow. Sniff. There. Nobody'd forge that.", knife = "I could do you in four seconds. A herring, I mean. I meant a herring." }, },
	lamplighter = { greeting = { "I counted thirty-two coming up here. I don't like that. There's thirty-one." }, honest = { from = "Crookwick. I talk to them, you know. The lamps. They're better listeners than some.", hour = "When it's time. I don't have a watch. I get a feeling in this tooth." }, },
	schoolmaster = { greeting = { "Don't slouch. Oh, I am sorry. I can't turn it off." }, honest = { from = "{town}. Is that right? Yes. It's been a long term.", pupils = "Thirty-one on the register. Thirty in the room. One I've never seen, but the work comes in." }, },
	charcoal = { greeting = { "I'll stand by the door. I smoulder.", "I'll stand back a bit. I smoulder." }, honest = { from = "Oakhanger. I've not been in a room since Easter. I don't know how people stand it, with the lid on.", wood = "You can hear which is which when they burn. Oak complains. Birch laughs. I'm on my own a lot.", cough = "It stopped in the night once. I lay there waiting for it. Worst hour of my life." }, },
	coachman = { greeting = { "Don't stand behind me. Sorry. That's for horses." }, honest = { from = "Saltmarrow. I think. I've been asleep since the milestone. The horses brought me.", team = "Four. There were five this morning, when I counted in the fog. I didn't harness five.", fare = "Sixpence. A gentleman gave me a gold piece on Friday. It burnt my hand, it was so cold. I threw it off the bridge." }, },
	clerk = { greeting = { "I have brought my own pen. One hears things." }, honest = { from = "Crookwick. I wrote it down before I came out, in case anybody asked. You are the first.", seal = "Six. I dreamed there were seven. I woke up and went and counted. At the office. In my nightshirt." }, },
	apothecary = { greeting = { "Your left eye's bigger. Has it always been? Good. I'll stop looking." }, honest = { from = "{town}. Forgive me if I sway. I test everything myself.", remedy = "For yours or for the one behind you? My mistake. That's a coat.", garden = "Everything. I sing to the nightshade. It's coming on beautifully, and the cat won't go near me." }, },
	gravedigger = { greeting = { "Eleven inches round the collar. Sorry. I measure. It isn't personal." }, honest = { from = "{town}. I live with four hundred people and I've not had a cross word in years.", night = "I've been asked to. Gentleman, very polite. Wanted thirteen dug and nothing put in them. I said no. He thanked me.", quiet = "Too quiet. I put my ear to the ground last week. I know it's quiet DOWN there. It was quieter." }, },
	ratcatcher = { greeting = { "They like me. That's the awful part." }, honest = { from = "{town}. Underneath it. I came up for you specially. It's very bright, isn't it?", pay = "Twopence a dozen. I've been paid not to come back, too. That was a wedding.", dog = "Bishop. He won't come in. He's never not come in. No, no, I'm sure it's the cat." }, },
	bargee = { greeting = { "I've not blinked since the lock. You get out of the way of it." }, honest = { from = "{town}, it says. I can't read it. Does it say {town}? Then that's me.", cargo = "Coal. And a box I was paid to carry and not to ask. I asked. It's hats.", swim = "No. I fell in once. It was very quiet. I don't care to talk about how nice it was." }, },
	tinker = { greeting = { "I'll pay in coins. Real ones. Why did I say real?" }, honest = { from = "Depends who's asking and what they're owed. {town}. It's {town}. Put it down as {town}.", mend = "I'd a kettle once that screamed when it was empty. I couldn't mend that. I buried it.", road = "Over the bridge. He asked me a riddle and I got it right, and he looked so sad I went back and got it wrong." }, },
	sweep = { greeting = { "I leave footprints. They're only soot. Rub one if you like. People have started asking me to." }, honest = { from = "{town}. I came over the roofs. Is that not how people come?", soot = "I keep some. In jars. By street. Don't look at me like that, it's a hobby.", season = "Too busy. Everybody wants a fire, and then they want it bigger. Nobody says what they've heard." }, },
}
for _, c: any in Covers.list do
	local m = more[c.id]
	if m then
		for _, g in m.greeting do table.insert(c.greeting, g) end
		for _, q in c.questions do
			if m.honest[q.id] then table.insert(q.honest, m.honest[q.id]) end
		end
	end
end
Covers.byId = {} :: { [string]: any }
for _, c in Covers.list do Covers.byId[c.id] = c end
-- true only where there is a door and a window (from the first real shop on). Nobody says at a handcart what is not there (Jamie, 2 Jan: "glitchy stuff like that")
Covers.INDOORS = { ["Evening. Is that door always that low?"] = true, ["You'll want the window open after I've gone. No offence taken."] = true, ["I'll stand by the door. I smoulder."] = true }
function Covers.hello(list: { string }, stage: number): { string }
	local l = {}
	for _, s in list do if stage >= 3 or not Covers.INDOORS[s] then table.insert(l, s) end end
	return if #l > 0 then l else list
end
return Covers
