--!strict
-- EVERY WAND FIGHTS ITS OWN WAY (pure). Owner: hands. Jamie, 31 Dec: "heavy and a light ability for every wand".
-- The CORE decides what the light and the heavy do, the WOOD speed against weight (through WandMath.combat), the RUNE one twist, and the GRADE how forgiving it is:
-- a better made wand gathers faster, has a wider moment for the perfect release and for the parry. So the bench matters in the fight.
-- Arts.of(wand) → { light = {name, text, ...}, heavy = {...}, rune = {id, text}?, stats = WandMath.combat plus perfect, parry, cost, refill, drain }
--   light: dmg speed size poise pierce burn={dps,s} chill={k,s} chain=k focus (given back on the third beat) mend
--   heavy: the same, and burst={r,k} chain={n,k} mark=s mend=r cost
local WandMath = require("./WandMath")
local Items = require("./Items")
local Arts = {}
local function row(light: any, heavy: any) return { light = light, heavy = heavy } end
local L: { [string]: any } = {
	none = row({ name = "Spit", text = "A small hot spark. It is a stick." }, { name = "Splinters", text = "Bursts where it lands.", burst = { r = 5, k = 0.4 } }),
	feather = row({ name = "Quill", text = "Thin and quick, straight as a look.", dmg = 0.92, speed = 1.3, size = 0.7 }, { name = "The owl stoops", text = "Goes through everybody in its way.", pierce = 5, speed = 1.35, dmg = 1.05 }),
	whisker = row({ name = "Shove", text = "Slow, and it pushes.", dmg = 0.95, speed = 0.82, size = 1.3, poise = 2 }, { name = "Fist on the bridge", text = "The ground jumps: everybody near staggers.", burst = { r = 9, k = 0.35 }, poise = 3.2, speed = 0.85 }),
	whisker_given = row({ name = "Pebble", text = "A friendly knock on the head.", poise = 1.6, size = 1.1 }, { name = "The toll", text = "Knocks down all it reaches, and pays you focus for each.", burst = { r = 7, k = 0.35 }, poise = 2.4, toll = 0.08 }),
	unicorn_given = row({ name = "Clean bolt", text = "Every third one mends you a little.", dmg = 0.92, speed = 1.1, mend = 3 }, { name = "Mercy", text = "Hurts one, and heals every friend near you.", dmg = 0.8, mend = 20, near = 26 }),
	unicorn_taken = row({ name = "Bitter bolt", text = "It remembers being cut.", dmg = 1.18 }, { name = "What was cut", text = "The hardest single blow there is. It costs more.", dmg = 1.6, cost = 0.46, poise = 1.4 }),
	serpent = row({ name = "Rill", text = "Cold water: whoever it touches slows.", chill = { 0.72, 1.6 }, speed = 0.95 }, { name = "Undertow", text = "Drags at everybody round the place it lands.", burst = { r = 9, k = 0.3 }, chill = { 0.4, 4 } }),
	phoenix = row({ name = "Ember dart", text = "Goes on burning for a moment.", dmg = 0.85, burn = { 2.4, 2 } }, { name = "Wave of fire", text = "A ring of fire that burns on.", dmg = 0.85, burst = { r = 8, k = 0.45 }, burn = { 5, 4 } }),
	dragon_cinder = row({ name = "Slag", text = "Heavy, slow and glowing.", dmg = 1.3, speed = 0.75, size = 1.4, poise = 1.5 }, { name = "The furnace door", text = "It opens. Everything near is thrown down.", dmg = 1.15, burst = { r = 11, k = 0.55 }, poise = 2.6, burn = { 4, 2.5 }, cost = 0.44 }),
	dragon_tempest = row({ name = "Fork", text = "Jumps to one more, standing near.", dmg = 0.88, speed = 1.35, chain = { 1, 0.45, 13 } }, { name = "Nine strikes", text = "Lightning from one to the next to the next.", speed = 1.5, chain = { 5, 0.65, 17 }, poise = 1.4 }),
	dragon_pale = row({ name = "Pale needle", text = "Bites deepest where it is weak.", dmg = 0.95, speed = 1.5, size = 0.65, crit = 1.3 }, { name = "The blind eye", text = "Marks it: for six seconds everything hurts it more.", dmg = 1.05, mark = 6, speed = 1.4 }),
}
L.dragon_cinder_given = row({ name = "Hearth coal", text = "Heavy and warm.", dmg = 1.2, speed = 0.85, size = 1.3, burn = { 2, 2 } }, { name = "She lends her breath", text = "Fire for them, and warmth for your friends.", dmg = 1.05, burst = { r = 11, k = 0.5 }, burn = { 5, 3 }, mend = 10, near = 26, poise = 2 })
L.dragon_tempest_given = row({ name = "Lucky fork", text = "Jumps to one more, and gives focus back on the third.", speed = 1.35, chain = { 1, 0.5, 14 }, focus = 0.05 }, { name = "Next Thursday's weather", text = "Lightning through all of them.", speed = 1.5, chain = { 6, 0.65, 19 } })
L.dragon_pale_given = row({ name = "Touch", text = "Finds the weak place, gently.", speed = 1.45, size = 0.7, crit = 1.3, mend = 2 }, { name = "She shows you where", text = "Marks it for eight seconds, for everybody.", mark = 8, speed = 1.4, mend = 8, near = 20 })
Arts.cores = L
-- THE KINDS (Items.patterns; talk/12_WANDS.md, owner: wands): a kind with a row here fights its own way, whatever its core; the core gives colour, sound and numbers. No row = by its core, as above.
--   stats = { rate, charge, cost } times what the wood and the grade give
--   light, heavy: as above, and  lob = studs/s/s it falls (flies in an arc, over things)   pool = { r, dps, s } fire left where it lands   sound = true: nothing to see, goes through guards and wards
--     reach = studs, then it is gone   fan = { r, cos, push? }: no bolt at all, everybody in front of you
--     under = true: rolls along the ground, under guards and wards, as far as the first step   root = s the caster stands still   spent = s in which his lights are weaker (x SPENT)
--     sign = true: three lights on one foe in a row sign him   collect = × what the heavy does to one who has signed
--     pool.kind = "root": slows (× slow) and holds, after wait s; "mine": waits for a foot that moves, then bursts once (dps = × of a light of this wand)
--     notch, turn = × : light, block, heavy in this order opens any guard; out of order it jams   tie = { k, s }: his feet, in the ring too
--     volley = { n, wide = degrees | cross = studs, apart = studs (they swing out so far, and meet) }: n bolts in one press, each with this dmg   curl = studs/s/s it bends to the left   round = true: no guard stops it   hook = s he lies on the ground; in the ring he is pulled to you
--   soft = × what its bearer takes
--   ward = { name, text, riposte = × of each blow it stops goes back, notch = true (see turn), change = breath back for each blow it stops, spare = s: once in so long it does not break, ricochet = studs: a parry goes into the one beside him, catch = s longer off his feet, dazzle = s he is lit who hits it,
--     clause = true: who hits it signs, dust = { k, s }: who hits it is slowed, parry ×, drain ×, soak ×, out = s without fire after it, scream = studs: a parry staggers all of them, clear = studs: a parry sweeps every bolt out of the air,
--     plant = { r, s, soak ×, cost }: it stands in the ground where you put it, and shields whoever is behind it }
local K: { [string]: any } = {
	candle = { stats = { rate = 0.95 }, light = { name = "Drip", text = "Leaves a small flame where it lands.", dmg = 0.93, speed = 1, pool = { r = 3, dps = 4, s = 3 } },
		heavy = { name = "Knocked over", text = "A puddle of fire. Nobody likes to stand in it.", dmg = 0.86, speed = 0.95, burst = { r = 6, k = 0.35 }, pool = { r = 6, dps = 6, s = 5 } },
		ward = { name = "Cupped hand", text = "Cheap to hold. It puts the candle out.", drain = 0.65, soak = 0.9, out = 3 } },
	spoon = { stats = { rate = 0.72 }, light = { name = "Dollop", text = "Over the top of everything, and heavy when it lands.", dmg = 1.75, speed = 0.64, size = 1.5, poise = 1.7, lob = 44 },
		heavy = { name = "The whole pot", text = "Lands on all of them, and sticks.", dmg = 1.15, speed = 0.6, size = 1.8, lob = 40, burst = { r = 9, k = 0.6 }, chill = { 0.6, 3 }, poise = 1.5 },
		ward = { name = "The lid", text = "The thickest block on the road. It will not be hurried.", parry = 0.7, soak = 1.45 } },
	whistle = { stats = { rate = 1.2, charge = 0.85 }, light = { name = "Peep", text = "You cannot see it. No guard stops it.", dmg = 0.76, speed = 1.9, size = 0.4, sound = true },
		heavy = { name = "The long note", text = "Goes through all of them, and they hold their ears.", dmg = 0.68, speed = 1.5, sound = true, pierce = 8, poise = 3.4, cost = 0.4 },
		ward = { name = "Shrill", text = "Thin. But catch a blow in time and everybody near staggers.", soak = 0.6, parry = 1.15, scream = 13 } },
	peg = { stats = { rate = 0.85, charge = 1.1 }, light = { name = "Knock", text = "Short, blunt and honest.", dmg = 1.12, speed = 0.85, size = 1.2, poise = 1.6, reach = 48 },
		heavy = { name = "Driven home", text = "Nails his feet to the ground.", dmg = 1.15, speed = 0.9, size = 1.4, poise = 2.6, chill = { 0.15, 2.2 }, reach = 60 },
		ward = { name = "Hammered in", text = "It stands by itself. You are free behind it, and so are your friends.", plant = { r = 3.4, s = 12, soak = 1.1, cost = 0.34 } } },
	broom = { stats = { rate = 0.95 }, light = { name = "Sweep", text = "Everybody in front of you, a little.", dmg = 1, fan = { r = 14, cos = 0.5 }, pierce = 9 },
		heavy = { name = "Out of the door", text = "All of them, and backwards.", dmg = 0.85, fan = { r = 19, cos = 0.25, push = 30 }, pierce = 12, poise = 2.6 },
		ward = { name = "A cloud of dust", text = "In time, it sweeps every bolt out of the air.", drain = 1.1, clear = 16 } },
	twig = { light = { name = "Flick", text = "A spit of bark and bad temper.", dmg = 1.24, speed = 1.15, reach = 62 },
		heavy = { name = "The end of it", text = "Snaps off its own end and throws it. Then there is less of it.", dmg = 1.45, speed = 1.1, size = 1.1, poise = 1.5, spent = 4 },
		ward = { name = "Held up and hoped", text = "It breaks easily. Catch the blow early and it works anyway.", parry = 1.25, soak = 0.6 } },
	butter = { stats = { rate = 1.75, charge = 0.75 }, light = { name = "Spread", text = "Close, quick, and again.", dmg = 0.69, fan = { r = 10, cos = 0.55 }, pierce = 3 },
		heavy = { name = "To the bone", text = "One deep cut for whoever is right in front of you.", dmg = 1.3, fan = { r = 11, cos = 0.8 }, poise = 1.6 },
		ward = { name = "The flat of it", text = "Turned sideways, for a moment.", parry = 1.25, soak = 0.85 } },
	chair = { stats = { rate = 0.6, charge = 0.95 }, light = { name = "Thump", text = "One blow in the time of two. They feel both.", dmg = 2.75, fan = { r = 14, cos = 0.6 }, pierce = 2, poise = 2.6, root = 0.4 },
		heavy = { name = "The whole chair", text = "All the way round. Everybody sits down.", dmg = 1.4, fan = { r = 15, cos = -1, push = 18 }, pierce = 12, poise = 4, root = 0.7 },
		ward = { name = "Behind the furniture", text = "Solid oak. Not quick.", soak = 1.9, parry = 0.65, drain = 0.9 } },
	quill = { stats = { rate = 1.15 }, light = { name = "Initial here", text = "Three on the same one, and he has signed.", dmg = 0.78, speed = 1.25, size = 0.6, sign = true },
		heavy = { name = "Signed in full", text = "Twice as hard on somebody who has signed.", dmg = 0.78, speed = 1.35, size = 0.8, collect = 2.1 },
		ward = { name = "Small print", text = "Whoever hits it has put his name to something.", soak = 0.85, clause = true } },
	rolling = { stats = { rate = 0.9 }, light = { name = "Roll", text = "Along the ground, and under any guard.", dmg = 0.9, speed = 0.75, size = 1.3, under = true, poise = 1.4 },
		heavy = { name = "Flat as a biscuit", text = "Rolls on over all of them.", dmg = 0.85, speed = 0.7, size = 2, under = true, pierce = 6, poise = 3, cost = 0.38 },
		ward = { name = "A handful of flour", text = "Whoever hits it cannot see where he is going.", drain = 1.1, dust = { 0.45, 2.5 } } },
	penny = { stats = { rate = 0.95 }, light = { name = "Three for a penny", text = "Three small ones, every time.", dmg = 0.475, speed = 1.1, size = 0.5, volley = { n = 3, wide = 1.7 } },
		heavy = { name = "All my change", text = "Seven of them, at once, more or less forwards.", dmg = 0.3, speed = 1, size = 0.6, volley = { n = 7, wide = 3.4 } },
		ward = { name = "Nine thin rings", text = "Every blow it stops gives you a little breath back.", soak = 0.9, change = 0.05 } },
	twins = { stats = { rate = 0.9 }, light = { name = "Both of them", text = "They leave apart, meet at twenty paces, and part again.", dmg = 0.96, speed = 1.1, size = 0.7, volley = { n = 2, cross = 20, apart = 3.4 } },
		heavy = { name = "Hand in hand", text = "Two heavies. Stand where they meet.", dmg = 0.86, speed = 1.05, size = 0.8, volley = { n = 2, cross = 20, apart = 3.4 }, poise = 1.5 },
		ward = { name = "One behind the other", text = "When the first one breaks, there is a second.", spare = 12 } },
	left = { light = { name = "Round the corner", text = "Everything bends to the left.", dmg = 0.81, speed = 0.95, curl = 26 },
		heavy = { name = "The long way round", text = "Round trees, round shields, and into his ear.", dmg = 0.7, speed = 0.9, curl = 42, size = 1.2, poise = 1.6, round = true },
		ward = { name = "Backhand", text = "Caught in time, the blow goes into whoever stands beside him.", ricochet = 20 } },
	crook = { light = { name = "Peck", text = "As geese do: low, quick, and personal.", dmg = 0.82, speed = 1.15, size = 0.8 },
		heavy = { name = "Come here, you", text = "Has him by the ankle. He goes down, and comes along.", dmg = 0.76, speed = 1.2, hook = 1.3, poise = 1.5 },
		ward = { name = "By the scruff", text = "Catch him in time, and he is right in front of you, off his feet.", catch = 0.6 } },
	lamp = { light = { name = "Taper", text = "Leaves a little light on him. Everybody hits what they can see.", dmg = 0.96, speed = 1.15, size = 0.7, mark = 2.5 },
		heavy = { name = "Lit from head to foot", text = "All of them near, for a good while.", dmg = 0.98, speed = 1.1, burst = { r = 9, k = 0.45 }, mark = 8 },
		ward = { name = "Held up in his face", text = "Whoever hits it is lit, and sees spots.", dazzle = 3, drain = 0.9 }, soft = 1.08 },
	key = { light = { name = "Notch", text = "The first of three. Then block. Then the heavy.", dmg = 0.88, speed = 1.1, size = 0.8, notch = true },
		heavy = { name = "Turned", text = "Light, block, heavy, in that order: no guard holds, and he lies open. In any other order it jams.", dmg = 0.95, speed = 1.15, turn = 1.55 },
		ward = { name = "The wards of the lock", text = "The second of three.", notch = true } },
	knot = { stats = { rate = 0.95 }, light = { name = "Loop", text = "Catches at his ankles.", dmg = 0.92, speed = 1, chill = { 0.75, 1.2 } },
		heavy = { name = "Tied to the spot", text = "He can fight. He cannot go anywhere.", dmg = 0.95, speed = 1.05, tie = { 0.06, 2.6 }, poise = 1.5 },
		ward = { name = "A tangle", text = "Whoever hits it gets his feet caught.", soak = 1.05, dust = { 0.15, 1 } } },
	hinge = { light = { name = "Snap", text = "Short and dry.", dmg = 1.08, speed = 1.15, size = 0.8 },
		heavy = { name = "Slammed", text = "Both halves at once, on everybody near.", dmg = 1.05, speed = 1.15, burst = { r = 7, k = 0.5 }, poise = 2 },
		ward = { name = "It swings shut", text = "Every blow it stops comes back. It stops only half of each.", soak = 0.55, riposte = 0.7 } },
	fern = { stats = { rate = 0.95 }, light = { name = "Runner", text = "Roots come up where it lands, a moment later.", dmg = 0.94, speed = 1, pool = { kind = "root", r = 3.4, dps = 2.5, s = 3.5, wait = 0.6, slow = 0.45 } },
		heavy = { name = "The whole bed", text = "A floor of roots. Nobody runs across it.", dmg = 0.8, speed = 0.95, burst = { r = 6, k = 0.3 }, pool = { kind = "root", r = 7.5, dps = 3.5, s = 6, wait = 0.6, slow = 0.35 } },
		ward = { name = "Behind the bracken", text = "Soft, and it grows back quickly.", soak = 0.9, drain = 0.55 } },
	acorn = { stats = { rate = 0.9 }, light = { name = "Planted", text = "Waits where it falls, for the next foot.", dmg = 0.6, speed = 0.95, pool = { kind = "mine", r = 3.2, dps = 1.05, s = 14, wait = 0.5 } },
		heavy = { name = "A handful", text = "One big one. Everybody near it goes up with him.", dmg = 0.75, speed = 0.9, size = 1.5, burst = { r = 6, k = 0.4 }, pool = { kind = "mine", r = 5, dps = 2.2, s = 20, wait = 0.5 } },
		ward = { name = "In its cup", text = "Small, round and hard to crack.", soak = 1.25, parry = 0.9 } },
}
Arts.kinds = K
local RUNE: { [string]: any } = {
	mending = { text = "A perfect release mends you.", perfectMend = 8 }, spark = { text = "Gathers faster.", charge = 0.85 }, needle = { text = "The heavy goes through one more.", pierce = 1 },
	clover = { text = "The third beat gives focus back.", focus = 0.07 }, leaf = { text = "Focus comes back faster.", refill = 1.3 }, grin = { text = "What staggers, staggers longer.", stun = 0.6 },
	moon = { text = "Blocking costs less.", drain = 0.75 }, crown = { text = "A longer moment for the perfect release.", perfect = 0.07 },
}
Arts.runes = RUNE
local DEFAULT = { dmg = 9, rate = 2.4, speed = 95, color = "#ffd58a", ward = 55, charge = 0.9 }
local FILL = { dmg = 1, speed = 1, size = 1, poise = 1, pierce = 1 }
local cache: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function full(t: any, r: any): any
	local o = table.clone(t)
	for k, v in FILL do if o[k] == nil then o[k] = v end end
	o.pierce += r.pierce or 0
	return o
end
local BARE = {} -- nothing in the hand: worked out once too, this is asked several times a frame
function Arts.of(wand: any): any
	if cache[wand or BARE] then return cache[wand or BARE] end
	local st: any = table.clone(DEFAULT)
	if wand then
		local ok, c = pcall(WandMath.combat, wand)
		if ok then for k, v in c do st[k] = v end end
	end
	st.dmg, st.rate, st.speed = math.clamp(st.dmg, 4, 40), math.clamp(st.rate, 0.8, 6), math.clamp(st.speed, 50, 220)
	st.ward, st.charge = math.clamp(st.ward, 20, 160), math.clamp(st.charge, 0.35, 2)
	local g = math.clamp((wand and wand.grade or 30) / 100, 0, 1)
	local rune = wand and RUNE[wand.rune] or {}
	local kind = wand and wand.pattern and K[wand.pattern]
	local a = kind or L[wand and wand.core or "none"] or L.none
	local ward = a.ward or {}
	for k, v in a.stats or {} do st[k] *= v end
	st.rate = math.clamp(st.rate, 0.8, 6)
	st.charge = math.clamp(st.charge * (rune.charge or 1), 0.35, 2)
	st.perfect = 0.13 + 0.1 * g + (rune.perfect or 0) -- seconds after the flash in which a release is perfect
	st.parry = 0.2 + 0.07 * g -- seconds after the ward goes up
	st.parry *= ward.parry or 1
	st.ward = math.clamp(st.ward * (ward.soak or 1), 20, 190)
	st.cost = a.heavy.cost or 0.34 -- of the focus bar
	st.refill, st.drain, st.stun, st.perfectMend, st.beatFocus = rune.refill or 1, (rune.drain or 1) * (ward.drain or 1), rune.stun or 0, rune.perfectMend or 0, (rune.focus or 0) + (a.light.focus or 0)
	local core = Items.materials[wand and wand.core or "none"]
	local out = { light = full(a.light, {}), heavy = full(a.heavy, rune), ward = ward, soft = a.soft or 1, kind = if kind then wand.pattern else nil, rune = if rune.text then { id = wand.rune, text = rune.text } else nil, stats = st, grade = wand and wand.grade or 30, core = wand and wand.core or "none", element = core and core.of or wand and wand.core or "none" }
	cache[wand or BARE] = out
	return out
end
-- what pulls at a spell in the air: down (lob), to the left (curl), or nil when it flies straight. ring = Arts.RING where spells are slow: the same curve, only slower
function Arts.bend(how: any, dir: Vector3, ring: number): Vector3?
	if not how.lob and not how.curl then return nil end
	local left = Vector3.new(dir.Z, 0, -dir.X)
	return (Vector3.new(0, -(how.lob or 0), 0) + (if left.Magnitude > 0.01 then left.Unit * (how.curl or 0) else Vector3.new(0, 0, 0))) * (ring * ring)
end
-- THE RHYTHM. A light falls in time when the button goes down just as the wand is ready again: from EARLY before to LATE after. Three in time: the third is the big one
Arts.SPENT = 0.7
Arts.RINGFIRE, Arts.RINGPLANT = 0.6, 0.14 -- there a blow is small and there is one foe: fire on the ground bites a little more, a planted block holds a little less
Arts.RING = 0.42 -- how fast a spell flies in the ring of the Guild Hall, beside the night: at sixteen paces one must be able to see it coming, and raise a ward or step aside
Arts.EARLY, Arts.LATE, Arts.THIRD = 0.07, 0.19, 1.7
function Arts.inTime(gap: number, rate: number, slack: number?): boolean
	local s = slack or 0
	return gap >= 1 / rate - Arts.EARLY - s and gap <= 1 / rate + Arts.LATE + s
end
return Arts
