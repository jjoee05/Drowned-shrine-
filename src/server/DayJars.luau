--!nonstrict
-- NIB'S JARS on the server (Shared/DayJars says when and how they fly). Called by server/Game evening(): open() when the shop has shut, close() when we go. Owner: day. The shooting is Combat's, the frame the visitors' (Visits/_stage).
local Shared = game:GetService("ReplicatedStorage").Shared
local Actor = require(Shared.Actor)
local Balance = require(Shared.Balance)
local CaseGen = require(Shared.CaseGen)
local Net = require(Shared.Net)
local Plan = require(Shared.DayJars)
local Prompt = require(Shared.Prompt)
local Regulars = require(Shared.Story.Regulars)
local Kit = require("./Missions/_kit")
local Stage = require("./Visits/_stage")
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Cast = require("./Cast")
local D = State.data
local Jars = { score = 0 }
local live, paid = nil, 0
local function say(w, text, mood) if w.nib and w.nib.Parent then Cast.say("Nib Fluter", text, { actor = w.nib, mood = mood or "jolly", wait = false }) end end
local function label(w)
	local best = D.flags.jarsBest or 0
	w.prompt.ObjectText = if best > 0 then `Nib's jars. Your best: {best} of {Plan.most()}` else "Nib's jars"
end
local mission
local function play(M, w)
	local list, up, score, most = Plan.plan(), {}, 0, Plan.most()
	local function show() M:bars({ { id = "jars", label = "Jars", value = score, max = most, color = "#ffb46b" } }) end
	show()
	local t, k = 0, 1
	while not M.over and live == w and (k <= #list or #up > 0) do
		t += M:wait(0.05)
		while list[k] and t >= list[k].t do
			local q = list[k]
			k += 1
			local v = Plan.throw(Cast.rng(), Cast.rng(), Cast.rng(), q.gold)
			local a = M:actor(if q.gold then "bottle_a" else "jam_jar", CFrame.new(Plan.FROM), { Look = { scale = if q.gold then 1.35 else 1.7 } }, nil, "Jar") -- as large as life they are three thumbs of glass at thirty feet: nobody on a phone would see one
			local l = Instance.new("PointLight") -- a stub of candle in each, or they are dark glass against dark houses
			l.Color, l.Range, l.Brightness, l.Shadows = if q.gold then Color3.fromRGB(255, 214, 120) else Color3.fromRGB(255, 150, 84), 8, 2.4, false
			l.Parent = a
			local j = { a = a, v = v, t0 = t, spin = Cast.rng() * 6, turn = 3 + Cast.rng() * 5 }
			Actor.anim(w.nib, "flick")
			M:sound("dodge", Plan.FROM, { vol = 0.4, pitch = 1.4 })
			Kit.Combat.enemy(a, { hp = 1, thing = true, radius = 1.5, height = 0, onHit = function(_, info)
				if j.hit then return end
				j.hit = true
				score += if q.gold then 3 else 1
				local p = info and info.by
				if p then Economy.stat(p, "jars", 1) end
				M:fx("sparkle", CFrame.new(a.Position), { color = if q.gold then "#ffd257" else "#a8233a" })
				M:sound("forge_clink", a.Position, { vol = 0.9, pitch = 1.7 })
				M:sound("splash", a.Position, { vol = 0.35, pitch = 1.6 })
				a:Destroy()
				show()
			end })
			table.insert(up, j)
		end
		for i = #up, 1, -1 do
			local j = up[i]
			if j.hit or not j.a.Parent then table.remove(up, i) continue end
			local s = t - j.t0
			local p = Plan.at(j.v, s)
			if p.Y < 0.3 then
				M:sound("forge_clink", p, { vol = 0.5, pitch = 1.1 })
				M:fx("splash", CFrame.new(p.X, 0.2, p.Z), { small = true })
				j.a:Destroy()
				table.remove(up, i)
			else Actor.move(j.a, CFrame.new(p) * CFrame.Angles(j.spin + s * j.turn, 0, s * 2), 12) end
		end
	end
	Jars.score = score
	return true
end
local function go(w)
	if w.busy or live ~= w or D.phase ~= "Closing" then return end
	w.busy = true
	w.prompt.Enabled = false
	local before = D.objective
	mission = mission or Kit.mission({ id = "visit_jars", play = function(M) return { success = play(M, mission.w) == true } end, finish = function() return { success = false } end })
	mission.w = w
	Jars.score = 0
	say(w, "Mind the windows! Pull!")
	local ctx = Stage.ctx({ id = "jars", title = "Nib's jars", goals = { go = "Shoot the jars. The bottles count three" }, seconds = 60 })
	function ctx.ended() return ctx.timeLeft() <= 0 or D.phase ~= "Closing" or live ~= w end
	ctx.setObjective(nil, "go")
	Stage.ready()
	local ok, e = pcall(mission.run, ctx)
	Stage.over()
	if not ok then warn("[DayJars] " .. tostring(e)) end
	State.patch({ objective = before })
	if live ~= w then return end
	local n, best = Jars.score, D.flags.jarsBest or 0
	local m = Plan.medal(n)
	if n > best then D.flags.jarsBest = n State.patch({ flags = D.flags }) end
	if m > 0 and paid ~= D.day then -- the first good round of an evening is paid for; after that it is for the love of it
		paid = D.day
		local c = math.max(3, math.floor(Balance.bounty(D.stage) * Plan.MEDAL[m].pay))
		Economy.coins(c)
		Net.all("Sound", "reveal_good")
		Cast.toast("jars", { n = n, most = Plan.most(), medal = Plan.MEDAL[m].name, coins = c }, "{n} of {most}: {medal}! The neighbours pay to be rid of the jars. +{coins}", "good", "star")
	else Cast.toast("jars_again", { n = n, most = Plan.most() }, if n > best and best > 0 then "{n} of {most}. Your best yet!" else "{n} of {most}.", if m > 0 then "good" else "info", "star") end
	say(w, if m == 3 then "Not one left for the cat! Teach me that!" elseif m == 2 then "You've had an eye put in! Again?" elseif m == 1 then "That's how I started. I started on chimneys, mind." else "The jars win. They nearly always win. Another go?")
	label(w)
	task.wait(1.5)
	if live == w then w.busy, w.prompt.Enabled = false, true end
end
function Jars.close()
	local w = live
	live = nil
	if not w then return end
	w.folder:Destroy()
	for _, a in { w.nib, w.crate, w.lamp } do if a.Parent then a:Destroy() end end
end
function Jars.open()
	Jars.close()
	if D.stage < 2 or not workspace:FindFirstChild("Street") then return end
	local r = Regulars.byId.nib
	local ok, c = pcall(CaseGen.new, Cast.rng, D.chapter, D.day, D.stage, nil, { regular = r })
	local nib = Actor.spawn("customer", CFrame.lookAt(Plan.NIB, Plan.NIB - Vector3.new(1, 0, -0.35)), { Look = ok and c.look or nil, Who = "nib" }, nil, "Nib")
	local f = Instance.new("Folder")
	f.Name = "DayJars"
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Go", Vector3.new(0.4, 0.4, 0.4), 1, true, false, false, false, false
	p.Position = Plan.NIB + Vector3.new(-1.2, 3.4, 0)
	p.Parent = f
	f.Parent = workspace
	local crate = Actor.spawn("real_crate", CFrame.new(Plan.NIB + Vector3.new(0.6, 0, 2.6)) * CFrame.Angles(0, 0.3, 0), {}, nil, "Nib")
	local lamp = Actor.spawn("real_lantern", CFrame.new(Plan.NIB + Vector3.new(0.3, 1.16, 2.5)), { Lit = true, Lantern = true, Look = { scale = 1.2 } }, nil, "Nib") -- she stood in the darkest bit of the Lane, and one walked past her
	local w = { nib = nib, crate = crate, lamp = lamp, folder = f, busy = false }
	w.prompt = Prompt.make(p, { action = "Have a go", object = "Nib's jars", hold = 0.3, dist = 11, name = "Do_jars" }, function(who) if Players.isUp(who) then task.spawn(go, w) end end)
	live = w
	if not w.prompt then w.prompt = p:FindFirstChildWhichIsA("ProximityPrompt") end
	label(w)
	if (D.flags.jarsBest or 0) == 0 then task.delay(6, function() if live == w and not w.busy then Cast.toast("jars_say", {}, "Nib is out in the Lane with a crate of jam jars, and a candle in each. She throws, you shoot.", "info", "star") end end) end
end
function Jars.go() if live then go(live) end end -- for the test
function Jars.isOpen() return live ~= nil end
return Jars
