--!nonstrict
-- Client half of the night missions. Owner: missions.
-- When the server says "begin" {id}, src/client/Missions/<id>.luau is started; when it says "over" everything that part made is taken away again.
-- A mission part is a module that returns  function(C) … end  and may only use C (so that it is cleaned up):
--   C.id  C.folder (local parts)  C.late (joined halfway)  C.Draw (Missions/_draw)  C.Ui (Missions/_ui: C:ui(name, opts) → widget)
--   C:on(cueKind, fn(data))            hear M:cue / M:cueTo / M:keep from the server
--   C:send(kind, payload)              → M:on(kind, fn(player, payload)) on the server
--   C:frame(fn(dt, t)) → stop()        every frame after the camera;   C:every(seconds, fn)   C:after(seconds, fn)
--   C:grab({"Cast","Ward",…}, fn(action, down, heldSeconds)) → release()     the buttons are yours; wand casting is off meanwhile
--   C:me() → HumanoidRootPart?  C:eye() → pos, dir  C:now() server time  C:aimingAt(pos) → cosine  C:prompting()
--   C:rig(actorPart) → Rig?  C:drive(actorPart, fn(t) → CFrame?) moves an actor exactly by formula instead of following the server  C:turnGroup(name) → {set(cf), home}
--   C.uid my UserId   C.small a phone: fewer loose bits   C:tip() → where the wand's tip seems to be
--   C:hold(prop | nil) puts a thing in the player's hand, nil gives the wand back   C:gesture(viewmodelAction, speed?) → seconds until it lands   C:easy() → bool "steady hands" setting
--   C:part(props) C:keep(instance|connection|function) C:sound(name, where, o) C:fx(name, where, params) C:shake(amount, time) C:rumble(low, high, time) C:hint(action, text) / C:hint(nil)
-- Also here for everyone: cues push {v,time} slow {k,time} warp {look} shake {k,time} look {at,time}, and the 10 Hz view report ("look" {d,f}) the server judges by.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Draw = require("./Missions/_draw")
local me = Players.LocalPlayer
local MissionClient = {}
local function sib(name) -- a sibling module that may be missing while others are still building
	local s = script.Parent:FindFirstChild(name)
	if not s then return nil end
	local ok, m = pcall(require, s)
	if not ok then warn("[MissionClient] " .. name .. ": " .. tostring(m)) end
	return ok and type(m) == "table" and m or nil
end
local Camera, Controls, Audio, FX, Combat, Renderer, Ui, Viewmodel, Settings, ClientState
local C = {}
C.__index = C
C.Draw = Draw
local live = nil
local function root()
	local c = me.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
MissionClient.root = root

function C:on(kind, fn)
	self._on[kind] = self._on[kind] or {}
	table.insert(self._on[kind], fn)
end
function C:send(kind, payload) Net.send("MissionInput", kind, payload or {}) end
function C:keep(x)
	table.insert(self._keep, x)
	return x
end
function C:frame(fn)
	local k = {}
	self._frames[k] = fn
	return function() self._frames[k] = nil end
end
function C:after(s, fn)
	self:keep(task.delay(s, function() if not self.over then fn() end end))
end
function C:every(s, fn)
	self:keep(task.spawn(function()
		while not self.over do
			if fn() == false then return end
			task.wait(s)
		end
	end))
end
function C:me() return root() end
function C:now() return workspace:GetServerTimeNow() end
function C:eye()
	if Camera and Camera.ray then return Camera.ray() end
	local cf = workspace.CurrentCamera.CFrame
	return cf.Position, cf.LookVector
end
function C:aimingAt(pos)
	local o, d = self:eye()
	local v = pos - o
	return if v.Magnitude < 0.1 then 1 else v.Unit:Dot(d)
end
function C:part(props)
	local p = Instance.new(props.class or "Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	for k, v in props do if k ~= "class" then p[k] = v end end
	p.Parent = props.Parent or self.folder
	return p
end
function C:rig(part) return Renderer and part and Renderer.rigOf(part) end
function C:drive(part, fn)
	self:keep(task.spawn(function()
		for _ = 1, 100 do
			local e = Renderer and Renderer.live[part]
			if e then
				local old = e.getRoot
				e.getRoot = function() return fn(workspace:GetServerTimeNow()) or old() end
				self:keep(function() e.getRoot = old end)
				return
			end
			task.wait(0.05)
		end
	end))
end
-- a map group moved by formula. The parts are only moved here: the server sets the final place itself
function C:turnGroup(name)
	local map = workspace:FindFirstChild(self.area or "") or workspace
	local g = map:FindFirstChild(name, true)
	if not g then return nil end
	local parts, rel, out = {}, {}, {}
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(rel, p.CFrame)
		end
	end
	return { model = g, n = #parts, set = function(m) -- m = world transform applied to the home pose
		for i, r in rel do out[i] = m * r end
		workspace:BulkMoveTo(parts, out, Enum.BulkMoveMode.FireCFrameChanged)
	end }
end
function C:sound(name, where, o) if Audio and Audio.play then return Audio.play(name, where, o) end return nil end
function C:fx(name, where, params) if FX and FX.play then FX.play(name, where, params) end end
function C:shake(k, t) if Camera and Camera.shake then Camera.shake(k, t) end end
function C:rumble(a, b, t) if Controls and Controls.rumble then Controls.rumble(a, b, t) end end
function C:hold(name)
	if not Viewmodel or self._prop == name then return end
	self._prop = name
	if name then Viewmodel.hold(name) else
		local d = ClientState and ClientState.data
		local i = d and (d.players or {})[tostring(me.UserId)]
		Viewmodel.stop()
		Viewmodel.holdWand(i and i.wandId and not me:GetAttribute("NoWand") and d.wands[i.wandId] or nil)
	end
end
function C:gesture(name, speed) return if Viewmodel then Viewmodel.play(name, { speed = speed or 1 }) else 0.2 end
function C:tip() return if Viewmodel and Viewmodel.tip then Viewmodel.tip() else nil end
function C:easy() return Settings ~= nil and Settings.get("craftAssist") == true end
function C:ui(kind, o)
	if not Ui then return nil end
	local w = Ui[kind](o or {})
	self:keep(function() w.destroy() end)
	return w
end
function C:hint(action, text)
	if self._hint then
		self._hint.destroy()
		self._hint = nil
	end
	if action and Ui then self._hint = Ui.hint({ action = action, text = text }) end
end
function C:grab(actions, fn)
	local g = { actions = {}, fn = fn }
	for _, a in actions do g.actions[a] = true end
	table.insert(self._grabs, g)
	if Combat and Combat.suspend then Combat.suspend(true, "mission") end
	if Controls and Controls.setButtons then
		local l = table.clone(actions)
		table.insert(l, "Pause")
		Controls.setButtons(l)
	end
	return function()
		local i = table.find(self._grabs, g)
		if not i then return end
		table.remove(self._grabs, i)
		if #self._grabs == 0 then
			if Combat and Combat.suspend then Combat.suspend(false, "mission") end
			if Controls and Controls.setButtons then Controls.setButtons(nil) end
		end
	end
end
function C:destroy()
	if self.over then return end
	self.over = true
	for _, g in table.clone(self._grabs) do g.fn = function() end end
	table.clear(self._grabs)
	if Combat and Combat.suspend then Combat.suspend(false, "mission") end
	if Controls and Controls.setButtons then Controls.setButtons(nil) end
	self:hint(nil)
	if self._prop then self:hold(nil) end
	for i = #self._keep, 1, -1 do
		local x = self._keep[i]
		local ty = typeof(x)
		pcall(function()
			if ty == "function" then x()
			elseif ty == "thread" then if x ~= coroutine.running() and coroutine.status(x) ~= "dead" then task.cancel(x) end
			elseif ty == "RBXScriptConnection" then x:Disconnect()
			elseif ty == "Instance" then x:Destroy()
			elseif type(x) == "table" and x.Disconnect then x:Disconnect()
			elseif type(x) == "table" and x.destroy then x.destroy() end
		end)
	end
	self.folder:Destroy()
end
local function begin(d)
	if live then live:destroy() end
	local c = setmetatable({ id = d.id, late = d.late, area = d.area, _on = {}, _frames = {}, _keep = {}, _grabs = {}, folder = Instance.new("Folder"), uid = me.UserId, small = Controls ~= nil and Controls.device == "touch" }, C)
	c.folder.Name = "Mission_" .. d.id
	c.folder.Parent = workspace
	c.Ui = Ui
	live = c
	MissionClient.live = c
	local folder = script.Parent:FindFirstChild("Missions")
	local m = folder and folder:FindFirstChild(d.id)
	local far = folder and folder:FindFirstChild("_far") -- what is small and far off in the mist is not drawn
	if far then
		local ok, err = pcall(function() require(far).start(c) end)
		if not ok then warn("[Mission] far: " .. tostring(err)) end
	end
	if m then
		local ok, fn = pcall(require, m)
		if ok and type(fn) == "table" then fn = fn.start end
		if ok and type(fn) == "function" then
			local ok2, err = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback() end, c)
			if not ok2 then warn(`[Mission {d.id}] client: {err}`) end
		else warn(`[Mission {d.id}] client part: {fn}`) end
	end
end
-- ── things every mission may ask of a client ──
local slow = 0
local common = {}
function common.push(d)
	local r, t = root(), 0
	if not r or typeof(d.v) ~= "Vector3" then return end
	local c
	c = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if t > (d.time or 0.25) or not r.Parent or r.Anchored then
			c:Disconnect()
			return
		end
		local k = 1 - t / (d.time or 0.25)
		r.AssemblyLinearVelocity = d.v * Vector3.new(1, 0, 1) * k + Vector3.new(0, if t < 0.06 then math.max(d.v.Y, r.AssemblyLinearVelocity.Y) else r.AssemblyLinearVelocity.Y, 0)
	end)
	if Camera and Camera.kick then Camera.kick(-2, 0, 2.5) end
end
function common.slow(d)
	slow += 1
	local mine = slow
	if Controls and Controls.speed then
		Controls.speed("mission", d.k or 0.5)
		task.delay(d.time or 1, function() if slow == mine then Controls.speed("mission", nil) end end)
	end
end
function common.warp(d) if d.look and Camera and Camera.face then task.delay(0.05, Camera.face, d.look) end end
function common.grade(d) -- not one of the mission's own things: it stays a moment when the night is over
	if not Ui then return end
	local w = Ui.medal(d)
	task.delay(w.land, function()
		if Audio and Audio.play then Audio.play(if d.grade == "bronze" then "coin" else "levelup", nil, { pitch = if d.grade == "gold" then 1.12 else 0.95 }) end
		if Controls and Controls.rumble then Controls.rumble(0.7, 0.5, 0.18) end
	end)
end
function common.haul(d) -- home again: what came along
	if not Ui or not Ui.haul then return end
	local Items, list = require(game:GetService("ReplicatedStorage").Shared.Items), {}
	for _, q in d.list or {} do if Items.materials[q.id] then table.insert(list, { m = Items.materials[q.id], n = q.n }) end end
	if #list > 0 then task.delay(math.clamp((Ui.busy or 0) - os.clock() + 0.3, 0, 8), function() Ui.haul({ list = list, first = d.first, half = d.half, good = d.good }) end) end
end
local redCC = nil
function common.redmoon() -- the light itself goes red, and stays so till you are home
	if redCC then return end
	redCC = Instance.new("ColorCorrectionEffect")
	redCC.Name, redCC.TintColor, redCC.Contrast, redCC.Saturation = "RedMoon", Color3.new(1, 0.70, 0.62), 0.1, 0.12
	redCC.Parent = game:GetService("Lighting")
	if live then
		live:keep(function()
			if redCC then redCC:Destroy() end
			redCC = nil
		end)
	end
	if Audio and Audio.play then Audio.play("hushed_reveal", nil, { pitch = 0.6, vol = 0.8 }) end
	if Controls and Controls.rumble then Controls.rumble(0.6, 0.2, 0.8) end
end
function common.again()
	if Camera and Camera.shake then Camera.shake(0.4, 0.4) end
	if Audio and Audio.play then Audio.play("ward_ready", nil, { pitch = 0.8 }) end
	if live then
		live:hint("Dodge", "Up again!")
		local c = live
		c:after(1.6, function() c:hint(nil) end)
	end
end
function common.shake(d) if Camera and Camera.shake then Camera.shake(d.k or 0.3, d.time or 0.6) end end
function common.look(d) if Camera and Camera.lookAt then Camera.lookAt(d.at, d.time or 0.7) end end
local function onCue(kind, data)
	data = data or {}
	if kind == "begin" then
		local ok, err = pcall(begin, data)
		if not ok then warn("[MissionClient] " .. tostring(err)) end
		return
	elseif kind == "over" then
		if live then live:destroy() end
		live, MissionClient.live = nil, nil
		if Controls and Controls.speed then Controls.speed("mission", nil) end
		return
	end
	if common[kind] then common[kind](data) end
	if live then
		for _, fn in live._on[kind] or {} do
			local ok, err = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback() end, data)
			if not ok then warn(`[Mission {live.id}] cue {kind}: {err}`) end
		end
	end
end
function MissionClient.init()
	Camera, Controls, Audio, FX, Combat, Renderer = sib("Camera"), sib("Controls"), sib("Audio"), sib("FX"), sib("Combat"), sib("ActorRenderer")
	Viewmodel, Settings, ClientState = sib("Viewmodel"), sib("Settings"), sib("ClientState")
	local ok, u = pcall(function() return require("./Missions/_ui") end)
	if ok then Ui = u else warn("[MissionClient] _ui: " .. tostring(u)) end
	Net.on("MissionCue", onCue)
end
function MissionClient.start()
	if Controls then
		local function pass(down)
			return function(action, held)
				if not live then return end
				local g = live._grabs[#live._grabs]
				if g and g.actions[action] and Controls.context == "play" then g.fn(action, down, held or 0) end
			end
		end
		Controls.pressed:Connect(pass(true))
		Controls.released:Connect(pass(false))
	end
	RunService:BindToRenderStep("Missions", Enum.RenderPriority.Camera.Value + 6, function(dt)
		local c = live
		if not c then return end
		local t = workspace:GetServerTimeNow()
		for _, fn in table.clone(c._frames) do
			if c.over then return end
			local ok, err = pcall(fn, dt, t)
			if not ok and c.warned ~= err then
				c.warned = err
				warn(`[Mission {c.id}] frame: {err}`)
			end
		end
	end)
	task.spawn(function() -- what I am looking at, ten times a second, only while it matters
		while true do
			task.wait(0.1)
			if live or (Combat and Combat.active) then
				local _, d = C:eye()
				local cam = workspace.CurrentCamera
				local wide = math.max(0.5, cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y))
				Net.send("MissionInput", "look", { d = d, f = math.deg(2 * math.atan(math.tan(math.rad(cam.FieldOfView) / 2) * wide)) }) -- horizontal angle of view
			end
		end
	end)
end
return MissionClient
