--!nocheck
-- Robot players for the mocked server: they see only what a client gets and press only what a client can. Owner: core.
-- Bots.add(w, team, name, {skill=0..1, afk=bool, lead?}) → bot   (bot.player, bot.state, bot.seen counts)   Bots.team() → shared notebook (they talk to each other)
-- Bots.missions(list?, winChance) → `modules` table of fake night missions for Mock.new
local Items = require("../../src/shared/Items")
local WandMath = require("../../src/shared/WandMath")
local Balance = require("../../src/shared/Balance")
local Wants = require("../../src/shared/Story/Wants")
local Clues = require("../../src/shared/Story/Clues")
local Bots = {}
local byText = {}
for _, w in Wants.list do byText[w.text] = w end
function Bots.team() return { clues = {}, bots = {}, certs = {}, reveals = {}, right = 0, wrong = 0 } end
local REWARD = { oak = { oak = 5, resin = 2 }, wood = { heartwood = 2, birch = 3 }, bridge = { whisker_given = 2, willow = 2 }, glade = { unicorn_given = 2, willow = 3 }, church = { serpent = 2, yew = 4 }, cliffs = { phoenix = 2, stormpine = 3 }, dragon = { dragon_cinder_given = 1, emberwood = 3 } }
function Bots.missions(ids, win)
	local r = {}
	for _, id in ids or { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon", "forage", "finale" } do
		r[`src/server/Missions/{id}.luau`] = function(env, w)
			return { id = id, run = function(ctx)
				ctx.setObjective("Test: " .. id)
				ctx.setBars({ { label = "Test", value = 1, max = 2, color = "#ffffff" } })
				ctx.cue("test", { id = id })
				local n = 0
				for i = 1, 6 do
					if not ctx.wait(8) then break end
					for _, p in ctx.players() do
						ctx.give(if i % 2 == 0 then "ash" else "feather", 1, p)
						if w.rnd() < 0.25 then ctx.damage(p, 30, env.Vector3.new(0, 0, 0)) end
					end
					n += 1
				end
				if ctx.ended() then return { success = false, materials = {} } end
				local ok = w.rnd() < (win or 0.8)
				return { success = ok, materials = if ok then table.clone(REWARD[id] or {}) else {}, flags = if id == "glade" and ok then { unicorn = "kind" } else {}, awards = {}, best = if ok then "fine" else nil }
			end }
		end
	end
	return r
end
function Bots.add(w, team, name, o)
	o = o or {}
	local b = { name = name, state = {}, seen = {}, skill = o.skill or 0.7, afk = o.afk, craft = nil }
	table.insert(team.bots, b)
	local task = w.task
	local function rnd() return w.rnd() end
	local p = w.join(name, o.id)
	b.player = p
	local function send(...) w.send(p, ...) end
	b.send = send
	w.on(p, function(ev, a, x)
		b.seen[ev] = (b.seen[ev] or 0) + 1
		if ev == "State" then
			if x then b.state = {} end
			for k, v in a do if v == "\0nil" then b.state[k] = nil else b.state[k] = v end end
		elseif b.afk then return
		elseif ev == "Dialogue" and a then
			if a.choices then
				if a.speaker ~= "" then team.asked = (team.asked or 0) + 1 end
				task.wait(0.8 + rnd() * 2)
				send("DialogueReply", a.key, a.choices[1 + math.floor(rnd() * #a.choices)].id)
			elseif rnd() < 0.7 then
				task.wait(0.5 + rnd())
				send("DialogueReply", a.key, "next")
			end
		elseif ev == "Clue" then
			local c = b.state.customer
			if c then
				team.clues[c.id] = team.clues[c.id] or {}
				team.clues[c.id][a.id] = a
			end
		elseif ev == "CraftBegin" then
			b.craft = a.jobId
			local s = { jobId = a.jobId }
			for _, k in a.steps do s[k] = math.clamp(b.skill + (rnd() - 0.5) * 0.3, 0, 1) end
			task.wait(#a.steps * (6 + rnd() * 4))
			send("CraftDone", s)
			b.craft = nil
		elseif ev == "CraftReveal" then
			if b == team.bots[1] then table.insert(team.reveals, a) end
		elseif ev == "Certificate" then
			if b == team.bots[1] then table.insert(team.certs, a) end
		elseif ev == "Haggle" and a and b.lead() then
			task.wait(1 + rnd() * 2)
			if a.mood ~= "storm" then send("HaggleMove", if a.patience > 0.6 then "hold" elseif a.patience > 0.35 then "charm" else "accept") end
		end
	end)
	function b.lead() -- the first awake bot serves
		for _, x in team.bots do if not x.afk and x.player.Parent then return x == b end end
		return false
	end
	-- best design for a want out of the materials in stock
	local function design(want)
		local best, bestV = nil, -1
		local mats, stage = b.state.materials or {}, b.state.stage or 1
		local known = (b.state.flags or {}).patterns or {}
		local wish = b.state.customer and b.state.customer.wish
		local function affordable(needs)
			for id, n in needs do if (mats[id] or 0) < n + (if id == "moonwater" then 1 else 0) then return false end end
			return true
		end
		for _, wood in Items.woods do
			if (mats[wood] or 0) > 0 then
				for _, core in Items.cores do
					if core == "none" or (mats[core] or 0) > 0 then
						for _, r in Items.runes do
							if r.stage <= stage and (not r.needs or (mats.moonwater or 0) > 0) and r.id ~= "crown" then
								for _, p in Items.patterns do
									if known[p.id] and Items.holds(wood, p.id) and affordable(p.needs) then
										local d = { wood = wood, core = core, rune = r.id, pattern = p.id }
										local pv = WandMath.preview(d)
										local m = if want then WandMath.match({ aff = pv.aff, temper = pv.temper }, want) else 0.5
										local v = (0.25 + m) * math.exp(pv.maxGrade / 24) * (if p.id == wish then 1 + Balance.fan[p.row] else 1)
										if v > bestV then best, bestV = d, v end
									end
								end
							end
						end
					end
				end
			end
		end
		return best
	end
	local function stock() local n = 0 for _ in b.state.wands or {} do n += 1 end return n end
	local function pickWant()
		local list = {}
		for _, t in b.state.paper and b.state.paper.wanted or {} do table.insert(list, byText[t]) end
		local c = b.state.customer
		if c and byText[c.want] then return byText[c.want] end
		if b.state.order and byText[b.state.order.want] then table.insert(list, byText[b.state.order.want]) end
		return if #list > 0 then list[1 + math.floor(rnd() * #list)] else nil
	end
	local function craftOne(coop)
		if b.craft or not next(b.state.materials or {}) then return false end
		local d = design(pickWant())
		if not d then return false end
		d.coop = coop
		send("CraftStart", d)
		task.wait(1)
		return b.craft ~= nil
	end
	local function serve()
		local c = b.state.customer
		if not c or c.stage ~= "talking" then return end
		if c.special == "ambrose" then
			local worst
			for _, x in b.state.wands do if not worst or x.grade < worst.grade then worst = x end end
			if worst then send("OfferWand", worst.id) end
			task.wait(2)
			return
		end
		local id = c.id
		local function still() local k = b.state.customer return k and k.id == id and k.stage == "talking" end
		for _, q in c.questions do
			if still() and not q.asked and b.state.customer.patience > 0.45 then
				send("Ask", q.id)
				task.wait(2.5 + rnd() * 2)
			end
		end
		for _, t in c.tools do
			if still() and not c.used[t] and b.state.customer.patience > 0.35 then
				send("UseTool", t)
				task.wait(3 + rnd() * 2)
			end
		end
		if not still() then return end
		task.wait(1)
		local n = 0 -- failed tests: the bot reads the result and compares it with the harmless wording; a tired one misreads now and then
		for cid, v in team.clues[id] or {} do
			local cl = Clues.byId[cid]
			local false_ = cl and string.sub(v.text, 1, 14) == string.sub(cl.text, 1, 14) and string.sub(cl.text, 1, 14) ~= string.sub(cl.odd, 1, 14)
			if cl and string.sub(cl.text, 1, 14) == string.sub(cl.odd, 1, 14) then false_ = #v.text >= 0 and string.find(v.text, string.sub(cl.odd, -10), 1, true) == nil end
			if false_ then n += 1 end
		end
		if n >= 1 then
			team.right += 1
			send(if rnd() < 0.7 then "CallGuards" else "Refuse")
			task.wait(3)
			return
		end
		c = b.state.customer
		if not c then return end
		local want, best, bestV = byText[c.want], nil, -1
		for wid, x in b.state.wands do
			if not c.tested[wid] then
				local v = (if want then WandMath.match(x, want) else 0.4) * 100 + x.grade * 0.3
				if v > bestV then best, bestV = wid, v end
			end
		end
		if best and (bestV > 45 or c.patience < 0.5 or not next(b.state.materials)) then
			send("OfferWand", best)
			task.wait(4)
		elseif not b.craft then
			craftOne(false)
			task.wait(3)
		end
	end
	task.spawn(function()
		task.wait(0.5)
		send("ClientReady")
		while p.Parent do
			task.wait(0.4 + rnd() * 0.6)
			if b.afk then continue end
			local s = b.state
			local me = s.players and s.players[tostring(p.UserId)]
			if not me then continue end
			if s.phase == "Title" then
				if s.title and s.title.host == tostring(p.UserId) then send("Begin", { newGame = o.newGame ~= false }) end
				task.wait(2)
			elseif s.phase == "Dawn" then
				local need = math.min(12, (s.customersLeft or 4) + 1)
				if b.craft then continue end
				if stock() < need and craftOne(#team.bots > 1 and rnd() < 0.3) then continue end
				if b.lead() and s.upgrades and rnd() < 0.05 then send("BuyUpgrade", "whetstone") end
				if not me.ready and (s.day > 1 or stock() > 0) then send(if rnd() < 0.5 then "RingBell" else "ReadyUp", true) end
			elseif s.phase == "Day" then
				if b.lead() then
					-- alone and out of stock: craft while they wait
					if stock() == 0 and not b.craft then craftOne(false) end
					serve()
				elseif stock() < 5 then craftOne(false) end
			elseif s.phase == "Closing" then
				task.wait(1.5)
				if b.lead() and b.seen.Certificate and b.state.phase == "Closing" and b.shopped ~= s.day then
					b.shopped = s.day -- one trip an evening: it used to go again on every pass and never saved a coin
					local nextS = Items.stages[s.stage + 1]
					if nextS and s.coins >= nextS.cost then
						send("BuyUpgrade", "stage")
						task.wait(9)
					end
					local spend = b.state.coins * 0.45
					for i = #Items.supplies, 1, -1 do
						local x = Items.supplies[i]
						if x.stage <= b.state.stage and x.cost <= spend and x.mat ~= "jam" and x.mat ~= "rope" then
							send("BuyUpgrade", x.id)
							spend -= x.cost
							task.wait(0.2)
						end
					end
					for _, u in Items.upgrades do
						if u.stage <= b.state.stage and not b.state.upgrades[u.id] and b.state.coins * 0.3 > u.cost then
							send("BuyUpgrade", u.id)
							task.wait(0.2)
							break
						end
					end
				end
				if b.state.phase == "Closing" then send("ReadyUp", true) end
				task.wait(1)
			elseif s.phase == "Night" and not s.mission and s.jobs and #s.jobs > 0 and not (s.votes and s.votes[tostring(p.UserId)]) then
				local pick = "forage"
				for _, j in s.jobs do if j.kind == "legend" and j.unlocked and j.times == 0 then pick = j.id end end
				if s.order and not s.order.helped and rnd() < 0.5 then pick = "commission" end
				send("ChooseJob", pick)
			elseif s.phase == "Ending" then
				send("ReadyUp", true)
				task.wait(2)
			end
		end
	end)
	return b
end
return Bots
