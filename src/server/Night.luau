--!nonstrict
-- Night: Mother Tansy's board, the vote, the journey there and back, the haul, raids on the shop, the finale. Owner: core.
-- Night.run() yields for the whole night. Night.play(def) runs any mission module with a full ctx (docs/PAYLOADS.md) and always comes back.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Prompt = require(Shared.Prompt)
local Items = require(Shared.Items)
local Balance = require(Shared.Balance)
local WandMath = require(Shared.WandMath)
local Jobs = require(Shared.Story.Jobs)
local Wants = require(Shared.Story.Wants)
local State = require("./State")
local Save = require("./Save")
local Maps = require("./Maps")
local Gate = require("./LoadGate") -- the loading screen (owner: hands)
local Players = require("./Players")
local Economy = require("./Economy")
local Crafting = require("./Crafting")
local Patterns = require("./Patterns")
local Cast = require("./Cast")
local Night = {}
local D = State.data
Night.live = nil :: any -- the running mission: {id, area, players = {[Player]=true}, ...}
Night.last = nil :: any -- {id, success} of the night just gone, for the morning's story
local function mission(id: string): any
	local folder = script.Parent:FindFirstChild("Missions")
	local m = folder and folder:FindFirstChild(id)
	if not m then return nil end
	local ok, r = pcall(require, m)
	if not ok then
		warn(`[Night] mission {id}: {r}`)
		return nil
	end
	return r
end
function Night.has(id: string): boolean return mission(id) ~= nil end
-- used while the forage module is missing: a bag of sensible sticks, so that the night is never for nothing. A legend without its module stays locked instead
local function stub(id, area)
	return { id = id, area = area, run = function(ctx)
		ctx.setObjective("Pick up what you can find")
		local open, found = 0, 0
		for i = 1, 8 do
			local part = Maps.markerPart("Forage" .. i, area)
			if part then
				open += 1
				ctx.prompt(part, { action = "Pick up", object = "Something useful" }, function(p, prompt)
					prompt.Enabled = false
					ctx.give(require(Shared.Road).pick(Balance.forage[area] or Balance.forage.Area_oak, D.flags.road, D.stage, ctx.rng()), 1, p)
					open -= 1
					found += 1
				end)
			end
		end
		while open > 0 and ctx.wait(0.5) do end
		return { success = found > 0, materials = {} }
	end }
end
local function clone(t: any): any
	if type(t) ~= "table" then return t end
	local r = {}
	for k, v in t do r[k] = clone(v) end
	return r
end
-- ── running one mission ────────────────────────────────────────────────────────────────────────────────────
-- def = {id, module, area (map name), title, minutes, home = bool (happens in the shop: no travelling), flavour...}
function Night.play(def): any
	local tour = def.tour -- somebody is only looking (Night.tour): the mission runs on a copy of the flags, and nothing it does is counted, given or saved
	local flags = if tour then clone(D.flags) else D.flags
	flags.missions = flags.missions or {}
	local log = flags.missions[def.id] or { n = 0, tries = 0 }
	flags.missions[def.id] = log
	if not def.home then Night.going = def.area end -- it is ours until we are home (server/Stroll leaves it alone)
	if not def.home then Gate.cover(def.title, nil, if def.tour then { def.tour } else nil) end
	local map = if def.home then Maps.get(def.area) else Maps.load(def.area)
	if not def.home then -- everybody stands there, held still, until all of it has arrived on every screen. Only then does the clock start (server/LoadGate)
		local l = if def.tour then { def.tour } else Players.list()
		for i, p in l do
			Players.teleport(p, Maps.marker("Arrive" .. (i - 1) % 4 + 1, def.area) or Maps.marker("Arrive1", def.area) or Cast.spot("SpawnShop1"), def.area)
			local r = Players.root(p)
			if r then r.Anchored = true end
		end
		Gate.settle({ def.area }, l)
		for _, p in l do
			local r = Players.root(p)
			if r then r.Anchored = false end
		end
		task.delay(0.35, Gate.lift, l)
	end
	local t0 = workspace:GetServerTimeNow()
	local minutes = def.minutes or (def.module and def.module.minutes) or Balance.jobs.defaultMinutes
	local total = minutes * 60 + (if def.home then 0 else Economy.effect("night"))
	local live = { id = def.id, area = def.area, players = {}, leaving = {}, over = false, why = nil, cleanup = {}, haul = {}, bags = {}, stop = t0 + total }
	Night.live = live
	if def.id == "forage" or def.id == "commission" then -- somebody else's errand in a place we have changed: the oak that fell last night does not stand there again
		local ok, e = pcall(function()
			local place = require(Shared.WorldMap).byArea[def.area]
			local undo = place and require("./Stroll").after[place.id]
			undo = undo and undo(map, flags)
			if undo then table.insert(live.cleanup, undo) end
		end)
		if not ok then warn("[Night] after: " .. tostring(e)) end
	end
	local bag = 4 + Economy.effect("bag")
	local ms: any = { id = def.id, title = def.title or def.id, objective = "", step = "", bars = {}, haul = live.haul }
	local function push() State.patch({ mission = ms }) end
	local ctx: any = {}
	-- people ------------------------------------------------------------------------------------------------
	local function here(): { Player }
		local r = {}
		for _, p in Players.list() do if live.players[p] then table.insert(r, p) end end
		return r
	end
	local function up(): { Player }
		local r = {}
		for _, p in here() do if Players.isUp(p) then table.insert(r, p) end end
		return r
	end
	local arrivals = 0
	function live.arrive(p: Player): (CFrame, string)
		arrivals += 1
		local k = (arrivals - 1) % 4 + 1
		return Maps.marker(if def.home then "SpawnShop" .. k else "Arrive" .. k, def.area) or Maps.marker("Arrive1", def.area) or Cast.spot("SpawnShop" .. k), def.area
	end
	live.tour = tour
	for _, p in Players.list() do if not tour or p == tour then live.players[p] = true end end
	ctx.players, ctx.up = here, up
	-- things ------------------------------------------------------------------------------------------------
	ctx.map, ctx.actor, ctx.net, ctx.flags = map, Actor, Net, flags
	ctx.day, ctx.chapter, ctx.shop, ctx.rng, ctx.minutes, ctx.bag = D.day, D.chapter, D.stage, Cast.rng, minutes, bag
	ctx.mercy = math.clamp(log.tries - log.n, 0, 3)
	ctx.level = log.n + 1
	ctx.hushedWands, ctx.order, ctx.want = flags.darkWands or {}, D.order, def.want
	function ctx.marker(name) return Maps.marker(name, def.area) end
	function ctx.toast(text, tone, icon) if text and text ~= "" then Net.all("Toast", { text = text, tone = tone or "info", icon = icon }) end end
	function ctx.setObjective(text, step)
		ms.objective = text or ""
		if step then ms.step = step end
		State.patch({ mission = ms, objective = ms.objective })
	end
	function ctx.setBars(bars)
		ms.bars = bars or {}
		push()
	end
	function ctx.setMission(patch)
		for k, v in patch do if k ~= "haul" then ms[k] = v end end
		push()
	end
	function ctx.fx(name, cf, params) Net.all("FX", name, cf, params) end
	function ctx.sound(name, pos, params) Net.all("Sound", name, pos, params) end
	function ctx.cue(kind, payload) for _, p in here() do Net.fire(p, "MissionCue", kind, payload) end end
	function ctx.damage(p, n, from) if live.players[p] then Players.damage(p, n, from) end end
	function ctx.wandOf(p) return Players.wandOf(p) end
	function ctx.spares() -- how many wands came along that nobody holds: no button for what is not there
		local held, n = {}, 0
		for _, p in here() do
			local w = Players.wandOf(p)
			if w then held[w.id] = true end
		end
		for id in D.wands do if not held[id] then n += 1 end end
		return n
	end
	function ctx.nextWand(p) -- the spare wands came along: the next one nobody holds. false = there is no other
		local w, free = Players.wandOf(p), {}
		for id in D.wands do table.insert(free, id) end
		table.sort(free)
		local at = w and table.find(free, w.id) or 0
		for i = 1, #free do
			local id = free[(at + i - 1) % #free + 1]
			if (not w or id ~= w.id) and Players.equip(p, id) then return true end
		end
		return false
	end
	function ctx.give(id, n, p)
		n = math.floor(n or 1)
		if live.over or not Items.materials[id] or id == "none" or n <= 0 then return false end
		if tour then return true end
		if p then
			local b = live.bags[p] or {}
			live.bags[p] = b
			local slots = 0
			for _ in b do slots += 1 end
			if (not b[id] and slots >= bag) or (b[id] or 0) >= 6 then
				Cast.toast("bag_full", {}, "The bag is full. It says so, by tearing slightly.", "info", nil, { p })
				return false
			end
			b[id] = (b[id] or 0) + n
			Economy.stat(p, "forage", n)
		end
		live.haul[id] = (live.haul[id] or 0) + n
		push()
		local m = Items.materials[id]
		Cast.toast("found", { n = n, item = m.name, player = p and p.DisplayName or "" }, if n > 1 then "{n} x {item}" else "{item}", "good", "leaf", p and { p } or nil)
		return true
	end
	function ctx.choice(p, q) return Cast.ask(p, q) end
	function ctx.say(speaker, text, o) Cast.say(speaker, text, o) end
	function ctx.scene(id, actors) return Cast.scene(id, actors) end
	function ctx.ended() return live.over end
	function ctx.timeLeft() return math.max(0, live.stop - workspace:GetServerTimeNow()) end
	function ctx.isOut(p) return not live.players[p] end
	function ctx.clean(x) table.insert(live.cleanup, x) return x end
	function ctx.wait(s)
		local t = 0
		while t < s and not live.over do t += task.wait(math.min(0.25, s)) end
		return not live.over
	end
	function ctx.on(name, fn) return ctx.clean(Net.on(name, function(p, ...) if live.players[p] and not live.over then fn(p, ...) end end)) end
	function ctx.prompt(part, o, fn)
		local pr
		pr = Prompt.make(part, o, function(p) if live.players[p] and not live.over and Players.isUp(p) then fn(p, pr) end end)
		return ctx.clean(pr)
	end
	-- off we go ---------------------------------------------------------------------------------------------
	Players.fighting = true
	if not tour or not Players.wandOf(tour) then Players.autoEquip() end
	State.patch({ timer = live.stop, objective = "", mission = ms })
	for _, p in here() do
		local cf, key = live.arrive(p)
		Players.teleport(p, cf, key)
	end
	-- the lantern: everybody (or half of us and a little patience) goes home
	local exit = not def.home and Maps.markerPart("Exit", def.area)
	local lanternAt = nil :: number?
	if exit then
		ctx.prompt(exit, { action = "Go home", object = if def.id == "oak" then "Your cart" else "Lantern", hold = 0.8, dist = if def.id == "oak" then 7 else 11 }, function(p)
			live.leaving[p] = if live.leaving[p] then nil else true
			local n = 0
			for _, q in up() do if live.leaving[q] then n += 1 end end
			ms.leaving = { n = n, need = #up() }
			push()
			if n > 0 and n < #up() then Cast.toast("lantern_wait", { player = p.DisplayName, n = n, need = #up() }, "{player} is waiting by the lantern ({n} of {need}).", "info", "moon") end
		end)
	end
	-- run it
	local result: any = nil
	local thread = task.spawn(function()
		local mod = def.module or stub(def.id, def.area)
		local ok, r = pcall(mod.run, ctx)
		if not ok then warn(`[Night] {def.id}: {r}`) end
		result = if ok and type(r) == "table" then r else { success = false, materials = {}, failed = not ok }
	end)
	local downFor, overAt = 0, nil
	while not result do
		local dt = task.wait(0.2)
		local now = workspace:GetServerTimeNow()
		if not live.over then
			local l, u = here(), up()
			downFor = if #l > 0 and #u == 0 then downFor + dt else 0
			local n = 0
			for _, p in u do if live.leaving[p] then n += 1 end end
			if n > 0 and n * 2 >= #u then lanternAt = lanternAt or now + (if n == #u then 0.8 else 20) else lanternAt = nil end
			if n > 0 and n == #u and lanternAt then lanternAt = math.min(lanternAt, now + 0.8) end
			if now >= live.stop then live.why = "dawn" elseif downFor > 3.5 then live.why = "down" elseif lanternAt and now >= lanternAt then live.why = "home" elseif #l == 0 then live.why = "gone" end
			if live.why then
				live.over = true
				overAt = now
			end
		elseif now - overAt > 9 then -- the mission did not notice: pull the plug
			warn(`[Night] {def.id} did not stop by itself`)
			if coroutine.status(thread) == "suspended" then pcall(task.cancel, thread) end
			result = { success = false, materials = {} }
		end
	end
	live.over = true
	for _, x in live.cleanup do
		pcall(function()
			if type(x) == "function" then x() elseif typeof(x) == "Instance" then x:Destroy() elseif x.Disconnect then x:Disconnect() elseif x.Destroy then x:Destroy() end
		end)
	end
	if tour then
		State.patch({ mission = State.NIL })
		Players.fighting = false
		Night.live = nil
		return { success = result.success == true, why = live.why or "done", list = {}, haul = {} }
	end
	-- the haul ----------------------------------------------------------------------------------------------
	for id, n in result.materials or {} do if Items.materials[id] and n > 0 then live.haul[id] = (live.haul[id] or 0) + n end end
	local wiped = live.why == "down"
	local list, got = {}, {}
	for id, n in live.haul do
		if wiped then n = math.floor(n / 2) end
		if n > 0 then
			Economy.give(id, n)
			table.insert(list, n .. " x " .. Items.materials[id].name)
			table.insert(got, { id = id, n = n })
			local m = Items.materials[id]
			if m.given then flags.given[id] = true elseif m.taken then flags.taken[id] = true end
			if m.kind == "core" and m.tier >= 4 then Economy.day.core = m.name end
		end
	end
	if not result.progress then log.tries += 1 end -- a job that takes several nights (the dragon): a good night that is not the last is neither won nor lost
	if result.success then
		log.n += 1
		local rank = { bronze = 1, silver = 2, gold = 3 }
		if result.best and (rank[result.grade or ""] or 0) >= (rank[log.grade or ""] or 0) then log.best, log.grade = result.best, result.grade end -- the board shows the best you ever did
	end
	for k, v in result.flags or {} do flags[k] = v end
	for _, a in result.awards or {} do
		if type(a) == "table" and (a.player or a.name) then Economy.award(if typeof(a.player) == "Instance" then a.player.DisplayName else tostring(a.name or a.player), a.title or "", a.text) end
	end
	State.patch({ flags = flags, mission = State.NIL, timer = State.NIL })
	Players.fighting = false
	Night.live = nil
	return { success = result.success == true, progress = result.progress, why = live.why or "done", wiped = wiped, list = list, got = got, haul = live.haul }
end
-- brings everybody back and tidies the area away
local function goHome(def)
	if not def.home then Gate.cover("Home") end
	Players.restoreAll()
	for i, p in Players.list() do Players.teleport(p, Cast.spot("SpawnShop" .. ((i - 1) % 4 + 1)), Cast.shop()) end
	if not def.home then
		Gate.settle({ Cast.shop() }, nil, 10)
		Gate.lift()
		task.wait(0.3)
		for _, a in Actor.folder():GetChildren() do -- anything a mission forgot out there (areas lie 4000 studs away)
			if a:IsA("BasePart") and Cast.away(a.Position) then a:Destroy() end
		end
		Maps.unload(def.area)
		Night.going = nil
	end
end
-- A LOOK AT ONE NIGHT JOB, for the owner's LEVELS tab. Safe at any time: it plays the whole job for that one player with the wand in his hand, on copies of everything, and leaves no trace: no goods, no coins,
-- no flags, no tries, no certificate, no save. The day goes on for everybody else, and he is put back where he was. Yields until he comes home. → true, or false when a real night is running or there is no such job
-- Night.tour(player, "wood")     Night.tour(player, nil) ends the look he is having
function Night.tour(p: Player, id: string?): boolean
	local live = Night.live
	if live then
		if not live.tour then return false end
		live.stop = 0 -- "dawn": the job is wound up in the ordinary way
		local t = 0
		while Night.live == live and t < 12 do t += task.wait(0.1) end
		if Night.live then return false end
	end
	local module = type(id) == "string" and Balance.jobs.area[id] and mission(id) or nil
	if not module or not Players.info(p) then return false end
	local had = { objective = D.objective, timer = D.timer }
	local where, fighting = (Players.info(p) :: any).where, Players.fighting
	local hp = (Players.info(p) :: any).hp
	local def = { id = id, module = module, area = module.area or Balance.jobs.area[id], title = (Jobs[id] or {}).title or id, minutes = Balance.jobs.minutes[id] or module.minutes, tour = p }
	Night.play(def)
	Gate.cover("Home", nil, { p })
	Players.fighting = fighting
	State.patch({ objective = had.objective or "", timer = if had.timer == nil then State.NIL else had.timer })
	if p.Parent then
		if not Players.isUp(p) then Players.revive(p) end
		if hp and Players.heal then Players.heal(p, 100) end
		if D.demo and Players.home then Players.teleport(p, (Players.home(p)), "Street") else Players.teleport(p, Cast.spot("SpawnShop1"), if type(where) == "string" and string.sub(where, 1, 5) == "Area_" then Cast.shop() else where or Cast.shop()) end
	end
	task.wait(0.3)
	for _, a in Actor.folder():GetChildren() do if a:IsA("BasePart") and Cast.away(a.Position) then a:Destroy() end end
	Maps.unload(def.area)
	Night.going = nil
	Gate.settle({ Cast.shop() }, { p }, 8)
	Gate.lift({ p })
	return true
end
-- ── the board ──────────────────────────────────────────────────────────────────────────────────────────────
-- the core that suits an order best and is within reach
local function coreFor(want): string
	local best, bestM = "feather", -1
	for _, id in Items.cores do
		local m = Items.materials[id]
		if m.tier <= math.max(2, D.stage) and id ~= "none" and not m.taken then
			local s = WandMath.match({ aff = m.aff, temper = want.temper or 0 }, want)
			if s > bestM then best, bestM = id, s end
		end
	end
	return best
end
local function rewardText(id)
	local j = Jobs[id]
	return j and j.reward or ""
end
-- a legend that is over: why one may still go (2 Jan, the sense sweep: the oak lay in the mill pond, and the next evening the board asked us to fell it)
local AGAIN = { oak = "It's down, and the miller has most of it. But the wood tells that night over again to anybody who stands still long enough. Take a wand." }
function Night.jobs(): { any }
	local r, flags = {}, D.flags
	local function add(id, kind, area, unlocked, extra)
		local j = Jobs[id] or {}
		local log = (flags.missions or {})[id]
		local e = { id = id, kind = kind, title = j.title or id, blurb = j.blurb or "", area = area, danger = j.danger or 1, reward = rewardText(id), unlocked = unlocked, best = log and log.best, times = log and log.n or 0, chapter = Balance.jobs.chapter[id] }
		if e.times > 0 and AGAIN[id] then e.blurb = AGAIN[id] end
		for k, v in extra or {} do e[k] = v end
		table.insert(r, e)
	end
	for _, id in Balance.jobs.order do
		local ch = Balance.jobs.chapter[id]
		if ch <= D.stage + 1 then add(id, "legend", Balance.jobs.area[id], ch <= D.stage and Night.has(id)) end
	end
	add("forage", "forage", Balance.jobs.forageArea[math.min(#Balance.jobs.forageArea, D.stage)], true)
	local o = D.order
	if o and not o.helped then
		local want = Wants.byId[o.wantId] or { aff = {} }
		local core = coreFor(want)
		add("commission", "commission", Items.materials[core].area, true, { title = Jobs.commission and Jobs.commission.title or `For {o.from}`, blurb = o.text, reward = Items.materials[core].name, danger = 1, want = core })
	end
	add("rest", "rest", "Street", true, { title = Jobs.rest and Jobs.rest.title or "Go to bed", blurb = if D.stage == 1 then "Sleep's free. Under the cart, boots on. If somebody out there says your name, they can say it tomorrow." else Jobs.rest and Jobs.rest.blurb or "Sleep is free. Dreams aren't.", danger = 0, reward = Jobs.rest and Jobs.rest.reward or "A night's sleep" })
	return r
end
local votes: { [string]: string } = {}
local function choose(p, id)
	if D.phase ~= "Night" or Night.live or type(id) ~= "string" then return end
	if id == "wait" then -- "Wait, not yet": his name comes off the board and the lantern stays (Jamie, 2 Jan 16:29: nothing that cannot be taken back)
		if votes[Players.uid(p)] == nil then return end
		votes[Players.uid(p)] = nil
		State.patch({ votes = votes })
		return
	end
	for _, j in D.jobs do
		if j.id == id and j.unlocked then
			votes[Players.uid(p)] = id
			if j.area and j.id ~= "rest" then Gate.ahead({ j.area }) end -- its shapes are on their way before we are
			State.patch({ votes = votes })
			return
		end
	end
end
local function waitVote(): string
	votes = {}
	Night.deadline = workspace:GetServerTimeNow() + Balance.time.board
	State.patch({ votes = votes, timer = if D.day > 1 then Night.deadline else State.NIL })
	local goAt, had = nil :: number?, 0
	while true do
		task.wait(0.25)
		local now = workspace:GetServerTimeNow()
		local n, l = 0, Players.present()
		for _, p in l do if votes[Players.uid(p)] then n += 1 end end
		if n < had then goAt = nil end -- somebody took his name off: the count begins again
		had = n
		if n == 0 then goAt = nil elseif n >= #l then goAt = math.min(goAt or math.huge, now + 5) elseif n * 2 >= #l then goAt = math.min(goAt or math.huge, now + Balance.time.countdown) else goAt = goAt or now + 60 end
		if (goAt and math.floor(goAt)) ~= Night.shownGo then
			Night.shownGo = goAt and math.floor(goAt)
			State.patch({ countdown = goAt and { at = goAt, label = "Setting off", ready = n, need = #l } or State.NIL })
		end
		if goAt and now >= goAt then break end
		if now >= Night.deadline then
			if D.day > 1 then break end
			Night.deadline = now + 1e5 -- the first night waits for you: nobody is put to bed who was still looking for the signpost
		end
	end
	Night.shownGo = nil
	local count, best = {}, nil
	for _, p in Players.list() do
		local v = votes[Players.uid(p)]
		if v then count[v] = (count[v] or 0) + 1 end
	end
	for _, j in D.jobs do -- a tie goes to the braver job, higher on the list
		if count[j.id] and (not best or count[j.id] > count[best]) then best = j.id end
	end
	State.patch({ countdown = State.NIL, timer = State.NIL, votes = State.NIL })
	return best or "rest"
end
-- ── a raid on the shop (somebody sold the wrong person a wand) ─────────────────────────────────────────────
function Night.raid(grudge, wanted: boolean?): boolean
	local kit = script.Parent:FindFirstChild("Missions")
	kit = kit and kit:FindFirstChild("_kit")
	local okK, Kit = false, nil
	local okF, Foes = false, nil
	if kit and D.stage >= 4 and Cast.has("Raid1") then
		okK, Kit = pcall(require, kit)
		local f = kit.Parent:FindFirstChild("_foes")
		if f then okF, Foes = pcall(require, f) end
	end
	if not (okK and okF) then return false end
	Net.all("Cutscene", "Raid", { seconds = 3 })
	Net.all("Sound", "raid_bell")
	Cast.toast("raid", { name = grudge and grudge.name or "The Hushed" }, "The lamps are going out along the lane. They are coming here.", "bad", "skull")
	task.wait(3)
	local calm = Economy.effect("wards") + (if grudge and grudge.soft then 1 else 0)
	local mod = Kit.mission({ id = "raid", area = Cast.shop(), minutes = 3, play = function(M)
		local spots = M:markers("Raid", 4)
		local vault = if M:has("Vault") then M:marker("Vault").Position else spots[1].Position
		M.ctx.setObjective(if Jobs.raid and Jobs.raid.goals and Jobs.raid.goals.fight then Jobs.raid.goals.fight else "Drive them out before they open the vault", "fight")
		local list = Foes.wave(M, spots, { { "hushed", math.max(1, 2 - calm) }, { "duelist", if D.stage >= 5 then 1 else 0 } }, { wandColor = grudge and Items.materials[grudge.wand.core].color or nil, hp = 1 - 0.12 * M.ctx.mercy })
		if grudge then M.ctx.say("hushed", Cast.bark("raid_wand", { wand = grudge.wand.name, name = grudge.name }, "You made this one yourselves. Do you remember? {wand}."), { wait = false }) end
		local open = 0
		while not M.over do
			local dt = M:wait(0.25)
			local alive = Foes.count(list)
			if alive == 0 then return { success = true, materials = {} } end
			open += dt * alive * 0.55
			M:bars({ { label = "Vault", value = math.min(100, open), max = 100, color = "#7a4b9c" } })
			if open >= 100 then
				M:fx("shadowBurst", CFrame.new(vault), {})
				return { success = false, materials = {} }
			end
		end
		return { success = false, materials = {} }
	end, finish = function() return { success = false, materials = {} } end })
	local r = Night.play({ id = "raid", module = mod, area = Cast.shop(), title = Jobs.raid and Jobs.raid.title or "The Hushed are in the shop", minutes = 3.5, home = true })
	goHome({ home = true })
	if r.success then
		Economy.rep(2)
		Economy.coins(Balance.bounty(D.stage), "bounty")
		Cast.toast("raid_won", { coins = Balance.bounty(D.stage) }, "They left without their hats. {coins} from the Watch.", "good", "guard")
	else
		local lost = Balance.robbery(D.coins, D.stage, Economy.effect("robbery") * 0.6)
		if lost > 0 then Economy.coins(-lost) end
		Cast.toast("raid_lost", { coins = lost }, "They got into the vault: {coins} coins gone.", "bad", "skull")
	end
	Cast.flag("raids", (D.flags.raids or 0) + 1)
	Cast.flag("raidNight", D.day)
	return true
end
-- ── the whole night ────────────────────────────────────────────────────────────────────────────────────────
function Night.run()
	if Night.live and Night.live.tour then Night.tour(Night.live.tour, nil) end -- night falls: no more looking about
	Night.last = nil
	Crafting.stopAll()
	Players.restoreAll()
	Players.autoEquip()
	-- old sales come home
	local due = nil
	for i, g in D.flags.grudges or {} do
		if g.kind == "raid" and g.day <= D.day then
			due = g
			table.remove(D.flags.grudges, i)
			break
		end
	end
	if due then
		State.patch({ flags = D.flags })
		if not Night.raid(due) then table.insert(D.flags.grudges, { kind = "robbery", day = D.day, wand = due.wand, name = due.name }) end
	end
	Cast.spawn("tansy", Cast.spot("TansySpot"))
	State.patch({ jobs = Night.jobs() })
	Cast.goal("night", {}, "Mother Tansy has work. Read the notice board")
	Cast.event("Night", nil, { tansy = true })
	local id = waitVote()
	local job = nil
	for _, j in D.jobs do if j.id == id then job = j end end
	if id == "rest" or not job then
		Cast.toast("rest", {}, "Everybody goes to bed. Nobody admits to being tired.", "info", "moon")
		task.wait(2)
		State.patch({ jobs = {} })
		Cast.leave("tansy")
		return
	end
	if Cast.event("job:" .. id, nil, { tansy = true }) == 0 then
		Cast.say("tansy", Cast.bark("job_" .. id, {}, Cast.bark("tansy_go", {}, "Take the lantern. Bring back the lantern. The rest of you is optional.")), { mood = "dry" })
	end
	Net.all("Cutscene", "Travel", { area = job.area, title = job.title, seconds = 2 })
	task.wait(0.4)
	local module = mission(if id == "commission" then "forage" else id)
	local def = { id = id, module = module, area = if id == "forage" or id == "commission" then job.area else (module and module.area or job.area), title = job.title, minutes = Balance.jobs.minutes[id] or (module and module.minutes), want = job.want }
	local Luck = require(Shared.Luck)
	local had = Luck.had(D)
	local r = Night.play(def)
	if id == "commission" and not r.wiped then
		local n = 0
		for _, k in r.haul do n += k end
		if r.success or n >= 3 then
			Economy.give(job.want, 1)
			local name, had = Items.materials[job.want].name, false
			for i, s in r.list do -- "3 x Owl feather, 3 x Ash, 1 x Owl feather": one line for one thing (day chat, 2 Jan)
				local k, what = string.match(s, "^(%d+) x (.+)$")
				if what == name then r.list[i], had = `{tonumber(k) + 1} x {name}`, true end
			end
			if not had then table.insert(r.list, "1 x " .. name) end
			if D.order then
				D.order.helped = true
				State.patch({ order = D.order })
			end
		end
	end
	Night.last = { id = id, success = r.success, progress = r.progress, why = r.why }
	State.patch({ jobs = {} })
	Cast.leave("tansy")
	goHome(def)
	if r.wiped then Cast.toast("wiped", {}, "Tansy found you, rolled you home, and kept half of it for her trouble.", "bad", "skull") end
	if r.got and #r.got > 0 then -- by itself, in front of the cart, before the morning says anything: it is what the night was for
		table.sort(r.got, function(a, b) return if a.n ~= b.n then a.n > b.n else a.id < b.id end)
		Cast.goal("night_home", {}, "")
		Net.all("MissionCue", "haul", { list = r.got, first = D.day <= 1, half = r.wiped or nil, good = Luck.brought(had, D) or nil }) -- good: what it does for tomorrow's wands, on the same card
		task.wait(if D.day <= 1 then 6.5 else 2.5)
	end
	if id == "dragon" and module and r.success then Cast.flag("dragonDone", D.day) end
	Patterns.check()
	Save.write()
end
-- the last night: Hollow, inside the emporium. returns true when the players won
function Night.finale(): boolean
	Crafting.stopAll()
	Players.restoreAll()
	Players.autoEquip()
	Cast.event("finale")
	local module = mission("finale")
	if not module then return false end
	local r = Night.play({ id = "finale", module = module, area = Cast.shop(), title = Jobs.finale and Jobs.finale.title or "The Unmaking", minutes = Balance.jobs.minutes.finale, home = true })
	goHome({ home = true })
	return r.success
end
-- where a player who appears in the middle of the night belongs
function Night.home(p: Player): (CFrame?, string?)
	local live = Night.live
	if not live or live.tour and live.tour ~= p then return nil end
	live.players[p] = true
	Players.autoEquip() -- somebody who has just come in gets a spare wand too
	return live.arrive(p)
end
function Night.start()
	Players.left:Connect(function(p)
		local l = Night.live
		if l then
			l.players[p] = nil
			l.leaving[p] = nil
		end
	end)
	Players.downed:Connect(function(p)
		if Night.live and Night.live.tour then return end
		Economy.stat(p, "downs", 1)
		Economy.day.down += 1
	end)
	Net.on("ChooseJob", function(p, id)
		Players.touch(p)
		if Players.info(p) then choose(p, id) end
	end)
end
return Night
