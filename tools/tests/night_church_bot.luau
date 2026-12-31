--!nocheck
-- Bots for the Drowned Bell, for tools/tests/missions_church and tools/night_church_film. Owner: nights.
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
local seqs = 0
local function press(W, p, v)
	seqs += 1
	v.seq = seqs
	W.input(p, "pt", v)
end
local d = function(W) return W.mod.live and W.mod.live.data or {} end
local function flat(a, b) return ((a - b) * FLAT).Magnitude end
-- the bell furthest from me; the nearest dry stone or place in the middle to a thing
local function farBell(W, p)
	local best, bd = 1, -1
	for i = 1, 4 do local dd = flat(W.markers["Bell" .. i].Position, W.pos(p)) if dd > bd and dd < 92 then best, bd = i, dd end end
	return best
end
local function stone(W, at)
	local best, bd = nil, 1e9
	for i = 1, 6 do local q = W.markers["Dry" .. i].Position local dd = flat(q, at) if dd < bd then best, bd = q, dd end end
	return best, bd
end
-- o: quiet (walks) or not (runs), nobell = never rings to be safe
local function play(W, o, cl)
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).P do W.task.wait(0.1) end
			local speed = if o.loud then 15 else 7.5
			W.goTo(p, W.markers.Dry1, 14, 2, 20)
			local function hit(id, at)
				if cl and cl[p] then
					cl[p].lookAt(at)
					W.task.wait(0.08)
					cl[p].press("Cast", 0.05)
				else press(W, p, { id = id }) end
			end
			while W.mod.live and W.alive(p) and not d(W).free do
				W.task.wait(0.15)
				local x = d(W)
				local P = x.P
				if x.phase == "loose" then
					local best, bd = nil, 1e9
					for id, q in P.list do if q.kind == "scale" and q.on ~= false then local dd = flat(q.actor.Position, W.pos(p)) if dd < bd then best, bd = id, dd end end end
					if best then
						local q = P.list[best]
						local at = stone(W, q.actor.Position)
						if x.S.mode ~= "bell" and not o.nobell and flat(x.S.a.Position, q.actor.Position) < 45 then
							local b = farBell(W, p)
							hit("b" .. b, W.markers["Bell" .. b].Position + V3(0, 5, 1))
							W.task.wait(0.7)
						end
						if flat(at, q.actor.Position) < 22 then W.goTo(p, at, speed, 1.5, 9) end
						if x.S.mode == 'strike' then W.goTo(p, W.pos(p) + V3(-9 * math.sign(W.pos(p).X - W.origin.X + 0.1), 0, 4), 15, 1, 1.5) W.task.wait(1) elseif o.nobell ~= true and x.S.mode ~= 'bell' and flat(x.S.a.Position, q.actor.Position) < 45 then W.task.wait(0.1) elseif (P.pos(q) - W.pos(p)).Magnitude < 27 then hit(best, P.pos(q)) W.task.wait(0.42)
						else W.goTo(p, q.actor.Position, speed, 16, 3) end
					end
				else
					if x.wave then -- up on the nearest stone, and stay there
						if o.wet then W.task.wait(0.1) else W.goTo(p, stone(W, W.pos(p)), 15, 1.5, 3) W.task.wait(0.1) end
					elseif x.S.mode ~= "bell" and i == 1 then
						local b, bd = 1, 1e9
						for k = 1, 4 do local dd = flat(W.markers["Bell" .. k].Position, W.pos(p)) if dd < bd then b, bd = k, dd end end
						hit("b" .. b, W.markers["Bell" .. b].Position + V3(0, 5, 1))
						W.task.wait(0.8)
					elseif x.S.up then
						local at = x.S.a.Position + V3(0, 9, 0)
						if (at - W.pos(p)).Magnitude > 55 then W.goTo(p, stone(W, x.S.a.Position), speed, 2, 4) else hit("wild", at) W.task.wait(0.35) end
					end
				end
			end
			local seen, slip = nil, o.slip or 0 -- it sings: ring it back
			while W.mod.live and W.alive(p) and d(W).phase ~= "ask" do
				W.task.wait(0.1)
				local x = d(W)
				if x.song and i == 1 or (x.song and #W.players > 1 and not W.players[1].Parent) then
					local st = stone(W, W.origin + V3(0, 0, -14))
					if flat(st, W.pos(p)) > 6 then W.goTo(p, st, 12, 2, 6) end
					local n = x.tune[x.at + 1]
					if slip > 0 then slip -= 1 n = n % 4 + 1 end
					local at0 = x.at
					hit("b" .. n, W.markers["Bell" .. n].Position + V3(0, 5, 1))
					local t = W.t
					while d(W).at == at0 and d(W).song and W.t - t < 1.2 do W.task.wait(0.05) end
				end
			end
		end)
	end
end
return { play = play, d = d, press = press, stone = stone, flat = flat }
