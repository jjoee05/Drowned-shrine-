--!nonstrict
-- WALKING THERE. Owner: nights. In free time anybody may take the road to a place he has been before: no clock, no fight, a few things to pick up, and home again when he likes. The shop goes on for the others.
--   The signposts are the night board's own post (road and Lane) and one where you arrive in every night place. They open the map (client/UI/Map), and the map asks:  Net "Stroll" (place id | "home")
--   Stroll.go(player, id) → true | false, why      Stroll.home(player)      Stroll.recall() everybody, before a night, a film or a new house      Stroll.away[player] = place
-- Who may go where: Shared/WorldMap.can, the same words the map shows. The client's half (that place's sky and moon): client/Missions/stroll.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Prompt = require(Shared.Prompt)
local Actor = require(Shared.Actor)
local Balance = require(Shared.Balance)
local Items = require(Shared.Items)
local WM = require(Shared.WorldMap)
local State = require("./State")
local Maps = require("./Maps")
local Players = require("./Players")
local Gate = require("./LoadGate")
local Cast = require("./Cast")
local Economy = require("./Economy")
local Night = require("./Night")
local Folk = require("./StrollFolk")
local HallDoor = require("./HallDoor")
local Road = require(Shared.Road)
local Save = require("./Save")
local Stroll = { away = {} :: { [Player]: any }, FINDS = 3, LINGER = 25 }
local D = State.data
local busy = {} -- [player] = on the way just now
local found = {} -- [area] = { day, n } : three things a day in each place, for the whole shop
local dressed = {} -- [map model] = { signpost prompt, patches }
local mine = {} -- [area] = we put it up
local empty = {} -- [area] = since when nobody is there
local V3 = Vector3.new
local function ground(at)
	local ok, hit = pcall(workspace.Raycast, workspace, at + V3(0, 14, 0), V3(0, -60, 0))
	return if ok and hit then hit.Position else at
end
local function crowdAt(area) local n = 0 for _, q in Stroll.away do if q.area[1] == area then n += 1 end end return n end
local function others(p) -- is anybody left behind the counter?
	for _, q in Players.list() do if q ~= p and not Stroll.away[q] and not busy[q] then return true end end
	return false
end
local function where(p) return WM.byId[(Stroll.away[p] or {}).id or ""] end
-- what lies about on a walk: by the weights of a forage (Balance.forage), seen as what it is
local LOOK = { ash = "log_real", oak = "log_real", birch = "log_real", yew = "log_real", stormpine = "log_real", emberwood = "log_real", ghostwood = "log_real", feather = "still_feather", willow = "reeds_real", moonwater = "lily_pads", brass = "real_bucket", rope = "real_rope", resin = "stump_real", whisker = "nest", serpent = "nest", unicorn_taken = "nest", dragon_cinder = "nest", dragon_tempest = "nest", dragon_pale = "nest" }
local function lay(area, map)
	local f = found[area]
	if not f or f.day ~= D.day then f = { day = D.day, n = 0 } found[area] = f end
	local low, arrive = {}, Maps.marker("Arrive1", area)
	for i = 1, 8 do
		local m = Maps.marker("Forage" .. i, area)
		if m and arrive and math.abs(m.Position.Y - arrive.Position.Y) < 40 then table.insert(low, m) end
	end
	local list = Balance.forage[area] or Balance.forage.Area_oak
	local patches = {}
	for k = f.n + 1, Stroll.FINDS do
		if #low == 0 then break end
		local m = table.remove(low, (D.day * 7 + k * 5) % #low + 1)
		local mat = Road.pick(list, D.flags.road, D.stage, ((D.day * 37 + k * 53) % 100) / 100) -- what our road grows turns up more often (Shared/Road)
		local at = ground(m.Position)
		local _, a = pcall(Actor.spawn, LOOK[mat] or "branch_real", CFrame.new(at) * CFrame.Angles(0, k * 2.1, 0), { Look = { scale = if mat == "feather" then 0.9 else 0.5 } })
		local spot = Instance.new("Part")
		spot.Name, spot.Size, spot.Transparency, spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.CastShadow = "Find", V3(0.4, 0.4, 0.4), 1, true, false, false, false, false
		spot.CFrame = CFrame.new(at + V3(0, 1.6, 0))
		spot.Parent = map
		local e = { a = a, spot = spot }
		Prompt.make(spot, { action = "Pick up", object = (Items.materials[mat] or { name = "Something useful" }).name, hold = 0.5, dist = 9 }, function(p)
			if e.gone or not Stroll.away[p] then return end
			e.gone = true
			f.n += 1
			Economy.gift(mat, 1)
			Net.fire(p, "Sound", "step_grass", at, { pitch = 1.2 })
			Cast.toast("stroll_find", { what = (Items.materials[mat] or { name = mat }).name }, if f.n >= Stroll.FINDS then "{what}. That's all there is today." else "{what}. It goes in the pocket.", "good", "leaf", { p })
			spot:Destroy()
			if typeof(a) == "Instance" and a.Parent then a:Destroy() end
		end)
		table.insert(patches, e)
	end
	return patches
end
-- what the nights have changed for good. after[place](map, flags) → undo: a night that plays there again needs its place as it was
Stroll.after = {}
local STAYS = { roots = true, stump = true, stump_end = true }
function Stroll.after.oak(map, flags) -- it fell, and we rode it down the mountain: a stump, and a hole in the sky
	local log = flags.missions and flags.missions.oak
	local g = log and (log.n or 0) > 0 and map:FindFirstChild("Prop_night_oak", true)
	if not g then return nil end
	local was = {}
	local function set(p, t, c)
		table.insert(was, { p, p.Transparency, p.CanCollide })
		p.Transparency, p.CanCollide = t, c
	end
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") then
			if not STAYS[p.Name] then set(p, 1, false) elseif p.Name == "stump_end" then set(p, 0, false) end
		end
	end
	local trunk = map:FindFirstChild("OakTrunk", true)
	for _, p in if trunk then trunk:GetDescendants() else {} do if p:IsA("BasePart") then set(p, p.Transparency, false) end end
	return function() for _, e in was do if e[1].Parent then e[1].Transparency, e[1].CanCollide = e[2], e[3] end end end
end
function Stroll.after.bridge(map) -- it went into the gorge with him on it. He has put it back: nearly every plank, and nearly straight
	local g = map:FindFirstChild("BridgeSpan", true)
	if not g then return nil end
	local was, i = {}, 0
	for _, m in g:GetDescendants() do
		if string.find(m.Name, "bridge_plank", 1, true) and not m:IsA("BasePart") then
			i += 1
			local parts, wood = {}, nil
			for _, p in m:GetDescendants() do if p:IsA("BasePart") then table.insert(parts, p) if not wood or p.Size.Magnitude > wood.Size.Magnitude then wood = p end end end
			if wood and i % 3 == 0 then -- a plank and its nails go together
				local turn = wood.CFrame * CFrame.Angles(math.rad((i * 7) % 5 - 2), math.rad((i * 13) % 19 - 9), math.rad((i * 5) % 7 - 3)) * wood.CFrame:Inverse()
				for _, p in parts do
					table.insert(was, { p, p.CFrame, p.Transparency })
					if i % 12 == 0 then p.Transparency = 1 else p.CFrame = turn * p.CFrame end -- what your feet believe in stays whole
				end
			end
		end
	end
	return function() for _, e in was do if e[1].Parent then e[1].CFrame, e[1].Transparency = e[2], e[3] end end end
end
local function strip(area)
	local m = Maps.get(area)
	local q = m and dressed[m]
	if not q then return end
	for _, e in q.patches do
		if typeof(e.a) == "Instance" and e.a.Parent then e.a:Destroy() end
		if e.spot.Parent then e.spot:Destroy() end
	end
	if q.sign and q.sign.Parent then q.sign:Destroy() end
	if q.folk then q.folk.stop() end
	if q.undo then q.undo() end
	dressed[m] = nil
end
local function dress(area, map)
	if dressed[map] then return end
	local part = Maps.markerPart("Exit", area) or Maps.markerPart("Arrive1", area)
	local sign = nil
	if part then sign = Prompt.make(part, { action = "Read the signpost", object = "The way home, and elsewhere", dist = 11, name = "Signpost" }, function(p) Net.fire(p, "Open", "Map", { go = true }) end) end
	local place = WM.byArea[area]
	local ok, folk = pcall(Folk.start, place.id, {
		marker = function(name) return Maps.marker(name, area) end, ground = ground, flags = D.flags or {}, day = D.day,
		markers = function(name, n) local r = {} for i = 1, n do local m = Maps.marker(name .. i, area) if m then table.insert(r, m) end end return r end,
		people = function()
			local r = {}
			for p, q in Stroll.away do if q.area[1] == area then local x = Players.root(p) if x then table.insert(r, x) end end end
			return r
		end,
		sound = function(name, at, o) for p, q in Stroll.away do if q.area[1] == area then Net.fire(p, "Sound", name, at, o) end end end,
	})
	if not ok then warn("[Stroll] folk: " .. tostring(folk)) end
	local undo = Stroll.after[place.id] and Stroll.after[place.id](map, D.flags or {})
	dressed[map] = { undo = undo, sign = sign, patches = lay(area, map), folk = if ok then folk else nil }
end
local function leave(area) -- nobody there any more: the place is put away, unless a night has it
	strip(area)
	mine[area] = nil
	if Night.going == area then return end
	Maps.unload(area)
end
local function put(p, cf, area)
	Players.teleport(p, cf, area)
end
function Stroll.home(p: Player, why: string?)
	local q = Stroll.away[p]
	if not q or busy[p] then return false end
	busy[p] = true
	Gate.cover("Home", why, { p })
	Stroll.away[p] = nil
	Net.fire(p, "MissionCue", "over", {})
	if p.Parent then put(p, Cast.spot("SpawnShop1"), Cast.shop()) end
	Gate.settle({ Cast.shop() }, { p }, 8)
	Gate.lift({ p })
	busy[p] = nil
	return true
end
-- where one may set out: at the post, or where the road (or the Lane) leaves the picture
local ENDS = { "QueueStart", "QueueEnd" }
local function atEnd(p)
	local r = Players.root(p)
	if not r then return false end
	local home = if (D.stage or 1) >= 2 then "Street" else Cast.shop()
	for _, name in ENDS do
		local m = Maps.marker(name, home)
		if m and home == "Street" then m += V3(if m.Position.X < 0 then -19 else 19, 0, 0) end -- past the last of the old shops: there people stop to light a lamp
		if m and ((r.Position - m.Position) * V3(1, 0, 1)).Magnitude < 13 and math.abs(r.Position.Y - m.Position.Y) < 15 then return true end
	end
	return false
end
local function atStart(p)
	local m, r = Maps.marker("NightBoard", Cast.shop()) or Maps.marker("NightBoard", "Street"), Players.root(p)
	if not m or not r then return true end
	return ((r.Position - m.Position) * V3(1, 0, 1)).Magnitude <= 30 or atEnd(p)
end
function Stroll.go(p: Player, id: any): (boolean, string?)
	if type(id) ~= "string" or busy[p] or Night.live or Night.going then return false end
	local from = Stroll.away[p]
	if id == "home" or id == "road" or id == "lane" then return if from then Stroll.home(p) else false end
	if id == "hall" then return if from then false else HallDoor.go(p) end -- another server: not a walk
	local place = WM.byId[id]
	if not place or (from and from.id == id) then return false end
	local ok, why = WM.can(id, D, others(p))
	if not ok then
		Cast.toast("stroll_no", {}, why, "info", "moon", { p })
		return false, why
	end
	if not from then -- one sets out from the post
		if not atStart(p) then return false, "far" end
	end
	busy[p] = true
	local area = place.area[1]
	Gate.cover(place.name, place.way, { p })
	local map = Maps.load(area)
	if not map or not p.Parent or Night.live or Night.going then
		busy[p] = nil
		Gate.lift({ p })
		return false
	end
	empty[area], mine[area] = nil, true
	Players.touch(p)
	local k = crowdAt(area) % 4 + 1
	Stroll.away[p] = { id = id, area = place.area, at = Maps.marker("Arrive" .. k, area) or Maps.marker("Arrive1", area) }
	put(p, Stroll.away[p].at, area)
	local r = Players.root(p)
	if r then r.Anchored = true end
	dress(area, map)
	Net.fire(p, "MissionCue", "begin", { id = "stroll", area = area, place = id })
	Gate.settle({ area }, { p })
	if r then r.Anchored = false end
	Gate.lift({ p })
	busy[p] = nil
	return true
end
function Stroll.recall(why: string?)
	for p in table.clone(Stroll.away) do task.spawn(Stroll.home, p, why) end
end
-- the post by the road and the post in the Lane: the night board's, which has nothing to say by day
local function posts()
	for _, name in { Cast.shop(), "Street" } do
		local part = Maps.markerPart("NightBoard", name)
		if part and not part:FindFirstChild("Signpost") then
			Prompt.make(part, { action = "Read the signpost", object = "Where to?", dist = 12, name = "Signpost" }, function(p) Net.fire(p, "Open", "Map", { go = true }) end)
		end
		local q = part and part:FindFirstChild("Signpost")
		if q then q.Enabled = (D.stage or 1) >= 2 and WM.free(D) and WM.count(D) > 2 end -- as soon as there is one place to go to
		if q and q.Enabled and D.flags and not D.flags.mapTold and D.day >= (D.flags.movedDay or 0) + 2 and D.phase == "Dawn" and #Players.list() > 0 then -- once: there is a map, and a road
			D.flags.mapTold = true
			State.patch({ flags = D.flags })
			task.delay(6, function() Cast.toast("map_told", {}, "We have drawn a map. [Map] opens it. Or read the signpost, and take a walk.", "good", "book") end)
		end
	end
end
local asked = {} -- [player] = the map has opened by itself at this end of the road; again when he has been away from it
local function watch()
	posts()
	local open = (D.stage or 1) >= 2 and WM.free(D) and WM.count(D) > 2 -- not from the forest road: on day two Jamie was led from his new cart to the felled oak, in the dark, and nothing there told him what to do (his picture, 2 Jan 16:08)
	for _, p in Players.list() do
		if not Stroll.away[p] and not busy[p] then
			local now = open and atEnd(p)
			if now and not asked[p] then Net.fire(p, "Open", "Map", { go = true }) end
			asked[p] = now or nil
		end
	end
	for p, q in table.clone(Stroll.away) do
		local r = Players.root(p)
		if not p.Parent then Stroll.away[p] = nil
		elseif r and not busy[p] and q.at then
			local off = r.Position - q.at.Position
			if (off * V3(1, 0, 1)).Magnitude > 700 then -- somebody else has taken him home (a new morning, a film)
				Stroll.away[p] = nil
				Net.fire(p, "MissionCue", "over", {})
			elseif off.Y < -45 then
				Players.teleport(p, q.at, q.area[1])
				Cast.toast("stroll_fell", {}, "That was further down than it looked.", "info", "feather", { p })
			end
		end
	end
	local now = os.clock()
	for _, place in WM.LIST do
		local area = place.area[1]
		if place.id ~= "road" and place.id ~= "lane" and Maps.get(area) and mine[area] then
			local n = crowdAt(area)
			for p, b in busy do if b then n += 1 end end
			if n > 0 then empty[area] = nil
			elseif not empty[area] then empty[area] = now
			elseif now - empty[area] > Stroll.LINGER then
				empty[area] = nil
				leave(area)
			end
		end
	end
end
function Stroll.init()
	Net.on("Stroll", function(p, id) task.spawn(Stroll.go, p, id) end)
end
-- once for every shop, on the first free morning: what this road grows, for good. Kept in the save, where the map and the Guild Hall read it
function Stroll.road()
	if D.flags.road or not Save.key or D.phase ~= "Dawn" or D.day < 6 then return end -- one new thing at a time: by then one has picked things up, and made something of them
	local id = tonumber(string.match(Save.key, "(%d+)$"))
	if not id then return end
	D.flags.road = Road.of(id)
	State.patch({ flags = D.flags })
	local what = Road.words(D.flags.road, D.stage)
	if what then task.delay(20, function() Cast.toast("road_grows", {}, `Plenty of {what} round here: you will find more of it than other players do.`, "info", "leaf") end) end
end
function Stroll.start()
	task.spawn(function() while not D.flags.road do task.wait(2) Stroll.road() end end)
	local was = D.phase
	State.changed:Connect(function(patch)
		if patch.phase and patch.phase ~= was then
			was = patch.phase
			if was == "Day" then -- whoever is out may stay out, if somebody is in
				local n = 0
				for _, p in Players.list() do if not Stroll.away[p] then n += 1 end end
				if n == 0 then Stroll.recall(if (D.stage or 1) == 1 then "We are open, and there is nobody at the cart" else "The shop is open, and nobody is in it") end
			elseif was ~= "Closing" and was ~= "Dawn" then
				Stroll.recall("It is getting dark")
				for _, place in WM.LIST do strip(place.area[1]) end -- a night lays out its own things
				for _, place in WM.LIST do if place.id ~= "road" and place.id ~= "lane" then empty[place.area[1]] = -1e9 end end -- and what is not wanted tonight goes as soon as the last of us is home
			end
			task.defer(posts)
		end
	end)
	task.spawn(function() -- whoever lives out there, twelve times a second, only while somebody is looking
		while true do
			local dt = task.wait(if next(dressed) then 1 / 12 else 0.5)
			for _, q in dressed do
				if q.folk and not q.folk.broken and next(Stroll.away) then
					local ok, err = pcall(q.folk.step, math.min(dt, 0.25))
					if not ok then
						q.folk.broken = true
						warn("[Stroll] folk: " .. tostring(err))
					end
				end
			end
		end
	end)
	task.spawn(function()
		local home = nil
		while true do
			if Players.home and Players.home ~= home then -- a fresh body belongs where it was walking
				local old = Players.home
				home = function(p)
					local q = Stroll.away[p]
					if q and q.at then return q.at, q.area[1] end
					return old(p)
				end
				Players.home = home
			end
			local ok, err = pcall(watch)
			if not ok then warn("[Stroll] " .. tostring(err)) end
			task.wait(1)
		end
	end)
end
return Stroll
