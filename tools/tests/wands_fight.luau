--!nocheck
-- lune run tools/tests/wands_fight : the new things a wand can do (WandArts.kinds), on the real server/Combat: fire on the ground, an arc over a wall, sound through a guard, a sweep, a block that stands by itself. And what cheats get: nothing. Owner: wands.
local WANDS, Mock = {}, require("./mock")
local bad, n = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
local w = Mock.new({ seed = 3, quiet = true })
w.boot()
local p = w.join("Ada", 1)
local q = w.join("Bo", 2)
w.run(3)
local Combat, State, Players, Actor = w.require("src/server/Combat.luau"), w.require("src/server/State.luau"), w.require("src/server/Players.luau"), w.require("src/shared/Actor.luau")
local WandMath, Arts, Economy, Items = w.require("src/shared/WandMath.luau"), w.require("src/shared/WandArts.luau"), w.require("src/server/Economy.luau"), w.require("src/shared/Items.luau")
local V3, CF = w.env.Vector3.new, w.env.CFrame.new
local S = { carve = 0.7, core = 0.7, bind = 0.7, flick = 0.7 }
for _, k in { "candle", "spoon", "whistle", "peg", "broom", "twig", "butter", "chair", "quill", "rolling", "penny", "twins", "left", "crook", "lamp", "key", "knot", "hinge", "fern", "acorn" } do
	local h = Items.pattern[k].home
	State.data.wands[k] = WandMath.make({ id = k, wood = h.wood, core = h.core, rune = "none", pattern = k, scores = S, roll = 0.4 })
end
local cues = {}
w.on(p, function(name, kind, d) if name == "MissionCue" then cues[kind] = (cues[kind] or 0) + 1 cues["last_" .. kind] = d end end)
Combat.init()
Combat.setActive(true)
local root = Players.root(p)
local function at(x, z) return root.Position + V3(x, 0, -z) end
local function foe(x, z, o) -- straight ahead is -Z
	local a = Actor.spawn("customer", CF(at(x, z) - V3(0, 3, 0)), {})
	o = o or {}
	o.hp = o.hp or 400
	return Combat.enemy(a, o)
end
local function hold(k) Players.equip(p, k) ok(Combat.arts(p).kind == k, k .. " is in the hand") Combat.shooter(p).guard = 1 end
local seq = 0
local function cast(dir, charge, perfect) seq += 1 w.run(1.6) Combat.shooter(p).guard = 1 w.send(p, "Cast", { origin = root.Position, dir = dir.Unit, charge = charge or 0, seq = seq, beat = 1, perfect = perfect == true }) return seq end
local function hit(id, e, o) local d = { seq = id, id = e.id, at = e:center() } for k, v in o or {} do d[k] = v end w.send(p, "MissionInput", "hit", d) w.run(0.02) end
local function gone(e) return e.max - e.hp end
local AHEAD = V3(0, 0, -1)
-- CANDLE: it burns on where it fell, and only there; a block puts it out
do
	hold("candle")
	local e, far = foe(0, 20), foe(9, 20)
	local id = cast(e:center() - root.Position)
	w.run(20 / (Combat.stats(p).speed))
	hit(id, e)
	local one = gone(e)
	ok(one > 3 and (cues.pool or 0) == 1, "a drip lands and leaves a flame")
	w.run(2.4)
	ok(gone(e) > one + 3 and gone(far) == 0, `it burns whoever stands in it ({gone(e) - one}), nobody else`)
	w.run(2) local done = gone(e) w.run(2) ok(gone(e) == done, "and goes out")
	w.send(p, "Ward", true) w.run(0.3) w.send(p, "Ward", false) w.run(0.1)
	ok((p:GetAttribute("Snuffed") or 0) > 0, "the hand puts it out")
	Combat.shooter(p).next = 0
	seq += 1
	w.send(p, "Cast", { origin = root.Position, dir = (e:center() - root.Position).Unit, charge = 0, seq = seq, beat = 1 })
	w.run(20 / Combat.stats(p).speed) hit(seq, e)
	ok(gone(e) > done and cues.pool == 1, "for three seconds it only hits")
	w.run(3)
	id = cast(V3(0, -0.15, -1)) w.run(0.25)
	w.send(p, "MissionInput", "hit", { seq = id, at = root.Position + V3(0, -0.15, -1).Unit * 20, land = true }) w.run(0.05)
	ok(cues.pool == 2, "it spills where it lands, foe or no foe")
	for _ = 1, 9 do local i = cast(V3(0, -0.15, -1)) w.run(0.25) w.send(p, "MissionInput", "hit", { seq = i, at = root.Position + V3(0, -0.15, -1).Unit * 20, land = true }) end
	Combat.clear()
end
-- SPOON: an arc
do
	hold("spoon")
	local e = foe(0, 26)
	local st, L = Combat.stats(p), Combat.arts(p).light
	local v, g = st.speed * L.speed, L.lob
	local to = e:center() - root.Position
	local x, y = (to * V3(1, 0, 1)).Magnitude, to.Y
	local a = math.atan((v * v - math.sqrt(v ^ 4 - g * (g * x * x + 2 * y * v * v))) / (g * x))
	local dir = V3(0, math.sin(a), -math.cos(a))
	local id = cast(dir)
	w.run(x / (v * math.cos(a)))
	hit(id, e)
	ok(gone(e) > 8, `a dollop comes down where it was aimed ({gone(e)})`)
	local was = gone(e)
	id = cast(to) w.run(x / v) hit(id, e)
	ok(gone(e) == was, "thrown straight it falls short, whatever the client says")
	Combat.clear()
end
-- WHISTLE: through a guard
do
	hold("whistle")
	local e = foe(0, 20)
	e:guard(20)
	local id = cast(e:center() - root.Position) w.run(0.1) hit(id, e)
	ok(gone(e) > 2 and e:guarding(), "a peep goes through a guard and leaves it standing")
	hold("candle")
	local was = gone(e)
	id = cast(e:center() - root.Position) w.run(0.2) hit(id, e)
	ok(gone(e) == was, "a drip does not")
	hold("whistle")
	local near = foe(6, 6)
	w.run(1) w.send(p, "Ward", true) w.run(0.05)
	local r = Combat.hurt(p, 20, e:center(), { source = e })
	ok(r == "parry" and e:stunned() and near:stunned(), "a shrill in time: everybody near staggers")
	w.send(p, "Ward", false)
	Combat.clear()
end
-- BESOM: everybody in front, nobody behind
do
	hold("broom")
	local a, b, c, d = foe(-4, 8), foe(4, 8), foe(0, -8), foe(0, 30)
	local id = cast(AHEAD) w.run(0.1)
	for _, e in { a, b, c, d } do hit(id, e) end
	ok(gone(a) > 2 and gone(a) == gone(b), "one stroke, two of them")
	ok(gone(c) == 0 and gone(d) < gone(a) * 0.3, "not behind, and not so soon out there")
	local was = gone(a) hit(id, a) ok(gone(a) == was, "once each")
	w.run(2)
	local far = Combat.bolt({ from = at(0, 30), to = at(20, 10), speed = 1, dmg = 5 })
	local close = Combat.bolt({ from = at(0, 9), to = at(20, 9), speed = 1, dmg = 5 })
	w.send(p, "Ward", true) w.run(0.05)
	local ended = cues.eboltEnd or 0
	ok(Combat.hurt(p, 20, at(0, 9), { source = a }) == "parry", "in time") w.run(0.05)
	ok((cues.eboltEnd or 0) == ended + 1, "and the bolts that were near are swept away, not the far one")
	w.send(p, "Ward", false)
	Combat.clear()
end
-- ROUND TWO
do
	hold("twig")
	local e = foe(0, 20)
	local function light() local was = gone(e) local id = cast(e:center() - root.Position) w.run(0.22) hit(id, e) return gone(e) - was end
	local full = light()
	local id = cast(e:center() - root.Position, 1) w.run(0.2) hit(id, e)
	local after = light()
	ok(full > 3 and math.abs(after / full - Arts.SPENT) < 0.02, `the twig has thrown its end: {after} instead of {full}`)
	w.run(4) ok(math.abs(light() - full) < 0.05, "and it grows back")
	Combat.clear()
	hold("quill")
	local a, b = foe(0, 20), foe(6, 20)
	local function one(e, charge) local was = gone(e) local i = cast(e:center() - root.Position, charge) w.run(0.2) hit(i, e) return gone(e) - was end
	local plain = one(a, 1)
	one(a) one(a) one(a)
	ok(cues.signed == 3 and cues.last_signed.n == 3, "three lights and he has signed")
	local paid = one(a, 1)
	ok(math.abs(paid / plain - 2.1) < 0.03, `the heavy collects: {paid} instead of {plain}`)
	one(a) one(a) one(b) ok(cues.last_signed.n == 1, "another foe, another paper")
	w.run(2) w.send(p, "Ward", true) w.run(0.6) Combat.hurt(p, 8, b:center(), { source = b }) w.run(0.05) ok(cues.last_signed.n == 2, "who hits the small print signs it") w.send(p, "Ward", false)
	Combat.clear()
	hold("rolling")
	local g = foe(0, 18)
	g:guard(30)
	local feet = root.Position - V3(0, 2.1, 0)
	seq += 1 w.run(1.6) w.send(p, "Cast", { origin = feet, dir = AHEAD, charge = 0, seq = seq, beat = 1 }) w.run(18 / (Combat.stats(p).speed * 0.75))
	w.send(p, "MissionInput", "hit", { seq = seq, id = g.id, at = V3(g:center().X, feet.Y, g:center().Z) }) w.run(0.05)
	ok(gone(g) > 3, "it rolls under a guard")
	w.run(2) w.send(p, "Ward", true) w.run(0.6) Combat.hurt(p, 8, g:center(), { source = g }) ok(g:pace() < 0.5, "flour in his eyes: he slows") w.send(p, "Ward", false)
	Combat.clear()
	hold("chair")
	local f, back = foe(0, 9), foe(0, -9)
	local i = cast(AHEAD, 1) w.run(0.1) hit(i, f) hit(i, back)
	ok(gone(f) > 5 and gone(back) > 5, "the whole chair goes all the way round")
	hold("butter") local was = gone(back) i = cast(AHEAD) w.run(0.1) hit(i, back) ok(gone(back) == was, "a knife does not")
	Combat.clear()
end
-- a light in the trees can be hit with anything one holds: nobody is stuck with a butter-knife before five lanterns
for _, k in { "butter", "chair", "broom", "rolling", "twig", "peg", "spoon", "left" } do
	hold(k)
	local got = false
	local l = foe(0, 75, { hp = 1, thing = true, radius = 2, height = 3, onHit = function() got = true end })
	local L, st = Combat.arts(p).light, Combat.stats(p)
	local to = l:center() - root.Position
	local v, d = st.speed * L.speed, to.Unit
	for _ = 1, 6 do local b = Arts.bend(L, d, 1) if b then local e = to.Magnitude / v d = (to - b * (e * e / 2)).Unit end end
	local id = cast(d) w.run(75 / v) hit(id, l)
	ok(got, k .. " cannot put out a light at 75 studs")
	Combat.clear()
end
-- ROUND THREE
do
	hold("penny")
	local e, f = foe(0, 20), foe(0, 34)
	local id = cast(e:center() - root.Position) w.run(0.22)
	hit(id, e) local one = gone(e) hit(id, e) hit(id, e) local three = gone(e) hit(id, e)
	ok(one > 1 and math.abs(three - 3 * one) < 0.1 and gone(e) == three, `three for a penny, and not four ({one}, {gone(e)})`)
	w.run(2) w.send(p, "Ward", true) w.run(0.6) local g = Combat.shooter(p).guard Combat.hurt(p, 1, e:center(), { source = e }) ok(Combat.shooter(p).guard > g, "a small blow stopped gives breath back") w.send(p, "Ward", false)
	Combat.clear()
	hold("left")
	local b = foe(0, 30)
	local L, st = Combat.arts(p).light, Combat.stats(p)
	local v = st.speed * L.speed
	local eta = 30 / v
	id = cast(b:center() - root.Position) w.run(eta) hit(id, b) local straight = gone(b)
	local aim = b:center() + V3(1, 0, 0) * (L.curl * eta * eta / 2) - root.Position
	id = cast(aim) w.run(eta) hit(id, b)
	ok(gone(b) > straight, "aimed to the right of him, it bends into him")
	local beside = foe(8, 30)
	w.run(2) w.send(p, "Ward", true) w.run(0.05)
	ok(Combat.hurt(p, 20, b:center(), { source = b }) == "parry" and gone(beside) > 15, "a backhand goes into the one beside him") w.send(p, "Ward", false)
	Combat.clear()
	hold("twins")
	w.run(2) Combat.shooter(p).guard = 0.2 w.send(p, "Ward", true) w.run(0.6) Combat.shooter(p).guard = 0.1
	ok(Combat.hurt(p, 60, at(0, 20), {}) == "ward" and Combat.warding(p), "the first breaks, the second stands")
	w.run(1) Combat.shooter(p).guard = 0.1 ok(Combat.hurt(p, 60, at(0, 20), {}) ~= "ward" and not Combat.warding(p), "there is no third")
	w.run(3)
	hold("crook")
	local c = foe(0, 20)
	id = cast(c:center() - root.Position, 1) w.run(0.2) hit(id, c) ok(c:stunned() and gone(c) > 5, "he has him by the ankle")
	Combat.clear()
	hold("lamp")
	local d = foe(0, 20)
	id = cast(d:center() - root.Position) w.run(0.2) hit(id, d) local dull = gone(d) ok((d.part:GetAttribute("MarkUntil") or 0) > 0, "there is a light on him")
	id = cast(d:center() - root.Position) w.run(0.2) hit(id, d) ok(math.abs((gone(d) - dull) / dull - 1.35) < 0.02, "and everybody hits him harder")
	Combat.clear()
end
-- ROUND FOUR
do
	hold("key")
	local e = foe(0, 20)
	local function blow(charge) local was = gone(e) local i = cast(e:center() - root.Position, charge) w.run(0.2) hit(i, e) return gone(e) - was end
	local jam = blow(1)
	blow() w.send(p, "Ward", true) w.run(0.5) w.send(p, "Ward", false) w.run(0.1)
	ok(cues.last_signed.n == 2, "light, block")
	e:guard(20)
	local open = blow(1)
	ok(math.abs(open / jam - 1.35 * 1.55 / 0.8) < 0.05 and e:stunned() and not e:guarding(), `heavy: it turns, whatever his guard ({open} against {jam})`)
	w.run(3) blow() local again = blow(1) ok(math.abs(again - jam) < 0.1, "light, heavy: it jams")
	Combat.clear()
	hold("knot")
	local k = foe(0, 20) local i = cast(k:center() - root.Position, 1) w.run(0.2) hit(i, k) ok(k:pace() < 0.1, "tied to the spot") w.run(4) ok(k:pace() == 1, "and loose again")
	Combat.clear()
	hold("hinge")
	local h = foe(0, 12)
	w.run(2) w.send(p, "Ward", true) w.run(0.6) Combat.hurt(p, 20, h:center(), { source = h }) ok(math.abs(gone(h) - 14) < 0.1, `it swings shut on him ({gone(h)})`) w.send(p, "Ward", false)
	Combat.clear()
	hold("fern")
	local f = foe(0, 20) i = cast(f:center() - root.Position) w.run(0.25) hit(i, f) local was = gone(f) w.run(0.3) ok(f:pace() == 1 and gone(f) == was, "roots take a moment") w.run(0.7) ok(f:pace() < 0.5 and gone(f) > was, "then they have him")
	Combat.clear() w.run(5)
	hold("acorn")
	local a = foe(0, 20) i = cast(a:center() - root.Position) w.run(0.25) hit(i, a) was = gone(a) w.run(3) ok(gone(a) == was, "who stands still has nothing to fear from an acorn")
	for _ = 1, 8 do a.part.CFrame = a.part.CFrame * CF(0.25, 0, 0) w.run(0.05) end
	w.run(0.2) ok(gone(a) > was + 5 and cues.last_poolEnd.burst, "one step, and it goes off")
	Combat.clear()
end
-- PEG: it stands by itself
do
	hold("peg")
	w.send(p, "MissionInput", "look", { d = AHEAD, f = 70 })
	w.run(1)
	w.send(p, "Ward", true) w.run(0.5)
	ok(cues.plant == 1 and not Combat.warding(p), "hammered in, and both hands free")
	local front, back = at(0, 20), at(0, -20)
	ok(Combat.hurt(p, 10, front, {}) == "ward", "from the front it holds")
	local hp = Players.info(p).hp
	w.run(1) hp = Players.info(p).hp local how = Combat.hurt(p, 10, back, {}) ok(how == "hit" and Players.info(p).hp < hp, "from behind it does not")
	w.run(1) ok(Combat.hurt(p, 10, front, { noward = true }) == "hit", "what cannot be blocked is not blocked")
	local r2 = Players.root(q)
	r2.CFrame = CF(at(1, -2))
	w.run(1) ok(Combat.hurt(q, 10, front, {}) == "ward", "a friend behind it is behind it")
	for _ = 1, 30 do if (cues.unplant or 0) > 0 then break end w.run(0.9) Combat.hurt(p, 30, front, {}) end
	ok(cues.unplant == 1 and cues.last_unplant.broken, "it does not hold for ever")
	w.run(1) Combat.shooter(p).guard = 0.05 w.send(p, "Ward", true) w.run(0.1) ok(cues.plant == 1, "out of breath nobody hammers")
	Combat.shooter(p).guard = 1 w.run(1) w.send(p, "Ward", true) w.run(0.1) ok(cues.plant == 2, "another")
	local e = foe(0, 70) local id = cast(e:center() - root.Position) w.run(0.5) hit(id, e) ok(gone(e) > 0 and gone(e) < 6, `past its reach only a spark ({gone(e)})`)
	Combat.setActive(false) w.run(0.2) ok(cues.unplant == 2, "the fight is over: it comes out of the ground")
end
-- what they do for the shop
do
	Players.equip(p, "whistle") local base = Economy.effect("customers")
	Players.equip(p, "broom") ok(Economy.effect("customers") == base - 1 and Economy.effect("offer") >= 0.04, "a wand works for the shop while it is carried, and not in the drawer")
	Players.equip(p, nil) ok(Economy.carried("offer") == 0, "empty hands, no gift")
end
for i, x in w.warnings or {} do ok(false, tostring(x)) if i > 3 then break end end
print(if bad == 0 then `wands_fight: all good ({n} checks)` else `wands_fight: {bad} of {n} FAILED`)
