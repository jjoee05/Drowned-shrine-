--!nonstrict
-- The townsfolk and Ambrose. Anims: see _human.luau. Owner: people.
-- ATTRIBUTES: Held = none | wand | papers | purse (put something in the right hand; attr Color on it: Look.colors.wand).
-- TELLS drawn here: NoShadow, Gloves, HiddenMark (hooked V on the back of the left hand; shows when the cuff rides up: offer, take, point, cuff tug), WrongEyes, WrongHands,
--   StillChest (no breath, no sway), LateBlink (left lid lags), MothCloak, FrostBreath, SmellSmoke, BurntFootprints. (NoReflection, HumBell, CandleBlue are the tools' business.)
local Human = require("./_human")
require("./_acts") -- how the light and the road show on people (cast)
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, max, min, pi = math.sin, math.cos, math.max, math.min, math.pi
local UP = Vector3.new(0, 1, 0)

local BODY = {
	slim = { girth = 0, tall = 0, torso = 0 },
	stout = { girth = 1, tall = -0.04, torso = 0, stance = 1.25, sway = 1.35, energy = 0.9 },
	tall = { girth = 0, tall = 0.26, torso = 0.1, neckUp = 0.05, lean = -0.05, neck = -0.08, stride = 1.12 },
	small = { girth = 0, tall = -0.34, torso = -0.13, energy = 1.25, bounce = 1.3, stride = 0.85 },
}
local FIDGET = { "chin", "hands", "crane", "toes", "cuff" }

-- fills in the derived groups if somebody handed us a bare Look (Looks.finish does the same on the server)
local function complete(rig)
	local g = rig.look.groups or {}
	local fit = g.body == "stout" and "stout" or "slim"
	local want = {
		fit = g.outfit and g.outfit .. "_" .. fit,
		cape = g.cloak and g.cloak ~= "none" and g.cloak .. "_" .. fit or nil,
		face = g.head and g.nose and g.head .. "_" .. g.nose,
		hairtop = (not g.hat or g.hat == "none") and g.hair or nil,
		lips = (not g.beard or g.beard == "none") and ((not g.head or g.head == "long") and "bare" or "bare_" .. g.head) or nil,
		stache = g.beard and g.beard ~= "none" and (g.beard == "braided" and "curl" or "full") or nil,
		brow = g.brow or "soft",
	}
	for k, v in want do
		if v and g[k] ~= v then rig:showGroup(k, v) end
	end
end
local function each(rig, fn)
	for _, n in rig.d.order do
		for _, p in rig:pieces(n) do fn(p) end
	end
end

-- what a trade keeps in its left hand (the right is for business). foot = studs from grip to ferrule, or nil if it never touches the floor
local TOOL = {
	shepherd = { foot = 2.3 }, lamplighter = { foot = 2.3 }, ratcatcher = { foot = 2.3 }, sweep = { foot = 2.3 }, coachman = { lean = -0.12 },
	midwife = { hang = true }, schoolmaster = { hang = true, low = true }, clerk = { hug = true },
}
local function hold(rig, m, extra, trade)
	m.rightBusy, m.leftBusy, m.busyArms, m.busyHand = false, false, nil, {}
	local stick = extra == "staff" and "R" or (extra == "cane" or extra == "staffL") and "L"
	local tall = extra == "staff" or extra == "staffL" -- a staff is held at the chest, a cane at the hip
	if stick then
		local right = stick == "R"
		local function free(c) return not (right and (c.T_anim or false)) end
		m[right and "rightBusy" or "leftBusy"] = true
		m.busyArms = function(T, c)
			local a = c.m.anim
			local use = not (right and (a == "offer" or a == "take" or a == "flick" or a == "cast" or a == "wave" or a == "point" or a == "work" or a == "down")) and a ~= "down" and a ~= "sit"
			m.stickUp = use
			if not use then return end
			-- the stick is planted a little ahead; while walking it swings and plants once per stride
			local k = c.m.phase * 2 * pi + (right and pi or 0)
			local mv = Human.ss(0.25, 2.2, c.s.speed or 0)
			local z = -0.6 - 0.28 * cos(k) * mv
			Human.hand(T, stick, tall and 0.30 or 0.16, tall and -0.42 or -0.9, z, 0.8, -0.7, 0.6)
			Human.wrist(T, stick, 0, 0, 0.92)
			m.stickLift = max(0, sin(k)) * 0.22 * mv
			m.stickLean = -0.16 * cos(k) * mv - 0.05
		end
	elseif extra == "basket" then
		m.leftBusy = true
		m.busyArms = function(T, c)
			if c.m.anim == "down" then return end
			Human.hand(T, "L", 0.02, -0.72, -0.62, 1, -0.3, 0.4) -- hooked over the forearm
			Human.wrist(T, "L", 0.1, 0.2, 0.85)
		end
	end
	local tool = trade and TOOL[trade]
	m.tool = tool
	if tool then
		m.leftBusy = true
		m.busyArms = function(T, c)
			local a = c.m.anim
			m.toolUp = a ~= "down" and a ~= "sit"
			if not m.toolUp then return end
			if tool.hug then
				Human.hand(T, "L", 0.0, -1.0, -0.62, 1, -0.4, 0.5)
				Human.wrist(T, "L", 0.1, 0.5, 0.7)
			elseif tool.hang then
				if tool.low then Human.hand(T, "L", 0.12, -1.22, -0.3, 0.6, -0.1, 1) else Human.hand(T, "L", 0.12, -0.86, -0.6, 1, -0.3, 0.4) end
				Human.wrist(T, "L", 0.1, 0.2, 0.9)
			else
				local k, mv = c.m.phase * 2 * pi, Human.ss(0.25, 2.2, c.s.speed or 0)
				Human.hand(T, "L", 0.3, tool.foot and -0.5 or -0.72, -0.62 - 0.22 * cos(k) * mv, 0.8, -0.7, 0.6)
				Human.wrist(T, "L", 0, 0, 0.95)
				m.stickLift, m.stickLean = max(0, sin(k)) * 0.22 * mv, -0.12 * cos(k) * mv + (tool.lean or -0.02)
			end
		end
	end
	if extra == "satchel" then m.skirtRest = 0.12 end
end

local function after(rig, s, c)
	local m, g, set, tells = rig.mem, rig.look.groups or {}, c.set, s.tells
	local t, scale = c.t, rig.scale
	local bones = rig.d.bones
	-- things in the hands
	if g.extra == "staff" or g.extra == "cane" or g.extra == "staffL" then
		local k = g.extra == "staff" and "R" or "L"
		local hand = m["hand" .. k]
		local off = bones["Grip" .. k].off.Position
		if m.stickUp then
			local lean = m.stickLean or 0
			local want = ANG(pi / 2 + lean, 0, k == "R" and -0.03 or 0.04) -- its long axis is Z; stand it up
			local at = hand * off
			local foot = if g.extra == "staffL" then 2.35 * 1.03 elseif k == "R" then 2.3 else 1.45
			local slide = (at.Y - foot - (m.stickLift or 0)) -- slide through the fist until the ferrule meets the floor
			set("Grip" .. k, CF(hand.Rotation:Inverse() * (UP * -slide)) * Human.upright(hand, off, want))
		else
			set("Grip" .. k, ANG(0.25, 0, 0))
		end
	elseif g.extra == "basket" then
		local a, b = Human.pend(m, "bsk", c.dt, m.acc.Z * 0.02 + m.vel.Z * 0.02, -m.acc.X * 0.02 + 0.5 * sin(c.m.phase * 2 * pi) * 0.12 * c.moving, 6.5, 0.12)
		set("GripL", Human.upright(m.handL, bones.GripL.off.Position, ANG(a, 0, b)))
	end
	local tool = m.tool
	if tool then
		local off, hand = bones.GripL.off.Position, m.handL
		if not m.toolUp then
			set("GripL", ANG(0.25, 0, 0))
		elseif tool.hang then
			local a, b = Human.pend(m, "toolP", c.dt, m.acc.Z * 0.02 + m.vel.Z * 0.02, -m.acc.X * 0.02 + 0.06 * sin(c.m.phase * 2 * pi) * c.moving, 6.5, 0.12)
			set("GripL", Human.upright(hand, off, ANG(a, 0, b)))
		elseif tool.hug then
			set("GripL", Human.upright(hand, off, ANG(0.1, 0, 0.03)))
		else
			local want = ANG(pi / 2 + (m.stickLean or 0), 0, 0.04)
			local slide = tool.foot and (hand * off).Y - tool.foot - (m.stickLift or 0) or 0
			set("GripL", CF(hand.Rotation:Inverse() * (UP * -slide)) * Human.upright(hand, off, want))
		end
	end
	if m.heldNow == "papers" then
		set("GripR", Human.upright(m.handR, bones.GripR.off.Position, ANG(-0.35, 0, 0.05)))
	elseif m.heldNow == "purse" then
		local a, b = Human.pend(m, "prs", c.dt, m.acc.Z * 0.03, -m.acc.X * 0.03 + 0.05 * sin(t * 2), 8, 0.15)
		set("GripR", Human.upright(m.handR, bones.GripR.off.Position, ANG(a, 0, b)))
	elseif g.extra ~= "staff" then
		-- somebody trying a wand holds it along the arm, between finger and thumb, and it points where day_swish says; else it lies across the hand as it always did
		local d, k = m.wandDir, m.wandK or 0
		set("GripR", if d and k > 0.001 then CFrame.identity:Lerp(Human.upright(m.handR, bones.GripR.off.Position, CFrame.lookAt(Vector3.zero, d, if math.abs(d.Y) > 0.97 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0))), k) else CFrame.identity)
	end
	-- the mark hides under the cuff until the sleeve rides up
	if tells.HiddenMark then
		local k = c.T.markShow or 0
		m.mk = (m.mk or 0) + (k - (m.mk or 0)) * min(1, c.dt * 6)
		local p = rig.pose.HandL
		if p then rig.pose.HandL = CF(0, (0.1 - 0.13 * m.mk) * scale, 0) * p end
	end
	-- moths
	if g.moth then
		for i = 1, 3 do
			local f = (t * 0.13 + i * 0.37) % 1
			local fly = Human.pulse(f, 0.55, 0.62, 0.9, 0.98)
			local flap = sin(t * 38 + i) * fly + 0.25 * sin(t * 1.4 + i)
			local a = f * 20 + i * 2
			set("Moth" .. i, CF(0.55 * sin(a) * fly, (0.35 + 0.3 * sin(a * 1.7)) * fly, (0.35 + 0.3 * cos(a)) * fly) * ANG(0, 0.7 * flap, 0.5 * i + a * fly))
		end
	end
	-- breath that smokes, or a coat that smoulders
	if g.puff then
		local frost = tells.FrostBreath
		for i = 1, 3 do
			local u = ((frost and t * 0.28 or t * 0.35) + (i - 1) * (frost and 0.06 or 0.333)) % 1
			local base = bones["Puff" .. i].pos
			local from
			if frost then
				from = c.head * V3(0, 0.12, -0.55) + c.head.LookVector * (u * 1.5) + V3(0.07 * i - 0.14, u * u * 0.5, 0)
			else
				from = c.chest * V3(0.3 * (i - 2), 1.1, 0.35) + V3(0.12 * sin(u * 7 + i), u * 1.5, 0.1 * sin(u * 5))
			end
			local vis = Human.pulse(u, 0, 0.08, frost and 0.16 or 0.3, frost and 0.5 or 0.95)
			set("Puff" .. i, CF(from - base) * ANG(u * 2 + i, u * 3, i))
			for _, p in rig:pieces("puff" .. i) do p.Transparency = 1 - 0.42 * vis end
		end
	end
	-- scorched prints stay where the foot was
	if g.prints then
		m.prints = m.prints or { n = 0 }
		for _, k in { "R", "L" } do
			local f = m.foot[k]
			local w = s.root * V3(0, 0, 0)
			local key = "pp" .. k
			local fw = V3(f.p.X, w.Y, f.p.Z)
			if (fw - (m[key] or V3(1e5, 0, 0))).Magnitude > 1.1 and not f.st then
				m[key] = fw
				m.prints.n = m.prints.n % 4 + 1
				m.prints[m.prints.n] = CF(fw) * s.root.Rotation
			end
		end
		for i = 1, 4 do
			local w = m.prints[i]
			rig.pose["Print" .. i] = w and s.root:ToObjectSpace(w) or CF(0, -3, 0)
		end
	end
end

local function setup(rig, s)
	local m, g = rig.mem, nil
	complete(rig)
	g = rig.look.groups
	local tells = s.tells or {}
	local colors = rig.look.colors or {}
	local function show(k, v) if g[k] ~= v then rig:showGroup(k, v) end end
	show("glove", tells.Gloves and "on" or nil)
	show("mark", tells.HiddenMark and "on" or nil)
	show("fingers", tells.WrongHands and "wrong" or nil)
	if tells.MothCloak and not g.cape then
		show("cloak", "short")
		complete(rig)
	end
	show("moth", tells.MothCloak and ((g.cloak == "long" or g.cloak == "hood") and "on" or "short") or nil)
	show("puff", (tells.FrostBreath or tells.SmellSmoke) and "on" or nil)
	show("prints", tells.BurntFootprints and "on" or nil)
	show("slit", tells.WrongEyes and "on" or nil)
	if tells.SmellSmoke then rig:setColor("puff", "#4a4550") end
	if tells.Gloves then rig:setColor("hand", "#2c2a33") elseif not colors.hand and colors.skin then rig:setColor("hand", colors.skin) end
	if tells.WrongEyes then rig:setColor("eyes", "#8f5cc0") end
	if tells.NoShadow then each(rig, function(p) p.CastShadow = false end) end
	-- how this body moves
	local P = { after = after, fidgets = FIDGET }
	for k, v in BODY[g.body or "slim"] or BODY.slim do P[k] = v end
	if g.hat and g.hat ~= "none" and g.hat ~= "hood" and g.hat ~= "bonnet" then P.fidgets = { "chin", "hat", "hands", "crane", "toes", "cuff" } end
	if g.beard == "long" or g.beard == "braided" then table.insert(P.fidgets, "chin") end
	if tells.StillChest then
		P.breath, P.sway, P.fidgets = 0, 0.12, { "cuff" }
	end
	if g.outfit == "dress" then P.stride, P.swing = 0.85, 0.7 end
	setmetatable(P, { __index = rig.mem.basePersona })
	m.persona = P
	hold(rig, m, g.extra, g.trade)
	if g.outfit == "dress" then m.skirtRest = 0.2 end
	m.tellKey = s.tells
	m.itemsRef = rig.items
end

local base = {}
local animate = Human.new(base)
return function(rig, s, t, dt)
	local m = rig.mem
	m.basePersona = m.basePersona or base
	if m.itemsRef ~= rig.items or m.tellKey ~= s.tells then setup(rig, s) end
	local held = s.attr("Held") or "none"
	if held ~= m.heldNow then
		m.heldNow = held
		m.held = held ~= "none"
		rig:showGroup("held", held)
		if s.tells.NoShadow then each(rig, function(p) p.CastShadow = false end) end
		m.itemsRef = rig.items
	end
	animate(rig, s, t, dt)
end
