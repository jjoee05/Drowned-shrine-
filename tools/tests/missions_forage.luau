--!nocheck
-- lune run tools/tests/missions_forage   the quiet night in every area: pickers, still people, the odd thing judged right and wrong, the thing that comes to the lantern.
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local d = function(W) return W.mod and W.mod.live and W.mod.live.data or {} end
-- o: judge = "right" | "wrong" | nil (never goes near)   still = waits for the crow   n = how many things to pick
local function play(W, o)
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).thing do W.task.wait(0.1) end
			if o.odd and d(W).odd.id ~= o.odd then W.skip = true end
			local got, bad = 0, {}
			if o.still and i == 1 then
				local crow
				for _, a in W.tagged("Actor") do if a.Name == "crow" then crow = a end end
				W.goTo(p, function() return crow.Parent and crow.Position end, 5, 11, 60)
				for _ = 1, 160 do W.task.wait(0.1) if d(W).friend then break end end
			end
			if o.judge and i == 1 then
				local t = d(W).thing.Position
				W.goTo(p, t, 12, 7, 60)
				for _ = 1, 3 do
					local pr
					for _, q in W.prompts do if q.Parent and (q.Parent.Position - t).Magnitude < 3 and q.ObjectText == d(W).odd.object then pr = q end end
					if pr then W.use(p, pr, { stay = true }) end
					W.task.wait(3.2)
				end
			end
			while got < (o.n or 40) and W.mod.live do
				local pr, bd = nil, 1e9
				for _, q in W.prompts do
					if q.Enabled and q.Parent and (bad[q] or 0) < 2 and not (d(W).odd and q.ObjectText == d(W).odd.object) then
						local r = (q.Parent.Position - W.pos(p)).Magnitude + (i - 1) * 7 % 11
						if r < bd then pr, bd = q, r end
					end
				end
				if not pr then break end
				if W.use(p, pr, { timeout = 40, speed = 10 }) then got += 1 else bad[pr] = (bad[pr] or 0) + 1 end
				W.task.wait(0.3)
			end
			-- home, looking at the ground
			W.look(p, V3(0, -1, 0.05))
			W.task.spawn(function() while W.mod.live and p.Parent do W.look(p, V3(0, 0, 1)) W.task.wait(0.3) end end)
			W.goTo(p, W.markers.Exit, 12, 4, 90)
			W.lookAt(p, W.markers.Arrive1.Position)
		end)
	end
end
local function case(n, k, o, check, extra)
	local W0
	T.case(n, { map = o.map or "Area_oak", players = k, seed = o.seed or 3, flags = o.flags, answer = function(q)
		local x = d(W0)
		return (x.wrong == (o.judge == "right")) and "write" or "leave"
	end }, "forage", function(W)
		W0 = W
		play(W, o)
		if extra then extra(W) end
	end, check, 5)
end
for i, a in { "Area_oak", "Area_wood", "Area_bridge", "Area_glade", "Area_church", "Area_cliffs", "Area_mountain" } do
	if a ~= "Area_bridge" then case("forage solo, " .. a, 1, { map = a, judge = "right", seed = 20 + i }, function(r, W) T.ok(r.success and d(W).n >= 6, "a bag, " .. tostring(d(W).n)) T.ok(d(W).judged == true, "judged " .. d(W).odd.id) end) end
end
case("forage four, Area_bridge", 4, { map = "Area_bridge", judge = "wrong", seed = 31 }, function(r, W) T.ok(r.success, "a bag") T.ok(d(W).judged == false, "judged wrong") end)
-- every odd thing, honest and not, judged both ways
local kinds = { "scarecrow", "fire", "boots", "cat", "candle", "lantern", "stool", "coach" }
local tally = { [true] = 0, [false] = 0 }
for i, id in kinds do
	local seen = {}
	for _, k in kinds do if k ~= id then table.insert(seen, k) end end
	for s = 1, 2 do
		case("forage odd " .. id .. " " .. s, 1, { judge = s == 1 and "right" or "wrong", flags = { oddSeen = seen }, seed = i * 13 + s * 5, n = 2, map = "Area_wood" }, function(r, W)
			T.ok(d(W).odd.id == id, "drew " .. d(W).odd.id)
			T.ok(d(W).judged == (s == 1), "judged " .. tostring(d(W).judged))
			T.ok(r.flags.oddNote and r.flags.oddNote.wrong == d(W).wrong, "noted")
			tally[d(W).wrong] += 1
			if d(W).wrong and s == 2 then T.ok(r.flags.followed ~= nil or d(W).came == nil, "may come along") end
		end)
	end
end
case("forage solo, stands still for the crow", 1, { still = true, seed = 9 }, function(r, W) T.ok((d(W).friend or 0) >= 1, "the crow approves") end)
local came = 0
for s = 1, 6 do case("forage solo, never looks at the odd thing " .. s, 1, { seed = 40 + s, map = "Area_wood" }, function(r, W) T.ok(r.success, "a bag") if r.flags.followed then came += 1 end end) end
T.ok(#require("@lune/process").args > 0 or came >= 1, "something came to the lantern in " .. came .. " of 6")
T.ok(#require("@lune/process").args > 0 or (tally[true] > 3 and tally[false] > 3), "a fair mix: " .. tally[true] .. " wrong, " .. tally[false] .. " honest")
case("forage, a partner leaves at the odd thing", 2, { judge = "right", seed = 5 }, function(r) T.ok(r.success, "the other goes on") end, function(W) W.task.delay(14, function() W.leave(W.players[1]) end) end)
T.case("forage, nobody bends down", { map = "Area_oak", players = 2, seed = 4 }, "forage", function() end, function(r) T.ok(not r.success and r.why == "time", "dawn") end)
case("forage, everyone leaves", 2, { seed = 5 }, function(r, W) T.ok(r.why == "gone" and W.took < 20, "ends at once") end, function(W) W.task.delay(15, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
for i, id in kinds do -- the real client draws every one of them, both ways
	local seen = {}
	for _, k in kinds do if k ~= id then table.insert(seen, k) end end
	for s = 1, 2 do
		case("forage client " .. id .. " " .. s, 1, { judge = i % 2 == 0 and "right" or nil, still = i == 1, n = i > 5 and 20 or 4, flags = { oddSeen = seen }, seed = i * 13 + s * 5 }, function(r, W) T.ok(r.success, "a bag") end, function(W)
			local cl = W.client(W.players[1])
			W.look = function(_, dir) cl.look = dir.Unit end
		end)
	end
end
T.done()
