--!nonstrict
-- The quiet forage: what is said, the small discoveries, and the odd things. Owner: missions (forage).
-- ODD: every one exists twice, once honest and once not. `glance` is what anybody sees, and it is the same both times. `check` is the verb that uses the world; `honest` and `odd` are what comes of it. Neither says which it is.
--   The difference can also be seen and heard before you check (see client/Missions/forage.luau): kinds are drawn there by id.
local W: any = {}
W.lines = {
	goals = {
		find = "Gather what glints",
		more = "Head for the lantern when you've had enough",
		full = "That's everything worth bending down for. Back to the lantern",
		leave = "Back to the lantern",
	},
	pick = {
		"You ask first. Nobody says no.", "There's a beetle on it. The beetle is staying.", "It comes up with a small sigh, like a cork.", "Good straight grain, and a slug, who is moved.",
		"Under it there's a smaller one, hiding.", "Your knees say it's the last one. They said that last time.", "It has been waiting for somebody to notice it.", "The moss closes up behind it, politely.",
	},
	odd_hint = "Something out here isn't as it was. Have a look round, if you care to.",
	full_bag = "The bag is full. It says so, by tearing slightly.",
	crow_near = "The crow walks round you once, like somebody buying a horse.",
	crow_gift = "It puts something down by your boot, and pretends it was there before.",
	crow_gone = "The crow leaves, and tells everybody.",
	rat_near = "A rat sits up and looks you over. You feel you ought to have washed.",
	rat_gift = "The rat has left you something. It has been slightly chewed, as a courtesy.",
	rat_gone = "It goes home in a hurry. Several other things go home as well.",
	write = "Write it in the notebook",
	leave_it = "Leave it be",
	ask = "Is it only strange, or is it wrong?",
	right_odd = "You write it down. When you look up from the page it isn't there, and the grass where it was isn't bent.",
	wrong_odd = "You leave it be. It seems to be the answer it was hoping for.",
	right_honest = "You leave it be. It goes on being itself, which is all it was doing.",
	wrong_honest = "You write it down, in ink, with the time. Constable Brack will be round in the morning to speak to it.",
	followed = "It's here. It's standing by the lantern, where you'd have to walk past it.",
	followed_late = "At the lantern you count the bags, and then yourselves, and then the bags again.",
	best_odd = "Home with a full page", best_bag = "Home with a full bag",
	award_eye = "Eyes Like A Constable", award_brack = "Reported A Perfectly Good {thing}", award_still = "Was Approved Of By A Crow",
}
-- small things to find: {model, scale, action, object, text, mat?}
W.finds = {
	{ model = "shoe", scale = 0.9, action = "Look inside", object = "One boot", text = "There's a mushroom living in it. It has put up a curtain.", mat = "resin" },
	{ model = "nest", scale = 0.4, action = "Look in the nest", object = "A nest, on the ground", text = "Four eggs, and a note in chalk on a slate: BACK SOON. DON'T SIT ON THEM.", mat = "feather" },
	{ model = "real_signpost", scale = 0.62, action = "Read it", object = "A signpost", text = "It says YOU ARE HERE, and points at itself.", mat = nil },
	{ model = "real_barrel", scale = 0.8, action = "Lift the lid", object = "A barrel", text = "It's full of rainwater and one very content toad. He looks at the lid until you put it back.", mat = "brass" },
	{ model = "stump_real", scale = 0.9, action = "Count the rings", object = "A stump", text = "Two hundred and six. In the middle somebody has cut a heart, and two letters, and grown round them.", mat = "resin" },
	{ model = "real_bucket", scale = 1, action = "Look in the bucket", object = "A bucket", text = "The moon is in it. You tip it out, carefully, and it goes back up.", mat = nil },
	{ model = "night_jar", scale = 1.4, action = "Read the label", object = "A jam jar, licked clean", text = "The label says PLUM. Under that, in a very large thumbprint: MORE.", mat = nil },
	{ model = "real_basket", scale = 2.4, action = "Look in the basket", object = "Somebody's picnic", text = "Two cups, one of them never used. You put the cloth back the way it was.", mat = "feather" },
	{ model = "log_real", scale = 0.4, action = "Listen at the end", object = "A hollow log", text = "There's a hedgehog in there, doing the accounts. He's got to nine and started again.", mat = "resin" },
}
W.odd = {
	{ id = "scarecrow", model = "straw_man", scale = 0.95, object = "A scarecrow", thing = "Scarecrow", glance = "A scarecrow. There isn't a field for miles.",
		check = "Walk round behind it", honest = "It creaks round on its pole as you go. The pole's loose, and the wind's behind you both.", odd = "You walk all the way round it. You haven't seen its back." },
	{ id = "fire", model = "real_firepit", scale = 1, object = "A camp fire", thing = "Bonfire", glance = "A small fire, going nicely. Nobody's sitting at it.",
		check = "Hold out your hands", honest = "It's nearly out, and it spits at you. There's a kettle mark in the ash, and it's still damp.", odd = "You hold your hands out until you'd expect to have to take them back. You don't have to." },
	{ id = "boots", model = "shoe", scale = 1, object = "Boots, side by side", thing = "Pair Of Boots", glance = "A pair of boots, side by side, wiped clean.",
		check = "Look for the prints", honest = "Bootprints up to here, then bare ones going on to the water. Somebody's paddling, and doesn't want it known.", odd = "One line of prints, coming up to the boots. You look for the line going away. You look for a while." },
	{ id = "cat", model = "cat", scale = 1, object = "The lane's cat", thing = "Cat", glance = "It's the cat from the lane. It's a long way from the lane.",
		check = "Offer it a finger", honest = "It bangs its head on your hand, and starts up like a coffee mill. It has a mouse's opinion of the walk.", odd = "It lets you. You stroke it for some time before you notice how quiet it is." },
	{ id = "candle", model = "candle", scale = 1.3, object = "A candle, lit", thing = "Candle", glance = "Somebody has left a candle burning in the grass.",
		check = "Walk round it", honest = "The flame lies over the same way wherever you stand. That's wind.", odd = "You go round it to the left, and the flame comes too." },
	{ id = "lantern", model = "customer", scale = 1, object = "Somebody with a lantern", thing = "Gentleman", glance = "Somebody across the way, holding up a lantern. They've seen you.",
		check = "Lift your lantern to them", honest = "They lift theirs, drop it, and say a word. It's the sawyer, going home. He wishes you a better evening than his.", odd = "They lift theirs. You lower yours, and so do they. You scratch your nose." },
	{ id = "stool", model = "real_stool", scale = 1, object = "A stool", thing = "Stool", glance = "A stool, by itself, in the middle of nowhere at all.",
		check = "Turn it over", honest = "Three legs and a smell of cow. On the underside: G. HARDCASTLE, HIS. PUT IT BACK.", odd = "There's a stub of chalk stuck under the seat, just where you keep yours. You left yours at home." },
	{ id = "coach", model = "customer", scale = 1, object = "Somebody waiting", thing = "Passenger", glance = "Somebody waiting for the coach, very straight. No coach comes by here.",
		check = "Say good evening. Then say it again", honest = "'Evening.' Then, when you say it again, they let out a breath like a kettle. They've a bet on. You've cost them ninepence.", odd = "'Good evening. Fine night for it.' You say it again. 'Good evening. Fine night for it.' Not one word like it. The same one." },
}
return W
