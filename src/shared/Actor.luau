--!strict
-- Server-side handle for a person/creature drawn by the clients. Owner: lead.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Actor = {}
function Actor.folder(): Folder
	local f = workspace:FindFirstChild("Actors")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Actors"
		f.Parent = workspace
	end
	return f :: Folder
end
-- attrs.Look may be a table (encoded for you). size = collider size (feet at cf).
function Actor.spawn(model: string, cf: CFrame, attrs: { [string]: any }?, size: Vector3?, name: string?): Part
	local p = Instance.new("Part")
	p.Name = name or model
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.CFrame = cf
	p:SetAttribute("Model", model)
	p:SetAttribute("Anim", "idle")
	p:SetAttribute("AnimT0", workspace:GetServerTimeNow())
	p:SetAttribute("Seed", math.random(1, 1e6))
	for k, v in attrs or {} do
		p:SetAttribute(k, if type(v) == "table" then HttpService:JSONEncode(v) else v)
	end
	if size then -- hit box, sits on the feet
		local h = Instance.new("Part")
		h.Name = "Hit"
		h.Size = size
		h.CFrame = cf * CFrame.new(0, size.Y / 2, 0)
		h.Transparency = 1
		h.CanCollide = false
		h.Massless = true
		h.Anchored = true
		h.Parent = p
	end
	p.Parent = Actor.folder()
	CollectionService:AddTag(p, "Actor")
	return p
end
function Actor.move(p: Part, cf: CFrame, speed: number?)
	p.CFrame = cf
	local h = p:FindFirstChild("Hit") :: Part?
	if h then h.CFrame = cf * CFrame.new(0, h.Size.Y / 2, 0) end
	if speed then p:SetAttribute("Speed", speed) end
end
function Actor.anim(p: Part, name: string)
	p:SetAttribute("AnimT0", workspace:GetServerTimeNow())
	p:SetAttribute("Anim", name)
end
-- says a line out loud (client/Voices). who = id in PeopleWay; "" hushes
local lines = 0
function Actor.say(p: Part, text: string)
	lines += 1
	p:SetAttribute("Say", lines .. "|" .. text)
end
-- nobody is at full pace at once, or stops dead: since = seconds under way, left = studs still to go
function Actor.pace(speed: number, since: number, left: number): number
	return math.max(0.7, math.min(speed, speed * (0.3 + since * 1.25), 0.8 + left * 1.7))
end
-- turns on the spot as a person does: the eyes go first (attribute Turning, read by client/ActorRenderer), then the body, softly begun and softly ended, no faster than feet can follow. Yields. on = asked at every step; false: he leaves it
function Actor.turn(p: Part, to: CFrame, on: (() -> boolean)?): boolean
	local from, at = p.CFrame.Rotation, p.Position
	local angle = math.acos(math.clamp(from.LookVector:Dot(to.LookVector), -1, 1))
	local n = math.max(3, math.ceil((0.25 + 0.5 * angle) / 0.05)) -- a quarter turn: a second
	local done = true
	if angle > 0.5 then
		p:SetAttribute("Turning", at + to.LookVector * 9 + Vector3.new(0, 4.7, 0))
		task.wait(0.14)
	end
	for i = 1, n do
		if not p.Parent or (on and not on()) then done = false break end
		local q = i / n
		Actor.move(p, CFrame.new(at) * from:Lerp(to.Rotation, q * q * (3 - 2 * q)), 0)
		task.wait(0.05)
	end
	p:SetAttribute("Turning", nil)
	return done and p.Parent ~= nil
end
-- walks in a straight line (or through points); yields. Returns false if the actor went away.
-- set by server/Customers: how to get past other people. (p, dir, v, dt, state) → position, speed, or nil: straight on. Without it: straight on
Actor.steer = nil :: any
Actor.mate = {} :: { [any]: any } -- two who go together: neither steps aside for the other
-- set by server/Customers on the forest road: how high the ground is here (or nil). Led straight from point to point, people floated a knee's height over every dip (tools/folk_ground.py)
Actor.floor = nil :: any
function Actor.onGround(pos: Vector3, was: number, step: number): Vector3 -- was: how high he stood; no faster up or down than a path is steep
	local y = Actor.floor and Actor.floor(pos)
	if not y then return pos end
	local most = 0.05 + step * 0.9
	return Vector3.new(pos.X, was + math.clamp(y - was, -most, most), pos.Z)
end
function Actor.walk(p: Part, points: { Vector3 }, speed: any, face: CFrame?): boolean -- speed: a number, or a function asked at every step (somebody who keeps up with another)
	local quick = if type(speed) == "function" then speed() else speed
	Actor.anim(p, if quick > 11 then "run" else "walk")
	local t0, last = os.clock(), points[#points]
	local o = { a = p.Position, stuck = 0, room = 3 } :: any
	for i, target in points do
		o.b, o.best, o.since = target, 1e9, os.clock()
		while p.Parent do
			local d = (target - p.Position) * Vector3.new(1, 0, 1)
			if d.Magnitude < (if i == #points or not o.on then 0.25 else 0.9) then break end
			local dt = task.wait(0.05)
			local v = Actor.pace(if type(speed) == "function" then speed() else speed, os.clock() - t0, ((last - p.Position) * Vector3.new(1, 0, 1)).Magnitude)
			local step = math.min(d.Magnitude, v * dt)
			local pos = p.Position + d.Unit * step
			if Actor.steer then
				if d.Magnitude < o.best - 0.4 then o.best, o.since = d.Magnitude, os.clock() end
				o.stuck = os.clock() - o.since
				local to, real = Actor.steer(p, d.Unit, step / math.max(dt, 1e-3), dt, o)
				o.on = to ~= nil
				if to then
					pos, v = to, real
					step = v * dt
				end
			end
			local k = step / math.max(d.Magnitude, 1e-3)
			pos = Vector3.new(pos.X, p.Position.Y + (target.Y - p.Position.Y) * k, pos.Z)
			pos = Actor.onGround(pos, p.Position.Y, step)
			local cur = p.CFrame.LookVector * Vector3.new(1, 0, 1)
			local look = cur:Lerp(d.Unit, math.min(1, dt * 5))
			if look.Magnitude < 0.05 then look = d.Unit end
			Actor.move(p, CFrame.lookAt(pos, pos + look), v)
		end
		if not p.Parent then return false end
	end
	Actor.anim(p, "idle")
	p:SetAttribute("Speed", 0)
	if face then
		if not Actor.turn(p, face.Rotation) then return false end
	end
	return p.Parent ~= nil
end
return Actor
