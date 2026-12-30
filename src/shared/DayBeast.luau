--!nonstrict
-- WHO COMES WHEN A WAND IS TRIED: the creature whose gift is inside it, with its real body (creatures chat: assets/people, client/BeastRig, client/Anim/<name>). Pure. Owner: day. Client: client/DayWonder. Test: tools/tests/away_wonder. Pictures: tools/day_film
--   local b = Beast.new(kind, r, long, side) → nil (nobody comes) or { name, look, scale, long }      side = 1 | -1: on which side of the customer the camera stands
--   b:at(t) → { cf (its root, in the customer's own space: feet 0, front -Z), anim, speed, see (0..1 how much of it is there), eye (what it looks at) or nil, attrs }      b:lamp(t) → pos, how bright (0..2.5)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, max, min = math.sin, math.cos, math.pi, math.clamp, math.max, math.min
local Beast = {}
Beast.__index = Beast
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local FACE = V3(0, 5, -0.3)
local DRAGON = { from = 1, big = 0.25 }
local WHO = {
	phoenix = { name = "phoenix", from = 1, big = 0.84, more = 0.04, look = { groups = { form = "reborn" } }, burn = { "quills" }, tint = { 1, 0.62, 0.42 } }, -- burn: the parts of it that are fire
	unicorn = { name = "unicorn", from = 1, big = 0.8, more = 0.02, look = {} },
	serpent = { name = "serpent", from = 1, big = 0.42, more = 0.01, look = {} },
	feather = { name = "owl", from = 3, big = 1.5, more = 0.09, look = {} },
	whisker = { name = "troll", from = 3, big = 0.31, more = 0.008, look = {} },
	cinder = { name = "dragon", from = 1, big = DRAGON.big, more = 0.008, look = { groups = { type = "cinder", wound = "plate" } } },
	tempest = { name = "dragon", from = 1, big = DRAGON.big, more = 0.008, look = { groups = { type = "tempest", wound = "plate" } } },
	pale = { name = "dragon", from = 1, big = DRAGON.big, more = 0.008, look = { groups = { type = "pale", wound = "plate" } } },
}
Beast.WHO = WHO
-- where it burns: { bone, how far from it (in its own measure), the way the flame leaves (studs a second, customer's space; nil = up), size, how many a second, how long one lives }
local function phoenixFire() -- along every other flight feather, at two thirds and at its end (measured on the body), and down the tail
	local list = { { "TipC", V3(0, 0, 0.6), nil, 0.36, 22, 0.7 }, { "TipR", V3(0, 0, 0.6), nil, 0.3, 18, 0.6 }, { "TipL", V3(0, 0, 0.6), nil, 0.3, 18, 0.6 }, { "TipC", V3(0, 0, -0.6), nil, 0.3, 18, 0.6 } }
	for _, f in { { "Pr1", V3(0.28, -0.11, 2.19) }, { "Pr3", V3(1.57, -0.14, 2.08) }, { "Pr5", V3(1.65, -0.12, 1.22) }, { "Se1", V3(0.26, -0.14, 1.81) }, { "Se3", V3(-0.16, -0.17, 1.70) }, { "Se5", V3(-0.17, -0.19, 1.83) } } do
		for _, x in { 1, -1 } do
			for k = 1, 3 do table.insert(list, { f[1] .. (if x > 0 then "R" else "L"), V3(f[2].X * x, f[2].Y, f[2].Z) * (0.36 + 0.21 * k), nil, 0.36 - 0.04 * k, 12, 0.5 }) end
		end
	end
	return list
end
WHO.phoenix.fire = phoenixFire()
WHO.cinder.breath = { { "Mouth", V3(0, 0, -1), 17, 1.3, 95, 0.62 }, { "Mouth", V3(0, 0, -1), 11, 0.7, 40, 0.4 } } -- only while it breathes (self:breathes(t)), out along its jaws
local Way = {}
-- wings: up from behind his back, they open over him, it holds itself there and looks down at him, and goes away over whoever is watching
local function wings(s, t, y, z, call)
	local up = 1 - (1 - clamp(t / 1.5, 0, 1)) ^ 3
	local go = s.long - 1.25
	local x = max(0, t - go)
	local p = V3(0.25 * sin(t * 1.2), -3.5 + (y + 3.5) * up + 0.18 * sin(t * 2.2), z + 1.4 * (1 - up))
	local yaw = -s.side * (1.15 - 0.3 * sm(0.5, s.long, t)) -- between him and the camera
	local cf = CF(p) * A(0, yaw, 0)
	local away = V3(s.side * 4.2, 3.2, -2.2) * (x * x * 1.5)
	return { cf = CF(away) * cf * A(-0.25 * sm(0, 0.6, x), 0, 0), anim = if x > 0 then "fly" elseif call and t > 1.5 and t < 1.5 + call[2] then call[1] else "hover", speed = if x > 0 then 14 else 0, eye = if x > 0 then nil else FACE,
		see = sm(0, 0.22, t) * (1 - sm(s.long - 0.4, s.long - 0.05, t)), attrs = { Heat = 1, Flying = true } }
end
function Way.phoenix(s, t) return wings(s, t, 4.9, 2) end
local function dragon(s, t) -- the dark behind him turns out to have a neck. It looks over his shoulder at whoever made that
	local come = min(1.9, s.long * 0.4)
	local u = clamp(t / come, 0, 1)
	local roar = s.long > 5.6 and t > come + 0.3 and t < come + 0.3 + (if s.breath then 4.6 else 3.6)
	local z = 11 + 4.2 * (1 - u) ^ 1.7 + (if roar and s.breath then 2.6 * sm(come + 0.3, come + 1.2, t) * (1 - sm(come + 4.2, come + 4.9, t)) else 0)
	return { cf = CF(s.side * -1.6, 0, z) * A(0, -s.side * 0.42, 0), anim = if u < 0.9 then "walk" elseif roar then (if s.breath then "breathe" else "roar") else "idle", speed = if u < 0.9 then 7.1 / come * (1 - u) ^ 0.7 else 0, eye = if roar then V3(s.side * 7, 4, -1) else FACE, aim = V3(-s.side * 3.5, 19, 1),
		see = sm(0.05, 0.8, t) * (1 - sm(s.long - 0.9, s.long - 0.1, t)), attrs = {} }
end
Way.cinder, Way.tempest, Way.pale = dragon, dragon, dragon
function Way.unicorn(s, t) -- out of the dark behind him, a few steps, and its breath is on his shoulder
	local far, near, stop = 10, 5, min(2.3, s.long * 0.42)
	local u = clamp(t / stop, 0, 1)
	local z = far + (near - far) * (1 - (1 - u) ^ 1.7)
	return { cf = CF(s.side * -0.3, 0, z) * A(0, s.side * -0.16, 0), anim = if u < 0.93 then "walk" else "alert", speed = if u < 0.93 then 1.7 * (far - near) / stop * (1 - u) ^ 0.7 else 0,
		eye = FACE, see = sm(0.05, 0.9, t) * (1 - sm(s.long - 0.9, s.long - 0.1, t)), attrs = { Trust = 1, Glow = 1.2 } }
end
function Way.serpent(s, t) -- the wet of the road opens, and it stands up behind him, higher than his hat
	local down = sm(s.long - 1.1, s.long, t)
	return { cf = CF(-s.side * 0.9 + 0.25 * sin(t * 0.8), -0.9 - 8 * down, 3.1) * A(0, -s.side * 0.2, 0), anim = if t < 1.5 then "surface" else "idle", speed = 0, eye = FACE, see = sm(0, 0.12, t) * (1 - sm(s.long - 0.25, s.long, t)), attrs = {} }
end
function Way.feather(s, t) -- on wings that make no sound, once round everybody, lower and lower, and past your ear
	local go = s.long - 0.9
	local a = 2.6 * s.side + (t * 1.75) * s.side
	local r = 2.7 + 1.6 * (1 - sm(0, 1.4, t))
	local function where(x) local b = 2.6 * s.side + x * 1.75 * s.side return V3(sin(b) * r, 5.7 + 0.5 * sin(x * 0.9) + 1.4 * (1 - sm(0, 1.6, x)), 2.6 - cos(b) * r) end
	local p, q = where(t), where(t + 0.08)
	return { cf = CFrame.lookAt(p, q) * A(0, 0, -0.32 * s.side), anim = if (t % 2.4) < 1.3 then "fly" else "glide", speed = 7, eye = nil, see = sm(0.05, 0.45, t) * (1 - sm(go, s.long - 0.1, t)), attrs = {} }
end
function Way.whisker(s, t) -- somebody very big and very pleased gets up behind him
	local up = 1 - (1 - clamp((t - 0.15) / 1.3, 0, 1)) ^ 3
	local down = sm(s.long - 0.95, s.long - 0.1, t)
	return { cf = CF(s.side * -0.6, -8.6 * (1 - up) - 8.8 * down, 4.4) * A(0, -s.side * 0.95, 0), anim = if t < 1.5 then "idle" else "wave", speed = 0, eye = FACE, see = sm(0, 0.2, t) * (1 - sm(s.long - 0.25, s.long, t)), attrs = { Mood = "happy", Hold = "none" } }
end
function Beast.new(kind, r, long, side)
	local w = WHO[kind]
	if not w or r < w.from then return nil end
	return setmetatable({ kind = kind, name = w.name, look = w.look, fire = w.fire, breath = w.breath, burn = w.burn or {}, tint = w.tint or { 1, 1, 1 }, scale = w.big + (w.more or 0) * (r - 1), long = long, side = side or 1 } :: any, Beast)
end
function Beast.at(self: any, t: number): any return Way[self.kind](self, max(0, t)) end
function Beast.breathes(self: any, t: number): boolean -- does fire come out of it now
	if not self.breath or self.long <= 5.6 then return false end
	local x = t - min(1.9, self.long * 0.4) - 0.3
	return x > 1.2 and x < 3.7
end
function Beast.lamp(self: any, t: number): (Vector3, number) -- its own light: in front of its breast, towards whoever watches. Fire lights whatever breathes it
	local q = self:at(t)
	local p = q.cf.Position
	if self.name == "dragon" then
		local blow = self.breath and sm(3.3, 3.6, t) * (1 - sm(5.7, 6.1, t)) * (0.85 + 0.15 * sin(t * 23)) or 0
		return V3(self.side * (3 - 1.4 * blow), 4.6 + 1.2 * blow, p.Z - 5.5), q.see * (1.5 + 0.9 * blow)
	end
	if self.name == "serpent" then return V3(self.side * 2.6, 5, p.Z + 1.2), q.see * 1.7 end -- wet and dark: it needs more
	return V3(self.side * 3.2, max(2.5, p.Y + 0.6), p.Z + 0.6), q.see
end
return Beast
