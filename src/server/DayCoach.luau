--!nonstrict
-- THE COLLECTOR COMES BY COACH, server side: when it comes, where he gets out, when it goes. Owner: day. Called by server/Customers (enter, leave). The picture is client/DayCoach (State.coach); the numbers are Shared/DayCoach.
--   Coach.fetch(case, line) yields until he can get out, and fills in case.from, case.out, case.back, case.home      Coach.watch(e) after he is there: it waits for him, and leaves with him in it
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.DayCoach)
local Case = require(Shared.DayCase)
local Items = require(Shared.Items)
local Actor = require(Shared.Actor)
local State = require("./State")
local Cast = require("./Cast")
local Coach = {}
local n = 0
local function now() return workspace:GetServerTimeNow() end
function Coach.points(): { Vector3 }?
	local s = State.data.stage
	if s == 2 then return { Vector3.new(-100, 0, -17), Vector3.new(-55, 0, -17.6), Vector3.new(-20, 0, -19), Vector3.new(16, 0, -19), Vector3.new(30, 0, -17.2), Vector3.new(43, 0, -15.3), Vector3.new(61, 0, -15.3), Vector3.new(110, 0, -17) } --[[ between the lamp and the jam stall, not through the jam (2 Jan) ]] elseif s ~= 1 then return nil end
	local l = {}
	for _, m in { "WalkA1", "WalkA2", "WalkA3", "Door", "WalkA4", "WalkA5", "WalkA6" } do
		if not Cast.has(m) then return nil end -- no such mark here (Cast.spot would give one and the same place for all of them: a road without a direction). He comes on foot
		local cf = Cast.spot(m)
		table.insert(l, cf.Position + (if m == "Door" then Vector3.new(0, 0, 0.6) else Vector3.new(0, 0, 0)))
	end
	table.insert(l, 1, l[1] - Vector3.new(34, 0, -1))
	table.insert(l, l[#l] + Vector3.new(34, 0, 0))
	return l
end
function Coach.fetch(case, line: any?)
	local ok, w = pcall(function()
		local p = Coach.points()
		return p and Plan.way(p, Cast.spot("Customer").Position)
	end)
	if not ok or not w then return end
	n += 1
	State.patch({ coach = { n = n, come = now(), points = Coach.points() } })
	local at = Plan.at(w, Plan.STOP + 9).coach
	for i, e in line or {} do -- everybody has ears
		if e.actor and e.actor.Parent then task.delay(2.2 + 0.5 * i, function() if e.actor.Parent then e.actor:SetAttribute("LookAt", at.Position + Vector3.new(0, 4, 0)) end end) end
	end
	task.wait(Plan.STOP + 1.05)
	case.from, case.out, case.back, case.home = at * Plan.inside, (at * CFrame.new(Plan.step)).Position, (at * CFrame.new(Plan.step)).Position, at * Plan.inside * CFrame.Angles(0, math.pi, 0)
end
function Coach.watch(e)
	local me = n
	if not e.case.from then return end
	task.spawn(function()
		local function mine() local c = State.data.coach return type(c) == "table" and c.n == me end
		local function patch(k, v)
			if not mine() then return end
			local c = table.clone(State.data.coach)
			c[k] = v
			State.patch({ coach = c })
		end
		while mine() and e.actor.Parent and not e.gone do task.wait(0.2) end
		local home = e.case.home.Position
		while mine() and e.actor.Parent and (e.actor.Position - home).Magnitude > 9 do task.wait(0.1) end
		patch("board", now())
		while mine() and e.actor.Parent do task.wait(0.1) end
		patch("go", now() + 1.3)
		task.wait(1.3 + Plan.AWAY)
		if mine() then State.patch({ coach = State.NIL }) end
	end)
end
-- ── who he is ───────────────────────────────────────────────────────────────
-- flags.collector = { who = { name, first, kind, trade, look, vars }, n = wands he had from us, best = the rarest, wands = the last three good ones { model, colors, r } }
function Coach.who(c) -- the same face every time, and he remembers
	local f = State.data.flags
	local p = f.collector
	if type(p) ~= "table" or type(p.who) ~= "table" then
		p = { who = { name = c.name, first = c.first, kind = c.kind, trade = c.trade, look = c.look, vars = c.vars }, n = 0, best = 0, wands = {} }
		f.collector = p
	else
		for k, v in p.who do c[k] = v end
	end
	c.regular = nil
	c.greeting = Case.hello(p)
	p.met = true
end
function Coach.remark(rng, wand): string
	local p = State.data.flags.collector
	return Case.line(rng, wand.rarity or 1, p and p.best)
end
-- he has paid. A good one goes into the case, on our own counter, where we can see what lies in it. Yields while he does it
function Coach.keep(e, wand)
	local p = State.data.flags.collector
	if type(p) ~= "table" then return end
	local r = wand.rarity or 1
	p.n += 1
	p.best = math.max(p.best, r)
	if not Case.opens(r) then return end
	local core = wand.core ~= "none" and Items.materials[wand.core]
	local mine = { model = Items.wandModel(wand), colors = if core then { core = core.color } else nil, r = r }
	local show = { mine }
	for i = 1, math.min(3, #p.wands) do table.insert(show, p.wands[i]) end
	table.insert(p.wands, 1, mine)
	while #p.wands > 3 do table.remove(p.wands) end
	n += 1
	local a = e.actor
	local from = a.CFrame
	Actor.anim(a, "walk") -- up to the counter, near enough to reach
	for i = 1, 14 do
		task.wait(0.05)
		if not a.Parent then return end
		local u = i / 14
		Actor.move(a, from * CFrame.new(0, 0, -Case.STEP * u * u * (3 - 2 * u)), 3)
	end
	Actor.move(a, from * CFrame.new(0, 0, -Case.STEP), 0)
	State.patch({ case = { n = n, at = now(), cf = from, wands = show, r = r, actor = a }, flags = State.data.flags })
	Actor.anim(a, "case")
	task.wait(Case.TAKEN)
	if a.Parent then a:SetAttribute("Holding", nil) end
	task.wait(Case.LONG - Case.TAKEN)
	if a.Parent then Actor.anim(a, "idle") end
	State.patch({ case = State.NIL })
end
function Coach.clear() if State.data.coach then State.patch({ coach = State.NIL }) end end
return Coach
