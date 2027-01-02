--!nonstrict
-- The people of the story as Actors, and everything anybody says. Owner: core.
-- Cast.say(speaker, text, {actor, mood, auto, wait=true, to={players}, key}) · Cast.ask(player|nil, {speaker,text,choices,auto,actor,mood}) → choiceId
-- Cast.scene(id, actors?) plays Story/Dialogue scene `id` · Cast.event(at, nth?) plays every story beat due at that moment (seen_<id> flags) → number played
-- Cast.bring(who, spot|CFrame?, from?) · Cast.leave(who, wait?) · Cast.actors[who] · Cast.spot(marker) → CFrame · Cast.path(to, outdoors?) → {Vector3}
-- Cast.toast(key, vars, fallback, tone, icon, to?) · Cast.goal(key, vars, fallback) sets State.objective · Cast.bark(key, vars, fallback) → string
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Items = require(Shared.Items)
local Maps = require("./Maps")
local DayGoal = require(game:GetService("ReplicatedStorage").Shared.DayGoal)
local DaySeven = require(game:GetService("ReplicatedStorage").Shared.DaySeven)
local State = require("./State")
local Players = require("./Players")
local Dialogue = require(Shared.Story.Dialogue)
local DayLines = require(Shared.DayLines)
local Toasts = require(Shared.Story.Toasts)
local Util = require(Shared.Story.Util)
local Cast = {}
Cast.actors = {} :: { [string]: BasePart }
local random = Random.new()
Cast.rng = function() return random:NextNumber() end
local Looks = nil :: any
local STORY = { ambrose = true, hollow = true, brack = true, pip = true, tansy = true }
local MODEL = { hollow = "hollow", brack = "brack", pip = "pip", tansy = "tansy", ambrose = "customer" }
local SPEED = { hollow = 5.5, brack = 9, pip = 10.5, tansy = 6, ambrose = 6 }
-- ── places ─────────────────────────────────────────────────────────────────────────────────────────────────
local OUT = CFrame.Angles(0, math.pi, 0) -- facing +Z, into the shop
local FALLBACK = { -- used only while a map or marker is missing
	Till = CFrame.new(0, 0, -4), Customer = CFrame.new(0, 0, -9) * OUT, Queue1 = CFrame.new(3, 0, -13) * OUT, Queue2 = CFrame.new(6, 0, -15) * OUT, Queue3 = CFrame.new(9, 0, -17) * OUT,
	Door = CFrame.new(0, 0, 0), Bench = CFrame.new(-6, 0, -4), HollowSpot = CFrame.new(-2, 0, -10) * OUT, AmbroseSpot = CFrame.new(4, 0, -9) * OUT, CertSpot = CFrame.new(-3, 3, -5),
	SpawnShop1 = CFrame.new(-3, 0, -5), SpawnShop2 = CFrame.new(3, 0, -5), SpawnShop3 = CFrame.new(-5, 0, -7), SpawnShop4 = CFrame.new(5, 0, -7),
	PlayerSpawn1 = CFrame.new(-3, 0, -14), PlayerSpawn2 = CFrame.new(3, 0, -14), PlayerSpawn3 = CFrame.new(-6, 0, -16), PlayerSpawn4 = CFrame.new(6, 0, -16),
	QueueStart = CFrame.new(38, 0, -16), QueueEnd = CFrame.new(-40, 0, -18), NightBoard = CFrame.new(20, 4, -4), TansySpot = CFrame.new(17, 0, -6), PipSpot = CFrame.new(-18, 0, -14), BrackSpot = CFrame.new(30, 0, -20), HollowEnter = CFrame.new(-42, 0, -20),
}
Cast.cart = 1 -- which cart stands on the forest road (Items.roads): server/Game changes it together with the map
function Cast.shop(): string return if State.data.stage == 1 then Items.roads[Cast.cart] else Maps.shopName(State.data.stage) end
function Cast.onRoad(): boolean return State.data.stage == 1 end
-- somebody at home is never swept up after a night's work: the forest road lies as far out as the night places do
function Cast.away(at: Vector3): boolean return at.Z > 2000 and not (Cast.onRoad() and (at - Cast.spot("Till").Position).Magnitude < 260) end
local STANDS = { Customer = true, Queue1 = true, Queue2 = true, Queue3 = true, QueueStart = true, QueueEnd = true, PipSpot = true, PipCall = true, AmbroseSpot = true, TansySpot = true, BrackSpot = true, HollowSpot = true, HollowEnter = true }
function Cast.spot(name: string): CFrame
	local cf = Maps.marker(name, Cast.shop()) or Maps.marker(name, "Street") or FALLBACK[name] or CFrame.new(0, 0, -10)
	if STANDS[name] and Cast.onRoad() then cf += Vector3.new(0, Cast.crown(cf.Position), 0) end -- who stands on the road stands on top of it
	return cf
end
function Cast.has(name: string): boolean return (Maps.marker(name, Cast.shop()) or Maps.marker(name, "Street")) ~= nil end
function Cast.indoors(): boolean return State.data.stage >= 3 end
Cast.LANE = -14.9 -- the line people walk on in Lantern Lane
-- way points from the street to a place in the shop (or back, reversed): through the door, never through the wall
function Cast.path(to: Vector3, from: Vector3?): { Vector3 }
	local r = {}
	if Cast.indoors() then
		local d = Cast.spot("Door").Position
		local fromIn, toIn = from ~= nil and from.Z > d.Z + 0.5, to.Z > d.Z + 0.5
		if fromIn ~= toIn then
			local a, b = Vector3.new(d.X, d.Y, d.Z - 4), Vector3.new(d.X, d.Y, d.Z + 4)
			if toIn then r = { a, b } else r = { b, a } end
		end
	end
	if from and Cast.onRoad() and math.abs(to.X - from.X) > 22 then -- along the forest road, round its bends
		local way = {}
		for i = 1, 6 do
			local q = Maps.marker("WalkA" .. i, Cast.shop())
			if q and (q.Position.X - from.X) * (q.Position.X - to.X) < 0 and math.abs(q.Position.X - to.X) > 9 and math.abs(q.Position.X - from.X) > 5 then table.insert(way, q.Position) end
		end
		table.sort(way, function(a, b) return math.abs(a.X - from.X) < math.abs(b.X - from.X) end)
		for _, p in way do table.insert(r, p) end
	end
	if from and not Cast.onRoad() and math.abs(to.X - from.X) > 22 then -- along the Lane: down the middle of it, between the lamps and the stalls, and only then across. Straight over, they went through two lamp posts and the rope (characters, 2 Jan)
		local s = if to.X > from.X then 1 else -1
		local dest = if #r == 2 and r[1].Z < r[2].Z then r[1] else to -- in by the door: as far as the step before it
		local start = if #r == 2 and r[1].Z > r[2].Z then r[2] else from
		local i = if #r == 2 and dest == to then 3 else 1
		if math.abs(dest.Z - Cast.LANE) > 1.2 then table.insert(r, i, Vector3.new(dest.X - s * 5, dest.Y, Cast.LANE)) end
		if math.abs(start.Z - Cast.LANE) > 1.2 then table.insert(r, i, Vector3.new(start.X + s * 5, start.Y, Cast.LANE)) end
	end
	table.insert(r, to)
	return r
end
-- the modelled road lies on the plain ground, its crown a hand higher (world/lib/ground floor_*, leaves and moss too; none of it can be stood on by itself): how much higher it is here
local LIFT = { road = 0.17, leaf = 0.15, moss = 0.12, mud = 0.06 }
local crowns = {} -- [map] = the pieces
function Cast.crown(pos: Vector3): number
	local m = Maps.get(Cast.shop())
	if not m then return 0 end
	if not crowns[m] then
		local l = {}
		for _, p in m:GetDescendants() do
			local up = p.Name == "soil" and p:IsA("BasePart") and LIFT[string.match(tostring(p:GetAttribute("Mesh")), "^floor_(%a+)") or ""]
			if up then table.insert(l, { cf = p.CFrame, s = p.Size, up = up }) end
		end
		for k in crowns do if not k.Parent then crowns[k] = nil end end
		crowns[m] = l
	end
	local best = 0
	for _, c in crowns[m] do
		local d = c.cf:PointToObjectSpace(pos)
		best = math.max(best, c.up * math.clamp(math.min(c.s.X / 2 - math.abs(d.X), c.s.Z / 2 - math.abs(d.Z)) / 1.6, 0, 1))
	end
	return best
end
-- the same way, but round the puddles: nobody walks through a sky if they can help it
local wet = {} -- [map] = { {at, r} }
local function puddles(name: string)
	local m = Maps.get(name)
	if not m then return {} end
	if not wet[m] then
		local l = {}
		for _, p in m:GetDescendants() do
			if p.Name == "Puddle" and p:IsA("BasePart") then
				local s = p.Size
				local r = math.max(s.X, s.Z) / 2
				if r > 0.8 and r < 7 then table.insert(l, { at = p.Position, r = r * 0.86 }) end
			end
		end
		for k in wet do if not k.Parent then wet[k] = nil end end
		wet[m] = l
	end
	return wet[m]
end
function Cast.dry(points: { Vector3 }, from: Vector3): { Vector3 }
	local FLAT = Vector3.new(1, 0, 1)
	local r, a = {}, from
	for _, b in points do
		local ab = (b - a) * FLAT
		local len = ab.Magnitude
		if len > 3 then
			local dir, side, hits = ab.Unit, nil, {}
			side = Vector3.new(-dir.Z, 0, dir.X)
			for _, map in { Cast.shop(), "Street" } do
				for _, w in puddles(map) do
					local d = (w.at - a) * FLAT
					local along, off = d:Dot(dir), d:Dot(side)
					if along > 1.5 and along < len - 1.5 and math.abs(off) < w.r and math.abs(w.at.Y - a.Y) < 4 then table.insert(hits, { along, off, w.r }) end
				end
			end
			table.sort(hits, function(x, y) return x[1] < y[1] end)
			local last = 0
			for _, h in hits do
				if h[1] - last > 2 and h[3] + math.abs(h[2]) < 9 then -- step to the nearer side of it
					last = h[1]
					local out = if h[2] > 0 then h[2] - h[3] - 0.7 else h[2] + h[3] + 0.7
					local p = a + dir * h[1] + side * out
					table.insert(r, Vector3.new(p.X, a.Y + (b.Y - a.Y) * (h[1] / len), p.Z))
				end
			end
		end
		table.insert(r, b)
		a = b
	end
	return r
end
-- ── actors ─────────────────────────────────────────────────────────────────────────────────────────────────
local people: { [BasePart]: boolean } = {} -- everybody who looks at the players
function Cast.watch(p: BasePart) people[p] = true end
local AMBROSE = { groups = { body = "stout", outfit = "robe", cloak = "long", head = "round", nose = "big", hair = "long", beard = "long", hat = "wide", extra = "staff" }, colors = { cloak = "#2f6b46", outfit = "#6b4a30", hat = "#5a4030", beard = "#b08a5a", hair = "#b08a5a" }, scale = 1 }
function Cast.spawn(who: string, cf: CFrame): BasePart
	local old = Cast.actors[who]
	if old and old.Parent then return old end
	local attrs: any = { Who = who }
	if who == "ambrose" then attrs.Look = Looks and Looks.ambrose or AMBROSE elseif Looks and type(Looks[who]) == "table" then attrs.Look = Looks[who] end
	local p = Actor.spawn(MODEL[who] or "customer", cf, attrs, nil, who)
	Cast.actors[who] = p
	Cast.watch(p)
	return p
end
-- somebody who belongs to the furniture (the assistant): stands there, does one thing
function Cast.spawnExtra(who: string, cf: CFrame, anim: string): BasePart
	local p = Actor.spawn("customer", cf, { Who = who, Look = Looks and type(Looks[who]) == "table" and Looks[who] or { groups = { body = "small", outfit = "apron", cloak = "none", head = "young", nose = "button", hair = "messy", beard = "none", hat = "cap", extra = "glasses" }, colors = { outfit = "#3d6f5a", hair = "#a5562a", hat = "#80583a" }, scale = 0.92 } }, nil, who)
	Actor.anim(p, anim)
	return p
end
-- where story people stand
local function place(who: string, night: boolean?): CFrame
	if night then
		local t = Cast.spot("TansySpot")
		if who == "tansy" then return t elseif who == "pip" then return Cast.spot(if State.data.day == 1 and Cast.has("PipCall") then "PipCall" else "PipSpot") elseif who == "brack" then return Cast.spot("BrackSpot") end
		return t * CFrame.new(if who == "ambrose" then 5 else -5, 0, -1.5)
	end
	if who == "ambrose" then return Cast.spot("AmbroseSpot") elseif who == "hollow" then return Cast.spot("HollowSpot") end
	local c = Cast.spot("Customer")
	return c * CFrame.new(if who == "brack" then 3.2 elseif who == "pip" then -3 else 0, 0, if who == "tansy" then 0 else 1.2)
end
function Cast.walk(p: BasePart, to: CFrame, speed: number): boolean
	return Actor.walk(p, Cast.path(to.Position, p.Position), speed, to)
end
-- walks somebody in from the street (yields until they stand there)
function Cast.bring(who: string, spot: any, from: string?): BasePart
	local to = if typeof(spot) == "CFrame" then spot elseif type(spot) == "string" then Cast.spot(spot) else place(who, State.data.phase == "Night")
	local p = Cast.actors[who]
	if not p or not p.Parent then
		local enter = Cast.spot(from or (if who == "hollow" then "HollowEnter" elseif who == "pip" then "PipSpot" elseif who == "brack" then "BrackSpot" elseif who == "tansy" then "TansySpot" else "QueueStart"))
		p = Cast.spawn(who, enter)
	end
	local far = ((p.Position - to.Position) * Vector3.new(1, 0, 1)).Magnitude
	if far > 0.6 then Cast.walk(p, to, (SPEED[who] or 7) * (if who == "hollow" and far > 26 then 1.35 else 1)) end -- a long way he walks a little faster: nobody is to stand and wait for him
	return p
end
function Cast.remove(who: string)
	local p = Cast.actors[who]
	Cast.actors[who] = nil
	if p then
		people[p] = nil
		p:Destroy()
	end
end
function Cast.leave(who: string, wait: boolean?)
	local p = Cast.actors[who]
	if not p then return end
	Cast.actors[who] = nil -- somebody may call them back meanwhile: that is a new actor
	local function go()
		p:SetAttribute("LookAt", nil)
		people[p] = nil
		local out = Cast.spot(if who == "hollow" then "HollowEnter" else "QueueEnd")
		if p.Parent then Cast.walk(p, out, SPEED[who] or 7) end
		p:Destroy()
	end
	if wait then go() else task.spawn(go) end
end
-- what holds until somebody does something else (client/Anim/folk_acts): a hat against the heart, a twig like glass, a finger that does not touch
local HOLD = { hatheart = true, cradle = true, finger = true }
-- what somebody shows us while he speaks (Story/Dialogue: show = one of these, or a person). Marker, how high, and what to show when this shop has none
local THINGS = { Far = { "QueueStart", 5 }, Sign = { "Door", 9.5 }, Door = { "Door", 4 }, Vault = { "Vault", 3, "Door" }, Bench = { "Bench", 2.4 }, Till = { "Till", 3 }, Stool = { "Hall", 1.6, "Customer" } }
local elsewhere = {} -- who has something better to look at than you, and until when
function Cast.thing(name: string): Vector3?
	local a = Cast.actors[name]
	if a then return if a.Parent then a.Position + Vector3.new(0, 1, 0) else nil end
	local q = THINGS[name]
	if not q then return nil end
	return Cast.spot(if q[3] and not Cast.has(q[1]) then q[3] else q[1]).Position + Vector3.new(0, q[2], 0)
end
local function shows(actor, name: string): string -- the arm goes out at it, and everybody who stands by looks too, each when he gets round to it
	local at = Cast.thing(name)
	if not at then return "point" end
	actor:SetAttribute("Aim", at)
	local n = 0
	for p in people do
		if p ~= actor and p.Parent and (p.Position - at).Magnitude > 3 then
			n += 1
			task.delay(0.35 + 0.22 * n, function()
				if not p.Parent then return end
				elsewhere[p] = os.clock() + 2.0
				p:SetAttribute("LookAt", at)
			end)
		end
	end
	return "show"
end
function Cast.anim(p: BasePart?, name: string)
	if not (p and p.Parent) then return end
	if name ~= "show" and p:GetAttribute("Aim") then p:SetAttribute("Aim", nil) end
	if HOLD[name] and p:GetAttribute("Anim") == name then return end -- he is doing it already
	if name == "cradle" and p:GetAttribute("Who") == "ambrose" and State.data.flags.firstWand then -- the twig he bought from us
		local ok, m = pcall(Items.wandModel, State.data.flags.firstWand)
		if ok and m then p:SetAttribute("Holding", m) end
	elseif p:GetAttribute("Anim") == "cradle" then p:SetAttribute("Holding", nil) end
	Actor.anim(p :: any, name)
end
-- ── speech ─────────────────────────────────────────────────────────────────────────────────────────────────
local serial = 0
local waiting: { [string]: any } = {} -- key → {valid = {[id]=true}?, votes = {[uid]=true}, to = {players}|nil, answer}
local MOODANIM = { angry = "angry", jolly = "laugh", worried = "nervous", frightened = "nervous", proud = "bow", sad = "nod", dry = "think" }
function Cast.seconds(text: string): number return math.clamp(1.7 + #text * 0.052, 2.4, 7.5) end
local function send(to, payload)
	if to then
		for _, p in to do if p.Parent then Net.fire(p, "Dialogue", payload) end end
	else
		Net.all("Dialogue", payload)
	end
end
local function audience(to) return if to then to else Players.list() end
-- shows one line; waits for it unless o.wait == false. Half of the listeners pressing "next" is enough to go on.
function Cast.say(speaker: string, text: string, o: any?)
	o = o or {}
	if text == "" then return end
	serial += 1
	local key = "d" .. serial
	local actor = o.actor or Cast.actors[speaker]
	local auto = o.auto or Cast.seconds(text)
	if actor and actor.Parent then
		if o.mood then actor:SetAttribute("Mood", o.mood) end
		if o.first then -- first he does it, then he speaks: what is done is what people remember
			Cast.anim(actor, o.first.anim)
			task.wait(o.first.secs or 1.2)
		end
		Cast.anim(actor, if o.show then shows(actor, o.show) else o.anim or MOODANIM[o.mood or ""] or "talk")
		if o.to == nil then Actor.say(actor, text) end -- out loud, when it is meant for everybody
	end
	local w = { votes = {}, to = o.to, next = 0 }
	if o.wait ~= false then waiting[key] = w end
	send(o.to, { speaker = speaker, text = text, mood = o.mood, actor = actor, auto = auto, key = key, scene = o.scene, i = o.i, n = o.n })
	if o.wait == false then return end
	local t = 0
	while t < auto do
		t += task.wait(0.1)
		if w.next > 0 and w.next * 2 >= #audience(o.to) then break end
	end
	waiting[key] = nil
	local now = actor and actor.Parent and actor:GetAttribute("Anim")
	if now and now ~= "walk" and not HOLD[now] then Cast.anim(actor, "idle") end
end
-- asks a question. player = only them, nil = whoever answers first. Always returns a valid id (q.default, or the first one, when nobody answers).
function Cast.ask(player: any, q: any): string?
	local choices = q.choices or {}
	if #choices == 0 then
		Cast.say(q.speaker, q.text, { actor = q.actor, mood = q.mood, to = player and { player } })
		return nil
	end
	serial += 1
	local key = "d" .. serial
	local valid, list = {}, {}
	for i, c in choices do
		valid[c.id] = true
		list[i] = { id = c.id, text = c.text }
	end
	local limit = q.auto or 30
	local actor = q.actor or Cast.actors[q.speaker]
	if actor and actor.Parent then
		if q.mood then actor:SetAttribute("Mood", q.mood) end
		if q.first then
			Cast.anim(actor, q.first.anim)
			task.wait(q.first.secs or 1.2)
		end
		Cast.anim(actor, if q.show then shows(actor, q.show) else q.anim or "talk")
		if player == nil then Actor.say(actor, q.text) end
	end
	local w = { valid = valid, votes = {}, to = player and { player }, next = 0, answer = nil }
	waiting[key] = w
	send(w.to, { speaker = q.speaker, text = q.text, mood = q.mood, actor = actor, auto = limit, key = key, choices = list, scene = q.scene, private = player ~= nil })
	local t = 0
	while not w.answer and t < limit do
		t += task.wait(0.1)
		if player and not player.Parent then break end
	end
	waiting[key] = nil
	if q.close ~= false then send(w.to, nil) end
	return w.answer or q.default or choices[1].id
end
local lock = false
local function playLines(lines, actors, vars, id, made)
	for i, l in lines do
		local actor = actors and actors[l.speaker] or Cast.actors[l.speaker]
		local text = Util.fill(l.text, vars)
		if l.choices and #l.choices > 0 then
			local cs = {}
			for k, c in l.choices do cs[k] = { id = c.id, text = Util.fill(c.text, vars) } end
			local got = Cast.ask(nil, { speaker = l.speaker, text = text, mood = l.mood, anim = l.anim, first = l.first, show = l.show, actor = actor, choices = cs, scene = id, close = false })
			for _, c in l.choices do
				if c.id == got then
					table.insert(made, c.id)
					if c.flag then Cast.flag(c.flag, true) end
					if c.reply and playLines(c.reply, actors, vars, id, made) == "end" then return "end" end
					if c.ends then return "end" end
				end
			end
		else
			Cast.say(l.speaker, text, { actor = actor, mood = l.mood, anim = l.anim, first = l.first, show = l.show, scene = id, i = i, n = #lines })
		end
	end
	return nil
end
-- plays a written scene; returns the list of choice ids taken (nil when there is no such scene)
function Cast.scene(id: string, actors: any?, vars: any?): { string }?
	local lines = Dialogue.scenes[id]
	if not lines then return nil end
	local t = 0
	while lock and t < 60 do t += task.wait(0.1) end
	lock = true
	local made = {}
	local ok, err = pcall(playLines, lines, actors, vars or Cast.vars(), id, made)
	lock = false
	for _, l in lines do -- nobody goes home still holding his hat to his heart
		local a = actors and actors[l.speaker] or Cast.actors[l.speaker]
		if a and a.Parent and HOLD[a:GetAttribute("Anim") or ""] then Cast.anim(a, "idle") end
	end
	if not ok then warn(`[Cast] scene {id}: {err}`) end
	Net.all("Dialogue", nil)
	return made
end
function Cast.vars(): any
	local l = Players.list()
	local host = l[1]
	return { player = host and host.DisplayName or "you", shop = State.data.shopName or "the shop", coins = State.data.coins, day = State.data.day }
end
function Cast.flag(k: string, v: any)
	State.data.flags[k] = v
	State.patch({ flags = State.data.flags })
end
-- story beats due now: fetches the people a scene needs, plays it, sends them home again unless keep[who]
function Cast.event(at: string, nth: number?, keep: any?): number
	local flags = State.data.flags
	local ok, due = pcall(Dialogue.forEvent, at, State.data.chapter, nth or flags.chapterDay or 1, flags)
	if not ok then
		warn("[Cast] forEvent " .. at .. ": " .. tostring(due))
		return 0
	end
	if #due == 0 then -- a beat that was missed because its day was skipped still gets told
		for _, b in Dialogue.beats do
			if b.at == at and b.chapter == State.data.chapter and b.nth and b.nth < (nth or flags.chapterDay or 1) and not flags["seen_" .. b.id] and (not b.needs or flags[b.needs]) and not (b.unless and flags[b.unless]) then
				due = { b }
				break
			end
		end
	end
	for _, b in due do
		if b.hook and os.clock() - (Cast.filmAt or -999) < 75 then continue end -- never two films on end: it keeps for another night
		Cast.flag("seen_" .. b.id, true)
		if b.sets then Cast.flag(b.sets, true) end
		if b.hook then -- seen, not said
			require("./Hooks").play(Cast, b.hook)
			continue
		end
		local need, came = {}, {}
		for w in string.gmatch(tostring(b.who or ""), "%a+") do if STORY[w] then need[w] = true end end
		for _, l in Dialogue.scenes[b.scene] or {} do if STORY[l.speaker] then need[l.speaker] = true end end
		local lines = Dialogue.scenes[b.scene] or {}
		local opens, here = lines[1] and lines[1].speaker, false -- who speaks first
		here = opens == nil or not need[opens] or Cast.actors[opens] ~= nil
		local left = 0
		for w in need do
			if at == "finale" and w == "hollow" and Cast.actors.hollow then table.insert(came, w) end -- he has stayed from the counter (server/Game finale), and goes when he has spoken
			if not Cast.actors[w] then
				table.insert(came, w)
				left += 1
				task.spawn(function()
					Cast.bring(w)
					left -= 1
					if w == opens then here = true end
				end)
			end
		end
		local t = 0
		while left > 0 and t < 16 and not (here and t >= 3) do t += task.wait(0.1) end -- (31 Dec) for whoever opens the scene, and three seconds of grace for the rest: the last night began with eighteen seconds of nobody speaking, because a constable was still coming down the Lane -- a slow walker may still be on the way: they talk while walking
		Cast.scene(b.scene)
		for _, w in came do if not (keep and keep[w]) then Cast.leave(w) end end
	end
	return #due
end
-- ── small texts ────────────────────────────────────────────────────────────────────────────────────────────
function Cast.toast(key: string, vars: any?, fallback: string?, tone: string?, icon: string?, to: any?)
	local t = if Toasts.list[key] then Toasts.get(key, vars) else { text = Util.fill(fallback or "", vars), tone = tone or "info", icon = icon }
	if t.text == "" then return end
	if to then
		for _, p in to do Net.fire(p, "Toast", t) end
	else
		Net.all("Toast", t)
	end
end
function Cast.goal(key: string, vars: any?, fallback: string?)
	if key == "night" and State.data.day <= 1 then key = "tut_night" end -- one job, no board to read
	local s = Util.fill(Toasts.objective[key] or fallback or "", vars)
	if key == "tut_night" then s = "Legend 1 of 7: The Falling Oak" end
	local legend = if key == "night" and not State.data.flags.endless then DaySeven.next(State.data.flags, State.data.stage) else nil
	if legend then s = `Legend {legend.n} of 7: {legend.title}` end -- the night has one thing to go for, and it is the same thing the Inspector counts
	local at = DayGoal.spot[key]
	if s ~= State.data.objective or at ~= State.data.guide then State.patch({ objective = s, guide = at or State.NIL }) end
end
function Cast.bark(key: string, vars: any?, fallback: string?): string
	local often = DayLines.next(Cast.rng, key) -- what is said every day has a bag of its own
	if often then return Util.fill(often, vars or {}) end
	local s = Dialogue.bark(Cast.rng, key, vars)
	return if s ~= "" then s else Util.fill(fallback or "", vars)
end
-- A FILM THAT EVERYBODY HAS LEFT IS OVER (Jamie, 2 Jan: "everything begun can be left"): until now the screen came back and the evening stood still until the film would have ended
local leftAt: { [Player]: number } = {}
function Cast.untilLeft(seconds: number, done: (() -> boolean)?): boolean -- true = all of us have left it
	local from = os.clock()
	while os.clock() - from < seconds do
		if done and done() then return false end
		local n, gone = 0, 0
		for _, p in Players.list() do n += 1 if (leftAt[p] or -1) >= from - 0.5 then gone += 1 end end
		if n > 0 and gone == n then return true end
		task.wait(0.1)
	end
	return false
end
function Cast.init()
	Net.on("FilmLeft", function(player) leftAt[player] = os.clock() end)
	local l = Shared:FindFirstChild("Looks")
	if l then
		local ok, m = pcall(require, l)
		if ok then Looks = m end
	end
	Net.on("DialogueReply", function(player, key, id)
		Players.touch(player)
		if type(key) ~= "string" or type(id) ~= "string" then return end
		local w = waiting[key]
		if not w or (w.to and not table.find(w.to, player)) or not Players.info(player) then return end
		if w.valid then
			if w.valid[id] and not w.answer then w.answer = id end
		elseif id == "next" and not w.votes[player] then
			w.votes[player] = true
			w.next += 1
		end
	end)
end
function Cast.start()
	task.spawn(function() -- people look at whoever is nearest
		while true do
			task.wait(0.2)
			for p in people do
				if not p.Parent then
					people[p], elsewhere[p] = nil, nil
					continue
				end
				if elsewhere[p] then
					if os.clock() < elsewhere[p] then continue end
					elsewhere[p] = nil
				end
				local best, bd = nil, 20
				for _, pl in Players.list() do
					local r = Players.root(pl)
					if r then
						local d = (r.Position - p.Position).Magnitude
						if d < bd then best, bd = r.Position + Vector3.new(0, 1.8, 0), d end
					end
				end
				local cur = p:GetAttribute("LookAt")
				if best then
					if not cur or (cur - best).Magnitude > 0.35 then p:SetAttribute("LookAt", best) end
				elseif cur then
					p:SetAttribute("LookAt", nil)
				end
			end
		end
	end)
end
return Cast
