--!nocheck
-- lune run tools/hook_film <out, not named .json> [frames] : plays server/Hooks on a bare stage with the real people moved by the game's own code, and writes what the camera of films.Unseen sees at so many moments. Drawn by tools/hook_film.mjs. Owner: characters.
local fs, luau, process, serde, R = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local Pose = require("./folk_pose")
local V3, CF = R.Vector3.new, R.CFrame.new
local N = tonumber(process.args[2]) or 6
local spots = { Customer = CF(0, 0, -9), QueueStart = CF(74, 0, -16), QueueEnd = CF(-74, 0, -16), HollowEnter = CF(-70, 0, -15), Till = CF(0, 3, -4), Door = CF(0, 0, 0) }
local Cast = { spot = function(n) return spots[n] end, path = function(to) return { V3(to.X * 0.4, 0, -13), to } end }
local clock, live, film, jobs = 0, {}, nil, {}
local function person(model, cf, attrs)
	local who = attrs.Look and attrs.Look.person or model
	local p = { who = who, Parent = true, P = Pose.new(who, { seed = 3 + #live * 5, mood = nil, attrs = attrs, groups = attrs.Look and attrs.Look.groups }), a = attrs, CFrame = cf, Position = cf.Position, feet = 0 }
	function p:SetAttribute(k, v) self.a[k] = v end
	function p:GetAttribute(k) return self.a[k] end
	function p:Destroy() self.Parent = nil end
	p.P:play("idle")
	for _ = 1, 40 do p.P:step(1 / 30) end
	table.insert(live, p)
	return p
end
local task = {}
function task.wait(t) local till = clock + (t or 0.03) repeat coroutine.yield() until clock >= till return t end
function task.spawn(f, ...) local a = { ... } table.insert(jobs, coroutine.create(function() f(table.unpack(a)) end)) end
task.delay = function() end
local Actor = { folder = function() return {} end, spawn = function(m, cf, at) return person(m, cf, at) end, anim = function(p, n) p.a.Anim = n p.P:play(n) end }
function Actor.walk(p, way, speed, face)
	Actor.anim(p, "walk")
	for i, q in way do
		while true do
			local d = (q - p.Position) * V3(1, 0, 1)
			if d.Magnitude < 0.2 then break end
			local v = math.min(speed, 1 + d.Magnitude * (if i == #way then 2.2 else 99))
			local step = math.min(d.Magnitude, v / 30)
			local at = p.Position + d.Unit * step
			local cur = p.CFrame.LookVector
			p.CFrame = CF(at, at + (cur + (d.Unit - cur) * 0.2))
			p.Position, p.speed = at, v
			coroutine.yield()
		end
	end
	p.speed = 0
	if face then p.CFrame = face - face.Position + p.Position end
	Actor.anim(p, "idle")
	return true
end
local mods = { Net = { all = function(k, id, a) if k == "Cutscene" then film = a end end }, Items = { wandModel = function() return "wand" end }, Actor = Actor, Looks = { finish = function(l) return l end, ambrose = { person = "ambrose", groups = { extra = "staffL" } } } }
local env = setmetatable({ game = { GetService = function() return { WaitForChild = function() return setmetatable({}, { __index = function(_, k) return k end }) end } end }, workspace = { Raycast = function() return nil end }, Vector3 = R.Vector3, CFrame = R.CFrame, Enum = R.Enum, RaycastParams = { new = function() return {} end },
	require = function(x) if x == "./State" then return { data = { flags = { firstWand = {}, lastWand = {} } } } end return mods[x] end, task = task, warn = print, pcall = function(f, ...) return true, f(...) end }, { __index = getfenv() })
local Hooks = luau.load(fs.readFile("src/server/Hooks.luau"), { environment = env })()
local out = {}
do local p = Pose.new("ned", {}) p:play("idle") p:step(1 / 30) p:solve() end -- everything read before the clock starts (a file read inside a play would lose its turn)
local function ease(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
for n = 1, Hooks.n do
	clock, live, film, jobs = 0, {}, nil, {}
	local over = false
	table.insert(jobs, coroutine.create(function() Hooks.play(Cast, n) over = true end))
	local shots, k = {}, 1
	while not over do
		for i = 1, #jobs do if coroutine.status(jobs[i]) ~= "dead" then local ok, e = coroutine.resume(jobs[i]) if not ok then print("ERR", n, e) over = true end end end
		if over then break end
		clock += 1 / 30
		for _, p in live do
			p.P.s.speed = p.speed or 0
			local l = p.a.LookAt
			p.P.s.root = CF()
			p.P.s.lookAt = if l then p.CFrame:PointToObjectSpace(l) else V3(0, 4.6, -8)
			p.P:step(1 / 30)
		end
		if not film then print("no film", n, clock, #live) break end
		local due = (k - 0.5) / N * film.seconds
		if clock >= due and k <= N then
			local q = ease(clock / film.seconds)
			local s = { n = n, t = clock, from = film.from:Lerp(film.to, q), at = film.at0:Lerp(film.at1, q), fov = film.fov0 + (film.fov1 - film.fov0) * q, people = {}, street = n >= 3 }
			s.from, s.at = { s.from.X, s.from.Y, s.from.Z }, { s.at.X, s.at.Y, s.at.Z }
			for _, p in live do
				local w = {}
				for b, cf in p.P:solve() do w[b] = { (p.CFrame * cf):GetComponents() } end
				table.insert(s.people, { who = p.who, w = w, wand = p.a.Holding ~= nil, lamp = if p.a.Lamp then { (p.CFrame * CF(-1.25, 0, -0.35)):GetComponents() } else nil })
			end
			table.insert(shots, s)
			k += 1
		end
	end
	for _, s in shots do table.insert(out, s) end
end
fs.writeFile(process.args[1], serde.encode("json", out))
print(#out, "frames")
