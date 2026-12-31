--!nonstrict
-- THE FIRST SPELL (31 Dec). The first evening, the new cart has just been unveiled, and until now that was the end of it: fourteen seconds of looking, and off into the dark. Now four dead lanterns stand along the road to the wood,
-- and one lights them oneself, with one's own wand: the first thing in the game that is done with magic, in peace, before anything bites. Whoever does nothing sees them catch by themselves after a while. Owner: day.
-- FirstSpell.run() yields until all four burn (server/Game firstEvening). They stay until we set off. Shooting: Combat; frame: Visits/_stage. Test: tools/tests/day_first
local Shared = game:GetService("ReplicatedStorage").Shared
local Actor = require(Shared.Actor)
local Net = require(Shared.Net)
local Kit = require("./Missions/_kit")
local Stage = require("./Visits/_stage")
local Players = require("./Players")
local Cast = require("./Cast")
local State = require("./State")
local D = State.data
local V3 = Vector3.new
local First = { AT = { { -10.5, -9 }, { 1.5, -13.5 }, { 7, -14.5 }, { 22, -9 } }, POST = 0.72, LAMP = 1.5, HOOK = CFrame.new(0, 5.5 - 2.4, -1.47), PATIENT = 38 } -- from where the customer stands: along the road, across it. Each on a post with an arm (bench_lamp_post), at the height of the eyes: on the ground they were a hand high in the ferns, and one stood behind the signpost (31 Dec, seen in a picture)
First.lit = 0
local mission, list = nil, {}
local function floor(p: Vector3): Vector3
	local r = RaycastParams.new()
	r.FilterType = Enum.RaycastFilterType.Exclude
	r.FilterDescendantsInstances = { Actor.folder() }
	local hit = workspace:Raycast(p + V3(0, 6, 0), V3(0, -14, 0), r)
	return if hit then hit.Position else p
end
local function light(l, by)
	if l.on then return end
	l.on = true
	First.lit += 1
	l.a:SetAttribute("Lit", true)
	if l.ember then l.ember:Destroy() end
	Net.all("Sound", "match_light", l.at)
	Net.all("Sound", "wisp", l.at, { vol = 0.5, pitch = 0.9 + 0.12 * First.lit })
	Net.all("FX", "embers", CFrame.new(l.at + V3(0, 1.2, 0)), { n = 10 })
	l.by = by
end
local function play(M)
	local function show() M:bars({ { id = "lamps", label = "Lanterns lit", value = First.lit, max = #list, color = "#ffb46b" } }) end
	for _, l in list do
		Kit.Combat.enemy(l.a, { hp = 1, thing = true, radius = 1.9, height = 1.2, onHit = function(_, info)
			light(l, info and info.by)
			show()
		end })
	end
	show()
	local t = 0
	while not M.over and First.lit < #list do
		t += M:wait(0.1)
		if t > First.PATIENT then -- they have waited for us long enough
			for _, l in list do if not l.on then light(l) show() M:wait(0.7) end end
		end
	end
	M:wait(0.8)
	return true
end
function First.clear()
	for _, l in list do for _, a in { l.a, l.post } do if a.Parent then a:Destroy() end end end
	list = {}
end
function First.run()
	First.clear()
	First.lit = 0
	local c = Cast.spot("Customer").Position
	for _, o in First.AT do
		local at = floor(c + V3(o[1], 0, o[2]))
		local foot = CFrame.lookAt(at, V3(c.X, at.Y, c.Z)) * CFrame.Angles(0, if o[1] > 5 then 0.5 else -0.35, 0) -- the arm reaches over the road
		local post = Actor.spawn("bench_lamp_post", foot, { Look = { scale = First.POST } }, nil, "FirstLantern")
		local hang = foot * First.HOOK
		local a = Actor.spawn("real_lantern", hang, { Lit = false, Lantern = true, Look = { scale = First.LAMP } }, nil, "FirstLantern")
		local ember = Instance.new("Attachment") -- the wick still glows: something to aim at in the dark
		ember.Position = V3(0, 0.85, 0)
		local red = Instance.new("PointLight")
		red.Color, red.Range, red.Brightness, red.Shadows = Color3.fromRGB(255, 74, 32), 6, 1.6, false
		red.Parent = ember
		ember.Parent = a
		table.insert(list, { at = hang.Position, on = false, a = a, post = post, ember = ember })
	end
	mission = mission or Kit.mission({ id = "visit_firstspell", play = function(M) return { success = play(M) == true } end, finish = function() return { success = false } end })
	local ctx = Stage.ctx({ id = "firstspell", title = "Your first spell", goals = { go = "Your first spell: light the lanterns" }, seconds = 70 })
	function ctx.ended() return ctx.timeLeft() <= 0 or D.phase ~= "Closing" end
	ctx.setObjective(nil, "go")
	Stage.ready()
	local ok, e = pcall(mission.run, ctx)
	Stage.over()
	if not ok then warn("[DayFirstSpell] " .. tostring(e)) end
	for _, l in list do light(l) end
	Net.all("Sound", "reveal_good")
	Cast.toast("firstspell", {}, "Now there is a way to the wood, and a way back.", "good", "star")
	task.delay(45, First.clear)
	return ok
end
return First
