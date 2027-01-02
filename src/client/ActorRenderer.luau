--!nonstrict
-- Draws every Actor and every player as a mesh rig. Owner: lead.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Broom = require("./Anim/folk_broom") -- held with two hands (characters)
local Rig = require(Shared.Rig)
local StandIns = require("./StandIns")
local SkinRig = require("./SkinRig")
local BeastRig = require("./BeastRig") -- animals with real bodies (creatures chat)
local Way = require(Shared.PeopleWay) :: any
local Girth = require(Shared.FolkGirth) :: any -- how far coats stand out, so that hands stay outside them
local ClientState = require("./ClientState")
local Speed = require("./Speed") -- sixty frames
local FaceLight = require("./FaceLight") -- a face three studs from a lantern is still a face
local Gaze = require("./FolkGaze") -- what people notice
local HallPose = require("./HallPose") -- friends on a stool at the trading table, or bent to a case (front)
local ActorRenderer = {}
local live = {} -- [Instance] = entry
ActorRenderer.live = live
local anims = {}
local folder, meshes
local function animFor(model)
	if anims[model] == nil then
		local f = script.Parent.Anim:FindFirstChild(model)
		local ok, fn = false, nil
		if f then ok, fn = pcall(require, f) end
		if f and not ok then warn("[Anim] " .. model .. ": " .. tostring(fn)) end
		anims[model] = ok and fn or StandIns.anim(model) or false
	end
	return anims[model]
end
local function decode(s)
	if type(s) ~= "string" then return {} end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, s)
	return ok and t or {}
end
local function setTells(e, s)
	e.s.tells = {}
	for t in string.gmatch(s or "", "[^,]+") do e.s.tells[t] = true end
end
-- what they have in their hand (attribute Holding = model of a wand or prop). A wand from the shop keeps its own wood, core, metal and rune.
local function carry(e)
	local name = e.attrs:GetAttribute("Holding")
	if e.held and e.held.name ~= name then
		e.held:destroy()
		e.held = nil
	end
	if type(name) ~= "string" or e.held or not e.rig.d.bones.GripR then return end
	local look = { scale = if name == "broom" then Broom.SCALE else 0.66 }
	local c = ClientState.data.customer
	local wand = c and c.wandId and ClientState.data.wands[c.wandId]
	if e.inst:IsA("Player") then wand = ClientState.data.wands and ClientState.data.wands["hand_" .. e.inst.UserId] or wand end -- a player in the Guild Hall holds his own (server/HallRoom)
	if wand then
		local ok, colors, mark = pcall(function()
			local core = wand.core ~= "none" and require(Shared.Items).materials[wand.core]
			return if core then { core = core.color } else nil, require(Shared.ForgeMark).look(wand)
		end)
		if ok then look.colors, look.mark = colors, mark end
	end
	e.held = Rig.new(name, look, folder, meshes)
	if e.held and look.mark then require(Shared.ForgeMark).dress(e.held, look.mark) end
end
local remove
local function add(inst, getRoot, attrs)
	if live[inst] then return end
	local part = attrs:GetAttribute("Model") or "apprentice" -- who they are; model = who is drawn
	local model, look, states = StandIns.cast(part, decode(attrs:GetAttribute("Look")), attrs)
	-- somebody with a real body of their own; until those are loaded, the townspeople's kit
	local rig = if model == "customer" and type(look) == "table" and look.person then SkinRig.new(look.person, look, folder, meshes) else nil
	rig = rig or BeastRig.new(model, look, folder) or Rig.new(model, look, folder, meshes)
	if not rig then
		warn("[Actor] unknown model " .. tostring(model))
		return
	end
	if look and look.mark then require(Shared.ForgeMark).dress(rig, look.mark) end -- the rune burnt at the furnace
	local e = { inst = inst, rig = rig, attrs = attrs, getRoot = getRoot, conns = {}, cf = nil, anim = animFor(model), states = states }
	e.s = { who = type(look) == "table" and Way[look.person] or nil, girth = rig.person and Girth[rig.person] or nil, anim = "idle", animT = 0, speed = 0, tells = {}, seed = attrs:GetAttribute("Seed") or 1, attr = function(n) return attrs:GetAttribute(n) end }
	setTells(e, attrs:GetAttribute("Tells"))
	table.insert(e.conns, attrs:GetAttributeChangedSignal("Look"):Connect(function()
		local _, l = StandIns.cast(part, decode(attrs:GetAttribute("Look")), attrs)
		rig.look = l
		rig.scale = if rig.person then 1 else rig.look.scale or 1 -- a made body has its own height
		rig:_rebuild()
	end))
	table.insert(e.conns, attrs:GetAttributeChangedSignal("Tells"):Connect(function() setTells(e, attrs:GetAttribute("Tells")) end))
	table.insert(e.conns, attrs:GetAttributeChangedSignal("Holding"):Connect(function() carry(e) end))
	carry(e)
	live[inst] = e
	if type(look) == "table" and look.person and part == "apprentice" and not rig.person then -- a friend who came in before his body did: he changes into it, or he would stay a puppet for the whole visit (front)
		task.spawn(function()
			local people = RS:WaitForChild("People", 60)
			if people and people:WaitForChild(look.person, 120) and live[inst] == e then
				remove(inst)
				add(inst, getRoot, attrs)
			end
		end)
	end
	if BeastRig.made(model) and not rig.skin then -- its real body is still on the way: change into it when it comes
		task.spawn(function()
			local people = RS:WaitForChild("People", 60)
			if people and people:WaitForChild(model, 120) and live[inst] == e then
				remove(inst)
				add(inst, getRoot, attrs)
			end
		end)
	end
end
function remove(inst)
	local e = live[inst]
	if not e then return end
	live[inst] = nil
	for _, c in e.conns do c:Disconnect() end
	if e.anim and e.rig.mem.cleanup then pcall(e.rig.mem.cleanup) end
	if e.held then e.held:destroy() end
	e.rig:destroy()
end
function ActorRenderer.struck(inst, seconds, push) -- looks only, on this screen only
	local e = live[inst]
	if not e then return end
	e.stopTill, e.jolt = os.clock() + seconds, push
end
function ActorRenderer.rigOf(inst) return live[inst] and live[inst].rig end
local function playerAdded(p)
	local function char(c)
		local root = c:WaitForChild("HumanoidRootPart", 10)
		if not root then return end
		if p == Players.LocalPlayer then return end -- first person: Viewmodel draws the hands
		add(c, function() return root.Parent and root.CFrame * CFrame.new(0, -3, 0) end, p)
		c.AncestryChanged:Connect(function(_, par) if not par then remove(c) end end)
	end
	if p.Character then task.spawn(char, p.Character) end
	p.CharacterAdded:Connect(char)
end
function ActorRenderer.init()
	folder = Instance.new("Folder")
	folder.Name = "ActorVisuals"
	folder.Parent = workspace
end
function ActorRenderer.start()
	BeastRig.start()
	FaceLight.start()
	Speed.start()
	task.spawn(function()
		meshes = RS:WaitForChild("Meshes", 30)
		local t = os.clock()
		while meshes and not meshes:GetAttribute("Ready") and os.clock() - t < 25 do task.wait(0.1) end
		local function a(inst) task.defer(add, inst, function() return inst.CFrame end, inst) end
		CollectionService:GetInstanceAddedSignal("Actor"):Connect(a)
		CollectionService:GetInstanceRemovedSignal("Actor"):Connect(remove)
		for _, i in CollectionService:GetTagged("Actor") do a(i) end
		Players.PlayerAdded:Connect(playerAdded)
		for _, p in Players:GetPlayers() do playerAdded(p) end
	end)
	local nextLook = 0
	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		if now < nextLook then return end
		nextLook = now + 0.15
		local hands = {}
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local d = ClientState.data.players and ClientState.data.players[tostring(p.UserId)]
			if r then table.insert(hands, { eyes = r.Position + Vector3.new(0, 1.7, 0), hand = r.CFrame * Vector3.new(0.7, 0.3, -1.6), wand = d ~= nil and d.wandId ~= nil }) end
		end
		Gaze.think(live, hands, now)
	end)
	RunService:BindToRenderStep("Actors", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local cam = workspace.CurrentCamera
		local cpos = cam.CFrame.Position
		local now = workspace:GetServerTimeNow()
		for inst, e in live do
			local root = e.getRoot()
			if not root then continue end
			local dist = (root.Position - cpos).Magnitude
			-- whom you do not see moves eight times slower; whom you see from afar, every second picture (each in his own turn). Time is saved up for him, so he never walks slower
			local seen = dist < 9 or cam.CFrame.LookVector:Dot((root.Position - cpos).Unit) > 0.3
			local every = if not seen then 8 elseif dist > 24 then 2 else 1
			e.skip = (e.skip or math.random(0, 7)) + 1
			e.saved = (e.saved or 0) + dt
			if every > 1 and e.skip % every ~= 0 and e.cf and dist < 400 then continue end
			local dt = e.saved
			e.saved = 0
			if e.rig.detail then
				if e.rig.range and e.rig:range(dist) then e.tinted = nil end -- near or far body (front)
				local now_ = Speed.now
				local fine = dist < now_.fine + (if e.fine then 2 else 0)
				local shade = dist < now_.folk + (if e.shade then 2 else 0)
				local near = dist < 12 + (if e.near then 2 else 0) and Speed.level < 3
				e.fine, e.shade, e.near = fine, shade, near
				e.rig:detail(near, fine, shade)
			end
			local cf = e.cf
			if not cf or (cf.Position - root.Position).Magnitude > 25 then cf = root end
			-- the server moves people in small jerks; a weight on a spring makes a smooth way of them
			if e.cf and e.cf ~= cf then e.sv = nil end
			local d1, w1 = math.min(dt, 0.1), 11
			local v0, off = e.sv or Vector3.zero, cf.Position - root.Position
			local k1 = math.exp(-w1 * d1)
			local b1 = v0 + off * w1
			local at = root.Position + (off + b1 * d1) * k1
			local vel = (v0 - b1 * w1 * d1) * k1
			e.sv = vel
			cf = cf.Rotation:Lerp(root.Rotation, 1 - math.exp(-dt * 9)) + at
			e.cf = cf
			local s = e.s
			s.speed = (s.speed or 0) + ((vel * Vector3.new(1, 0, 1)).Magnitude - (s.speed or 0)) * math.min(1, dt * 25)
			if e.stopTill then -- a blow lands: the body stops for a hair, knocked back, and comes on again (client/Combat)
				local left = e.stopTill - os.clock()
				if left > 0 then
					e.rig:apply(cf * (e.rig.mem.rootOffset or CFrame.identity) + e.jolt)
					continue
				end
				e.stopTill = nil
			end
			if e.jolt then
				e.jolt *= math.exp(-dt * 13)
				if e.jolt.Magnitude < 0.01 then e.jolt = nil else cf += e.jolt end
			end
			s.anim = e.attrs:GetAttribute("Anim") or "idle"
			if e.states then s.anim = e.states[s.anim] or s.anim end
			s.animT = math.max(0, now - (e.attrs:GetAttribute("AnimT0") or now))
			s.lookAt = e.attrs:GetAttribute("LookAt")
			s.aim = e.attrs:GetAttribute("Aim")
			if e.rig.person then
				s.lookAt = e.attrs:GetAttribute("Turning") or Gaze.look(e, now, s.lookAt) -- who turns looks there first (shared/Actor.turn)
				local start = Gaze.start(e, now)
				if start and (s.anim == "idle" or Gaze.OVER[s.anim]) then s.anim, s.animT = "startle", start end
			end
			s.mood = e.attrs:GetAttribute("Mood")
			if e.attrs:IsA("Player") then
				local c, anim, t, look = HallPose.of(e, cf, now, dt)
				cf = c
				if anim and (s.anim == "idle" or anim ~= "casepeer") then s.anim, s.animT, s.lookAt, s.speed = anim, t, look, 0 end
			end
			s.root = cf
			if e.anim then
				local ok, err = pcall(e.anim, e.rig, s, now, dt)
				if not ok and not e.warned then
					e.warned = true
					warn("[Anim] " .. e.rig.name .. ": " .. tostring(err))
				end
			end
			e.rig:apply(cf * (e.rig.mem.rootOffset or CFrame.identity))
			if e.rig.person and dist < 30 then FaceLight.update(e, cf, now) end
			local hit = e.rig.mem.clapped
			if hit ~= e.clapped then
				e.clapped = hit
				if hit and ActorRenderer.heard then ActorRenderer.heard(e.rig:boneCF("HandR"), e.s and e.s.seed or 0, hit) end
			end
			local grip = e.held and e.rig:boneCF("GripR")
			if grip and e.held.name == "broom" then grip = Broom.cf(grip, e.rig:boneCF("GripL"), cf, e.anim == "sweep" or e.s.anim == "sweep") end -- both hands on it (characters, 2 Jan)
			if grip then e.held:apply(grip) end
		end
	end)
end
return ActorRenderer
