--!nocheck
-- Bots that fight the Dragon, for tools/tests/missions_dragon and tools/night_dragon_film. Owner: nights.
local fs = require("@lune/fs")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
local d = function(W) return W.mod.live and W.mod.live.data or {} end
local Ride = require("@lune/luau").load(fs.readFile("src/shared/night_dragon.luau"), { environment = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame }, { __index = _G }), injectGlobals = true })()
-- o: skill = share of warnings it dodges (and of sweeps it hides from, and rolls it holds on through)   aim = share of shots at the chest that hit the chest   still   nobody
local function play(W, o, clients)
	local tells, balls = {}, {}
	table.insert(W.listeners, function(p, n, k, x)
		if n ~= "MissionCue" or p ~= W.players[1] then return end
		if k == "ebolt" then balls[x.id] = x elseif k == "eboltEnd" then balls[x.id] = nil elseif k == "tell" and x.at then tells[x] = W.t + x.time x.skip = {} elseif k == "dr_lane" then local y = { shape = "line", at = x.from, dir = x.dir, len = x.len, width = x.width, r = 0, skip = {} } tells[y] = W.t + x.time end
	end)
	local s = 17
	local function dice() s = s * 48271 % 2147483647 return s / 2147483647 end
	local function danger(p, at)
		for x, till in tells do
			if till < W.t then tells[x] = nil continue end
			if x.skip[p] == nil then x.skip[p] = dice() > (o.skill or 0.8) end
			if x.skip[p] then continue end
			local v = (at - x.at) * FLAT
			if x.shape == "line" then
				local dir = (x.dir * FLAT).Unit
				local al = v:Dot(dir)
				local side = v - dir * al
				if al > -3 and al < x.len + 2 and side.Magnitude < x.width / 2 + 2 then return if side.Magnitude > 0.3 then side.Unit else V3(-dir.Z, 0, dir.X) end
			elseif x.shape == "cone" then
				if v.Magnitude < x.r + 2 and (v.Magnitude < 2 or v.Unit:Dot((x.dir * FLAT).Unit) > (x.cos or 0.6) - 0.1) then return V3(-v.Unit.Z, 0, v.Unit.X) end
			elseif v.Magnitude < x.r + 2 then return if v.Magnitude > 0.3 then v.Unit else V3(1, 0, 0) end
		end
		return nil
	end
	local mid = W.markers.Arena.Position
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).F do W.task.wait(0.1) end
			local cl = clients and clients[p] -- it leans by itself: the same thumb the player uses
			local function lean(t)
				local x = d(W)
				local plan = x.plan
				if not plan then return 0 end
				x.sp = x.sp or Ride.sparks(plan)
				for i, s in x.sp do
					if t > s.t - s.run and t < s.t + 0.15 then
						x.lk = x.lk or {}
						local key = p.UserId .. "," .. i
						if x.lk[key] == nil then x.lk[key] = dice() < (o.skill or 0.8) end
						if not x.lk[key] then return s.lanes[1] end
						for _, free in { 0, -1, 1 } do if not table.find(s.lanes, free) then return free end end
					end
				end
				return 0
			end
			if cl then W.task.spawn(function() while W.mod.live do local m = cl.mission and cl.mission.live if m then m.lean = lean end W.task.wait(0.5) end end) end
			W.task.spawn(function() -- the ward, in time or not
				while W.mod.live do
					W.task.wait(0.02)
					if not p.Character then return end
					for id, b in balls do
						local pos = b.from + b.dir * b.speed * (1000 + W.t - b.t0)
						local far = (W.pos(p) - pos).Magnitude
						if far < b.speed * 0.2 and not b.seen then
							b.seen = true
							if dice() < (o.skill or 0.8) * 0.9 and W.alive(p) then
								W.lookAt(p, b.from)
								local function ward(on) if cl then cl.controls[on and "pressed" or "released"]:Fire("Ward", 0.4) else W.send(p, "Ward", on) end end
								ward(true)
								W.task.wait(0.4)
								ward(false)
							end
						end
					end
				end
			end)
			while W.mod.live and W.mod.live.data.F do
				W.task.wait(0.05)
				if not W.mod.live then return end
				local x, me = d(W), W.pos(p)
				if o.still or not W.alive(p) then W.task.wait(1) continue end
				local F = x.F
				if F.phase == "sleep" then W.goTo(p, mid + V3(i * 6 - 12, 0, 50), 14, 4, 20) W.task.wait(0.2) continue end
				local run = danger(p, me - V3(0, 3, 0))
				if run then W.goTo(p, me + run * 12, 15, 1, 0.45) continue end
				if F.phase == "down" then W.goTo(p, x.a.Position, 14, 7, 1) continue end
				if F.phase == "ride" then
					local plan = x.plan
					if not plan then continue end
					local c = clients and clients[p]
					local t = 1000 + W.t - plan.t0
					local busy = false
					for i, q in Ride.rolls(plan) do
						if t > q.t - 0.9 and t < q.t + q.time then
							busy = true
							x.sk = x.sk or {}
							local key = p.UserId .. "," .. i
							if x.sk[key] == nil then x.sk[key] = dice() < (o.skill or 0.8) end
							if x.sk[key] then
								if c then c.press("Cast", q.time + 0.9) W.task.wait(q.time + 1) else
									W.input(p, "hold", { on = true })
									W.task.wait(q.time + 0.9)
									W.input(p, "hold", { on = false })
								end
							else W.task.wait(q.time + 1) end
							break
						end
					end
					if busy then continue end
					for i, s in (x.sp or Ride.sparks(plan)) do -- without a client nobody burns by himself
						x.sp = x.sp or Ride.sparks(plan)
						if not c and t > s.t and t < s.t + 0.5 then
							x.bk = x.bk or {}
							if x.bk[i .. p.Name] == nil then x.bk[i .. p.Name] = true if dice() > (o.skill or 0.8) then W.input(p, "burn", { i = i }) end end
						end
					end
					for _, b in Ride.beats(plan) do
						if b > t + 0.05 and b < t + 1 then
							W.task.wait(b - t + (if dice() < (o.skill or 0.8) then 0 else 0.22))
							if c then c.press("Cast", 0.08) else W.input(p, "beat", { t = 1000 + W.t - plan.t0 }) end
							break
						end
					end
					continue
				end
				if F.fill and F.phase == "foot" and not (o.hide) then -- it breathes in: at its chest
					W.lookAt(p, F.e:center())
					W.shoot(p, F.e, 0, if dice() < (o.aim or 0.7) then "wound" else nil)
					continue
				end
				if F.sweep and F.phase == "foot" then -- behind the nearest rock, on the far side from its mouth
					x.dk = x.dk or {}
					local key = p.UserId .. "," .. (x.sweeps or 0)
					if x.dk[key] == nil then x.dk[key] = dice() < (o.skill or 0.8) end
					if x.dk[key] then
						local best, bd = nil, 1e9
						for _, k in x.rocks do
							if not k.out then
								local v = ((k.at - F.sweep.from) * FLAT).Unit
								local at = k.at + v * (k.r + 4)
								local dd = ((at - me) * FLAT).Magnitude
								if dd < bd then best, bd = at, dd end
							end
						end
						if best then W.goTo(p, best, 16, 1, 1.2) continue end
					end
				end
				if F.e and F.e.alive then
					local dist = ((me - x.a.Position) * FLAT).Magnitude
					if dist > 70 and F.phase == "foot" then W.goTo(p, x.a.Position, 14, 50, 1) else
						W.lookAt(p, F.e:center())
						W.shoot(p, F.e, 0, if dice() < (o.aim or 0.7) then "wound" else nil)
					end
				else W.task.wait(0.2) end
			end
		end)
	end
end
return { play = play, d = d, Ride = Ride }
