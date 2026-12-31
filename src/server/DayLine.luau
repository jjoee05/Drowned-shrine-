--!nonstrict
-- THE QUEUE IS WORK FOR EVERYBODY. Owner: day. Jamie: "work for four players". Until 31 Dec one player served and three pressed a bench that is shut by day.
-- Whoever waits in the queue can be served where he stands: ask what he is after, stand before him with a wand in the hand and read his face (attribute Keen, the same as at the counter), and give him the right one. He keeps it
-- under his arm; when he comes to the counter he has chosen already, tries it at once and pays, and a little more for it. One wrong wand costs nothing here but a small no: the counter is where patience runs.
-- A wand that somebody keeps (wand.keep = his name) is out of everybody's hands until then. Called by Customers.runDay; what it needs from there comes in `api`
local Shared = game:GetService("ReplicatedStorage").Shared
local Prompt = require(Shared.Prompt)
local Items = require(Shared.Items)
local State = require("./State")
local Players = require("./Players")
local Actor = require(Shared.Actor)
local Cast = require("./Cast")
local Net = require(Shared.Net)
local D = State.data
local Line = { NEAR = 6.5, SEES = 7.5, FITS = 0.55, BONUS = 0.12 }
Line.said = {
	wait = { "Is that for me? I thought I'd be here till Thursday.", "Oh! Service at the back. That's new.", "I hadn't got my sentence ready. Right." },
	yes = { "That one. I'll hold on to it, if it's all the same to you.", "Oh, it's warm. That's mine, isn't it?", "I'll keep it under my arm. Nobody touch my arm." },
	no = { "It's a nice one. It isn't mine.", "No. I'd only worry about it.", "Mm. Somebody else's, that." },
	nearly = { "Nearly. You're close, I can feel it in my hat.", "That's its cousin. I want the other one.", "Not quite. Don't go away, though." },
	here = { "Your friend's seen to me already. I've got it here.", "I've chosen! I did it back there, where it's cold.", "This one. We've had time to get to know each other." },
}
function Line.free(): { any } -- the wands that nobody in the queue has chosen
	local l = {}
	for _, w in D.wands do if not w.keep then table.insert(l, w) end end
	return l
end
function Line.release() -- the day is over, or was cut short: nobody keeps anything
	local any = false
	for _, w in D.wands do if w.keep then w.keep = nil any = true end end
	if any then State.patch({ wands = D.wands }) end
end
-- a wand in a friend's hand is not out of reach: whoever serves and has none is passed one, by somebody who is not showing his to anyone just now
local shows = setmetatable({}, { __mode = "k" }) -- [player] = when he last held one up to somebody in the queue
function Line.pass(to, tested: any): any
	local from, best = nil, nil
	for _, p in Players.list() do
		local w = p ~= to and Players.wandOf(p)
		if w and not w.keep and not (tested and tested[w.id]) and os.clock() - (shows[p] or -99) > 6 then
			local r, me = Players.root(p), Players.root(to)
			local d = if r and me then (r.Position - me.Position).Magnitude else 99
			if not best or d < best.d then from, best = p, { w = w, d = d } end
		end
	end
	if not from or not best then return nil end
	Players.equip(from, nil)
	if not Players.equip(to, best.w.id) then return nil end
	Net.fire(from, "Toast", { text = `{to.DisplayName} needs your wand at the counter.`, tone = "info", icon = "wand" })
	Net.fire(to, "Toast", { text = `{from.DisplayName} passes you {best.w.name}.`, tone = "info", icon = "wand" })
	return best.w
end
local function pick(l) return l[math.random(#l)] end
local function may(e, api): boolean
	local c = e.case
	return not (e.gone or e.picked or e.leaving or c.special or c.quick or c.collect or c.forged or c.pair) and e.actor.Parent ~= nil and api.arrived(e)
end
local function off(e)
	if e.ask then
		e.ask.at:Destroy()
		e.ask = nil
	end
	if e.actor.Parent then e.actor:SetAttribute("Keen", nil) end
	e.held = nil
end
local function talk(e, text, mood, anim)
	Cast.say(e.case.name, text, { actor = e.actor, mood = mood, anim = anim, wait = false })
	e.fidget = os.clock() + 6
end
-- pressed: ask him, or give him what is in the hand
local function press(e, p, api)
	if not may(e, api) or D.phase ~= "Day" or e.acts then return end
	shows[p] = os.clock()
	local w = Players.wandOf(p)
	local root = Players.root(p)
	if root then task.spawn(api.face, e, root.Position - e.actor.Position) end
	if not e.asked and not (w and (e.actor:GetAttribute("Keen") or 0) >= 3) then
		e.asked = true
		e.actor:SetAttribute("Wants", if e.case.muffled then "Mmf?" else e.case.want.text)
		talk(e, e.case.wantLine, nil, "point")
		return
	end
	if not w or w.keep then return Net.fire(p, "Toast", { text = "You have no wand in your hand.", tone = "info", icon = "wand" }) end
	local m = if e.tried and e.tried[w.id] then 0 else api.suits(e.case, w)
	e.tried = e.tried or {}
	if m < Line.FITS then
		e.tried[w.id] = true
		return talk(e, pick(if m >= 0.3 then Line.said.nearly else Line.said.no), if m >= 0.3 then "warm" else "worried", "shake")
	end
	e.acts = true
	w.keep = e.case.name
	e.picked = { id = w.id, player = p, early = not e.asked, m = m }
	Players.dropWand(w.id)
	State.patch({ wands = D.wands })
	off(e)
	e.actor:SetAttribute("Wants", nil)
	Actor.anim(e.actor, "take")
	task.delay(0.7, function()
		if e.actor.Parent then e.actor:SetAttribute("Holding", Items.wandModel(w)) end
		Net.all("Sound", "wand_good", e.actor.Position, { vol = 0.5, pitch = 1.1 })
	end)
	task.delay(1.9, function()
		e.acts = nil
		if e.actor.Parent and not e.gone then
			talk(e, pick(Line.said.yes), "jolly", "nod")
			Net.fire(p, "Toast", { text = `{e.case.first or e.case.name} has chosen. Next!`, tone = "good", icon = "wand" })
		end
	end)
	task.delay(1.2, Players.autoEquip) -- the next wand is in the hand for the next one
end
function Line.run(api) -- api = { list(), arrived(e), suits(case, wand), face(e, look), alive() }
	local told = D.flags.lineTold or 0
	if D.dayKind ~= "rush" and (#Players.list() > 1 and D.day >= 2 and told < 2 or D.day >= 4 and told < 1) then -- said on two days to several, once to one alone
		D.flags.lineTold = told + 1
		task.delay(9, function() if api.alive() then Net.all("Toast", { text = if #Players.list() > 1 then "One serves. The others: ask the queue what they're after!" else "You can ask the people in the queue as well.", tone = "info", icon = "wand" }) end end)
	end
	task.spawn(function()
		while api.alive() do
			task.wait(0.15)
			local l = api.list()
			local open = #Line.free() > 0
			for i, e in l do
				if i == 1 or not open or not may(e, api) then
					if e.ask then off(e) end
					continue
				end
				if not e.ask then -- lower and nearer than the one at the counter has it: who stands at the counter gives there
					local at = Instance.new("Attachment")
					at.Name, at.Position = "LineWand", Vector3.new(0, 3.9, -0.6)
					at.Parent = e.actor
					e.ask = { at = at, prompt = Prompt.make(at, { action = "What are you after?", object = e.case.first or e.case.name, dist = Line.NEAR, name = "LineWand" }, function(p)
						Players.touch(p)
						press(e, p, api)
					end) }
				end
				-- the nearest player who is up: his wand is what the face speaks of
				local w, near, by = nil, Line.SEES, nil
				for _, p in Players.list() do
					local x, root = Players.wandOf(p), Players.isUp(p) and Players.root(p)
					local d = if root then (root.Position - e.actor.Position).Magnitude else 99
					if d < near then w, near, by = x or false, d, p end
				end
				if near < Line.SEES then e.fidget = math.max(e.fidget or 0, os.clock() + 1.2) end -- somebody is talking to him: he does not look at the trees
				local id = w and w.id or nil
				if id ~= e.held then
					e.held, e.since = id, os.clock()
					if by then shows[by] = os.clock() end
				end
				local k = nil
				if id and os.clock() - e.since > 0.22 then
					local m = api.suits(e.case, w)
					k = if e.tried and e.tried[id] or m < 0.3 then 1 elseif m < Line.FITS then 2 elseif m < 0.8 then 3 else 4
				elseif id then k = e.actor:GetAttribute("Keen") end
				if k ~= e.actor:GetAttribute("Keen") then e.actor:SetAttribute("Keen", k) end
				local say = if e.asked or (k or 0) >= 3 then "Give the wand" else "What are you after?"
				if e.ask.prompt.ActionText ~= say then e.ask.prompt.ActionText = say end
			end
		end
		for _, e in api.list() do off(e) end
	end)
end
return Line
