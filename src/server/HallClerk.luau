--!nonstrict
-- THE GUILD CLERK at his desk by the doors of the hall. Owner: front. Words: Shared/ClerkWords. Stands at marker Clerk of Area_hall. server/HallRoom calls Clerk.start(Saves) once.
-- Whoever comes near him for the first time in a visit is greeted; after that one presses to hear more. He speaks to one at a time, and only that one reads it. What somebody has heard is kept in his own save (flags.clerk), so the Clerk never tells him twice.
local Shared = game:GetService("ReplicatedStorage").Shared
local Actor, Looks, Words, Prompt = require(Shared.Actor), require(Shared.Looks), require(Shared.ClerkWords), require(Shared.Prompt)
local Maps, Players, Cast = require("./Maps"), require("./Players"), require("./Cast")
local MAP = "Area_hall"
local Clerk: any = {}
local Saves: any = nil
local here: any = nil
local seen: { [Player]: any } = {} -- { greeted, n, told (for who has no save), since }
local queue: { Player } = {}
local busy = false
local function at(p) local r = Players.root(p) return r and here and (r.Position - here.Position).Magnitude or math.huge end
local function speak(p)
	local q = seen[p]
	if not q then return end
	local uid = Players.uid(p)
	local save = Saves.saveOf(uid)
	local told = if save and type(save.flags) == "table" and type(save.flags.clerk) == "table" then save.flags.clerk else q.told
	local id, text, mood = Words.pick(save, told, q.n)
	q.n += 1
	if id then
		q.told[id] = true
		if save then Saves.change(uid, function(s)
			s.flags = s.flags or {}
			s.flags.clerk = type(s.flags.clerk) == "table" and s.flags.clerk or {}
			s.flags.clerk[id] = true
		end) end
	end
	local r = Players.root(p)
	if r and here.Parent then here:SetAttribute("LookAt", r.Position + Vector3.new(0, 1.5, 0)) end
	Cast.say(Words.NAME, text, { actor = here, mood = mood, to = { p } })
end
local function run()
	if busy then return end
	busy = true
	while #queue > 0 do
		local p = table.remove(queue, 1) :: Player
		if p.Parent and at(p) < Words.NEAR + 5 then
			local ok, e = pcall(speak, p)
			if not ok then warn("[HallClerk] " .. tostring(e)) end
		end
	end
	if here and here.Parent then here:SetAttribute("LookAt", nil) end
	busy = false
end
function Clerk.ask(p: Player)
	if not seen[p] or table.find(queue, p) then return end
	seen[p].greeted = true
	table.insert(queue, p)
	task.spawn(run)
end
function Clerk.start(saves)
	Saves = saves
	local m = Maps.marker("Clerk", MAP)
	local part = Maps.markerPart("Clerk", MAP)
	if not m then return warn("[HallClerk] the hall has no marker Clerk") end
	local desk = m.Position + Vector3.new(0, 0, -6)
	here = Actor.spawn("customer", CFrame.lookAt(m.Position, desk), { Who = "clerk", Anim = "idle", Breath = false, Look = Looks.finish({ person = Words.WHO, groups = { body = "slim", outfit = "coat", cloak = "none", head = "long", nose = "long", hair = "short", beard = "none", brow = "bushy", hat = "none", extra = "none" }, colors = {} }) }, nil, "clerk")
	if part then Prompt.make(part, { name = "Clerk", action = "Talk", object = Words.NAME, dist = Words.NEAR }, Clerk.ask) end
	local function come(p) seen[p] = { greeted = false, n = 0, told = {}, since = os.clock() } end
	Players.joined:Connect(come)
	Players.left:Connect(function(p)
		seen[p] = nil
		local i = table.find(queue, p)
		if i then table.remove(queue, i) end
	end)
	for _, p in Players.list() do come(p) end
	task.spawn(function()
		while here and here.Parent do
			task.wait(0.5)
			for p, q in seen do
				-- his bag is still being opened: a moment's patience, or the Clerk would take a shopkeeper for a stranger
				if not q.greeted and at(p) < Words.NEAR and (Saves.saveOf(Players.uid(p)) or os.clock() - q.since > 15) then Clerk.ask(p) end
			end
		end
	end)
end
function Clerk._here() return here end -- tests
return Clerk
