--!nonstrict
-- The shop goes wrong, server side. Owner: shop. Rules: Shared/ShopOdd. Listens to State only; no other module has to call it.
-- Day begins: plan. While customers come and go: make the change in a moment when nobody is looking at that spot, in a room somebody has been in today. A player rings it with chalk (a prompt on
-- the thing itself): right = put right, everybody learns the Mark, and trouble that was coming tonight comes softer (grudge.soft). Closing: whatever nobody saw is gone again.
-- State.odd = { on = {[id] = 1..3 how bold}, rings = {[id] = "cold" … "night" | "harmless"}, chalk = pieces left } for client/ShopOddView
local Players_ = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Odd = require(Shared.ShopOdd)
local Prompt = require(Shared.Prompt)
local State = require("./State")
local Cast = require("./Cast")
local Customers = require("./Customers")
local Maps = require("./Maps")
local ShopOdds = {}
local D = State.data
local rng = Random.new()
local function roll() return rng:NextNumber() end
ShopOdds.roll = roll
local g, served, lastId, seen, spots = nil, 0, nil, {}, {}
local function shop() return workspace:FindFirstChild(Cast.shop()) end
local prompts, labels = {}, {}
local function push()
	for id, pr in labels do -- the prompt itself says how much chalk is left; a ringed thing asks for nothing more
		pr.Enabled = g ~= nil and g.chalk > 0 and g.rings[id] == nil
		if g then pr.ObjectText = `{Odd.byId[id].name} · {g.chalk} chalk left` end
	end
	local on = {}
	for _, e in g and g.events or {} do if e.on then on[e.id] = Odd.bold(e, served) end end
	State.patch({ odd = if g then { on = on, rings = g.rings, chalk = g.chalk } else State.NIL })
end
-- where each thing is, for looking at and for the prompt. nil = this shop does not have it
local ANCHOR = { S1 = "Odd_Stool1", S2 = "Odd_PriceBoard", S3 = "Odd_Lantern1", S4 = "Odd_Portrait", S6 = "Odd_Box6", S7 = "Odd_Floorboard", S9 = "Odd_Clock", S10 = "Odd_Records", S14 = "Odd_Skeleton", S5 = "MirrorGlass", S15 = "Odd_DeadLamps" }
local PLACE = { S8 = "CatCorner", S11 = "OddWindow" } -- a marker, where there is nothing to touch
local function part(m) for _, d in m:GetDescendants() do if d:IsA("BasePart") then return d end end return nil end
local function find()
	spots = {}
	local m = shop()
	if not m then return end
	for _, q in Odd.list do
		local at
		if q.id == "S12" or q.id == "S13" then -- no thing, only a place: the hidden wrong version marks it
			local t = m:FindFirstChild("Toggle_Wrong_" .. q.id, true)
			local p = t and part(t)
			at = p and p.CFrame.Position
		elseif PLACE[q.id] then
			local c = Maps.marker(PLACE[q.id], Cast.shop())
			at = c and c.Position + Vector3.new(0, if q.id == "S8" then 1 else 0, 0)
			if q.id == "S8" and not (D.upgrades or {}).cat_basket then at = nil end -- no cat, nothing to stare
		else
			local t = m:FindFirstChild(ANCHOR[q.id], true)
			if t and t:IsA("BasePart") then at = t.CFrame.Position end
			local pv = t and t:GetAttribute("Pivot")
			local p = t and part(t)
			at = at or if pv then pv.Position elseif p then p.CFrame.Position else nil
			if q.id == "S1" and m:FindFirstChild("Toggle_Wrong_S1", true) then seen.extra = part(m:FindFirstChild("Toggle_Wrong_S1", true)) end
		end
		if at then spots[q.id] = at end
	end
end
local function roomOf(p) return if p.Y > 26 then "crown" elseif p.X > 15 then "hall" elseif p.Y > 12 then "upstairs" else "front" end
local function eyes()
	local l = {}
	for _, p in Players_:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then table.insert(l, r) end
	end
	return l
end
local function hidden(eye, at, who) -- a wall in between? glass and railings do not hide anything
	local ok, r = pcall(function()
		local prm, skip = RaycastParams.new(), { who }
		prm.FilterType = Enum.RaycastFilterType.Exclude
		for _ = 1, 5 do
			prm.FilterDescendantsInstances = skip
			local hit = workspace:Raycast(eye, at - eye, prm)
			if not hit or (hit.Position - at).Magnitude < 2.5 then return false end
			local s = hit.Instance.Size
			if hit.Instance.Transparency < 0.3 and s.X * s.Y * s.Z / math.min(s.X, s.Y, s.Z) > 30 then return true end
			table.insert(skip, hit.Instance)
		end
		return false
	end)
	return ok and r
end
local function watched(r, at)
	local eye = r.Position + Vector3.new(0, 2, 0)
	return Odd.sees(eye, r.CFrame.LookVector, at) and not hidden(eye, at, r.Parent)
end
local function free(id) -- may it change now?
	local at = spots[id]
	if not at or not (seen[Odd.byId[id].room]) then return false end
	for _, r in eyes() do
		if watched(r, at) or (id == "S1" and seen.extra and watched(r, seen.extra.CFrame.Position)) then return false end
	end
	return true
end
-- is this trouble coming before tomorrow morning? a raid comes in the night itself, the others are found at the next dawn (Game.consequences)
local function due(x) return x.day <= (if x.kind == "raid" then D.day else D.day + 1) end
function ShopOdds.ring(player, id)
	if not g or D.phase ~= "Day" then return end
	local what, e = Odd.chalk(g, id)
	local q = Odd.byId[id]
	if what == "again" then return end
	if what == "empty" then return Cast.toast("chalk_empty", {}, "No chalk left today.", "bad", "chalk", { player }) end
	if what == "wrong" then
		Cast.toast("chalk_wrong", { thing = q.name, player = player.DisplayName }, "{player} has drawn on the furniture. {thing}: nothing wrong at all.", "bad", "chalk")
		if Customers.nudge then Customers.nudge(0.06) end
		D.flags.chalked = q.name -- for the Candle: "WANDSHOP CHALKS OWN TEAPOT"
	elseif what == "harmless" then
		Cast.toast("chalk_harmless", {}, q.no, "info", "chalk")
	else
		local tail = if e.night then " Whatever was coming tonight knows you have seen it." else ` The chalk has turned: {Odd.words[e.mark]}.`
		Cast.toast("chalk_right", {}, q.yes .. tail, "good", "chalk")
		if e.night then for _, x in D.flags.grudges or {} do if x.kind == e.night and due(x) then x.soft = true break end end end
		State.patch({ flags = D.flags })
	end
	ShopOdds.last = { what = what, id = id }
	push()
end
local function clearPrompts()
	for _, p in prompts do p:Destroy() end
	prompts, labels = {}, {}
end
local function hang()
	clearPrompts()
	for id, at in spots do
		local a = Instance.new("Part")
		a.Name, a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency, a.Size = "ChalkSpot", true, false, false, false, 1, Vector3.new(0.4, 0.4, 0.4)
		a.CFrame = CFrame.new(at.X, math.min(at.Y, if at.Y < 12 then 5 else at.Y), at.Z)
		a.Parent = workspace
		local pr = Prompt.make(a, { action = "Ring it with chalk", object = Odd.byId[id].name, hold = 0.8, dist = if id == "S14" then 40 elseif id == "S15" then 9 else 7 }, function(p) ShopOdds.ring(p, id) end)
		pr:SetAttribute("Thing", Odd.byId[id].name)
		table.insert(prompts, a)
		labels[id] = pr
	end
end
function ShopOdds.begin()
	find()
	served, lastId = 0, nil
	seen.front, seen.upstairs, seen.crown, seen.hall = nil, nil, nil, nil
	local f = D.flags
	f.oddSince = f.oddSince or {}
	local have = {}
	for id in spots do
		have[id] = true
		f.oddSince[id] = f.oddSince[id] or D.day
	end
	local cases, tonight, finale = {}, {}, false
	for i, c in Customers.today do cases[i] = { guilty = c.guilty == true and c.special == nil, sign = c.sign } finale = finale or c.special == "hollow" end
	for _, x in f.grudges or {} do if due(x) then tonight[x.kind] = true end end
	local ev = Odd.plan(ShopOdds.roll, { day = D.day, stage = D.stage, cases = cases, tonight = tonight, since = f.oddSince, recent = f.oddRecent, have = have, finale = finale })
	g = Odd.new(ev)
	if next(spots) then hang() end
	push()
end
function ShopOdds.stop()
	if not g then return end
	for _, e in g.events do if e.on or e.found then
		D.flags.oddRecent = D.flags.oddRecent or {}
		table.insert(D.flags.oddRecent, 1, e.id)
		while #D.flags.oddRecent > 3 do table.remove(D.flags.oddRecent) end
	end end
	g = nil
	clearPrompts()
	push()
end
function ShopOdds.tick()
	if not g then return end
	for _, r in eyes() do 
		seen[roomOf(r.Position)] = true
		if seen.hall then seen.crown = true end -- the skull hangs over the whole hall
	end
	local changed = false
	for _, e in g.events do
		-- from the moment the one before him is being served until he is at the counter himself
		if not e.on and not e.found and not e.gone and served >= e.at - 1 then
			if e.mark and served > e.at then e.gone = true -- nobody ever looked away and he has left: it lets the day pass
			elseif free(e.id) then
				e.on, e.since, changed = true, served, true
			end
		end
	end
	if changed then push() end
end
function ShopOdds.start()
	State.changed:Connect(function(patch)
		if patch.phase ~= nil then
			if D.phase == "Day" then task.defer(ShopOdds.begin) else ShopOdds.stop() end
		end
		if patch.customer ~= nil and g then
			local c = D.customer
			if type(c) == "table" and c.id ~= lastId then
				lastId = c.id
				served += 1
				push()
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(ShopOdds.tick)
			if not ok then warn("[ShopOdds] " .. tostring(err)) end
		end
	end)
end
function ShopOdds.debug() return g, served, spots, seen end
return ShopOdds
