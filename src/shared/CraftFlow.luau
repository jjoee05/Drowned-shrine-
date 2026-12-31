--!nonstrict
-- HOW ONE PICTURE OF THE BENCH BECOMES THE NEXT. Jamie, 31 Dec: the wand making "looks glitchy". Between the walk (CraftWalk) and a hand game (CraftPlay) things used to be there in one frame and gone in the next: the lathe, a hand, a knife, a light.
-- Now nothing appears and nothing vanishes: the hand that has the wand carries it and lays it down; the hand that wants it comes and takes it; tools come and go in a hand; what stands on the bench slides on and off it; light and small pieces fade.
-- Pure: no Roblox services. Used by client/CraftStage, checked by tools/glitch. Owner: hands.
--   Flow.between(a, b, k, S) → o      a = the picture that was, b = the one that is coming (both as CraftStage draws them, in the world), k = 0..1 (time, not eased), S = studs to a unit
--   Flow.kit(walk, o, byHand)            what stands at a station whether it is used or not
--   Flow.LEN                          seconds a change takes
local V3, CF = Vector3.new, CFrame.new
local clamp, max, min = math.clamp, math.max, math.min
local Flow = { LEN = 1.05 }
local TOOL = { hammer = true, iron = true, gouge = true, knife = true, plume = true, rag = true }
local LATHE = CF(0, 0, 1.1) -- CraftCarve: AXIS
local function ease(k) k = clamp(k, 0, 1) return k * k * k * (k * (6 * k - 15) + 10) end
local function part(k, a, b) return ease((k - a) / (b - a)) end
local function frame(h) return CF(h.wrist.Position) * h.wrist.Rotation * h.pose.Hand.Rotation end
local function moved(h, M) return { wrist = M * h.wrist, pose = h.pose } end
local function mixed(x, y, k)
	local pose = {}
	for n, c in y.pose do pose[n] = if x.pose[n] then x.pose[n]:Lerp(c, k) else c end
	return { wrist = x.wrist:Lerp(y.wrist, k), pose = pose }
end
local function slack(h, k) -- the fingers let go: 0 = as they are, 1 = open
	if k < 0.01 then return h end
	local pose = {}
	for n, c in h.pose do pose[n] = if n == "Hand" or n == "Forearm" then c else c:Lerp(CF(), k * 0.5) end
	return { wrist = h.wrist, pose = pose }
end
local function palm(h, side, S) return (frame(h) * CF((if side == "left" then 0.25 else -0.25) * S, 0, -0.68 * S)).Position end
-- is the wand in this hand?
local function has(h, side, wand, S)
	if not h or not wand then return false end
	local q = wand:Inverse() * palm(h, side, S) / S
	return V3(q.X, q.Y, 0).Magnitude < 0.42 and q.Z < 0.7 and q.Z > -3
end
-- how far down (and to its own side) a thing must go to be out of the picture
local function gone(o, pts, side, S, more)
	local cam, half = o.cam, math.tan(math.rad(o.fov) / 2)
	local need = 0
	for _, p in pts do
		local q = cam:Inverse() * p
		need = max(need, q.Y + half * max(-q.Z, 0.5 * S) * 1.05 + (more or 0.45) * S)
	end
	return cam:VectorToWorldSpace(V3(if side == "left" then -0.4 elseif side == "right" then 0.4 else 0, -1, 0.1)) * need
end
local function ends(h, side, S) local f = frame(h) return { f.Position, palm(h, side, S), (f * CF(0, 0, -1.55 * S)).Position } end

function Flow.kit(walk, o, byHand) -- byHand = the wood is turned by the player: the old film's knife and shavings are not wanted
	if byHand then
		for i = 1, 6 do o.props["ribbon" .. i] = nil end
		o.props.knife = nil
	end
	if o.t and o.t < walk.STEP.core[1] - 1.1 and not o.props.lathe then o.props.lathe = { cf = walk.origin * CF((Flow.LATHE or LATHE).Position * walk.S) } end
	-- between two stations the lamps are far apart: the wand itself gives a little light on the way, so that nobody walks through the dark
	if not o.lamp and o.station and o.props.wand and (o.runeHot or 0) < 0.02 and not ((o.core or 0) > 0 and (o.t or 0) < walk.STEP.core[2]) then
		local off = math.abs(o.station - math.floor(o.station + 0.5)) * 2
		local last = math.clamp((o.station - 2.2) / 0.6, 0, 1) -- the desk has no lamp of its own till its candles burn
		local b = math.max(0.9 * off, 1.3 * last)
		if b > 0.05 then o.lamp = { p = o.props.wand.cf.Position + Vector3.new(0, 0.5, 0) * walk.S + (o.cam.Position - o.props.wand.cf.Position) * 0.2, color = Flow.WARM or { 1, 0.72, 0.4 }, b = b } end
	end
	-- the desk's own light is up before you get there, as bright as it will be for the spell
	if o.station and o.station > 2.15 and not o.dim then o.dim = 1 + 0.8 * math.clamp((o.station - 2.15) / 0.5, 0, 1) end
	return o
end

-- two pictures of one game in a row: did the wood or the eye leap from one to the other? Then it wants a change of its own, a short one
-- how fast the eye was going, kept with the picture for the change that may start from it
function Flow.keep(was, o, dt)
	if not was or not was.cam or dt <= 0 then return end
	local v = (o.cam.Position - was.cam.Position) / dt
	o.cv = if v.Magnitude < 12 * 4 then v else nil
end
-- a game wakes up slowly when the hands have just got there. t = seconds since it is the player's
function Flow.wake(t) return math.clamp(0.15 + 0.85 * t / 0.4, 0.15, 1) end
function Flow.leaps(x, y, S)
	if not x or not y or not x.props.wand or not y.props.wand then return false end
	local a, b = x.props.wand.cf, y.props.wand.cf
	if x.cut ~= y.cut then return true end -- the game says it itself: the hands take hold in another way now
	if (x.props.gouge == nil) ~= (y.props.gouge == nil) or (x.props.hammer == nil) ~= (y.props.hammer == nil) then return true end -- a tool is put down, another taken up
	return (a.Position - b.Position).Magnitude > 0.22 * S or ((a * CF(0, 0, -2 * S)).Position - (b * CF(0, 0, -2 * S)).Position).Magnitude > 0.5 * S or (x.cam.Position - y.cam.Position).Magnitude > 0.035 * S
end
-- light does not blink: it comes up quickly and dies slowly. mem = a table of the caller's
function Flow.light(mem, o, dt)
	local l = o.lamp
	if not l then mem.b = nil return end
	local was = mem.b or l.b
	mem.b = was + (l.b - was) * (1 - math.exp(-dt * (if l.b > was then 16 else 6)))
	mem.p = if mem.p and (mem.p - l.p).Magnitude < 40 then mem.p:Lerp(l.p, 1 - math.exp(-dt * 14)) else l.p
	o.lamp = { p = mem.p, b = mem.b, color = l.color }
end

local NUM = { "core", "sealed", "rune", "runeHot", "heat", "blow", "smoky", "station", "oil", "paleK" }
local DEFAULT = { smoky = 0, blow = 0, heat = 0, station = 0, oil = 0, paleK = 1, core = 0, sealed = 0, rune = 0, runeHot = 0 }
function Flow.between(a, b, k, S, inside) -- inside = between two parts of the same game: its loose pieces are the same ones, they never go away
	local o = table.clone(b)
	local e = ease(k)
	local from = if a.cv then a.cam + a.cv * 0.22 * (1 - math.exp(-k * Flow.LEN / 0.22)) else a.cam -- an eye that was on its way runs out, it does not stop dead
	o.cam, o.fov = from:Lerp(b.cam, e), a.fov + (b.fov - a.fov) * e
	for _, n in NUM do
		local x, y = a[n] or DEFAULT[n], b[n] or DEFAULT[n]
		if type(x) == "number" and type(y) == "number" and (a[n] or b[n]) then o[n] = x + (y - x) * e end
	end
	if a.dim or b.dim then o.dim = (a.dim or 1) + ((b.dim or 1) - (a.dim or 1)) * e end
	if a.flames and b.flames then o.flames = {} for i, x in b.flames do o.flames[i] = (a.flames[i] or 0) + (x - (a.flames[i] or 0)) * e end end
	-- the wood. On the lathe it is drawn by the game (turn): that begins while the hand still covers the grip, and ends under the turned wood that fades from it
	local late = if b.turn and not a.turn then 0.3 elseif a.turn and not b.turn then 0.2 else 0.5
	for _, n in { "bark", "pale", "turn" } do o[n] = (if k < late then a else b)[n] end
	-- ── the wand and who has it ──
	local wa, wb = a.props.wand.cf, b.props.wand.cf
	local ha, hb = nil, nil
	local function busy(o_) for n in TOOL do local p = o_.props[n] if p and (p.show or 1) > 0.01 and o_.right and (frame(o_.right).Position - p.cf.Position).Magnitude < 2.6 * S then return true end end return false end -- a hand with a tool in it has no wand
	if (wa.Position - wb.Position).Magnitude > 0.25 * S or (wa.LookVector - wb.LookVector).Magnitude > 0.2 then -- else it stands where it stood: the hands may do as they please
		for _, side in { "left", "right" } do
			if not ha and has(a[side], side, wa, S) and not (side == "right" and busy(a)) then ha = side end
			if not hb and has(b[side], side, wb, S) and not (side == "right" and busy(b)) then hb = side end
		end
		if hb == "right" and has(a.right, "right", wa, S) and not busy(a) then ha = "right" end
	end
	local far = (wa.Position - wb.Position).Magnitude > 14 * S
	local t0, t1 = 0, 1
	if ha and not hb then t1 = 0.62 elseif hb and not ha then t0 = 0.4 end
	local function wand(q) return if far then wb else wa:Lerp(wb, part(q, t0, t1)) end
	local W = wand(k)
	o.props = {}
	for n, p in b.props do o.props[n] = p end
	o.props.wand = { cf = W, world = b.props.wand.world }
	if o.turn then o.turn = table.clone(o.turn) o.turn.cf = W if b.turn and not a.turn then o.turn.k = 1 + (b.turn.k - 1) * part(k, late, 1) end end
	-- ── the hands, and what is in them ──
	local function near(h, p) return (frame(h).Position - p.cf.Position).Magnitude < 2.6 * S end
	local own = {} -- props that go with a hand here
	for _, side in { "right", "left" } do
		local x, y = a[side], b[side]
		local ta, tb = {}, {}
		for n in TOOL do
			local p, q = a.props[n], b.props[n]
			if p and q and (p.cf.Position - q.cf.Position).Magnitude < 0.05 * S then continue end -- it lies where it lay, whoever has a hand on it
			if side == "right" then
				if p and x and (p.show or 1) > 0.01 and near(x, p) then ta[n] = p end -- what lies in the fire or on the bench is in nobody's hand
				if q and y and (q.show or 1) > 0.01 and near(y, q) then tb[n] = q end
			end
		end
		local same = true
		for n in ta do if not tb[n] then same = false end end
		for n in tb do if not ta[n] then same = false end end
		local function leave(h, tools, at, to, from) -- → the hand on its way out, its tools with it
			local q = part(k, at, to)
			local M = CF(gone(o, ends(h, side, S), side, S) * q)
			for n, p in tools do own[n] = true local c = table.clone(p) c.cf = M * p.cf o.props[n] = if q < 0.999 then c else nil end
			return if q < 0.999 then moved(h, M) else nil
		end
		local function come(h, tools, at, to)
			local q = 1 - part(k, at, to)
			local M = CF(gone(o, ends(h, side, S), side, S) * q)
			for n, p in tools do own[n] = true local c = table.clone(p) c.cf = M * p.cf o.props[n] = if q < 0.999 then c else nil end
			return if q < 0.999 then moved(h, M) else nil
		end
		local r = nil
		if ha == side and hb == side then
			local ra, rb = { wrist = wa:Inverse() * x.wrist, pose = x.pose }, { wrist = wb:Inverse() * y.wrist, pose = y.pose }
			local h = mixed(ra, rb, e)
			r = { wrist = W * h.wrist, pose = h.pose }
			for n in tb do if not ta[n] then own[n] = true o.props[n] = if k > 0.98 then tb[n] else nil end end
		elseif ha == side then -- it lays it down, lets go, and goes
			local put = { wrist = W * (wa:Inverse() * x.wrist), pose = x.pose }
			if k < t1 or hb then
				if hb then -- the other hand has it from the middle on
					if k < 0.55 then r = slack(put, part(k, 0.5, 0.6)) elseif y then r = mixed(slack(put, part(k, 0.5, 0.6)), y, part(k, 0.55, 1)) else r = leave(slack(put, part(k, 0.5, 0.6)), ta, 0.55, 1) end
				else r = slack(put, part(k, t1 - 0.08, t1)) end
			elseif y and next(tb) == nil then r = mixed(slack(put, 1 - part(k, t1, 1)), y, part(k, t1, 1))
			elseif y then -- it comes back with something in it
				r = if k < 0.8 then leave(slack(put, 1), ta, t1, 0.8) else come(y, tb, 0.8, 1)
				if k < 0.8 then for n in tb do own[n] = true o.props[n] = nil end end
			else r = leave(slack(put, 1), ta, t1, 1) end
		elseif hb == side then -- it comes, takes hold, and brings it
			local grip = { wrist = W * (wb:Inverse() * y.wrist), pose = y.pose }
			local there = if ha then 0.5 else t0
			local open = slack(grip, 1 - part(k, there - 0.1, there + 0.02))
			if k >= there then r = open
			elseif x and next(ta) == nil then r = mixed(x, open, part(k, 0, there))
			elseif x then
				r = if k < there * 0.5 then leave(x, ta, 0, there * 0.5) else come(open, {}, there * 0.5, there)
				if k >= there * 0.5 then for n in ta do own[n] = true o.props[n] = nil end end
			else r = come(open, {}, 0, there) end
			if next(tb) then for n, p in tb do if not ta[n] then own[n] = true o.props[n] = if k > 0.98 then p else nil end end end
		elseif x and y then
			if same then
				r = mixed(x, y, e)
				for n, p in tb do -- the tool stays in the hand all the way
					own[n] = true
					local c = table.clone(p)
					local from, to = frame(x):Inverse() * ta[n].cf, frame(y):Inverse() * p.cf
					c.cf = frame(r) * from:Lerp(to, e)
					if p.scale and ta[n].scale then c.scale = ta[n].scale:Lerp(p.scale, e) end
					o.props[n] = c
				end
			elseif k < 0.5 then
				r = leave(x, ta, 0, 0.5)
				for n in tb do own[n] = true if not ta[n] then o.props[n] = nil end end
			else
				r = come(y, tb, 0.5, 1)
				for n in ta do own[n] = true if not tb[n] then o.props[n] = nil end end
			end
		elseif x then r = leave(x, ta, 0, 0.6)
		elseif y then r = come(y, tb, 0.4, 1) end
		o[side] = r
	end
	-- ── what stands about ──
	local function slide(n, p, q) -- on or off the bench, over its near edge
		if string.sub(n, 1, 6) == "ribbon" then
			local c = table.clone(p)
			c.scale = (p.scale or V3(1, 1, 1)) * max(1 - q, 0.02)
			return if q < 0.98 then c else nil
		end
		local c = table.clone(p)
		c.cf = CF(gone(o, { p.cf.Position }, nil, S, 1.3) * q) * p.cf
		return if q < 0.999 then c else nil
	end
	for n, p in a.props do
		if n == "wand" or own[n] or (p.show or 1) < 0.01 then continue end
		local y = b.props[n]
		if y and (y.show or 1) > 0.01 then
			local c = table.clone(y)
			c.cf = p.cf:Lerp(y.cf, e)
			if p.scale and y.scale then c.scale = p.scale:Lerp(y.scale, e) end
			o.props[n] = c
		else o.props[n] = slide(n, p, part(k, 0, 0.7)) end
	end
	for n, p in b.props do
		if n == "wand" or own[n] or (p.show or 1) < 0.01 then continue end
		local x = a.props[n]
		if not x or (x.show or 1) < 0.01 then o.props[n] = slide(n, p, 1 - part(k, 0.3, 1)) end
	end
	-- ── loose pieces and light ──
	local list = {}
	local function fade(from, q, M)
		if q < 0.01 then return end
		for _, x in from do
			local c = table.clone(x)
			c.tr = 1 - (1 - (x.tr or 0)) * q
			if M then c.cf = M * x.cf end
			table.insert(list, c)
		end
	end
	local a0 = if a.turn then 0.2 else 0
	if inside then
		local by = W * wb:Inverse()
		for _, x in b.extra or {} do -- what lies on the wood goes with the wood, the rest stays where it is
			local l = wb:PointToObjectSpace(x.cf.Position) / S
			local off = math.sqrt(l.X * l.X + l.Y * l.Y + math.max(0, l.Z - 0.62, -2.9 - l.Z) ^ 2)
			local near = if x.size and x.k ~= "model" and x.size.Y > 0.5 * S then 0 else math.clamp((0.42 - off) / 0.2, 0, 1)
			local c = x
			if near > 0 then c = table.clone(x) c.cf = x.cf:Lerp(by * x.cf, near) end
			table.insert(list, c)
		end
	else
		fade(a.extra or {}, 1 - part(k, a0, a0 + 0.3), if a.turn then W * wa:Inverse() else nil)
		fade(b.extra or {}, part(k, 0.6, 1), if b.turn then W * wb:Inverse() else nil)
	end
	o.extra, o.flow = list, true
	local x, y = a.lamp, b.lamp
	if x or y then
		local p, q = x or { p = y.p, color = y.color, b = 0 }, y or { p = x.p, color = x.color, b = 0 }
		o.lamp = { p = p.p:Lerp(q.p, e), b = p.b + (q.b - p.b) * e, color = { p.color[1] + (q.color[1] - p.color[1]) * e, p.color[2] + (q.color[2] - p.color[2]) * e, p.color[3] + (q.color[3] - p.color[3]) * e } }
	end
	return o
end
return Flow
