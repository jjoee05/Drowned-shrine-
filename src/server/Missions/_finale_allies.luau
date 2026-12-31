--!nonstrict
-- Who comes on the last night. Everybody you were kind to brings one thing nobody else could; everybody you wronged makes one thing harder. With nobody at all the night still works. Owner: finale.
-- Allies.<who>(M, scene…) is called at that friend's moment and returns true when a kind one helped. d.came[who] = "kind" | "wronged" once it has happened.
-- The big ones stay in the street: the shop is a shop. Cues: fin_roots {door, on}  fin_river {on}  fin_ash {}  fin_eye {at}
local Kit = require("./_kit")
local H = require("./_finale_kit")
local Players = require("../Players")
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local Allies = {}
local function how(M, who)
	local a = M.flags.allies and M.flags.allies[who]
	if a ~= "kind" and a ~= "wronged" then return nil end
	M.data.came = M.data.came or {}
	if M.data.came[who] then return nil end -- each comes once a night
	M.data.came[who] = a
	return a
end
Allies.how = how
local function street(M, back, x) -- a point outside: the door marker faces the street or the shop, so go away from the counter
	local door, till = M:marker("Door").Position, M:marker("Till").Position
	local out = V3(0, 0, if till.Z > door.Z then -1 else 1)
	return V3(x or door.X, door.Y, door.Z) + out * back, -out
end
Allies.street = street
-- things that come down on people: a warned slam under up to two of them, `n` times
local function trouble(M, n, gap, o)
	M:spawn(function()
		for _ = 1, n do
			M:wait(gap)
			if not Combat.active then return end
			local up = M:shuffle(M:up())
			for i = 1, math.min(2, #up) do
				Combat.slam({ at = M:ground(M:feet(up[i])), r = o.r or 4, time = 1.25, dmg = o.dmg or 9, kind = o.kind, onHit = o.onHit })
			end
			if o.each then o.each() end
		end
	end)
end
-- 1. the Walking Wood holds the front of the shop shut. Returns true: half of them stay outside
function Allies.wood(M)
	local h = how(M, "wood")
	if h == "kind" then
		local at, inwards = street(M, 17)
		local tree = M:actor("night_tree", Kit.face(M:ground(at, 3, 12), inwards), { Anim = "uproot" }, nil, "wood")
		M:sound("tree_groan", at)
		M:cue("fin_roots", { door = M:marker("Door").Position, inwards = inwards, on = true })
		M:cue("shake", { k = 0.35, time = 1.4 })
		-- you see who it is: nobody can see over the top of a door
		H.film(M, "WoodComes", { seconds = 3.6, actor = tree, at = tree.Position + V3(0, 13.5, 0), text = M:line("wood_kind"), shake = 0.3 })
		M:anim(tree, "reach")
		tree:SetAttribute("Aim", M:marker("Door").Position + V3(0, 7, 0))
		M.data.tree = tree
		return true
	elseif h == "wronged" then
		M:toast("wood_wronged", "bad")
		M:sound("tree_groan", M:marker("Till").Position)
		trouble(M, 3, 5, { kind = "root", dmg = 8, onHit = function(p, r) if r == "hit" then M:cueTo(p, "slow", { k = 0.4, time = 2 }) end end })
	end
	return false
end
-- 2. Grumbold collects the toll. list = the foes of the second fight
function Allies.troll(M, list)
	local h = how(M, "troll")
	if h == "kind" then
		M:wait(4)
		local at, inwards = street(M, 9)
		local troll = M:actor("troll", Kit.face(M:ground(at, 3, 12), inwards), { Anim = "wave", Mood = "happy" }, nil, "grumbold")
		M:sound("troll_voice", at)
		M:cue("shake", { k = 0.5, time = 0.9 })
		for _, f in list do if not f.dead then f.hold = true f.e:stun(9) end end
		M:cue("look", { at = at + V3(0, 9, 0), time = 0.9 })
		M:say("grumbold", "troll_kind", { actor = troll, anim = "point", wait = 0.8 })
		M:anim(troll, "take")
		for _, f in list do
			if not f.dead then
				f.dead = true
				f.e:remove()
				M:anim(f.a, "nervous")
				M:sound("whoosh", f.a.Position)
				M:spawn(function() -- by the collar, across the shop, feet off the floor
					local from, to, t = f.a.Position, at + V3(0, 7, 0), 0
					while t < 0.8 and f.a.Parent do
						t += M:wait(0.05)
						local k = math.min(1, t / 0.8)
						Actor.move(f.a, CFrame.new(from:Lerp(to, k * k) + V3(0, math.sin(k * math.pi) * 3, 0)) * CFrame.Angles(0.5, k * 5, 0), 0)
					end
					f.a:Destroy()
				end)
				M:wait(0.35)
			end
		end
		M:sound("troll_laugh", at)
		M:toast("troll_kind2", "good")
		M:anim(troll, "wave")
		M.data.troll = troll
		return true
	elseif h == "wronged" then
		M:toast("troll_wronged", "bad")
		trouble(M, 3, 6, { r = 4.5, dmg = 11, kind = "plaster", each = function()
			M:cue("shake", { k = 0.6, time = 0.8 })
			M:sound("slam", M:marker("Door").Position)
		end })
	end
	return false
end
-- 3. the drowned bell: everybody alive covers their ears. people = { {a = actor, bad = bool} }
function Allies.serpent(M, people)
	local h = how(M, "serpent")
	if h == "kind" then
		local at, inwards = street(M, 14, M:marker("Hall").Position.X + 30)
		local side = V3(-1, 0, 0)
		local big = M.data.troll
		if big and big.Parent then -- he makes room: up the lane a little, where he can still see in
			local a = M:ground(big.Position + V3(19, 6, -5), 3, 14)
			M:anim(big, "walk")
			M:spawn(function()
				for _ = 1, 60 do if not big.Parent or M:step(big, a, 7, M:wait(0.06)) < 0.4 then break end end
				if big.Parent then M:anim(big, "listen") end
			end)
		end
		local snake = M:actor("serpent", Kit.face(at + V3(0, 3.4, 0), side), { Anim = "swim", Mood = "calm" }, nil, "serpent")
		M:cue("fin_river", { on = true, soft = true, door = M:marker("Door").Position })
		M:cue("look", { at = snake.Position + V3(0, 5, 0), time = 0.9 })
		M:spawn(function() -- past every window in turn, and up at the end of the row
			local t = 0
			while t < 5 and snake.Parent do
				local dt = M:wait(0.06)
				t += dt
				Actor.move(snake, snake.CFrame + side * 13 * dt, 13)
			end
			-- and at the door it turns, and puts its head in to hear
			local p0, turned = snake.Position, 0
			while turned < 1 and snake.Parent do
				turned = math.min(1, turned + M:wait(0.06) / 0.9)
				Actor.move(snake, Kit.face(p0:Lerp(V3(M:marker("Door").Position.X, at.Y + 0.6, p0.Z) + inwards * 8.4, turned), side:Lerp(inwards, turned)), 4)
			end
			M:anim(snake, "listen")
		end)
		M:sound("bell_tower", at)
		M:wait(1)
		M:toast("serpent_kind", "good")
		M:sound("bell_tower", M:marker("Till").Position)
		M:cue("shake", { k = 0.4, time = 1.5 })
		for _, c in people do if c.a.Parent then
			H.halt(c.a)
			M:anim(c.a, if c.bad then "idle" else "nervous") -- the only answer is in the room, not on the screen
			c.a:SetAttribute("Mood", if c.bad then "cold" else "afraid")
		end end
		M:wait(3.4)
		M:toast("serpent_kind2", "info")
		M:wait(2.6)
		for _, c in people do if c.a.Parent and not c.bad then M:anim(c.a, "idle") end end
		return true
	elseif h == "wronged" then
		M:toast("serpent_wronged", "bad")
		M:cue("fin_river", { on = true, door = M:marker("Door").Position })
		M:sound("splash", M:marker("Door").Position)
		local t = 0
		M:every(1, function(dt)
			t += dt
			for _, p in M:up() do M:cueTo(p, "slow", { k = 0.72, time = 1.3 }) end
			if t > 40 then M:cue("fin_river", { on = false }) return false end
			return true
		end)
	end
	return false
end
-- 4. the dragon finds him. True: the first opening is a gift
function Allies.dragon(M, hollow)
	local h = how(M, "dragon")
	if not h then return false end
	local at, inwards = street(M, 40, hollow.Position.X)
	at = M:ground(at, 60, 4) -- on the roofs opposite
	local hunt = M.flags.dragonHunt
	local kind = hunt and hunt.last or "cinder"
	local dragon = M:actor("dragon", Kit.face(at, inwards), { Anim = "idle", Mood = if h == "kind" then "calm" else "angry", LookAt = hollow.Position + V3(0, 5, 0), Look = { groups = { type = kind }, colors = {} } }, nil, "dragon")
	M:sound("dragon_growl", at)
	M:cue("shake", { k = 0.5, time = 1.2 })
	M:cue("fin_eye", { at = at + V3(0, 22, 0) })
	M.data.dragon = dragon
	if h == "kind" then
		H.film(M, "DragonEye", { seconds = 3, at = at + V3(0, 22, 0), text = M:line("dragon_kind") })
		dragon:SetAttribute("Aim", hollow.Position + V3(0, 3, 0))
		M:anim(dragon, "breathe")
		M:sound("dragon_breath", hollow.Position)
		M:wait(1.2)
		M:fx(if kind == "cinder" then "breathFire" else "breathStorm", CFrame.lookAt(hollow.Position + inwards * -12 + V3(0, 6, 0), hollow.Position + V3(0, 2, 0)), { time = 2 })
		M:wait(2)
		M:fx("smoke", CFrame.new(hollow.Position + V3(0, 4, 0)))
		M:toast("dragon_kind2", "good")
		return true
	end
	M:toast("dragon_wronged", "bad")
	M:spawn(function()
		for _ = 1, 4 do
			M:wait(11)
			local p = M:nearest(hollow.Position)
			if not Combat.active or not p or M.data.stage ~= 1 then return end
			dragon:SetAttribute("Aim", M:pos(p))
			M:anim(dragon, "breathe")
			local foot = M:ground(M:feet(p))
			Combat.slam({ at = foot + inwards * -14, dir = inwards, len = 28, width = 6, shape = "line", time = 1.5, dmg = 14, noward = true, kind = "fire", color = "#ff7a2a" })
			M:wait(1.5)
			M:fx("breathFire", CFrame.lookAt(foot + inwards * -14 + V3(0, 6, 0), foot), { time = 1 })
			M:sound("dragon_breath", foot)
		end
	end)
	return false
end
-- 5. the unicorn will not bow to a coat. Kind: call with the true one. Wronged: returns 1 more false one
function Allies.unicorn(M) return how(M, "unicorn") end
function Allies.unicornBows(M, truth, mid)
	local u = M:actor("unicorn", H.facing(M:ground(M:marker("FinaleHollow").Position), mid), { Anim = "walk", Trust = 1 }, nil, "unicorn")
	M:sound("unicorn_chime", u.Position)
	M:cue("look", { at = u.Position + V3(0, 6, 0), time = 0.9 })
	M:toast("unicorn_kind", "good")
	local stop = truth.Position + Kit.unit((mid - truth.Position) * FLAT) * 6.5
	H.go(M, u, { mid + V3(0, 0, -3), stop }, 7, function()
		if not truth.Parent then return end
		Actor.move(u, H.facing(u.Position, truth.Position), 0)
		M:anim(u, "bow")
		M:sound("unicorn_snort", u.Position)
	end)
	M.data.unicornActor = u
end
-- 6. the phoenix: once, whoever is on the floor gets up. It watches from the siege's end on; nobody down? then it comes for the lamps (Allies.phoenixEarly)
local function bird(M, at)
	local b = M:actor("phoenix", CFrame.new(at + V3(0, 9, 0)), { Anim = "hover", Heat = 1 }, nil, "phoenix")
	M:sound("phoenix_sing", at)
	M:cue("look", { at = at + V3(0, 8, 0), time = 0.7 })
	M:fx("embers", CFrame.new(at + V3(0, 5, 0)), { n = 40 })
	M:fx("heal", CFrame.new(at + V3(0, 2, 0)))
	M:spawn(function()
		M:wait(6)
		M:anim(b, "takeoff")
		M:wait(1)
		b:Destroy()
	end)
end
function Allies.phoenixWatch(M)
	local a = M.flags.allies and M.flags.allies.phoenix
	if a ~= "kind" then return end
	M:every(0.3, function()
		if M.data.came and M.data.came.phoenix then return false end
		for _, p in M:players() do
			if not M:isUp(p) then
				how(M, "phoenix")
				local at = M:feet(p)
				for _, q in M:players() do if not M:isUp(q) then Players.revive(q) else Players.heal(q, 30) end end
				bird(M, at)
				M:toast("phoenix_kind", "good")
				H.voices(M, 10)
				return false
			end
		end
		return true
	end)
end
function Allies.phoenixEarly(M, at)
	local h = how(M, "phoenix")
	if h == "kind" then
		bird(M, at)
		H.heal(M, 60, true)
		H.voices(M, 15)
		M:toast("phoenix_early", "good")
	elseif h == "wronged" then
		M:cue("fin_ash", { at = at })
		M:toast("phoenix_wronged", "bad")
		H.voices(M, -15)
	end
end
return Allies
