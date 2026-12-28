--!nonstrict
-- What every visitor needs who makes people come out from behind the counter: the queue backing off, everybody outside, a mission's frame in the daytime. Owner: cast.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Kit = require("../Missions/_kit")
local State = require("../State")
local Players = require("../Players")
local Cast = require("../Cast")
local D = State.data
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local Stage = {}
function Stage.scatter(line, from: Vector3, axis: Vector3) -- the queue sets its lanterns down and backs off, still watching
	local put = {}
	for i, e in line do
		local a = e.actor
		if a and a.Parent and not e.gone then
			if a:GetAttribute("Lamp") then
				table.insert(put, a.Position)
				a:SetAttribute("Lamp", nil)
				e.lamp = true
			end
			a:SetAttribute("Mood", "afraid")
			a:SetAttribute("LookAt", from + V3(0, 4, 0))
			local to = a.Position - axis * (17 + i * 3) + V3(0, 0, if i % 2 == 0 then 2.5 else -2)
			e.home = a:GetAttribute("Mood")
			e.speed, e.was = 9, e.speed
			task.delay(0.4 * i, function() if not e.gone then e.goal = Kit.face(to, from - to) end end)
		end
	end
	return put
end
function Stage.comeBack(line)
	for _, e in line do
		if e.actor and e.actor.Parent and not e.gone then
			e.speed = e.was or e.speed
			e.spot, e.goal = nil, nil
			e.actor:SetAttribute("Mood", "happy")
			e.actor:SetAttribute("LookAt", nil)
			if e.lamp then e.actor:SetAttribute("Lamp", "hand") end
		end
	end
end

-- the road in front of the cart, or the Lane outside the door. axis = towards where people come from
function Stage.place()
	local start, counter, indoors = Cast.spot("QueueStart"), Cast.spot("Customer"), Cast.indoors()
	local axis = Kit.unit((start.Position - counter.Position) * FLAT, V3(1, 0, 0))
	return { start = start, counter = counter, indoors = indoors, axis = axis, side = V3(-axis.Z, 0, axis.X),
		ground = if indoors then Cast.spot("Door").Position + V3(0, 0, -15) else counter.Position + V3(0, 0, -7) }
end
function Stage.gather(ground, axis) -- whoever dawdles finds himself in the road all the same
	local function away(p)
		local r = Players.root(p)
		return r and ((r.Position - ground) * FLAT).Magnitude > 20 and r
	end
	local t = 0
	while t < 14 do
		t += task.wait(0.25)
		local late = false
		for _, p in Players.list() do if away(p) then late = true end end
		if not late then break end
	end
	for i, p in Players.list() do
		local r = away(p)
		if r then r.CFrame = Kit.face(ground - axis * 8 + V3(0, 3, (i - 2.5) * 2), axis) end
	end
end
function Stage.ready()
	Players.fighting = true
	Players.autoEquip()
end
function Stage.over()
	Players.fighting = false
	State.patch({ mission = State.NIL, objective = "" })
	for _, p in Players.list() do if not Players.isUp(p) then Players.revive(p) end end
	Players.restoreAll()
end
-- o = { id, title, goals = {step = text}, seconds, level?, mercy? }
function Stage.ctx(o)
	local ctx: any = { flags = D.flags, day = D.day, chapter = D.chapter, shop = D.stage, rng = Cast.rng, level = o.level or 1, mercy = o.mercy or 0 }
	local ms: any = { id = o.id, title = o.title, objective = "", step = "", bars = {}, haul = {} }
	local stop = workspace:GetServerTimeNow() + o.seconds
	local function push() State.patch({ mission = ms, objective = ms.objective }) end
	function ctx.players() return Players.list() end
	function ctx.setObjective(_, step)
		ms.step, ms.objective = step or "", o.goals[step or ""] or ""
		push()
	end
	function ctx.setBars(b)
		ms.bars = b or {}
		push()
	end
	function ctx.toast(text, tone) if text ~= "" then Net.all("Toast", { text = text, tone = tone or "info" }) end end
	function ctx.fx(name, cf, p) Net.all("FX", name, cf, p) end
	function ctx.sound(name, pos, p) Net.all("Sound", name, pos, p) end
	function ctx.say(who, text, q) Cast.say(who, text, { actor = q and q.actor, mood = q and q.mood, wait = false, auto = q and q.auto }) end
	function ctx.choice(p, c) return Cast.ask(p, c) end
	function ctx.timeLeft() return math.max(0, stop - workspace:GetServerTimeNow()) end
	function ctx.ended() return ctx.timeLeft() <= 0 or D.phase ~= "Day" end
	return ctx
end
return Stage
