--!strict
-- First-person camera: springs, stride, breath, landing, field of view, shake, and the cutscene rig. Owner: controls.
-- Controls feeds it (Camera.turn, Camera.body); everyone else uses:
--   Camera.shake(amount 0..1, seconds?)          trauma shake (0.2 = a door slams, 0.5 = a tree falls, 1 = the dragon lands)
--   Camera.kick(pitchDeg, yawDeg?, rollDeg?)     one springy jolt that returns to rest (recoil, a flinch)
--   Camera.push(Vector3)                         a shove of the eye in camera space, studs per second
--   Camera.setFov(key, degreesOrNil)             named field-of-view offset that eases in and out ("charge", -4). nil removes it
--   Camera.punchFov(degrees)                     a quick kick of the field of view that springs back
--   Camera.lookAt(worldPos, seconds?)            turns the player's own view to a point, then hands control back at once if they touch the stick
--   Camera.face(directionVector)                 snaps the view (spawns, teleports)
--   Camera.cutscene(points | fn, opts?) → handle  points = { {cf = CFrame, t = secondsFromStart, fov = 60?, ease = "in"|"out"|"cut"|nil}, ... } smooth path;
--        fn = function(t, dt) → CFrame, fov?.  opts = {hold = true (stay on the last frame until release), blend = seconds from the current view (0.6), sway = 0..1 (handheld, 0.5)}
--        handle = {done = false, time = 0, wait = function(), stop = function()}. Without hold the player gets the view back when the path ends.
--   Camera.lock(cf, seconds?, fov?)              eases to a fixed framing (the bench, the dialogue two-shot) and stays there until Camera.release()
--   Camera.release(seconds?)                     back to the player's eyes, eased
--   Camera.setUIMode(on, key?)                   frees the pointer and stops looking while a panel is open. Give each panel its own key
--   Camera.ray() → origin, direction             what the player is aiming at (without bob or shake)
--   Camera.yaw, Camera.pitch, Camera.cframe, Camera.mode ("play" | "cutscene" | "lock"), Camera.uiMode
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Maths = require("./Feel/Maths")
local Gait = require("./Feel/Gait")
local Settings = require("./Settings")
local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local EYE = V3(0, 2, 0) -- above the middle of the root part (root 3 + 2 = eye height 5)
local PITCH_UP, PITCH_DOWN = rad(82), rad(-80)

export type Point = { cf: CFrame, t: number, fov: number?, ease: string? }
export type Handle = { done: boolean, time: number, wait: () -> (), stop: () -> () }
export type BodyView = { speed: number, side: number, ahead: number, grounded: boolean, run: number, stride: Gait.Stride, effort: number, down: number }

local Camera = {}
Camera.yaw = 0
Camera.pitch = 0
Camera.mode = "play"
Camera.uiMode = false
Camera.cframe = CFrame.identity
-- written by Controls every frame, read here and by the Viewmodel
Camera.body = { speed = 0, side = 0, ahead = 0, grounded = true, run = 0, stride = Gait.stride(), effort = 0, down = 0 } :: BodyView
Camera.swayX = 0 -- turn speed this frame (radians per second), for the hands to lag behind
Camera.swayY = 0
Camera.dip = 0 -- current landing dip in studs (negative = low)

local jolt = Maths.spring(Vector3.zero, 4.2, 0.62) -- pitch, yaw, roll in radians
local shove = Maths.spring(Vector3.zero, 3.4, 0.7) -- eye offset, camera space
local land = Maths.spring(0, 2.7, 0.62)
local lean = Maths.spring(Vector3.zero, 1.9, 0.9) -- x = pitch, z = roll
local fovKick = Maths.spring(0, 3.2, 0.6)
local fovNow = Maths.spring(0, 1.6, 1)
local fovKeys: { [string]: number } = {}
local uiKeys: { [string]: boolean } = {}
local trauma, traumaFall = 0, 1.4
local stepLag, lastY = 0, nil :: number?
local clock = 0
local breath = 0
local look: { yaw: number, pitch: number, t: number, len: number, yaw0: number, pitch0: number }? = nil
-- the framing used by lock and cutscene, and the blend between it and the player's eyes
local shot: { fn: (number, number) -> (CFrame, number?), t: number, sway: number, handle: Handle?, length: number?, hold: boolean }? = nil
local blendFrom: CFrame? = nil
local blendFov = 72
local blendT, blendLen = 1, 1
local lastFov = 72
local lastEye = V3(0, 5, 0)

local function setMode(mode: string)
	Camera.mode = mode
end
local function beginBlend(seconds: number)
	blendFrom, blendFov, blendT, blendLen = Camera.cframe, lastFov, 0, math.max(seconds, 1e-3)
end

function Camera.turn(dyaw: number, dpitch: number)
	if Camera.mode ~= "play" or Camera.uiMode then return end
	if look and math.abs(dyaw) + math.abs(dpitch) > 0.004 then look = nil end -- the player always wins
	Camera.yaw = (Camera.yaw + dyaw) % (2 * math.pi)
	Camera.pitch = math.clamp(Camera.pitch + dpitch, PITCH_DOWN, PITCH_UP)
end
function Camera.face(dir: Vector3)
	if dir.Magnitude < 1e-3 then return end
	local d = dir.Unit
	Camera.yaw = math.atan2(-d.X, -d.Z) % (2 * math.pi)
	Camera.pitch = math.clamp(math.asin(math.clamp(d.Y, -1, 1)), PITCH_DOWN, PITCH_UP)
	lastY = nil
end
function Camera.shake(amount: number, seconds: number?)
	trauma = math.min(1, math.max(trauma, math.sqrt(math.clamp(amount, 0, 1))))
	traumaFall = 1 / math.max(seconds or 0.7, 0.05)
end
function Camera.kick(pitch: number, yaw: number?, roll: number?)
	local k = (0.35 + 0.65 * Settings.get("shake")) * 57 -- 57 makes the peak of the swing equal the degrees asked for
	Maths.kick(jolt, V3(rad(pitch), rad(yaw or 0), rad(roll or 0)) * k)
end
function Camera.push(v: Vector3) Maths.kick(shove, v) end
function Camera.landed(speed: number)
	Maths.kick(land, -math.clamp(speed * 0.32, 1, 24))
	if speed > 24 then Camera.kick(-math.clamp(speed * 0.045, 0, 3)) end
end
function Camera.setFov(key: string, degrees: number?) fovKeys[key] = degrees :: any end
function Camera.punchFov(degrees: number) Maths.kick(fovKick, degrees * 42) end
function Camera.lookAt(at: Vector3, seconds: number?)
	local d = at - lastEye
	if d.Magnitude < 0.1 then return end
	d = d.Unit
	local yaw = math.atan2(-d.X, -d.Z)
	look = { yaw = Maths.angleTo(Camera.yaw, yaw), pitch = math.clamp(math.asin(math.clamp(d.Y, -1, 1)), PITCH_DOWN, PITCH_UP), t = 0, len = math.max(seconds or 0.7, 0.05), yaw0 = Camera.yaw, pitch0 = Camera.pitch }
end
function Camera.setUIMode(on: boolean, key: string?)
	uiKeys[key or "ui"] = if on then true else nil :: any
	Camera.uiMode = next(uiKeys) ~= nil
	fovKeys.ui = if Camera.uiMode then -2.5 else nil :: any -- the room leans in a little when a page is opened
end
function Camera.ray(): (Vector3, Vector3)
	if Camera.mode ~= "play" then return Camera.cframe.Position, Camera.cframe.LookVector end
	local d = CFrame.fromEulerAnglesYXZ(Camera.pitch, Camera.yaw, 0).LookVector
	return lastEye, d
end

local function endShot(handle: Handle?)
	if handle then handle.done = true end
end
local function begin(s: any, blend: number)
	if shot then endShot(shot.handle) end
	beginBlend(blend)
	shot = s
end
-- positions on a centripetal-feeling Catmull–Rom through the points, rotations eased between neighbours
local function pathOf(points: { Point }): (number, number) -> (CFrame, number?)
	table.sort(points, function(a: Point, b: Point) return a.t < b.t end)
	return function(t: number)
		local i = 1
		while i < #points - 1 and t >= points[i + 1].t do i += 1 end
		local a, b = points[i], points[math.min(i + 1, #points)]
		if a == b then return a.cf, a.fov end
		local k = Maths.clamp01((t - a.t) / math.max(b.t - a.t, 1e-3))
		if b.ease == "cut" then return if k >= 1 then b.cf else a.cf, if k >= 1 then b.fov else a.fov end
		local first, last = i == 1 or a.ease == "cut", i + 1 == #points
		local e = k
		if b.ease == "in" or (first and not last and b.ease ~= "out") then e = k * k * (2 - k) -- leaves gently, arrives moving
		elseif b.ease == "out" or (last and not first) then e = 1 - (1 - k) * (1 - k) * (1 + k) -- arrives gently
		elseif first and last then e = Maths.smooth(k) end
		local p0 = if first then a.cf.Position * 2 - b.cf.Position else points[i - 1].cf.Position
		local p1, p2 = a.cf.Position, b.cf.Position
		local p3 = if last or points[i + 2].ease == "cut" then p2 * 2 - p1 else points[i + 2].cf.Position
		local e2, e3 = e * e, e * e * e
		local pos = (p1 * 2 + (p2 - p0) * e + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * e2 + (p1 * 3 - p0 - p2 * 3 + p3) * e3) * 0.5
		local fov = if a.fov and b.fov then Maths.lerp(a.fov, b.fov, e) else b.fov or a.fov
		return a.cf.Rotation:Lerp(b.cf.Rotation, Maths.smooth(e)) + pos, fov
	end
end
function Camera.cutscene(what: { Point } | ((number, number) -> (CFrame, number?)), opts: { hold: boolean?, blend: number?, sway: number? }?): Handle
	local o: { hold: boolean?, blend: number?, sway: number? } = opts or {}
	local fn: (number, number) -> (CFrame, number?)
	local length: number? = nil
	if type(what) == "function" then
		fn = what
	else
		local pts = table.clone(what :: { Point })
		assert(#pts > 0, "Camera.cutscene: no points")
		fn = pathOf(pts)
		length = pts[#pts].t
	end
	local h: Handle
	h = {
		done = false, time = 0,
		wait = function()
			while not h.done do task.wait() end
		end,
		stop = function()
			if shot and shot.handle == h then Camera.release() else h.done = true end
		end,
	}
	begin({ fn = fn, t = 0, sway = o.sway or 0.5, handle = h, length = length, hold = o.hold == true }, o.blend or 0.6)
	setMode("cutscene")
	return h
end
function Camera.lock(cf: CFrame, seconds: number?, fov: number?)
	begin({ fn = function() return cf, fov end, t = 0, sway = 0.25, handle = nil, length = nil, hold = true }, seconds or 0.55)
	setMode("lock")
end
function Camera.release(seconds: number?)
	if not shot then return end
	begin(nil, seconds or 0.6)
	lastY = nil
	setMode("play")
end

local function eyes(dt: number): CFrame
	local char = (Players.LocalPlayer :: Player).Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local b = Camera.body
	if root then
		local p = root.Position
		-- stairs: hold the old height for a moment and let it catch up, so steps feel like a slope
		if lastY and b.grounded and math.abs(p.Y - lastY) < 2.6 then stepLag = math.clamp(stepLag + lastY - p.Y, -1.1, 1.1) end
		lastY = p.Y
		stepLag *= math.exp(-dt * 11)
		if math.abs((p + EYE - lastEye).Magnitude) > 25 then stepLag = 0 end
		lastEye = p + EYE + V3(0, stepLag, 0)
	end
	-- turning for someone else's benefit (lookAt)
	local l = look
	if l then
		l.t += dt
		local k = Maths.smooth(l.t / l.len)
		Camera.yaw = (l.yaw0 + l.yaw * k) % (2 * math.pi)
		Camera.pitch = Maths.lerp(l.pitch0, l.pitch, k)
		if l.t >= l.len then look = nil end
	end
	local amount = Settings.get("bob")
	local bx, by, bp, br = Gait.bob(b.stride, b.run)
	-- breath: slow at rest, deeper and quicker after a run
	breath += dt * Maths.lerp(0.21, 0.55, b.effort) * 2 * math.pi
	local still = 1 - b.stride.amp
	local inhale = math.sin(breath) * Maths.lerp(0.011, 0.034, b.effort) * (0.35 + 0.65 * still)
	lean.goal = V3(math.clamp(b.ahead * 0.0011, -0.012, 0.016), 0, math.clamp(-b.side * 0.0017, -0.018, 0.018)) * amount
	local ln = Maths.stepSpring(lean, dt) :: Vector3
	Camera.dip = Maths.stepSpring(land, dt)
	local drop = Maths.smooth(b.down) -- knocked out: on the floor, head on one side
	local base = CF(lastEye + V3(0, Camera.dip + inhale * math.max(amount, 0.3) - drop * 3.3, 0)) * CFrame.fromEulerAnglesYXZ(Camera.pitch, Camera.yaw, 0)
	return base * CF(bx * amount, by * amount, 0) * CFrame.Angles(bp * amount - ln.X + Camera.dip * 0.03 + inhale * 0.06 * amount, 0, br * amount + ln.Z + drop * 0.38)
end

local lastYaw, lastPitch = 0, 0
local function step(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	dt = math.min(dt, 0.1)
	clock += dt
	if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end -- respawning resets it
	local cf, fov = eyes(dt), nil :: number?
	local s = shot
	local sway = 0
	if s then
		s.t += dt
		if s.handle then s.handle.time = s.t end
		local ok, a, f = pcall(s.fn, s.t, dt)
		if ok and typeof(a) == "CFrame" then
			cf, fov, sway = a, f, s.sway
		else
			warn("[Camera] cutscene: " .. tostring(a))
			Camera.release()
		end
		if s.length and s.t >= s.length then
			endShot(s.handle)
			if not s.hold and shot == s then Camera.release(0.8) end
		end
	end
	-- field of view
	local want = 0
	for _, d in fovKeys do want += d end
	fovNow.goal = if s then 0 else want + Camera.body.run * 5 * math.min(1, Camera.body.speed / 12)
	local offset = Maths.stepSpring(fovNow, dt) + Maths.stepSpring(fovKick, dt)
	local f = (fov or Settings.get("fov")) + offset
	if blendFrom and blendT < 1 then
		blendT = math.min(1, blendT + dt / blendLen)
		local k = Maths.smooth(blendT)
		-- far jumps are cuts, not flights across the map
		if (blendFrom.Position - cf.Position).Magnitude < 120 then
			cf = blendFrom:Lerp(cf, k)
			f = Maths.lerp(blendFov, f, k)
		else
			blendT = 1
		end
	end
	Camera.cframe = cf
	lastFov = f
	-- everything below is feeling, not aim
	if sway > 0 then
		local w = sway * (0.3 + 0.7 * Settings.get("bob"))
		cf *= CF(Maths.noise(clock * 0.5, 1) * 0.04 * w, Maths.noise(clock * 0.45, 2) * 0.04 * w, 0) * CFrame.Angles(Maths.noise(clock * 0.4, 3) * 0.006 * w, Maths.noise(clock * 0.35, 4) * 0.007 * w, Maths.noise(clock * 0.3, 5) * 0.004 * w)
	end
	local j = Maths.stepSpring(jolt, dt) :: Vector3
	local p = Maths.stepSpring(shove, dt) :: Vector3
	cf *= CF(p) * CFrame.Angles(j.X, j.Y, j.Z)
	if trauma > 0 then
		local a = trauma * trauma * Settings.get("shake")
		local t = clock * 17
		cf *= CF(Maths.noise(t, 11) * 0.14 * a, Maths.noise(t, 12) * 0.14 * a, 0) * CFrame.Angles(Maths.noise(t, 13) * 0.032 * a, Maths.noise(t, 14) * 0.032 * a, Maths.noise(t, 15) * 0.045 * a)
		trauma = math.max(0, trauma - dt * traumaFall)
	end
	-- how fast the view is turning, for the hands
	Camera.swayX = Maths.angleTo(lastYaw, Camera.yaw) / math.max(dt, 1e-3)
	Camera.swayY = (Camera.pitch - lastPitch) / math.max(dt, 1e-3)
	lastYaw, lastPitch = Camera.yaw, Camera.pitch
	cam.CFrame = cf
	cam.Focus = cf * CF(0, 0, -12)
	cam.FieldOfView = math.clamp(f, 20, 110)
	-- pointer
	local free = Camera.uiMode or GuiService.MenuIsOpen
	local wantMouse = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	if UserInputService.MouseBehavior ~= wantMouse then UserInputService.MouseBehavior = wantMouse end
	if UserInputService.MouseIconEnabled ~= free then UserInputService.MouseIconEnabled = free end
end

function Camera.start()
	RunService:BindToRenderStep("GameCamera", Enum.RenderPriority.Camera.Value + 1, step) -- after the default camera module, which idles while the camera is Scriptable
end
return Camera
