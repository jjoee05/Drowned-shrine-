--!nocheck
-- A client world for the effects, the light and the cutscenes: Lune's own Roblox instances (they refuse a wrong property name or type) with a clock, a scheduler and stand-ins for what Lune cannot do. Owner: core fixes.
-- local W = require("./fx_world").new({ fakes = {["src/client/Camera.luau"] = table}, touch = bool })   W.require(path)  W.run(seconds, eachFrame?)  W.warnings  W.net[name](...)  W.lighting  W.workspace (a real Model)
-- Particles are written down, not drawn: W.puffs = { {t, cf, n, e = copy of the emitter's settings} }   W.emitters = every ParticleEmitter made
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local M = {}
local puffs, clockTime = nil, 14
local function parentCF(a) local p = a.Parent return if p and p:IsA("BasePart") then p.CFrame else R.CFrame.new() end
R.implementProperty("Attachment", "WorldCFrame", function(a) return parentCF(a) * a.CFrame end, function(a, v) assert(typeof(v) == "CFrame", "WorldCFrame needs a CFrame") assert(v.X == v.X and math.abs(v.X) < 1e6, "bad WorldCFrame") a.CFrame = parentCF(a):Inverse() * v end)
R.implementProperty("Attachment", "WorldPosition", function(a) return (parentCF(a) * a.CFrame).Position end, function(a, v) a.CFrame = parentCF(a):Inverse() * R.CFrame.new(v) end)
R.implementProperty("Lighting", "ClockTime", function() return clockTime end, function(_, v) assert(type(v) == "number" and v == v and v >= 0 and v <= 24, "ClockTime " .. tostring(v)) clockTime = v end)
R.implementMethod("ParticleEmitter", "Emit", function(e, n) assert(type(n) == "number" and n == n and n >= 0 and n < 400, "Emit " .. tostring(n)) if puffs then puffs(e, n) end end)
R.implementMethod("ParticleEmitter", "Clear", function() end)
R.implementMethod("Trail", "Clear", function() end)
R.implementMethod("Part", "GetPivot", function(p) return p.CFrame end)
R.implementMethod("Workspace", "BulkMoveTo", function(_, ps, cs) assert(#ps == #cs, "BulkMoveTo lengths") for i, p in ps do p.CFrame = cs[i] end end)
R.implementMethod("Workspace", "GetServerTimeNow", function() return M.current.t + 1000 end)
R.implementMethod("Workspace", "Raycast", function(_, from, dir) if dir.Y < 0 and from.Y > 0 and from.Y + dir.Y < 0 then local k = from.Y / -dir.Y return { Position = from + dir * k, Instance = M.current.floor, Normal = R.Vector3.yAxis or R.Vector3.new(0, 1, 0), Distance = dir.Magnitude * k } end return nil end)
R.implementProperty("Workspace", "CurrentCamera", function() return M.current.camera end, function() end)
R.implementProperty("Workspace", "GlobalWind", function() return M.current.wind end, function(_, v) assert(typeof(v) == "Vector3") M.current.wind = v end)
R.implementProperty("Camera", "ViewportSize", function() return R.Vector2.new(1920, 1080) end, function() end)
local function signal()
	local s = { l = {} }
	function s:Connect(f) local c = { f = f, Connected = true } table.insert(s.l, c) function c:Disconnect() c.Connected = false local i = table.find(s.l, c) if i then table.remove(s.l, i) end end return c end
	function s:Fire(...) for _, c in table.clone(s.l) do c.f(...) end end
	return s
end
function M.new(o)
	o = o or {}
	local W = { t = 0, warnings = {}, puffs = {}, emitters = {}, net = {}, sent = {}, frames = {}, wind = R.Vector3.new(0, 0, 0), signal = signal, tweens = 0 }
	M.current = W
	local place = R.Instance.new("DataModel")
	local world = place:GetService("Workspace")
	W.place = place
	W.workspace = world
	W.camera = R.Instance.new("Camera")
	W.camera.CFrame = R.CFrame.new(0, 5, 12)
	W.floor = R.Instance.new("Part")
	W.lighting = place:GetService("Lighting")
	puffs = function(e, n) table.insert(W.puffs, { t = W.t, e = e, n = n, cf = e.Parent and (e.Parent.ClassName == "Attachment" and e.Parent.WorldCFrame or e.Parent.CFrame) }) end
	-- threads
	local later, seq = {}, 0
	local function resume(th, ...) if coroutine.status(th) ~= "suspended" then return end local ok, e = coroutine.resume(th, ...) if not ok then table.insert(W.warnings, tostring(e) .. "\n" .. debug.traceback(th)) end end
	local task = {}
	local function at(t, th, ...) seq += 1 table.insert(later, { t = t, n = seq, th = th, a = table.pack(...) }) return th end
	function task.spawn(f, ...) local th = type(f) == "thread" and f or coroutine.create(f) resume(th, ...) return th end
	function task.defer(f, ...) return at(W.t, coroutine.create(f), ...) end
	function task.delay(s, f, ...) return at(W.t + (s or 0), type(f) == "thread" and f or coroutine.create(f), ...) end
	function task.wait(s) local t0 = W.t at(W.t + math.max(s or 0, 1 / 60), coroutine.running()) coroutine.yield() return W.t - t0 end
	function task.cancel(th) if coroutine.status(th) == "suspended" then coroutine.close(th) end end
	W.task = task
	-- tweens really move
	local tweens = {}
	local Tween = { Create = function(_, inst, info, props)
		for k, v in props do assert(typeof(inst[k]) == typeof(v), `tween {k}: {typeof(v)} for {typeof(inst[k])}`) end
		local tw = { Completed = signal() }
		function tw:Play() W.tweens += 1 tw.t0, tw.from = W.t + (info.DelayTime or 0), {} for k in props do tw.from[k] = inst[k] end tw.inst, tw.info, tw.props = inst, info, props table.insert(tweens, tw) end
		function tw:Cancel() local i = table.find(tweens, tw) if i then table.remove(tweens, i) end end
		return tw
	end }
	local function lerp(a, b, k) local ty = typeof(a) if ty == "number" then return a + (b - a) * k elseif ty == "boolean" then return k >= 1 and b or a else return a:Lerp(b, k) end end
	local function stepTweens()
		for i = #tweens, 1, -1 do
			local tw = tweens[i]
			local k = math.clamp((W.t - tw.t0) / math.max(tw.info.Time, 1e-3), 0, 1)
			if W.t >= tw.t0 then for p, v in tw.props do tw.inst[p] = lerp(tw.from[p], v, k * k * (3 - 2 * k)) end end
			if k >= 1 then table.remove(tweens, i) tw.Completed:Fire() end
		end
	end
	local gui = R.Instance.new("Folder")
	gui.Name = "PlayerGui"
	local tags = {}
	W.tagged = tags
	W.player = { UserId = 7, Character = nil, FindFirstChild = function(_, n) return n == "PlayerGui" and gui or nil end, WaitForChild = function() return gui end, GetAttribute = function() return nil end }
	W.gui = gui
	local services = {
		RunService = { RenderStepped = signal(), Heartbeat = signal(), BindToRenderStep = function(_, n, _, f) W.frames[n] = f end, UnbindFromRenderStep = function(_, n) W.frames[n] = nil end, IsServer = function() return false end, IsClient = function() return true end },
		Players = { LocalPlayer = W.player, GetPlayers = function() return { W.player } end }, TweenService = Tween, Lighting = W.lighting,
		UserInputService = { TouchEnabled = o.touch == true, KeyboardEnabled = not o.touch, GamepadEnabled = false, LastInputTypeChanged = signal(), GetLastInputType = function() return R.Enum.UserInputType.Keyboard end, InputBegan = signal() },
		GuiService = { IsTenFootInterface = function() return false end, ReducedMotionEnabled = false, PreferredTextSize = { Name = "Medium" } },
		CollectionService = { AddTag = function(_, i, t) tags[i] = t end, RemoveTag = function(_, i) tags[i] = nil end, GetTagged = function() return {} end, GetInstanceAddedSignal = function() return signal() end, GetInstanceRemovedSignal = function() return signal() end },
		HttpService = { JSONEncode = function(_, v) return require("@lune/serde").encode("json", v) end, JSONDecode = function(_, v) return require("@lune/serde").decode("json", v) end },
	}
	W.services = services
	local cache = {}
	local function tree(path) -- script and Shared, as the modules see them
		return setmetatable({}, { __index = function(_, k)
			if k == "_path" then return path end
			if k == "Parent" then return tree((string.gsub(path, "/[^/]+$", ""))) end
			if k == "FindFirstChild" or k == "WaitForChild" then return function(_, n) local q = path .. "/" .. n return if fs.isFile(q .. ".luau") or fs.isDir(q) or cache[q .. ".luau"] or cache[q .. "/init.luau"] then tree(q) else nil end end
			return tree(path .. "/" .. k)
		end })
	end
	services.ReplicatedStorage = { WaitForChild = function(_, n) return n == "Shared" and tree("src/shared") or nil end, FindFirstChild = function(_, n) return n == "Shared" and tree("src/shared") or nil end, Shared = tree("src/shared") }
	for k, v in o.fakes or {} do cache[k] = { v } end
	cache["src/shared/Net.luau"] = cache["src/shared/Net.luau"] or { { on = function(n, f) W.net[n] = W.net[n] or {} table.insert(W.net[n], f) return { Disconnect = function() end } end, send = function(...) table.insert(W.sent, { ... }) end } }
	function W.fire(n, ...) for _, f in W.net[n] or {} do task.spawn(f, ...) end end
	local env = { task = task, workspace = world, os = { clock = function() return W.t end, time = os.time }, warn = function(...) local s = {} for i, v in { ... } do s[i] = tostring(v) end table.insert(W.warnings, table.concat(s, " ")) end, print = print,
		game = { GetService = function(_, n) return services[n] or error("fx_world: no service " .. n) end } , typeof = typeof,
		Instance = { new = function(c, p) local i = R.Instance.new(c) if c == "ParticleEmitter" then table.insert(W.emitters, i) end if p then i.Parent = p end return i end } }
	for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum", "UDim", "UDim2", "Font", "Rect", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "BrickColor" } do env[k] = R[k] end
	env.TweenInfo = { new = function(t, s, d, r, b, delay) assert(type(t) == "number") return { Time = t, DelayTime = delay or 0 } end }
	env.RaycastParams = { new = function() return {} end }
	env.Random = { new = function() return { NextNumber = function(_, a, b) return if a then a + (b - a) * math.random() else math.random() end, NextUnitVector = function() local v = R.Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) return if v.Magnitude > 0.01 then v.Unit else R.Vector3.new(0, 1, 0) end } end }
	env.game.IsLoaded = function() return true end
	function W.require(path)
		if cache[path] then return cache[path][1] end
		assert(fs.isFile(path), "no file " .. path)
		local isInit = string.match(path, "/init%.luau$") ~= nil
		local own = if isInit then string.gsub(path, "/init%.luau$", "") else string.gsub(path, "%.luau$", "")
		local dir = if isInit then own else string.match(path, "^(.*)/")
		local e = table.clone(env)
		e.script = tree(own)
		local function find(p) return if cache[p .. ".luau"] or fs.isFile(p .. ".luau") then p .. ".luau" else p .. "/init.luau" end
		e.require = function(x)
			if type(x) == "table" and x._path then return W.require(find(x._path)) end
			assert(type(x) == "string", "require of " .. typeof(x))
			local p = if string.sub(x, 1, 5) == "@self" then own else (if isInit then string.match(own, "^(.*)/") else dir)
			for seg in string.gmatch((string.gsub(x, "^@self/?", "")), "[^/]+") do if seg == ".." then p = string.match(p, "^(.*)/") elseif seg ~= "." then p ..= "/" .. seg end end
			return W.require(find(p))
		end
		local r = table.pack(luau.load((string.gsub(fs.readFile(path), "IsDescendantOf%(game%)", "IsDescendantOf(workspace.Parent)")), { debugName = path, environment = setmetatable(e, { __index = { math = math, string = string, table = table, coroutine = coroutine, bit32 = bit32, utf8 = utf8, buffer = buffer, debug = debug } }) })())
		cache[path] = { r[1] }
		return r[1]
	end
	function W.run(seconds, each)
		local stop = W.t + seconds
		while W.t < stop - 1e-6 do
			local dt = 1 / 60
			W.t += dt
			table.sort(later, function(a, b) return a.t < b.t or (a.t == b.t and a.n < b.n) end)
			while later[1] and later[1].t <= W.t do local x = table.remove(later, 1) resume(x.th, table.unpack(x.a, 1, x.a.n)) end
			stepTweens()
			services.RunService.RenderStepped:Fire(dt)
			services.RunService.Heartbeat:Fire(dt)
			for n, f in table.clone(W.frames) do local ok, e = pcall(f, dt) if not ok then table.insert(W.warnings, `frame {n}: {e}`) W.frames[n] = nil end end
			if each then each(W.t, dt) end
		end
	end
	return W
end
return M
