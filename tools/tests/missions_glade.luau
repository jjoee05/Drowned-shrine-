--!nocheck
-- lune run tools/tests/missions_glade [case] [talk]   The Unicorn: through the server with bots that fly by the same sums, then through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local d = function(W) return W.mod.live and W.mod.live.data or {} end
local function play(W, o)
	local Sky, NW, WM = W.require("src/shared/night_sky.luau"), W.require("src/shared/NightWand.luau"), W.require("src/shared/WandMath.luau")
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).unis do W.task.wait(0.1) end
			W.task.wait(0.8 + i * 0.3)
			if not (o.shy and i == 2) then W.input(p, "draw", {}) end
			while W.mod.live and not d(W).rode do W.task.wait(0.05) end
			if not W.mod.live then return end
			local w = WANDS[o.with or "ash"]
			local st, wd, out, n = Sky.new(d(W).lay), Sky.wand(NW.of(w, WM.combat(w))), {}, 0
			while W.mod.live and W.alive(p) and not st.done do
				local dt = W.task.wait(0.05)
				local x = d(W)
				if not x.lay then continue end
				local inp = if o.dull then { x = 0, y = 0, hold = true } else Sky.pilot(st, x.lay, o.skill)
				if o.slow and i == 2 then inp.hold = false end
				if o.bad then st.L = 0 end
				for _ = 1, 3 do Sky.step(st, x.lay, inp, wd, dt / 3, out) end
				n += 1
				if n % 2 == 0 then W.input(p, "at", { s = st.s, x = st.x, y = st.y, vx = st.vx, vy = st.vy, v = st.v, h = st.hold, L = st.L }) end
				for _, e in out do
					if e[1] == "fell" then W.input(p, "fell", {}) end
					if e[1] == "moon" then W.input(p, "done", { n = st.n, all = #x.lay.stars, rings = st.rings, fine = st.fine, caught = st.caught, best = st.best }) end
				end
				table.clear(out)
			end
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_glade", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "glade", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, check)
end
for i, w in { "twig", "ash", "oak", "whisker", "serpent", "tempest", "cinder" } do
	case("glade solo with " .. w, 1, { with = w, seed = i }, function(r, W)
		T.ok(r.success and r.materials.unicorn_given == 2 and r.materials.moonwater == 2, "two hairs")
		T.ok(W.flags.allies and W.flags.allies.unicorn == "kind", "a friend")
		T.ok(W.took > 80 and W.took < 150, "a good length " .. W.took)
	end)
end
case("glade solo, wobbly", 1, { skill = 0.4, seed = 5 }, function(r) T.ok(r.success, "gets there") end)
case("glade solo, no light at all", 1, { bad = true, seed = 5 }, function(r, W) T.ok(not r.success and r.materials.moonwater == 1, "down in the pool, with a bottle of it") end)
case("glade trio", 3, { skill = 0.8, seed = 6 }, function(r) T.ok(r.success, "together") end)
case("glade four, one shy, one slow", 4, { seed = 6, shy = true, slow = true }, function(r, W) T.ok(r.success and W.took < 170, "nobody is waited for too long " .. W.took) end)
case("glade, nobody plays", 2, { nobody = true, seed = 4 }, function(r, W) T.ok(not r.success, "no hair") T.ok(W.took < 260, "it ends " .. W.took) end)
case("glade, one leaves in the sky", 2, { seed = 9 }, function(r) T.ok(r.success, "the other gets there") end, function(W) W.task.delay(25, function() W.leave(W.players[2]) end) end)
case("glade, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
for i, w in { "twig", "ash", "cinder" } do
	T.case("glade through the real client, " .. w, { map = "Area_glade", players = if i == 3 then 2 else 1, seed = 10 + i, wand = WANDS[w] }, "glade", function(W)
		W.map.Parent:SetAttribute("NightPilot", true)
		for _, p in W.players do
			local cl = W.client(p)
			cl.camera.yaw, cl.camera.pitch = 0, 0
			cl.camera.turn = function(y, q) cl.camera.yaw += y cl.camera.pitch += q end
			W.bot(p, function()
				while not d(W).unis do W.task.wait(0.1) end
				W.task.wait(1)
				cl.press("Cast", 1.6)
			end)
		end
	end, function(r, W)
		T.ok(r.success and (d(W).best or 0) > 0.4, "to the moon with " .. math.floor((d(W).best or 0) * 100) .. "% of the stars")
	end)
end
T.done()
