--!nocheck
-- lune run tools/tests/away_forgeview : runs the real src/client/ForgeView.luau from show to hide on the real map, with Lune's Roblox instances (which refuse a wrong property name or type) and stand-ins for services,
-- Camera, Controls and Audio. Checks buttons, signals, cleaning up, opening twice, leaving halfway. It is not Roblox: nothing is drawn, no engine physics, no particles. Owner: forge.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 if fails < 30 then print("FAIL " .. msg) end end end
local Kit = require("../../world/lib/Kit")
local map = require("../../world/Forge")(Kit)
local clock, later = 0, {}
local function signal()
	local s = { list = {} }
	function s:Connect(f) local c = { f = f } table.insert(s.list, c) function c:Disconnect() local i = table.find(s.list, c) if i then table.remove(s.list, i) end end return c end
	function s:Fire(...) for _, c in table.clone(s.list) do c.f(...) end end
	return s
end
local rendered = signal()
local bound = {}
local children, bulk = { Forge = map }, 0
local world = { FindFirstChild = function(_, n) return children[n] end, BulkMoveTo = function(_, ps, cs, m)
	bulk += 1
	check(#ps == #cs, "BulkMoveTo lengths")
	for i, p in ps do p.CFrame = cs[i] end
end }
-- Instance.new as Roblox has it, but a folder parented to workspace is only written down, since the stand-in workspace is a table
local parented = {}
local realNew = R.Instance.new
local proxyFolders = {}
local env
env = {
	CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, NumberRange = R.NumberRange, NumberSequence = R.NumberSequence, NumberSequenceKeypoint = R.NumberSequenceKeypoint, ColorSequence = R.ColorSequence,
	typeof = function(v) local t = typeof(v) return t end, warn = function(...) table.insert(parented, { ... }) end, workspace = world,
	os = { clock = function() return clock end }, UserSettings = function() error("not here") end,
	task = { delay = function(t, f) table.insert(later, { clock + t, f }) end, spawn = function(f) end, wait = function() end },
	Instance = { new = function(c) return realNew(c) end },
}
local emitted = 0
local cache = {}
local cams, shakes, rumbles, played, missing = {}, 0, 0, {}, {}
local CameraS = { lock = function(cf, s, f) assert(typeof(cf) == "CFrame" and type(s) == "number" and type(f) == "number") table.insert(cams, { cf, s, f }) end, release = function() table.insert(cams, "free") end, setUIMode = function(on, k) cams.ui = on assert(k == "forge") end, shake = function() shakes += 1 end, punchFov = function() end }
local ControlsS = { pressed = signal(), isDown = function(a) return a == "Cast" and cams.hold == true end, rumble = function(l, h, s) rumbles += 1 assert(l <= 1 and h <= 1 and s > 0) end }
local soundsSrc = fs.readFile("src/shared/gen/Sounds.luau")
local function has(n) return string.find(soundsSrc, "[%[%s,{\"]" .. n .. "[%]\"]*%s*=") ~= nil end
local AudioS = { has = function(n) return has(n) end, play = function(n, at, o) played[n] = (played[n] or 0) + 1 if not has(n) then missing[n] = true end return { stop = function() played.stopped = true end } end }
local function loadFile(path)
	if cache[path] then return cache[path] end
	local e = {}
	for k, v in env do e[k] = v end
	local dir = string.match(path, "^(.*)/")
	e.require = function(m)
		if type(m) == "string" then return loadFile(dir .. "/" .. (string.gsub(m, "^%./", "")) .. ".luau") end
		return m.load()
	end
	e.game = { GetService = function(_, n)
		if n == "RunService" then return { RenderStepped = rendered, BindToRenderStep = function(_, n, _, f) bound[n] = rendered:Connect(f) end, UnbindFromRenderStep = function(_, n) bound[n]:Disconnect() bound[n] = nil end } end
		if n == "ReplicatedStorage" then return { WaitForChild = function(_, k) return k == "Shared" and setmetatable({}, { __index = function(_, m) return { load = function() return loadFile("src/shared/" .. m .. ".luau") end } end }) or nil end } end
		return {}
	end }
	e.script = { Parent = { FindFirstChild = function(_, n) local t = ({ Camera = CameraS, Controls = ControlsS, Audio = AudioS })[n] return t and { load = function() return t end } end } }
	cache[path] = luau.load(fs.readFile(path), { debugName = path, environment = e })()
	return cache[path]
end
-- instances may not be parented to a table: let `x.Parent = workspace` through by giving the script a real folder there
local ws = realNew("Folder")
map.Parent = ws
setmetatable(world, { __index = ws })
local src = fs.readFile("src/client/ForgeView.luau")
fs.writeDir("build/test")
local patched, n = string.gsub(src, "folder%.Parent = workspace\n", "folder.Parent = workspace.Root\n")
check(n == 1, "test out of date: folder.Parent = workspace")
world.Root = ws
-- lune cannot emit particles: count them instead
patched = string.gsub(patched, "q%.e:Emit%(", "workspace.Emit(")
world.Emit = function(k) emitted += k check(k >= 1 and k <= 100, "Emit " .. tostring(k)) end
cache["src/shared/Signal.luau"] = { new = signal }
do
	local e = {}
	for k, v in env do e[k] = v end
	fs.writeFile("build/test/ForgeView.luau", patched)
end
local V = (function()
	local old = fs.readFile
	return loadFile("build/test/ForgeView.luau")
end)()
V.init()
local heard = {}
V.changed:Connect(function(what, data) table.insert(heard, what == "act" and data or what) end)
local function tick(sec)
	local n = math.floor(sec * 60 + 0.5)
	for _ = 1, n do
		clock += 1 / 60
		rendered:Fire(1 / 60)
		for i = #later, 1, -1 do if later[i][1] <= clock then local f = table.remove(later, i)[2] f() end end
	end
end
local wand = { wood = "yew", core = "phoenix", rune = "spark", handle = "brass", grade = 80 }
-- 1 the whole thing with buttons
check(V.show(wand, "spark", { own = true }) == true, "show refused")
check(cams.ui == true and #cams >= 1, "camera not taken")
check(V.isOpen() and V.act() == "arrive", "should be arriving")
for _ = 1, 14 do
	ControlsS.pressed:Fire("Cast")
	tick(0.62)
end
tick(6)
check(V.act() == "ready", "should be ready, is " .. tostring(V.act()))
check(V.hints()[1].action == "Cast", "hints")
cams.hold = true
tick(12)
check(V.act() == "done", "should be done, is " .. tostring(V.act()))
check(table.find(heard, "melted") and table.find(heard, "ready") and table.find(heard, "done"), "signals missing: " .. table.concat(heard, " "))
check(emitted > 300, "too few particles: " .. emitted)
check(shakes >= 6 and rumbles >= 10, "no shake or rumble")
local fold = ws:FindFirstChild("ForgeView")
local ems, parts = 0, 0
for _, d in fold:GetDescendants() do if d.ClassName == "ParticleEmitter" then ems += 1 end if d:IsA("BasePart") then parts += 1 end end
print(string.format("one show: %d particles in bursts, %d emitters, %d made parts, %d camera moves", emitted, ems, parts, #cams))
check(ems <= 40, "too many emitters: " .. ems)
ControlsS.pressed:Fire("Back")
check(not V.isOpen() and cams[#cams] == "free" and cams.ui == false, "Back should close and free the camera")
tick(1)
check(ws:FindFirstChild("ForgeView") == nil, "left things behind")
check(#rendered.list == 0 and #ControlsS.pressed.list == 0, "connections left")
check(played.stopped, "the fire bed was not stopped")
-- 2 the short one driven by a panel, as the BIND step would
cams.hold = false
check(V.show(wand, "crown", { short = true, metal = false }), "short show refused")
tick(4.2)
check(V.act() == "ready", "short: should be ready, is " .. tostring(V.act()))
for i = 1, 180 do V.brand(i / 180) tick(1 / 60) end
tick(6)
check(V.act() == "done", "short: should be done, is " .. tostring(V.act()))
-- 3 open again without closing, leave halfway, bad input
check(V.show(wand, "moon", {}), "second show refused")
tick(1)
check(V.show(wand, "leaf", {}), "third show refused")
tick(2)
V.hide()
V.hide()
tick(2)
check(#ws:GetChildren() == 1, "stage not clean: " .. #ws:GetChildren())
check(V.show(wand, "no such rune", {}) == false and V.show(nil, "leaf") == false, "bad input accepted")
check(V.pump(1) == 0, "pump while closed")
V.brand(1)
V.heat(1)
for w, _ in loadFile("src/shared/Items.luau").materials do
	if table.find(loadFile("src/shared/Items.luau").woods, w) then
		check(V.show({ wood = w, core = "none", rune = "none" }, "leaf", { short = true }), "no show for " .. w)
		tick(0.3)
		V.hide()
		tick(1)
	end
end
do -- the bucket, with a button, then by itself
	local n = #heard
	check(V.quench(wand, "leaf", { own = true, metal = true }), "quench refused")
	tick(2.5)
	check(V.isOpen() and V.act() == "dunk", "quench should wait")
	ControlsS.pressed:Fire("Cast")
	tick(5)
	check(table.find(heard, "quenched", n) ~= nil and not V.isOpen(), "quench should end and close")
	check(V.quench(wand, "leaf", {}), "second quench refused")
	tick(7)
	check(not V.isOpen(), "quench by itself should close")
end
do -- the hook the crafting bench calls after BIND
	local lifted, backs, dones = 0, 0, 0
	V.lift = function() lifted += 1 return function() backs += 1 end end
	check(V.beat("seal", {}, function() end) == false, "only the quench is ours")
	V.show(wand, "leaf", { short = true, metal = true })
	tick(1)
	V.hide()
	tick(1)
	local press = V.beat("quench", { burn = "neat" }, function() dones += 1 end)
	check(type(press) == "function" and V.act() == "dunk" and lifted == 1, "beat should start")
	tick(8)
	check(dones == 1 and backs == 1 and not V.isOpen(), `beat should end once by itself: {dones} {backs}`)
	press()
	check(dones == 1, "a late press must do nothing")
	press = V.beat("quench", nil, function() dones += 1 end)
	tick(1)
	press() -- in it goes
	tick(0.3)
	check(dones == 1 and V.isOpen(), "the first press plunges, it does not skip")
	tick(1.5)
	press()
	check(dones == 2 and not V.isOpen(), "the second press should skip")
	tick(2)
end
do -- a bench that skips on its own (CraftBeats without our button): the furnace must get out of the way
	local gone, dones = false, 0
	V.lift = function() return function() end, function() end, function() return gone end end
	V.beat("quench", {}, function() dones += 1 end)
	tick(1)
	check(V.isOpen(), "closed too early")
	gone = true
	tick(0.1)
	check(not V.isOpen() and dones == 1, "the furnace stays on top of the next game")
	V.lift = nil
	tick(2)
end
children.Forge = nil
check(V.show(wand, "leaf") == false, "no map should mean no show")
check(#parented == 1, "it should warn once")
local m = {}
for n in missing do table.insert(m, n) end
check(#m == 0, "sounds that do not exist: " .. table.concat(m, ", "))
print(if fails == 0 then "away_forgeview: all good" else "away_forgeview: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
