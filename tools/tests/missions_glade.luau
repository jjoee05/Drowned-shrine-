--!nocheck
-- lune run tools/tests/missions_glade   the unicorn's trial: copied, guarded, doubled, given or cut.
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local d = function(W) return W.mod and W.mod.live and W.mod.live.data or {} end
local function answer(o)
	return function(q)
		local ids = {}
		for _, c in q.choices do ids[c.id] = true end
		if ids.cut then return if o.cut then "cut" else "wait" end
		if ids.hand then return o.say end
	end
end
-- o: pick = "real"|"wrong" which one to walk up to, say = "hand"|"away", cut, run, cast, noGuard, sit
local function play(W, o)
	W.hand = {}
	table.insert(W.listeners, function(p, name, kind, x)
		if name == "MissionCue" and kind == "gl_hand" then
			if x.off then W.hand[p] = nil elseif x.at then W.hand[p] = x end
		end
	end)
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).phase do W.task.wait(0.1) end
			while W.mod.live and d(W).phase ~= "end" and not d(W).lost do
				W.task.wait(0.05)
				if not W.alive(p) or o.sit then W.task.wait(0.5) if not p.Parent then return end continue end
				local x = d(W)
				if x.phase == "find" then W.goTo(p, x.uni.Position, 9, 30, 0.5)
				elseif x.phase == "dance" then
					if o.run then W.goTo(p, x.uni.Position + V3(math.sin(W.t) * 25, 0, math.cos(W.t) * 25), 15, 0.5, 0.4) continue end
					if o.cast and not W.casted then W.casted = true W.send(p, "Cast", { origin = W.pos(p) + V3(0, 1.6, 0), dir = V3(0, 0, -1), charge = 0, seq = 1 }) end
					local on = false
					for _, s in x.segs or {} do if s.t <= 1000 + W.t then on = s.on end end
					if on then
						local v = (x.uni.Position - W.pos(p)) * V3(1, 0, 1)
						local side = V3(-v.Z, 0, v.X).Unit
						W.goTo(p, W.pos(p) + (if v.Magnitude > 28 then v.Unit else side * (i % 2 == 0 and 1 or -1)) * 3, 8, 0.5, 0.2)
					end
				elseif x.phase == "guard" and not o.noGuard then
					if o.cast then if not W.fight(p) then W.task.wait(0.2) end
					elseif W.findPrompt("Cut the net") then W.use(p, "Cut the net", { speed = 9 })
					else
						local best, bd = nil, 1e9
						for _, pr in W.prompts do
							if pr.Enabled and pr.Parent and string.find(pr.ActionText, "Tap") then
								local z = (pr.Parent.Position - x.uni.Position).Magnitude + ((pr.Parent:GetAttribute("Bot") or i) ~= i and 100 or 0)
								if z < bd then best, bd = pr, z end
							end
						end
						if best then
							best.Parent:SetAttribute("Bot", i)
							W.use(p, best, { speed = 10.5, timeout = 8 })
						end
					end
				elseif x.phase == "two" and x.fight ~= true then
					if W.fight(p) then continue end
					if i == 1 and o.pick and x.wrong and x.wrong.Parent and not x.verdict then
						local a = o.pick == "real" and x.uni or x.wrong
						for _, pr in W.prompts do if pr.Parent == a and pr.Enabled then W.use(p, pr, { speed = 8, timeout = 12 }) break end end
					end
				elseif W.hand[p] then
					local h = W.hand[p]
					if not h.down then h.down = true W.input(p, "hand", { on = true }) end
					local t = W.now() - h.t0
					W.lookAt(p, h.at + h.side * (0.75 * math.sin(t * 1.15)) + V3(0, 0.42 * math.sin(t * 1.9 + 1), 0))
				end
			end
			while W.mod.live and p.Parent and W.alive(p) do
				if not W.fight(p) then
					local v = (W.markers.Exit.Position - W.pos(p)) * V3(1, 0, 1)
					if v.Magnitude > 5 and W.t > (W.endT or 0) then W.goTo(p, W.markers.Exit, 9, 4, 0.5) else W.task.wait(0.3) end
				end
			end
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_glade", players = k, seed = o.seed or 3, flags = o.flags, answer = answer(o) }, "glade", function(W)
		function W.now() return 1000 + W.t end
		play(W, o)
		if extra then extra(W) end
	end, check)
end
case("glade solo, gentle, sends the wrong one home", 1, { pick = "wrong", say = "away" }, function(r, W)
	T.ok(r.success and r.materials.unicorn_given == 2, "two hairs")
	T.ok(W.flags.allies.unicorn == "kind" and r.flags.unicornTrial.two == "spotted", "remembered")
	T.ok(r.flags.hushedTip and d(W).strikes == 0, "learnt a sign, never frightened it")
	T.ok(#r.awards >= 3, "awards")
end)
case("glade pair, hand to the real one", 2, { pick = "real", say = "hand", seed = 5 }, function(r, W) T.ok(r.success and (r.materials.unicorn_given or 0) >= 1, "a hair") T.ok(W.flags.allies.unicorn == "kind", "friend") end)
case("glade four, hand to the glove", 4, { pick = "wrong", say = "hand", seed = 6 }, function(r, W) T.ok(r.success and r.materials.unicorn_given == 1, "one hair") T.ok(d(W).two == "fooled" and W.dmgTaken >= 16, "it was a glove") end)
case("glade solo, sends the real one away", 1, { pick = "real", say = "away", seed = 7 }, function(r, W) T.ok(d(W).two == "fooled" and d(W).strikes >= 1, "wrong way round") T.ok(r.success, "still forgiven") end)
case("glade solo, cannot decide", 1, { seed = 8 }, function(r, W) T.ok(d(W).two == "fooled", "it decides for you") end)
case("glade solo, scissors", 1, { pick = "wrong", say = "away", cut = true, seed = 9 }, function(r, W) T.ok(r.success and r.materials.unicorn_taken == 2, "taken") T.ok(W.flags.allies.unicorn == "wronged", "wronged") end)
case("glade pair, scissors", 2, { pick = "real", say = "hand", cut = true, seed = 4 }, function(r, W) T.ok(r.success and r.materials.unicorn_taken == 2, "taken") end)
case("glade solo, always running", 1, { run = true }, function(r, W) T.ok(not r.success and d(W).lost and r.why == "done", "it leaves, and so do we, " .. W.took) end)
case("glade solo, wand out once, blasts the bushes", 1, { cast = true, pick = "wrong", say = "away", seed = 3 }, function(r, W) T.ok(d(W).strikes >= 1, "frightened") T.ok(r ~= nil, "ends") end)
case("glade solo, lets the bushes come", 1, { noGuard = true, pick = "wrong", say = "away", seed = 3 }, function(r, W) T.ok(d(W).strikes >= 1, "netted, " .. d(W).strikes) end)
case("glade solo, comes back after the scissors", 1, { pick = "wrong", say = "away", seed = 12, flags = { allies = { unicorn = "wronged" }, unicornTrial = { n = 1 } } }, function(r, W) T.ok(r.success and W.flags.allies.unicorn == "kind" and r.flags.unicornTrial.n == 2, "forgiven") end)
case("glade, nobody moves", 2, { sit = true }, function(r) T.ok(not r.success and r.why == "time", "dawn") end)
case("glade, partner quits at the water", 2, { pick = "real", say = "hand", seed = 5 }, function(r) T.ok(r.success, "the other finishes") end, function(W) W.task.spawn(function() while d(W).phase ~= "two" do W.task.wait(0.3) end W.task.wait(2) W.leave(W.players[2]) end) end)
case("glade, the one with the hand out quits", 2, { pick = "real", say = "hand", seed = 5 }, function(r) T.ok(r.success, "it tries the other") end, function(W)
	W.task.spawn(function() while true do W.task.wait(0.2) for p in W.hand or {} do W.task.wait(1) W.leave(p) return end end end)
end)
case("glade, one is down from the start", 2, { pick = "wrong", say = "away", seed = 5 }, function(r) T.ok(r.success, "the other carries on") end, function(W) W.hp[W.players[2]] = 0 end)
case("glade, all down", 3, { pick = "wrong", say = "hand", seed = 5 }, function(r) T.ok(not r.success and r.why == "down", "ends") T.ok(r.materials.moonwater == 2, "paid for the guarding") end, function(W) W.task.spawn(function() while d(W).phase ~= "two" do W.task.wait(0.5) end for _, p in W.players do W.hp[p] = 0 end end) end)
case("glade, everyone leaves", 3, {}, function(r, W) T.ok(r.why == "gone" and W.took < 25, "ends at once") end, function(W) W.task.delay(18, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
for _, o in { { pick = "wrong", say = "away", seed = 3 }, { pick = "wrong", say = "hand", cut = true, noGuard = true, seed = 6 } } do
	case("glade through the real client, " .. o.say, 1, o, function(r, W) T.ok(r.success, "wins") T.ok(W.heard, "the client held out a hand") end, function(W)
		local cl = W.client(W.players[1])
		local send, look = W.input, W.look
		function W.look(p, dir) cl.look = dir.Unit end
		function W.input(p, kind, v)
			if kind == "hand" then
				W.heard = true
				if v.on then cl.controls.pressed:Fire("Cast") else cl.controls.released:Fire("Cast", 0.5) end
			else send(p, kind, v) end
		end
	end)
end
T.done()
