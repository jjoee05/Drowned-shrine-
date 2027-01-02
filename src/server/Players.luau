--!nonstrict
-- Who is here: spawning, coats, health, knock-outs and revives, equipped wand, ready flags. Owner: core.
-- Players.list() → {Player}  .info(player) → info  .damage(p, n, fromPos) .heal(p, n) .isUp(p) .revive(p, by?) .teleport(p, cf, areaKey) .root(p) .uid(p) .byUid(uid)
-- info = {player, uid, coat, hp, maxHp, down, ready, wandId, where, lastHurt, active (os.clock of the last input)}
-- Players.joined / left : Signal(player). Players.home = fn(player) → CFrame, areaKey  (Game sets it: where a fresh character belongs right now)
local PlayerService = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Prompt = require(Shared.Prompt)
local State = require("./State")
local Players = {}
Players.joined, Players.left, Players.downed = Signal.new(), Signal.new(), Signal.new()
Players.home = nil :: any
Players.fighting = false -- true while a night job or a raid runs: knocked-out players wait for a friend
Players.maxHp = 100
Players.world = false -- Game sets it once the street is there
local infos: { [Player]: any } = {}
local order: { Player } = {}
local Looks = nil :: any
local queued = false
local guests: { [any]: boolean } = {} -- the stand-ins of the hall's test (server/HallMates): they can be found and asked, and are in no list and no save
function Players.guest(g, info) infos[g], guests[g] = info, if info then true else nil end
function Players.uid(p: Player): string return tostring(p.UserId) end
function Players.list(): { Player } return table.clone(order) end
function Players.info(p: Player): any return infos[p] end
function Players.byUid(uid: string): Player?
	for _, p in order do if Players.uid(p) == uid then return p end end
	for g in guests do if Players.uid(g) == uid then return g end end
	return nil
end
function Players.root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
-- replicate (once per frame however often it is called)
function Players.publish()
	if queued then return end
	queued = true
	task.defer(function()
		queued = false
		local t = {}
		for _, p in order do
			local i = infos[p]
			t[i.uid] = { name = p.DisplayName, coat = i.coat, ready = i.ready, hp = math.floor(i.hp + 0.5), maxHp = i.maxHp, down = i.down, wandId = i.wandId, where = i.where }
		end
		State.patch({ players = t })
	end)
end
function Players.isUp(p: Player): boolean
	local i = infos[p]
	return i ~= nil and not i.down and Players.root(p) ~= nil
end
local function setDown(p, down)
	local i = infos[p]
	i.down = down
	p:SetAttribute("Down", if down then true else nil)
	p:SetAttribute("SpeedMul", if down then 0 else nil)
	p:SetAttribute("AnimT0", workspace:GetServerTimeNow())
	p:SetAttribute("Anim", if down then "down" else "idle")
	local root = Players.root(p)
	if root then
		local old = root:FindFirstChild("Revive")
		if old then old:Destroy() end
		if down and Players.fighting then
			Prompt.make(root, { name = "Revive", action = "Help up", object = p.DisplayName, hold = 2.5, dist = 8 }, function(friend)
				if friend ~= p and Players.isUp(friend) then Players.revive(p, friend) end
			end)
		end
	end
	Players.publish()
end
function Players.damage(p: Player, n: number, from: Vector3?)
	local i = infos[p]
	if not i or i.down or not Players.root(p) or type(n) ~= "number" or n ~= n or n <= 0 then return end
	i.hp = math.max(0, i.hp - n)
	i.lastHurt = os.clock()
	Net.fire(p, "Hurt", { amount = n, from = from })
	if i.hp <= 0 then
		setDown(p, true)
		Players.downed:Fire(p)
		if not Players.fighting then -- nobody lies on the shop floor for long
			task.delay(5, function() if infos[p] == i and i.down then Players.revive(p) end end)
		end
	else
		Players.publish()
	end
end
function Players.heal(p: Player, n: number)
	local i = infos[p]
	if not i or i.down then return end
	i.hp = math.min(i.maxHp, i.hp + n)
	Players.publish()
end
function Players.revive(p: Player, by: Player?)
	local i = infos[p]
	if not i or not i.down then return end
	i.hp = math.max(1, i.maxHp * 0.5)
	i.lastHurt = os.clock()
	setDown(p, false)
	local root = Players.root(p)
	if root then Net.all("FX", "revive", root.CFrame, {}) end
	if by and Players.stat then Players.stat(by, "revives", 1) end
end
Players.stat = nil :: any -- Economy.stat, set by Economy
function Players.restoreAll()
	for _, i in infos do
		i.maxHp = Players.maxHp
		i.hp = i.maxHp
		if i.down then setDown(i.player, false) end
	end
	Players.publish()
end
function Players.setReady(p: Player, on: boolean)
	local i = infos[p]
	if i and i.ready ~= on then
		i.ready = on
		Players.publish()
	end
end
function Players.clearReady()
	for _, i in infos do i.ready = false end
	Players.publish()
end
function Players.equip(p: Player, wandId: string?)
	local i = infos[p]
	if not i then return false end
	if wandId then
		if not State.data.wands[wandId] or State.data.wands[wandId].keep then return false end -- keep: somebody in the queue has chosen it (server/DayLine)
		for _, o in infos do if o ~= i and o.wandId == wandId then return false end end
	end
	i.wandId = wandId
	Players.publish()
	return true
end
-- a wand left the shop: nobody can be holding it
function Players.dropWand(wandId: string)
	for _, i in infos do if i.wandId == wandId then i.wandId = nil end end
	Players.publish()
end
function Players.wandOf(p: Player): any
	local i = infos[p]
	return i and i.wandId and State.data.wands[i.wandId] or nil
end
-- before a night: everybody without a wand gets the best one that nobody has
function Players.autoEquip()
	local used, free = {}, {}
	for _, i in infos do
		if i.wandId and not State.data.wands[i.wandId] then i.wandId = nil end
		if i.wandId then used[i.wandId] = true end
	end
	for id, w in State.data.wands do if not used[id] and not w.keep then table.insert(free, w) end end
	table.sort(free, function(a, b) return if a.power ~= b.power then a.power > b.power else a.id < b.id end)
	for _, p in order do
		local i = infos[p]
		if not i.wandId and #free > 0 then i.wandId = table.remove(free, 1).id end
	end
	Players.publish()
end
function Players.teleport(p: Player, cf: CFrame, areaKey: string?)
	local i = infos[p]
	if not i then return end
	i.spawnCF = cf
	if areaKey then
		if string.sub(areaKey, 1, 5) == "Area_" and not (State.data.stage == 1 and State.data.phase ~= "Demo" and string.match(areaKey, "^Area_road")) then i.where = areaKey else i.where = "Shop" end
	end
	local c, root = p.Character, Players.root(p)
	if c and root then
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
		c:PivotTo(cf + Vector3.new(0, 3.1, 0))
	end
	Players.publish()
	if areaKey then Net.fire(p, "Teleported", areaKey) end
end
local function spawnChar(p)
	local i = infos[p]
	if not i or i.spawning then return end
	i.spawning = true
	local t = 0
	while not Players.world and t < 40 do t += task.wait(0.1) end -- nobody appears before there is a street to stand on
	for _ = 1, 3 do
		if p.Parent ~= PlayerService then break end
		local ok, err = pcall(function() p:LoadCharacter() end)
		if ok then break end
		warn("[Players] spawn " .. p.Name .. ": " .. tostring(err))
		task.wait(1)
	end
	i.spawning = false
	if infos[p] ~= i then return end
	local c = p.Character
	local root = c and c:WaitForChild("HumanoidRootPart", 8)
	if not root or infos[p] ~= i then return end
	local cf, area
	if Players.home then cf, area = Players.home(p) end
	Players.teleport(p, i.keepCF or cf or i.spawnCF or CFrame.new(0, 0, -16), area)
	i.keepCF = nil
	if i.down then setDown(p, true) end
	local hum = c:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function() -- fell out of the world, or reset
			task.wait(1.2)
			if infos[p] == i and p.Character == c then spawnChar(p) end
		end)
	end
end
Players.respawn = spawnChar
local function add(p)
	if infos[p] then return end
	local coat = 1
	local taken = {}
	for _, i in infos do taken[i.coat] = true end
	while taken[coat] and coat < 4 do coat += 1 end
	local i = { player = p, uid = Players.uid(p), coat = coat, hp = Players.maxHp, maxHp = Players.maxHp, down = false, ready = false, wandId = nil, where = "Shop", lastHurt = -99, active = os.clock() }
	infos[p] = i
	table.insert(order, p)
	p:SetAttribute("Model", "apprentice")
	p:SetAttribute("Anim", "idle")
	p:SetAttribute("AnimT0", workspace:GetServerTimeNow())
	p:SetAttribute("Coat", coat)
	p:SetAttribute("Seed", coat * 101)
	if Looks and Looks.pc then
		local ok, look = pcall(Looks.pc, coat)
		if ok and look then p:SetAttribute("Look", game:GetService("HttpService"):JSONEncode(look)) end
	end
	Players.publish()
	Players.joined:Fire(p)
	spawnChar(p)
end
local function remove(p)
	if not infos[p] then return end
	infos[p] = nil
	local k = table.find(order, p)
	if k then table.remove(order, k) end
	Players.publish()
	Players.left:Fire(p)
end
function Players.touch(p: Player) -- they did something: not away
	local i = infos[p]
	if i then i.active = os.clock() end
end
function Players.awake(p: Player, seconds: number): boolean -- has walked or pressed something in so many seconds
	local i = infos[p]
	return i ~= nil and os.clock() - i.active < seconds
end
-- everybody who is really here: somebody who has not moved or pressed anything for three minutes is not waited for
function Players.present(): { Player }
	local r, t = {}, os.clock()
	for _, p in order do if t - infos[p].active < 180 then table.insert(r, p) end end
	return if #r > 0 then r else table.clone(order)
end
function Players.init()
	local l = Shared:FindFirstChild("Looks")
	if l then
		local ok, m = pcall(require, l)
		if ok then Looks = m else warn("[Players] Looks: " .. tostring(m)) end
	end
	Net.on("EquipWand", function(p, wandId)
		Players.touch(p)
		if wandId == nil or type(wandId) == "string" then Players.equip(p, wandId) end
	end)
end
function Players.start()
	PlayerService.PlayerAdded:Connect(add)
	PlayerService.PlayerRemoving:Connect(remove)
	for _, p in PlayerService:GetPlayers() do task.spawn(add, p) end
	task.spawn(function() -- slow recovery when nothing has hit you for a while; rescue from falling
		while true do
			task.wait(1)
			local t = os.clock()
			for p, i in infos do
				if not i.down and i.hp < i.maxHp and t - i.lastHurt > 8 then Players.heal(p, if Players.fighting then 2 else 12) end
				local r = Players.root(p)
				if r then
					local d = if i.lastPos then ((r.Position - i.lastPos) * Vector3.new(1, 0, 1)).Magnitude else 0
					i.lastPos = r.Position
					if d > 0.5 then
						i.active = t
						if d < 40 and Players.stat then Players.stat(p, "walked", d) end
					end
				end
				if r and i.spawnCF and r.Position.Y < i.spawnCF.Position.Y - 160 then Players.teleport(p, i.spawnCF, nil) end
			end
		end
	end)
end
return Players
