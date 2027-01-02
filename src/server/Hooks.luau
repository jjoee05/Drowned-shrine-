--!nonstrict
-- WHAT IS SEEN AND NOT SAID (talk/10_STORY.md, 4). At nightfall, once in every chapter, ten seconds of somebody who does not know he is watched. No words. It is why anybody wants tomorrow. Owner: characters.
-- Hooks.play(n) yields until it is over; Cast.event calls it for a beat with `hook = n` (Story/Dialogue.beats). The camera: client/Story films.Unseen. Nobody misses anything by skipping it: he only misses the best part.
-- The Inspector alone with his case and his stamp, and the last hollow, are day's (Shared/DayHook, films.Alone).
--   1 Ambrose, alone at the roadside, holds your twig like glass. It coughs. He puts it away where nobody can take it.
--   2 Far down the road Hollow buys a wand from a man in a hood. It is one of yours.
--   3 Hollow, outside your new door. One finger, not quite touching. He goes on.
--   4 Five people in the lane, facing your window. Then all of them turn their heads at once.
--   5 Ambrose, who is always home before the lamps, stands before your door with the worst wand in the world and keeps watch.
--   6 Midnight, the lane empty. Hollow stands in the queue. Then he takes one step forward, as if somebody had been served.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Items = require(Shared.Items)
local Actor = require(Shared.Actor)
local State = require("./State")
local Hooks = {}
local V, CF = Vector3.new, CFrame.new
local function floor(p: Vector3): Vector3
	local r = RaycastParams.new()
	r.FilterType = Enum.RaycastFilterType.Exclude
	r.FilterDescendantsInstances = { Actor.folder() }
	local hit = workspace:Raycast(p + V(0, 5, 0), V(0, -14, 0), r)
	return if hit then hit.Position else p
end
local function flat(v: Vector3): Vector3 local u = V(v.X, 0, v.Z) return if u.Magnitude < 0.01 then V(0, 0, -1) else u.Unit end
-- a point so far along the way people come, and which way the road runs there
local function along(Cast, from: string, d: number): (Vector3, Vector3)
	local a, b = Cast.spot("Customer").Position, Cast.spot(from).Position
	local way = Cast.path(b, a)
	local last = a
	for _, p in way do
		local l = (p - last).Magnitude
		if l >= d then return floor(last:Lerp(p, d / l)), flat(p - last) end
		d -= l
		last = p
	end
	return floor(last), flat(b - a)
end
local function wand(flag: string): string?
	local w = State.data.flags[flag] or State.data.flags.firstWand
	if not w then return nil end
	local ok, m = pcall(Items.wandModel, w)
	return ok and m or nil
end
-- from, to = where the eye is; at0, at1 = what it looks at
local function film(from, to, at0, at1, seconds, fov0, fov1)
	Net.all("Cutscene", "Unseen", { from = from, to = to, at0 = at0, at1 = at1, fov0 = fov0 or 46, fov1 = fov1 or 34, seconds = seconds, dark = true })
end
local function person(Cast, look: any, cf: CFrame, more: any?): BasePart
	local attrs = {} :: any
	if type(look) == "table" then attrs.Look = look elseif look ~= "hollow" then attrs.Look = require(Shared.Looks).finish({ person = look, groups = { body = "slim", outfit = "robe", cloak = "hood", head = "long", nose = "long", hair = "short", beard = "none", brow = "soft", hat = "none", extra = "none" }, colors = { outfit = "#4a4238", cloak = "#3a342c" }, scale = 1 }) end
	for k, v in more or {} do attrs[k] = v end
	return Actor.spawn(if look == "hollow" then "hollow" else "customer", cf, attrs, nil, "seen")
end
local PLAYS = {}
PLAYS[1] = function(Cast, Looks, out)
	local p, dir = along(Cast, "QueueStart", 27)
	local side = V(-dir.Z, 0, dir.X)
	if (Cast.spot("Till").Position - p):Dot(side) > 0 then side = -side end -- he stands with his back to the wood
	local cf = CFrame.lookAt(p + side * 2, p - side * 6 - dir * 3)
	local a = person(Cast, Looks.ambrose, cf, { Lamp = "down", Holding = wand("firstWand"), Who = "ambrose" })
	table.insert(out, a)
	Actor.anim(a, "cradle")
	local face = cf * V(0, 4.4, 0)
	film(cf * V(-5.4, 3.4, -13), cf * V(-1.9, 4.3, -6.2), face - V(0, 0.8, 0), face, 9.5, 44, 30)
	task.wait(4.2)
	Net.all("FX", "soot", cf * CF(-0.5, 4.3, -1.5), { small = true }) -- like somebody at the back of a church
	Net.all("Sound", "wand_pop", a.Position, { vol = 0.35, pitch = 1.5 })
	a:SetAttribute("Mood", "jolly")
	task.wait(2.1)
	Actor.anim(a, "pocket")
	task.wait(1.3)
	a:SetAttribute("Holding", nil)
	task.wait(1.9)
end
PLAYS[2] = function(Cast, Looks, out)
	local p, dir = along(Cast, "HollowEnter", 30)
	local h = person(Cast, "hollow", CFrame.lookAt(p + dir * 1.7, p - dir * 4), { Who = "hollow" })
	local t = person(Cast, "thief", CFrame.lookAt(p - dir * 1.7, p + dir * 4), { Holding = wand("lastWand"), Lamp = "down" })
	table.insert(out, h)
	table.insert(out, t)
	local side = V(-dir.Z, 0, dir.X)
	if (Cast.spot("Till").Position - p):Dot(side) < 0 then side = -side end
	local mid = p + V(0, 3.9, 0)
	film(mid + side * 15 - dir * 4 + V(0, 0.4, 0), mid + side * 7 - dir * 2.4, mid, mid + V(0, 0.3, 0), 9, 40, 30)
	task.wait(1.0)
	Actor.anim(t, "offer")
	task.wait(1.5)
	h:SetAttribute("Admire", 1.9)
	Actor.anim(h, "take")
	task.wait(0.7)
	h:SetAttribute("Holding", t:GetAttribute("Holding"))
	t:SetAttribute("Holding", nil)
	task.wait(2.3)
	Actor.anim(h, "pocket")
	task.wait(1.3)
	h:SetAttribute("Holding", nil)
	task.wait(0.7)
	t:SetAttribute("Lamp", nil) -- and there is nobody there
	Net.all("Sound", "sting_hushed", p, { vol = 0.5 })
	task.wait(1.5)
end
local function street(Cast) -- the front of our own shop: where the door is, on the lane's side, and which way is out
	local d = Cast.spot("Door").Position
	return floor(V(d.X, d.Y, d.Z - 2.7)), V(0, 0, -1)
end
PLAYS[3] = function(Cast, Looks, out)
	local at, o = street(Cast)
	local start = floor(at + V(14, 0, -2.6))
	local h = person(Cast, "hollow", CFrame.lookAt(start, start - V(1, 0, 0)), { Who = "hollow", Lamp = nil })
	table.insert(out, h)
	film(at + V(-9.5, 4.0, -6.2), at + V(-4.4, 4.6, 1.3), at + V(3, 3.9, 0), at + V(0.3, 4.6, 0.3), 10, 46, 33) -- his face, the finger, and the door
	Actor.walk(h, { start, at + o * 0.2 }, 4.2, CFrame.lookAt(at, at - o))
	task.wait(0.8)
	Actor.anim(h, "finger")
	task.wait(3.1)
	Net.all("Sound", "sting_hushed", at, { vol = 0.35 })
	Actor.anim(h, "idle")
	task.wait(0.5)
	task.spawn(Actor.walk, h, { h.Position, floor(at + V(-13, 0, -3.6)) }, 4.6) -- past you, close enough to hear that you hear nothing
	task.wait(2.2)
end
PLAYS[4] = function(Cast, Looks, out)
	local at = street(Cast)
	local eye = at + V(5.5, 5.4, -1.2)
	for i, w in { "tam", "dorcas", "thief", "tam", "dorcas" } do
		local p = floor(at + V(-9 + 3.1 * i, 0, -11 - (i % 2) * 1.3))
		local a = person(Cast, w, CFrame.lookAt(p, V(at.X - 3, p.Y, at.Z)))
		a:SetAttribute("LookAt", V(at.X - 3, at.Y + 5, at.Z))
		table.insert(out, a)
	end
	film(at + V(-15, 6.6, -21), at + V(-8.5, 5.0, -4.4), at + V(0, 3.4, -7), at + V(-1.5, 4.3, -11.5), 9, 50, 36) -- over their shoulders first, and then round to their faces
	task.wait(6.1)
	Net.all("Sound", "sting_hushed", at, { vol = 0.7 })
	for _, a in out do a:SetAttribute("LookAt", at + V(-8.5, 5.0, -4.4)) end -- at you
	task.wait(3)
end
PLAYS[5] = function(Cast, Looks, out)
	local at, o = street(Cast)
	local cf = CFrame.lookAt(at + V(1.6, 0, 0), at + V(1.6, 0, 0) + o)
	local a = person(Cast, Looks.ambrose, cf, { Lamp = "down", Holding = wand("firstWand"), Who = "ambrose" })
	table.insert(out, a)
	local face = cf * V(0, 4.4, 0)
	film(cf * V(6, 3, -15), cf * V(1.9, 4.2, -6.4), face, face - V(0, 0.2, 0), 9, 46, 31)
	Actor.anim(a, "cradle")
	task.wait(3.2)
	Actor.anim(a, "lookback") -- a sound, down the lane
	task.wait(3.0)
	a:SetAttribute("Mood", "proud")
	Actor.anim(a, "cradle")
	task.wait(2.8)
end
PLAYS[6] = function(Cast, Looks, out)
	local at, o = street(Cast)
	local p = floor(at + o * 5.5)
	local h = person(Cast, "hollow", CFrame.lookAt(p, at), { Who = "hollow" })
	table.insert(out, h)
	film(at + V(-10, 6.2, -17), at + V(-2.6, 4.6, 1.0), p + V(0, 3.0, 0), p + V(0, 4.5, 1.6), 10, 48, 36) -- from the empty lane round to where you stand when you serve him
	task.wait(5.2)
	local q = floor(at + o * 3.1)
	Actor.walk(h, { p, q }, 3.0, CFrame.lookAt(q, at)) -- somebody has been served
	Net.all("Sound", "sting_hushed", at, { vol = 0.3 })
	task.wait(3.6)
end
function Hooks.play(Cast: any, n: number): boolean
	local play = PLAYS[n]
	if not play then return false end
	local out: { BasePart } = {}
	local ok, e, over = true, nil, false
	local th = task.spawn(function()
		ok, e = pcall(play, Cast, require(Shared.Looks), out)
		over = true
	end)
	if Cast.untilLeft then
		if Cast.untilLeft(30, function() return over end) and not over then pcall(task.cancel, th) end
	else while not over do task.wait(0.1) end end
	if not ok then warn(`[Hooks] {n}: {e}`) end
	for _, a in out do if a.Parent then a:Destroy() end end
	return ok
end
Hooks.n = 6
return Hooks
