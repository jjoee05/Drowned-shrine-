--!strict
-- One input map for pad, keyboard + mouse and touch, and the player's own legs. Owner: controls.
--   Controls.pressed:Connect(fn(action)) · Controls.released:Connect(fn(action, heldSeconds)) · Controls.isDown(action) → bool · Controls.held(action) → seconds
--   Controls.value(action) → 0..1 (how far a trigger is pulled; 1 for keys and touch)     Controls.axis("Move" | "Look") → Vector2 (x right, y up/forward, -1..1; Look is per device and raw in ui/craft)
--   Controls.device ("gamepad" | "keyboard" | "touch") · Controls.deviceChanged:Connect(fn(device)) · Controls.glyph(action) → short text or nil on touch (draw it with Theme.glyph)
--   Controls.setContext("play" | "ui" | "craft" | "cutscene")   what the buttons mean now; everything held is released on a change
--       play: Cast Ward Dodge Interact Jump Journal Map Sprint Next Pause Flick Inspect, moving and looking      ui: Confirm Back Next Prev Alt Extra Journal Pause
--       craft: Cast Ward Interact Confirm Back Next Prev Alt Extra Pause + both axes (on touch a finger anywhere = Cast)      cutscene: Confirm Back
--   Controls.freeze(on, key?)      stop walking (not looking) for a reason of your own           Controls.speed(key, factor or nil)  carry something heavy: 0.6
--   Controls.setButtons(list or nil)  touch buttons to show in play (nil = the usual set for the phase)
--   Controls.rumble(low, high, seconds) · Controls.setAssist(fn or nil)  fn() → 0..1, slows the stick when the aim is near something (1 = most)
--   Controls.motion = {speed, sprinting, grounded, velocity, floor}      Controls.jumped / landed(speed) / stepped(kind) signals
-- Interact also triggers ProximityPrompts by itself (the engine does that): Controls.pressed("Interact") only fires when no prompt used the button.
-- The server may slow or root a player with the attribute SpeedMul (number) on the Player.
-- The pad's Menu button and Escape belong to Roblox and can not be taken: Pause is also on the pad's View button and on P.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Signal = require(Shared.Signal)
local Camera = require("./Camera")
local ClientState = require("./ClientState")
local Settings = require("./Settings")
local Gait = require("./Feel/Gait")
local Haptics = require("./Feel/Haptics")
local Maths = require("./Feel/Maths")
local Me = require("./Feel/Me")
local Steps = require("./Feel/Steps")
local Touch = require("./Feel/Touch") :: any
local Theme = require("./UI/Theme") :: any
local K = Enum.KeyCode
local player = Players.LocalPlayer :: Player

local Controls = {}
Controls.pressed = Signal.new()
Controls.released = Signal.new()
Controls.deviceChanged = Signal.new()
Controls.jumped = Signal.new()
Controls.landed = Signal.new()
Controls.stepped = Signal.new()
Controls.device = "keyboard"
Controls.context = "play"
Controls.motion = { speed = 0, sprinting = false, grounded = true, velocity = Vector3.zero, floor = "stone" }

-- ── the map ─────────────────────────────────────────────────────────────────────────────────────────────────
type Bind = { pad: { Enum.KeyCode }, keys: { any } }
local MB = Enum.UserInputType
local function every(pad: { Enum.KeyCode }, keys: { any }): Bind return { pad = pad, keys = keys } end
local MAP: { [string]: { [string]: Bind } } = {
	play = {
		Cast = every({ K.ButtonR2 }, { MB.MouseButton1 }), Ward = every({ K.ButtonL2 }, { MB.MouseButton2 }), Dodge = every({ K.ButtonB }, { K.Q, K.LeftAlt }),
		Interact = every({ K.ButtonX }, { K.E }), Jump = every({ K.ButtonA }, { K.Space }), Journal = every({ K.ButtonY }, { K.J, K.Tab }),
		Sprint = every({ K.ButtonL1, K.ButtonL3 }, { K.LeftShift }), Next = every({ K.ButtonR1 }, { K.R }), Pause = every({ K.ButtonStart, K.ButtonSelect }, { K.P }),
		Map = every({ K.DPadUp }, { K.M }), Flick = every({ K.DPadRight }, { K.G }), Inspect = every({ K.ButtonR3 }, { K.V }), Greet = every({ K.DPadDown }, { K.T }), -- your wand: a trick, and up to the eye (client/Viewmodel)
	},
	ui = {
		Confirm = every({ K.ButtonA }, { K.Return, K.KeypadEnter, K.Space }), Back = every({ K.ButtonB }, { K.Q, K.Backspace }), Next = every({ K.ButtonR1 }, { K.E }), Prev = every({ K.ButtonL1 }, { K.Z }),
		Alt = every({ K.ButtonX }, { K.F }), Extra = every({ K.ButtonY }, { K.R }), Map = every({}, { K.M }), Journal = every({}, { K.J, K.Tab }), Pause = every({ K.ButtonStart, K.ButtonSelect }, { K.P }),
	},
	craft = {
		Cast = every({ K.ButtonR2 }, { MB.MouseButton1 }), Ward = every({ K.ButtonL2 }, { MB.MouseButton2 }), Interact = every({ K.ButtonX }, { K.E }),
		Confirm = every({ K.ButtonA }, { K.Space, K.Return }), Back = every({ K.ButtonB }, { K.Q, K.Backspace }), Next = every({ K.ButtonR1 }, { K.E }), Prev = every({ K.ButtonL1 }, { K.Z }),
		Alt = every({ K.ButtonX }, { K.F }), Extra = every({ K.ButtonY }, { K.R }), Pause = every({ K.ButtonStart, K.ButtonSelect }, { K.P }),
	},
	cutscene = { Confirm = every({ K.ButtonA }, { K.Space, K.Return, MB.MouseButton1 }), Back = every({ K.ButtonB }, { K.Q, K.Backspace }) },
}
local lookup: { [string]: { [any]: { string } } } = {}
for ctx, actions in MAP do
	local t: { [any]: { string } } = {}
	for action, b in actions do
		for _, list in { b.pad :: { any }, b.keys } do
			for _, code in list do
				t[code] = t[code] or {}
				table.insert(t[code], action)
			end
		end
	end
	lookup[ctx] = t
end
local down: { [string]: { t: number, by: any } } = {}
local trigger: { [Enum.KeyCode]: number } = { [K.ButtonR2] = 0, [K.ButtonL2] = 0 }
local triggerDown: { [Enum.KeyCode]: boolean } = {}
local stickL, stickR = Vector2.zero, Vector2.zero
local frozen: { [string]: boolean } = {}
local speeds: { [string]: number } = {}
local assist: (() -> number)? = nil
local customButtons: { string }? = nil

local function press(action: string, by: any)
	if down[action] or not MAP[Controls.context][action] then return end
	down[action] = { t = os.clock(), by = by }
	Controls.pressed:Fire(action)
end
local function release(action: string, by: any)
	local d = down[action]
	if not d or (by ~= nil and d.by ~= by) then return end
	down[action] = nil
	Controls.released:Fire(action, os.clock() - d.t)
end
local function releaseAll()
	for action in table.clone(down) do release(action, nil) end
	table.clear(triggerDown)
end
function Controls.isDown(action: string): boolean return down[action] ~= nil end
function Controls.held(action: string): number
	local d = down[action]
	return if d then os.clock() - d.t else 0
end
function Controls.value(action: string): number
	local d = down[action]
	if not d then return 0 end
	return if trigger[d.by] then trigger[d.by] else 1
end
function Controls.glyph(action: string): string? return Theme.glyphText(action, Controls.device) end
function Controls.rumble(low: number, high: number, seconds: number) Haptics.pulse(low, high, seconds) end
function Controls.setAssist(fn: (() -> number)?) assist = fn end
function Controls.freeze(on: boolean, key: string?) frozen[key or "freeze"] = if on then true else nil :: any end
function Controls.speed(key: string, factor: number?) speeds[key] = factor :: any end

-- ── which device ────────────────────────────────────────────────────────────────────────────────────────────
local function setDevice(d: string, inputType: Enum.UserInputType?)
	Haptics.use(d, inputType)
	if d == Controls.device then return end
	Controls.device = d
	Controls.deviceChanged:Fire(d)
end
local function deviceOf(t: Enum.UserInputType): string?
	if t == MB.Touch then return "touch" end
	if string.match(t.Name, "^Gamepad") then return "gamepad" end
	if t == MB.Keyboard or t == MB.MouseButton1 or t == MB.MouseButton2 or t == MB.MouseWheel then return "keyboard" end
	return nil
end

-- ── buttons ─────────────────────────────────────────────────────────────────────────────────────────────────
local function code(input: InputObject): (any, boolean)
	if input.UserInputType == MB.Keyboard then return input.KeyCode, false end
	if string.match(input.UserInputType.Name, "^Gamepad") then return input.KeyCode, true end
	return input.UserInputType, false
end
local function fire(c: any, on: boolean)
	for _, action in lookup[Controls.context][c] or {} do
		if on then
			-- the selected button answers A by itself (Activated): do not answer twice
			if action == "Confirm" and c == K.ButtonA and GuiService.SelectedObject then continue end
			press(action, c)
		end
	end
	if not on then
		for action, d in table.clone(down) do if d.by == c then release(action, c) end end
	end
end
local function pull(c: Enum.KeyCode, z: number)
	trigger[c] = z
	if not triggerDown[c] and z > 0.32 then
		triggerDown[c] = true
		fire(c, true)
	elseif triggerDown[c] and z < 0.22 then
		triggerDown[c] = nil :: any
		fire(c, false)
	end
end
local plain: { [Enum.KeyCode]: boolean } = {} -- a trigger that only says on and off
local function began(input: InputObject, processed: boolean)
	local dev = deviceOf(input.UserInputType)
	if dev then setDevice(dev, input.UserInputType) end
	local c, pad = code(input)
	if pad then
		if processed and Controls.context == "play" then return end -- a prompt took it, or a menu is open
		if trigger[c] then
			local z = input.Position.Z
			plain[c] = true -- until it reports a second value
			pull(c, z)
			if not triggerDown[c] then -- pads with plain on/off triggers never report a second value
				task.delay(0.07, function()
					if trigger[c] == z and not triggerDown[c] and UserInputService:IsGamepadButtonDown(input.UserInputType, c) then pull(c, 1) end
				end)
			end
			return
		end
	elseif processed or input.UserInputType == MB.Touch then
		return
	end
	fire(c, true)
end
local function changed(input: InputObject, processed: boolean)
	if input.KeyCode == K.Thumbstick1 then
		stickL = Vector2.new(input.Position.X, input.Position.Y)
		if stickL.Magnitude > 0.3 then setDevice("gamepad", input.UserInputType) end
	elseif input.KeyCode == K.Thumbstick2 then
		stickR = Vector2.new(input.Position.X, input.Position.Y)
		if stickR.Magnitude > 0.3 then setDevice("gamepad", input.UserInputType) end
	elseif trigger[input.KeyCode] then
		plain[input.KeyCode] = nil :: any
		pull(input.KeyCode, input.Position.Z)
	elseif input.UserInputType == MB.MouseMovement then
		if input.Delta.Magnitude > 4 and UserInputService.MouseEnabled then setDevice("keyboard", input.UserInputType) end
	elseif input.UserInputType == MB.MouseWheel and not processed and Controls.context == "play" and math.abs(input.Position.Z) > 0 then
		press("Next", MB.MouseWheel)
		release("Next", MB.MouseWheel)
	end
end
local function ended(input: InputObject)
	local c, pad = code(input)
	if pad and trigger[c] then
		if plain[c] and not triggerDown[c] then pull(c, 1) end -- on and off again inside the seven hundredths: a quick tap, and it was lost
		plain[c] = nil :: any
		pull(c, 0)
	else fire(c, false) end
end
local function letGo()
	stickL, stickR = Vector2.zero, Vector2.zero
	for c in trigger do trigger[c] = 0 end
	releaseAll()
end

-- ── axes ────────────────────────────────────────────────────────────────────────────────────────────────────
local function keys(): Vector2
	if UserInputService:GetFocusedTextBox() then return Vector2.zero end
	local function on(a: Enum.KeyCode, b: Enum.KeyCode): number return if UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b) then 1 else 0 end
	local v = Vector2.new(on(K.D, K.Right) - on(K.A, K.Left), on(K.W, K.Up) - on(K.S, K.Down))
	return if v.Magnitude > 1 then v.Unit else v
end
local function moveAxis(): Vector2
	if Controls.device == "touch" then return Touch.move end
	if Controls.device == "gamepad" then
		local s = if Settings.get("stickSwap") then stickR else stickL
		local x, y = Maths.stick(s.X, s.Y, 0.17, 0.93, 1.25)
		return Vector2.new(x, y)
	end
	return keys()
end
local function lookStick(): Vector2 return if Settings.get("stickSwap") then stickL else stickR end
function Controls.axis(name: string): Vector2
	if name == "Move" then return moveAxis() end
	if Controls.device == "gamepad" then
		local s = lookStick()
		local x, y = Maths.stick(s.X, s.Y, 0.14, 0.96, 1.4)
		return Vector2.new(x, y)
	end
	local d = UserInputService:GetMouseDelta() / 24
	return Vector2.new(math.clamp(d.X, -1, 1), math.clamp(-d.Y, -1, 1))
end

-- ── looking ─────────────────────────────────────────────────────────────────────────────────────────────────
local smoothLook = Vector2.zero
local boost = 0
Controls.grab = nil :: any -- fn(yaw, pitch): takes the look while something is held to the eye
local function turnView(yaw: number, pitch: number) if Controls.grab then Controls.grab(yaw, pitch) else Camera.turn(yaw, pitch) end end
local function lookStep(dt: number)
	if Controls.context ~= "play" then
		smoothLook = Vector2.zero
		if Controls.device == "touch" then Touch.takeLook(dt) end
		return
	end
	local flip = if Settings.get("invertY") then -1 else 1
	-- mouse: the hand is the filter, so nothing is smoothed. Locked mice only.
	local m = UserInputService:GetMouseDelta()
	if m.Magnitude > 0 and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter and Controls.device == "keyboard" then
		local k = 0.0042 * Settings.get("mouseSens")
		turnView(-m.X * k, -m.Y * k * flip)
	end
	if Controls.device == "touch" then
		local charging = down.Cast and Controls.held("Cast") > 0.3
		local x, y = Touch.takeLook(dt, charging)
		local k = 3.3 * Settings.get("touchSens") -- a drag of one screen height turns a little more than half round
		if charging then k *= 0.75 end -- steadier while aiming a charge, as on the stick
		if assist then
			local ok, a = pcall(assist)
			if ok and type(a) == "number" then k *= 1 - 0.3 * Maths.clamp01(a) end -- and near something to hit
		end
		turnView(-x * k, -y * k * 0.8 * flip)
		return
	end
	-- stick: dead zone, curve, a light filter against jitter, and a boost for turning round
	local raw = lookStick()
	local x, y = Maths.stick(raw.X, raw.Y, 0.14, 0.96, 1.9)
	boost = Maths.turnBoost(boost, math.abs(raw.X), dt)
	local want = Vector2.new(x, y)
	smoothLook = smoothLook:Lerp(want, Maths.damp(if want.Magnitude < smoothLook.Magnitude then 42 else 26, dt)) -- lets go faster than it takes hold
	if smoothLook.Magnitude < 1e-3 then return end
	local slow = 1
	if down.Cast and Controls.held("Cast") > 0.3 then slow = 0.55 elseif down.Ward then slow = 0.72 end -- steadier while aiming a charge
	if assist then
		local ok, a = pcall(assist)
		if ok and type(a) == "number" then slow *= 1 - 0.5 * Maths.clamp01(a) end
	end
	local s = Settings.get("padSens") * slow * dt
	turnView(-smoothLook.X * math.rad(158 + 120 * Maths.smooth(boost)) * s, smoothLook.Y * math.rad(104) * s * flip)
end

-- ── walking ─────────────────────────────────────────────────────────────────────────────────────────────────
local TOP = Gait.SPRINT * 1.12
local body = Gait.body()
local hum: Humanoid?, root: BasePart?, turn: AlignOrientation? = nil, nil, nil
local sprintOn = false
local sprintIdle = 0
local jumpWanted = 0
local wasGrounded, fallSpeed, airTime = true, 0, 0
local dodgeT, dodgeDir, lastDodge = 0, Vector3.zero, 0
local lastPos: Vector3? = nil
local STEP_AHEAD = 0.35

local function mayWalk(): boolean
	return Controls.context == "play" and Camera.mode == "play" and not Camera.uiMode and next(frozen) == nil and not Me.down() and not GuiService.MenuIsOpen
end
local function walk(dt: number)
	local h, r = hum, root
	if not h or not r or not r.Parent or h.Health <= 0 then return end
	-- a jump across the map: keep facing the way the server turned us, and forget the old momentum
	if lastPos and (r.Position - lastPos).Magnitude > 18 then
		Camera.face(r.CFrame.LookVector * Vector3.new(1, 0, 1))
		body.vx, body.vz = 0, 0
	end
	lastPos = r.Position
	local grounded = h.FloorMaterial ~= Enum.Material.Air
	local v = r.AssemblyLinearVelocity
	local ax = if mayWalk() then moveAxis() else Vector2.zero
	-- sprint: tap to keep running or hold to run; easing off the stick or turning back ends it
	if sprintOn and (ax.Y < 0.35 or ax.Magnitude < 0.5) then
		sprintIdle += dt
		if sprintIdle > 0.18 then sprintOn = false end
	else
		sprintIdle = 0
	end
	local run = (sprintOn or (Controls.device == "touch" and Touch.sprint)) and ax.Y > 0.3
	body.sprint = Gait.sprintBlend(body.sprint, run, dt)
	local mul = 1
	for _, f in speeds do mul *= f end
	local attr = player:GetAttribute("SpeedMul")
	if type(attr) == "number" then mul *= math.clamp(attr, 0, 2) end
	local mx, mz = Gait.wish(ax.X, ax.Y, body.sprint, mul)
	local sy, cy = math.sin(Camera.yaw), math.cos(Camera.yaw)
	-- forward = (-sin, -cos), right = (cos, -sin) for a yaw about +Y
	Gait.step(body, mx * cy - mz * sy, -mx * sy - mz * cy, grounded, dt)
	if dodgeT > 0 then
		dodgeT = math.max(0, dodgeT - dt)
		local k = 29 * (0.35 + 0.65 * (dodgeT / 0.24)) * math.max(mul, 0.3)
		body.vx, body.vz = dodgeDir.X * k, dodgeDir.Z * k
	end
	local vel = Vector3.new(body.vx, 0, body.vz)
	local top = math.max(TOP, vel.Magnitude)
	if math.abs(h.WalkSpeed - top) > 0.05 then h.WalkSpeed = top end
	h:Move(vel / top, false)
	-- jump, remembered for a moment so that a press just before landing still counts
	if jumpWanted > 0 then
		jumpWanted -= dt
		if grounded and mayWalk() then
			jumpWanted = 0
			h.Jump = true
			Camera.push(Vector3.new(0, -4, 0))
			Haptics.pulse(0, 0.18, 0.08)
			Steps.play(r.Position, Vector3.zero, 0.8, true, 1.12)
			Controls.jumped:Fire()
		end
	end
	if turn then turn.CFrame = CFrame.Angles(0, Camera.yaw, 0) end
	-- landing
	if grounded then
		if not wasGrounded and airTime > 0.12 then
			Camera.landed(fallSpeed)
			local hard = Maths.clamp01((fallSpeed - 14) / 50)
			Haptics.pulse(0.15 + 0.6 * hard, 0.1 + 0.3 * hard, 0.1 + 0.14 * hard)
			Steps.play(r.Position, Vector3.zero, 1 + 0.4 * hard, true, 0.82)
			local keep = 1 - 0.55 * hard -- a heavy landing costs pace
			body.vx *= keep
			body.vz *= keep
			Controls.landed:Fire(fallSpeed)
		end
		airTime, fallSpeed = 0, 0
	else
		airTime += dt
		fallSpeed = math.max(fallSpeed, -v.Y)
	end
	wasGrounded = grounded
	-- what really happened (walls, slopes), for the stride, the camera and the hands
	local real = Vector3.new(v.X, 0, v.Z)
	local speed = real.Magnitude
	if speed > vel.Magnitude + 2 then speed = vel.Magnitude + 2 end -- pushed by something else: that is not walking
	local b = Camera.body
	b.speed, b.grounded, b.run = speed, grounded, body.sprint * Maths.clamp01((speed - 8) / 5)
	b.side = real.X * cy - real.Z * sy
	b.ahead = -real.X * sy - real.Z * cy
	b.effort = math.clamp(b.effort + (if b.run > 0.6 then dt / 9 else -dt / 5), 0, 1)
	if Gait.advance(b.stride, if dodgeT > 0 then 0 else speed, grounded, dt) then
		local side = r.CFrame.RightVector * (STEP_AHEAD * b.stride.side) + r.CFrame.LookVector * STEP_AHEAD
		local floor = Steps.play(r.Position, side, Maths.lerp(0.55, 1, b.run) * math.clamp(speed / Gait.WALK, 0.45, 1), true)
		Controls.motion.floor = floor or "stone"
		Controls.stepped:Fire(floor)
		if b.run > 0.6 then Haptics.pulse(0.05, 0, 0.05) end
	end
	local mo = Controls.motion
	mo.speed, mo.sprinting, mo.grounded, mo.velocity = speed, b.run > 0.5, grounded, real
end
local function dodge()
	local r = root
	if not r or not mayWalk() or os.clock() - lastDodge < 0.75 or not wasGrounded then return end
	lastDodge = os.clock()
	local ax = moveAxis()
	local d = if ax.Magnitude > 0.25 then ax.Unit else Vector2.new(0, -1) -- no direction: hop back
	local sy, cy = math.sin(Camera.yaw), math.cos(Camera.yaw)
	dodgeDir = Vector3.new(d.X * cy - d.Y * sy, 0, -d.X * sy - d.Y * cy)
	dodgeT = 0.24
	Camera.kick(d.Y * -1.6, 0, -d.X * 3.2)
	Camera.push(Vector3.new(0, -9, 0))
	Camera.punchFov(if d.Y > 0.3 then 3 else 1.5)
	Haptics.pulse(0.35, 0.25, 0.14)
	Me.sound("dodge", nil, { vol = 0.7 })
	Me.fx("dust", r.Position - Vector3.new(0, 2.8, 0), { amount = 0.6 })
end
local function bindCharacter(c: Model)
	local h = c:WaitForChild("Humanoid", 15) :: Humanoid?
	local r = c:WaitForChild("HumanoidRootPart", 15) :: BasePart?
	if not h or not r or player.Character ~= c then return end
	h.AutoRotate = false
	h.AutoJumpEnabled = false
	h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	local a = Instance.new("Attachment")
	a.Name = "Facing"
	a.Parent = r
	local t = Instance.new("AlignOrientation")
	t.Name = "Facing"
	t.Mode = Enum.OrientationAlignmentMode.OneAttachment
	t.Attachment0 = a
	t.RigidityEnabled = false
	t.MaxTorque = math.huge
	t.Responsiveness = 100
	t.CFrame = r.CFrame.Rotation
	t.Parent = r
	hum, root, turn = h, r, t
	body.vx, body.vz, body.sprint = 0, 0, 0
	sprintOn, dodgeT, wasGrounded, airTime, fallSpeed, lastPos = false, 0, true, 0, 0, nil
	Camera.face(r.CFrame.LookVector * Vector3.new(1, 0, 1))
end

-- ── contexts and touch buttons ──────────────────────────────────────────────────────────────────────────────
local function buttons(): { string }
	if customButtons then return customButtons end
	local p = ClientState.data.phase
	local list = { "Jump", "Journal", "Map", "Pause", "Flick", "Inspect" }
	if workspace:GetAttribute("Hall") == true then list = { "Jump", "Pause", "Flick", "Inspect", "Greet" } end -- the book and the map are at home; Greet: bow, show your wand, wave, beckon (client/PeopleView)
	local turn = require(game:GetService("ReplicatedStorage").Shared.FirstDay).shows(ClientState.data) -- the first day: no book, no map, no tricks before their turn
	if not turn.book then list = if turn.tricks then { "Jump", "Pause", "Flick", "Inspect" } else { "Jump", "Pause" } end
	local duel = Players.LocalPlayer:GetAttribute("Rival") ~= nil -- in the ring of the Guild Hall the thumbs need what they need at night
	if duel then list = { "Jump", "Pause" } end
	if Controls.card and not duel and not Controls.fighting then return { "Jump", "Pause" } end -- the title of a chapter stands on the screen: nothing lies over it
	local first = ClientState.data.tut == "spell" -- four lanterns and nobody to fight: one button
	if first then list = { "Jump", "Pause" } end
	if p == "Night" or p == "Finale" or duel or Controls.fighting or first then -- by day too: the first spell, the straw man, a visitor who means it. A phone had no Cast there at all
		local me = Me.info()
		if me and me.wandId or Controls.fighting or first then -- who has sold every wand still casts, with a pad he always could
			table.insert(list, "Cast")
			if not first then table.insert(list, "Ward") end
		end
		if not first then table.insert(list, "Dodge") end
	end
	return list
end
local function refreshTouch() Touch.setButtons(buttons()) end
function Controls.buttonsNow(): { string } return buttons() end -- tests
-- cheap, every frame: panels open and close, players fall over
local function modes()
	local free = Controls.context == "play" and not Camera.uiMode and Camera.mode == "play" and not Me.down()
	local usable = Controls.device == "touch" and ClientState.data.phase ~= "Title"
	Touch.enable(if not usable then nil elseif Controls.context == "craft" then "hold" elseif free then "play" else nil)
	if ProximityPromptService.Enabled ~= free then ProximityPromptService.Enabled = free end
end
function Controls.fight(on: boolean) -- client/Combat: blows can fall now, whatever the hour
	if (Controls.fighting == true) == on then return end
	Controls.fighting = on
	refreshTouch()
end
function Controls.title(on: boolean) -- client/Hud: a chapter's title is up
	if (Controls.card == true) == on then return end
	Controls.card = on
	refreshTouch()
end
function Controls.setButtons(list: { string }?)
	customButtons = list
	refreshTouch()
end
function Controls.setContext(ctx: string)
	assert(MAP[ctx], "Controls: unknown context " .. tostring(ctx))
	if ctx == Controls.context then return end
	releaseAll()
	Controls.context = ctx
	sprintOn = false
end

-- ── start ───────────────────────────────────────────────────────────────────────────────────────────────────
local function quietDefaults()
	-- the stock scripts stay loaded (they own nothing we need) but stop reading input and drawing buttons
	GuiService.TouchControlsEnabled = false
	GuiService.AutoSelectGuiEnabled = false
	task.spawn(function()
		local scripts = player:WaitForChild("PlayerScripts", 20)
		local module = scripts and scripts:WaitForChild("PlayerModule", 20)
		if module then
			local ok, err = pcall(function() (require :: any)(module):GetControls():Disable() end)
			if not ok then warn("[Controls] stock controls: " .. tostring(err)) end
		end
	end)
	task.spawn(function()
		for _, t in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
			pcall(function() StarterGui:SetCoreGuiEnabled(t, false) end)
		end
		for _, call in { { "ResetButtonCallback", false }, { "ChatActive", false } } do -- a reset would strand the player: the server decides when to spawn
			for _ = 1, 40 do
				if pcall(function() StarterGui:SetCore(call[1] :: any, call[2]) end) then break end
				task.wait(0.25)
			end
		end
	end)
end
local function step(dt: number)
	dt = math.min(dt, 0.1)
	modes()
	lookStep(dt)
	walk(dt)
	Steps.others(Camera.cframe.Position, dt)
	Haptics.step(dt)
	local b = Camera.body
	b.down += ((if Me.down() then 1 else 0) - b.down) * Maths.damp(4, dt)
end
function Controls.init()
	local prefer = UserInputService.PreferredInput
	Controls.device = if GuiService:IsTenFootInterface() or prefer == Enum.PreferredInput.Gamepad then "gamepad" elseif prefer == Enum.PreferredInput.Touch then "touch" else "keyboard"
	Haptics.use(Controls.device)
	Haptics.init()
	quietDefaults()
end
function Controls.start()
	Touch.start({ press = function(a: string) press(a, MB.Touch) end, release = function(a: string) release(a, MB.Touch) end })
	UserInputService.InputBegan:Connect(began)
	UserInputService.InputChanged:Connect(changed)
	UserInputService.InputEnded:Connect(ended)
	UserInputService.WindowFocusReleased:Connect(letGo)
	UserInputService.GamepadDisconnected:Connect(letGo)
	GuiService.MenuOpened:Connect(letGo)
	Controls.pressed:Connect(function(action: string)
		if Controls.context ~= "play" then return end
		if action == "Jump" then jumpWanted = 0.14
		elseif action == "Dodge" then dodge()
		elseif action == "Sprint" then sprintOn = not sprintOn or not Settings.get("sprintToggle") end
	end)
	Controls.released:Connect(function(action: string, held: number)
		if action == "Sprint" and (held > 0.3 or not Settings.get("sprintToggle")) then sprintOn = false end
	end)
	ClientState.changed:Connect(refreshTouch)
	Players.LocalPlayer:GetAttributeChangedSignal("Rival"):Connect(refreshTouch) -- a duel begins or is over
	refreshTouch()
	player.CharacterAdded:Connect(bindCharacter)
	if player.Character then task.spawn(bindCharacter, player.Character) end
	RunService:BindToRenderStep("GameControls", Enum.RenderPriority.Input.Value + 1, step)
end
return Controls
