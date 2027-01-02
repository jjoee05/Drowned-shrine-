--!nonstrict
-- WHAT THE REGULARS DO AT THE COUNTER. Owner: cast.
-- One small scene each, four to ten seconds, between "good evening" and what they came for. Things are put down, light is made or lost, somebody has to be woken up; now and then you have to do something back.
-- Deeds.run(id, { actor, name, first, regular, visit, late (0..1), stage }) yields until it is over. Deeds.list[id] = function(S)
-- Every deed ends by itself if nobody answers (S.ask falls back on `default`), and everything it put down is taken away again.
-- What it leaves behind is small and lasts until closing: Economy.boon(key, n) (the same keys as the shop's upgrades), a coin, a stick, a mended heart.
-- Named in Story/Regulars (`deed`). The body language (warm, shade, peer, lift, doze...) is client/Anim/_acts.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Riddles = require(Shared.Story.Riddles)
local Util = require(Shared.Story.Util)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Cast = require("./Cast")
local Deeds = {}
local D = State.data
local rng = Cast.rng
local V3, CF = Vector3.new, CFrame.new
local L: { [string]: any } = {}
Deeds.list = L

local params = nil
local function topOf(at: Vector3): number -- the height of whatever stands there: a stool, a cart, a counter
	params = params or RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Actor.folder() }
	local ok, hit = pcall(workspace.Raycast, workspace, at + V3(0, 4.2, 0), V3(0, -4.4, 0), params)
	local h = ok and hit and hit.Position.Y - at.Y or 0
	return at.Y + (if h > 1.4 and h < 4.1 then h else 3)
end
local function scene(o)
	local a = o.actor
	local S: any = { o = o, actor = a, things = {}, first = o.first, visit = o.visit or 1 }
	function S.alive() return a.Parent ~= nil end
	function S.anim(name) if a.Parent then Actor.anim(a, name) end end
	function S.wait(t) task.wait(t) end
	function S.say(text, anim, mood) if a.Parent then Cast.say(o.name, text, { actor = a, mood = mood, anim = anim, wait = false }) end end
	function S.line(text, anim, mood) -- says it, and waits until it has been said
		S.say(text, anim, mood)
		task.wait(math.min(4.2, Cast.seconds(text) * 0.75))
	end
	-- the first choice is the kind one; `default` is what happens if nobody says anything
	function S.ask(text, choices, seconds, default)
		return Cast.ask(nil, { speaker = o.name, actor = a, text = text, choices = choices, auto = seconds or 9, default = default or choices[#choices].id })
	end
	function S.spot(dx, dz) -- a place on the counter in front of them
		local p = (a.CFrame * CF(dx or 0, 0, -(dz or 2.6))).Position
		return CF(p.X, topOf(p), p.Z) * a.CFrame.Rotation * CFrame.Angles(0, math.pi, 0)
	end
	function S.put(model, dx, dz, attrs) -- a real thing, put down where everybody can see it
		local t = Actor.spawn(model, S.spot(dx, dz), attrs or {}, nil, "Thing")
		table.insert(S.things, t)
		S.sound("ui_stamp", 0.5, t.Position)
		return t
	end
	function S.take(t) if t and t.Parent then t:Destroy() end end
	function S.sound(name, volume, at) Net.all("Sound", name, at or a.Position + V3(0, 3, 0), { vol = volume }) end
	function S.fx(name, dx, dy, dz, p) Net.all("FX", name, a.CFrame * CF(dx or 0, dy or 3.6, -(dz or 1.6)), p or {}) end
	function S.toast(text, tone, icon) Net.all("Toast", { text = text, tone = tone or "info", icon = icon }) end
	function S.near(r) -- the players standing at the counter
		local l = {}
		for _, p in Players.list() do
			local root = Players.root(p)
			if root and (root.Position - a.Position).Magnitude < (r or 16) then table.insert(l, p) end
		end
		return l
	end
	S.boon, S.coins, S.gift = Economy.boon, Economy.coins, Economy.gift
	function S.thank(n) Economy.rep(n or 0.6) end
	return S
end

-- Wat, the lamplighter: trims the wick of your lantern. It burns taller until closing
function L.trim(S)
	S.line("Hold still. Not you. The lantern.", "peer")
	S.anim("work")
	S.sound("carve", 0.5)
	S.wait(1.6)
	S.fx("embers", 0.6, 4.4, 2.2, { n = 8 })
	S.sound("match_light", 0.9)
	workspace:SetAttribute("Trimmed", (workspace:GetAttribute("Trimmed") or 0) + 1) -- client/PeopleLight: the light at the counter grows and warms
	S.boon("patience", 0.12)
	S.line("There. Now she's got something to say for herself. Look how far down the road it goes.", "point", "jolly")
end
-- Nan, the midwife: looks at everybody's hands. Mends what the night did to them
function L.hands(S)
	S.anim("peer")
	S.wait(0.8)
	local hurt = false
	for _, p in Players.list() do
		local i = Players.info(p)
		if i and i.hp < i.maxHp then hurt = true end
		Players.heal(p, 100)
	end
	S.fx("heal", 0, 3, 2.6)
	S.sound("heal", 0.7)
	if hurt then S.line("Look at the state of that. What did it, a tree? Don't tell me. There. All better.", "take", "worried")
	else S.line(Util.pick(rng, { "Splinters, glue, and one good callus. Working hands. You'll do.", "Clean. I'm suspicious, but clean.", "Whose is the burn? Honey on it. And stop holding things by the hot end." }), "nod") end
end
-- Hob, the shepherd: goes to sleep where he stands
function L.doze(S)
	S.line("Two hundred and nine. Two hundred and ten. Two hundred... and...", "think")
	S.anim("doze")
	S.wait(1.2)
	local got = S.ask("(He has gone to sleep, standing up. He does it very well.)", { { id = "soft", text = "Whisper: 'Baa.'" }, { id = "bell", text = "Ring the bell in his ear" }, { id = "wait", text = "Let him" } }, 8, "wait")
	if got == "soft" then
		S.anim("hurt")
		S.line("ELEVEN! Two hundred and eleven! There you are, you wicked girl. Oh. Oh, that was one of you.", "laugh", "jolly")
		S.thank()
	elseif got == "bell" then
		S.sound("bell_counter")
		S.anim("hurt")
		S.line("I'm up! I'm up. Is it the lambs? It isn't the lambs. That was unkind, and I expect that I'd do the same.", "nervous")
	else
		S.wait(1.4)
		S.line("...Best sleep I've had since August. You're good people. You didn't sell my hat.", "nod")
		S.boon("offer", 0.03)
		S.thank()
	end
end
-- Bess, the baker: a bun, warm from inside her coat
function L.bun(S)
	local plate = S.put("cheese_plate", 0.4)
	S.fx("smoke", 0.4, 3.6, 2.6, { small = true, n = 3 })
	local got = S.ask("It's still hot. I kept it in my coat. Is that all right? Sorry. That's not all right, is it?", { { id = "eat", text = "Eat it" }, { id = "share", text = "Break it up for the queue" } }, 9, "eat")
	S.take(plate)
	if got == "share" then
		S.sound("murmur", 0.6)
		S.boon("patience", 0.2)
		S.line("Oh! There's enough for... no, there isn't. Oh, they're SHARING. Sorry. I've got flour in my eye.", "laugh", "jolly")
	else
		for _, p in Players.list() do Players.heal(p, 30) end
		S.boon("patience", 0.05)
		S.line("You ate the paper as well! No, no, it's fine, people do. It's good paper.", "laugh", "jolly")
	end
end
-- Jory, the bargee: a knot. One end is right
function L.knot(S)
	local rope = S.put("rope_coil", 0)
	S.anim("work")
	S.sound("rope_snap", 0.3)
	S.wait(1.4)
	local right = Util.pick(rng, { "left", "right", "loop" })
	local got = S.ask("That's a Saltmarrow Widow. Pull the right bit and it falls open. Pull either of the others and we're here till Tuesday.", { { id = "left", text = "Pull the left end" }, { id = "right", text = "Pull the right end" }, { id = "loop", text = "Pull the loop" }, { id = "none", text = "Leave it" } }, 10, "none")
	if got == right or got == "none" and rng() < 0.2 then
		S.sound("whoosh", 0.6)
		S.take(rope)
		S.gift("rope", 1)
		S.line("HA! First go! There's captains can't do that. Keep the rope.", "laugh", "jolly")
		S.toast("Jory leaves you a good coil of rope", "good", "leaf")
		S.thank()
	elseif got == "none" then S.line("Very wise. My uncle pulled one of those in 'eighty-one. We post him his dinner.", "shake")
	else
		S.sound("crack", 0.4)
		S.line("Oh, that's tight, that is. That's not a knot any more. That's a decision.", "laugh")
	end
end
-- Mags: her crow takes something, looks at it, and pays for it in his own way
function L.crow(S)
	local crow = Actor.spawn("crow", S.actor.CFrame * CF(1.1, 4.9, 0), {}, nil, "Thing")
	table.insert(S.things, crow)
	S.wait(0.6)
	S.sound("crow", 0.9, crow.Position)
	local stolen = D.coins >= 3
	S.line(if stolen then "Don't you dare. Don't you... he's got a coin. He's GOT one. Put it back!" else "He's had a look in the till. He's gone and put his wing round me. He's sorry for you.", "point")
	Actor.move(crow, S.spot(0.3, 2.6), 0)
	if not stolen then return end
	S.coins(-1)
	S.sound("coin", 0.7, crow.Position)
	local got = S.ask("(The crow holds the coin up to the lantern, and turns it over. He is looking at you.)", { { id = "swap", text = "Offer him a shiny button for it" }, { id = "keep", text = "Tell him to keep it" }, { id = "shoo", text = "Shoo!" } }, 9, "keep")
	if got == "shoo" then
		S.sound("crow", 1, crow.Position)
		S.fx("feathers", 0.3, 3.6, 2.6)
		S.take(crow)
		S.line("He'll remember that. They tell their children.", "shake", "dry")
		return
	end
	S.anim("laugh")
	S.wait(0.6)
	local core = rng() < 0.4
	S.gift(if core then "feather" else "brass", 1)
	S.sound("paper", 0.6)
	S.line(if core then "He's left you a feather. It isn't HIS. I'd not ask him whose." else "He's left you a bit of brass. He's been saving that. You're FAMILY now.", "laugh", "jolly")
	S.toast(if core then "The crow has paid with an owl's feather" else "The crow has paid with a brass fitting", "good", "leaf")
	S.thank()
end
-- Silas, the ratcatcher: the bag wakes up
function L.rat(S)
	S.line("Did you hear that? That was the string.", "nervous", "frightened")
	local a = S.actor
	local rat = Actor.spawn("rat", S.spot(-1.4, 2.4), {}, nil, "Thing")
	table.insert(S.things, rat)
	Actor.anim(rat, "run")
	S.sound("rat", 1, rat.Position)
	local run = true
	task.spawn(function() -- up and down the counter, stopping to look at the lantern
		local side = 1
		while run and rat.Parent do
			local to = S.spot(1.5 * side, 2.4 + rng() * 0.5)
			local from = rat.Position
			local look = (to.Position - from) * V3(1, 0, 1)
			for i = 1, 10 do
				if not rat.Parent then return end
				local at = from:Lerp(to.Position, i / 10)
				Actor.move(rat, if look.Magnitude > 0.1 then CFrame.lookAt(at, at + look) else CF(at), 9)
				task.wait(0.05)
			end
			side = -side
			task.wait(0.15 + rng() * 0.4)
		end
	end)
	local got = S.ask("He's OUT! Don't shout! He's sensitive!", { { id = "grab", text = "Grab him gently" }, { id = "cheese", text = "Put some cheese down" }, { id = "stool", text = "Get up on something" } }, 7, "stool")
	run = false
	S.sound("rat", 0.8, rat.Position)
	if got == "stool" then
		S.anim("run")
		S.wait(0.8)
		S.take(rat)
		S.line("Got him. Got him. He's more frightened than you are. He'd have to be.", "take")
	else
		S.wait(0.5)
		S.take(rat)
		S.line(if got == "cheese" then "He walked into the bag HIMSELF. With the cheese. In thirty years. You've a gift." else "You've got lovely slow hands. He's not even bitten you. He's bitten the Mayor.", "nod", "jolly")
		S.coins(2 + D.stage)
		S.toast(`Silas pays you {2 + D.stage} coins for a rat you gave him back`, "good", "coin")
		S.thank()
	end
	if a.Parent then Actor.anim(a, "idle") end
end
-- Enoch, the gravedigger: something that came up with the spade
function L.dug(S)
	local n = S.visit % 3
	local thing = S.put(if n == 0 then "key_iron" elseif n == 1 then "coin" else "mug", 0.2)
	S.anim("offer")
	local got = S.ask(if n == 0 then "This came up on the spade. It doesn't fit anything of ours. It's been polished, which is odd, for a thing under a yard of clay." elseif n == 1 then "An old coin. It was in his hand. He was still holding it out, the poor soul. I think that he'd like to buy something." else "A mug. Whole! Somebody had put it down there the right way up, as if they'd be coming back for it.",
		{ { id = "keep", text = "We'll look after it" }, { id = "back", text = "I think it ought to go back" } }, 10, "back")
	S.take(thing)
	if got == "keep" then
		S.coins(3 + 2 * D.stage)
		S.sound("coin", 0.7)
		S.line("That's kind. It'll like it here. There's company.", "nod", "warm")
		S.toast("Something old, for the till", "good", "coin")
	else
		S.boon("offer", 0.05)
		S.line("That's what I thought, too. I just wanted somebody to say it. I'll pop it back in on my way home.", "bow", "warm")
	end
	S.thank()
end
-- Miss Thwaite: a question for the class
function L.riddle(S)
	local r = Riddles.pick(rng, 1)[1]
	S.line("Before we do business. My top class had this one in four seconds.", "point")
	local cs = {}
	for i, o in r.options do cs[i] = { id = tostring(i), text = o } end
	table.insert(cs, { id = "none", text = "May I be excused?" })
	local got = S.ask(r.q, cs, 16, "none")
	if got == tostring(r.answer) then
		S.sound("ui_ready", 0.7)
		local pay = 3 + 3 * D.stage
		S.coins(pay)
		S.line("Correct. Sit up, everybody, and look at that. THAT is what comes of eating breakfast.", "laugh", "proud")
		S.toast(`A prize: {pay} coins, and a gold star`, "good", "star")
		S.thank()
	elseif got == "none" then S.line("You may. Walk. Don't run.", "nod")
	else S.line(`No. It is '{string.lower(r.options[r.answer])}'. But you put your hand up, and I like that a great deal more than you'd think.`, "nod") end
end
-- Tam, the charcoal burner: stands by your light until his hands come back
function L.warm(S)
	S.anim("warm")
	S.fx("embers", 0.3, 3.4, 2.2, { n = 6 })
	S.wait(3.2)
	if S.visit > 1 then
		local sack = S.put("real_sack", -0.6)
		S.line("For your fire.", "offer")
		S.gift("resin", 1)
		S.boon("patience", 0.15)
		S.toast("Tam has left you kindling and a lump of resin", "good", "leaf")
		S.wait(0.8)
		S.take(sack)
	else S.line("Better.", "nod") end
end
-- Barnaby, the coachman: his horses are not going to wait
function L.horses(S)
	S.sound("hoof", 1, S.actor.Position + S.actor.CFrame.LookVector * -26)
	S.sound("unicorn_snort", 0.5, S.actor.Position + S.actor.CFrame.LookVector * -26)
	local got = S.ask("THEY'RE GOING! THEY'RE GOING WITHOUT ME! SHOUT SOMETHING!", { { id = "whoa", text = "WHOA!" }, { id = "carrot", text = "CARROTS!" }, { id = "bye", text = "Goodbye!" } }, 6, "bye")
	if got == "whoa" then
		S.wait(0.7)
		S.line("THEY'VE STOPPED! THEY NEVER DO THAT FOR ME! YOU WANT A JOB?", "laugh", "jolly")
		S.thank()
	elseif got == "carrot" then
		S.sound("hoof", 1, S.actor.Position + S.actor.CFrame.LookVector * -12)
		S.wait(0.7)
		S.line("NOW THEY'RE COMING HERE! NO, IT'S FINE! IT'S FINE, THERE'S ROOM!", "nervous")
		S.coins(2 + D.stage)
		S.toast("Two passengers have got down to stretch their legs, and bought a twig each", "good", "coin")
	else S.line("THEY'LL GO ROUND THE GREEN AND COME BACK! THEY ALWAYS COME BACK! IT'S THE PASSENGERS I WORRY ABOUT!", "laugh") end
end
-- Osric, the clerk: a stamp for everything
function L.stamp(S)
	local pad = S.put("ledger", 0)
	S.anim("work")
	S.wait(0.9)
	for _ = 1, 2 do
		S.sound("ui_stamp", 1)
		S.wait(0.4)
	end
	S.line(Util.pick(rng, { "There. You now officially exist. How does it feel? There's a box for that.", "I've put you down as 'pleasant'. I had to write it in. There wasn't a box.", "Stamped, dated and blotted. If anybody asks, that puddle is yours as well." }), "nod", "proud")
	S.boon("pay", 0.06) -- it reads well on the certificate
	S.take(pad)
end
-- Dr Moss: two bottles, and somebody has to drink one
function L.tonic(S)
	local a, b = S.put("bottle_a", -0.5), S.put("bottle_b", 0.5)
	local got = S.ask("One of these is good for you. I'd so like to know which.", { { id = "red", text = "Drink the red one" }, { id = "green", text = "Drink the green one" }, { id = "no", text = "After you, Doctor" } }, 9, "no")
	S.take(if got == "green" then b else a)
	S.sound("teacup", 0.6)
	if got == "no" then
		S.anim("hurt")
		S.fx("sparkle", 0, 4.4, 0.6)
		S.sound("wand_pop", 0.6)
		S.line("Oh! Oh, that's extraordinary. I can taste PURPLE. Thank you, I'd never have thought of that!", "laugh", "jolly")
	elseif rng() < 0.6 then
		S.fx("heal", 0, 3, 3)
		for _, p in Players.list() do Players.heal(p, 100) end
		S.boon("patience", 0.08)
		S.line("You've gone pink! That's the healthy one! Write that down. Somebody write that down!", "laugh", "jolly")
		S.toast("Everybody feels rather well, until closing", "good", "heart")
	else
		S.fx("smoke", 0, 4.6, 3, { n = 10 })
		S.line("That's your ears. That's only your EARS. It's steam. It stops when you're not cross any more.", "laugh")
		S.coins(4 + 2 * D.stage)
		S.toast("She has paid you, for science", "good", "coin")
	end
end
-- Joan, the tinker: cannot leave a thing broken
function L.mend(S)
	S.anim("peer")
	S.wait(0.8)
	local tool = S.put("tool_rack", -1)
	S.anim("work")
	for i = 1, 4 do
		S.sound("knock_wood", 0.8, S.actor.Position + V3(0, 1, 0))
		if i % 2 == 0 then S.fx("dust", -0.6, 2.4, 2.4, { n = 4 }) end
		S.wait(0.35)
	end
	S.take(tool)
	S.boon("offer", 0.04)
	S.line(if D.stage <= 2 then "There! That wheel's round now. It's only gone and been square all this time, and never said." else "Your third shelf was being very brave. It can stop, now.", "laugh", "jolly")
end
-- Nib, the sweep: tries not to sneeze
function L.sneeze(S)
	S.line("Oh no. Oh no. It's the sawdust. Hah... hah...", "nervous", "frightened")
	local got = S.ask("Hah... haaah...", { { id = "lamp", text = "Shield the lantern!" }, { id = "nose", text = "Hold her nose" }, { id = "duck", text = "Get down!" } }, 5, "duck")
	if got == "nose" then
		S.wait(0.7)
		S.line("...It's gone. It's gone back IN. I don't know where it's gone. I can feel it in my knees.", "think")
		S.thank()
		return
	end
	S.anim("hurt")
	S.sound("explode", 0.35)
	S.fx("soot", 0, 3.8, 2.2, { size = 1.4 })
	workspace:SetAttribute("Gust", (workspace:GetAttribute("Gust") or 0) + 1) -- every flame near the counter lies down flat, and gets up again
	S.wait(1.1)
	if got == "lamp" then
		S.line("You saved the LIGHT! Look at you! You're black as a boot, and it never even flickered!", "laugh", "jolly")
		S.boon("patience", 0.1)
		S.thank()
	else S.line("Sorry! Sorry. It'll brush off. It won't, but it's the right season for it.", "laugh") end
end
-- Moll, the fishwife: opens the bidding with a herring
function L.fish(S)
	local basket = S.put("real_basket", 0)
	S.sound("splash", 0.4)
	local price = 4 + 3 * D.stage
	local got = S.ask(`Six herring, caught this morning, {price} coins! Because I like your face!`, { { id = "half", text = `{math.floor(price / 2)}!` }, { id = "yes", text = "Done!" }, { id = "no", text = "What would I do with six herring?" } }, 9, "no")
	if got == "half" and D.coins >= price // 2 then
		S.coins(-(price // 2))
		S.boon("haggle", 0.35)
		S.line("HA! Oh, you'll do. You're wasted on sticks. Now mind how I did that, and do it to THEM.", "laugh", "jolly")
		S.toast("You've got the knack of it: customers haggle more kindly until closing", "good", "coin")
	elseif got == "yes" and D.coins >= price then
		S.coins(-price)
		S.boon("patience", 0.15)
		S.line("SOLD! Never say yes first time, love. I feel terrible. I don't, but I ought to.", "laugh", "jolly")
		S.toast("The queue is eating herring", "info", "heart")
	else S.line("You'd LOOK at them! They're company! Suit yourself. More for the cat.", "shake") end
	S.wait(0.5)
	S.take(basket)
end
-- Ezra: one of the leeches has got out
function L.leech(S)
	local jar = S.put("jar_samples", 0.2)
	S.line("This is Gerald. This is Gerald's mother. And this... is an empty space.", "point", "worried")
	local got = S.ask("Nobody panic. Has anybody got a leech on them that they didn't come in with?", { { id = "look", text = "Hold up the lantern and look" }, { id = "neck", text = "It's on your neck, Mr Fen" }, { id = "scream", text = "Scream" } }, 9, "scream")
	if got == "look" then
		S.anim("lift")
		S.fx("glowrune", 0.9, 0.4, 2, {})
		S.wait(0.9)
		S.line("There! Under the counter! Glowing away! He only wanted to see the light. Don't we all.", "laugh", "jolly")
		S.coins(3 + 2 * D.stage)
		S.toast("A reward, for Gerald's safe return", "good", "coin")
		S.thank()
	elseif got == "neck" then S.line("Is he? Oh, he IS. He was only saying hello. I wondered why I felt so well.", "laugh", "jolly")
	else S.line("Please don't. They pick things up. They'll all be doing it.", "nervous") end
	S.take(jar)
end
-- Mr Brimble: takes your measurements, whether you like it or not
function L.measure(S)
	S.anim("take")
	S.wait(0.9)
	local l = S.near()
	local who = l[math.max(1, math.ceil(rng() * #l))]
	S.line(if who then `{who.DisplayName}. Seven and three-quarters, and leaning. It's a good head. It has been left out in the rain, but it's a good head.` else "Seven and three-quarters. Somebody was here a moment ago with a head of seven and three-quarters.", "think")
	if who then Economy.stat(who, "measured", 1) end
	S.boon("offer", 0.04)
	S.line("I shall tell them about you, in the shop. People like to know that a head is there.", "nod")
end
-- Fitch: plays for the queue
function L.tune(S)
	local got = S.ask("What'll it be? I take requests. I don't take them well.", { { id = "fast", text = "Something quick (clap along)" }, { id = "slow", text = "Something sad" }, { id = "quiet", text = "Do you know any silence?" } }, 8, "quiet")
	if got == "quiet" then
		S.line("I do. It's a duet. You start.", "bow")
		S.wait(1.2)
		return
	end
	if got == "fast" then -- his jig, whole, and whoever claps to it (server/Visits/jig)
		local J = require("./Visits/jig")
		local k = J.play(S.actor)
		S.wait(1.2)
		local n = J.pay(k)
		S.line(J.word(k), "bow", "jolly")
		if n > 0 then S.toast(`Half the hat: {n} coins, and a queue in a good mood`, "good", "coin") end
		return
	end
	S.anim("jigplay")
	for i = 1, if got == "fast" then 9 else 5 do -- the bells and the glass, played as a scale: he has a good ear
		S.sound("unicorn_chime", 0.55)
		Net.all("Sound", "bell_counter", S.actor.Position + V3(0, 4, 0), { vol = 0.4, pitch = ({ 1, 1.125, 1.25, 1.5, 1.334, 1.25, 1.125, 1.5, 2 })[i] * (if got == "slow" then 0.6 else 0.9) })
		if i % 3 == 0 then S.sound("murmur", 0.4) end
		S.wait(if got == "fast" then 0.24 else 0.55)
	end
	S.boon("patience", 0.22)
	S.line(if got == "fast" then "They're DANCING! That one's fallen in the puddle! Don't stop, sir, it suits you!" else "There. Nobody's in a hurry, after that one. They've all remembered somebody.", "bow", "jolly")
	S.toast("The queue has quite forgotten that it is one", "good", "heart")
end
-- Ada, the mapmaker: puts you on the map. The drawing grows with the shop
function L.map(S)
	local map = S.put("map_scroll", 0)
	S.anim("peer")
	S.sound("quill", 0.8)
	S.wait(1.5)
	S.line(({ "There. A very small lantern, and a stump. I've had to use my thinnest pen.", "A cart. I've drawn both of the good wheels.", "I've done the door ajar. It felt right.", "I had to rub out the bakery. You've got bigger than the bakery.",
		"Two floors! I've had to stick another piece of paper on.", "I'm going to need a new map. You're most of this one." })[D.stage], "nod", "proud")
	if S.visit > 1 then
		S.boon("night", 20)
		S.line("I've marked you a short way through the trees, for tonight. It'll save you a few minutes.", "point")
		S.toast("A little more time, if you go out tonight", "good", "moon")
	end
	S.take(map)
end
-- Dorcas: knows what tonight will be like
function L.weather(S)
	S.anim("lookback")
	S.sound("amb_wind", 0.4)
	S.wait(1.4)
	S.line(Util.pick(rng, { "Wind. From the north, about midnight. Take a coat, and take a second one for the first one.", "It'll be clear. Too clear. You'll be able to hear the stars, and they do go on.", "Mist, down by the water. If it says your name, you're not in.", "Dry. It's saving something up." }), "think")
	S.boon("night", 15)
end
-- Tobias: puts the time right, to the second
function L.clock(S)
	local w = S.put("hourglass", 0)
	for _ = 1, 4 do
		S.sound("clock_tick", 0.9)
		S.wait(0.5)
	end
	local got = S.ask("When I say 'now', somebody turn that over. Ready?", { { id = "now", text = "Turn it over" }, { id = "early", text = "Turn it over a bit early, to see what he does" } }, 7, "now")
	S.sound("clock_tick", 1)
	if got == "early" then S.line("That was... four tenths of a... no. No, it's fine. It's FINE. I'll think about it at home.", "nervous", "worried")
	else
		S.line("PERFECT. Oh, that was lovely. Did you feel that? The whole room sat up straight.", "laugh", "jolly")
		S.boon("patience", 0.12)
		S.thank()
	end
	S.take(w)
end
-- Mrs Lisle: lights a candle for him, and leaves it burning on your counter
function L.candle(S)
	local c = S.put("candle", 0.7)
	S.anim("work")
	S.sound("match_light", 0.8)
	S.wait(1)
	workspace:SetAttribute("Trimmed", (workspace:GetAttribute("Trimmed") or 0) + 1)
	S.line("I'll just leave him there, where he can see. You carry on. He likes to watch people work.", "nod", "warm")
	S.boon("patience", 0.1)
	table.remove(S.things, table.find(S.things, c)) -- it stays, until closing
	task.delay(150, function() S.take(c) end)
end
-- Big Sim: would somebody please look behind him
function L.behind(S)
	S.anim("lookback")
	S.sound("tree_groan", 0.35, S.actor.Position + S.actor.CFrame.LookVector * -22)
	local got = S.ask("I'm not turning round. Is there anything behind me?", { { id = "no", text = "Nothing. I'm looking right at it. It's only the road." }, { id = "light", text = "Hold the lantern up behind him" }, { id = "boo", text = "...Yes." } }, 9, "no")
	if got == "boo" then
		S.anim("hurt")
		S.sound("down", 0.8)
		S.line("I KNEW IT! I... that's a barrel. That's your barrel. That's not funny. I've gone cold right up to my hat.", "nervous", "frightened")
		return
	end
	S.anim("nod")
	S.line(if got == "light" then "Oh, that's good. That's good, that is. I can see my own shadow. He looks all right. He's a big lad." else "You're sure. You LOOKED. All right. All right. I'll have some of that light, then, if it's going.", "nod", "warm")
	S.boon("offer", 0.03)
	S.thank()
end
-- Posy: reads you a letter that may not be for you
function L.letter(S)
	S.sound("paper", 0.9)
	S.anim("peer")
	S.wait(0.6)
	S.line(Util.pick(rng, { "'My darling Rupert, I have sold the horse.' That's not you. Is it? Are you Rupert?", "'Sir, the ferret is no longer our responsibility.' Not that one either.", "'To whoever keeps the light on the road: thank you. We got home.' Oh! That's YOU! That's yours!", "'Dear Aunt, the wedding is off, the cake is on.' I'd go to that." }), "peer")
	local got = S.ask("I'm four minutes behind! Which way's quicker, the bridge or the wood?", { { id = "bridge", text = "The bridge. Take jam." }, { id = "wood", text = "The wood. Don't stop." }, { id = "sit", text = "Sit down for one minute" } }, 9, "bridge")
	if got == "sit" then
		S.anim("nod")
		S.wait(1.4)
		S.line("...Nobody's ever said that to me. Did you know that you've got STARS here?", "laugh", "warm")
		S.thank(1)
	else
		S.line("RIGHT! I'll buy my wand and I'll GO! If I'm not back, it was the other one!", "nod", "jolly")
		S.coins(2 + D.stage)
		S.toast("A tip, thrown over her shoulder", "good", "coin")
	end
end
-- Hugh: nobody move
function L.bees(S)
	Net.all("FX", "embers", S.actor.CFrame * CF(0, 5.4, 0), { n = 14, color = "#e8b04a", bees = true })
	S.sound("murmur", 0.25)
	S.line("They're. Out. Nobody. Move.", "idle", "worried")
	task.wait(0.8)
	local was, moved = {}, nil
	for _, p in S.near(14) do
		local r = Players.root(p)
		if r then was[p] = r.Position end
	end
	local t = 0
	while t < 3.2 and not moved do
		t += task.wait(0.1)
		for p, at in was do
			local r = p.Parent and Players.root(p)
			if r and (r.Position - at).Magnitude > 1.1 then moved = p end
		end
	end
	if moved then
		S.sound("hit", 0.4)
		S.line(`Oh. {moved.DisplayName}. That's. One. They only. Mean it. Kindly.`, "shake")
		S.toast(`{moved.DisplayName} has been stung, once, on the elbow`, "bad", "heart")
	else
		S.line("There. Did you. Feel that? They. Sat on you. That's. An honour.", "nod", "warm")
		S.gift("resin", 1)
		S.boon("patience", 0.1)
		S.toast("They've left you some wax. It works like resin", "good", "leaf")
		S.thank()
	end
end

function Deeds.run(id: string, o)
	local fn = L[id]
	if not fn or not o.actor or not o.actor.Parent then return false end
	local S = scene(o)
	local ok, err = pcall(fn, S)
	for _, t in S.things do if t.Parent then t:Destroy() end end
	if o.actor.Parent and o.actor:GetAttribute("Anim") ~= "walk" then Actor.anim(o.actor, "idle") end
	if not ok then warn(`[Deeds] {id}: {err}`) end
	return ok
end
return Deeds
