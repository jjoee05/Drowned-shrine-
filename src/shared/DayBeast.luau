--!nonstrict
-- WHO COMES WHEN A WAND IS TRIED: the creature whose gift is inside it, with its real body (creatures chat: assets/people, client/BeastRig, client/Anim/<name>). Pure. Owner: day. Client: client/DayWonder. Test: tools/tests/away_wonder. Pictures: tools/day_film
--   local b = Beast.new(kind, r, long, side) → nil (nobody comes) or { name, look, scale, long }      side = 1 | -1: on which side of the customer the camera stands
--   b:at(t) → { cf (its root, in the customer's own space: feet 0, front -Z), anim, speed, see (0..1 how much of it is there), eye (what it looks at) or nil, attrs, since? (how far into that move it already is) }      b.perch = where his open hand is, for the one that lands      b:lamp(t) → pos, how bright (0..2.5)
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
	feather = { name = "owl", from = 3, big = 1.12, more = 0.03, look = {} },
	whisker = { name = "troll", from = 3, big = 0.33, more = 0.008, look = {} },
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
-- the owl: out of the dark on wings that make no sound, a long bend behind him, and on to his open hand, which gives under it. It looks at him. It looks at you. It goes.
function Beast.touch(long: number): number return min(2.35, long * 0.47) end -- seconds from the snap until its feet are on his hand
function Way.feather(s, t)
	local hand = s.perch or V3(-0.45, 3.75, -1.5) -- where his left hand is now (client/DayWonder asks his bones)
	local down, up = Beast.touch(s.long), s.long - 0.95
	local see = sm(0.05, 0.5, t) * (1 - sm(s.long - 0.35, s.long - 0.02, t))
	if t >= down and t < up then
		local x = t - down
		local face = -s.side * (0.55 + 0.25 * sm(0.8, 1.4, x)) -- sidelong to him, breast to the camera
		return { cf = CF(hand) * A(0, face, 0), anim = if x < 0.35 then "land" elseif x > 1.1 and s.long > 5.5 and x < 2.7 then "hoot" else "idle", since = if x < 0.35 then 0.45 + x else nil, speed = 0, eye = if x < 0.9 then FACE else V3(s.side * 7, 4, -1), see = see, attrs = {} }
	end
	local function where(x)
		if x < down then
			local u = clamp(x / down, 0, 1)
			local w = 1 - (1 - u) ^ 1.8 -- fast out of the dark, and slower and slower: it spreads itself against the air
			local from, bend, over = V3(-s.side * 6.5, 7.5, 11), V3(-s.side * 5.5, 3.2, 3.5), hand + V3(-s.side * 1.6, 0.1, 0.6)
			local a, b, c = from:Lerp(bend, w), bend:Lerp(over, w), over:Lerp(hand, w)
			local d, e = a:Lerp(b, w), b:Lerp(c, w)
			return d:Lerp(e, w)
		end
		local u = x - up
		return hand + V3(s.side * 2.4 * u * u, 0.5 * u + 2.6 * u * u, -0.6 * u - 1.2 * u * u) -- up, and past your ear
	end
	local p, q = where(t), where(t + 0.05)
	local d = q - p
	local flat = V3(d.X, d.Y * 0.35, d.Z)
	local cf = if flat.Magnitude > 1e-3 then CFrame.lookAt(p, p + flat) else CF(p)
	if t < down then
		local near = sm(down - 0.55, down, t)
		cf = cf:Lerp(CF(p) * A(0, -s.side * 0.55, 0), near)
		local turn = (where(t + 0.2) - q):Cross(d).Y
		return { cf = cf * A(0.35 * near, 0, clamp(turn * 6, -0.6, 0.6) * (1 - near)), anim = if t > down - 0.45 then "land" elseif t > 0.75 and t < down - 0.8 then "glide" else "fly", speed = 6 * (1 - near), eye = nil, see = see, attrs = {} }
	end
	return { cf = cf, anim = if t < up + 0.5 then "takeoff" else "fly", speed = 5, eye = nil, see = see, attrs = {} }
end
function Way.whisker(s, t) -- somebody very big and very pleased comes out of the trees to see what that was, and waves
	local far, near, stop = 10.5, 5.6, min(2.1, s.long * 0.42)
	local u = clamp(t / stop, 0, 1)
	local z = far + (near - far) * (1 - (1 - u) ^ 1.7)
	local off = sm(s.long - 1.1, s.long, t)
	return { cf = CF(-s.side * (1.6 + 0.5 * u), 0, z + 1.6 * off) * A(0, -s.side * (0.12 + 0.75 * sm(stop * 0.8, stop + 0.9, t)), 0), anim = if u < 0.93 then "walk" elseif t < stop + 0.75 then "idle" elseif t > s.long - 0.9 then "happy" else "wave", speed = if u < 0.93 then 1.7 * (far - near) / stop * (1 - u) ^ 0.7 else 0,
		eye = if t < stop + 0.4 then FACE else V3(s.side * 7, 4, -1), see = sm(0.05, 0.85, t) * (1 - sm(s.long - 0.9, s.long - 0.05, t)), attrs = { Mood = "happy", Hold = "none" } }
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
	if self.name == "troll" then return V3(self.side * 2.2, 5.2, p.Z - 2.6), q.see * 1.5 end
	if self.name == "serpent" then return V3(self.side * 2.6, 5, p.Z + 1.2), q.see * 1.7 end -- wet and dark: it needs more
	return V3(self.side * 3.2, max(2.5, p.Y + 0.6), p.Z + 0.6), q.see
end
return Beast
