--!nocheck
-- lune run tools/tests/night_hall_boot [seconds] [gamepad|touch] : the real client standing in the real Guild Hall server (made from demo_boot): does every part of it start, stand and stay quiet there? Owner: nights.
-- THE WHOLE GAME AT ONCE: the real server (mock.luau, driven by robot players) and the real client, every module on its boot list, in one process. What the server sends to player 1
-- goes into the client; actors and maps are mirrored. Properties are checked against Roblox's own class database. Not checked: physics, looks, real engine quirks. Owner: home lead.
local process, fs, R = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local Mock, Bots, Stub = require("./mock"), require("./core_bots"), require("../uishot/stub")
local SECONDS, DEVICE, BOTS = tonumber(process.args[1]) or 900, process.args[2] or "gamepad", tonumber(process.args[3]) or 1
local function signal(W) return W.ev(W.inst("Folder"), "Destroying") end
-- ── the server ──
local REAL = process.args[6] -- a mission's id: every night is that job, with its real server and client code
local S = Mock.new({ seed = 3, modules = {}, quiet = true })
S.env.game._p.PrivateServerId = "hall1"
S.env.game:GetService("Players")._p.MaxPlayers = 12
rawset(S.env.game:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function() return { kind = "hall", test = process.env.TEST } end } end)
-- ── the client ──
local W = Stub.new({ device = DEVICE, touch = DEVICE == "touch", images = false, w = tonumber(process.env.SHOT_W) or (DEVICE == "touch" and 1180 or 1920), h = tonumber(process.env.SHOT_H) or (DEVICE == "touch" and 820 or 1080) })
for _, m in { "Audio", "Controls", "Camera", "Hud" } do W.mods["src/client/" .. m] = nil end
W.mods["src/shared/gen/AssetIds"] = { packs = {}, audio = { amb = 1, sfx1 = 2, sfx2 = 3, folk = 4, jig = 5, music1 = 6, music2 = 7, music3 = 8, music4 = 9 }, images = {} } -- with ears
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
	if k == "Raycast" then return function(_, o, d) if d.Y < -0.5 then local k = math.max(0, o.Y / -d.Y) return if k <= 1 then { Position = o + d * k, Normal = R.Vector3.new(0, 1, 0), Instance = extra.floor, Material = R.Enum.Material.Wood, Distance = d.Magnitude * k } else nil end return nil end end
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
wsp:SetAttribute("Hall", true)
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
if process.env.TEST then lp.UserId = tonumber(process.env.TEST) end -- the same number on both sides, or he does not know his own duel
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
local out_ = string.match(src, "HallMode.-local out = (%b{})")
local names_ = {}
for n in string.gmatch(string.match(src, "local names = (%b{})"), '"(%w+)"') do if not string.find(out_, n .. " = true") then table.insert(names_, n) end end
table.insert(names_, "HallView")
if process.env.TEST then table.insert(names_, "HallCard") ws:SetAttribute("HallTest", true) end -- TEST=1: the owner's test hall, walked through press by press, a picture after each: build/shots/day_t<n>.json (owner: hands)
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
if process.env.TEST then print("he is " .. first.player.UserId) end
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
		do -- a tag that comes later: he steps into the ring and is a foe
			local is = S.env.game:GetService("CollectionService"):HasTag(a, "Enemy")
			local was = tags.Enemy ~= nil and tags.Enemy[c] == true or tags.Enemy ~= nil and tags.Enemy[c] ~= nil
			if is and not was then c:AddTag("Enemy") elseif was and not is then tagSignal("Enemy", "removed"):Fire(c) tags.Enemy[c] = nil end
		end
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

local step = 0
PLAYED = {}
do
	local A = W.require("src/client/Audio")
	local play = A.play
	A.play = function(name, ...) PLAYED[name] = (PLAYED[name] or 0) + 1 return play(name, ...) end
end
local pressed = false
local WALK, turn_, rest_, forwarded = {}, 1, 20, 1
local function post() -- what the client has said goes to the server
	while forwarded <= #W.sent do
		local m = W.sent[forwarded]
		forwarded += 1
		local ok, err = pcall(S.send, first.player, m[1], table.unpack(m, 2))
		if not ok then table.insert(W.errors, "SEND " .. tostring(m[1]) .. ": " .. tostring(err)) end
	end
end
local function cases() -- the marks of the glass cases get their number from the server while the hall runs: Roblox carries that over by itself, here it is done by hand
	local by = {}
	for _, d in S.workspace:GetDescendants() do local i = d:GetAttribute("Case") if i then by[d.Name] = i end end
	for _, d in ws:GetDescendants() do local i = by[d.Name] if i and not d:GetAttribute("Case") then d:SetAttribute("Case", i) d:AddTag("WandCase") end end
end
if process.env.TEST then
	local function gui(n) for _, g in W.playerGui._ch do local b = g:FindFirstChild(n, true) if b then return b end end return nil end
	local function tap(n) return function() local b = gui(n) if not b then table.insert(W.errors, "no button " .. n) return end W.ev(b, "Activated"):Fire() end end
	local function use(n) return function() if S.trigger(first.player, n) == false then table.insert(W.errors, "nothing to press: " .. n) end end end
	local function card(n) return function() tap("Tab")() W.step(0.5, 1 / 20) tap(n)() end end
	WALK = { -- what he does, and how many quarters of a second till the picture
		{ "in", function() end, 30 }, { "card", tap("Tab"), 4 }, { "bag", tap("bag"), 6 }, { "rank", tap("rank"), 8 }, { "shields", function() tap("Tab")() W.step(0.5, 1 / 20) tap("shields")() tap("TabShut")() end, 24 },
	}
	local DO = { [1] = "The Clerk", [2] = "Who needs a hand", [3] = "Look closer", [4] = "Sit down and trade", [5] = "A friendly duel" }
	for i = 1, tonumber(process.env.ROUND) or 9 do
		table.insert(WALK, { "next" .. i, card("next"), 10 })
		if i == 3 then table.insert(WALK, { "do3", function() -- his own case, not the first on the wall
			cases()
			local n = S.require("src/server/WallCases.luau").take(first.player)
			for _, d in S.workspace:GetDescendants() do
				if d.ClassName == "ProximityPrompt" and d.Name == "CasePrompt" then
					local m = d.Parent
					while m and m:GetAttribute("Case") == nil do m = m.Parent end
					if m and m:GetAttribute("Case") == n then d.Triggered:Fire(first.player) return end
				end
			end
			table.insert(W.errors, "his case has no prompt: " .. tostring(n))
		end, 10 }) elseif DO[i] then table.insert(WALK, { "do" .. i, use(DO[i]), 10 }) end
		if i == 5 then table.insert(WALK, { "fight", function() end, 26 }) end
	end
	if process.env.FIGHT then -- FIGHT=1: a duel with Oswin, real presses, the real server judges
		local function aim() -- as a thumb would: the wand towards him
			local r, o = first.player.Character:FindFirstChild("HumanoidRootPart"), nil
			for _, x in S.workspace.Actors:GetChildren() do if x.Name == "mate_oswin" then o = x end end
			if r and o then root.CFrame = r.CFrame W.require("src/client/Camera").face(o.Position + R.Vector3.new(0, 2.6, 0) - (r.Position + R.Vector3.new(0, 1.6, 0))) end
		end
		local DISC = { ButtonR2 = "Cast", ButtonL2 = "Ward", ButtonB = "Dodge" }
		local function hold(k, secs) return function()
			aim()
			local finger
			if DEVICE == "touch" then -- a thumb on the disc itself
				local d
				for _, g in W.playerGui._ch do d = d or g:FindFirstChild(DISC[k], true) end
				if not d or not d.Visible then table.insert(W.errors, "no disc " .. DISC[k]) return end
				local a, z = d.AbsolutePosition, d.AbsoluteSize
				finger = { UserInputType = R.Enum.UserInputType.Touch, KeyCode = {}, Position = R.Vector3.new(a.X + z.X / 2, a.Y + z.Y / 2, 0), Delta = R.Vector3.new() }
				sv.UserInputService.InputBegan:Fire(finger, false)
			else W.key(k) end
			local t = 0
			while t < secs do S.run(0.05) sync() W.step(0.05, 1 / 60) post() aim() for kk, v in first.player:GetAttributes() do if lp:GetAttribute(kk) ~= v then lp:SetAttribute(kk, v) end end t += 0.05 end
			if finger then sv.UserInputService.InputEnded:Fire(finger, false) else W.key(k, false) end
		end end
		local function taps(n) return function() for _ = 1, n do hold("ButtonR2", 0.05)() for _ = 1, 9 do S.run(0.05) sync() W.step(0.05, 1 / 60) post() aim() end end end end
		WALK = { { "in", function() end, 20 } }
		for i = 1, 5 do table.insert(WALK, { "n" .. i, card("next"), 4 }) end
		table.insert(WALK, { "step", use("A friendly duel"), 24 })
		if process.env.FIGHT == "ward" then for i = 1, 4 do table.insert(WALK, { "holdward" .. i, hold("ButtonL2", 3), 1 }) end end
		for i = 1, if process.env.FIGHT == "ward" then 0 else 3 do
			table.insert(WALK, { "light" .. i, taps(6), 1 })
			table.insert(WALK, { "heavy" .. i, hold("ButtonR2", 1.25), 1 })
			table.insert(WALK, { "ward" .. i, hold("ButtonL2", 1.2), 1 })
			table.insert(WALK, { "dodge" .. i, hold("ButtonB", 0.1), 1 })
		end
		table.insert(WALK, { "end", function() end, 20 })
	end
	if process.env.CASE then -- CASE=1: his glass case and the Clerk's orders
		local function text_(t) return function() for _, g in W.playerGui._ch do for _, d in g:GetDescendants() do if d._c == "TextButton" then for _, x in d:GetDescendants() do if x._c == "TextLabel" and string.find(tostring(W.raw(x, "Text")), t, 1, true) then W.ev(d, "Activated"):Fire() return end end end end end table.insert(W.errors, "no button says " .. t) end end
		WALK = { { "in", function() cases() end, 30 }, { "n1", card("next"), 6 }, { "n2", card("next"), 6 }, { "board", use("Who needs a hand"), 8 }, { "orders", text_("The Guild's orders"), 12 }, { "give", tap("Give1"), 16 }, { "after", function() end, 24 }, { "x", function() W.require("src/client/UI").close() end, 6 }, WALK[#WALK] }
		table.remove(WALK)
		table.insert(WALK, { "n3", card("next"), 8 })
		table.insert(WALK, { "case", function() cases()
			local n = S.require("src/server/WallCases.luau").take(first.player)
			for _, d in S.workspace:GetDescendants() do if d.ClassName == "ProximityPrompt" and d.Name == "CasePrompt" then local m = d.Parent while m and m:GetAttribute("Case") == nil do m = m.Parent end if m and m:GetAttribute("Case") == n then d.Triggered:Fire(first.player) return end end end
		end, 16 })
		table.insert(WALK, { "casex", function() W.require("src/client/UI").close() end, 6 })
		table.insert(WALK, { "empty", card("case"), 12 })
	end
	if process.env.HOST then -- HOST=1: his own carriage, and a seat in hers
		local function first_(n) return function() for _, g in W.playerGui._ch do for _, d in g:GetDescendants() do if string.sub(d.Name, 1, #n) == n and d._c == "TextButton" then W.ev(d, "Activated"):Fire() return end end end table.insert(W.errors, "no button " .. n) end end
		WALK = {
			{ "in", function() end, 30 }, { "n1", card("next"), 6 }, { "n2", card("next"), 6 }, { "board", use("Who needs a hand"), 8 }, { "call", first_("Call"), 8 }, { "asks", function() end, 26 },
			{ "take", first_("Take_"), 24 }, { "off", first_("Leave"), 10 }, { "ask", first_("Ask_"), 20 }, { "ready", first_("Ready"), 10 }, { "ride", function() end, 24 }, { "back", function() end, 40 }, { "home", card("home"), 12 },
		}
	end
	for _, q in string.split(process.env.USE or "", ",") do if q ~= "" then table.insert(WALK, { "use" .. #WALK, if string.sub(q, 1, 1) == "@" then tap(string.sub(q, 2)) else use(q), 12 }) end end
end
local function walk()
	for k, v in first.player:GetAttributes() do if lp:GetAttribute(k) ~= v then lp:SetAttribute(k, v) end end
	post()
	rest_ -= 1
	if rest_ > 0 then return end
	local q = WALK[turn_]
	if not q then return end
	if q.done then
		fs.writeFile(`build/shots/day_t{q[1]}.json`, require("@lune/serde").encode("json", { nodes = W.dump(), count = W.count() }))
		local rt = first.player.Character and first.player.Character:FindFirstChild("HumanoidRootPart")
		print("shot t" .. q[1], rt and rt.Position)
		if process.env.FIGHT then
			local v = W.require("src/client/DuelView").v
			local n, h = 0, 0
			for _, m in W.sent do if m[1] == "Cast" then n += 1 elseif m[1] == "MissionInput" and m[2] == "hit" then h += 1 end end
			local foes = game and 0 or 0
			for l in tags.Enemy or {} do foes += 1 end
			print("    casts " .. n .. " hits claimed " .. h .. " foes known " .. foes)
			if type(v) == "table" and v.a then print("   ", v.state, v.a.name, v.a.hp, v.a.wins, v.b and v.b.name, v.b and v.b.hp, v.b and v.b.wins, "ready " .. tostring(W.require("src/client/Combat").active)) end
		end
		turn_ += 1
		rest_ = 1
	else q.done = true q[2]() rest_ = q[3] end
end
for t = 1, SECONDS * 4 do
	S.run(0.25)
	if process.env.TEST then walk() end
	maps()
	sync()
	local r = first.player.Character and first.player.Character:FindFirstChild("HumanoidRootPart")
	if r then root.CFrame = r.CFrame end
	W.step(0.25, 1 / 20)
	if t == 60 and not process.env.TEST then S.join("Bo", 77) end
	if t == 80 and not process.env.TEST then S.trigger(first.player, "The carriage") pressed = true end
	if t % 24 == 0 and not process.env.TEST then W.key("DPadUp") W.step(0.1, 1 / 30) W.key("DPadUp", false) end
end
local bad = 0
local heard = {}
do -- what one hears: the fire and the talk from their places, a horse, a door; never the street
	local HV, A = W.require("src/client/HallView"), W.require("src/client/Audio")
	local fire, talk = HV.live()
	local function ok(c, m) if not c then bad += 1 print("EARS " .. m) end end
	ok(fire and fire.alive, "no fire in the hearth") ok(talk and talk.alive, "nobody talks")
	ok(HV.talk(5) < HV.talk(12) and HV.talk(40) == 0.5, "more people, more talk, to a limit")
	for n, c in PLAYED do table.insert(heard, n .. " " .. c) end
	table.sort(heard)
	ok(not PLAYED.crow and not PLAYED.cat_meow and not PLAYED.owl and not PLAYED.amb_street and not PLAYED.amb_night, "the street is heard indoors")
	ok(process.env.TEST or (PLAYED.door_open or 0) >= 1, "somebody came in and the door said nothing") ok((PLAYED.hoof or 0) >= 1, "no horse")
	ok(PLAYED.amb_fire == 1 and PLAYED.murmur == 1, `one fire and one murmur: {PLAYED.amb_fire} {PLAYED.murmur}`)
end
local seen = {}
for _, e in W.errors do local k = string.sub(tostring(e), 1, 90) if not string.find(e, "no panel module") and not seen[k] then seen[k] = true bad += 1 print("CLIENT " .. string.sub(tostring(e), 1, 500)) end end
for _, e in S.problems do if not string.find(e, "Link]") and not seen[e] then seen[e] = true bad += 1 print("SERVER " .. string.sub(tostring(e), 1, 500)) end end
local d = S.require("src/server/State.luau").data
print(`night_hall_boot {DEVICE}: phase {d.phase}, parties {#(d.parties or {})}, {mapParts} pieces shown, {inbox} messages, heard: {table.concat(heard, ", ")}; {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 and d.phase == "Hall" and #(d.parties or {}) == 1 then 0 else 1)
