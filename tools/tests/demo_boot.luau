--!nocheck
-- lune run tools/tests/demo_boot [seconds] [device]   THE GRAPHICS DEMO at once (made from home_boot by hand: same two halves): every button pressed, all stages, the town, all customers.
-- THE WHOLE GAME AT ONCE: the real server (mock.luau, driven by robot players) and the real client, every module on its boot list, in one process. What the server sends to player 1
-- goes into the client; actors and maps are mirrored. Properties are checked against Roblox's own class database. Not checked: physics, looks, real engine quirks. Owner: home lead.
local process, fs, R = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local Mock, Bots, Stub = require("./mock"), require("./core_bots"), require("../uishot/stub")
local SECONDS, DEVICE, BOTS = tonumber(process.args[1]) or 900, process.args[2] or "gamepad", tonumber(process.args[3]) or 1
local function signal(W) return W.ev(W.inst("Folder"), "Destroying") end
-- ── the server ──
local REAL = process.args[6] -- a mission's id: every night is that job, with its real server and client code
local S = Mock.new({ seed = 3, modules = {}, quiet = true, demo = true })
-- ── the client ──
local W = Stub.new({ device = DEVICE, touch = DEVICE == "touch", images = false, w = tonumber(process.env.SHOT_W) or (DEVICE == "touch" and 1180 or 1920), h = tonumber(process.env.SHOT_H) or (DEVICE == "touch" and 820 or 1080) })
for _, m in { "Audio", "Controls", "Camera", "Hud" } do W.mods["src/client/" .. m] = nil end
W.mods["src/shared/gen/AssetIds"] = { packs = {}, audio = {}, images = {} }
for _, e in { "Triggered", "PromptShown", "PromptHidden", "PromptButtonHoldBegan", "PromptButtonHoldEnded", "PromptTriggered", "Ended", "Loaded", "Stopped", "DidLoop", "Heartbeat", "StateChanged", "Landed", "Jumping", "Died", "HealthChanged", "FreeFalling", "Touched", "AncestryChanged", "DescendantAdded", "DescendantRemoving", "AttributeChanged" } do W.events[e] = true end
local M = W.methods
function M:WaitForChild(n, t)
	local c = self:FindFirstChild(n)
	if c or t then return c end
	error("WaitForChild would hang for ever: " .. n, 2)
end
local tags, tagSignals = {}, {}
local function tagSignal(t, k)
	tagSignals[t] = tagSignals[t] or { added = signal(W), removed = signal(W) }
	return tagSignals[t][k]
end
function M:AddTag(t)
	tags[t] = tags[t] or {}
	if not tags[t][self] then
		tags[t][self] = true
		tagSignal(t, "added"):Fire(self)
	end
end
function M:RemoveTag(t) if tags[t] then tags[t][self] = nil end end
function M:HasTag(t) return tags[t] ~= nil and tags[t][self] == true end
function M:GetPivot() return self:IsA("BasePart") and self.CFrame or (self:FindFirstChildWhichIsA("BasePart", true) or { CFrame = R.CFrame.new() }).CFrame end
function M:GetBoundingBox() return R.CFrame.new(), R.Vector3.new(4, 4, 4) end
function M:PivotTo(cf) end
function M:Emit() end
function M:Clear() end
function M:Play() rawset(self, "_playing", true) end
function M:Stop() end
function M:Pause() end
function M:Resume() end
function M:ApplyImpulse() end
function M:Move() end
function M:GetState() return R.Enum.HumanoidStateType.Running end
function M:SetStateEnabled() end
function M:ChangeState() end
function M:InputHoldBegin() end
function M:InputHoldEnd() end
function M:SetNetworkOwner() end
function M:BreakJoints() end
-- parts: Position and Orientation follow the CFrame
W.get = {
	Position = function(i) if i:IsA("BasePart") then return (W.raw(i, "CFrame") or R.CFrame.new()).Position end return nil end,
	CFrame = function(i) if i:IsA("BasePart") or i:IsA("Camera") or i:IsA("Attachment") then return W.raw(i, "CFrame") or R.CFrame.new() end return nil end,
	AssemblyLinearVelocity = function() return R.Vector3.new(4, 0, 0) end,
	MoveDirection = function(i) if i._c == "Humanoid" then return R.Vector3.new(0.4, 0, 0) end return nil end,
	FloorMaterial = function(i) if i._c == "Humanoid" then return R.Enum.Material.Wood end return nil end,
	TimeLength = function(i) if i._c == "Sound" then return 2 end return nil end,
	IsPlaying = function(i) if i._c == "Sound" then return rawget(i, "_playing") == true end return nil end,
	IsLoaded = function(i) if i._c == "Sound" then return true end return nil end,
}
for k, v in { Health = 100, MaxHealth = 100, WalkSpeed = 16, HipHeight = 2 } do W.get[k] = function(i) if i._c == "Humanoid" then return W.raw(i, k) or v end return nil end end
W.set = { Position = function(i, v)
	if not i:IsA("BasePart") then return false end
	local c = W.raw(i, "CFrame") or R.CFrame.new()
	i.CFrame = c - c.Position + v
	return true
end }
local ws = W.inst("Workspace")
local cam = W.inst("Camera")
cam.Parent = ws
cam.CFrame = R.CFrame.new(0, 5, 0)
rawset(cam, "ViewportSize", W.camera.ViewportSize)
local wsMeta = {}
local extra = { CurrentCamera = cam, Terrain = W.inst("Folder") }
local wsp = setmetatable({}, { __index = function(_, k)
	if extra[k] then return extra[k] end
	if k == "GetServerTimeNow" then return function() return W.now + 1e6 end end
	if k == "Raycast" then return function(_, o, d) if d.Y < -0.5 then return { Position = R.Vector3.new(o.X, 0, o.Z), Normal = R.Vector3.new(0, 1, 0), Instance = extra.floor, Material = R.Enum.Material.Wood, Distance = o.Y } end return nil end end
	if k == "BulkMoveTo" then return function(_, ps, cs)
		if #ps ~= #cs then error(`BulkMoveTo: {#ps} parts, {#cs} CFrames`, 2) end
		for i, p in ps do
			if p._dead then error("BulkMoveTo: destroyed part " .. p.Name, 2) end
			if cs[i] ~= cs[i] or cs[i].X ~= cs[i].X then error("BulkMoveTo: NaN for " .. p.Name, 2) end
		end
	end end
	if k == "Blockcast" or k == "Spherecast" then return function() return nil end end
	if k == "GetPartBoundsInBox" or k == "GetPartBoundsInRadius" then return function() return {} end end
	local v = ws[k]
	if type(v) == "function" then return function(_, ...) return v(ws, ...) end end
	return v
end, __newindex = function(_, k, v) if k == "CurrentCamera" then extra[k] = v else ws[k] = v end end, __eq = function() return false end })
local setParent = M.setParent
function M.setParent(i, p) return setParent(i, if p == wsp then ws else p) end
-- Instance.new(…).Parent = workspace goes through the class database's setter: give it the real folder
local env = W.env
env.workspace = wsp
wsp:SetAttribute("Mode", "look")
env.type = function(x) if W.isInst(x) or x == wsp then return "userdata" end return type(x) end
env.RaycastParams = { new = function() return { FilterDescendantsInstances = {}, AddToFilter = function() end } end }
env.OverlapParams = env.RaycastParams
local floor = W.inst("Part")
floor.Name = "Floor"
extra.floor = floor
W.camera = cam
local sv = W.services
sv.RunService.PreSimulation, sv.RunService.PostSimulation, sv.RunService.PreAnimation = signal(W), signal(W), signal(W)
local remotes, meshes = W.inst("Folder"), W.inst("Folder")
meshes.Name = "Meshes"
meshes:SetAttribute("Ready", true)
local rsOld = sv.ReplicatedStorage
sv.ReplicatedStorage = setmetatable({}, { __index = function(_, k)
	if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) if n == "Meshes" then return meshes end return rsOld:WaitForChild(n) end end
	if k == "Meshes" then return meshes end
	return rsOld[k]
end })
sv.CollectionService = {
	GetTagged = function(_, t) local r = {} for i in tags[t] or {} do table.insert(r, i) end return r end, HasTag = function(_, i, t) return i:HasTag(t) end, AddTag = function(_, i, t) i:AddTag(t) end,
	GetInstanceAddedSignal = function(_, t) return tagSignal(t, "added") end, GetInstanceRemovedSignal = function(_, t) return tagSignal(t, "removed") end,
}
for _, n in { "SoundService", "ProximityPromptService", "ContentProvider", "Lighting" } do sv[n] = W.inst(n) end
M.PreloadAsync = function() end
sv.AssetService = { CreateEditableImage = function() error("not allowed here") end }
sv.UserGameSettings = nil
sv.LogService = { MessageOut = signal(W), GetLogHistory = function() return {} end }
sv.Stats = { GetTotalMemoryUsageMb = function() return 900 end }
env.UserSettings = function() return { GetService = function() return setmetatable({ SavedQualityLevel = { Value = 7 } }, { __index = function() return nil end }) end } end
sv.HapticService.SetMotor = function() end
sv.RunService.IsStudio = function() return false end
function M:GetSharedTexture() return "" end
rawset(cam, "NearPlaneZ", -0.1)
M.IsTenFootInterface = function() return DEVICE == "gamepad" end
W.events.MenuOpened, W.events.MenuClosed = true, true
local uis = sv.UserInputService
uis.WindowFocusReleased, uis.WindowFocused = signal(W), signal(W)
uis.PreferredInput = if DEVICE == "touch" then R.Enum.PreferredInput and R.Enum.PreferredInput.Touch else R.Enum.PreferredInput and R.Enum.PreferredInput.Gamepad
uis.GetMouseDelta = function() return R.Vector2.new(0, 0) end
-- the real maps, as the server would show them to a client
local loadedMaps = {}
local mapParts = 0
local function toClient(inst, parent)
	local ok, c = pcall(W.inst, inst.ClassName)
	if not ok then return end
	c.Name = inst.Name
	if inst:IsA("BasePart") then
		c.CFrame, c.Size = inst.CFrame, inst.Size
		mapParts += 1
	elseif inst:IsA("Attachment") then c.CFrame = inst.CFrame end
	for k, v in inst:GetAttributes() do c:SetAttribute(k, v) end
	for _, x in inst:GetChildren() do toClient(x, c) end
	c.Parent = parent
	for _, t in inst:GetTags() do c:AddTag(t) end
	return c
end
local function maps()
	for _, m in S.workspace:GetChildren() do
		local file = "build/maps/" .. m.Name .. ".rbxm"
		if not loadedMaps[m] and fs.isFile(file) then loadedMaps[m] = toClient(R.deserializeModel(fs.readFile(file))[1], ws) end
	end
	for m, c in loadedMaps do
		if m.Parent == nil then
			loadedMaps[m] = nil
			c:Destroy()
		end
	end
end
-- the player's body
local char, root, hum = W.inst("Model"), W.inst("Part"), W.inst("Humanoid")
char.Name, root.Name = "Jo", "HumanoidRootPart"
root.CFrame = R.CFrame.new(0, 3, -6)
root.Parent, hum.Parent, char.Parent = char, char, ws
local lp = W.player
lp.Character = char
local lpAttr = {}
local attrSig = {}
lp.GetAttribute = function(_, k) return lpAttr[k] end
lp.SetAttribute = function(_, k, v) lpAttr[k] = v if attrSig[k] then attrSig[k]:Fire() end end
lp.GetAttributeChangedSignal = function(_, k) attrSig[k] = attrSig[k] or signal(W) return attrSig[k] end
lp.CharacterAdded = lp.CharacterAdded or signal(W)
lp.CharacterRemoving = signal(W)
lp.FindFirstChild = function(_, n) if n == "PlayerGui" then return W.playerGui end return nil end
lp.WaitForChild = lp.FindFirstChild
lp.IsA = function(_, c) return c == "Player" or c == "Instance" end
-- ── boot, as init.client.luau does it ──
local src = fs.readFile("src/client/init.client.luau")
local mods, seen = {}, {}
local out_ = string.match(src, "local out = (%b{})")
local names_ = { "Demo" }
for n in string.gmatch(string.match(src, "local names = (%b{})"), '"(%w+)"') do if not string.find(out_, n .. " = true") then table.insert(names_, n) end end
for _, n in names_ do
	local ok, m = pcall(W.require, "src/client/" .. n)
	if ok then table.insert(mods, { n, m }) else table.insert(W.errors, `LOAD {n}: {m}`) print(`LOAD {n}: {m}`) end
end
local function stage(step)
	for i = 1, #mods do
		local e = mods[step == "start" and #mods + 1 - i or i]
		if type(e[2]) == "table" and e[2][step] then
			local t = coroutine.create(function()
				local ok, err = xpcall(e[2][step], function(x) return tostring(x) .. "\n" .. debug.traceback() end)
				if not ok then table.insert(W.errors, `{e[1]}.{step}: {err}`) print(`{e[1]}.{step}: {string.sub(err, 1, 600)}`) end
			end)
			coroutine.resume(t)
			if step == "init" and coroutine.status(t) == "suspended" then print(`note: {e[1]}.init yields (holds up everybody after it)`) end
		end
	end
end
stage("init")
stage("start")
-- ── wire the two together ──
S.boot()
maps()
local team = Bots.team()
for i = 1, BOTS do Bots.add(S, team, ({ "Jo", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.72 }) end
local first = team.bots[1]
if REAL then
	local Night = S.require("src/server/Night.luau")
	local Jobs, was = S.require("src/shared/Story/Jobs.luau"), Night.jobs
	Night.jobs = function()
		local j = Jobs[REAL] or {}
		return { { id = REAL, title = j.title or REAL, area = j.area or ("Area_" .. REAL), danger = 1, reward = {}, text = "test", unlocked = true, blurb = "test", kind = "legend" } }
	end
end
local inner = first.receive or first.handle
local mirror = {}
local function conv(v)
	if type(v) == "table" and mirror[v] then return mirror[v] end
	if type(v) == "table" and rawget(v, "_c") == nil and getmetatable(v) == nil then
		local r = {}
		for k, x in v do r[k] = conv(x) end
		return r
	end
	return v
end
local inbox = 0
S.tap = function(p, name, ...)
	if p ~= first.player then return end
	inbox += 1
	local a = table.pack(...)
	for i = 1, a.n do a[i] = conv(a[i]) end
	W.fire(name, table.unpack(a, 1, a.n))
end
local actorsC = W.inst("Folder")
actorsC.Name = "Actors"
actorsC.Parent = ws
local most = 0
local function sync()
	local f = S.workspace:FindFirstChild("Actors")
	local alive, n = {}, 0
	for _, a in f and f:GetChildren() or {} do
		alive[a] = true
		n += 1
		local c = mirror[a]
		if not c then
			c = W.inst("Part")
			c.Name = a.Name
			mirror[a] = c
			for k, v in a:GetAttributes() do c:SetAttribute(k, v) end
			c.CFrame = a.CFrame
			c.Parent = actorsC
			c:AddTag("Actor")
		end
		if c.CFrame ~= a.CFrame then c.CFrame = a.CFrame end
		for k, v in a:GetAttributes() do if c:GetAttribute(k) ~= v then c:SetAttribute(k, v) end end
		for k in c:GetAttributes() do if a:GetAttribute(k) == nil then c:SetAttribute(k, nil) end end
	end
	for a, c in mirror do
		if not alive[a] then
			mirror[a] = nil
			tagSignal("Actor", "removed"):Fire(c)
			if tags.Actor then tags.Actor[c] = nil end
			c:Destroy()
		end
	end
	most = math.max(most, n)
end
-- a restless player: random buttons and sticks on top of whatever is on the screen; what the client sends really reaches the server
local MONKEY = process.args[4] ~= "still"
local BUTTONS = { "ButtonA", "ButtonA", "ButtonA", "ButtonX", "ButtonX", "ButtonB", "ButtonY", "ButtonR2", "ButtonR2", "ButtonL2", "ButtonR1", "ButtonL1", "DPadUp", "DPadDown", "DPadLeft", "DPadRight", "ButtonL3", "ButtonR3", "ButtonSelect", "ButtonStart" }
local rnd = env.Random.new(tonumber(process.args[5]) or 11)
local forwarded, ignored, panels = 1, {}, {}
local lastPanel
local function monkey()
	W.stick.x, W.stick.y = rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1)
	local b = BUTTONS[rnd:NextInteger(1, #BUTTONS)]
	W.key(b)
	W.step(rnd:NextNumber() < 0.2 and 0.9 or 0.06, 1 / 30)
	W.key(b, false)
	local ok, UI = pcall(W.require, "src/client/UI")
	local name = ok and lastPanel
	if name then panels[tostring(name)] = (panels[tostring(name)] or 0) + 1 end
end
local back = {}
local function forward()
	for a, c in mirror do back[c] = a end
	while forwarded <= #W.sent do
		local m = W.sent[forwarded]
		forwarded += 1
		local a = {}
		for i = 2, #m do a[i - 1] = back[m[i]] or m[i] end
		ignored[m[1]] = (ignored[m[1]] or 0) + 1
		local ok, err = pcall(S.send, first.player, m[1], table.unpack(a))
		if not ok then table.insert(W.errors, "SEND " .. m[1] .. ": " .. tostring(err)) end
	end
end
local AR = W.require("src/client/ActorRenderer")
-- when a body goes to an impossible place, say which bone began it and what the actor was doing
do
	local Rig = W.require("src/shared/Rig")
	local solve, told = Rig.solve, 0
	Rig.solve = function(self, root)
		solve(self, root)
		for _, n in self.d.order do
			local w = self.world[n]
			if w and w.X ~= w.X and told < 3 then
				told += 1
				local who = "?"
				for i, e in AR.live do if e.rig == self then who = i.Name .. " " .. W.w .. " anim " .. tostring(e.s.anim) .. " animT " .. tostring(e.s.animT) .. " lookAt " .. tostring(e.s.lookAt) .. " aim " .. tostring(e.s.aim) .. " cf " .. tostring(e.cf) end end
				print("NaN starts at bone " .. n .. " pose " .. tostring(self.pose[n]) .. " root " .. tostring(root) .. " :: " .. who)
				for k, m in self.mem do if type(m) == "table" then for a, b in m do if type(b) == "number" and b ~= b then print("   mem", k, a, "is NaN") end end elseif type(m) == "number" and m ~= m then print("   mem", k, "is NaN") elseif typeof(m) == "Vector3" and m.X ~= m.X then print("   mem", k, "is NaN") end end
				break
			end
		end
	end
end
-- argument 7 = "duel": on the first day somebody comes to the counter who is an event (server/Visitors), and the real client has to show it: the lights, the lanterns, the lock. Owner: cast
local VISIT, vis = process.args[7], { dark = 0, out = 0, lamps = 0, lock = 0, back = false }
if VISIT then
	S.require("src/server/Visitors.luau").plan = function() return { id = VISIT, after = 1 } end
	local G, Cast = S.require("src/server/Customers.luau"), S.require("src/server/Cast.luau")
	local ask = Cast.ask
	Cast.ask = function(p, q)
		if q.speaker ~= "crake" then return ask(p, q) end
		S.task.wait(1)
		return "fight"
	end
	local run = G.runDay
	G.runDay = function()
		G.visit = { id = VISIT, after = 1 }
		return run()
	end
end
local function watch()
	local V, Duel = W.require("src/client/Visitors"), S.require("src/server/Visits/duel.luau")
	local M = Duel.mission.live
	if M and not M.over and M.e and M.e.alive then
		local p = M:up()[1]
		if p and M.phase ~= "lock" then M.e:hurt(6, { by = p, at = M.e:center() }) end
		if M.phase == "dark" and turn_ % 6 == 0 then M.lamps[1 + (turn_ // 6) % 3].e:hurt(1, { by = p }) end
		if M.phase == "lock" and p then
			vis.lock += 1
			local from = M:pos(p)
			S.require("src/server/Combat.luau").onCast:Fire(p, from, (M.crake.Position + R.Vector3.new(0, 3.5, 0) - from).Unit, 0)
		end
	end
	local out, all = V.count()
	vis.dark, vis.out, vis.all = math.max(vis.dark, V.level()), math.max(vis.out, out), math.max(vis.all or 0, all)
	local f = ws:FindFirstChild("PeopleLight")
	if f then for _, c in f:GetChildren() do if c.Name == "LampLight" then vis.lamps += 1 break end end end
	if vis.out > 0 and all == 0 then vis.back = true end
end
local phases, last, drawn = {}, nil, 0
local t0 = os.clock()
local function serious()
	local n = 0
	for _, e in W.errors do if not string.find(e, "no panel module") then n += 1 end end
	return n
end
local function count(i) local n = 1 for _, c in i:GetChildren() do n += count(c) end return n end
local live = {}
local spent, nextLog = { server = 0, client = 0 }, 0
local turn = 0
local DATA = S.require("src/server/State.luau").data
local script_, seen_, said, wait_ = {}, {}, {}, 0
for _ = 1, 8 do table.insert(script_, "up") end
for _, x in { "back", "back", "town", "shop", "town", "next", "prev", "shop", "up", "next" } do table.insert(script_, x) end
for _ = 1, 47 do table.insert(script_, "next") end
table.insert(script_, "shop") table.insert(script_, "up") table.insert(script_, "next")
-- TRY=1: the workbench and all seven night jobs instead (server attribute Away is copied to the client's player, as Roblox does)
local TRY, tryT, made_, went = process.env.TRY, 0, 0, {}
if TRY then
	script_ = { "up", "make", "make" }
	for _, n in { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon" } do if TRY == "1" or TRY == n then table.insert(script_, "night:" .. n) end end
	for _, x in { "town", "next", "shop", "up" } do table.insert(script_, x) end
	S.require("src/server/Crafting.luau").made:Connect(function(w) made_ += 1 print("  made: " .. tostring(w and w.name) .. " grade " .. tostring(w and w.grade)) end)
end
local function try_()
	local a = first.player:GetAttribute("Away")
	if lp:GetAttribute("Away") ~= a then
		lp:SetAttribute("Away", a)
		tryT = 0
		print(`  t={math.floor(S.now())} Away {a} at {first.player.Character and first.player.Character.HumanoidRootPart.Position} mission {(DATA.mission or {}).id}`)
	end
	tryT += 0.25
	if a == "craft" then
		if tryT == 3 then
			print("  panel " .. tostring(W.require("src/client/UI").current) .. " quit " .. tostring(W.playerGui:FindFirstChild("Demo") ~= nil))
			S.send(first.player, "CraftStart", { wood = made_ == 0 and "ash" or "elder", core = "phoenix", rune = "none", pattern = "twig" })
		elseif tryT == 12 then
			print("  panel " .. tostring(W.require("src/client/UI").current))
			S.send(first.player, "Demo", "skip")
		elseif tryT == 40 then error("the bench never let go") end
	elseif a == "night" then
		local m = DATA.mission
		if m and m.id then went[m.id] = true end
		if tryT == 60 then S.send(first.player, "Demo", "home") end
		if tryT == 100 then error("the night never let go") end
	end
end
-- WAYIN=1: the owner on the first screen and his fourth gold button, drawn (build/shots/day_wayin.json, day_wayguest.json) and pressed (owner: hands)
local WAYIN, wayT = process.env.WAYIN, 0
local function wayin()
	wayT += 1
	if wayT == 30 or wayT == 60 then fs.writeFile(`build/shots/day_{wayT == 30 and "wayguest" or "wayin"}.json`, require("@lune/serde").encode("json", { nodes = W.dump(), count = W.count() })) end
	local b
	for _, g in W.playerGui._ch do if g.Name == "Demo" then b = g:FindFirstChild("hall", true) end end
	if wayT == 30 then
		if not b or b.Visible then table.insert(W.errors, "a guest is shown the owner's button") end
		first.player:SetAttribute("TourOK", true) lp:SetAttribute("TourOK", true)
	elseif wayT == 60 then
		if not b or not b.Visible then table.insert(W.errors, "the owner has no button to the hall") end
		if b then W.ev(b, "Activated"):Fire() end
	elseif wayT == 64 then
		local sent = false
		for _, m in W.sent do if m[1] == "Demo" and m[2] == "hall" then sent = true end end
		if not sent then table.insert(W.errors, "pressed, and nothing was said to the server") end
		print("way in: " .. tostring(sent))
	end
end
local function presses()
	if WAYIN then return wayin() end
	if TRY then
		try_()
		if first.player:GetAttribute("Away") then return end
		local U = W.require("src/client/UI")
		if U.current then U.close() end
	end
	local d = DATA.demo
	if not d or d.busy or S.now() < wait_ then return end
	seen_[d.mode .. ":" .. tostring(d.name)] = true
	local x = table.remove(script_, 1)
	if not x then return end
	wait_ = S.now() + (if x == "next" and #script_ > 4 and #script_ < 46 then 1 else 5)
	S.send(first.player, "Demo", x)
end
while S.now() < SECONDS and (not TRY or #script_ > 0) and serious() < 12 do
	if S.now() >= nextLog then
		nextLog = S.now() + 200
		print(string.format("  t=%4d %-8s server %5.1f s client %5.1f s  screen %d world %d", S.now(), tostring(last), spent.server, spent.client, count(W.playerGui), count(ws)))
	end
	local c0 = os.clock()
	S.run(0.25)
	spent.server += os.clock() - c0
	c0 = os.clock()
	maps()
	sync()
	turn += 1
	turn_ = turn
	if VISIT then watch() end
	W.step(0.25, 1 / 8)
	if MONKEY and (turn % 4 == 0 or REAL and last == "Night") then monkey() end
	presses()
	forward()
	spent.client += os.clock() - c0
	sv.RunService.PreSimulation:Fire(0.125)
	sv.RunService.PostSimulation:Fire(0.125)
	local ph = S.require("src/server/State.luau").data.phase
	if ph ~= last then
		last = ph
		table.insert(phases, ph)
		table.insert(live, `{ph} {count(W.playerGui)}+{count(ws)}`)
	end
	local k = 0
	for _ in AR.live do k += 1 end
	drawn = math.max(drawn, k)
end
local uniq, out = {}, {}
for _, e in W.errors do
	local key = string.gsub(string.match(e, "^[^\n]*"), "%d+%.%d+", "#")
	if not uniq[key] then
		uniq[key] = 0
		table.insert(out, key)
	end
	uniq[key] += 1
end
print(`\nphases {table.concat(phases, " ")} · {inbox} messages reached the client · most actors {most}, drawn {drawn} · client sent {#W.sent} · {W.instances} instances · {string.format("%.0f", os.clock() - t0)} s`)
local function list(t) local r = {} for k, v in t do table.insert(r, k .. " " .. v) end table.sort(r) return table.concat(r, ", ") end
local nn = 0
for k in seen_ do nn += 1 if not string.find(k, "^people") then print("  seen " .. k) end end
print(`demo: {nn} pictures seen, {#script_} presses left`)
print("client sent: " .. list(ignored))
print("instances alive (screen+world): " .. table.concat(live, " · "))
print("panels seen: " .. list(panels))
if VISIT then
	print(string.format("the visitor: darkness up to %.2f, %d of %d lamps went out, all back on: %s, a lantern seen in %d steps, the lock lasted %d", vis.dark, vis.out, vis.all or 0, tostring(vis.back), vis.lamps, vis.lock))
	if vis.dark < 0.4 or vis.out < 3 or not vis.back or vis.lamps < 10 or vis.lock < 5 then table.insert(W.errors, "the visitor did not look like one") end
end
for _, p in S.problems do table.insert(out, "SERVER " .. tostring(p)) uniq[out[#out]] = 1 end
for _, k in out do print(`  x{uniq[k]}  {string.sub(k, 1, 300)}`) end
print(if #W.errors == 0 then "home_boot: all good" else `home_boot: {#W.errors} errors, {#out} different`)
process.exit(if serious() == 0 then 0 else 1)
