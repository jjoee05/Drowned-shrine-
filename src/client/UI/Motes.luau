--!nonstrict
-- Pooled 2D particles for the panels: shavings, sparks, soot, wax, embers, confetti of paper. Owner: panels.
-- local m = Motes.new(parentFrame, cap?)   m:burst(kind, x, y, n, {color, dir=angle, spread, speed, size})   m:destroy()
local RunService = game:GetService("RunService")
local Theme = require("./Theme")
local C = Theme.C
local Motes = {}
Motes.__index = Motes
local kinds = {
	shaving = { life = { 0.5, 1.1 }, speed = { 260, 620 }, grav = 1500, size = { 12, 30 }, ratio = 0.3, spin = 700, colors = { C.honey, C.oak }, corner = 0.5, spread = 1.1 },
	spark = { life = { 0.25, 0.6 }, speed = { 180, 560 }, grav = 300, size = { 5, 12 }, ratio = 1, spin = 300, colors = { C.brassLight, C.lantern, C.white }, spread = 6.3, shrink = true },
	ember = { life = { 0.8, 1.8 }, speed = { 40, 130 }, grav = -130, size = { 4, 9 }, ratio = 1, spin = 90, colors = { Theme.hex("#ff8a3c"), Theme.hex("#ffc46b") }, spread = 6.3, shrink = true, corner = 0.5 },
	soot = { life = { 0.9, 2.2 }, speed = { 120, 900 }, grav = -40, size = { 60, 210 }, ratio = 1, spin = 40, colors = { Theme.hex("#1c1512"), Theme.hex("#332822"), Theme.hex("#0e0a08") }, spread = 6.3, corner = 0.5, grow = 1.5, drag = 3.2 },
	dust = { life = { 0.5, 1.1 }, speed = { 40, 170 }, grav = -20, size = { 16, 46 }, ratio = 1, spin = 40, colors = { Theme.hex("#cbb084"), Theme.hex("#a98b5d") }, spread = 6.3, corner = 0.5, grow = 1.3, drag = 3, trans = 0.55 },
	wax = { life = { 0.35, 0.8 }, speed = { 120, 420 }, grav = 1400, size = { 7, 19 }, ratio = 1, spin = 0, colors = { C.wax, Theme.hex("#b3232f") }, spread = 6.3, corner = 0.5, shrink = true },
	scrap = { life = { 1.4, 2.8 }, speed = { 240, 760 }, grav = 520, size = { 12, 24 }, ratio = 0.6, spin = 420, colors = { C.paperLight, C.velvet, C.bottle, C.brass }, spread = 1.5, drag = 1.4 },
	splinter = { life = { 0.4, 1 }, speed = { 300, 900 }, grav = 1600, size = { 16, 46 }, ratio = 0.16, spin = 900, colors = { C.oak, C.walnut, C.honey }, spread = 6.3 },
	ink = { life = { 0.3, 0.7 }, speed = { 60, 260 }, grav = 700, size = { 4, 11 }, ratio = 1, spin = 0, colors = { C.ink }, spread = 6.3, corner = 0.5, shrink = true },
}
Motes.kinds = kinds
function Motes.new(parent, cap)
	local self = setmetatable({ parent = parent, cap = cap or 90, live = {}, free = {}, r = Theme.rng(3), n = 0 }, Motes)
	self.layer = Theme.box(parent, 0, 0, 1, 1, { z = 60, name = "Motes" })
	return self
end
local function rnd(r, q) return r(q[1], q[2]) end
function Motes:burst(kind, x, y, n, o)
	local k = kinds[kind]
	o = o or {}
	local r = self.r
	if Theme.calm then n = math.ceil(n / 3) end
	for _ = 1, n do
		if #self.live >= self.cap then break end
		local e = table.remove(self.free)
		if not e then
			local f = Theme.box(self.layer, 0, 0, 1, 1, { color = C.white, anchor = { 0.5, 0.5 } })
			e = { f = f, c = Theme.corner(f, 0.5) }
		end
		local cols = o.colors or k.colors
		local a = (o.dir or -math.pi / 2) + r(-0.5, 0.5) * (o.spread or k.spread)
		local v = rnd(r, k.speed) * (o.speed or 1)
		local s = rnd(r, k.size) * (o.size or 1)
		e.k, e.x, e.y, e.vx, e.vy, e.t, e.life, e.s, e.rot, e.spin = k, x, y, math.cos(a) * v, math.sin(a) * v, 0, rnd(r, k.life), s, r(0, 360), r(-1, 1) * k.spin
		e.c.CornerRadius = if k.corner then UDim.new(k.corner, 0) else UDim.new(0, 1)
		e.f.BackgroundColor3 = o.color or cols[math.clamp(math.floor(r(1, #cols + 0.999)), 1, #cols)]
		e.f.Visible = true
		e.floor = o.floor
		table.insert(self.live, e)
	end
	if #self.live > 0 and not self.con then self.con = RunService.RenderStepped:Connect(function(dt) self:step(math.min(dt, 0.05)) end) end
end
function Motes:step(dt)
	local l = self.live
	for i = #l, 1, -1 do
		local e = l[i]
		local k = e.k
		e.t += dt
		local u = e.t / e.life
		if u >= 1 then
			e.f.Visible = false
			table.insert(self.free, e)
			l[i] = l[#l]
			l[#l] = nil
		else
			e.vy += k.grav * dt
			if k.drag then
				local q = math.exp(-k.drag * dt)
				e.vx *= q
				e.vy *= q
			end
			e.x += e.vx * dt
			e.y += e.vy * dt
			e.rot += e.spin * dt
			local s = e.s * (if k.shrink then 1 - u * 0.8 elseif k.grow then 1 + u * k.grow else 1)
			e.f.Position = UDim2.fromOffset(e.x, e.y)
			e.f.Size = UDim2.fromOffset(s, s * k.ratio)
			e.f.Rotation = e.rot
			e.f.BackgroundTransparency = math.clamp((k.trans or 0) + (1 - (k.trans or 0)) * u * u, 0, 1)
		end
	end
	if #l == 0 and self.con then
		self.con:Disconnect()
		self.con = nil
	end
end
function Motes:destroy()
	if self.con then self.con:Disconnect() end
	self.con = nil
	self.layer:Destroy()
end
return Motes
