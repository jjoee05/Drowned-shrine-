--!nonstrict
-- FITCH LARKIN PLAYS, YOU CLAP, THE STREET DANCES (Shared/Jig, client/Jig). As a visitor of his own, and as what he does at the counter when he is served (server/Deeds tune). Nothing to lose: at worst it is a man with a fiddle. Owner: cast.
-- Jig.play(actor) → 0..1 how much of it was kept. The queue and whoever is passing join in, each at his own moment, and stop when it stops.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Plan = require(Shared.Jig)
local Balance = require(Shared.Balance)
local Kit = require("../Missions/_kit")
local Stage = require("./_stage")
local State = require("../State")
local Players = require("../Players")
local Economy = require("../Economy")
local Cast = require("../Cast")
local D = State.data
local V3, CF = Vector3.new, CFrame.new
local Jig: any = { from = 1, gap = 5, weight = 2.5 }
local live = nil
local function own(a) return ((a:GetAttribute("Seed") or 1) * 0.61803) % 1 end
local function crowd(fitch)
	local t = {}
	for _, a in Actor.folder():GetChildren() do
		if a ~= fitch and a:IsA("BasePart") and a:GetAttribute("Model") == "customer" and not a:GetAttribute("Guard") and (a.Position - fitch.Position).Magnitude < 60 then table.insert(t, a) end
	end
	return t
end
Net.on("MissionInput", function(player, kind, p)
	local w = live
	if kind ~= "jig" or not w or type(p) ~= "table" or type(p.i) ~= "number" or type(p.how) ~= "number" then return end
	local me = w.who[player] or { e = 0, got = 0, last = 0 }
	w.who[player] = me
	local i, how = math.floor(p.i), math.clamp(math.floor(p.how), 0, 2)
	local now = workspace:GetServerTimeNow() - w.t0
	if i ~= i or i < me.last or i > #Plan.beats or (how > 0 and (i == me.last or Plan.beats[i] > now + 0.3)) then return end -- not yet played, or clapped twice
	if how > 0 then
		me.last = i
		me.got += 1
	end
	me.e = Plan.feel(me.e, how)
end)
function Jig.play(fitch: BasePart): number
	if live then return 0 end
	local t0 = workspace:GetServerTimeNow() + 0.9
	local w = { t0 = t0, who = {} }
	live = w
	local was = {}
	local function set(a, name, beat)
		if not a.Parent then return end
		Actor.anim(a, name)
		if beat then a:SetAttribute("AnimT0", t0 + beat) end -- everybody on the same foot
	end
	set(fitch, "jigplay", -0.5)
	workspace:SetAttribute("Jig", string.format("%.3f|%.2f|%.2f|%.2f|%d", t0, fitch.Position.X, fitch.Position.Y + 4, fitch.Position.Z, fitch:GetAttribute("Seed") or 1))
	while fitch.Parent do
		local t = workspace:GetServerTimeNow() - t0
		if t > Plan.LONG then break end
		local e, n = 0, 0
		for p, me in w.who do if p.Parent then e = math.max(e, me.e) n += me.e end end
		if n > e then e = math.min(1, e + 0.12 * (n - e)) end -- two who keep it carry more people than one
		w.e = e
		local dancing = 0
		if t > Plan.IN then
			for _, a in crowd(fitch) do
				local anim = a:GetAttribute("Anim")
				local does = Plan.does(e + (if was[a] then 0.10 else 0), own(a)) -- once he has begun he does not stop for one wrong clap
				if anim == "walk" or anim == "run" then was[a] = nil
				elseif does and anim ~= does then
					was[a] = true
					a:SetAttribute("Mood", "jolly")
					set(a, does, math.floor(t))
				elseif not does and was[a] then
					was[a] = nil
					set(a, "idle")
				end
				if was[a] then dancing += 1 end
			end
		end
		workspace:SetAttribute("JigHands", dancing)
		task.wait(0.25)
	end
	for a in was do if a.Parent and (a:GetAttribute("Anim") == "jig" or a:GetAttribute("Anim") == "jigclap") then set(a, "cheer") end end
	task.delay(2.4, function() for a in was do if a.Parent and a:GetAttribute("Anim") == "cheer" then set(a, "idle") end end end)
	workspace:SetAttribute("Jig", nil)
	workspace:SetAttribute("JigHands", nil)
	live = nil
	local best = 0
	for p, me in w.who do
		best = math.max(best, me.got / #Plan.beats)
		if p.Parent then Economy.stat(p, "claps", me.got) end
	end
	if fitch.Parent then set(fitch, "bow") end
	return best
end
-- what the hat holds afterwards
function Jig.pay(k: number)
	if k < 0.3 then return 0 end
	local n = math.max(2, math.floor(Balance.bounty(D.stage) * 0.7 * k))
	Economy.coins(n)
	Net.all("Sound", "coins")
	Economy.boon("patience", 0.1 + 0.2 * k)
	if k > 0.8 then Economy.rep(2) end
	return n
end
function Jig.word(k: number): string
	return if k > 0.85 then "Every one of them! The WHOLE ROAD! Did you see his knees? I'm putting you in the title!"
		elseif k > 0.55 then "They'll hum that all the way home and get it wrong. That's how it travels! Here, half the hat's yours."
		elseif k >= 0.3 then "You've got one good hand and one with ideas of its own. I like that. Have a coin."
		else "No? It's a heron that limps. It isn't for everybody. It wasn't for the heron."
end
function Jig.run(q)
	for _, e in q.line do if e.case and e.case.look and e.case.look.person == "fitch" and not e.gone then return "none" end end
	local S = Stage.place()
	local at = S.counter.Position + S.axis * 2.6 - V3(-S.axis.Z, 0, S.axis.X) * 4.2
	if S.indoors then at = S.counter.Position + S.axis * 1.5 - V3(-S.axis.Z, 0, S.axis.X) * 3.4 end
	local a = Actor.spawn("customer", S.counter + S.axis * 16, { Who = "visitor", Mood = "happy",
		Look = { person = "fitch", groups = { body = "slim", outfit = "coat", cloak = "none", head = "young", nose = "long", hair = "swept", beard = "none", brow = "soft", hat = "none", extra = "scarf" }, colors = { outfit = "#4d5a3a", hair = "#6b4a2b" } } }, nil, "Visitor")
	Actor.walk(a, { at }, 6, Kit.face(at, S.counter.Position - S.axis * 5 - at))
	local function away(r)
		task.spawn(function()
			Actor.walk(a, { S.start.Position }, 6)
			a:Destroy()
		end)
		return r
	end
	local got = Cast.ask(nil, { speaker = "Fitch Larkin", actor = a, mood = "happy", auto = 14, default = "yes", text = "That is the saddest queue I ever saw. I've a new one. It's called The Lame Heron. If you clap, they'll dance. Will you clap?",
		choices = { { id = "yes", text = "I'll clap" }, { id = "no", text = "Not tonight, Fitch" } } })
	if got ~= "yes" then
		Cast.say("Fitch Larkin", "Then I'll play it to the trees. They keep time.", { actor = a, mood = "sad", wait = true })
		return away("no")
	end
	local k = Jig.play(a)
	task.wait(1.4)
	local n = Jig.pay(k)
	Cast.say("Fitch Larkin", Jig.word(k), { actor = a, mood = if k >= 0.3 then "jolly" else "kind", wait = true })
	if n > 0 then Cast.toast("jig", { n = n }, "Half the hat: {n} coins, and a queue in a good mood", "good", "coin") end
	return away(if k > 0.8 then "won" elseif k >= 0.3 then "some" else "lost")
end
return Jig
