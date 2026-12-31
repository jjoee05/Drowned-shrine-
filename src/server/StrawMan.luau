--!nonstrict
-- THE STRAW MAN by the shop: try a wand on somebody who does not mind. Owner: hands (31 Dec).
-- "Practise" at him by day: your wand's light and heavy work (Shared/WandArts), nothing is spent and nobody is hurt: he swings a big wooden spoon, so that the parry can be learnt, and every third swing is
-- one to step out of. It ends when you walk away, when you have stood still for a while, when night falls, or at once when a real fight begins (Combat.serial tells). One player at a time; the others look on.
-- He stands where there is room on the real maps (searched 31 Dec with the parts of every shop): the pavement left of the shop front in town, across the road in the forest.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Prompt = require(Shared.Prompt)
local State = require("./State")
local Maps = require("./Maps")
local Players = require("./Players")
local Cast = require("./Cast")
local Combat = require("./Combat")
local Night = require("./Night")
local D = State.data
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local S: any = { live = nil }
local SPOT = { -- x, z, what he looks at x, z
	town = { -19, -5.4, -19, -20 }, Area_road = { 19990.5, 3989.6, 19991.5, 3999 }, Area_road2 = { 22490, 3989, 22491, 3999 }, Area_road3 = { 24990, 3989.1, 24991, 3999 },
}
local REACH, FAR, IDLE = 6.6, 19, 75
local man: any, place: string? = nil, nil
local OPEN = { Dawn = true, Day = true, Closing = true }
local rng = Random.new()
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function ground(x: number, z: number, near: number): number
	local skip = { Actor.folder() }
	for _, p in Players.list() do if p.Character then table.insert(skip, p.Character) end end
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(V3(x, near + 7, z), V3(0, -14, 0), params)
	return if hit then hit.Position.Y else near
end
local function text(l: { string }): string return l[rng:NextInteger(1, #l)] end
local BYE = { "He has seen worse.", "He says nothing. He never does.", "A bit of him is on your sleeve.", "He would like it known that he was winning." }
local function stop(s, quiet: boolean?)
	if S.live ~= s then return end
	S.live = nil
	s.e.o.onHit, s.e.o.onStagger = nil, nil
	s.e:remove()
	if Combat.serial == s.serial then Combat.setActive(false) end
	if man and man.Parent then
		Actor.anim(man, "bow")
		man:SetAttribute("LookAt", nil)
	end
	if s.p.Parent and not quiet and s.hits > 0 then
		local l = {}
		if s.three > 0 then table.insert(l, `three in time: {s.three}`) end
		if s.perfect > 0 then table.insert(l, `perfect: {s.perfect}`) end
		if s.parry > 0 then table.insert(l, `sent back: {s.parry}`) end
		if s.step > 0 then table.insert(l, `stepped out: {s.step}`) end
		Net.fire(s.p, "Toast", { text = text(BYE) .. (if #l > 0 then " " .. string.upper(string.sub(l[1], 1, 1)) .. string.sub(table.concat(l, ", "), 2) .. "." else ` {s.hits} hits.`), tone = "good", icon = "wand" })
	end
end
S.stop = function() if S.live then stop(S.live, true) end end
local function play(s)
	local p = s.p
	local nextSwing, swings = os.clock() + 5, 0
	while S.live == s do
		task.wait(0.1)
		if S.live ~= s then return end
		local r = Players.root(p)
		local d = if r then ((r.Position - man.Position) * FLAT).Magnitude else 1e9
		if not r or not p.Parent or not Players.isUp(p) or d > FAR or not OPEN[D.phase] or Combat.serial ~= s.serial or Night.live or os.clock() - s.last > IDLE then return stop(s) end
		man:SetAttribute("LookAt", r.Position + V3(0, 1.5, 0))
		if s.e:stunned() then nextSwing = math.max(nextSwing, os.clock() + 1.5) end
		if os.clock() > nextSwing and d < REACH + 1.5 then
			swings += 1
			local blue = swings % 3 == 0
			local wind = if swings < 4 then 1.15 else 0.8 -- slowly at first
			nextSwing = os.clock() + rng:NextNumber(3.4, 5.6)
			Actor.anim(man, "windup")
			Combat.tell(man, { time = wind, kind = "melee", noward = blue or nil })
			task.wait(wind - 0.16)
			if S.live ~= s then return end
			if not s.e:stunned() then
				Actor.anim(man, "swing")
				Net.all("Sound", "whoosh", man.Position + V3(0, 4, 0))
				task.wait(0.16)
				r = Players.root(p)
				if S.live ~= s or not r then return stop(s) end
				local v = (r.Position - man.Position) * FLAT
				if v.Magnitude < REACH then
					local info = Players.info(p)
					local res = Combat.hurt(p, if info and info.hp > 40 then 5 else 0, man.Position, { source = s.e, noward = blue, kind = "spoon" })
					if res == "hit" then
						Combat.push(p, (if v.Magnitude > 0.2 then v.Unit else V3(0, 0, -1)) * 13 + V3(0, 4, 0), 0.2)
						Net.all("Sound", "bench_thump", r.Position)
					elseif res == "dodge" then s.step += 1 elseif res == "parry" then s.parry += 1 end
				end
			end
		end
	end
end
function S.begin(p: Player)
	if S.live then
		if S.live.p == p then stop(S.live) end -- "enough"
		return
	end
	if not man or Combat.active or Night.live or Players.fighting or not OPEN[D.phase] or not Players.isUp(p) then return end
	if not Combat.wandOf(p) then
		local id = next(D.wands or {})
		if id then Players.equip(p, id) end
		if not Combat.wandOf(p) then
			Net.fire(p, "Toast", { text = "You need a wand for that. He can wait.", tone = "info", icon = "wand" })
			return
		end
	end
	Combat.init()
	Combat.setActive(true, function() return { p } end)
	for _, q in Players.list() do if q ~= p then Net.fire(q, "MissionCue", "combat", { on = false }) end end
	local s: any = { p = p, serial = Combat.serial, last = os.clock(), hits = 0, three = 0, perfect = 0, parry = 0, step = 0 }
	S.live = s
	s.e = Combat.enemy(man, { hp = 100000, radius = 1.15, height = 3.9, stagger = 90, stunTime = 1.6, parryStun = 1.8, zones = { { name = "chalk", off = V3(0, 3.45, -0.7), r = 0.45, mul = 1.6 } },
		onHit = function(e, info)
			e.hp = e.max
			s.last = os.clock()
			if info.kind == "burn" then return end
			s.hits += 1
			if info.beat == 3 then s.three += 1 end
			if info.perfect then s.perfect += 1 end
			if not e:stunned() then Actor.anim(man, "hurt") end
			Net.all("FX", "leafburst", CFrame.new(info.at or e:center()), { color = "#d9b45c", size = if info.kind == "heavy" then 1 else 0.35, small = info.kind ~= "heavy" }) -- straw
		end,
		onStagger = function() Actor.anim(man, "stun") task.delay(1.8, function() if man and S.live == s then Actor.anim(man, "idle") end end) end })
	task.spawn(function()
		local ok, err = pcall(play, s)
		if not ok then warn("[StrawMan] " .. tostring(err)) end
		stop(s)
	end)
end
local function put(name: string, map: string)
	local q = SPOT[name]
	if man then man:Destroy() end
	local base = Cast.spot("Till").Position.Y
	local y = ground(q[1], q[2], base)
	local at = V3(q[1], y, q[2])
	man = Actor.spawn("straw_man", CFrame.lookAt(at, V3(q[3], y, q[4])), {}, nil, "StrawMan")
	place = map
	local pr = Prompt.make(man, { action = "Practise", object = "The straw man", hold = 0.25, dist = 9, name = "StrawManPrompt" }, S.begin)
	S.prompt = pr
end
function S.where() return man end
function S.start()
	task.spawn(function()
		while true do
			task.wait(1)
			local map = Cast.shop()
			local name = if Cast.onRoad() then map else "town"
			local up = D.phase ~= "Title" and D.phase ~= "Demo" and SPOT[name] ~= nil and Maps.get(if name == "town" then "Street" else map) ~= nil
			if up and (place ~= name or not man or not man.Parent) then
				S.stop()
				put(name, name)
			elseif not up and man and not S.live then
				man:Destroy()
				man, place = nil, nil
			end
			if S.prompt and S.prompt.Parent then
				S.prompt.Enabled = OPEN[D.phase] == true and not Night.live and (S.live ~= nil or not Combat.active)
				S.prompt.ActionText = if S.live then "That will do" else "Practise"
			end
		end
	end)
end
return S
