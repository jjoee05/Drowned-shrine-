--!nocheck
-- lune run tools/tests/missions_bridge   four ways over (or under) the bridge, being remembered, being caught, being late.
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local d = function(W) return W.mod and W.mod.live and W.mod.live.data or {} end
-- answers menus by `way`, riddles by looking the answer up
local Rid
local function answer(o)
	return function(q)
		local ids = {}
		for _, c in q.choices do ids[c.id] = c.text end
		if ids.o1 then
			for _, r in Rid.list do
				if r.q == q.text then
					for id, t in ids do if (t == r.options[r.answer]) == (not o.dim) then return id end end
				end
			end
		end
		if ids.gift then return "gift" end
		if ids.yes then return o.cut and "yes" or "no" end
		if ids.grab then return o.grab and "grab" or "sorry" end
		if ids.sorry and not o.rude then return "sorry" end
		if o.ask and ids.who then return "who" end
		if o.way == "jam" then return ids.jam and "jam" or ids.berries and "berries" or "nothing" end
		if o.way == "sneak" and not o.grabbed then return "bye" end
		return "riddle"
	end
end
local function play(W, o)
	Rid = W.require("src/shared/Story/Riddles.luau")
	W.pull, W.ear = {}, {}
	table.insert(W.listeners, function(p, name, kind, x)
		if name ~= "MissionCue" then return end
		if kind == "br_pull" then
			W.pull[p] = W.pull[p] or {}
			for k, v in x do W.pull[p][k] = v end
			if x.on == true then W.pull[p].k = 0 end
		end
		if kind == "br_ear" then W.ear[p] = x end
		if kind == "br_snore" then W.snore = x end
	end)
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).phase do W.task.wait(0.1) end
			while W.mod.live and not d(W).done do
				W.task.wait(0.05)
				if not W.alive(p) then return end
				local x = d(W)
				local pol = x.polite
				if x.phase == "watch" and pol then
					if o.blink and W.t % 5 < 3.4 then W.look(p, V3(0, 0, 1)) else W.lookAt(p, pol.Position + V3(0, 3, 0)) end
				elseif x.fought and W.fight(p) then
				elseif W.findPrompt("Let down") and i == 1 then if o.help then W.use(p, "Let down", { timeout = 12 }) end
				elseif o.way == "ropes" and not x.fought then
					if i == 1 and not W.use(p, "Cut the rope", { timeout = 12 }) then W.task.wait(0.5) end
				elseif x.phase == "nap" and o.way == "sneak" and i == 1 then
					W.look(p, V3(0, 0, 1))
					if W.pull[p] and W.pull[p].on then
						local want = W.pull[p].k < 0.7
						if want ~= W.on then W.on = want W.input(p, "strain", { on = want }) end
					elseif W.pos(p).Y > -5 then W.use(p, "Climb down", { timeout = 15 }) W.on = nil
					elseif x.whiskers >= (o.want or 1) then W.use(p, "Climb back up", { timeout = 60, speed = o.loud and 16 or 3.2 })
					else
						-- round the jars, near the wall, only in the snore
						local s = math.sin((W.t + 1000 - W.snore.t0) / W.snore.period * 2 * math.pi)
						local to = W.markers.Under3.Position
						local e = W.markers.Under1.Position
						if o.loud then W.goTo(p, to, 15, 4, 1) else
							if s > -0.2 then
								if W.pos(p).X > to.X + 7 then W.goTo(p, V3(W.pos(p).X - 3, to.Y, math.abs(W.pos(p).X - e.X) < 2.5 and e.Z or e.Z + 5.6), 4, 0.8, 0.3) else W.goTo(p, to, 4, 5, 0.3) end
							else W.task.wait(0.2) end
						end
						if (W.pos(p) - to).Magnitude < 8 then W.use(p, "Take hold", { timeout = 3, stay = true }) W.on = nil end
					end
				elseif o.way == "jam" and x.berries < 3 and W.findPrompt("bilberries") then W.use(p, "bilberries", { timeout = 25 })
				elseif x.phase == "talk" and i == 1 then
					if o.ask and not x.noticed then
						W.goTo(p, W.markers.BridgeA.Position, 12, 3, 12)
						for _ = 1, 18 do W.lookAt(p, x.polite.Position + V3(0, 3, 0)) W.task.wait(0.1) end
					end
					W.use(p, "good evening", { timeout = 20 })
				elseif x.phase == "nap" and o.guard and i == 2 and pol then W.goTo(p, W.markers.BridgeA.Position, 12, 3, 10) W.lookAt(p, pol.Position + V3(0, 3, 0))
				end
			end
			if o.pick and i == 1 then W.task.wait(0.8) end
			if W.findPrompt("Take a bundle") and i == 1 and o.pick then W.use(p, "Take a bundle", { timeout = 30 }) end
			W.goTo(p, W.markers.Exit, 14, 4, 60)
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_bridge", players = k, seed = o.seed or 3, flags = o.flags, answer = answer(o) }, "bridge", function(W)
		play(W, o)
		if o.jars then W.state.data.materials.jam = o.jars end
		if extra then extra(W) end
	end, check)
end
case("bridge solo, riddles, asks who that is", 1, { way = "riddle", ask = true }, function(r, W)
	T.ok(r.success and r.materials.whisker_given == 2, "three right")
	T.ok(W.flags.allies.troll == "kind", "friend")
	T.ok(d(W).held and not d(W).crossed, "held the bridge")
	T.ok(r.flags.hushedTip and r.flags.hushedTip.sign, "learnt a sign")
	T.ok(r.flags.grumbold.n == 1 and #r.flags.grumbold.used == 3, "remembers the riddles")
end)
case("bridge pair, dim and restless", 2, { way = "riddle", dim = true, blink = true, seed = 5 }, function(r, W) T.ok(r ~= nil and not r.success, "no whisker for nothing") T.ok(r.flags.grumbold.n == 1, "but he remembers you") end)
case("bridge trio, clever but they look away", 3, { way = "riddle", blink = true, seed = 6 }, function(r, W) T.ok(r.success, "still friends") T.ok(d(W).crossed and r.flags.politeCrossed == 3, "somebody got over") end)
case("bridge solo, jam from the shop", 1, { way = "jam", jars = 2 }, function(r, W) T.ok(r.success and r.materials.whisker_given == 1, "whisker") T.ok(W.state.data.materials.jam == 1, "one jar spent, " .. tostring(W.state.data.materials.jam)) end)
case("bridge four, jam in a hat", 4, { way = "jam", pick = true, seed = 7 }, function(r, W) T.ok(r.success, "whisker") T.ok(W.flags.allies.troll == "kind", "friend") T.ok((W.given.willow or 0) >= 1, "a bundle for visitors") end)
case("bridge solo, sneaks well", 1, { way = "sneak", want = 1 }, function(r, W) T.ok(r.success and (r.materials.whisker or 0) >= 1, "stole it") T.ok(W.flags.allies.troll == "wronged", "wronged") end)
case("bridge pair, one sneaks, one keeps watch", 2, { way = "sneak", want = 2, guard = true, seed = 4 }, function(r, W) T.ok(r.success, "stole it") T.ok(not d(W).crossed, "nobody got over") end)
case("bridge solo, sneaks like a horse, says sorry", 1, { way = "sneak", loud = true, seed = 4 }, function(r, W) T.ok(d(W).way ~= "sneak", "caught") end, nil)
case("bridge solo, caught and snatches", 1, { way = "sneak", loud = true, grab = true, seed = 4 }, function(r, W) T.ok(r.success and r.materials.whisker >= 1, "has it") T.ok(W.flags.allies.troll == "wronged", "wronged") T.ok(W.dmgTaken >= 15, "it hurt") end)
case("bridge pair, cuts the ropes, helps him out", 2, { way = "ropes", cut = true, help = true, seed = 8 }, function(r, W) T.ok(r.success and r.materials.whisker == 2, "whiskers in the knots") T.ok(W.flags.allies.troll == "wronged" and r.flags.grumbold.mended, "wronged, a bit mended") T.ok(d(W).fought, "what he kept out") end)
case("bridge solo, cuts the ropes", 1, { way = "ropes", cut = true, seed = 9 }, function(r, W) T.ok(r.success, "survives it") end)
case("bridge solo, thinks better of the rope", 1, { way = "ropes", seed = 9 }, function(r, W) T.ok(not d(W).fought, "nothing falls") end)
case("bridge solo, comes back to say sorry", 1, { way = "riddle", flags = { allies = { troll = "wronged" }, grumbold = { n = 1, crossed = 1, used = { "hole", "echo" } } }, seed = 11 }, function(r, W)
	T.ok(r.success and W.flags.allies.troll == "kind", "forgiven")
	T.ok(r.flags.grumbold.n == 2 and #r.flags.grumbold.used == 5, "new riddles, " .. #r.flags.grumbold.used)
end)
T.case("bridge, nobody says a word", { map = "Area_bridge", players = 2, seed = 4 }, "bridge", function(W) W.bot(W.players[1], function(p) while W.mod.live do W.look(p, V3(0, 0, 1)) W.look(W.players[2], V3(0, 0, 1)) W.task.wait(0.2) end end) end, function(r, W) T.ok(not r.success and r.why == "time", "dawn") T.ok(d(W).crossed, "and somebody crossed while he slept") end)
case("bridge, partner quits in the watch", 2, { way = "riddle", seed = 3 }, function(r) T.ok(r.success, "the other one finishes") end, function(W)
	W.task.spawn(function() while d(W).phase ~= "watch" do W.task.wait(0.5) end W.task.wait(3) W.leave(W.players[2]) end)
end)
case("bridge, the plucker quits with his hands full", 2, { way = "sneak", seed = 3 }, function(r, W) T.ok(r ~= nil, "ends") end, function(W)
	W.task.spawn(function()
		while true do
			W.task.wait(0.1)
			for p, x in W.pull or {} do if x.on then W.leave(p) return end end
		end
	end)
end)
case("bridge, all down under the bridge", 2, { way = "ropes", cut = true, seed = 3 }, function(r, W) T.ok(r.why == "down" and not r.success, "ends") end, function(W)
	W.task.spawn(function() while not d(W).fought do W.task.wait(0.5) end for _, p in W.players do W.hp[p] = 0 end end)
end)
case("bridge, everyone leaves", 3, { way = "riddle", seed = 3 }, function(r, W) T.ok(r.why == "gone" and W.took < 25, "ends at once") end, function(W) W.task.delay(18, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
-- the real client code runs beside the bot: strain, ear trumpet, ropes, the falling bridge
for _, o in { { way = "sneak", want = 2, seed = 4 }, { way = "ropes", cut = true, help = true, seed = 8 }, { way = "riddle", seed = 3, blink = true } } do
	case("bridge through the real client, " .. o.way, 1, o, function(r, W)
		T.ok(r.success, "wins")
		if o.way == "sneak" then T.ok(W.heard and W.heard.strain, "the client pulled") end
	end, function(W)
		local cl = W.client(W.players[1])
		local send, look = W.input, W.look
		function W.look(p, dir) cl.look = dir.Unit end
		function W.input(p, kind, v) -- the button instead of the message
			if kind == "strain" then
				W.heard = { strain = true }
				if v.on then cl.controls.pressed:Fire("Cast") else cl.controls.released:Fire("Cast", 0.5) end
			else send(p, kind, v) end
		end
	end)
end
T.done()
