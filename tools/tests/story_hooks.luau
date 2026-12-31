--!nocheck
-- lune run tools/tests/story_hooks : every hook (server/Hooks) runs to its end on a bare road and a bare street, leaves nobody behind, and never needs more than twelve seconds. Owner: characters.
local fs, luau, task, R = require("@lune/fs"), require("@lune/luau"), require("@lune/task"), require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame.new
local clock, live, sent = 0, {}, {}
local spots = { Customer = CF(0, 0, -9), QueueStart = CF(74, 0, -16), QueueEnd = CF(-74, 0, -16), HollowEnter = CF(-70, 0, -15), Till = CF(0, 3, -4), Door = CF(0, 0, 0) }
local Cast = { spot = function(n) return spots[n] end, path = function(to) return { V3(to.X * 0.4, 0, -13), to } end }
local function part(model, cf, attrs)
	local p = { model = model, CFrame = cf, Position = cf.Position, Parent = true, a = table.clone(attrs or {}), acts = {} }
	function p:SetAttribute(k, v) self.a[k] = v end
	function p:GetAttribute(k) return self.a[k] end
	function p:Destroy() self.Parent = nil live[self] = nil end
	live[p] = true
	return p
end
local ACT = {}
for n in string.gmatch(fs.readFile("src/client/Anim/folk_acts.luau"), "function A%.(%w+)%(") do ACT[n] = true end
local bad = 0
local function fail(...) bad += 1 print("FAIL", ...) end
local Actor = { folder = function() return {} end, spawn = function(m, cf, at) return part(m, cf, at) end, anim = function(p, n) if not ACT[n] then fail("nobody can act", n) end table.insert(p.acts, n) p.a.Anim = n end,
	walk = function(p, way, speed) local d = 0 local l = p.Position for _, q in way do d += (q - l).Magnitude l = q end clock += d / speed p.Position = l p.CFrame = CF(l) return true end }
local wait = { wait = function(t) clock += t or 0.03 return t end, spawn = function(f, ...) local t = clock f(...) clock = t end, delay = function() end }
local Looks = { finish = function(l) return l end, ambrose = { person = "ambrose" } }
local mods = { Net = { all = function(k, id, a) table.insert(sent, { k, id, a, clock }) end }, Items = { wandModel = function() return "wand_x" end }, Actor = Actor, Looks = Looks }
local env = setmetatable({ game = { GetService = function() return { WaitForChild = function() return setmetatable({}, { __index = function(_, k) return k end }) end } end }, workspace = { Raycast = function() return nil end }, Vector3 = R.Vector3, CFrame = R.CFrame, Enum = R.Enum, RaycastParams = { new = function() return {} end },
	require = function(x) if x == "./State" then return { data = { flags = { firstWand = {}, lastWand = {} } } } end return mods[x] end, task = wait, warn = function(m) fail(m) end }, { __index = getfenv() })
local Hooks = luau.load(fs.readFile("src/server/Hooks.luau"), { environment = env, debugName = "Hooks" })()
for n = 1, Hooks.n do
	clock, sent = 0, {}
	local seen = {}
	local spawn0 = Actor.spawn
	Actor.spawn = function(...) local p = spawn0(...) table.insert(seen, p) return p end
	if not Hooks.play(Cast, n) then fail(n, "did not play") end
	Actor.spawn = spawn0
	local films = 0
	for _, q in sent do if q[1] == "Cutscene" then films += 1 if math.abs(q[3].seconds - clock) > 1.2 then fail(n, string.format("the film is %.1f s and the play %.1f s", q[3].seconds, clock)) end end end
	if films ~= 1 then fail(n, films, "films") end
	if clock > 12 then fail(n, "too long", clock) end
	if next(live) then fail(n, "somebody is left standing there") end
	local who = {}
	for _, p in seen do table.insert(who, (p.a.Look and p.a.Look.person or p.model) .. " " .. table.concat(p.acts, " ")) end
	print(string.format("hook %d  %.1f s  ", n, clock) .. table.concat(who, " | "))
end
print(if bad == 0 then "STORY HOOKS OK" else bad .. " FAULTS")
if bad > 0 then require("@lune/process").exit(1) end
