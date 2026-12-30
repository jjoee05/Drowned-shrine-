--!nonstrict
-- The player's own hands. Owner: controls.
-- Two rigs from art/models/props_hands.mjs ("hands_right", "hands_left") drawn small and close to the eye, so that they never poke through a wall.
-- BONES expected: Root > Forearm > Hand > Thumb1>Thumb2, Index1>2>3, Middle1>2>3, Ring1>2>3, Pinky1>2>3, Grip. SLOTS recoloured: sleeve, cuff (coat), skin. Props may have a bone
-- Grip (where the fist holds them) and wands a bone Tip; a lantern's flame piece is called flame*. If a rig is missing, the game goes on without hands (one warning).
-- API
--   Viewmodel.hold(name | nil, look?, {hand = "right"|"left"})   puts a prop in a hand (old one down, new one up). Wands get a flourish. look = {groups, colors}
--   Viewmodel.holdWand(wand | nil)     the same from a wand record (model and colours from Shared.Items)
--   Viewmodel.lantern(on)              left hand holds a lantern that really lights the way
--   Viewmodel.play(name, {speed})      draw cast castbig charge ward wardhit flick chop saw offer take reach open inspect write drink hurt climb nudge → seconds until the thing happens (hit/release)
--   Viewmodel.stop(name?)              lets go of a held or looping action (charge, ward, offer, reach, inspect, saw, write, climb)
--   Viewmodel.charge(0..1 | nil)       raises the wand, trembles and glows by the amount; nil lowers it
--   Viewmodel.glow(amount, seconds, color?)   a flash at the wand tip
--   Viewmodel.tip() → Vector3          the wand tip where it seems to be in the world (start bolts here). Viewmodel.event:Connect(fn(action, name)) name = "release" | "hit" | "whoosh" | …
--   Viewmodel.show(on, key?)           hide the hands for a reason of your own
-- Giving a wand to a customer (client/FolkGive, server/Customers): the hand holds it out, it leaves the hand when their fingers close on it.
-- The wand you carry is always in the right hand (before you have made one: Gran's), and the lantern in the night areas (attribute NoWand on the player keeps the wand away).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Signal = require(Shared.Signal)
local Camera = require("./Camera")
local ClientState = require("./ClientState")
local Controls = require("./Controls")
local Settings = require("./Settings")
local Gait = require("./Feel/Gait")
local Hands = require("./Feel/Hands")
local Haptics = require("./Feel/Haptics")
local Maths = require("./Feel/Maths")
local Me = require("./Feel/Me")
local Poses = require("./Feel/Poses")
local Theme = require("./UI/Theme")
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local Viewmodel = {}
Viewmodel.event = Signal.new()

local K = 0.34 -- size of everything here; set from the near clipping plane when the hands are built
local folder: any, meshes: any = nil, nil
local hands = {}
for _, side in { 1, -1 } do hands[side] = { side = side, held = Poses.heldFor(nil), up = 0, swing = Maths.spring(Vector3.zero, 1.1, 0.28), was = Vector3.zero } end
local act = nil -- {name, def, t, speed, stopping}
local layers = {}
local hidden = {}
local shown = 0
local chargeNow, chargeGoal = 0, 0
local flash: number, flashFall: number, tipColor: Color3 = 0, 3, Theme.C.lantern
local wall = 0
local clock, idle, nextFidget = 0, 0, 9
local sway = Maths.spring(Vector3.zero, 2.6, 0.55)
local drift = Maths.spring(Vector3.zero, 2.1, 0.7)
local glowBall: any, glowAnchor: any, glowLight: any, lampAnchor: any, lampLight: any = nil, nil, nil, nil, nil
local tipWorld = Vector3.zero
local lampOn = false

-- ── props and rigs ──────────────────────────────────────────────────────────────────────────────────────────
local function quietParts(rig)
	for _, it in rig.items do it.part.CastShadow = false end
end
local function makeRig(name, look)
	if not Rig.exists(name) then
		warn("[Viewmodel] no model " .. name)
		return nil
	end
	look = table.clone(look or {})
	look.scale = K
	local rig = Rig.new(name, look, folder, meshes)
	if look.mark then require(Shared:WaitForChild("ForgeMark")).dress(rig, look.mark) end -- the rune burnt at the furnace
	quietParts(rig)
	return rig
end
local function dress()
	local me = Me.info()
	local coat = me and me.coat or 1
	local sleeve, cuff, skin = Theme.ink[coat] or Theme.ink[1], nil, nil
	local ok, Looks = pcall(function() return require(Shared:FindFirstChild("Looks")) end)
	if ok and Looks and Looks.pc then
		local good, look = pcall(Looks.pc, coat)
		local c = good and look and look.colors
		if c then
			sleeve = c.outfit or c.cloak or sleeve
			cuff = c.trim or c.cloak
			skin = c.skin
		end
	end
	for _, h in hands do
		if h.rig then
			h.rig:setColor("sleeve", sleeve)
			if cuff then h.rig:setColor("cuff", cuff) end
			if skin then h.rig:setColor("skin", skin) end
		end
	end
end
local function swap(h)
	if h.prop then h.prop:destroy() end
	h.prop, h.name = nil, h.wantName
	h.held = Poses.heldFor(h.name)
	h.dirty = false
	h.tipAt = nil
	if h.name then
		h.prop = makeRig(h.name, h.wantLook)
		if h.prop then
			local bone = h.prop.d.bones.Tip
			if h.held == Poses.held.wand then
				h.tipAt = if bone then nil else V3(0, 0, -2.78)
				local core = h.prop:pieces("core")[1]
				tipColor = if core then core.Color else Theme.C.lantern
			end
		else
			h.held = Poses.heldFor(nil)
		end
	end
	if h.side == -1 then
		local lamp = h.prop ~= nil and h.name == "lantern_hand"
		h.flames, h.flameSize = {}, {}
		if lamp then
			for _, it in h.prop.items do
				if string.match(it.pc.id, "^flame") then
					table.insert(h.flames, it.part)
					table.insert(h.flameSize, it.part.Size)
				end
			end
		end
	end
	if h.held == Poses.held.wand and h.prop then Viewmodel.play("draw") end
end
local function build()
	local cam = workspace.CurrentCamera
	-- closer than the thinnest wall gap, yet beyond the clipping plane
	K = math.clamp(math.abs(cam.NearPlaneZ) * 1.7, 0.3, 0.6)
	hands[1].rig = makeRig("hands_right")
	hands[-1].rig = makeRig("hands_left")
	for _, h in hands do if h.wantName then h.dirty = true end end
	dress()
end

-- ── API ─────────────────────────────────────────────────────────────────────────────────────────────────────
function Viewmodel.hold(name, look, opts)
	local h = hands[if opts and opts.hand == "left" then -1 else 1]
	if h.wantName == name and not look then return end
	h.wantName, h.wantLook, h.dirty = name, look, true
end
function Viewmodel.holdWand(wand)
	if not wand then
		Viewmodel.hold(nil)
		return
	end
	local Items = require(Shared:WaitForChild("Items"))
	local core = Items.materials[wand.core]
	local colors = {}
	if core and wand.core ~= "none" then colors.core = core.color end
	local model = Items.wandModel(wand)
	if Controls.device ~= "touch" and Rig.exists(model .. "_fine") then model ..= "_fine" end -- the one made for close looking; a phone keeps the light one
	Viewmodel.hold(model, { colors = colors, mark = require(Shared:WaitForChild("ForgeMark")).look(wand) })
end
function Viewmodel.lantern(on)
	lampOn = on == true
	Viewmodel.hold(if lampOn then "lantern_hand" else nil, nil, { hand = "left" })
end
function Viewmodel.play(name, opts)
	local def = Poses.actions[name]
	if not def then
		warn("[Viewmodel] no action " .. tostring(name))
		return 0
	end
	if not def.R and hands[-1].prop then -- the free hand is not free
		if not hands[1].prop then
			def = def.asRight
		else
			name, def = "nudge", Poses.actions.nudge
		end
	end
	local a = { name = name, def = def, t = 0, speed = opts and opts.speed or 1, stopping = false }
	if def.layer then
		for i = #layers, 1, -1 do if layers[i].name == name then table.remove(layers, i) end end
		table.insert(layers, a)
	else
		act = a
	end
	idle = 0
	for _, e in def.ev or {} do if e[2] == "release" or e[2] == "hit" then return e[1] / a.speed end end
	return def.dur / a.speed
end
function Viewmodel.stop(name)
	if act and (not name or act.name == name) then act.stopping = true end
end
function Viewmodel.busy() return act and act.name or nil end
function Viewmodel.charge(level)
	if not level then
		chargeGoal = 0
		Viewmodel.stop("charge")
		return
	end
	chargeGoal = math.clamp(level, 0, 1)
	if (not act or act.name ~= "charge" or act.stopping) and chargeGoal > 0.08 then Viewmodel.play("charge") end
end
function Viewmodel.glow(amount, seconds, color)
	flash = math.max(flash, amount)
	flashFall = 1 / math.max(seconds or 0.3, 0.05)
	if color then tipColor = color end
end
function Viewmodel.tip() return tipWorld end
function Viewmodel.show(on, key) hidden[key or "hide"] = if on then nil else true end

-- ── one frame ───────────────────────────────────────────────────────────────────────────────────────────────
local function happen(a: any, from: number, to: number)
	for _, e in a.def.ev or {} do
		if e[1] >= from and e[1] < to then
			if e[2] == "whoosh" then Me.sound("flick", nil, { vol = 0.45, pitch = if a.name == "chop" then 0.62 else 0.95 }) end
			if e[2] == "sip" then Me.sound("teacup", nil, { vol = 0.4 }) end
			if e[2] == "release" and (a.name == "cast" or a.name == "castbig" or a.name == "flick") then Viewmodel.glow(if a.name == "castbig" then 1.6 else 0.9, 0.22) end
			if e[2] == a.def.at then
				local k, b = a.def.kick, a.def.buzz
				if k then Camera.kick(k[1], k[2], k[3]) end
				if b then Haptics.pulse(b[1], b[2], b[3]) end
			end
			Viewmodel.event:Fire(a.name, e[2])
		end
	end
end
-- moves an action on; returns false when it is over
local function advance(a: any, dt: number): boolean
	local def, t0 = a.def, a.t
	local t1 = t0 + dt * a.speed
	if not a.stopping then
		if def.loop and t1 >= def.loop[2] then
			happen(a, t0, def.loop[2])
			t1 = def.loop[1] + (t1 - def.loop[2])
			t0 = def.loop[1]
		elseif def.hold and t1 > def.hold then
			t1 = math.max(def.hold, t0)
		end
	end
	happen(a, t0, t1)
	a.t = t1
	return t1 < def.dur
end
local scratch = { [1] = { {}, {}, {} }, [-1] = { {}, {}, {} } }
local function wallAhead(cam)
	local origin, dir = cam.Position, cam.LookVector
	local params = Viewmodel._params
	if not params then
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.RespectCanCollide = true
		Viewmodel._params = params
	end
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character or folder }
	local reach = 4.6 * K + 0.35
	local hit = workspace:Raycast(origin, dir * reach, params)
	return if hit then 1 - Maths.clamp01((hit.Distance - 0.5) / (reach - 0.5)) else 0
end
local function step(dt: number)
	dt = math.min(dt, 0.1)
	clock += dt
	local right, left = hands[1], hands[-1]
	if not right.rig then return end
	local cam = workspace.CurrentCamera
	local view = cam.CFrame
	local b = Camera.body
	local want = Camera.mode == "play" and next(hidden) == nil and b.down < 0.3 and ClientState.data.phase ~= "Title"
	shown += ((if want then 1 else 0) - shown) * Maths.damp(if want then 7 else 11, dt)
	local visible = shown > 0.02
	if (folder.Parent ~= nil) ~= visible then folder.Parent = if visible then workspace else nil end
	if not visible then
		lampLight.Enabled, glowLight.Enabled = false, false
		return
	end
	-- actions
	if act and not advance(act, dt) then act = nil end
	for i = #layers, 1, -1 do if not advance(layers[i], dt) then table.remove(layers, i) end end
	-- a quiet moment: turn the wand over in the fingers
	if act or #layers > 0 or b.speed > 1 or chargeGoal > 0 or Controls.context ~= "play" then idle = 0 else idle += dt end
	if idle > nextFidget and right.held == Poses.held.wand then
		nextFidget = 8 + math.random() * 9
		Viewmodel.play("fidget")
	end
	-- lag behind the view, lean with the body, keep step
	local bob = 0.35 + 0.65 * Settings.get("bob")
	sway.goal = V3(math.clamp(Camera.swayX * 0.05, -0.3, 0.3), math.clamp(-Camera.swayY * 0.05, -0.22, 0.22), 0) * bob
	local sw = Maths.stepSpring(sway, dt)
	drift.goal = V3(math.clamp(-b.side * 0.008, -0.09, 0.09), if b.grounded then 0 else 0.09, math.clamp(b.ahead * 0.006, -0.06, 0.08))
	local dr = Maths.stepSpring(drift, dt)
	local phase, amp, run = b.stride.phase, b.stride.amp * bob, b.run
	local two = (phase % 2) * math.pi
	local bx = math.sin(two - 0.5) * Maths.lerp(0.035, 0.075, run) * amp
	local by = -math.cos(two * 2 - 1.1) * Maths.lerp(0.028, 0.06, run) * amp
	local breath = math.sin(clock * Maths.lerp(1.25, 3.2, b.effort)) * Maths.lerp(0.012, 0.035, b.effort)
	wall += (wallAhead(view) - wall) * Maths.damp(14, dt)
	chargeNow += (chargeGoal - chargeNow) * Maths.damp(9, dt)
	local busy = act ~= nil
	local lower = wall * (if act and (act.name == "open" or act.name == "reach" or act.name == "climb") then 0 else 1)
	local wide = math.tan(rad(cam.FieldOfView) / 2) / math.tan(rad(36))
	local size = cam.ViewportSize
	local aspect = math.clamp(size.X / math.max(size.Y, 1) / 1.78, 0.78, 1.15)
	local rightGrip
	for _, side in { 1, -1 } do
		local h = hands[side]
		if not h.rig then continue end
		-- changing what it holds: down, swap, up
		local goal = if h.dirty then 0 else 1
		h.up = Maths.approach(h.up, goal, dt / (if goal == 0 then 0.16 else 0.34))
		if h.dirty and (h.up <= 0 or not h.prop) then swap(h) end
		-- the pose: rest → action → small extras on top
		local s = scratch[side]
		local pose = Poses.right[h.held.kind]
		local d = act and act.def
		local keys = d and (if side == 1 then d.R else d.L)
		if keys and not (side == -1 and h.prop) then pose = Poses.track(keys, d.dur, act.t, pose, if side == 1 then d.absR else d.absL, s[1]) end
		for i, l in layers do
			local lk = if side == 1 then l.def.R else l.def.L
			if lk and not (side == -1 and h.prop and l.def.absL) then pose = Poses.track(lk, l.def.dur, l.t, pose, if side == 1 then l.def.absR else l.def.absL, s[2 + i % 2]) end
		end
		local cur = h.cur
		if not cur then
			cur = table.clone(pose)
			h.cur = cur
		end
		Poses.lerp(cur, pose, Maths.damp(if busy or #layers > 0 then 38 else 13, dt), cur)
		-- living offsets, written into a copy
		local p = s[3]
		for i = 1, Poses.count do p[i] = cur[i] end
		local empty = h.held.kind == "none"
		local inUse = keys ~= nil
		local pump = math.sin(two + (if side == 1 then 0 else math.pi))
		local r = run * (if inUse then 0 else 1) * bob
		if empty and not inUse then -- running with empty hands: fists swing up into sight in turn
			p[1] += -0.12 * r + pump * 0.05 * r
			p[2] += (0.95 + pump * 0.3) * r
			p[3] += (-0.35 - pump * 0.42) * r
			p[4] += (24 + pump * 20) * r
			for i, v in Poses.shapes.fist do p[9 + i] += (v - p[9 + i]) * r end
		else
			p[2] -= 0.1 * r
			p[3] += pump * 0.12 * r
			p[4] += (10 + pump * 5) * r
			p[6] += (8 * pump) * r
		end
		local ease = Maths.smooth(h.up)
		p[1] = p[1] * aspect + (bx + sw.X + dr.X) * side + Maths.noise(clock * 0.35, side + 5) * 0.012
		p[2] += by + sw.Y + dr.Y + breath + Camera.dip * 0.45 - (1 - ease) * 1.7 - (1 - shown) * 1.8 - lower * 0.35
		p[3] += dr.Z + lower * 0.6 + (1 - ease) * 0.3
		p[4] += lower * 24 + sw.Y * -34 - (1 - ease) * 24 + Maths.noise(clock * 0.3, side + 9) * 0.7
		p[5] += -sw.X * 38 * side + Maths.noise(clock * 0.27, side + 13) * 0.8
		p[6] += -sw.X * 26 * side - dr.X * 60 * side
		if chargeNow > 0.02 and side == 1 then -- the wand strains against the hand
			local q = chargeNow * chargeNow
			p[1] += Maths.noise(clock * 23, 31) * 0.018 * q
			p[2] += Maths.noise(clock * 25, 32) * 0.018 * q
			p[6] += Maths.noise(clock * 21, 33) * 3.5 * q
		end
		local two2 = d and d.two
		if side == -1 and two2 and rightGrip and right.prop then Hands.second(p, rightGrip, view, K, wide, two2[3], Hands.firm(two2, act.t)) end
		h.rig:apply(Hands.apply(h.rig, p, side, view, K, wide))
		local grip = h.rig.world.Grip
		if side == 1 then rightGrip = grip end
		local away = d ~= nil and side == 1 and d.absR == true -- both hands needed (climbing): the wand is in the belt
		if h.prop and (h.prop.model.Parent == nil) ~= away then h.prop.model.Parent = if away then nil else folder end
		if h.prop and not away then
			-- hanging things swing with the walk and the turn
			local swing = CFrame.identity
			if h.held.hang then
				local v = Controls.motion.velocity
				local push = view:VectorToObjectSpace(v - h.was)
				h.was = v
				Maths.kick(h.swing, V3(math.clamp(push.Z * 0.22, -1.4, 1.4), 0, math.clamp(-push.X * 0.22 + Camera.swayX * dt * 2.2, -1.4, 1.4)))
				h.swing.goal = V3(math.cos(two * 2) * 0.03, 0, math.sin(two) * 0.07) * amp
				local a = Maths.stepSpring(h.swing, dt)
				swing = A(math.clamp(a.X, -0.6, 0.6), 0, math.clamp(a.Z, -0.6, 0.6))
			elseif d and d.turn and side == 1 then
				local k = Maths.smooth((act.t - 0.2) / 0.4)
				grip *= A(0, 0, (math.sin(clock * 0.9) * 1.1 + 0.3) * k) -- rolls it to catch the light along the grain
			end
			h.prop:apply(Hands.propAt(h.held, h.prop, grip, side, K, view, swing))
			if h.tipAt or h.prop.world.Tip then
				local at = if h.tipAt then h.prop.world.Root * (h.tipAt * K) else h.prop.world.Tip.Position
				-- the hands are drawn small and near: the same point on screen at its true distance
				tipWorld = view.Position + (at - view.Position) / K
				local g = math.clamp(chargeNow * (0.85 + 0.15 * math.sin(clock * 31)) + flash, 0, 2)
				glowBall.Transparency = if g > 0.03 then 0.15 else 1
				if g > 0.03 then
					local z = (0.07 + 0.17 * g) * K
					glowBall.Size = V3(z, z, z)
					glowBall.Color = tipColor:Lerp(Color3.new(1, 1, 1), 0.35)
					glowBall.CFrame = CF(at)
					glowAnchor.CFrame = CF(tipWorld)
					glowLight.Color = tipColor
					glowLight.Brightness = 2.4 * g
					glowLight.Range = 9 + 7 * g
				end
				glowLight.Enabled = g > 0.03
			end
		elseif side == 1 then
			glowBall.Transparency, glowLight.Enabled = 1, false
			tipWorld = (view * CF(0.7, -0.8, -3)).Position
		end
	end
	flash = math.max(0, flash - dt * flashFall * math.max(flash, 0.3))
	local lit = left.prop ~= nil and left.name == "lantern_hand"
	lampLight.Enabled = lit
	if lit then
		local at = left.prop.world.Root * V3(0, 0.55 * K, 0)
		local real = view.Position + (at - view.Position) / K * 0.8
		local f = 1 + Maths.noise(clock * 7, 41) * 0.09 + Maths.noise(clock * 17, 42) * 0.05
		lampAnchor.CFrame = CF(real)
		lampLight.Brightness = 1.9 * f * left.up
		lampLight.Range = 30 + 1.5 * f
		for i, p in left.flames do p.Size = left.flameSize[i] * V3(1, 0.9 + 0.12 * f, 1) end
	end
end

-- ── by itself ───────────────────────────────────────────────────────────────────────────────────────────────
local autoWand = nil
local giving = nil :: string? -- the wand that is passing from my hand to theirs
local GRAN = { wood = "twig", core = "none", rune = "none", handle = "bare", length = 9 }
local function refresh()
	local d = ClientState.data
	local me = Me.info()
	-- Jamie, 28 Dec: the wand is always in the hand, not only at night. Before the first wand is made it is Gran's old one
	local want = me ~= nil and not me.down and not Players.LocalPlayer:GetAttribute("NoWand")
	local id = want and me.wandId or nil
	if not (id and d.wands and d.wands[id]) then id = if want then "gran" else nil end
	-- it is in the customer's hand now: held out, taken, and the hand is empty until it comes back or the next one is picked up
	local c = d.customer
	local gone = type(c) == "table" and c.stage == "testing" and id ~= nil and c.wandId == id
	if gone and giving ~= id then
		giving = id
		Viewmodel.play("offer")
		task.delay(0.45, function()
			if giving ~= id then return end
			autoWand = nil
			Viewmodel.hold(nil)
			Viewmodel.stop("offer")
			Haptics.pulse(0.15, 0.3, 0.08)
		end)
	elseif not gone then giving = nil end
	if gone then id = autoWand end
	if id ~= autoWand then -- only on a change, so that a mission may put something else in the hand
		autoWand = id
		Viewmodel.holdWand(if id == "gran" then GRAN elseif id then d.wands[id] else nil)
	end
	local lamp = (d.phase == "Night" or d.phase == "Demo") and me ~= nil and string.sub(me.where or "", 1, 5) == "Area_"
	if lamp ~= lampOn then Viewmodel.lantern(lamp) end
	local coat = me and me.coat
	if coat and coat ~= Viewmodel._coat then
		Viewmodel._coat = coat
		dress()
	end
end
local function anchorPart(name, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = V3(0.05, 0.05, 0.05)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Parent = parent
	return p
end
function Viewmodel.init()
	folder = Instance.new("Folder")
	folder.Name = "Viewmodel"
	glowBall = anchorPart("Glow", folder)
	glowBall.Shape = Enum.PartType.Ball
	glowBall.Material = Enum.Material.Neon
	glowAnchor = anchorPart("GlowLight", folder)
	glowLight = Instance.new("PointLight")
	glowLight.Enabled = false
	glowLight.Parent = glowAnchor
	lampAnchor = anchorPart("LanternLight", folder)
	lampLight = Instance.new("PointLight")
	lampLight.Color = Theme.C.lantern
	lampLight.Shadows = Controls.device ~= "touch"
	lampLight.Enabled = false
	lampLight.Parent = lampAnchor
	-- a left-handed action played with the right hand
	for _, def in Poses.actions do
		if not def.R and def.L then
			local r = table.clone(def)
			r.R, r.absR, r.L, r.absL = def.L, def.absL, nil, nil
			def.asRight = r
		end
	end
end
function Viewmodel.start()
	ClientState.changed:Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal("NoWand"):Connect(refresh)
	task.defer(function() require("./FolkGive").start() end)
	RunService:BindToRenderStep("GameHands", Enum.RenderPriority.Camera.Value + 3, step)
	task.spawn(function()
		meshes = RS:WaitForChild("Meshes", 30)
		local t = os.clock()
		while meshes and not meshes:GetAttribute("Ready") and os.clock() - t < 25 do task.wait(0.1) end
		build()
	end)
end
return Viewmodel
