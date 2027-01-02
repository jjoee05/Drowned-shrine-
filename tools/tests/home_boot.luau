--!nocheck
-- lune run tools/tests/home_boot [seconds] [device] [bots]
-- THE WHOLE GAME AT ONCE: the real server (mock.luau, driven by robot players) and the real client, every module on its boot list, in one process. What the server sends to player 1
-- goes into the client; actors and maps are mirrored. Properties are checked against Roblox's own class database. Not checked: physics, looks, real engine quirks. Owner: home lead.
local process, fs, R = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local CLOCK = { ahead = 1.7e9 } -- one clock for the server and the player, as in Roblox. Until 31 Dec they were 1.7 billion seconds apart here, and nothing the server times ever moved in this test
local Mock, Bots, Stub = require("./mock"), require("./core_bots"), require("../uishot/stub")
local SECONDS, DEVICE, BOTS = tonumber(process.args[1]) or 900, process.args[2] or "gamepad", tonumber(process.args[3]) or 1
local function signal(W) return W.ev(W.inst("Folder"), "Destroying") end
-- ── the server ──
local REAL = process.args[6] -- a mission's id: every night is that job, with its real server and client code
local S = Mock.new({ seed = 3, modules = if REAL then {} else Bots.missions(nil, 0.85), quiet = true })
-- ── the client ──
local W = Stub.new({ device = DEVICE, touch = DEVICE == "touch", images = false, w = tonumber(process.env.SHOT_W) or DEVICE == "touch" and 1180 or 1920, h = tonumber(process.env.SHOT_H) or DEVICE == "touch" and 820 or 1080 })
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
function M:WorldToScreenPoint(p) -- as the engine: pixels, and how far in front
	local v = self.CFrame:PointToObjectSpace(p)
	local z, h = -v.Z, W.h or 1080
	local k = h / 2 / math.tan(math.rad(self.FieldOfView or 70) / 2) / math.max(math.abs(z), 0.01)
	return R.Vector3.new((W.w or 1920) / 2 + v.X * k * (if z < 0 then -1 else 1), h / 2 - v.Y * k * (if z < 0 then -1 else 1), z)
end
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
	if k == "GetServerTimeNow" then return function() return W.now + CLOCK.ahead end end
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
wsp:SetAttribute("Mode", "play")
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
for _, side in { "right", "left" } do -- the fine hands are "loaded": Viewmodel then plays Shared/WandTricks (hands and interface chat)
	local palm = W.inst("MeshPart")
	palm.Name = "hand_fine_" .. side .. "__palm"
	palm.Parent = meshes
end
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
sv.ReplicatedFirst = { WaitForChild = function() return { WaitForChild = function() return { _mod = "src/first/LoadScreen" } end } end }
local realT, realSteps, realFrom, endSeen, endShown = 0, {}, nil, nil, nil
local covers, longest, upAt = 0, 0, nil -- the loading screen (client/Loading): how often, and how long at most
sv.AssetService = { CreateEditableImage = function() error("not allowed here") end }
sv.UserGameSettings = nil
sv.LogService = { MessageOut = signal(W), GetLogHistory = function() return {} end }
sv.Stats = { GetTotalMemoryUsageMb = function() return 900 end }
env.UserSettings = function() return { GetService = function() return setmetatable({ SavedQualityLevel = { Value = 7 } }, { __index = function() return nil end }) end } end
sv.HapticService.SetMotor = function() end
sv.RunService.IsStudio = function() return false end
-- PROFILE=1: what every module costs in one frame, by name and by phase (day, 31 Dec). Lune is not Roblox: read it as "who is dear", not as milliseconds on a phone; the drawing itself (triangles, lights, shadows) is not in it
local PROFILE, cost, phaseNow = process.env.PROFILE == "1", {}, "Title"
if PROFILE then
	local function timed(fn, name)
		return function(...)
			local c = os.clock()
			fn(...)
			local x = os.clock() - c
			local p = cost[phaseNow] or {} cost[phaseNow] = p
			local q = p[name] or { t = 0, n = 0, most = 0 } p[name] = q
			q.t += x q.n += 1 q.most = math.max(q.most, x)
		end
	end
	local function who(fn) return (string.gsub(string.match(debug.info(fn, "s"), "src/client/([^\"]+)") or debug.info(fn, "s"), "%.luau.*$", "")) end
	local bind = sv.RunService.BindToRenderStep
	sv.RunService.BindToRenderStep = function(self, n, p, fn) return bind(self, n, p, timed(fn, who(fn))) end
	for _, k in { "Heartbeat", "RenderStepped", "PreRender", "PreSimulation", "PostSimulation" } do
		local e = sv.RunService[k]
		local con = e and e.Connect
		if con then sv.RunService[k] = setmetatable({ Connect = function(_, fn) return con(e, timed(fn, who(fn))) end, connect = nil }, { __index = function(_, x) local v = e[x] return if type(v) == "function" then function(_, ...) return v(e, ...) end else v end }) end
	end
end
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
for n in string.gmatch(string.match(src, "local names = (%b{})"), '"(%w+)"') do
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
do local L = W.require("src/client/Loading") L.changed:Connect(function(up) local now = W.env.os.clock() if up then covers += 1 upAt = upAt or now elseif upAt then longest = math.max(longest, now - upAt) upAt = nil end end) end
stage("init")
stage("start")
local step0_
if process.env.WRITES then W.tally, W.tallyFrames = {}, 0 step0_ = W.step W.step = function(a, b) W.tallyFrames += math.max(1, math.round(a / (b or 1 / 60))) return step0_(a, b) end end
-- who makes how many things on the screen: something built again every frame costs a player his frame rate and nobody sees why
local tally = {}
do
	local old = W.env.Instance.new
	W.env.Instance.new = function(c, ...)
		local k = c
		for lv = 2, 7 do
			local src, ln = debug.info(lv, "sl")
			if not src then break end
			if not src:find("Theme") then
				k ..= " " .. (src:match("([%w_]+/[%w_]+%.luau)") or "?") .. ":" .. tostring(ln)
				break
			end
		end
		tally[k] = (tally[k] or 0) + 1
		return old(c, ...)
	end
end
-- ── wire the two together ──
S.boot()
maps()
local team = Bots.team()
local LAST = REAL == "finale" or REAL == "ending" -- "ending": and the last night is won at once: the film, the lane and the account -- mission "finale": a saved game is brought back on the very day of the last night
if LAST then
	local mats = {}
	for id in S.require("src/shared/Items.luau").materials do mats[id] = 6 end
	S.require("src/server/Save.luau").load = function()
		return { day = 30, stage = 6, coins = 4000, rep = 80, materials = mats, wands = {}, upgrades = {}, flags = { dragonDone = 28, opened = 29, firstMade = true, forged = true } }, true
	end
end
local FROMDAY = tonumber(process.env.FROMDAY) -- FROMDAY=4: the days before are played by the server alone, quickly, and the real save of that morning is opened here (front: the sense sweep, later days)
if FROMDAY then
	local P = Mock.new({ seed = 3, modules = Bots.missions(nil, 0.85), quiet = true })
	P.boot()
	local early, D0 = Bots.team(), P.require("src/server/State.luau").data
	Bots.add(P, early, "Jo", { skill = 0.72 })
	while D0.day < FROMDAY and P.now() < 9000 do P.run(1) end
	P.run(5)
	local kept = P.require("src/server/Save.luau").collect()
	print(`FROMDAY {D0.day}, {math.floor(P.now())} s played: stage {D0.stage}, {D0.coins} coins`)
	assert(D0.day >= FROMDAY and kept, "the early days never ended")
	S.require("src/server/Save.luau").load = function(id) S.require("src/server/Save.luau").key = "shop_" .. id return kept, true end
end
-- FROM="2" : a saved game at that stage is brought back (2 = the wagon in town, 3 = the first real shop ...), to look at its screens with DAYSHOT. Owner: hands
local FROM = tonumber(process.env.FROM)
if FROM then
	local mats = {}
	for id in S.require("src/shared/Items.luau").materials do mats[id] = 3 end
	S.require("src/server/Save.luau").load = function()
		return { day = 2 + FROM * 4, stage = FROM, chapter = FROM, coins = 30 * FROM, rep = 10 * FROM, materials = mats, wands = {}, upgrades = { cart2 = true, cart3 = true }, flags = { firstMade = true, chapterDay = 2 } }, true
	end
end
if REAL == "ending" then S.require("src/server/Night.luau").finale = function() return true end end
for i = 1, BOTS do Bots.add(S, team, ({ "Jo", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.72, newGame = if LAST or FROM or FROMDAY then false else nil }) end
local first = team.bots[1]
if REAL and not LAST then
	local Night = S.require("src/server/Night.luau")
	local Jobs, was = S.require("src/shared/Story/Jobs.luau"), Night.jobs
	Night.jobs = function()
		local j = Jobs[REAL] or {}
		return { { id = REAL, title = j.title or REAL, area = j.area or ("Area_" .. REAL), danger = 1, reward = {}, text = "test", unlocked = true, blurb = "test", kind = "legend", times = 0 } }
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
local BUTTONS = { "ButtonA", "ButtonA", "ButtonA", "ButtonX", "ButtonX", "ButtonB", "ButtonY", "ButtonR2", "ButtonR2", "ButtonL2", "ButtonR1", "ButtonL1", "DPadUp", "DPadDown", "DPadLeft", "DPadRight", "DPadRight", "ButtonR3", "ButtonL3", "ButtonR3", "ButtonSelect", "ButtonStart" }
local rnd = env.Random.new(tonumber(process.args[5]) or 11)
local forwarded, ignored, panels = 1, {}, {}
local lastPanel
local tricks = {}
local UImod = W.require("src/client/UI")
local openWas = UImod.open
UImod.open = function(n, ...) lastPanel = n return openWas(n, ...) end
W.require("src/client/Viewmodel").event:Connect(function(a, n) if a == "trick" then tricks[n] = (tricks[n] or 0) + 1 end end)
local function monkey()
	W.stick.x, W.stick.y = rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1)
	local b = BUTTONS[rnd:NextInteger(1, #BUTTONS)]
	W.key(b)
	W.step(rnd:NextNumber() < 0.2 and 0.9 or 0.06, 1 / 30)
	W.key(b, false)
	local VM, CC = W.require("src/client/Viewmodel"), W.require("src/client/Controls") -- and play with the wand whenever nothing is open
	if not tricks.asked then VM.holdWand({ wood = "oak", core = "phoenix_given", rune = "leaf", handle = "bare", length = 9 }) end
	if CC.context == "play" then
		local r = if rnd:NextNumber() < 0.7 then VM.flick() else VM.inspect()
		tricks.asked = (tricks.asked or 0) + 1
		for _ = 1, 26 do W.step(1 / 30, 1 / 30) end
		if r and tricks.asked % 4 == 2 then -- and jump about, with the free hand empty and with a lantern in it
			for _, lamp in { false, true } do
				VM.lantern(lamp)
				for _ = 1, 20 do W.step(1 / 30, 1 / 30) end
				for _, q in { { "jump" }, { "land", { force = 0.9 } }, { "sidestep", { take = 1 } }, { "sidestep", { take = 2 } }, { "sidestep", { take = 3 } }, { "hurt", { take = 2 } } } do
					VM.body(q[1], q[2])
					tricks.body = (tricks.body or 0) + 1
					for _ = 1, 12 do W.step(1 / 30, 1 / 30) end
				end
			end
			VM.lantern(false)
		end
		if r and tricks.asked % 4 == 0 then -- and stand about, dreaming; half the time something wakes him
			for k = 1, 3 do
				VM.dream()
				tricks.dreams = (tricks.dreams or 0) + 1
				if k == 2 then W.step(0.7) VM.wake() W.step(0.4) else W.step(3.3) end
			end
		end
		if r and tricks.asked % 4 == 3 then -- and put a hand to things
			for _, n in { "take", "open", "greet", "peer", "stroke", "reach" } do
				VM.play(n, { at = if n == "take" then 0.24 else nil })
				for _ = 1, 20 do W.step(1 / 30, 1 / 30) end
				VM.stop(n)
				tricks.touched = (tricks.touched or 0) + 1
				for _ = 1, 8 do W.step(1 / 30, 1 / 30) end
			end
		end
		if r and tricks.asked % 5 == 2 then -- and get hit: from in front, from the left, from the right, hard and lightly
			for k = 1, 3 do
				VM.play("hurt", { take = k, force = 0.4 + 0.3 * k })
				tricks.hurt = (tricks.hurt or 0) + 1
				for _ = 1, 14 do W.step(1 / 30, 1 / 30) end
			end
			W.require("src/client/Hud").hurt(20, require("@lune/roblox").Vector3.new(9, 0, 0))
			for _ = 1, 30 do W.step(1 / 30, 1 / 30) end
		end
		if r and tricks.asked % 4 == 1 then -- and hand the wand over, and take another
			VM.play("offer")
			for _ = 1, 21 do W.step(1 / 30, 1 / 30) end
			VM.give()
			if VM.busy() == "given" then tricks.given = (tricks.given or 0) + 1 end
			for _ = 1, 40 do W.step(1 / 30, 1 / 30) end
			VM.holdWand({ wood = "oak", core = "phoenix_given", rune = "leaf", handle = "bare", length = 9 })
			for _ = 1, 20 do W.step(1 / 30, 1 / 30) end
		end
		if r and tricks.asked % 3 == 0 then -- and hold a spell: Feel/Hold
			local name = if tricks.asked % 2 == 0 then "ward" else "charge"
			if name == "ward" then VM.play("ward") else VM.charge(1) end
			for _ = 1, 30 do W.step(1 / 30, 1 / 30) end
			if VM.busy() == name then tricks["held " .. name] = (tricks["held " .. name] or 0) + 1 end
			if name == "ward" then -- struck, caught, broken
				for _, blow in { "wardhit", "parry", "wardbreak" } do
					VM.play(blow)
					tricks[blow] = (tricks[blow] or 0) + 1
					for _ = 1, 16 do W.step(1 / 30, 1 / 30) end
				end
			end
			if name == "ward" then VM.stop("ward") else VM.charge(nil) end
			for _ = 1, 12 do W.step(1 / 30, 1 / 30) end
		end
	end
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
		if m[1] == "Fault" and m[2] == "fault" and string.sub(tostring(m[3]), 1, 6) ~= "LAYOUT" then table.insert(W.errors, "the client met a fault: " .. tostring(m[3])) end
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
if process.env.OWNER then lp:SetAttribute("TourOK", true) end -- OWNER=1: the owner's TEST button is on the screen too (client/Tour)
local Clash, heap = require("../uishot/clash"), {}
local phases, last, drawn = {}, nil, 0
local cards = {} :: any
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
local SHOTS = {}
local castless = nil
if process.env.DAYSHOT then MONKEY = false end
while S.now() < SECONDS and serious() < 12 do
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
	if process.env.WORDS then -- WORDS=1: every word that comes on the screen or over somebody's head, once, with the phase and what he owns (front: the sense sweep)
		WORDS_ = WORDS_ or {}
		local d = S.require("src/server/State.luau").data
		local function read(i)
			for _, c in i:GetChildren() do
				if c:IsA("TextLabel") or c:IsA("TextButton") then
					local t, up = c.Text, c
					if type(t) == "string" and #t > 3 and string.find(t, "%a%a%a") and not WORDS_[t] then
						local seen = true
						while up and up ~= i do
							if up:IsA("GuiObject") and up.Visible == false or up:IsA("LayerCollector") and up.Enabled == false then seen = false break end
							up = up.Parent
						end
						if seen then WORDS_[t] = true print(`WORD {d.day}|{d.stage}|{d.cart}|{d.phase}|{string.gsub(t, "\n", " / ")}`) end
					end
				end
				read(c)
			end
		end
		read(W.playerGui)
		read(ws)
	end
	if DEVICE == "touch" and not SHOTS.nocast then -- a phone that is told to cast must have a button for it (2 Jan 2027: on the first evening there was none). Owner: hands
		local Fight, Ctl = W.require("src/client/Combat"), W.require("src/client/Controls")
		if Fight.active and Ctl.context == "play" then
			local has = false
			for _, n in Ctl.buttonsNow() do has = has or n == "Cast" end
			castless = if has then 0 else (castless or 0) + 1
			if castless > 8 then SHOTS.nocast = true table.insert(W.errors, "a phone in a fight without a Cast button, phase " .. tostring(W.require("src/client/ClientState").data.phase)) end
		end
	end
	do -- a building that stands is not "on its way": or nothing is ever saved for again (owner: hands)
		local d = S.require("src/server/State.luau").data
		if d.building and d.building <= (d.stage or 1) and not SHOTS.built then SHOTS.built = true table.insert(W.errors, `stage {d.stage} stands and is still being built`) end
	end
	if W.inset and S.now() - (SHOTS.looked or 0) > 0.5 then -- a phone: nothing on top of anything else (tools/uishot/clash; Jamie's phone, 2 Jan). Said when it lasts over a second. Owner: hands
		SHOTS.looked = S.now()
		local now = {}
		for _, q in Clash(W) do now[string.match(q, "^(.-) %d+x%d+$")] = q end
		for k, q in now do
			heap[k] = (heap[k] or 0) + 1
			if heap[k] == 3 then table.insert(W.errors, `ON TOP OF EACH OTHER: {k}`) print(`ON TOP OF EACH OTHER at {math.round(S.now())}: {q} ({S.require("src/server/State.luau").data.phase})`) end
		end
		for k in heap do if not now[k] then heap[k] = nil end end
	end
	-- DAYSHOT="bench:20,sold:70" : what is on the screen at those seconds, written as build/shots/day_<name>.json for tools/uishot/render.mjs --json (owner: day). Nobody presses anything at random then
	for name, at in string.gmatch(process.env.DAYSHOT or "", "(%w+):(%d+)") do
		if not SHOTS[name] and S.now() >= tonumber(at) then
			SHOTS[name] = true
			fs.writeFile(`build/shots/day_{name}.json`, require("@lune/serde").encode("json", { nodes = W.dump(), count = W.count() }))
			local d = S.require("src/server/State.luau").data
			print(`shot {name}: {d.phase} "{d.objective}" coins {d.coins} guide {d.guide} stage {d.stage} saving {S.require("src/shared/DayGoal.luau").next(d) and S.require("src/shared/DayGoal.luau").next(d).name} building {d.building ~= nil}`)
		end
	end
	-- WALK=1 (best with FROMDAY=2): he takes a walk to the oak in the free morning. Well after the line has been read it must still say where he is, one button must bring him home, and there the shop's own words come back. Owner: front
	if process.env.WALK then
		local d, p = S.require("src/server/State.luau").data, first.player
		local Str, Pl = S.require("src/server/Stroll.luau"), S.require("src/server/Players.luau")
		WALK_ = WALK_ or { n = 0 }
		local function find(name) for _, i in W.playerGui:GetDescendants() do if i.Name == name then return i end end return nil end
		local function line() local g, t = find("Objective"), {} for _, i in g and g:GetDescendants() or {} do if i:IsA("TextLabel") then table.insert(t, i.Text) end end local c = nil for _, i in g and g:GetChildren() or {} do if i.ClipsDescendants then c = i end end return table.concat(t, " "), c and c.Size.X.Offset or 0 end
		local function need(ok, what) print(`walk: {if ok then "good" else "WRONG"}: {what}`) if not ok then table.insert(W.errors, "walk: " .. what) end end
		if WALK_.n == 0 and d.phase == "Dawn" and d.day >= 2 and S.now() > 30 and W.require("src/client/Camera").mode == "play" and not W.require("src/client/Loading").busy() then
			WALK_.n, WALK_.t, WALK_.was = 1, S.now(), d.objective
			first.afk = true
			local m = S.require("src/server/Maps.luau").marker("NightBoard", S.require("src/server/Cast.luau").shop())
			if m then Pl.root(p).CFrame = m end
			S.env.task.spawn(function() WALK_.ok, WALK_.why = Str.go(p, "oak") end)
		elseif WALK_.n == 1 and S.now() > WALK_.t + 34 then
			WALK_.n = 2
			local t, wide = line()
			need(Str.away[p] ~= nil, `he is at the oak ({WALK_.ok}, {WALK_.why})`)
			local At = W.require("src/client/Atmosphere")
			need(At.key == "Area_oak", `and it is lit as the oak is: {At.key}`)
			need(string.find(t, "the Falling Oak", 1, true) ~= nil and wide > 300, `half a minute later the line still says where he is: "{t}", {wide} wide`)
			local b = find("Errand")
			need((b ~= nil) == (DEVICE == "touch"), "a thumb has one button home")
			fs.writeFile("build/shots/day_walk.json", require("@lune/serde").encode("json", { nodes = W.dump(), count = W.count() }))
			local function tap() local k = find("Errand") for _, i in k and { k, table.unpack(k:GetDescendants()) } or {} do if i:IsA("GuiButton") then i.Activated:Fire() break end end end
			if b then
				tap() tap()
				S.run(0.5) W.step(0.5)
				need(Str.away[p] ~= nil and find("Errand") ~= nil, "one stray thumb, even twice in a moment, takes nobody away: it asks")
				fs.writeFile("build/shots/day_walk2.json", require("@lune/serde").encode("json", { nodes = W.dump(), count = W.count() }))
				tap()
			else S.send(p, "Stroll", "home") end
			WALK_.t = S.now()
		elseif WALK_.n == 2 and S.now() > WALK_.t + 14 then
			WALK_.n = 3
			local t = line()
			need(Str.away[p] == nil, "the button brings him home")
			need(find("Errand") == nil and not string.find(t, "for a walk", 1, true), `at home the shop's own words are back: "{t}"`)
			first.afk = nil
		end
	end
	if process.env.DAYBEAST and not SHOTS.beasts and S.now() > 60 and not W.require("src/client/Story").busy() and W.require("src/client/Camera").mode == "play" and not W.require("src/client/UI").busy() and not W.require("src/client/Loading").busy() then -- a film is not begun over a bench, a reveal or a loading screen
	-- -- every creature that comes when a wand is tried, on bodies of nothing but bones (tools/beast_skel.py first). Owner: day
		SHOTS.beasts = true
		local I, V = env.Instance, env.Vector3
		local people, RS_ = I.new("Folder"), sv.ReplicatedStorage
		people.Name = "People"
		function M.ScaleTo(m, k) for _, x in m:GetDescendants() do if x:IsA("Bone") then x.CFrame = env.CFrame.new(x.Position * k) end end end
		local find = RS_.FindFirstChild
		RS_.FindFirstChild = function(me, n, ...) return if n == "People" then people else find(me, n, ...) end
		for _, n in { "phoenix", "unicorn", "serpent", "owl", "troll", "dragon", "dragon_pale", "dragon_tempest" } do
			local sk = require("@lune/serde").decode("json", fs.readFile(`build/beast/{n}_skel.json`))
			local m, base, bones = I.new("Model"), I.new("Part"), {}
			m.Name, base.Name = n, "RootPart"
			base.Parent = m
			local function bone(k)
				if bones[k] then return bones[k] end
				local q, b = sk[k], I.new("Bone")
				local up = if q[1] ~= "" then bone(q[1]) else base
				local o = if q[1] ~= "" then sk[q[1]] else { "", 0, 0, 0 }
				b.Name, b.Position = k, V.new(q[2] - o[2], q[3] - o[3], q[4] - o[4])
				b.CFrame = env.CFrame.new(b.Position)
				b.Parent = up
				bones[k] = b
				return b
			end
			for k in sk do bone(k) end
			for _, k in { "coat1_Hair", "coat4_Hair", "form-reborn_quills_Feather", "form-dying_coat_Feather", "eyes_Eyes" } do local p = I.new("MeshPart") p.Name = k p.Parent = m end
			m.Parent = people
		end
		do -- the new cart (client/Story films.NewCart), on the cart that stands here
			local St, map = W.require("src/client/Story.luau"), ws:FindFirstChild("Area_road")
			local lamps, lit = {}, function() local n = 0 for _, d in map:GetDescendants() do if d:IsA("PointLight") and d.Parent.Name ~= "FlameLamp" and d.Enabled then n += 1 end end return n end
			local before, least, seen = lit(), 1e9, false
			St.play("NewCart", { cart = 1, name = "The market cart", line = "A roof over the counter.", seconds = 14 })
			for _ = 1, 150 do
				W.step(0.1, 1 / 10)
				least = math.min(least, lit())
				seen = seen or St.busy() == "NewCart"
			end
			print(`  new cart: seen {seen}, lamps {before}, fewest lit {least}, after {lit()}, over {St.busy() == nil}`)
			if not seen or least >= before or lit() < before or St.busy() then table.insert(W.errors, "the new cart was not seen as it should be") end
		end
		do -- a fair day (client/DayFair) over the cart that stands here
			local CS, DF = W.require("src/client/ClientState"), W.require("src/client/DayFair")
			local kind, phase = CS.data.dayKind, CS.data.phase
			CS.data.dayKind, CS.data.phase = "rush", "Day"
			for _ = 1, 30 do W.step(0.1, 1 / 10) CS.data.dayKind = "rush" end
			local f, n, lights = ws:FindFirstChild("DayFair"), 0, 0
			for _, d in f and f:GetDescendants() or {} do if d:IsA("BasePart") then n += 1 elseif d:IsA("PointLight") then lights += 1 end end
			CS.data.dayKind = "plain"
			for _ = 1, 15 do W.step(0.1, 1 / 10) end
			print(`  a fair day: {n} parts, {lights} lights, down again {ws:FindFirstChild("DayFair") == nil}`)
			if n < 90 or lights < 2 or ws:FindFirstChild("DayFair") then table.insert(W.errors, "the fair is not as it should be") end
			CS.data.dayKind, CS.data.phase = kind, phase
		end
		do -- the collector's coach (client/DayCoach) on the road that stands here
			local CS, DC = W.require("src/client/ClientState"), W.require("src/client/DayCoach")
			local M = ws:FindFirstChild("Area_road"):FindFirstChild("Markers")
			local pts = {}
			for _, n in { "WalkA1", "WalkA2", "WalkA3", "Door", "WalkA4", "WalkA5", "WalkA6" } do table.insert(pts, M:FindFirstChild(n).Position) end
			local q = { n = 77, come = env.workspace:GetServerTimeNow(), points = pts }
			CS.changed:Fire({ coach = q })
			local parts, horse, away = 0, false, 0
			local function cost() local c = os.clock() for _ = 1, 20 do W.step(1 / 60, 1 / 60) end return (os.clock() - c) * 50 end
			local with = {}
			for i = 1, 260 do
				if i == 20 or i == 125 then table.insert(with, cost()) end
				if i == 130 then q = table.clone(q) q.board = env.workspace:GetServerTimeNow() CS.changed:Fire({ coach = q }) end
				if i == 160 then q = table.clone(q) q.go = env.workspace:GetServerTimeNow() CS.changed:Fire({ coach = q }) end
				W.step(0.1, 1 / 10)
				local f = ws:FindFirstChild("DayCoach")
				if f then local n = 0 for _, d in f:GetDescendants() do if d:IsA("BasePart") then n += 1 end end parts = math.max(parts, n) horse = horse or f:FindFirstChild("unicorn") ~= nil away = i end
			end
			CS.changed:Fire({ coach = "" })
			W.step(0.1, 1 / 10)
			print(string.format("  one frame here: %.1f ms with the coach driving, %.1f standing, %.1f without it", with[1], with[2], cost()))
			print(`  the coach: {parts} parts, horse {horse}, here for {away / 10} s, gone {not DC.isHere()}`)
			if parts < 30 or not horse or DC.isHere() then table.insert(W.errors, "the coach is not as it should be") end
		end
		do -- the savings jar (client/DayJar) on the counter that stands here
			local CS, DJ = W.require("src/client/ClientState"), W.require("src/client/DayJar")
			local coins, phase = CS.data.coins, CS.data.phase
			CS.data.phase, CS.data.coins = "Day", 3
			for _ = 1, 20 do W.step(0.1, 1 / 10) end
			local f = ws:FindFirstChild("DayJar")
			local low, most = DJ.level(), 0
			CS.data.coins = 60
			for _ = 1, 40 do W.step(0.05, 1 / 20) local n = 0 for _, d in f and f:GetChildren() or {} do if d:IsA("BasePart") then n += 1 end end most = math.max(most, n) end
			print(`  the jar: stands {f ~= nil}, level {low} then {DJ.level()}, {most - 1} coins in the air at most`)
			if not f or not low or low > 5 or DJ.level() ~= 10 or most < 4 then table.insert(W.errors, "the jar is not as it should be") end
			for _ = 1, 20 do W.step(0.1, 1 / 10) end
			local lid = DJ.lid() -- and it is bought from the jar: over it goes, empty, the coins on the counter
			CS.data.phase = "Closing"
			for _ = 1, 4 do W.step(0.1, 1 / 10) end
			CS.data.coins = 0
			local flat, out = 0, 0
			for i = 1, 34 do W.step(0.05, 1 / 20) if i == 34 and f then for _, d in f:GetChildren() do if d:IsA("Part") and math.abs(d.Size.X - 0.025) < 1e-3 then flat += 1 if d.Position.Y > -100 then out += 1 end end end end end
			print(`  bought from the jar: a seat for the moth {lid ~= nil}, {out} of {flat} coins on the counter`)
			if not lid or flat < 40 or out < flat then table.insert(W.errors, "the jar did not tip") end
			for _ = 1, 100 do W.step(0.1, 1 / 10) end
			CS.data.coins, CS.data.phase = coins, phase
		end
		do -- the inspector's board, pen and stamp (client/DaySheet, Anim/day_stamp), in the hands of whoever is here
			local DS = W.require("src/client/DaySheet")
			local who
			for _, p in ws:FindFirstChild("Actors"):GetChildren() do local r = W.require("src/client/ActorRenderer").rigOf(p) if r and r:boneCF("HandL") then who = p break end end
			if who then
				who:SetAttribute("Stars", 3)
				who:SetAttribute("AnimT0", env.workspace:GetServerTimeNow())
				who:SetAttribute("Anim", "stamp")
				local out, marks, near, low, high = 0, 0, 0, 99, 0
				for i = 1, 130 do
					W.step(0.1, 1 / 10)
					local f = ws:FindFirstChild("DaySheet")
					if f then
						out = i / 10
						marks = 0
						for _, d in f:GetDescendants() do if string.find(d.Name, "^star_") and d.Transparency == 0 then marks += 1 end end
						local at = DS.where()
						if at then near, low, high = math.max(near, (at - who.Position).Magnitude), math.min(low, at.Y - who.Position.Y), math.max(high, at.Y - who.Position.Y) end
					end
				end
				who:SetAttribute("Anim", "idle")
				print(`  the inspector's board: out for {out} s, {marks} stars, never further from him than {string.format("%.1f, between %.1f and %.1f high", near, low, high)}, gone {not DS.isOut()}`)
				if out < 8 or marks ~= 3 or near > 6 or DS.isOut() then table.insert(W.errors, "the board is not as it should be") end
				-- and when it is Hollow he signs it before our eyes (client/FolkSign, Anim/folk_sign); nobody else does. Characters
				local wasWho, moves = who:GetAttribute("Who"), rawget(env.workspace, "BulkMoveTo")
				rawset(env.workspace, "BulkMoveTo", function(_, ps, cs) for i, q in ps do if cs[i].X ~= cs[i].X then error("NaN") end q.CFrame = cs[i] end end)
				for _, name in { "wat", "hollow" } do
					who:SetAttribute("Who", name)
					who:SetAttribute("AnimT0", env.workspace:GetServerTimeNow())
					who:SetAttribute("Anim", "stamped")
					local ink, pen, off = 0, 0, 0
					for _ = 1, 45 do
						W.step(0.1, 1 / 10)
						local f, at = ws:FindFirstChild("FolkSign"), DS.where()
						local n = 0
						for _, d in f and f:GetChildren() or {} do
							if d.Position.Y > -100 then
								if d.Name == "ink" then n += 1 if at then off = math.max(off, (d.Position - at).Magnitude) end else pen += 1 end
							end
						end
						ink = math.max(ink, n)
					end
					who:SetAttribute("Anim", "idle")
					for _ = 1, 8 do W.step(0.1, 1 / 10) end
					print(`  {name} signs: {ink} bits of ink, pen seen {pen > 0}, never further than {string.format("%.2f", off)} from the middle of the board, gone {ws:FindFirstChild("FolkSign") == nil}`)
					if (name == "hollow") ~= (ink > 25 and pen > 0) or off > 0.75 or ws:FindFirstChild("FolkSign") then table.insert(W.errors, "Hollow's signature is not as it should be") end
				end
				who:SetAttribute("Who", wasWho)
				rawset(env.workspace, "BulkMoveTo", moves)
				-- and his case: the second legend goes into it, the first lies there already
				local CS, D7 = W.require("src/client/ClientState"), W.require("src/client/DaySeven")
				local was = CS.data.flags
				CS.data.flags = { seven = { oak = true } }
				who:SetAttribute("Seven", "wood")
				who:SetAttribute("AnimT0", env.workspace:GetServerTimeNow())
				who:SetAttribute("Anim", "seven")
				local held, parts7 = 0, 0
				for i = 1, 125 do W.step(0.1, 1 / 10) local f = ws:FindFirstChild("DaySeven") if f then held = i / 10 parts7 = #f:GetDescendants() end end
				who:SetAttribute("Anim", "idle")
				CS.data.flags = was
				print(`  the seven hollows: out for {held} s, {parts7} pieces, gone {not D7.isOut()}`)
				if held < 9 or parts7 < 20 or D7.isOut() then table.insert(W.errors, "the seven hollows are not as they should be") end
			else print("  nobody here to hold the board") end
		end
		do -- Fitch's jig (client/Jig) and Mags' thimbles (client/Thimbles): a thumb that keeps time, and everything gone afterwards
			local J, C, Jig = W.require("src/shared/Jig"), W.require("src/shared/Cups"), W.require("src/client/Jig")
			local w0 = env.workspace
			local t0 = w0:GetServerTimeNow() + 0.5
			w0:SetAttribute("Jig", string.format("%.3f|0|4|0|1", t0))
			local next, sent, good = 1, 0, 0
			local judge = J.judge
			J.judge = function(t, n) local i, how = judge(t, n) sent += 1 if how > 0 then good += 1 end return i, how end
			local up = false
			for _ = 1, 30 * 30 do
				W.step(1 / 30, 1 / 30)
				up = up or Jig.isUp()
				if J.beats[next] and w0:GetServerTimeNow() - t0 >= J.beats[next] - 0.02 then next += 1 Jig.clap() end
				if process.env.JIGSHOT and next == 14 then fs.writeFile(`build/shots/day_jig.json`, require("@lune/serde").encode("json", { nodes = W.dump(), count = W.count() })) end
			end
			J.judge = judge
			w0:SetAttribute("Jig", nil)
			W.step(0.1, 1 / 10)
			print(`  Fitch's jig: up {up}, {good} of {sent} claps in time, gone {ws:FindFirstChild("JigThings") == nil and not Jig.isUp()}`)
			if not up or good < #J.beats - 1 or ws:FindFirstChild("JigThings") or Jig.isUp() then table.insert(W.errors, "Fitch's jig is not as it should be") end
			local plan = C.plan(7, 2)
			local n0 = w0:GetServerTimeNow()
			local function put(pick) w0:SetAttribute("Thimbles", string.format("7|2|%.3f|0|3|0|0|%d|%.3f", n0, pick, w0:GetServerTimeNow())) end
			put(0)
			local parts, lit = 0, 0
			for i = 1, 90 do
				W.step(0.1, 1 / 10)
				local f = ws:FindFirstChild("Thimbles")
				if f then parts = #f:GetChildren() local l = f:FindFirstChild("Luck") if l and l.Transparency < 0.5 then lit += 1 end end
				if i == 65 then put(plan.last) end
			end
			w0:SetAttribute("Thimbles", nil)
			W.step(0.1, 1 / 10)
			print(`  three thimbles: {parts} parts, the luck seen for {lit / 10} s, gone {ws:FindFirstChild("Thimbles") == nil}`)
			if parts < 4 or lit < 15 or lit > 50 or ws:FindFirstChild("Thimbles") then table.insert(W.errors, "the thimbles are not as they should be") end
		end
		do -- his case on the counter (client/DayCase)
			local CS, DC = W.require("src/client/ClientState"), W.require("src/client/DayCase")
			local M = ws:FindFirstChild("Area_road"):FindFirstChild("Markers")
			local him
			for _, p in ws:FindFirstChild("Actors"):GetChildren() do local r = W.require("src/client/ActorRenderer").rigOf(p) if r and r:boneCF("HandL") then him = p break end end
			if him then him:SetAttribute("AnimT0", env.workspace:GetServerTimeNow()) him:SetAttribute("Anim", "case") end
			CS.changed:Fire({ case = { n = 5, actor = him, at = env.workspace:GetServerTimeNow(), cf = M:FindFirstChild("Customer").CFrame, r = 5, wands = { { model = "wand_a_fine", r = 5 }, { model = "wand_b_fine", r = 3 } } } })
			local n, long = 0, 0
			for i = 1, 90 do
				W.step(0.1, 1 / 10)
				local f = ws:FindFirstChild("DayCase")
				if f then long = i / 10 local c = 0 for _, d in f:GetDescendants() do if d:IsA("BasePart") then c += 1 end end n = math.max(n, c) end
			end
			print(`  his case: {n} parts, {long} s, gone {not DC.isOut()}`)
			if n < 12 or long < 5 or DC.isOut() then table.insert(W.errors, "the case is not as it should be") end
		end
		do -- the thirteen lamps (client/DayMakers): one was lit yesterday, one is lit now
			local CS, DM = W.require("src/client/ClientState"), W.require("src/client/DayMakers")
			local was, street = CS.data.flags, ws:FindFirstChild("Street")
			local fake = nil
			if not street then fake = W.inst("Folder") fake.Name = "Street" fake.Parent = ws end
			CS.data.flags = { makers = { m3 = true } }
			for _ = 1, 10 do W.step(0.1, 1 / 10) end
			local one = DM.count()
			CS.data.flags = { makers = { m3 = true, m13 = true } }
			for _ = 1, 50 do W.step(0.1, 1 / 10) end
			local two = DM.count()
			if fake then fake:Destroy() end
			CS.data.flags = was
			for _ = 1, 10 do W.step(0.1, 1 / 10) end
			print(`  lamps in the lane: {one}, then {two}, put away {DM.count()}`)
			if one ~= 1 or two ~= 2 then table.insert(W.errors, "the lamps of the thirteen are not as they should be") end
		end
		do -- the letter over the counter (client/DayLetter): it hangs, comes up before the eyes, goes back, is torn, and nothing is left
			local CS, DL = W.require("src/client/ClientState"), W.require("src/client/DayLetter")
			local d, keep = CS.data, {}
			for _, k in { "flags", "stage", "phase", "day" } do keep[k] = d[k] end
			local fake = nil
			if not ws:FindFirstChild("Shop2") then
				fake = W.inst("Folder") fake.Name = "Shop2"
				local m, c = W.inst("Folder"), W.inst("Part")
				m.Name, c.Name, c.CFrame, m.Parent, c.Parent = "Markers", "Customer", R.CFrame.new(-5.5, 0, -11.4), fake, m
				fake.Parent = ws
			end
			d.flags, d.stage, d.phase = { forged = "here", forgedDay = d.day }, 2, "Dawn"
			local function run(n) for _ = 1, n do W.step(0.1, 1 / 10) end end
			local function far() local f = ws:FindFirstChild("DayLetter") local p = f and f:FindFirstChild("page") return if p then (p.Position - wsp.CurrentCamera.CFrame.Position).Magnitude else -1 end
			local function count() local n = 0 local f = ws:FindFirstChild("DayLetter") for _, x in f and f:GetDescendants() or {} do if x:IsA("BasePart") then n += 1 end end return n end
			run(10)
			local hung, parts = far(), count()
			DL.read() run(12)
			local held = far()
			DL.read() run(12)
			local back = far()
			d.flags = { forged = "torn", forgedDay = d.day }
			run(8)
			local halves = count()
			run(40)
			local left = ws:FindFirstChild("DayLetter") ~= nil
			print(string.format("  the letter: %d parts, %.1f studs away, held %.2f, back %.1f, torn into %d parts, left behind %s", parts, hung, held, back, halves, tostring(left)))
			if parts < 3 or hung < 0 or held < 0.5 or held > 2.5 or halves < 5 or left then table.insert(W.errors, "the letter is not as it should be") end
			if fake then fake:Destroy() end
			for k, v in keep do d[k] = v end
			run(5)
		end
		do -- the end in the real Lane (client/DayEnding): dark signs, one name, all of them, and everything is given back
			local CS, DE, DM, Cam = W.require("src/client/ClientState"), W.require("src/client/DayEnding"), W.require("src/client/DayMakers"), W.require("src/client/Camera")
			local was, street = CS.data.flags, ws:FindFirstChild("Street")
			local fake = nil
			if not street then fake = W.inst("Folder") fake.Name = "Street" fake.Parent = ws end
			CS.data.flags = { makers = { m3 = true, m4 = true } }
			for _ = 1, 8 do W.step(0.1, 1 / 10) end
			local before = DM.count()
			local ok = DE.begin()
			for _ = 1, 20 do W.step(0.1, 1 / 10) end
			local dark, mode = DM.count(), Cam.mode
			DE.name(1)
			for _ = 1, 20 do W.step(0.1, 1 / 10) end
			local one = DM.count()
			local near = (Cam.cframe.Position - W.env.Vector3.new(-68, 7, -28)).Magnitude
			DE.name(13)
			for _ = 1, 20 do W.step(0.1, 1 / 10) end
			local two = DM.count()
			DE.all()
			for _ = 1, 30 do W.step(0.1, 1 / 10) end
			local all = DM.count()
			DE.done()
			for _ = 1, 20 do W.step(0.1, 1 / 10) end
			print(`  the end in the Lane: {before} lamps before, {dark} dark, {one}, {two}, {all}, after it {DM.count()}; camera {mode}, {math.floor(near)} from the first sign, then {Cam.mode}`)
			if not ok or before ~= 2 or dark ~= 0 or one ~= 1 or two ~= 2 or all ~= 13 or DM.count() ~= 2 or mode ~= "cutscene" or Cam.mode ~= "play" or near > 12 or ws:FindFirstChild("EndingKey") then table.insert(W.errors, "the end in the Lane is not as it should be") end
			do -- and the page itself over it, from the first word to the button
				local UI, ph = W.require("src/client/UI"), CS.data.phase
				CS.data.phase = "Ending"
				UI.open("Ending", { day = 41, sold = 100, creatures = { dragon = "kind" } })
				local seen, ready, most_, dawn = {}, nil, 0, false
				for i = 1, 1000 do
					W.step(0.1, 1 / 10)
					most_ = math.max(most_, DM.count())
					local pn = UI.current == "Ending"
					if not pn then break end
					seen[DM.count()] = true
					if DM.count() == 13 and (W.require("src/client/Atmosphere").key == "Dawn" or W.require("src/client/Atmosphere").key == "Ending") and not dawn then dawn = i / 10 end
					local b = W.playerGui and W.playerGui:FindFirstChild("ReadyButton", true) or (W.gui and W.gui.SelectedObject and i > 20 and W.gui.SelectedObject.Name == "ReadyButton" and W.gui.SelectedObject)
					if b then ready = i / 10 break end
				end
				local steps = 0
				for _ in seen do steps += 1 end
				print(`  the last page over the Lane: {UI.current}, {most_} lamps in {steps} steps, dawn at {dawn}, the button at {ready} s, camera {Cam.mode}`)
				if most_ ~= 13 or steps < 12 or not dawn then table.insert(W.errors, "the last page does not light the Lane") end
				CS.data.phase = ph
				if UI.close then pcall(UI.close, "Ending", true) end
				for _ = 1, 30 do W.step(0.1, 1 / 10) end
				print(`  and after it: {UI.current}, {DM.count()} lamps, camera {Cam.mode}`)
				if Cam.mode ~= "play" or DM.count() ~= 2 then table.insert(W.errors, "the Lane is not given back after the last page") end
			end
			CS.data.flags = was
			if fake then fake:Destroy() end
		end
		do -- a snow day (client/DaySnow): it comes, it lies higher in the evening, a heap that is cleared is gone, and at night nothing is left
			local CS, DS = W.require("src/client/ClientState"), W.require("src/client/DaySnow")
			local d, keep, street = CS.data, { CS.data.dayKind, CS.data.phase, CS.data.mission }, ws:FindFirstChild("Street")
			local fake = nil
			if not street then fake = W.inst("Folder") fake.Name = "Street" fake.Parent = ws end
			local old = ws:FindFirstChild("DayChores")
			if old then old:Destroy() end
			local f = W.inst("Folder") f.Name = "DayChores" f:SetAttribute("Kind", "snow") f:SetAttribute("Left", 1)
			local a = W.inst("Part") a.CFrame = W.env.CFrame.new(-7, 0.3, -12.6) a.Parent = f
			f.Parent = ws
			d.dayKind, d.phase, d.mission = "snow", "Day", nil
			for _ = 1, 10 do W.step(0.1, 1 / 10) end
			local up, low = DS.isUp(), DS.height()
			local s = ws:FindFirstChild("DaySnow")
			local n, heaps = 0, 0
			for _, x in s and s:GetChildren() or {} do n += 1 if x.Name == "day_snowheap" then heaps += 1 end end
			a:Destroy()
			for _ = 1, 60 do W.step(0.1, 1 / 10) end
			local rest = 0
			for _, x in s and s:GetChildren() or {} do if x.Name == "day_snowheap" then rest += 1 end end
			local high = DS.height()
			d.phase = "Night"
			for _ = 1, 10 do W.step(0.1, 1 / 10) end
			print(`  snow: {n} pieces, {heaps} heap then {rest}, lies {string.format("%.3f then %.3f", low, high)}, left at night {DS.isUp()}`)
			if not up or n < 28 or heaps ~= 1 or rest ~= 0 or high <= low or DS.isUp() then table.insert(W.errors, "the snow is not as it should be") end
			d.dayKind, d.phase, d.mission = keep[1], keep[2], keep[3]
			f:Destroy()
			if fake then fake:Destroy() end
		end
		do -- the coin he flips you (client/DayToss): once caught, once let go
			local CS, DT, P = W.require("src/client/ClientState"), W.require("src/client/DayToss"), W.require("src/shared/DayToss")
			local me, ph = W.player, CS.data.phase
			CS.data.phase = "Day"
			local up, left = 0, 0
			for i = 1, 2 do
				me:SetAttribute("Toss", i .. "|0|4|-6")
				for k = 1, 60 do
					W.step(0.05, 1 / 20)
					if DT.isUp() then up += 1 end
					if i == 1 and k == 20 then DT.press() end
				end
				if DT.isUp() then left += 1 end
				me:SetAttribute("Toss", nil)
			end
			print(`  the coin: in the air for {up} pictures, {left} left hanging`)
			if up < 40 or left > 0 then table.insert(W.errors, "the coin is not as it should be") end
			CS.data.phase = ph
		end
		do -- a rocket for every wand sold (client/DayRockets)
			local CS, DR = W.require("src/client/ClientState"), W.require("src/client/DayRockets")
			local was, ph, street = CS.data.rockets, CS.data.phase, ws:FindFirstChild("Street")
			local fake = nil
			if not street then fake = W.inst("Folder") fake.Name = "Street" fake.Parent = ws end
			CS.data.phase, CS.data.rockets = "Closing", { id = "test", list = { { c = "#e8903a" }, { c = "#8fb8ff", big = true }, { c = "#c84b3a" } } }
			local before, most, sparks = DR.count(), 0, 0
			for _ = 1, 160 do
				W.step(0.1, 1 / 10)
				local f = ws:FindFirstChild("DayRockets")
				if f then most = math.max(most, #f:GetChildren()) end
			end
			print(`  rockets: {DR.count() - before} of 3, {most} at once, cleared away {ws:FindFirstChild("DayRockets") == nil}`)
			if DR.count() - before ~= 3 or ws:FindFirstChild("DayRockets") then table.insert(W.errors, "the rockets are not as they should be") end
			CS.data.rockets, CS.data.phase = was, ph
			if fake then fake:Destroy() end
		end
		do -- the lanterns we paid for (client/DayLanterns): one hangs from before, the second is new
			local CS, DL = W.require("src/client/ClientState"), W.require("src/client/DayLanterns")
			local was, street = CS.data.flags, ws:FindFirstChild("Street")
			local own = street == nil
			if own then street = W.inst("Folder") street.Name = "Street" street.Parent = ws end
			CS.data.flags = { lamps = 1 }
			for _ = 1, 25 do W.step(0.1, 1 / 10) end
			local one = DL.count()
			CS.data.flags = { lamps = 2 }
			for _ = 1, 50 do W.step(0.1, 1 / 10) end
			local n, lights, neon = 0, 0, 0
			local f = ws:FindFirstChild("DayLanterns")
			for _, x in f and f:GetDescendants() or {} do if x:IsA("BasePart") then n += 1 if tostring(x.Material):find("Neon") then neon += 1 end elseif x.ClassName == "PointLight" then lights += 1 end end
			print(`  lanterns over the Lane: {one}, then {DL.count()} ropes, {n} parts, {neon} burning, {lights} lights`)
			if one ~= 1 or DL.count() ~= 2 or lights ~= 2 or neon < 10 then table.insert(W.errors, "the lanterns over the Lane are not as they should be") end
			CS.data.flags = was
			if own then street:Destroy() end
			for _ = 1, 20 do W.step(0.1, 1 / 10) end
			if not (was and was.lamps) and ws:FindFirstChild("DayLanterns") then table.insert(W.errors, "the lanterns stay up") end
		end
		do -- the road goes dark (client/DayDark): he walks past three posts, one after the other goes out; next day they come back
			local CS, DD, LL = W.require("src/client/ClientState"), W.require("src/client/DayDark"), W.require("src/client/LaneLight")
			local d, keep, old = CS.data, {}, ws:FindFirstChild("Street")
			for _, k in { "flags", "stage" } do keep[k] = d[k] end
			if not old then
				local map = W.inst("Model") map.Name = "Street"
				for _, x in { 21.5, 47, 76, -30 } do
					local p, l = W.inst("Part"), W.inst("PointLight")
					p.Name, p.CFrame, l.Brightness, l.Range = "StreetLight", R.CFrame.new(x, 11.2, -12), 1.15, 24
					l:SetAttribute("Post", true)
					l.Parent = p p.Parent = map
				end
				map.Parent = ws
				local folder, lamps, parts = W.inst("Folder"), {}, LL._.parts -- LaneLight's own list, without its sun
				for _, p in map:GetChildren() do local l = p:FindFirstChildWhichIsA("PointLight") table.insert(lamps, { l = l, base = l.Brightness, at = p.CFrame.Position, post = true }) end
				LL._.parts = function() return folder, lamps, {}, {}, {} end
				d.flags, d.stage = { forged = "sold" }, 2
				local him = W.inst("Part") him:SetAttribute("Douses", true) him.CFrame = R.CFrame.new(-5, 0, -14)
				him.Parent = ws:FindFirstChild("Actors")
				local seen = {}
				for i = 1, 190 do
					him.CFrame = R.CFrame.new(-5 + i * 0.46, 0, -14)
					W.step(0.1, 1 / 10)
					local n = DD.count()
					if n ~= seen[#seen] then table.insert(seen, n) end
				end
				him:Destroy()
				for _ = 1, 10 do W.step(0.1, 1 / 10) end
				local out, of = DD.count()
				local glow = 0
				for _, q in map:GetChildren() do glow += q:FindFirstChildWhichIsA("PointLight").Brightness end
				d.flags = { forged = "sold", forgedLit = true }
				for _ = 1, 50 do W.step(0.1, 1 / 10) end
				local back = DD.count()
				print(string.format("  the lamps he passes: %s; dark %d of %d, light left %.2f, next day dark %d", table.concat(seen, " "), out, of, glow, back))
				if table.concat(seen, " ") ~= "0 1 2 3" or out ~= 3 or of ~= 3 or back ~= 0 then table.insert(W.errors, "the road does not go dark as it should") end
				map:Destroy()
				LL._.parts = parts
			end
			for k, v in keep do d[k] = v end
			W.step(0.5)
		end
		do -- fire and flood (client/DayStorm): from the folder the server keeps
			local St = W.require("src/client/DayStorm")
			local r = {}
			for _, kind in { "flood", "fire" } do
				local f = W.inst("Folder") f.Name = "DayChores" f:SetAttribute("Kind", kind) f:SetAttribute("Left", 1)
				for i = 1, 3 do local p = W.inst("Part") p.Name = "Chore" p.CFrame = R.CFrame.new(i * 5, 0.3, -15) p.Parent = f end
				f.Parent = ws
				for _ = 1, 20 do W.step(0.1, 1 / 10) end
				table.insert(r, string.format("%s %.2f %d", kind, St.level(), St.fires()))
				f:GetChildren()[1]:Destroy() f:SetAttribute("Left", 0)
				for _ = 1, 140 do St.step(0.1) end
				table.insert(r, string.format("then %.2f %d", St.level(), St.fires()))
				if St.level() > 0.05 or kind == "fire" and St.fires() ~= 2 then table.insert(W.errors, "fire and flood are not as they should be") end
				f:Destroy()
				for _ = 1, 5 do W.step(0.1, 1 / 10) end
				if ws:FindFirstChild("DayStorm") then table.insert(W.errors, "the storm stays") end
			end
			print("  " .. table.concat(r, ", "))
		end
		do -- a wedding (client/DayPetals): a few all day, a shower for the pair, and all of them gone after it
			local CS, P = W.require("src/client/ClientState"), W.require("src/client/DayPetals")
			local d, a = CS.data, ws:FindFirstChild("Actors"):GetChildren()[1]
			local kind, phase = d.dayKind, d.phase
			d.dayKind, d.phase = "wedding", "Day"
			for _ = 1, 100 do W.step(0.1, 1 / 10) end
			local few = P.count()
			a:SetAttribute("Petals", true)
			local most = 0
			for _ = 1, 60 do W.step(0.1, 1 / 10) most = math.max(most, P.count()) end
			d.dayKind = "plain"
			a:SetAttribute("Petals", nil)
			for _ = 1, 260 do P.step(0.1) end
			print(string.format("  petals: %d, then %d, then %d, folder left %s", few, most, P.count(), tostring(ws:FindFirstChild("DayPetals") ~= nil)))
			if most < 40 or P.count() > 0 or ws:FindFirstChild("DayPetals") then table.insert(W.errors, "the petals are not as they should be") end
			d.dayKind, d.phase = kind, phase
		end
		do -- a fog day (client/DayFog): the air thickens, and is given back as it was
			local CS, F = W.require("src/client/ClientState"), W.require("src/client/DayFog")
			local d, L = CS.data, sv.Lighting
			local air = L:FindFirstChildOfClass("Atmosphere")
			if not air then air = W.inst("Atmosphere") air.Density = 0.34 air.Parent = L end
			local kind, phase, was = d.dayKind, d.phase, air.Density
			d.dayKind, d.phase = "fog", "Day"
			for _ = 1, 120 do F.step(0.1) end
			local thick = air.Density
			d.dayKind = "plain"
			for _ = 1, 120 do F.step(0.1) end
			print(string.format("  fog: %.2f, then %.2f, then %.2f, puffs left %s", was, thick, air.Density, tostring(ws:FindFirstChild("DayFog") ~= nil)))
			if thick < was + 0.03 or math.abs(air.Density - was) > 0.01 or ws:FindFirstChild("DayFog") then table.insert(W.errors, "the fog is not as it should be") end
			d.dayKind, d.phase = kind, phase
		end
		do -- the last thing you see (Shared/DayHook, films.Alone): each, each ends by itself and leaves nothing
			local St, H = W.require("src/client/Story.luau"), S.require("src/shared/DayHook.luau")
			local who
			for _, p in ws:FindFirstChild("Actors"):GetChildren() do local r = W.require("src/client/ActorRenderer").rigOf(p) if r and r:boneCF("HandL") then who = p break end end
			local l = {}
			for _, n in { 1, 3, 4, 5, 6 } do
				local before, long = #ws:GetChildren(), 0
				St.play("Alone", { n = n, at = who.CFrame, actor = who, seconds = H[n].long })
				for i = 1, 120 do W.step(0.1, 1 / 10) if St.busy() ~= "Alone" then break end long = i / 10 end
				table.insert(l, string.format("%.1f", long))
				if math.abs(long - H[n].long) > 0.6 or #ws:GetChildren() > before then table.insert(W.errors, `hook {n}: {long} s, {#ws:GetChildren() - before} things left behind`) end
			end
			print("  the hooks: " .. table.concat(l, ", ") .. " s")
		end
		do -- the ride to town (client/Story toTown), on the real maps: world/build Area_road3, Street, Shop2 first
			local St, old = W.require("src/client/Story.luau"), ws:FindFirstChild("Area_road")
			old.Name = "Elsewhere"
			for _, n in { "Area_road3", "Street", "Shop2" } do toClient(R.deserializeModel(fs.readFile(`build/maps/{n}.rbxm`))[1], ws) end
			local function dark(n) local c = 0 for _, d in ws:FindFirstChild(n):GetDescendants() do if d:IsA("PointLight") and not d.Enabled then c += 1 end end return c end
			local shop0, horse, most, straps, seconds = dark("Shop2"), false, 0, 0, 0
			St.play("ShopUpgrade", { from = 1, to = 2, name = "Lantern Lane", seconds = 7 })
			for i = 1, 400 do
				W.step(0.1, 1 / 10)
				local h = ws:FindFirstChild("WagonRide")
				if h then
					local n = 0
					for _, d in h:GetChildren() do if d:IsA("BasePart") then n += 1 end end
					most = math.max(most, n)
					horse = horse or h:FindFirstChild("unicorn") ~= nil
				end
				if not St.busy() then break end
				seconds = i / 10
			end
			print(`  to town: {seconds} s, {most} pieces on the road, horse {horse}, left behind {ws:FindFirstChild("WagonRide") ~= nil}, dark lamps {shop0} before, {dark("Shop2")} after`)
			if not horse or most < 30 or seconds < 18 or seconds > 34 or ws:FindFirstChild("WagonRide") or dark("Shop2") > shop0 then table.insert(W.errors, "the ride to town is not as it should be") end
			-- and again, by somebody who has seen it: he holds the button from the start
			local Con = W.require("src/client/Controls.luau")
			local isDown, long = Con.isDown, 0
			Con.isDown = function(n) return n == "Back" end
			St.play("ShopUpgrade", { from = 1, to = 2, name = "Lantern Lane", seconds = 7 })
			for i = 1, 400 do W.step(0.1, 1 / 10) if not St.busy() then break end long = i / 10 end
			Con.isDown = isDown
			print(`  the same, skipped: {long} s, left behind {ws:FindFirstChild("WagonRide") ~= nil}, dark lamps {dark("Shop2")}`)
			if long > 9 or long < 5 or St.busy() or ws:FindFirstChild("WagonRide") or dark("Shop2") > shop0 then table.insert(W.errors, "the ride to town cannot be skipped") end
			for _, n in { "Area_road3", "Street", "Shop2" } do ws:FindFirstChild(n):Destroy() end
			old.Name = "Area_road"
		end
		local DW = W.require("src/client/DayWonder.luau")
		for i, kind in { "phoenix", "unicorn", "serpent", "feather", "whisker", "cinder", "pale", "tempest" } do
			DW.play({ n = 9000 + i, kind = kind, r = 6, look = 0.2, wind = 0.3, cf = env.CFrame.new(wsp.CurrentCamera.CFrame.Position + V.new(0, 0, -10)), color = "#ffaa44" })
			local w, fired, most = DW.live(), false, 0
			if not (w and w.beast) then table.insert(W.errors, "nobody came for " .. kind) continue end
			for _ = 1, 100 do
				W.step(0.1, 1 / 10)
				for _, f in w.beast.fire do fired = fired or f.e.Enabled end
				for _, f in w.beast.breath do fired = fired or f.e.Enabled end
				most = math.max(most, w.beast.see)
				if not DW.live() then break end
			end
			print(`  {kind}: {w.beast.rig.name} came, seen {most}, fire {fired}, gone {DW.live() == nil}`)
			if most < 0.98 or DW.live() or w.beast.warned or (kind == "phoenix" or kind == "cinder") ~= fired then table.insert(W.errors, "the " .. w.beast.rig.name .. " for " .. kind .. " is not right") end
		end
	end
	if VISIT then watch() end
	CLOCK.ahead = S.now() + 1.7e9 - W.now - 0.25
	W.step(0.25, 1 / 8)
	if REAL == "ending" then
		first.afk = ({ Finale = true, Ending = true })[S.require("src/server/State.luau").data.phase] == true -- he sits still for the scene and the credits (it used to say "ready" during the scene: no player can)
		local f, U = ws:FindFirstChild("DayMakers"), W.require("src/client/UI")
		if first.afk and turn % 20 == 0 then
			local c = W.require("src/client/Camera").cframe.Position
			local k = ("%s lamps %d, camera %.0f %.0f %.0f"):format(tostring(U.current), f and #f:GetChildren() or 0, c.X, c.Y, c.Z)
			if k ~= endShown then print("  the end: " .. k) endShown = k end
			if f and #f:GetChildren() == 13 and U.current == "Ending" then endSeen = true end
		end
	end
	if REAL then
		local N = S.require("src/server/Night.luau")
		if N.live and N.live.id == REAL then
			realT = math.floor(S.now() - (realFrom or S.now()))
			realFrom = realFrom or S.now()
			local o = S.require("src/server/State.luau").data.objective
			if o and realSteps[#realSteps] ~= o then table.insert(realSteps, o) end
		end
	end
	if MONKEY and not first.afk and (turn % 4 == 0 or REAL and last == "Night") then monkey() end
	forward()
	do local DC = W.require("src/client/DayChapter") local up = DC.isUp() and DC.now() or nil if up and up ~= cards.last then table.insert(cards, "chapter " .. up .. " at " .. tostring(last)) end cards.last = up end
	spent.client += os.clock() - c0
	sv.RunService.PreSimulation:Fire(0.125)
	sv.RunService.PostSimulation:Fire(0.125)
	local ph = S.require("src/server/State.luau").data.phase
	if ph ~= last then
		last = ph
		table.insert(phases, ph)
		phaseNow = ph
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
print("  chapter cards shown: " .. (#cards > 0 and table.concat(cards, ", ") or "none"))
print(`\nphases {table.concat(phases, " ")} · {inbox} messages reached the client · most actors {most}, drawn {drawn} · client sent {#W.sent} · {W.instances} instances · {string.format("%.0f", os.clock() - t0)} s`)
local function list(t) local r = {} for k, v in t do table.insert(r, k .. " " .. v) end table.sort(r) return table.concat(r, ", ") end
if PROFILE then
	for _, ph in { "Dawn", "Day", "Closing", "Night" } do
		local l, sum = {}, 0
		local frames = 0
		for n, q in cost[ph] or {} do frames = math.max(frames, q.n) end
		for n, q in cost[ph] or {} do local ms = q.t * 1000 / math.max(1, frames) sum += ms table.insert(l, { n, ms, q.most * 1000 }) end
		table.sort(l, function(a, b) return a[2] > b[2] end)
		print(string.format("PROFILE %s: %.2f ms a frame in all, %d frames", ph, sum, frames))
		for i = 1, math.min(16, #l) do print(string.format("   %-24s %6.3f ms  (worst %6.1f)", l[i][1], l[i][2], l[i][3])) end
	end
end
print("client sent: " .. list(ignored))
print("instances alive (screen+world): " .. table.concat(live, " · "))
do local n = "" for k, v in tricks do n ..= k .. " " .. v .. ", " end print("tricks: " .. n) end
if W.tally then
	local l, f = {}, W.tallyFrames
	for k, e in W.tally do table.insert(l, { k, e[1] / f, e[2] / f }) end
	table.sort(l, function(a, b) return a[2] > b[2] end)
	local a, b = 0, 0
	for _, e in l do a += e[2] b += e[3] end
	print(string.format("writes a frame: %.0f that change something, %.0f that do not (%d frames)", a, b, f))
	if process.env.WRITES == "2" then table.sort(l, function(a, b) return a[3] > b[3] end) end
	for i = 1, math.min(45, #l) do print(string.format("  %7.2f %7.2f  %s", l[i][2], l[i][3], l[i][1])) end
end
do
	local l = {}
	for k, n in tally do table.insert(l, { k, n }) end
	table.sort(l, function(a, b) return a[2] > b[2] end)
	for i = 1, math.min(12, #l) do print("made " .. l[i][2] .. " " .. l[i][1]) end
	for _, e in l do if e[1]:find("^CanvasGroup") and e[2] > 600 then table.insert(W.errors, "built again and again: " .. e[1] .. ", " .. e[2] .. " times") end end
end
print("panels seen: " .. list(panels))
if REAL then
	print("the real night: played " .. realT .. " s of " .. REAL .. ", steps: " .. table.concat(realSteps, " | "))
	if realT < 5 and REAL ~= "ending" then table.insert(W.errors, "the real night was never played") end
	if REAL == "ending" and not endSeen then table.insert(W.errors, "the ending in the lane was never seen") end
end
print(string.format("loading screen: %d times, the longest %.1f s%s", covers, longest, if upAt then ", STILL UP for " .. math.floor(W.env.os.clock() - upAt) .. " s" else ""))
if covers == 0 or longest > 40 or upAt and W.env.os.clock() - upAt > 40 then table.insert(W.errors, "the loading screen did not come, or did not go") end
if VISIT then
	print(string.format("the visitor: darkness up to %.2f, %d of %d lamps went out, all back on: %s, a lantern seen in %d steps, the lock lasted %d", vis.dark, vis.out, vis.all or 0, tostring(vis.back), vis.lamps, vis.lock))
	if vis.dark < 0.4 or vis.out < 3 or not vis.back or vis.lamps < 10 or vis.lock < 5 then table.insert(W.errors, "the visitor did not look like one") end
end
for _, p in S.problems do table.insert(out, "SERVER " .. tostring(p)) uniq[out[#out]] = 1 end
for _, k in out do print(`  x{uniq[k]}  {string.sub(k, 1, 300)}`) end
for _, e in W.errors do print("  ERROR " .. string.sub(e, 1, 400)) end
print(if #W.errors == 0 then "home_boot: all good" else `home_boot: {#W.errors} errors, {#out} different`)
process.exit(if serious() == 0 then 0 else 1)
