--!nonstrict
-- The player's own hands. Owner: controls.
-- Two rigs from art/models/props_hands.mjs ("hands_right", "hands_left") drawn small and close to the eye, so that they never poke through a wall.
-- BONES expected: Root > Forearm > Hand > Thumb1>Thumb2, Index1>2>3, Middle1>2>3, Ring1>2>3, Pinky1>2>3, Grip. SLOTS recoloured: sleeve, cuff (coat), skin. Props may have a bone
-- Grip (where the fist holds them) and wands a bone Tip; a lantern's flame piece is called flame*. If a rig is missing, the game goes on without hands (one warning).
-- API
--   Viewmodel.hold(name | nil, look?, {hand = "right"|"left"})   puts a prop in a hand (old one down, new one up). Wands get a flourish. look = {groups, colors}
--   Viewmodel.holdWand(wand | nil)     the same from a wand record (model and colours from Shared.Items)
--   Viewmodel.lantern(on)              left hand holds a lantern that really lights the way
--   Viewmodel.play(name, {speed})      draw cast castbig charge ward wardhit parry wardbreak flick chop saw offer given take reach open inspect write drink hurt climb nudge → seconds until the thing happens (hit/release)
--   Viewmodel.stop(name?)              lets go of a held or looping action (charge, ward, offer, reach, inspect, saw, write, climb)
--   Viewmodel.charge(0..1 | nil)       raises the wand, trembles and glows by the amount; nil lowers it
--   Viewmodel.glow(amount, seconds, color?)   a flash at the wand tip
--   Viewmodel.tip() → Vector3          the wand tip where it seems to be in the world (start bolts here). Viewmodel.event:Connect(fn(action, name)) name = "release" | "hit" | "whoosh" | …
--   Viewmodel.show(on, key?)           hide the hands for a reason of your own
-- Giving a wand to a customer (client/FolkGive, server/Customers): the hand holds it out, it leaves the hand when their fingers close on it.
-- THE FINE HANDS (30 Dec): with a wand in it the right hand is the one from the workbench (hand_fine_right + the bending skin of BeastRig), posed by Shared/WandTricks: a true grip on that very wand,
-- inspect, toss, palm spin, high throw. Everything in Feel/Poses still works: its moves are laid on top as offsets. The old hands stay for tools, for the lantern, and while the fine ones are not loaded.
--   Viewmodel.flick()                  the next trick; pressed on the catch it flows into a bigger one       Viewmodel.inspect(on?)   to the eye and back (nil = the other way)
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
local Motion = require("./Feel/Motion")
local Carry = require("./Feel/Carry")
local Hold = require("./Feel/Hold")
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
local quiet -- which idle moment was last
local hidden = {}
local shown = 0
local chargeNow, chargeGoal = 0, 0
local flash: number, flashFall: number, tipColor: Color3 = 0, 3, Theme.C.lantern
local wall = 0
local clock, idle, nextFidget = 0, 0, 9
local sway = Maths.spring(Vector3.zero, 2.6, 0.55)
local drift = Maths.spring(Vector3.zero, 2.1, 0.7)
local carry = Carry.new()
local riding = require("./Feel/Riding").new()
local glowBall: any, glowAnchor: any, glowLight: any, lampAnchor: any, lampLight: any = nil, nil, nil, nil, nil
local tipWorld = Vector3.zero
local lampOn = false
local sparks: any, ember: any, lookAnchor: any, trail: any = nil, nil, nil, nil
local WandTricks = require(Shared.WandTricks)
local HandPose = require(Shared.HandPose)
local HANDSCALE = 0.75 -- the empty left hand stands nearer than the wand hand: drawn smaller, it is the same size to the eye
local trick: any = nil -- WandTricks of the wand in the hand; ready once its five fingers are worked out
local looking = false
local FINGERS = { "Thumb", "Index", "Middle", "Ring", "Pinky" }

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
-- the fine hand: { rig, skin }, or nil if it is not loaded
local function makeFine(side, k)
	local name = "hand_fine_" .. side
	if not (Rig.exists(name) and meshes and meshes:FindFirstChild(name .. "__palm")) then return nil end
	local rig = Rig.new(name, { scale = k }, folder, meshes)
	quietParts(rig)
	local q = { rig = rig, on = true }
	local ok, skin = pcall(function()
		local Beast = require("./BeastRig")
		return Beast.made("hand_" .. side) and Beast.new("hand_" .. side, { scale = k }, folder) or nil
	end)
	if ok and skin then
		q.skin = skin
		for _, it in rig.items do if it.pc.slot == "skin" or it.pc.slot == "nail" then it.gone = true it.part.LocalTransparencyModifier = 1 end end
		for _, p in skin.skin do p.CastShadow = false end
	end
	return q
end
local function showFine(q, on)
	if not q or q.on == on then return end
	q.on = on
	for _, it in q.rig.items do if not it.gone then it.part.LocalTransparencyModifier = if on then 0 else 1 end end
	if q.skin then for _, p in q.skin.skin do p.LocalTransparencyModifier = if on then 0 else 1 end end
end
local function moveFine(q, root, pose)
	q.rig.pose = pose
	q.rig:apply(root)
	if q.skin then
		local bent = table.clone(pose)
		for _, n in FINGERS do for i = 1, 3 do
			local c = pose[n .. i]
			if c then bent[n .. "H" .. i] = CFrame.identity:Lerp(c, 0.5) end
		end end
		q.skin.pose = bent
		q.skin:apply(root)
	end
end
local function mirror(c)
	local x, y, z, a, b, d, e, f, g, h, i, j = c:GetComponents()
	return CF(-x, y, z, a, -b, -d, -e, f, g, -h, i, j)
end
-- a fine hand from one of Feel/Poses' poses: empty, or round a handle. Its fist is worked out on a real round handle, so the fingers lie on it.
-- → where the held thing goes: +Y up the handle on the thumb's side, -Z away from the wrist (as the Grip bone of the old hands)
local FIST = CF(-0.3, -0.06, -0.66) * A(rad(14), 0, 0) * CFrame.fromMatrix(Vector3.zero, V3(-1, 0, 0), V3(0, 0, -1), V3(0, -1, 0))
local ROUND = { { -0.34, 190 }, { -0.2, -10 }, { -0.03, -10 }, { 0.14, -10 }, { 0.29, -10 } }
local UP = A(rad(-90), 0, 0) * A(0, math.pi, 0)
local fistX: any = nil
local function handle() -- one finger a call; nil until all five are there
	fistX = fistX or { sk = HandPose.turned({ { 0.6, 0.1 }, { -1.3, 0.1 } }) }
	local i = #fistX + 1
	if i <= 5 then fistX[i] = HandPose.solve(i, fistX.sk, FIST, ROUND[i][1], rad(ROUND[i][2]), 0) end
	return #fistX >= 5
end
local function poseFine(q, p, side, view, wide, holds, onto) -- onto = { frame, w }: this fist closes round something that is already there, +Y along it
	local k = K * HANDSCALE
	local palm = CF(p[1] * K * wide, p[2] * K * wide, p[3] * K) * CFrame.fromEulerAnglesYXZ(rad(p[4]), rad(p[5]), rad(p[6]))
	local shut = if holds and fistX and #fistX >= 5 then math.clamp((p[21] - 0.42) / 0.55, 0, 1) else 0 -- p[21] = how far the middle finger is curled: 0.36 at rest, 1.05 in a fist
	local hand = palm * CF(FIST.Position * k) * A(rad(-14) * shut, 0, 0) * CF(-FIST.Position * k) * CF(0, 0, 0.55 * k) -- the wrist takes the tilt of the fist, so the handle stands as the pose says
	local pose = { Hand = hand.Rotation, Forearm = palm.Rotation * CFrame.fromEulerAnglesYXZ(rad(p[7]), rad(p[8]), rad(p[9])):Inverse() }
	for i, f in HandPose.fingers do
		local x
		if i == 1 then x = { 0, p[11], p[13], 0.12 } else
			local n = 12 + (i - 2) * 6
			x = { p[n + 2] * 0.6, p[n + 3], p[n + 5], p[n + 7] }
		end
		if shut > 0 then for n = 1, 4 do x[n] += (fistX[i][n] - x[n]) * shut end end
		HandPose.bones(f, x, pose)
	end
	local grip = hand * CF(FIST.Position * k) * FIST.Rotation * UP
	if side == -1 then
		for n, c in pose do pose[n] = mirror(c) end
		grip = mirror(grip)
		hand = mirror(hand)
	end
	if onto and onto[2] > 0 then
		local to, w = view:ToObjectSpace(onto[1]), onto[2]
		local ax = grip.YVector:Cross(to.YVector)
		local turn = if ax.Magnitude > 1e-4 then CFrame.fromAxisAngle(ax.Unit, math.atan2(ax.Magnitude, grip.YVector:Dot(to.YVector)) * w) else CFrame.identity
		local at = grip.Position:Lerp(to.Position, w)
		hand = CF(at + turn * (hand.Position - grip.Position)) * turn * hand.Rotation
		pose.Hand = turn * pose.Hand
		pose.Forearm = CFrame.identity:Lerp(turn, 0.45) * pose.Forearm
		grip = CF(at) * turn * grip.Rotation
	end
	moveFine(q, view * CF(hand.Position), pose)
	return view * grip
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
		for n, q in { h, h.fine or false, h.tool or false } do
			local r = q and q.rig
			if not r then continue end
			local fine = n > 1
			r:setColor("sleeve", sleeve)
			if cuff then r:setColor("cuff", cuff) end
			if skin and not fine then r:setColor("skin", skin) end
		end
	end
end
local function swap(h)
	if h.prop then h.prop:destroy() end
	h.prop, h.name = nil, h.wantName
	h.held = Poses.heldFor(h.name)
	h.dirty = false
	h.tipAt = nil
	if h.side == 1 then
		if looking then Viewmodel.inspect(false) end
		trick = if h.name and h.fine then WandTricks.new(if string.find(h.name, "_fine$") then h.name else h.name .. "_fine") else nil
	end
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
	hands[1].fine, hands[-1].tool = makeFine("right", K), makeFine("left", K * HANDSCALE) -- fine: the wand hand. tool: for everything else
	hands[1].tool = if hands[1].fine then makeFine("right", K * HANDSCALE) else nil
	for _, q in { hands[1].fine or false, hands[1].tool or false, hands[-1].tool or false } do if q then showFine(q, false) end end
	for _, h in hands do if h.wantName then h.dirty = true end end
	dress()
end

-- ── API ─────────────────────────────────────────────────────────────────────────────────────────────────────
function Viewmodel.hold(name, look, opts)
	local h = hands[if opts and opts.hand == "left" then -1 else 1]
	if h.wantName == name and not look then return end
	h.wantName, h.wantLook, h.dirty = name, look, true
end
-- somebody takes it out of my hand: it is gone from where it is, and the hands stay and let it go. (hold(nil) puts it away: hand and thing go down together)
function Viewmodel.give()
	local h = hands[1]
	if not h.prop then return Viewmodel.hold(nil) end
	h.wantName, h.wantLook = nil, nil
	swap(h)
	Viewmodel.play("given")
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
	if Rig.exists(model .. "_fine") and (Controls.device ~= "touch" or hands[1].fine) then model ..= "_fine" end -- the one made for close looking; a phone keeps the light one
	Viewmodel.hold(model, { colors = colors, mark = require(Shared:WaitForChild("ForgeMark")).look(wand) })
end
function Viewmodel.lantern(on)
	lampOn = on == true
	Viewmodel.hold(if lampOn then "lantern_hand" else nil, nil, { hand = "left" })
end
-- the next trick. A press near the catch is kept and flows on
function Viewmodel.flick()
	if not (trick and trick.ready) or act or shown < 0.9 or chargeGoal > 0 then return nil end
	if looking then Viewmodel.inspect(false) return nil end
	idle = 0
	return trick:toss()
end
function Viewmodel.inspect(on)
	if on == nil then on = not looking end
	if on == looking then return end
	if on and (not (trick and trick.ready) or act or shown < 0.9 or not trick:inspect(true)) then return end
	looking = on
	if not on and trick then trick:inspect(false) end
	Camera.setFov("inspect", if on then -9 else nil)
	-- while it is held to the eye the look stick (mouse, finger) turns the wand, not the head
	Controls.grab = if on then function(yaw, pitch) if trick then trick:turn(-yaw * 1.5, pitch * 1.1) end end else nil
end
function Viewmodel.dream() -- a quiet moment
	local k = math.random(1, 2)
	if k >= (quiet or 3) then k += 1 end -- never the same one twice
	quiet = k
	Viewmodel.play("fidget", { take = if k == 2 and hands[-1].prop then 1 else k }) -- a palm to tap it in must be empty
end
function Viewmodel.wake() -- the idle moment ends where it is; the weight of the arm (Feel/Motion) carries it home
	for i = #layers, 1, -1 do if layers[i].name == "fidget" then table.remove(layers, i) end end
end
function Viewmodel.canPlay() return trick ~= nil and trick.ready == true and shown > 0.9 end
function Viewmodel.inspecting() return looking end
function Viewmodel.play(name, opts)
	if looking and not (opts and opts.body) then Viewmodel.inspect(false) end
	if trick and name ~= "fidget" and not (opts and opts.body) then trick.act, trick.next, trick.fade = nil, nil, nil end -- a spell does not wait for a trick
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
	if def.takes then -- another one than last time
		local n = #def.takes + 1
		local k = opts and opts.take or math.random(1, n - 1)
		if not (opts and opts.take) and k >= (Viewmodel._take or n) then k += 1 end
		Viewmodel._take = k
		if k > 1 then
			def = table.clone(def)
			def.R = def.takes[k - 1]
			if def.takesL then def.L = def.takesL[k - 1] end
			if def.takesEv then def.ev = def.takesEv[k - 1] end
			if def.takesH then def.H = def.takesH[k - 1] end
		end
	end
	if name ~= "fidget" then Viewmodel.wake() end -- there is something to do: no more dreaming
	local a = { name = name, def = def, t = opts and opts.at or 0, speed = opts and opts.speed or 1, pace = opts and opts.speed or 1, force = opts and opts.force, stopping = false }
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

-- what the tricks sound, feel and look like
local function tricked(e)
	local n, k = e.name, e.k
	if n == "whoosh" then Me.sound("whoosh", nil, { vol = 0.3 + 0.3 * k, pitch = 1.15 }) Haptics.pulse(0, 0.25, 0.06)
	elseif n == "release" then Me.sound("flick", nil, { vol = 0.4, pitch = 0.9 + 0.15 * k })
	elseif n == "catch" then Me.sound("knock_wood", nil, { vol = 0.35, pitch = 1.35 }) Haptics.pulse(0.15 + 0.3 * k, 0.5 * k, 0.07) Camera.kick(-0.35 * k, 0, 0.25 * k)
	elseif n == "hum" then Me.sound("sparkle", nil, { vol = 0.3, pitch = 0.8 })
	elseif n == "perfect" or n == "spark" then
		Viewmodel.glow(if n == "perfect" then 1.5 * k + 0.3 else k, 0.45)
		Me.sound("sparkle", nil, { vol = 0.35 + 0.3 * k, pitch = 0.95 + 0.4 * k })
		if n == "perfect" then Haptics.pulse(0.2, 0.7, 0.12) end
		if sparks then sparks:Emit(math.floor((if n == "perfect" then 26 else 10) * k)) end
	elseif n == "raise" or n == "lower" then Me.sound("paper", nil, { vol = 0.18, pitch = 1.3 }) end
	Viewmodel.event:Fire("trick", n)
end
-- ── one frame ───────────────────────────────────────────────────────────────────────────────────────────────
local function happen(a: any, from: number, to: number)
	for _, e in a.def.ev or {} do
		if e[1] >= from and e[1] < to then
			if e[2] == "whoosh" then Me.sound("flick", nil, { vol = 0.45, pitch = if a.name == "chop" then 0.62 else 0.95 }) end
			if e[2] == "pat" then Me.sound("knock_wood", nil, { vol = 0.1, pitch = 1.8 }) end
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
			a.sizeTo = 0.84 + 0.3 * math.random()
			a.speed = (a.pace or a.speed) * (0.93 + 0.14 * math.random())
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
	if b.speed > 6 or chargeGoal > 0 or Controls.context ~= "play" then Viewmodel.wake() end
	if idle > nextFidget and right.held == Poses.held.wand then
		nextFidget = 8 + math.random() * 9
		Viewmodel.dream()
	end
	-- the wand's own performance
	local fine = right.fine
	local mine = trick ~= nil and fine ~= nil and right.prop ~= nil and right.held == Poses.held.wand
	if right.tool and not (fistX and #fistX >= 5) then handle() elseif trick and not trick.ready then trick.ready = trick:prepare() end -- one finger a frame: never a hitch
	if mine and trick.ready then
		if looking and (b.speed > 9 or Controls.context ~= "play" or b.down > 0) then Viewmodel.inspect(false) end
		for _, e in trick:step(dt) do tricked(e) end
		if trick:busy() or looking then idle = 0 end
	end
	mine = mine and trick.ready
	-- lag behind the view, lean with the body, keep step
	local bob = 0.35 + 0.65 * Settings.get("bob")
	sway.goal = V3(math.clamp(Camera.swayX * 0.05, -0.3, 0.3), math.clamp(-Camera.swayY * 0.05, -0.22, 0.22), 0) * bob
	local sw = Maths.stepSpring(sway, dt)
	drift.goal = V3(math.clamp(-b.side * 0.008, -0.09, 0.09), if b.grounded then 0 else 0.09, math.clamp(b.ahead * 0.006, -0.06, 0.08))
	local dr = Maths.stepSpring(drift, dt)
	local phase, amp, run = b.stride.phase, b.stride.amp * bob, b.run
	local two = (phase % 2) * math.pi
	carry:step(dt, { phase = phase, amp = b.stride.amp, run = run, ahead = b.ahead, side = b.side, grounded = b.grounded, bob = bob })
	riding:step(dt, view, b.speed)
	if riding.k > 0.05 then carry.still = 0 end -- nobody shifts his weight on a gallop
	local hangs = carry:light(dt, act ~= nil or #layers > 0 or riding.k > 0.05) + riding.hang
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
		local along = side == 1 and d and not d.R and d.S or nil -- the other hand goes with the body
		if keys and not (side == -1 and h.prop) then pose = Motion.track(Poses, keys, d.dur, act.t, pose, if side == 1 then d.absR else d.absL, s[1], d.firm) end
		if along then pose = Motion.track(Poses, along, d.dur, act.t, pose, false, s[1]) end
		if keys and d.loop then -- work has no two strokes alike
			act.size = (act.size or 1) + ((act.sizeTo or 1) - (act.size or 1)) * math.min(1, dt * 4)
			local rest = Poses.right[h.held.kind]
			if not d.absR then for i = 1, 9 do pose[i] = rest[i] + (pose[i] - rest[i]) * act.size end end
		end
		for i, l in layers do
			local full = side == -1 and h.prop ~= nil and l.def.absL -- a hand with something in it moves with it from where it is
			local lk = if side == 1 then l.def.R elseif full then l.def.H else l.def.L
			local under = pose
			if lk then pose = Motion.track(Poses, lk, l.def.dur, l.t, pose, if side == 1 then l.def.absR else l.def.absL and not full, s[2 + i % 2])
				if l.force and pose ~= under then for q = 1, 9 do pose[q] = under[q] + (pose[q] - under[q]) * l.force end end -- a graze or a blow
			end
		end
		local cur = h.cur
		if not cur then
			cur = table.clone(pose)
			h.cur = cur
		end
		h.motion = h.motion or Motion.new()
		h.motion:step(cur, pose, dt, busy or #layers > 0)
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
		else -- it carries something: Feel/Carry. A lantern swings by itself and is carried more quietly; looking at a wand or a trick is work
			h.free = (h.free or 1) + ((if inUse or along or (side == 1 and (looking or trick and trick:busy())) then 0.12 elseif h.held.hang then 0.55 else 1) - (h.free or 1)) * Maths.damp(9, dt)
			carry:add(p, side, h.free, h.held.hang)
		end
		if not (empty and not inUse) then
			h.steady = (h.steady or 0) + ((if act or #layers > 0 then 0.6 else 0) - (h.steady or 0)) * Maths.damp(8, dt)
			riding:add(p, side, h.held.hang, h.steady)
		end
		-- a spell held: Feel/Hold. It comes in once the hand has arrived, and goes out as it is let go
		local held = act and act.def.hold and not act.stopping and act.t >= act.def.hold and Hold.knows[act.name]
		if held then h.held4, h.heldAs = (h.held4 or 0) + dt, act.name end
		h.heldK = Maths.approach(h.heldK or 0, if held then 1 else 0, dt / (if held then 0.3 else 0.14))
		if h.heldK > 0 then
			if not held then h.held4 += dt end
			Hold.add(p, side, h.heldAs, h.held4, Maths.smooth(h.heldK))
		else h.held4 = 0 end
		local ease = Maths.smooth(h.up)
		p[1] = p[1] * aspect + (sw.X + dr.X) * side + Maths.noise(clock * 0.35, side + 5) * 0.012
		p[2] += sw.Y + dr.Y + breath + Camera.dip * 0.45 - (1 - ease) * 1.7 - (1 - shown) * 1.8 - lower * 0.35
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
		-- which hand is this: the fine one, or the old one with its tools
		local isFine = side == 1 and mine and not (d and d.absR)
		local isTool = not isFine and h.tool ~= nil
		local now = if isFine then 2 elseif isTool then 1 else 0
		if h.now ~= now then
			h.now = now
			showFine(h.fine, isFine)
			showFine(h.tool, isTool)
			h.rig.model.Parent = if now > 0 then nil else folder
		end
		local grip
		if isFine then
			local q = Poses.right.wand
			local o = trick:pose({ x = p[1] - q[1], y = p[2] - q[2], z = p[3] - q[3], rx = p[4] - q[4] + 0.75 * (p[7] - q[7]), ry = p[5] - q[5] + 0.6 * (p[8] - q[8]), rz = p[6] - q[6] + 0.6 * (p[9] - q[9]), lx = math.clamp(pose[1] - cur[1], -0.5, 0.5), ly = math.clamp(pose[2] - cur[2], -0.5, 0.5), lz = math.clamp(pose[3] - cur[3], -0.5, 0.5) }) -- l = where the shoulder already is
			local more = V3(o.pinch.X * (wide - 1), o.pinch.Y * (wide - 1), 0) -- the hand keeps its place on the screen when the view widens
			moveFine(h.fine, view * CF((o.root.Position + more) * K), o.pose)
			right.wandAt = view * CF((o.wand.Position + more) * K) * o.wand.Rotation
			right.lit = o.glow
			trail.Enabled = not o.held
			grip = right.wandAt
		elseif isTool then
			local kind = h.held.kind
			grip = poseFine(h.tool, p, side, view, wide, (h.prop ~= nil and (kind == "haft" or kind == "bell" or kind == "lantern" or kind == "mug")) or side == -1 and two2 ~= nil and h.prop == nil, if side == -1 and two2 and rightGrip and right.prop and not h.prop then { rightGrip * CF(0, -two2[3] * K, 0), Hands.firm(two2, act.t) } else nil)
		else
			h.rig:apply(Hands.apply(h.rig, p, side, view, K, wide))
			grip = h.rig.world.Grip
		end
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
				swing = A(math.clamp(a.X + hangs.X, -0.6, 0.6), 0, math.clamp(a.Z + hangs.Z, -0.6, 0.6))
			elseif d and d.turn and side == 1 and not isFine then
				local k = Maths.smooth((act.t - 0.2) / 0.4)
				grip *= A(0, 0, (math.sin(clock * 0.9) * 1.1 + 0.3) * k) -- rolls it to catch the light along the grain
			end
			h.prop:apply(if isFine then right.wandAt else Hands.propAt(h.held, h.prop, grip, side, K, view, swing))
			if h.tipAt or h.prop.world.Tip then
				local at = if h.tipAt then h.prop.world.Root * (h.tipAt * K) else h.prop.world.Tip.Position
				-- the hands are drawn small and near: the same point on screen at its true distance
				tipWorld = view.Position + (at - view.Position) / K
				local g = math.clamp(chargeNow * (0.85 + 0.15 * math.sin(clock * 31)) + flash + (if isFine then 0.5 * (right.lit or 0) else 0), 0, 2)
				glowBall.Transparency = if g > 0.03 then 0.15 else 1
				glowBall.CFrame = CF(at)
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
	local near = if mine then Maths.smooth(trick.look) else 0
	ember.Enabled = near > 0.02
	if near > 0.02 then
		lookAnchor.CFrame = view * CF(-0.5 * K, 0.9 * K, -0.7 * K)
		ember.Brightness = 0.9 * near
	end
	if trick and mine then Camera.setFov("trick", if trick:busy() then 2.5 else nil) sparks.Color = ColorSequence.new(tipColor:Lerp(Color3.new(1, 1, 1), 0.3)) trail.Color = sparks.Color else trail.Enabled = false end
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
		task.delay(0.7, function() -- server/Customers GRAB: their fingers are round it
			if giving ~= id then return end
			autoWand = nil
			Viewmodel.give()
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
	sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime, sparks.Speed, sparks.SpreadAngle = NumberRange.new(0.3, 0.8), NumberRange.new(0.5, 2.2), Vector2.new(180, 180)
	sparks.Acceleration, sparks.Drag, sparks.Rate, sparks.LightEmission, sparks.LightInfluence = V3(0, -2.4, 0), 1.5, 0, 1, 0
	sparks.Parent = glowBall
	-- a wand in the air draws a line of light in the colour of its heart
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V3(0, 0.022, 0), V3(0, -0.022, 0)
	a0.Parent, a1.Parent = glowBall, glowBall
	trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime, trail.MinLength, trail.FaceCamera, trail.LightEmission, trail.LightInfluence, trail.Enabled = 0.22, 0.01, true, 1, 0, false
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	trail.Parent = glowBall
	ember = Instance.new("PointLight") -- a wand held to the eye is lit from beside the eye, or it would be a dark stick
	ember.Color, ember.Range, ember.Brightness, ember.Enabled = Color3.fromRGB(255, 214, 165), 5, 0, false
	glowLight = Instance.new("PointLight")
	glowLight.Enabled = false
	glowLight.Parent = glowAnchor
	lampAnchor = anchorPart("LanternLight", folder)
	lookAnchor = anchorPart("LookLight", folder)
	ember.Parent = lookAnchor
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
-- the body jumps, lands, steps aside: the arms hear of it, whatever else they are doing
function Viewmodel.body(name, opts)
	if riding.k > 0.3 then return end -- the saddle does the moving
	opts = opts or {}
	opts.body = true
	Viewmodel.play(name, opts)
end
function Viewmodel.start()
	Controls.jumped:Connect(function() Viewmodel.body("jump") end)
	Controls.landed:Connect(function(speed) if (speed or 0) > 9 then Viewmodel.body("land", { force = math.clamp((speed or 0) / 46, 0.35, 1.25) }) end end)
	Controls.pressed:Connect(function(action)
		if Controls.context ~= "play" then return end
		if action == "Dodge" then
			task.delay(0.03, function() -- did he? it is refused in the air and too soon after the last
				local v = Controls.motion.velocity
				if Vector3.new(v.X, 0, v.Z).Magnitude < 22 then return end
				local side = Camera.cframe:VectorToObjectSpace(v).X
				Viewmodel.body("sidestep", { take = if side < -11 then 2 elseif side > 11 then 3 else 1 })
			end)
		end
		if action == "Flick" then Viewmodel.flick() elseif action == "Inspect" then Viewmodel.inspect() elseif action == "Dodge" or action == "Cast" or action == "Ward" then if looking then Viewmodel.inspect(false) end end
	end)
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
