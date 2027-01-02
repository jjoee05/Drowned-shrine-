--!nocheck
-- lune run tools/folk_route <in.json> <out.json> : a person led as in the game: the server's own shared/Actor.walk at twenty steps a second, the spring of client/ActorRenderer, the body of tools/folk_pose. Owner: characters.
-- in = [{ who, route = [{ to=[x,z], face=degrees, speed, wait=s }], times=[..], seed }]; frames come turned as he is turned, so a film stands still around him. Also prints what is stiff: a joint that snaps, a foot that slides.
-- folk_film takes it with --pose tools/folk_route
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local function load(path, env) return luau.load(fs.readFile(path), { debugName = path, environment = setmetatable(env, { __index = getfenv() }) })() end
local Pose = load("tools/folk_pose.luau", { require = function(s) return if s == "@lune/process" then { args = {} } else require(s) end })
local CF, V3 = R.CFrame.new, R.Vector3.new
local Route = {}
-- f(P, root, t, dt, state) is called after every sixtieth of a second
function Route.run(q, f)
	local clock, attrs = 0, q.attrs or {}
	local P = Pose.new(q.who, { seed = q.seed, attrs = attrs, mood = q.mood })
	local part = { Parent = true, CFrame = CF(0, 0, 0), FindFirstChild = function() end, SetAttribute = function(_, k, v) if k == "Anim" then P:play(v) end attrs[k] = v end }
	setmetatable(part, { __index = function(s, k) if k == "Position" then return rawget(s, "CFrame").Position end end })
	local waiter
	local env = { game = { GetService = function() return {} end }, workspace = { GetServerTimeNow = function() return clock end }, os = setmetatable({ clock = function() return clock end }, { __index = os }), CFrame = R.CFrame, Vector3 = R.Vector3,
		task = { wait = function(s) local t0 = clock waiter = clock + (s or 0) coroutine.yield() return clock - t0 end } }
	local Actor = load("src/shared/Actor.luau", env)
	local co = coroutine.create(function()
		for _, r in q.route do
			if r.to then
				local face = r.face and CF(r.to[1], 0, r.to[2]) * R.CFrame.Angles(0, math.rad(r.face), 0)
				Actor.walk(part, { V3(r.to[1], 0, r.to[2]) }, r.speed or 4.4, face)
			elseif r.anim then Actor.anim(part, r.anim) end
			env.task.wait(r.wait or 0)
		end
	end)
	waiter = 0
	local cf, sv, dt = part.CFrame, V3(0, 0, 0), 1 / 60
	local s = P.s
	while coroutine.status(co) ~= "dead" do
		clock += dt
		if clock >= waiter then local ok, e = coroutine.resume(co) if not ok then error(e) end end
		local root = part.CFrame -- as in client/ActorRenderer
		local off = cf.Position - root.Position
		local k, b = math.exp(-11 * dt), sv + off * 11
		local at, vel = root.Position + (off + b * dt) * k, (sv - b * 11 * dt) * k
		sv = vel
		cf = cf.Rotation:Lerp(root.Rotation, 1 - math.exp(-dt * 9)) + at
		s.speed += ((vel * V3(1, 0, 1)).Magnitude - s.speed) * math.min(1, dt * 25)
		s.root = cf
		s.lookAt = attrs.Turning or if q.look then V3(table.unpack(q.look)) else nil
		P.t += dt
		s.animT = P.t - (P.t0 or 0)
		Pose.load("src/client/Anim/customer.luau")(P.rig, s, P.t + 10, dt)
		f(P, cf, clock, dt, s)
	end
end
if process.args[2] then
	local all = {}
	for _, q in serde.decode("json", fs.readFile(process.args[1])) do
		local i, frames = 1, {}
		local last, lastV, worst, foot = {}, {}, {}, { R = 0, L = 0 }
		Route.run(q, function(P, root, t, dt, s)
			local w = P:solve()
			for n, c in w do
				if not (n == "Head" or n == "Chest" or n == "Hips" or string.find(n, "^Thigh") or string.find(n, "^Shin") or string.find(n, "^Foot") or string.find(n, "^Hand")) then continue end
				local r = (root * c).Rotation
				if last[n] then
					local ax, a = (last[n]:Inverse() * r):ToAxisAngle()
					local v = last[n]:VectorToWorldSpace(ax) * (a / dt)
					if lastV[n] and t > 0.5 then
						local acc = (v - lastV[n]).Magnitude
						if acc > (worst[n] and worst[n][1] or 0) then worst[n] = { acc, t, v.Magnitude } end
					end
					lastV[n] = v
				end
				last[n] = r
			end
			if i <= #q.times and t >= q.times[i] then
				local o = {}
				for n, c in w do o[n] = { (root.Rotation * c):GetComponents() } end
				table.insert(frames, o)
				i += 1
			end
		end)
		local l = {}
		for n, x in worst do table.insert(l, { n, x }) end
		table.sort(l, function(a, b) return a[2][1] > b[2][1] end)
		local o = {}
		for j = 1, 9 do if l[j] then table.insert(o, string.format("%s %.1f at %.2fs", l[j][1], l[j][2][1], l[j][2][2])) end end
		print(q.who .. ": quickest change of turning (rad/s in one frame): " .. table.concat(o, ", "))
		while #frames < #q.times do table.insert(frames, frames[#frames]) end
		table.insert(all, frames)
	end
	fs.writeFile(process.args[2], serde.encode("json", all))
end
return Route
