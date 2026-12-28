--!nocheck
-- lune run tools/tests/missions_finale [filter] [talk]     The last night on the real Shop6. Owner: finale.
-- The bots do not peek: they decide at the door and in the hall by the rule of the game (two signs of one Mark agree), from what a player can see and is told.
local fs = require("@lune/fs")
local T = require("./missions_util")
local V3 = require("@lune/roblox").Vector3.new
local FLAT = V3(1, 0, 1)
T.dbg = require("@lune/process").args[3] ~= nil
local TELL = { FrostBreath = "cold", Gloves = "cold", StillChest = "quiet", NoShadow = "absent", LateBlink = "absent", BurntFootprints = "ash", SmellSmoke = "ash" }
local fx, snd = {}, {}
for n in string.gmatch(fs.readFile("src/client/FX/Recipes.luau"), "R%.(%w+)[ (]") do fx[n] = true end
local sounds = fs.readFile("src/shared/gen/Sounds.luau")
local ALL = { "wood", "troll", "serpent", "dragon", "unicorn", "phoenix" }
local function every(how) local a = {} for _, w in ALL do a[w] = how end return a end
local RECORDS = {}
for i, n in { "Hester Mossop", "Alf Pobjoy", "Nan Grubb", "Wilf Uttley", "Dora Tredgold", "Perry Sidebottom", "May Wagstaff" } do RECORDS[i] = { day = i, name = n, wand = "Willow no. " .. i, outcome = "sold" } end

-- o = { players, seed, flags, door = "rule"|"wrong"|"none", which = "rule"|"wrong", twig = "good"|"bad", idle, client, shout }
local function setup(o)
	return function(W)
		local task = W.task
		if o.pre then o.pre(W) end
		local st = W.state.data
		st.records = table.clone(RECORDS)
		local marks = {}
		for _, c in W.require("src/shared/Story/Clues.luau").list do if c.sign ~= "false" and (c.channel == "talk" or c.channel == "candle") then marks[c.text] = c.sign end if c.id == "candle_flat" then marks[c.text] = "lie" end end
		local Combat = W.require("src/server/Combat.luau")
		W.stats = { judged = 0, wrong = 0 }
		local notes = {} -- what we know about each person, by actor
		local function live() return W.mod.live.data end
		local function verdict(a, n)
			local by = {}
			for t in string.gmatch(a:GetAttribute("Tells") or "", "[^,]+") do if TELL[t] then by[TELL[t]] = (by[TELL[t]] or 0) + 1 end end
			for _, m in n or {} do by[m] = (by[m] or 0) + 1 end
			for _, k in by do if k >= 2 then return true end end
			return false
		end
		W.verdict = verdict
		local function personOf(a)
			for _, c in live().callers do if c.a == a then return c end end
			for _, c in live().inside do if c.a == a then return c end end
		end
		local asked = {}
		W.opts.answer = function(q, p)
			local has = {}
			for _, c in q.choices do has[c.id] = c.text end
			if has.give then return o.gesture or "give" end
			local a = q.actor
			local c = personOf(a)
			if c and c.twin and not c.fresh then c.fresh, notes[a], asked[a] = true, nil, nil end -- somebody you cleared an hour ago is a new question now
			local n = notes[a] or {}
			notes[a] = n
			if marks[q.text] and not n[q.text] then n[q.text] = true table.insert(n, marks[q.text]) end
			if string.find(q.text, "not the wand they just told you") then table.insert(n, "lie") end
			for _, k in { "ask", "candle", "book" } do if has[k] and not (asked[a] or {})[k] then asked[a] = asked[a] or {} asked[a][k] = true return k end end
			if not c then return "leave" end
			local bad = verdict(a, n)
			if T.dbg then print("J", c.name, c.bad, bad, c.mark, table.concat(n, ","), a:GetAttribute("Tells"), q.text) end
			W.stats.judged += 1
			if bad ~= c.bad then W.stats.wrong += 1 end
			if o.door == "wrong" then bad = not c.bad end
			if has.keep then
				n.done = true
				if bad then return "leave" end
				return "keep"
			end
			return if bad then "out" else "in"
		end
		-- the ears and eyes of a bot
		local slams, hushT, tellT, ring = {}, { 0, 0 }, -9, nil
		table.insert(W.listeners, function(p, name, kind, d)
			if name ~= "MissionCue" or p ~= W.players[1] then return end
			local now = W.t
			if kind == "tell" and d.kind == "bolt" then tellT = now + (d.time or 1)
			elseif kind == "tell" and d.at then table.insert(slams, { d = d, t = now + d.time + 0.15 })
			elseif kind == "fin_hush" then hushT = { now + 0.7, now + 1.1 + d.time }
			elseif kind == "fin_ring" then ring = d.t0 and { t = now, from = d.from, speed = d.speed } or nil end
		end)
		local function danger(at)
			for i = #slams, 1, -1 do if slams[i].t < W.t then table.remove(slams, i) elseif Combat.inside(at, slams[i].d) then return true end end
			return false
		end
		for i, p in W.players do
			if o.client then W.client(p) end
			if not (o.idle and (o.idle == true or i <= o.idle)) then W.bot(p, function()
				local cl = W.clients[p]
				local function ward(on) if cl then cl.controls[on and "pressed" or "released"]:Fire("Ward", 0.4) else W.send(p, "Ward", on) end end
				local dodged = 0
				while true do
					task.wait(0.1)
					local M = W.mod.live
					local d = M and M.data
					if not d or not W.alive(p) then continue end
					-- siege
					if not d.stage then
						local mine = nil
						if o.door ~= "none" and (d.deadline or 0) > 0 then
							for k, c in d.callers or {} do if c.state == "waiting" and not (notes[c.a] or {}).done and (k % #W.players + 1 == i or #W.players == 1) then mine = mine or c end end
							if not mine and d.twin and not d.twin.done and i == 1 then for _, c in { d.twin.inside, d.twin.door } do if c.state == "waiting" and not (notes[c.a] and notes[c.a].done and c.fresh) then mine = mine or c end end end
						end
						if mine and mine.h and mine.h.alive then W.use(p, mine.h.prompt, { timeout = 8 }) repeat task.wait(0.2) until not (d.talking or {})[p] else W.fight(p) end
					elseif d.stage <= 2 and (function() for _, q in W.players do if q ~= p and not W.alive(q) then return q end end end)() and not danger(W.pos(p) - V3(0, 3, 0)) and W.t > hushT[2] and M.goalKey ~= "opening" then
						for _, q in W.players do if not W.alive(q) then Combat.mend(q, p, 0.34) break end end -- a warm spell at a friend on the floor
						task.wait(0.5)
					elseif d.stage == 1 then
						local e = d.hollowE
						local hx = d.hollow.Position
						W.lookAt(p, hx + V3(0, 3, 0))
						if cl then cl.lookAt(hx + V3(0, 3, 0)) end
						if W.t > hushT[1] and W.t < hushT[2] then continue end
						local me = W.pos(p) - V3(0, 3, 0)
						if danger(me) and not o.clumsy then
							for k = 0, 15 do
								local a = k / 16 * 6.283
								local at = me + V3(math.cos(a), 0, math.sin(a)) * (4 + k % 3 * 2)
								if not danger(at) then W.goTo(p, at, 14, 0.4, 0.8) break end
							end
						elseif math.abs(W.t - tellT) < 0.2 and not o.clumsy then
							tellT = -9
							ward(true)
							task.wait(1.1)
							ward(false)
						elseif M.goalKey == "opening" and e.alive then W.shoot(p, e, 0) end
					elseif d.stage == 2 then
						local best = nil
						for _, e in Combat.enemies do
							if e.alive and e.part:GetAttribute("Model") == "hollow" then
								local fake = verdict(e.part)
								if o.which == "wrong" and d.wrong < 4 then fake = not fake end
								if not fake then best = e end
							end
						end
						if best and i == 1 or best and o.which == "wrong" then
							W.lookAt(p, best:center())
							task.wait(1.5)
							if best.alive then W.shoot(p, best, 0) end
						end
						if math.abs(W.t - tellT) < 0.2 then ward(true) task.wait(0.8) ward(false) end
					elseif d.stage == 3 then
						if T.dbg and W.t > 400 and W.t < 402 then print(p.Name, W.alive(p), d.who, d.breath, ((W.pos(p) - d.hollow.Position) * FLAT).Magnitude, W.root(p).Anchored, ring and ring.t, M.goalKey, W.t) end
						if d.who == p then
							local r = ring and (W.t - ring.t) * ring.speed or 0
							local dist = ((W.pos(p) - d.hollow.Position) * FLAT).Magnitude
							local soon = ring and r < dist + 1 and dist - r < 9
							if o.twig == "bad" and d.falls < 1 then soon = false end
							if o.shout and #W.players > 1 then soon = false end
							if soon then
								if cl then cl.press("Ward", 0.75) else
									W.input(p, "cup", { on = true })
									task.wait(0.75)
									W.input(p, "cup", { on = false })
								end
							else W.goTo(p, d.hollow.Position, 3.4, 6, 0.15) end
						elseif not d.who and p == (W.players[1]) then W.use(p, "twig", { timeout = 6 })
						elseif d.who and o.shout and ring then
							local dist = ((W.pos(d.who) - d.hollow.Position) * FLAT).Magnitude
							local gap = dist - (W.t - ring.t) * ring.speed
							if gap > 0 and gap < 10 then
								if cl then cl.press("Cast", 0.05) else W.input(p, "shout", {}) end
							end
						end
					end
				end
			end) end
		end
	end
end
local function case(name, o, check)
	T.case(name, { map = "Shop6", players = o.players or 1, seed = o.seed or 5, flags = o.flags or {}, day = 40, chapter = 6, thinkTime = 1 }, "finale", setup(o), function(r, W)
		local d = W.mod.live and W.mod.live.data or {}
		if W.stats then T.ok(W.stats.wrong == 0, `the counter's rule settles every caller ({W.stats.wrong} of {W.stats.judged} did not fit)`) end
		for n in W.fxNames or {} do T.ok(fx[n], "FX without a recipe: " .. n) end
		for n in W.soundNames or {} do T.ok(string.find(sounds, "\t" .. n .. " = ", 1, true) or string.find(sounds, "\t" .. n .. "_1 = ", 1, true), "no such sound: " .. n) end
		if check then check(r, W, W.last or d) end
	end, 14)
end
local function keep(W) W.task.spawn(function() while true do W.task.wait(1) if W.mod and W.mod.live then W.last = W.mod.live.data end end end) end
local function wins(r) T.ok(r.success and r.why == "done", "won") T.ok(r.flags.finaleGesture ~= nil, "a gesture was made") end

for _, n in { 1, 2, 4 } do
	case(`no allies, {n}`, { players = n, seed = 10 + n, pre = keep, shout = n == 4 }, function(r, W, d) wins(r) T.ok(d.mistakes == 0 and d.right >= 6, `clean door ({d.right} right, {d.mistakes} wrong)`) T.ok(n < 4 or next(d.shouts), "somebody shouted") end)
	case(`all kind, {n}`, { players = n, seed = 20 + n, flags = { allies = every("kind"), dragonHunt = { last = "pale" } }, pre = keep }, function(r, W, d) wins(r) for _, w in ALL do T.ok(d.came[w] == "kind", w .. " came") end end)
	case(`all wronged, {n}`, { players = n, seed = 30 + n, flags = { allies = every("wronged"), hollowWand = { name = "Best One", core = "phoenix" } }, pre = keep }, function(r, W, d) wins(r) for _, w in ALL do T.ok(d.came[w] == "wronged", w .. " came") end end)
end
case("wrong at every door, 2", { players = 2, seed = 41, door = "wrong", which = "wrong", twig = "bad", gesture = "ask", pre = keep }, function(r, W, d) T.ok(d.mistakes >= 6, "mistakes counted: " .. d.mistakes) T.ok(d.wrongIn > 0 and d.wrongOut > 0, "both kinds") if r.success then T.ok(d.falls >= 1, "the twig went quiet once") end end)
case("nobody answers the door, 2", { players = 2, seed = 42, door = "none", gesture = "point", pre = keep })
case("clumsy with his manners, 1", { players = 1, seed = 43, clumsy = true, pre = keep })
case("nobody does anything, 1", { players = 1, seed = 44, idle = true }, function(r) T.ok(not r.success and (r.why == "down" or r.why == "time"), "a clean failure: " .. r.why) end)
case("all down in the duel, 2", { players = 2, seed = 45, pre = function(W) keep(W) W.task.spawn(function() while not (W.last and W.last.stage == 2) do W.task.wait(0.5) end W.task.wait(4) for _, p in W.players do W.hp[p] = 0 end end) end }, function(r) T.ok(not r.success and r.why == "down", "fails cleanly") T.ok(r.flags.finaleReached == 2, "the next night starts nearer") end)
case("the phoenix lifts them, 2", { players = 2, seed = 46, flags = { allies = { phoenix = "kind" } }, pre = function(W) keep(W) W.task.spawn(function() while not (W.last and W.last.stage == 1) do W.task.wait(0.5) end W.task.wait(4) for _, p in W.players do W.hp[p] = 0 end end) end }, function(r, W, d) wins(r) T.ok(d.came.phoenix == "kind", "it came") end)
case("the carrier leaves, 2", { players = 2, seed = 47, carrier = 1, pre = function(W)
	keep(W)
	W.task.spawn(function()
		while not (W.last and W.last.who) do W.task.wait(0.2) end
		W.task.wait(1)
		W.leave(W.last.who)
	end)
end }, function(r, W) T.ok(#W.players == 1, "one left") end)
case("everyone leaves in the siege, 3", { players = 3, seed = 48, pre = function(W) W.task.delay(40, function() for _, p in table.clone(W.players) do W.leave(p) end end) end }, function(r) T.ok(r.why == "gone", "ends at once") end)
case("leaves while answering, 2", { players = 2, seed = 49, pre = function(W) keep(W) W.task.delay(24, function() W.leave(W.players[2]) end) end }, wins)
case("time out", { players = 1, seed = 50, idle = true, pre = function(W) W.task.spawn(function() while true do W.task.wait(0.5) for _, p in W.players do W.hp[p] = 100 end end end) end }, function(r) T.ok(not r.success and r.why == "time", "the night runs out: " .. r.why) end)
case("second night, 1", { players = 1, seed = 51, flags = { finaleReached = 2, missions = { finale = { n = 0, tries = 2 } } }, pre = keep }, wins)
case("the real client, 1", { players = 1, seed = 52, client = true, flags = { allies = every("kind") }, pre = keep }, wins)
case("the real client, 2, wronged", { players = 2, seed = 53, client = true, shout = true, flags = { allies = every("wronged") }, pre = keep }, wins)
T.done()
