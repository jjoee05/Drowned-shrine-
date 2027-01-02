--!strict
-- STORY SCENES (pure). Owner: writer.
-- THREE LINES A SCENE (Jamie, 31 Dec: "story line not clear"): what matters is DONE by whoever stands there; what is extra is an answer to a question. Only the finale and the ending may be longer. tools/tests/story_smoke counts.
-- Dialogue.scenes[id] = { Line }   Line = { speaker (key of Names.speakers), text (<=135 chars), mood?, anim?, first? = { anim, secs } (what he does BEFORE he speaks, in silence), choices? }
--   choices = { { id, text, reply = {Line}, flag? (story flag to set true), ends? = true (stop the scene) } } : after the reply the scene carries on.
--   moods: warm | jolly | dry | worried | sad | angry | cold | sly | proud | frightened | gentle | flat | wonder
-- A beat with hook = n has no scene: ten silent seconds (server/Hooks).
-- Dialogue.beats = ordered { { id, scene, chapter, at, nth?, needs?, sets?, who } }  when the story happens. Play each once.
--   at = "Dawn" | "Day" | "Closing" | "Night" (start of that phase; nth = n-th day in this chapter, default 1) or an event name:
--   "first_customer" "first_certificate" "stage2".."stage6" "robbery" "curse" "job:<id>" (Tansy/arrival) "won:<id>" "lost:<id>" "finale" "ending". needs/sets = flag names.
-- Dialogue.forEvent(at, chapter, nth, flags) -> { Beat } due now (skips beats whose flag "seen_<id>" is set; core sets that flag)
-- Dialogue.barks[key] = { one-line strings, may contain {first} {coins} {offer} }   Dialogue.bark(rng, key, vars) -> string
local Util = require("./Util")
local Dialogue = {}
Dialogue.scenes = {
	-- 1 THE STOOL
	c1_dawn = {
		{ speaker = "pip", mood = "jolly", text = "A WAND stall? There's been nobody made a wand here for fifteen years! And there's somebody coming already! Look pleased!" },
	},
	ambrose_first = {
		{ speaker = "ambrose", mood = "jolly", text = "A wand stall! Well, bless my hat." },
		{ speaker = "ambrose", mood = "warm", text = "I'd like your worst wand. Good ones get lonely; nobody ever buys them a drink.", choices = {
			{ id = "honest", text = "I haven't made one yet.", reply = { { speaker = "ambrose", mood = "jolly", text = "Honest! In a wandseller! Then I'll have the first. The first is always the worst." } } },
			{ id = "sell", text = "It might bite a bit.", reply = { { speaker = "ambrose", mood = "warm", text = "So does my knee. We'll get on." } } },
			{ id = "ask", text = "What's it for?", reply = { { speaker = "ambrose", mood = "gentle", text = "For?" }, { speaker = "ambrose", mood = "warm", text = "Do you know, that's a very good question. Never stop asking it. It's for company." } } },
		} },
	},
	ambrose_buys = {
		{ speaker = "ambrose", mood = "wonder", first = { anim = "lift", secs = 1.8 }, anim = "lift", text = "It does nothing whatever! And then a small cough. Did you hear? Like somebody at the back of a church." },
		{ speaker = "ambrose", mood = "gentle", text = "Hedge twig, off the bend by the bridge. You can smell the ducks in it. It'll be company." },
		{ speaker = "ambrose", mood = "jolly", text = "Nine coins. No, ten. Don't argue with me, I'm haggling." },
	},
	hollow_first = {
		{ speaker = "hollow", mood = "cold", anim = "bow", text = "Good evening. Hollow, Inspector, from the Guild of Wandmakers. Please do not get up.", choices = {
			{ id = "tea", text = "Cup of tea, Inspector?", reply = { { speaker = "hollow", mood = "cold", anim = "shake", text = "You are kind. No. It would only go cold." } } },
			{ id = "guild", text = "Which Guild?", reply = { { speaker = "hollow", mood = "flat", text = "The Wandmakers'. There was only ever the one." } } },
			{ id = "stool", text = "We can't get up. We haven't got a chair.", reply = { { speaker = "hollow", mood = "flat", text = "Then we shall both remember this evening as the small beginning of something." } } },
		} },
		{ speaker = "hollow", mood = "cold", text = "I shall come each day at six. I count what you have made, I sign for it, and you are paid." },
		{ speaker = "hollow", mood = "gentle", anim = "nod", text = "You need only improve." },
	},
	c1_night = {
		{ speaker = "tansy", mood = "dry", first = { anim = "peer", secs = 1.4 }, text = "You're the new sticks. I'm Tansy. Good wands want good wood, and good wood is out there in the dark." },
	},
	job_oak = {
		{ speaker = "tansy", mood = "dry", text = "The Falling Oak. It falls towards the side you cut. People forget that. Once." },
	},
	won_oak = {
		{ speaker = "pip", mood = "wonder", text = "You dropped the Falling Oak! My nan had a bet on that. Her nan had the other side of it." },
		{ speaker = "pip", mood = "jolly", anim = "laugh", text = "Heard it land from here. Every dog on the road apologised." },
	},
	lost_oak = {
		{ speaker = "pip", mood = "warm", text = "Oak's still up, then. Don't mind it. It's seen off three mayors and a balloon." },
	},
	c1_dawn2 = {
		{ speaker = "ambrose", mood = "jolly", text = "Hello again! It's coughed twice in the night. I think it's settling in." },
		{ speaker = "ambrose", mood = "wonder", first = { anim = "peer", secs = 1.0 }, anim = "peer", text = "Is that ash? North side of the hill, wet spring. Sorry. I had it by the nose before I'd said hello.", choices = {
			{ id = "maker", text = "Were you a wandmaker?", reply = { { speaker = "ambrose", mood = "flat", text = "Me? No, no." }, { speaker = "ambrose", mood = "gentle", text = "I held the door for somebody who was. You pick up the smells." } } },
			{ id = "nose", text = "That's quite a nose.", reply = { { speaker = "ambrose", mood = "jolly", text = "Isn't it? It arrives a little before I do. People have time to hide the biscuits." } } },
		} },
		{ speaker = "ambrose", mood = "warm", text = "Well, I'll be off. I like to be home before the lamps. It's a rule of mine. I've only the one." },
	},
	c1_closing2 = {
		{ speaker = "hollow", mood = "cold", first = { anim = "peer", secs = 1.6 }, show = "Till", text = "Good evening. There is a hat-mark on your cart. A wide one. You have a regular customer." },
		{ speaker = "hollow", mood = "flat", text = "He does not stay to be inspected, I notice.", choices = {
			{ id = "shy", text = "He likes to be home by lamp-lighting.", reply = { { speaker = "hollow", mood = "gentle", text = "Yes. I imagine he does." } } },
			{ id = "name", text = "Shall we introduce you?", reply = { { speaker = "hollow", mood = "cold", text = "Do not trouble him. I am sure he has enough to remember." } } },
		} },
		{ speaker = "hollow", mood = "cold", text = "You leave less bark on than yesterday. I do notice. It is most of what I do." },
	},
	-- 2 THE CART
	stage2 = {
		{ speaker = "ambrose", mood = "wonder", anim = "clap", text = "Wheels! You've got wheels! You could sell wands to people who are running away." },
		{ speaker = "pip", mood = "dry", first = { anim = "peer", secs = 1.4 }, text = "One of them's square." },
		{ speaker = "ambrose", mood = "warm", anim = "nod", text = "The other three are carrying it. I've seen families like that." },
	},
	c2_dawn1 = {
		{ speaker = "brack", mood = "jolly", anim = "greet", text = "EVENING! Brack, Constable. That noise was only me knocking. Is the door all right? You've no door. Good!" },
		{ speaker = "brack", mood = "worried", first = { anim = "lookback", secs = 1.6 }, text = "Now. The Hushed. Folk who gave something up for quiet: their warmth, their name. They come at NIGHT, and they put lamps out." },
		{ speaker = "brack", mood = "proud", show = "Far", text = "So keep that lantern lit. If the road goes dark from the far end, one lamp at a time, that's not weather. Wands out.", choices = {
			{ id = "want", text = "Who else is out there?", reply = { { speaker = "brack", mood = "worried", text = "A gentleman called Crake. He collects wands off people he's beaten. He says good evening first." } } },
			{ id = "tail", text = "Can't you arrest them?", reply = { { speaker = "brack", mood = "proud", text = "I did! Twice! It got dark, somebody said good evening, and I'd arrested a hedge." } } },
		} },
	},
	c2_closing1 = {
		{ speaker = "narrator", text = "Your lantern is turned right up. You could warm your hands at it. He stands a yard away, on the side with the draught." },
		{ speaker = "hollow", mood = "cold", first = { anim = "peer", secs = 1.4 }, text = "You write down everybody's name, I see. Very proper. A person's hand is the whole of the person.", choices = {
			{ id = "his", text = "And what do we write down for you?", reply = { { speaker = "hollow", mood = "flat", text = "Nothing." }, { speaker = "hollow", mood = "gentle", text = "I sign things. It is not the same." } } },
			{ id = "cold", text = "Come nearer the lamp.", reply = { { speaker = "hollow", mood = "cold", text = "You are kind. It does nothing for me. I have never liked to say so to a lamp." } } },
		} },
		{ speaker = "hollow", mood = "cold", text = "Do keep my certificates. I should like to think of them all together, one day, on a wall." },
	},
	c2_dawn2 = {
		{ speaker = "ambrose", mood = "jolly", text = "Hello, hello! It fell in the soup. It coughed. I think it likes leek." },
		{ speaker = "ambrose", mood = "worried", text = "Pip tells me you've an inspector. From the Guild.", choices = {
			{ id = "yes", text = "Every day at six. Very polite.", reply = { { speaker = "ambrose", mood = "wonder", text = "Well! They've got it going again, then. Nobody tells me. I thought there was nobody left to be in it." } } },
			{ id = "what", text = "What was the Guild like?", reply = { { speaker = "ambrose", mood = "warm", text = "Dinners, mostly. Eight lamps over the door and a pudding you could stand on." }, { speaker = "ambrose", mood = "flat", text = "It shut. The night everything did." } } },
		} },
		{ speaker = "ambrose", mood = "gentle", text = "Mind him, and pass your inspections, and don't mention me. I owe the Guild for a pudding." },
	},
	wand_back = {
		{ speaker = "brack", mood = "worried", first = { anim = "lookback", secs = 1.2 }, text = "Evening. Not a loud one. That wand Mr Crake had off you? It's been seen, down Fish Steps. Your mark's on the handle." },
		{ speaker = "brack", mood = "dry", text = "Some fellow put out every candle in a house with it. There were people in the house. They're all right. They're whispering." },
		{ speaker = "brack", mood = "gentle", text = "You weren't to know. It's a good wand. It's only been in bad company.", choices = {
			{ id = "sorry", text = "We should have held on to it.", reply = { { speaker = "brack", mood = "warm", text = "You'll hold on to the next one. That's all a conscience is. It's a grip." } } },
			{ id = "money", text = "Crake took it. We lost.", reply = { { speaker = "brack", mood = "dry", text = "Everybody loses to him once. It's who loses twice that I worry about." } } },
		} },
	},
	-- the order that Constable Brack never wrote (Shared/DayLetter, day). She says whose hand it is not. Whose it is, nobody says
	forged_sold = {
		{ speaker = "brack", mood = "worried", anim = "lookback", text = "An order? From ME? I've never ordered a wand in my life. I've got a whistle." },
		{ speaker = "brack", mood = "dry", text = "That's my name, and a much better hand than mine. Somebody's taken trouble over that." },
		{ speaker = "brack", mood = "gentle", text = "Every lamp on Fish Steps went out at nine. We've lit them again. Next time a letter tells you not to mention it: mention it." },
	},
	forged_torn = {
		{ speaker = "brack", mood = "wonder", text = "You tore it up? In front of him? On a SMELL? That's police work, that is." },
		{ speaker = "brack", mood = "dry", text = "That's my name, and a much better hand than mine. Somebody's taken trouble over that." },
		{ speaker = "brack", mood = "proud", text = "Every lamp on Fish Steps is still lit. I went and counted. Nine! I counted twice, because it was nice." },
	},
	forged_left = {
		{ speaker = "brack", mood = "worried", text = "An order? From ME? I've got a whistle. What would I want with a wand?" },
		{ speaker = "brack", mood = "dry", text = "That's my name, and a much better hand than mine. And he went off without it? Good. Keep it that way." },
	},
	c2_night1 = {
		{ speaker = "tansy", mood = "dry", text = "You're not my only customers, before you get grand. There's a gentleman wants one of everything." },
		{ speaker = "tansy", mood = "dry", anim = "think", text = "One heart of oak. One whisker. One of this, one of that. Seven things. Pays double." },
		{ speaker = "tansy", mood = "flat", first = { anim = "lookback", secs = 1.4 }, text = "I say I've none. I've a shed full. But my lantern goes out when he asks, and that lantern likes everybody." },
	},
	job_wood = {
		{ speaker = "tansy", mood = "dry", text = "The Walking Wood. The trees only move when you're not looking at them. There's a lot of trees. You've not many eyes." },
		{ speaker = "tansy", mood = "sly", text = "One's got a light in it. Follow that. If something creaks behind you, turn round and show it your wand." },
	},
	won_wood = {
		{ speaker = "pip", mood = "wonder", first = { anim = "lookback", secs = 1.4 }, text = "There's a tree outside the baker's today. It wasn't there last night. It's got its back to us." },
		{ speaker = "pip", mood = "dry", text = "It followed you home, didn't it. You can't keep it." },
	},
	lost_wood = {
		{ speaker = "pip", mood = "dry", text = "The wood was seen at the crossroads, asking the way. Count yourselves lucky it's shy." },
	},
	job_bridge = {
		{ speaker = "tansy", mood = "dry", text = "Grumbold's bridge. He'll throw rocks at you. He isn't cross. He doesn't know how else you start." },
		{ speaker = "tansy", mood = "warm", text = "So catch them, and throw them back. In ninety years nobody's thought of it." },
	},
	won_bridge = {
		{ speaker = "narrator", text = "There is a rock where the customers stand. It has been washed. There is a note tied round it, in very large writing." },
		{ speaker = "grumbold", mood = "jolly", text = "THIS ONE IS FOR YOU TO KEEP AT YOUR HOUSE. THEN WHEN YOU COME YOU CAN BRING IT. THEN I CAN THROW IT." },
		{ speaker = "pip", mood = "dry", anim = "nod", text = "I've got to print that. 'Local bridge makes friend.' It'll run for a week." },
	},
	lost_bridge = {
		{ speaker = "pip", mood = "warm", text = "Grumbold sent your boots back. He's cleaned them. I think it was meant as an insult, but look at them." },
	},
	-- 3 A DOOR OF OUR OWN
	stage3 = {
		{ speaker = "pip", mood = "wonder", anim = "peer", text = "THIS one? It's been boarded up my whole life. We used to dare each other to touch the knocker." },
		{ speaker = "ambrose", mood = "gentle", first = { anim = "hatheart", secs = 2.8 }, anim = "hatheart", text = "A. Wick, Wands. I said I held the door for somebody. Well. This is the door.", choices = {
			{ id = "why", text = "Why didn't you say?", reply = { { speaker = "ambrose", mood = "sad", anim = "hatheart", text = "You'd have asked why I stopped." } } },
			{ id = "hat", text = "You can put your hat back on.", reply = { { speaker = "ambrose", mood = "warm", anim = "hatheart", text = "Not in here. I'd never hear the end of it." } } },
		} },
		{ speaker = "ambrose", mood = "warm", first = { anim = "offer", secs = 1.2 }, anim = "offer", text = "Here's the key. It ought to have people in it who are bad at this, and getting better. That's what it was for." },
	},
	c3_dawn1 = {
		{ speaker = "ambrose", mood = "gentle", anim = "think", text = "Glim, Ashlar, Marrow, Sallow, Pell, Ffoulkes. Greenhalgh, Carraway, Vane, Quince, Farthing, Thole." },
		{ speaker = "ambrose", mood = "sad", text = "Thirteen makers on this lane, the winter of 297. I say them over, last thing at night. Somebody ought.", choices = {
			{ id = "count", text = "That's twelve.", reply = { { speaker = "ambrose", mood = "sad", first = { anim = "think", secs = 1.6 }, text = "So it is. I'll have dropped one. It's a draughty lane." } } },
			{ id = "gone", text = "What happened to them?", reply = { { speaker = "ambrose", mood = "sad", text = "One night there were lamps over thirteen doors. In the morning there was just weather." } } },
		} },
		{ speaker = "ambrose", mood = "warm", show = "Bench", text = "Now then! There's a lens in that drawer. She used it for splinters. I use it for looking at how things are joined." },
	},
	c3_closing1 = {
		{ speaker = "narrator", text = "He steps over the loose board by the door. You only found that board yesterday. You found it with your shin." },
		{ speaker = "hollow", mood = "gentle", first = { anim = "lookback", secs = 1.6 }, text = "So you have opened it up. I am glad. A shut shop makes people talk.", choices = {
			{ id = "board", text = "Mind the board, Inspector.", reply = { { speaker = "hollow", mood = "flat", text = "I have. Thank you." } } },
			{ id = "before", text = "Do you know the place?", reply = { { speaker = "hollow", mood = "cold", text = "I bought something here once. The service was excellent. I was hardly asked a thing." } } },
		} },
	},
	c3_dawn2 = {
		{ speaker = "pip", mood = "angry", text = "I'm owed fifteen years by PIGEONS. It's in the round-book: Number One, Tallow Street, daily, never cancelled." },
		{ speaker = "pip", mood = "dry", text = "So up I go for the money. Knock, knock. Pigeons. There's a tree coming out of the roof. The letterbox bit me." },
		{ speaker = "pip", mood = "dry", text = "I left today's with the pigeon in charge. If you know anybody up Tallow Street, tell them they owe me.", choices = {
			{ id = "who", text = "Who lives there?", reply = { { speaker = "pip", mood = "dry", text = "I just SAID. Pigeons." } } },
			{ id = "bill", text = "Send them a bill.", reply = { { speaker = "pip", mood = "jolly", text = "They've GOT bills. It's the only thing they have got." } } },
		} },
	},
	c3_closing2 = {
		{ speaker = "hollow", mood = "cold", first = { anim = "lookback", secs = 1.2 }, text = "I passed a cat. It went up a wall." },
		{ speaker = "hollow", mood = "flat", text = "You are asking people what their wands are for. I heard you from the lane.", choices = {
			{ id = "always", text = "We always ask.", reply = { { speaker = "hollow", mood = "gentle", text = "Always? Then you are already better than the last people here." } } },
			{ id = "maybe", text = "We forget sometimes.", reply = { { speaker = "hollow", mood = "gentle", text = "Everybody does. I have known it take only the once." } } },
		} },
	},
	c3_night1 = {
		{ speaker = "tansy", mood = "dry", text = "So he gave you the key. I've been telling that man to open a window since before you were tall." },
		{ speaker = "tansy", mood = "gentle", text = "Don't push him. He's a door himself. Lift, and wait." },
	},
	c3_night2 = {
		{ speaker = "narrator", text = "At the far end of the lane somebody is standing under the last lamp. Then it is only the lamp." },
		{ speaker = "tansy", mood = "flat", first = { anim = "lookback", secs = 1.4 }, text = "Don't wave. The last lot waved." },
		{ speaker = "tansy", mood = "dry", text = "And if you're called from behind tonight, in a voice you know, count who's in front of you before you turn round." },
	},
	job_glade = {
		{ speaker = "tansy", mood = "dry", text = "There's a unicorn in the glade. It'll follow a light, if the light's polite. Lead it round to where the moon gets in." },
		{ speaker = "tansy", mood = "angry", anim = "angry", text = "There's wire in that grass. Men left it. Snap every bit you see, and be as rude as you like about them." },
	},
	won_glade = {
		{ speaker = "pip", mood = "wonder", first = { anim = "peer", secs = 1.2 }, text = "You've got glade on your boots. It's gone and flowered on the mat. Did you see it? What did it do?" },
		{ speaker = "pip", mood = "gentle", text = "You're standing different. I'm not saying better. I'm saying I'd print it." },
	},
	lost_glade = {
		{ speaker = "pip", mood = "warm", text = "It bolted? It bolts from vicars. Go again, slower. Pretend you're carrying eggs." },
	},
	-- 4 THE PROPER SHOP
	stage4 = {
		{ speaker = "brack", mood = "proud", anim = "bow", text = "Another room! And a vault! I've tried it with a crowbar, my shoulder and strong language. Very good vault." },
		{ speaker = "ambrose", mood = "gentle", first = { anim = "offer", secs = 1.2 }, anim = "offer", text = "This goes on the counter. The old records book. Everybody who ever bought a wand here, and what I made of them." },
		{ speaker = "narrator", text = "One corner of one page is burnt away. It is the last page with writing on it.", choices = {
			{ id = "burn", text = "What happened to this page?", reply = { { speaker = "ambrose", mood = "flat", first = { anim = "nervous", secs = 1.4 }, text = "Pipe. I was careless with a pipe." }, { speaker = "narrator", text = "You have never seen him with a pipe." } } },
			{ id = "margin", text = "You wrote notes on people?", reply = { { speaker = "ambrose", mood = "warm", text = "Constantly. 'Smells of geese.' 'Never heard him come in.' It's a wonderful thing, noticing. You're meant to do something about it." } } },
		} },
	},
	c4_dawn1 = {
		{ speaker = "pip", mood = "worried", first = { anim = "lookback", secs = 1.4 }, text = "Lamplighter says there's folk stood about the lane at night. Not doing anything. Facing your window." },
		{ speaker = "pip", mood = "dry", text = "He said good evening and they all said it back. All together. A bit late." },
		{ speaker = "pip", mood = "warm", text = "I'm not worried. I've drawn a rude face on the shutter. It's facing out." },
	},
	c4_list = {
		{ speaker = "brack", mood = "worried", first = { anim = "offer", secs = 1.2 }, anim = "offer", text = "Fellow up your drainpipe dropped this. Heart of oak, a whisker, a unicorn's hair. Seven things. Somebody's BUILDING something." },
		{ speaker = "brack", mood = "dry", anim = "think", text = "Beautiful writing. V at the bottom, with a great long tail to it like a fish-hook. Where have I seen that?", choices = {
			{ id = "papers", text = "On our certificates. We've had that V.", reply = { { speaker = "brack", mood = "proud", anim = "startle", text = "On your CERTIFICATES? Whoever signs those wants seven cores? Well DONE. Oh, dear. Well done." } } },
			{ id = "home", text = "Closer to home.", flag = "suspects", reply = { { speaker = "brack", mood = "gentle", anim = "nod", text = "Don't tell me. One's never proof. You tell me when it's two, and I'll bring the big whistle." } } },
			{ id = "nowhere", text = "Couldn't say.", reply = { { speaker = "brack", mood = "warm", text = "Keep your eyes open, then. It's a hand you'd know again." } } },
		} },
		{ speaker = "brack", mood = "dry", show = "Vault", text = "Whatever you bring home at night, lock it in that vault. And if anybody admires it, count it again." },
	},
	c4_closing1 = {
		{ speaker = "hollow", mood = "cold", anim = "peer", text = "You have a records book on the counter. How conscientious. May I? Who had this shop before you?", choices = {
			{ id = "tell", text = "Ambrose Wick.", reply = { { speaker = "hollow", mood = "gentle", anim = "nod", text = "Yes. He was always civil." } } },
			{ id = "dodge", text = "It doesn't say.", reply = { { speaker = "hollow", mood = "gentle", text = "No. It does not, does it. Somebody has been kind to somebody." } } },
		} },
		{ speaker = "narrator", text = "He looks at the burnt corner for some time. It is the nearest he has come to smiling." },
		{ speaker = "hollow", mood = "cold", text = "Fire is a very noisy way to forget a thing." },
	},
	c4_closing2 = {
		{ speaker = "hollow", mood = "cold", text = "A constable was here. There is a dent in the doorframe at the height of a constable." },
		{ speaker = "hollow", mood = "flat", text = "I hope she has not lost anything.", choices = {
			{ id = "list", text = "She found something. A list.", reply = { { speaker = "hollow", mood = "cold", text = "How careless of somebody." }, { speaker = "hollow", mood = "gentle", text = "Seven is a tidy number. One would be sorry to stop at six." } } },
			{ id = "lie", text = "She came about the drains.", reply = { { speaker = "hollow", mood = "flat", text = "You said that very smoothly. When I first came, you could not have. I shall put it down as progress." } } },
		} },
	},
	c4_night1 = {
		{ speaker = "tansy", mood = "dry", text = "I've heard about this list. That's my gentleman's order, word for word." },
		{ speaker = "tansy", mood = "flat", text = "I went to look at his footprints, after. There was only mine. He'd walked in them, so as not to leave any." },
	},
	job_church = {
		{ speaker = "tansy", mood = "dry", text = "St Bride's-under-Water. The serpent's blind as a boot. It goes where the bells ring. So ring one you're not next to." },
		{ speaker = "tansy", mood = "gentle", text = "It sheds. That's all we want, what it's dropped. And if it seems out of sorts, look behind its jaw." },
	},
	won_church = {
		{ speaker = "pip", mood = "wonder", text = "I heard the bells! Everybody did! All four, one after another, and then again, like somebody who'd just been shown how!" },
		{ speaker = "pip", mood = "dry", text = "Old Mrs Pobjoy sat straight up and said, 'That's never the vicar.' Then she made nine pies." },
	},
	lost_church = {
		{ speaker = "pip", mood = "warm", text = "You're dripping on the news. The serpent's fine, by the way. People have been asking." },
	},
	raid_after = {
		{ speaker = "brack", mood = "proud", text = "That was a raid, that was! A real one! I've written RAID and underlined it. Is that teapot dead?" },
		{ speaker = "brack", mood = "dry", text = "They walked past the till, two hams and the good clock, and went straight for the vault. It isn't coins they want." },
	},
	-- 5 TWO FLOORS
	stage5 = {
		{ speaker = "pip", mood = "wonder", anim = "clap", text = "There was an UPSTAIRS? Behind the PLASTER?" },
		{ speaker = "ambrose", mood = "flat", first = { anim = "finger", secs = 2.6 }, anim = "finger", text = "These certificates. Who signed these?", choices = {
			{ id = "hollow", text = "Inspector Hollow. From the Guild.", reply = { { speaker = "ambrose", mood = "frightened", first = { anim = "startle", secs = 1.2 }, text = "Grey gentleman. Wipes his feet. You never hear the bell." } } },
			{ id = "wrong", text = "Ambrose? What's wrong?", reply = { { speaker = "ambrose", mood = "frightened", first = { anim = "startle", secs = 1.2 }, text = "It's a V. Look at it. It's a V with a hook on it." } } },
		} },
		{ speaker = "ambrose", mood = "sad", anim = "nervous", text = "I'd like to go home now. No. That's what I did the last time. Fetch the constable. And don't let me sit down until I've said it." },
	},
	c5_dawn1 = {
		{ speaker = "ambrose", mood = "flat", first = { anim = "think", secs = 1.4 }, text = "Your inspector. He came in here out of the snow, the winter of 297, and asked for something to make a little quiet. So polite." },
		{ speaker = "ambrose", mood = "sad", first = { anim = "nod", secs = 1.0 }, text = "I asked him what length. That's the only question I asked. I never said, quiet for whom? By morning there wasn't a maker left." },
		{ speaker = "ambrose", mood = "sad", anim = "hatheart", text = "And it's thirteen. The one I dropped was Wilhelmina. My sister. She made every wand I ever put my name to.", choices = {
			{ id = "tea", text = "He won't take tea. He says it would only go cold.", reply = { { speaker = "pip", mood = "frightened", text = "I've sold that man a paper. He said keep the change. It stuck to my hand." } } },
			{ id = "board", text = "He stepped over the loose board. He knew it was there.", reply = { { speaker = "ambrose", mood = "sad", text = "He caught his foot on it, that first time. He said sorry to it." } } },
			{ id = "quiet", text = "We've never once heard him arrive.", reply = { { speaker = "brack", mood = "worried", text = "I've been telling you to watch the dark. I never thought to ask who was coming in at the door." } } },
		} },
	},
	c5_proof = {
		{ speaker = "brack", mood = "flat", first = { anim = "peer", secs = 1.4 }, text = "Certificate. List. The note on the vault. Same V, same hook, same hand. One. Two. Three." },
		{ speaker = "pip", mood = "frightened", text = "The Guildhall, Tallow Street. That's my pigeons. There isn't a Guild. Who's been coming here every NIGHT?" },
		{ speaker = "brack", mood = "gentle", text = "He needs you to fetch the last core. So he'll come at six, as usual. And only he knows where they went. So you'll say good evening." },
	},
	c5_suspects = {
		{ speaker = "brack", mood = "proud", text = "'Closer to home,' you said, over my list. You'd got him. You'd got him THEN." },
		{ speaker = "brack", mood = "warm", text = "And you didn't shout it, you waited for two. I once arrested a scarecrow. I couldn't have waited for two." },
	},
	c5_closing1 = {
		{ speaker = "hollow", mood = "cold", anim = "bow", text = "Good evening.", choices = {
			{ id = "evening", text = "Good evening, Inspector.", reply = { { speaker = "hollow", mood = "flat", text = "That was very nearly perfect." } } },
			{ id = "tea", text = "Tea? Or would it only go cold?", reply = { { speaker = "hollow", mood = "gentle", first = { anim = "nod", secs = 1.2 }, text = "Ah. Hardly anybody listens to a man refusing tea." } } },
		} },
		{ speaker = "hollow", mood = "cold", first = { anim = "lookback", secs = 1.8 }, text = "There is a warm cup on the bench upstairs, and a wide hat on the hook. He has stayed past the lamps." },
		{ speaker = "hollow", mood = "gentle", text = "Then I need not ask what you talked about. I have signed. You had earned it. I see no reason for either of us to be rude." },
	},
	c5_dawn2 = {
		{ speaker = "ambrose", mood = "worried", text = "One good core only silenced the makers. A wand with seven would silence every wand there is, all in one night." },
		{ speaker = "ambrose", mood = "worried", anim = "cradle", text = "The midwife's. The one that lights the harbour. That duck-smelling twig of mine. And nobody left to make more.", choices = {
			{ id = "stop", text = "Then we stop fetching cores.", reply = { { speaker = "ambrose", mood = "gentle", anim = "shake", text = "And he waits. He waited fifteen years for a stool." } } },
			{ id = "alive", text = "The makers. Are they dead?", reply = { { speaker = "ambrose", mood = "wonder", first = { anim = "think", secs = 1.4 }, text = "I never went to look. But Tansy says there's singing under the water at St Bride's. Flat. Perpetua was always flat." } } },
			{ id = "ask", text = "We'd have asked him what it was for.", reply = { { speaker = "ambrose", mood = "warm", text = "I know you would. Why d'you think I keep coming round?" } } },
		} },
		{ speaker = "ambrose", mood = "warm", show = "Door", text = "He'll have to come to us, in the end. In at the door and up to the counter. And that's the one place you're better than I was." },
	},
	c5_closing2 = {
		{ speaker = "hollow", mood = "gentle", first = { anim = "peer", secs = 1.8 }, text = "You have pinned my certificates beside a list of mine. The early ones are better. I was enjoying myself.", choices = {
			{ id = "why", text = "Why do you want it quiet?", reply = { { speaker = "hollow", mood = "gentle", text = "Have you never held your breath in a crowd, and wished? I only did not let it out again." } } },
			{ id = "where", text = "Where are the thirteen?", reply = { { speaker = "hollow", mood = "flat", text = "Where a voice is, when nobody is speaking. They are not in pain. They are not in anything." } } },
		} },
		{ speaker = "narrator", text = "He signs. The V, and then the tail, longer than it has ever been, until it runs off the edge of the paper." },
		{ speaker = "hollow", mood = "cold", anim = "bow", text = "Until tomorrow. Do keep up the standard. I should hate to be ended by poor work." },
	},
	c5_night1 = {
		{ speaker = "tansy", mood = "flat", first = { anim = "lookback", secs = 1.4 }, text = "Your inspector came by just now. I told him I knew what he was. He said, 'Then that makes one of us, madam.'" },
		{ speaker = "tansy", mood = "flat", text = "My lantern went out. So he lit it again for me. With his finger. It burnt blue till he'd gone round the corner." },
		{ speaker = "tansy", mood = "gentle", text = "I've given Ambrose something from the ninth jar. He'll sleep, or he'll see through walls. Either's a rest." },
	},
	job_cliffs = {
		{ speaker = "tansy", mood = "gentle", text = "There's a phoenix under the storm cliff, down to its last ember. Carry it to the top. Light the old beacons as you go." },
		{ speaker = "tansy", mood = "dry", text = "When the wind comes, don't turn your back on it. Look it in the face, and give it your wand." },
	},
	won_cliffs = {
		{ speaker = "pip", mood = "wonder", text = "The sky went orange! At four in the morning! The baker thought he'd overslept and burnt everything!" },
		{ speaker = "pip", mood = "gentle", text = "And seven fires, all the way up the cliff. My nan says the last time she was six. She came out in her nightdress to look." },
	},
	lost_cliffs = {
		{ speaker = "pip", mood = "gentle", text = "It went out? Not all the way. Tansy says it's sat up there in a teaspoon of ash, sulking. Go back." },
	},
	-- 6 THE EMPORIUM
	stage6 = {
		{ speaker = "brack", mood = "proud", anim = "bow", text = "I've counted the ways in. Eleven. I've put a bucket on each." },
		{ speaker = "ambrose", mood = "wonder", first = { anim = "think", secs = 1.8 }, text = "Wilhelmina drew this room, on the back of a bill for glue. The ladders, the bones. I told her we'd never need the ladders." },
		{ speaker = "ambrose", mood = "gentle", show = "Stool", text = "And there's a stool, look. In the very middle, all by itself. I always took it for a blot." },
	},
	c6_dawn1 = {
		{ speaker = "brack", mood = "dry", text = "Six on that list a person might come by. The seventh's got a mountain on top of it. That's what he's been paying you for." },
		{ speaker = "ambrose", mood = "worried", text = "A dragon's heartstring. It can be taken. Or it can be given, though nobody living has seen it done.", choices = {
			{ id = "why", text = "Does it matter which?", reply = { { speaker = "ambrose", mood = "gentle", text = "A taken thing wants to be somewhere else. Wilhelmina could hear it in the wood. She'd send it back." } } },
			{ id = "ready", text = "We'll be ready for him.", reply = { { speaker = "brack", mood = "proud", text = "That's the spirit. I've named the buckets." } } },
		} },
		{ speaker = "ambrose", mood = "gentle", text = "And look round your queue while you're at it. They've all got so good at breathing. He's been showing them how you do it." },
	},
	c6_closing1 = {
		{ speaker = "hollow", mood = "wonder", first = { anim = "hatheart", secs = 3.0 }, anim = "hatheart", text = "I did wonder whether I should live to see one of these again. Then I remembered whose fault that was." },
		{ speaker = "hollow", mood = "cold", text = "There is one more, I think. It is a long way up and it will be asleep. Do be careful. I have nobody else.", choices = {
			{ id = "no", text = "You'll never have it.", reply = { { speaker = "hollow", mood = "gentle", text = "I shall not snatch. I shall come in by the door, in my turn, and I shall ask." } } },
			{ id = "alone", text = "You sound lonely.", reply = { { speaker = "hollow", mood = "flat", text = "I am quiet. People do confuse them." } } },
		} },
		{ speaker = "narrator", text = "On his way out he touches the old stool, once, with two fingers. In the morning there is frost on it." },
	},
	c6_night1 = {
		{ speaker = "tansy", mood = "gentle", first = { anim = "lookback", secs = 1.2 }, text = "Whatever you've been good to, out there in the dark, it remembers. They talk to each other. I only mention it." },
		{ speaker = "tansy", mood = "dry", anim = "nod", text = "And whatever you haven't." },
	},
	c6_night2 = {
		{ speaker = "narrator", text = "Behind you, in the shop, a thousand boxes stop muttering. All at once, like crickets." },
		{ speaker = "ambrose", mood = "gentle", first = { anim = "lookback", secs = 1.6 }, text = "It's only for a moment. He's walking past." },
		{ speaker = "tansy", mood = "flat", text = "Every night about now. He never looks in. I'd like it better if he looked in." },
	},
	job_dragon = {
		{ speaker = "tansy", mood = "flat", text = "The Dragon. Asleep in the old crater, for now. When it breathes in, its chest lights up. That's the one soft place on it." },
		{ speaker = "tansy", mood = "gentle", text = "You're not going up there to kill it. It's got more heartstrings than it knows what to do with. You want one." },
	},
	won_dragon = {
		{ speaker = "pip", mood = "wonder", text = "You did it. The whole mountain's gone quiet. Not HIS quiet. The nice kind. Like after a big dinner." },
	},
	last_dawn = { -- the morning he comes as a customer: a day after the dragon and the grand opening (until 2 Jan they said "today" a day too soon)
		{ speaker = "ambrose", mood = "worried", anim = "nervous", text = "So it's today. He'll queue. He'll take his hat off, and he'll ask for a wand, the way he did before.", choices = {
			{ id = "ask", text = "Then we ask him everything.", reply = { { speaker = "ambrose", mood = "proud", anim = "nod", text = "Everything I didn't. And ask him who it's quiet FOR." } } },
			{ id = "shut", text = "We could stay shut.", reply = { { speaker = "ambrose", mood = "gentle", anim = "shake", text = "I did that. It doesn't keep him out. It only keeps you in." } } },
		} },
		{ speaker = "brack", mood = "proud", anim = "bow", text = "I'll be in the broom cupboard. If anyone wants a broom, they can't have one." },
	},
	lost_dragon = {
		{ speaker = "tansy", mood = "dry", text = "You came back. That's the hard half of dragons. It'll keep. It's kept nine hundred years." },
		{ speaker = "tansy", mood = "gentle", text = "Eat something that isn't on fire." },
	},
	-- THE FINALE
	finale = {
		{ speaker = "hollow", mood = "flat", first = { anim = "hatheart", secs = 2.6 }, text = "Six I have by me. The seventh is in this shop. They want binding at a warm bench, and yours is the only one left. I saw to that." },
		{ speaker = "ambrose", mood = "angry", show = "hollow", text = "Vesper. So that's what the V is. I never asked you that, either. Well, it's past my bedtime, and I'm not going home." },
		{ speaker = "hollow", mood = "gentle", text = "I left one maker on this Lane, Mr Wick, so that there might one day be another wand. I left the wrong Wick." },
		{ speaker = "ambrose", mood = "sad", text = "She made them. I only held the door. I've had fifteen years of knowing it." },
		{ speaker = "hollow", mood = "cold", anim = "bow", text = "When the last lamp is dark I shall come in. You have been the best company I have had. Good night. I mean that." },
		{ speaker = "brack", mood = "jolly", text = "ELEVEN BUCKETS, VESPER!" },
	},
	finale_served = {
		{ speaker = "narrator", text = "He had your wand in his hand when he went. You sold it to him. The coins are still in the till, and nobody can pick them up." },
		{ speaker = "ambrose", mood = "gentle", text = "Never mind. I've done it too. I went home, after. You're still standing here." },
	},
	finale_again = {
		{ speaker = "hollow", mood = "cold", text = "You put the old stool out again today, in front of all this. I saw it from the corner." },
		{ speaker = "ambrose", mood = "warm", anim = "nod", text = "It's a good stool. We start from there." },
		{ speaker = "hollow", mood = "flat", anim = "bow", text = "Then let us both do it properly." },
	},
	ending = {
		{ speaker = "narrator", text = "It is the largest silence ever made. It has swallowed the bells, the river, your own heart. And in the middle, a hedge twig coughs." },
		{ speaker = "hollow", mood = "wonder", anim = "startle", text = "What was that?" },
		{ speaker = "ambrose", mood = "warm", first = { anim = "cradle", secs = 1.6 }, anim = "cradle", text = "That's my wand. They sold it me the first morning. It's the worst one they ever made." },
		{ speaker = "hollow", mood = "wonder", first = { anim = "peer", secs = 1.6 }, text = "But what is it for?" },
		{ speaker = "ambrose", mood = "gentle", anim = "cradle", text = "Company." },
		{ speaker = "hollow", mood = "wonder", anim = "laugh", text = "Oh." },
		{ speaker = "narrator", text = "It is a laugh. And then there is only a grey coat, folded very neatly over the back of the customers' chair. It is still warm." },
		{ speaker = "pip", mood = "wonder", show = "Sign", text = "The sign. Look at the SIGN! There's names coming up through the paint! Glim! Ashlar! MARROW!" },
		{ speaker = "ambrose", mood = "sad", first = { anim = "hatheart", secs = 3.0 }, anim = "hatheart", text = "Wilhelmina Wick. That's all of them. I didn't drop any." },
		{ speaker = "ambrose", mood = "warm", text = "Well? It's nearly morning. There'll be a queue. What do we say to them?", choices = {
			{ id = "for", text = "What's it for?", reply = { { speaker = "ambrose", mood = "proud", anim = "nod", text = "That's it. That's the whole trade. Open the door." } } },
			{ id = "worst", text = "Would you like the worst one?", reply = { { speaker = "ambrose", mood = "jolly", text = "Certainly not! That one's TAKEN. Open the door." } } },
		} },
	},
	-- AFTERWARDS
	after_dawn = {
		{ speaker = "pip", mood = "jolly", text = "Read it! CONSTABLE SITS ON VILLAINS. That's the front page. The buckets got a paragraph each." },
		{ speaker = "ambrose", mood = "warm", text = "I've been to Tallow Street. There's a pigeon in the president's chair. I've voted for it." },
		{ speaker = "ambrose", mood = "gentle", first = { anim = "offer", secs = 1.4 }, anim = "offer", text = "I've brought her knife. I thought I might make one. A bad one. You'll have to show me; I only ever did the door." },
	},
	after_closing = {
		{ speaker = "brack", mood = "proud", text = "GOOD EVENING! I'm the Inspector! Nobody else would, and I've got a pen. How many wands? Lovely! Any deaths? LOVELY!" },
		{ speaker = "brack", mood = "warm", text = "I've had a cup of tea already. But go on. I'll have it while it's hot." },
	},
	after_night = {
		{ speaker = "tansy", mood = "dry", text = "There's still work. The dark doesn't stop because you've been heroic at it." },
		{ speaker = "tansy", mood = "warm", text = "Lantern's burning well, though. Look at that. Hasn't so much as blinked." },
	},
	-- WHEN THINGS GO WRONG
	robbery = {
		{ speaker = "pip", mood = "worried", text = "You've been robbed! I'm so sorry! I've already printed it! Can you spell 'ransacked'? I couldn't." },
	},
	curse = {
		{ speaker = "pip", mood = "worried", first = { anim = "finger", secs = 1.6 }, anim = "finger", text = "Don't touch the doorknob. It's humming. Somebody's been at it in the night, and the wand was one of yours." },
		{ speaker = "pip", mood = "dry", text = "It'll wear off by tomorrow. Until then the milk's off, the clock's rude and I'm staying out here." },
	},
} :: { [string]: { any } }
-- nth counts whole days since the shop last grew. No chapter = whenever it happens. Two beats due together play top to bottom.
Dialogue.beats = {
	{ id = "c1_dawn", scene = "c1_dawn", chapter = 1, at = "Dawn", nth = 1, who = "pip" },
	{ id = "ambrose_first", scene = "ambrose_first", chapter = 1, at = "first_customer", who = "ambrose", sets = "ambrose_met" },
	{ id = "hollow_first", scene = "hollow_first", chapter = 1, at = "first_certificate", who = "hollow", sets = "hollow_met" },
	{ id = "hook1", hook = 1, chapter = 1, at = "Night", nth = 2 }, -- server/Hooks: seen, not said. The second night: the first evening ends on the new cart, and two films on end were 24 seconds of nobody touching anything
	{ id = "c1_night", scene = "c1_night", chapter = 1, at = "Night", nth = 1 },
	{ id = "c1_dawn2", scene = "c1_dawn2", chapter = 1, at = "Dawn", nth = 2 },
	{ id = "c1_closing2", scene = "c1_closing2", chapter = 1, at = "Closing", nth = 3 },
	{ id = "stage2", scene = "stage2", chapter = 2, at = "stage2" },
	{ id = "c2_dawn1", scene = "c2_dawn1", chapter = 2, at = "Dawn", nth = 1 },
	{ id = "c2_closing1", scene = "c2_closing1", chapter = 2, at = "Closing", nth = 1 },
	{ id = "hook2", hook = 2, chapter = 2, at = "Night", nth = 1 }, -- server/Hooks: seen, not said
	{ id = "c2_night1", scene = "c2_night1", chapter = 2, at = "Night", nth = 1 },
	{ id = "c2_dawn2", scene = "c2_dawn2", chapter = 2, at = "Dawn", nth = 2 },
	{ id = "stage3", scene = "stage3", chapter = 3, at = "stage3" },
	{ id = "c3_dawn1", scene = "c3_dawn1", chapter = 3, at = "Dawn", nth = 1 },
	{ id = "c3_closing1", scene = "c3_closing1", chapter = 3, at = "Closing", nth = 1 },
	{ id = "hook3", hook = 3, chapter = 3, at = "Night", nth = 1 }, -- server/Hooks: seen, not said
	{ id = "c3_night1", scene = "c3_night1", chapter = 3, at = "Night", nth = 1 },
	{ id = "c3_dawn2", scene = "c3_dawn2", chapter = 3, at = "Dawn", nth = 2 },
	{ id = "c3_closing2", scene = "c3_closing2", chapter = 3, at = "Closing", nth = 2 },
	{ id = "c3_night2", scene = "c3_night2", chapter = 3, at = "Night", nth = 2 },
	{ id = "stage4", scene = "stage4", chapter = 4, at = "stage4" },
	{ id = "c4_dawn1", scene = "c4_dawn1", chapter = 4, at = "Dawn", nth = 1 },
	{ id = "c4_closing1", scene = "c4_closing1", chapter = 4, at = "Closing", nth = 1 },
	{ id = "c4_list", scene = "c4_list", chapter = 4, at = "Dawn", nth = 2, sets = "list_found" },
	{ id = "c4_closing2", scene = "c4_closing2", chapter = 4, at = "Closing", nth = 2, needs = "list_found" },
	{ id = "hook4", hook = 4, chapter = 4, at = "Night", nth = 1 }, -- server/Hooks: seen, not said
	{ id = "c4_night1", scene = "c4_night1", chapter = 4, at = "Night", nth = 2, needs = "list_found" },
	{ id = "stage5", scene = "stage5", chapter = 5, at = "stage5" },
	{ id = "c5_dawn1", scene = "c5_dawn1", chapter = 5, at = "Dawn", nth = 1, sets = "confessed" },
	{ id = "c5_proof", scene = "c5_proof", chapter = 5, at = "Day", nth = 1 },
	{ id = "c5_suspects", scene = "c5_suspects", chapter = 5, at = "Day", nth = 1, needs = "suspects" },
	{ id = "c5_closing1", scene = "c5_closing1", chapter = 5, at = "Closing", nth = 1 },
	{ id = "hook5", hook = 5, chapter = 5, at = "Night", nth = 1 }, -- server/Hooks: seen, not said
	{ id = "c5_night1", scene = "c5_night1", chapter = 5, at = "Night", nth = 1 },
	{ id = "c5_dawn2", scene = "c5_dawn2", chapter = 5, at = "Dawn", nth = 2 },
	{ id = "c5_closing2", scene = "c5_closing2", chapter = 5, at = "Closing", nth = 2 },
	{ id = "stage6", scene = "stage6", chapter = 6, at = "stage6" },
	{ id = "c6_dawn1", scene = "c6_dawn1", chapter = 6, at = "Dawn", nth = 1, unless = "dragonDone" },
	{ id = "c6_closing1", scene = "c6_closing1", chapter = 6, at = "Closing", nth = 1, unless = "dragonDone" },
	{ id = "hook6", hook = 6, chapter = 6, at = "Night", nth = 1, unless = "dragonDone" }, -- server/Hooks: seen, not said
	{ id = "c6_night1", scene = "c6_night1", chapter = 6, at = "Night", nth = 1, unless = "dragonDone" },
	{ id = "c6_night2", scene = "c6_night2", chapter = 6, at = "Night", nth = 2, unless = "dragonDone" },
	{ id = "job_oak", scene = "job_oak", at = "job:oak" },
	{ id = "won_oak", scene = "won_oak", at = "won:oak" },
	{ id = "lost_oak", scene = "lost_oak", at = "lost:oak" },
	{ id = "job_wood", scene = "job_wood", at = "job:wood" },
	{ id = "won_wood", scene = "won_wood", at = "won:wood" },
	{ id = "lost_wood", scene = "lost_wood", at = "lost:wood" },
	{ id = "job_bridge", scene = "job_bridge", at = "job:bridge" },
	{ id = "won_bridge", scene = "won_bridge", at = "won:bridge" },
	{ id = "lost_bridge", scene = "lost_bridge", at = "lost:bridge" },
	{ id = "job_glade", scene = "job_glade", at = "job:glade" },
	{ id = "won_glade", scene = "won_glade", at = "won:glade" },
	{ id = "lost_glade", scene = "lost_glade", at = "lost:glade" },
	{ id = "job_church", scene = "job_church", at = "job:church" },
	{ id = "won_church", scene = "won_church", at = "won:church" },
	{ id = "lost_church", scene = "lost_church", at = "lost:church" },
	{ id = "job_cliffs", scene = "job_cliffs", at = "job:cliffs" },
	{ id = "won_cliffs", scene = "won_cliffs", at = "won:cliffs" },
	{ id = "lost_cliffs", scene = "lost_cliffs", at = "lost:cliffs" },
	{ id = "job_dragon", scene = "job_dragon", at = "job:dragon" },
	{ id = "won_dragon", scene = "won_dragon", at = "won:dragon" },
	{ id = "last_dawn", scene = "last_dawn", at = "LastDawn" },
	{ id = "lost_dragon", scene = "lost_dragon", at = "lost:dragon" },
	{ id = "wand_back", scene = "wand_back", at = "Day", needs = "missed", unless = "endless" },
	{ id = "forged_sold", scene = "forged_sold", at = "Day", needs = "forged_sold", unless = "endless" },
	{ id = "forged_torn", scene = "forged_torn", at = "Day", needs = "forged_torn", unless = "endless" },
	{ id = "forged_left", scene = "forged_left", at = "Day", needs = "forged_left", unless = "endless" },
	{ id = "raid_after", scene = "raid_after", at = "Day", needs = "raids", unless = "endless" },
	{ id = "robbery", scene = "robbery", at = "robbery" },
	{ id = "curse", scene = "curse", at = "curse" },
	{ id = "finale", scene = "finale", at = "finale" },
	{ id = "finale_served", scene = "finale_served", at = "finale", needs = "hollowWand", who = "ambrose" },
	{ id = "finale_again", scene = "finale_again", at = "finale", needs = "finaleTries" },
	{ id = "ending", scene = "ending", at = "ending", sets = "names_home" },
	{ id = "after_dawn", scene = "after_dawn", at = "Dawn", needs = "endless" },
	{ id = "after_closing", scene = "after_closing", at = "Closing", needs = "endless" },
	{ id = "after_night", scene = "after_night", at = "Night", needs = "endless" },
} :: { any }
Dialogue.barks = {
	haggle_open = { "I can manage {offer}.", "{offer}. That's the good purse, that is.", "Shall we say {offer}? I've been practising saying {offer}.", "I was told {offer}, and not to come home with a story." },
	haggle_hold = { "You drive a hard bargain. {offer}, then.", "{offer}. And I'm skipping pudding.", "Oh, you've done this before. {offer}.", "{offer}, and I want it noted that I winced." },
	haggle_lower = { "Now that is civil. {offer}.", "Well! {offer}. I'll tell people you're soft. Nicely.", "{offer}? I was only going to sulk a bit longer." },
	haggle_charmed = { "Oh, go on. {offer}, and I'm robbing myself.", "You've a lovely way with you. {offer}. Don't tell the vicar.", "{offer}. I don't know what came over me. You did, I think." },
	haggle_uncharmed = { "Don't you eyelash me. Still {offer}.", "I've been charmed by experts. {offer}.", "That worked on me once. I came home with a donkey. {offer}." },
	haggle_storm = { "I have never been so insulted by a stick. Good day.", "I'll go home and POINT at things. It's free.", "No! I'd sooner marry it!" },
	haggle_accept = { "Done.", "Done! Quick, before one of us thinks.", "Done, and shake on it. Other hand. That one's got jam." },
	order_wrong = { "It's a nice wand. It is not the wand I ordered.", "I asked for a wand. You've made me a remark.", "It's close. I don't want close. I had close at home." },
	order_here = { "I ordered a wand. It is today. Today has arrived, and so have I.", "{name}, for the order. I've told everybody. So.", "{name}. You've got something for me. I've cleared a shelf." },
	refused = { "Well! I shall tell my sister.", "No? To ME? I'm in the choir!", "Is it the hat?", "I walked here. I'll walk back. But they'll be angry feet." },
	gave_up = { "I've been standing here so long I've forgotten what I'm angry about.", "My feet are cold and I've made friends with a moth. Good DAY.", "I only came for a stick. There's sticks on the way home." },
	ambrose_refused = { "Oh, I'll wait. I've nowhere to be until about Thursday.", "Very wise. Never sell to a man in a hat this size. But I should like one.", "You're protecting me from it! That's a lovely thought. The worst one, please." },
	ambrose_test = { "Marvellous! It does absolutely nothing, and then a small cough. I'll treasure it." },
	ambrose_pays = { "Nine coins. No, ten. Don't argue, I'm haggling." },
	brack_robbed = { "The lock was opened with a wand. One of yours, by the maker's mark. {wand}. That's the one he took off you, isn't it?", "Tidy job. No mess, no noise, and done with {wand}. You lost that to {name}. Remember?" },
	hollow_sample = { "The Guild keeps a sample of every great core. For safety. {coins} coins for the {item}?", "You have a {item}. I can hear it from here. {coins} coins, and it need never trouble you again.", "The {item}. {coins} coins. I should give it a very quiet home." },
	sample_no = { "It isn't for sale.", "No. What's it for?", "The vault says no." },
	sample_yes = { "Sell it for {coins} coins", "{coins} coins? Done." },
	hollow_thanks = { "Most public-spirited.", "Thank you. You did not ask what it was for. People so seldom do.", "It has stopped humming already. You see? It was only tired." },
	hollow_no = { "Of course. One grows attached. I shall ask again when you are tired.", "Quite right. It was only a question.", "Then keep it safe. I mean that more than you know." },
	raid_wand = { "You made this one yourselves. Do you remember? {wand}.", "{wand}. It was such a cheerful little thing. It took us days to get it to stop.", "{name} had this one off you. {name} says thank you." },
	job_commission = { "Somebody's waiting on this one. Fetch what it needs, and don't stop to look at owls.", "It's an order. With a date on it. You'd be amazed what gets a person through a bog." },
	job_forage = { "Sticks and feathers. If it's got a name, leave it be.", "A nice dull night. I recommend them. I've had two.", "Fill the bag. If the bag says no, listen to the bag." },
	job_oak = { "Another oak. It heard about the last one. It's leaning the other way, out of spite." },
	job_wood = { "Back to the Walking Wood. It's moved. Well, it would have." },
	job_bridge = { "He's asked after you. He's been choosing rocks since Monday. He's got them in order." },
	job_glade = { "It remembers people. Go in the way you'd like to be remembered." },
	job_church = { "Bells again. It's itching again. It's a lot of serpent to itch." },
	job_cliffs = { "The bird's let itself go again. They do. It's the only holiday they get. Mind the wind." },
	job_dragon = { "There's another one up there. There's always another one up there. That's what mountains are for." },
	tansy_go = { "Take the lantern. Bring back the lantern. The rest of you is optional.", "Off you go. Dawn's when it always is.", "If it glows, don't lick it. I shouldn't have to say it. I've had to say it." },
} :: { [string]: { string } }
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
