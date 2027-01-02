--!nocheck
-- A small Roblox-server stand-in with VIRTUAL TIME, so a six-minute mission runs in a second or two. Owner: missions.
-- local Mock = require("./missions_mock")   local W = Mock.world({ map = "Area_oak", players = 3, seed = 1, flags = {}, day = 3, chapter = 2 })
-- W.require("src/server/Missions/oak.luau")   W.bot(player, fn)   W.mission("oak", minutes) → result, info
-- Uses the real build/maps/<map>.json (markers + solid boxes for ground rays) when it exists, otherwise invented markers.
local fs, luau, serde, R = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/roblox")
local realClock = os.clock
local V3, CF = R.Vector3.new, R.CFrame
local Mock = {}
-- every source file is read once, up front (file access may not yield inside metamethods)
local FILES, DIRS = {}, {}
local function scan(dir)
	DIRS[dir] = true
	for _, n in fs.readDir(dir) do
		local p = dir .. "/" .. n
		if fs.isDir(p) then scan(p) elseif string.sub(n, -5) == ".luau" then FILES[p] = fs.readFile(p) end
	end
end
scan("src")
local JSON = {}
-- client modules the mock plays itself (see `fakes` in W.client): found even while the real file is not written yet. review_gaps.luau reports the ones that are missing.
local STANDIN = { ["src/client/FX"] = "src/client/FX/init.luau" }

function Mock.world(o)
	local W = { warnings = {}, cues = {}, fxCount = 0, t = 0, opts = o }
	-- ── scheduler ──
	local queue, order = {}, 0
	local function push(at, th, ...)
		order += 1
		local item = { at = at, n = order, th = th, args = table.pack(...) }
		-- binary heap
		local i = #queue + 1
		queue[i] = item
		while i > 1 do
			local p = i // 2
			local a, b = queue[p], queue[i]
			if a.at < b.at or (a.at == b.at and a.n < b.n) then break end
			queue[p], queue[i] = b, a
			i = p
		end
		return item
	end
	local function pop()
		local top, last = queue[1], table.remove(queue)
		if #queue > 0 then
			queue[1] = last
			local i = 1
			while true do
				local l, r, m = i * 2, i * 2 + 1, i
				local function less(a, b) return a.at < b.at or (a.at == b.at and a.n < b.n) end
				if l <= #queue and less(queue[l], queue[m]) then m = l end
				if r <= #queue and less(queue[r], queue[m]) then m = r end
				if m == i then break end
				queue[i], queue[m] = queue[m], queue[i]
				i = m
			end
		end
		return top
	end
	local function resume(th, ...)
		if coroutine.status(th) ~= "suspended" then return end
		local ok, err = coroutine.resume(th, ...)
		if not ok then
			local msg = "THREAD ERROR " .. tostring(err) .. "\n" .. debug.traceback(th)
			table.insert(W.warnings, msg)
		end
	end
	local cancelled = setmetatable({}, { __mode = "k" })
	local task = {}
	function task.spawn(f, ...)
		local th = if type(f) == "thread" then f else coroutine.create(f)
		resume(th, ...)
		return th
	end
	function task.defer(f, ...)
		local th = if type(f) == "thread" then f else coroutine.create(f)
		push(W.t, th, ...)
		return th
	end
	function task.delay(s, f, ...)
		local th = if type(f) == "thread" then f else coroutine.create(f)
		push(W.t + math.max(s or 0, 1 / 60), th, ...)
		return th
	end
	function task.wait(s)
		local t0 = W.t
		push(W.t + math.max(s or 0, 1 / 60), coroutine.running())
		coroutine.yield()
		return W.t - t0
	end
	function task.cancel(th)
		cancelled[th] = true
		if coroutine.status(th) == "suspended" then coroutine.close(th) end
	end
	W.task = task
	function W.run(untilFn, limit)
		local stop = W.t + (limit or 1e9)
		local real = realClock()
		while #queue > 0 and not untilFn() do
			local it = pop()
			if it.at > stop then return false end
			W.t = math.max(W.t, it.at)
			if not cancelled[it.th] then resume(it.th, table.unpack(it.args, 1, it.args.n)) end
			if realClock() - real > 170 then error("mock: too slow (virtual t = " .. W.t .. ")") end
		end
		return untilFn()
	end
	-- ── signals ──
	local function signal()
		local s = { list = {} }
		function s:Connect(fn)
			local c = { Connected = true }
			s.list[c] = fn
			function c:Disconnect() c.Connected = false s.list[c] = nil end
			return c
		end
		function s:Once(fn)
			local c
			c = s:Connect(function(...) c:Disconnect() fn(...) end)
			return c
		end
		function s:Wait()
			local th = coroutine.running()
			s:Once(function(...) task.spawn(th, ...) end)
			return coroutine.yield()
		end
		function s:Fire(...)
			local l = {}
			for _, fn in s.list do table.insert(l, fn) end
			for _, fn in l do task.spawn(fn, ...) end
		end
		return s
	end
	W.signal = signal
	-- ── instances ──
	local isa = {
		Part = { "BasePart", "PVInstance" }, MeshPart = { "BasePart" }, WedgePart = { "BasePart" }, Folder = {}, Model = { "PVInstance" }, PointLight = { "Light" }, SpotLight = { "Light" }, Player = {},
		Frame = { "GuiObject" }, TextLabel = { "GuiObject" }, TextButton = { "GuiObject", "GuiButton" }, ImageLabel = { "GuiObject" }, ScrollingFrame = { "GuiObject" }, CanvasGroup = { "GuiObject" },
	}
	local tags, tagSignals = {}, {}
	local I = {}
	local methods = {}
	local meta = {}
	local function new(class)
		local raw = { ClassName = class, Name = class, _c = {}, _a = {}, _as = {}, _tags = {}, _alive = true }
		if isa[class] and table.find(isa[class], "BasePart") then
			raw.Size, raw.CFrame, raw.Transparency, raw.Anchored, raw.CanCollide = V3(1, 1, 1), CF.new(), 0, false, true
			raw.AssemblyLinearVelocity = V3(0, 0, 0)
		elseif isa[class] and table.find(isa[class], "GuiObject") then -- Roblox's own starting values
			raw.Position, raw.Size, raw.Rotation, raw.Visible, raw.ZIndex = R.UDim2.new(), R.UDim2.new(), 0, true, 1
			raw.AnchorPoint, raw.BackgroundTransparency = R.Vector2.new(), 0
			raw.AbsolutePosition, raw.AbsoluteSize = R.Vector2.new(), R.Vector2.new(100, 100)
		elseif class == "UIScale" then raw.Scale = 1
		elseif class == "ScreenGui" or class == "BillboardGui" then raw.AbsoluteSize = R.Vector2.new(1920, 1080)
		elseif class == "Trail" or class == "ParticleEmitter" then raw.Clear = function() end raw.Emit = function() end
		elseif class == "RemoteEvent" then raw.OnServerEvent, raw.OnClientEvent = signal(), signal()
		elseif class == "ProximityPrompt" then
			raw.Triggered, raw.Enabled, raw.MaxActivationDistance, raw.HoldDuration = signal(), true, 9, 0
			table.insert(W.prompts, setmetatable({ _r = raw }, meta))
			raw._self = W.prompts[#W.prompts]
			return raw._self
		end
		local p = setmetatable({ _r = raw }, meta)
		raw._self = p
		return p
	end
	W.prompts = {}
	meta.__eq = function(a, b) return rawequal(a, b) end
	meta.__tostring = function(s) return rawget(s, "_r").Name end
	meta.__index = function(s, k)
		local r = rawget(s, "_r")
		if k == "Position" and r.CFrame then return r.CFrame.Position end
		if k == "Parent" then return r.Parent end
		local v = r[k]
		if v ~= nil then return v end
		if methods[k] then return methods[k] end
		for _, c in r._c do if rawget(c, "_r").Name == k then return c end end
		if k == "PrimaryPart" or k == "Character" or k == "Attachment0" then return nil end
		if k == "ChildAdded" or k == "DescendantAdded" or k == "Changed" or k == "AncestryChanged" or k == "Destroying" or k == "Touched" then
			r[k] = signal()
			return r[k]
		end
		if W.strict then error(k .. " is not a valid member of " .. r.ClassName .. " " .. r.Name, 2) end
		return nil
	end
	local function reparent(s, parent)
		local r = rawget(s, "_r")
		if r.Parent then
			local pc = rawget(r.Parent, "_r")._c
			local i = table.find(pc, s)
			if i then table.remove(pc, i) end
		end
		r.Parent = parent
		if parent then table.insert(rawget(parent, "_r")._c, s) end
	end
	meta.__newindex = function(s, k, v)
		local r = rawget(s, "_r")
		if k == "Parent" then
			if not r._alive and v ~= nil then error("The Parent property of " .. r.Name .. " is locked", 2) end
			return reparent(s, v)
		end
		if k == "Position" and typeof(v) == "Vector3" then -- a part; a GuiObject's Position is a UDim2 and is simply kept
			r.CFrame = CF.new(v)
			return
		end
		if k == "CFrame" and (typeof(v) ~= "CFrame" or v.X ~= v.X) then error("bad CFrame " .. tostring(v), 2) end
		if k == "Attributes" then error("no") end
		r[k] = v
	end
	function methods.IsA(s, c) local r = rawget(s, "_r") return r.ClassName == c or c == "Instance" or (isa[r.ClassName] and table.find(isa[r.ClassName], c) ~= nil) end
	function methods.GetChildren(s) return table.clone(rawget(s, "_r")._c) end
	function methods.GetDescendants(s)
		local out = {}
		local function rec(x) for _, c in rawget(x, "_r")._c do table.insert(out, c) rec(c) end end
		rec(s)
		return out
	end
	function methods.FindFirstChild(s, name, deep)
		for _, c in rawget(s, "_r")._c do if rawget(c, "_r").Name == name then return c end end
		if deep then for _, c in rawget(s, "_r")._c do local f = methods.FindFirstChild(c, name, true) if f then return f end end end
		return nil
	end
	methods.WaitForChild = function(s, n) return methods.FindFirstChild(s, n) or rawget(rawget(s, "_r"), n) end -- Shared is a field, not a child
	function methods.FindFirstChildOfClass(s, cl) for _, c in rawget(s, "_r")._c do if c.ClassName == cl then return c end end return nil end
	methods.FindFirstChildWhichIsA = function(s, cl) for _, c in rawget(s, "_r")._c do if c:IsA(cl) then return c end end return nil end
	function methods.IsDescendantOf(s, a) local p = s.Parent while p do if p == a then return true end p = p.Parent end return false end
	function methods.Destroy(s)
		local r = rawget(s, "_r")
		if not r._alive then return end
		r._alive = false
		reparent(s, nil)
		for _, t in r._tags do local i = table.find(tags[t] or {}, s) if i then table.remove(tags[t], i) end end
		for _, c in table.clone(r._c) do methods.Destroy(c) end
		if r.ClassName == "ProximityPrompt" then local i = table.find(W.prompts, s) if i then table.remove(W.prompts, i) end end
	end
	function methods.SetAttribute(s, k, v)
		local r = rawget(s, "_r")
		local ty = typeof(v)
		if v ~= nil and ty ~= "string" and ty ~= "number" and ty ~= "boolean" and ty ~= "Vector3" and ty ~= "CFrame" and ty ~= "Color3" then error("attribute type " .. ty .. " for " .. k, 2) end
		if #k > 100 or string.find(k, "[^%w_]") then error("attribute name " .. k, 2) end
		r._a[k] = v
		if r._as[k] then r._as[k]:Fire() end
	end
	function methods.GetAttribute(s, k) return rawget(s, "_r")._a[k] end
	function methods.GetAttributes(s) return table.clone(rawget(s, "_r")._a) end
	function methods.GetAttributeChangedSignal(s, k) local r = rawget(s, "_r") r._as[k] = r._as[k] or signal() return r._as[k] end
	methods.Clear = nil
	methods.GetPropertyChangedSignal = methods.GetAttributeChangedSignal
	function methods.PivotTo(s, cf)
		local r = rawget(s, "_r")
		if r.CFrame then r.CFrame = cf return end
		local root = methods.FindFirstChild(s, "HumanoidRootPart")
		if root then root.CFrame = cf end
		r._pivot = cf
	end
	function methods.GetPivot(s) local r = rawget(s, "_r") if r.CFrame then return r.CFrame end local root = methods.FindFirstChild(s, "HumanoidRootPart") return root and root.CFrame or r._pivot or CF.new() end
	function methods.Clone(s)
		local r = rawget(s, "_r")
		local c = new(r.ClassName)
		for k, v in r do if string.sub(k, 1, 1) ~= "_" and k ~= "Parent" and k ~= "Triggered" then rawget(c, "_r")[k] = v end end
		for k, v in r._a do rawget(c, "_r")._a[k] = v end
		for _, ch in r._c do methods.Clone(ch).Parent = c end
		return c
	end
	function methods.AddTag(s, t) W.services.CollectionService:AddTag(s, t) end
	function methods.HasTag(s, t) return table.find(tags[t] or {}, s) ~= nil end
	-- plain-data checks for remotes, as Roblox would mangle them
	local function checkNet(v, path, depth)
		depth = depth or 0
		if depth > 8 then error("remote payload too deep at " .. path) end
		local ty = typeof(v)
		if ty == "function" or ty == "thread" then error("remote payload holds a " .. ty .. " at " .. path) end
		if ty == "table" then
			if getmetatable(v) == meta then return end
			if getmetatable(v) then error("remote payload holds an object at " .. path) end
			local strs, nums = false, false
			for k, x in v do
				if type(k) == "string" then strs = true elseif type(k) == "number" then nums = true else error("remote payload key at " .. path) end
				checkNet(x, path .. "." .. tostring(k), depth + 1)
			end
			if strs and nums then error("mixed table in a remote payload at " .. path) end
		end
	end
	function methods.FireClient(s, player, ...)
		local a = table.pack(...)
		for i = 1, a.n do checkNet(a[i], s.Name .. "#" .. i) end
		if s.Name == "MissionCue" then W.cues[a[1]] = (W.cues[a[1]] or 0) + 1 end
		for _, fn in W.listeners do task.spawn(fn, player, s.Name, ...) end
	end
	function methods.FireAllClients(s, ...)
		for _, p in W.players do s:FireClient(p, ...) end
	end
	-- ── services ──
	local workspace = new("Model")
	workspace.Name = "Workspace"
	local camPart = new("Camera")
	camPart.CFrame, camPart.FieldOfView, camPart.ViewportSize = CF.new(), 72, R.Vector2.new(1920, 1080)
	workspace.CurrentCamera = camPart
	W.cam = camPart
	rawget(workspace, "_r").BulkMoveTo = function(_, parts, cfs) assert(#parts == #cfs) end
	rawget(workspace, "_r").GetServerTimeNow = function() return 1000 + W.t end
	W.workspace = workspace
	local boxes = {}
	rawget(workspace, "_r").Raycast = function(_, from, dir, params) return W.raycast(from, dir, params) end
	local function service(name, t)
		t.Name = name
		return t
	end
	W.listeners = {}
	W.players = {}
	local rs = new("Folder")
	rs.Name = "ReplicatedStorage"
	W.services = {
		ReplicatedStorage = rs,
		RunService = { IsServer = function() return true end, IsClient = function() return false end, IsStudio = function() return true end, Heartbeat = signal() },
		HttpService = { JSONEncode = function(_, t) return serde.encode("json", t) end, JSONDecode = function(_, s) return serde.decode("json", s) end, GenerateGUID = function() order += 1 return "guid" .. order end },
		CollectionService = {
			AddTag = function(_, inst, t)
				tags[t] = tags[t] or {}
				if not table.find(tags[t], inst) then
					table.insert(tags[t], inst)
					table.insert(rawget(inst, "_r")._tags, t)
				end
			end,
			RemoveTag = function(_, inst, t) local i = table.find(tags[t] or {}, inst) if i then table.remove(tags[t], i) end end,
			HasTag = function(_, inst, t) return table.find(tags[t] or {}, inst) ~= nil end,
			GetTagged = function(_, t) return table.clone(tags[t] or {}) end,
			GetInstanceAddedSignal = function() return signal() end, GetInstanceRemovedSignal = function() return signal() end,
		},
		Players = {
			PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return table.clone(W.players) end,
			GetPlayerByUserId = function(_, id) for _, p in W.players do if p.UserId == id then return p end end return nil end,
		},
		ServerStorage = new("Folder"), TweenService = { Create = function() return { Play = function() end, Cancel = function() end } end }, Lighting = new("Folder"), InsertService = {},
	}
	W.tagged = function(t) return table.clone(tags[t] or {}) end
	-- ── module loader ──
	local cache = {}
	local env
	local tree
	local function loadWith(path, env, cache)
		local function load(path) return loadWith(path, env, cache) end
		if cache[path] then return cache[path].v end
		if not FILES[path] then error("no file " .. path) end
		local dir = string.match(path, "^(.*)/[^/]+$")
		local e = table.clone(env)
		e.script = { Name = string.match(path, "([^/]+)%.luau$"), Parent = tree(string.gsub(dir, "/init$", "")) }
		e.require = function(x)
			if type(x) == "table" and x._path then return load(x._path) end
			if type(x) ~= "string" then error("mock require: " .. tostring(x)) end
			local p = dir
			for seg in string.gmatch(x, "[^/]+") do
				if seg == ".." then p = string.match(p, "^(.*)/[^/]+$") elseif seg ~= "." then p ..= "/" .. seg end
			end
			return load(FILES[p .. ".luau"] and p .. ".luau" or p .. "/init.luau")
		end
		local fn = luau.load(FILES[path], { debugName = path, environment = e, optimizationLevel = 1 })
		cache[path] = { v = fn() }
		return cache[path].v
	end
	W._loadWith = loadWith
	local function load(path) return loadWith(path, env, cache) end
	function tree(path)
		return setmetatable({}, { __index = function(t, k)
			if k == "_path" and STANDIN[path] then return STANDIN[path] end
			if k == "_path" then return FILES[path .. ".luau"] and path .. ".luau" or FILES[path .. "/init.luau"] and path .. "/init.luau" or nil end
			if k == "FindFirstChild" then return function(_, n) return (FILES[path .. "/" .. n .. ".luau"] or DIRS[path .. "/" .. n]) and tree(path .. "/" .. n) or nil end end
			if k == "WaitForChild" then return function(_, n) return tree(path .. "/" .. n) end end
			return tree(path .. "/" .. k)
		end })
	end
	rawget(rs, "_r").Shared = tree("src/shared")
	W.fakes = o.fakes or {}
	env = {
		task = task, workspace = workspace, CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, UDim2 = R.UDim2, BrickColor = R.BrickColor,
		Instance = { new = function(class, parent) local i = new(class) if parent then i.Parent = parent end return i end },
		RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
		Random = { new = function(seed)
			local s = (seed or 1) % 2147483646 + 1
			local r = {}
			function r:NextNumber(a, b) s = (s * 48271) % 2147483647 local u = s / 2147483647 return if a then a + (b - a) * u else u end
			function r:NextInteger(a, b) return math.min(b, a + math.floor(r:NextNumber() * (b - a + 1))) end
			return r
		end },
		UDim = R.UDim, Font = R.Font, Rect = R.Rect, NumberSequenceKeypoint = R.NumberSequenceKeypoint, ColorSequenceKeypoint = R.ColorSequenceKeypoint, NumberSequence = R.NumberSequence, ColorSequence = R.ColorSequence, NumberRange = R.NumberRange, TweenInfo = { new = function() return {} end },
		game = { GetService = function(_, n) return W.services[n] or error("mock: no service " .. n) end, IsLoaded = function() return true end },
		os = setmetatable({ clock = function() return W.t end, time = os.time }, { __index = os }), time = function() return W.t end, tick = function() return W.t end,
		print = print, warn = function(...)
			local s = {}
			for i, v in { ... } do s[i] = tostring(v) end
			local msg = table.concat(s, " ")
			table.insert(W.warnings, msg)
			if o.loud then print("  warn: " .. msg) end
		end,
		typeof = function(v) return if type(v) == "table" and getmetatable(v) == meta then "Instance" else typeof(v) end,
		coroutine = coroutine, math = setmetatable({ noise = math.noise }, { __index = math }), string = string, table = table, bit32 = bit32, utf8 = utf8, buffer = buffer, debug = debug,
		pairs = pairs, ipairs = ipairs, next = next, select = select, type = type, tostring = tostring, tonumber = tonumber, error = error, assert = assert, pcall = pcall, xpcall = xpcall,
		setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen, unpack = table.unpack, newproxy = newproxy, _VERSION = _VERSION,
	}
	W.require = load
	W.instance = new
	-- ── a client: runs the real MissionClient, mission part, Combat, _ui and Theme for one bot ──
	W.clients = {}
	function W.client(p)
		local cl = { frames = {}, net = {}, look = V3(0, 0, -1) }
		W.clients[p] = cl
		local sig = load("src/shared/Signal.luau")
		local none = setmetatable({}, { __index = function() return function() return nil end end })
		local controls = setmetatable({ pressed = sig.new(), released = sig.new(), deviceChanged = sig.new(), device = "gamepad", context = "play", isDown = function() return false end }, getmetatable(none))
		cl.controls = controls
		local function eye() local c = p.Character local r = c and c:FindFirstChild("HumanoidRootPart") return r and r.Position + V3(0, 2, 0) or V3(0, 0, 0) end
		local camera = setmetatable({ mode = "play", uiMode = false, cframe = CF.new(), ray = function() return eye(), cl.look end, face = function(d) cl.look = d.Unit end,
			cutscene = function(fn) if type(fn) == "function" then cl.film = fn end return { done = false, time = 0, wait = function() end, stop = function() cl.film = nil end } end }, getmetatable(none))
		cl.rigs, cl.camera = {}, camera
		local live = setmetatable({}, { __index = function(_, inst) return cl.rigs[inst] or typeof(inst) == "userdata" and nil or (type(inst) == "table" and inst.CFrame and { cf = inst.CFrame, rig = { boneCF = function() return nil end }, getRoot = function() return inst.CFrame end }) or nil end })
		local fakes = {
			Camera = camera, Controls = controls, ActorRenderer = { live = live, rigOf = function(q) return cl.rigs[q] and cl.rigs[q].rig or nil end },
			Viewmodel = setmetatable({ play = function() return 0.25 end, tip = function() return eye() + cl.look end }, getmetatable(none)),
			Settings = { get = function(k) return ({ shake = 1, bob = 1, fov = 72 })[k] end }, Audio = { play = function(n) assert(type(n) == "string") W.soundNames = W.soundNames or {} W.soundNames[n] = true return { stop = function() end, set = function() end } end },
			FX = { play = function(n, at) assert(type(n) == "string" and (typeof(at) == "CFrame" or typeof(at) == "Vector3" or type(at) == "table"), "FX.play " .. tostring(n)) W.fxNames = W.fxNames or {} W.fxNames[n] = true end },
			ClientState = { data = load("src/server/State.luau").data, changed = sig.new() },
			["Feel/Me"] = { info = function() return { wandId = "w" .. p.UserId } end, down = function() return (W.hp[p] or 100) <= 0 end, module = function() return { play = function() return { stop = function() end, set = function() end } end } end, sound = function() end, fx = function() end },
		}
		local net = { on = function(n, fn) cl.net[n] = cl.net[n] or {} table.insert(cl.net[n], fn) return { Disconnect = function() end } end, send = function(n, ...) W.send(p, n, ...) end }
		local ccache = { ["src/shared/Net.luau"] = { v = net } }
		for k, v in fakes do ccache["src/client/" .. k .. ".luau"] = { v = v } end
		ccache["src/client/FX/init.luau"], ccache["src/client/FX.luau"] = { v = fakes.FX }, { v = fakes.FX }
		local services = table.clone(W.services)
		services.Players = setmetatable({ LocalPlayer = p }, { __index = W.services.Players })
		services.RunService = { IsServer = function() return false end, IsClient = function() return true end, Heartbeat = signal(), RenderStepped = signal(), BindToRenderStep = function(_, n, _, fn) cl.frames[n] = fn end, UnbindFromRenderStep = function(_, n) cl.frames[n] = nil end }
		services.GuiService = setmetatable({}, { __index = function() return nil end })
		services.UserInputService = setmetatable({ LastInputTypeChanged = signal(), GetLastInputType = function() return R.Enum.UserInputType.Gamepad1 end, GamepadEnabled = true }, { __index = function() return nil end })
		services.TweenService = { Create = function(_, inst, _, props) return { Play = function() for k, v in props do inst[k] = v end end, Cancel = function() end, Completed = signal() } end }
		local gui = p:FindFirstChild("PlayerGui") or new("Folder")
		gui.Name = "PlayerGui"
		gui.Parent = p
		local e2 = table.clone(env)
		e2.game = { GetService = function(_, n) return services[n] or error("mock client: no service " .. n) end, IsLoaded = function() return true end }
		cl.load = function(path) return W._loadWith(path, e2, ccache) end
		local rem = {}
		table.insert(W.listeners, function(q, name, ...) if q == p then for _, fn in cl.net[name] or {} do fn(...) end end end)
		cl.combat = cl.load("src/client/Combat.luau")
		cl.mission = cl.load("src/client/MissionClient.luau")
		if o.talk then -- what stands at the bottom, with its button
			task.spawn(function()
				local last
				while true do
					task.wait(0.1)
					local live = cl.mission.live
					if live and not rawget(live, "_told") then
						rawset(live, "_told", true)
						local h = live.hint
						live.hint = function(self, a, t) if t ~= last then last = t print(string.format("  %5.1f  [%s] %s", W.t, tostring(a or "-"), tostring(t or "gone"))) end return h(self, a, t) end
					end
				end
			end)
		end
		for _, m in { cl.combat, cl.mission } do if m.init then m.init() end end
		for _, m in { cl.combat, cl.mission } do if m.start then m.start() end end
		function cl.press(a, hold)
			controls.pressed:Fire(a)
			if hold ~= false then
				task.wait(hold or 0.05)
				controls.released:Fire(a, hold or 0.05)
			end
		end
		function cl.lookAt(at) cl.look = (at - eye()).Unit end
		task.spawn(function()
			while p.Parent do
				local dt = task.wait(1 / 30)
				services.RunService.RenderStepped:Fire(dt)
				services.RunService.Heartbeat:Fire(dt)
				for n, fn in cl.frames do
					local ok, err = pcall(fn, dt)
					if not ok then
						table.insert(W.warnings, "FRAME " .. n .. ": " .. tostring(err))
						cl.frames[n] = nil
					end
				end
			end
		end)
		return cl
	end
	-- ── the map ──
	local map = new("Model")
	map.Name = o.map or "Area_none"
	local mk = new("Folder")
	mk.Name = "Markers"
	mk.Parent = map
	local file = "build/maps/" .. map.Name .. ".json"
	W.markers = {}
	W.realMap = false
	local offs = { Area_oak = 1, Area_wood = 2, Area_bridge = 3, Area_glade = 4, Area_church = 5, Area_cliffs = 6, Area_mountain = 7 }
	local origin = V3((offs[map.Name] or 0) * 2500, 0, if offs[map.Name] then 4000 else 0)
	W.origin = origin
	if JSON[file] == nil then JSON[file] = fs.isFile(file) and serde.decode("json", fs.readFile(file)) or false end
	if JSON[file] and not o.fakeMap then
		local d = JSON[file]
		W.realMap = true
		for _, m in d.markers do W.markers[m.name] = CF.new(table.unpack(m.cf)) end
		if not o.noRays then
			for _, p in d.parts do
				if (p.s == "Part" or p.s == "Block" or p.s == "WedgePart") and p.z[1] * p.z[2] * p.z[3] > 20 and not p.e then
					table.insert(boxes, { cf = CF.new(table.unpack(p.c)), h = V3(p.z[1] / 2, p.z[2] / 2, p.z[3] / 2), wedge = p.s == "WedgePart" })
				end
			end
		end
	else
		for name, v in Mock.fakeMarkers(map.Name) do W.markers[name] = CF.new(origin + v) end
	end
	for name, cf in W.markers do
		local p = new("Part")
		p.Name = name
		p.CFrame = cf
		p.Parent = mk
	end
	for _, name in o.groups or {} do -- real pieces of the map, for a night that takes one apart: o.groups = { "BridgeSpan" }
		local src = R.deserializeModel(fs.readFile("build/maps/" .. map.Name .. ".rbxm"))[1]:FindFirstChild(name, true)
		local function copy(x, parent)
			local isPart = x:IsA("BasePart")
			local q = new(if isPart then "Part" else x.ClassName)
			q.Name = x.Name
			if isPart then
				q.Size, q.CFrame, q.Transparency, q.CanCollide, q.Color, q.Material = x.Size, x.CFrame, x.Transparency, x.CanCollide, x.Color, x.Material
				if x.CanCollide then for _, b in boxes do if (b.cf.Position - x.CFrame.Position).Magnitude < 0.05 then b.part = q end end end
			end
			q.Parent = parent
			for _, c in x:GetChildren() do if c:IsA("BasePart") or c:IsA("Model") or c:IsA("Folder") then copy(c, q) end end
		end
		if src then copy(src, map) end
	end
	map.Parent = workspace
	W.map = map
	-- grid of boxes by cell for rays
	local grid = {}
	local CELL = 16
	for _, b in boxes do
		local e = b.h.Magnitude
		local p = b.cf.Position
		for x = (p.X - e) // CELL, (p.X + e) // CELL do
			for z = (p.Z - e) // CELL, (p.Z + e) // CELL do
				local k = x * 100003 + z
				grid[k] = grid[k] or {}
				table.insert(grid[k], b)
			end
		end
	end
	local floorPart = new("Part")
	floorPart.Name = "Floor"
	W.floor = o.floor or (origin.Y)
	-- downward rays hit the top of real boxes / wedges; other rays only test plain boxes coarsely (cheap and good enough)
	function W.raycast(from, dir)
		if math.abs(dir.X) + math.abs(dir.Z) > 0.01 then return nil end
		if not W.realMap or o.noRays then
			if from.Y + dir.Y <= W.floor and from.Y >= W.floor then return { Position = V3(from.X, W.floor, from.Z), Instance = floorPart, Normal = V3(0, 1, 0) } end
			return nil
		end
		local best = nil
		for _, b in grid[(from.X // CELL) * 100003 + from.Z // CELL] or {} do
			if b.part and b.part.CanCollide == false then continue end
			local lo = b.cf:PointToObjectSpace(from)
			local ld = b.cf:VectorToObjectSpace(V3(0, -1, 0))
			local t0, t1, ok = -1e9, 1e9, true
			local function slab(p, d, h)
				if math.abs(d) < 1e-6 then if math.abs(p) > h then ok = false end return end
				local a, c = (-h - p) / d, (h - p) / d
				if a > c then a, c = c, a end
				t0, t1 = math.max(t0, a), math.min(t1, c)
			end
			slab(lo.X, ld.X, b.h.X) slab(lo.Y, ld.Y, b.h.Y) slab(lo.Z, ld.Z, b.h.Z)
			if b.wedge and ok then -- slope plane from (y=+h,z=+h) to (y=-h,z=-h): solid is below y/hy <= z/hz
				local n = V3(0, 1 / b.h.Y, -1 / b.h.Z)
				local den, num = ld:Dot(n), -lo:Dot(n)
				if math.abs(den) > 1e-9 then
					local t = num / den
					if den < 0 then t0 = math.max(t0, t) else t1 = math.min(t1, t) end
				end
			end
			if ok and t0 <= t1 and t0 >= 0 and t0 <= -dir.Y and (not best or t0 < best) then best = t0 end
		end
		if best then return { Position = from - V3(0, best, 0), Instance = floorPart, Normal = V3(0, 1, 0) } end
		return nil
	end
	-- ── players ──
	local arrive = W.markers.Arrive1 or CF.new(origin)
	for i = 1, o.players or 1 do
		local p = new("Player")
		p.Name = "Bot" .. i
		p.UserId = 100 + i
		local ch = new("Model")
		ch.Name = p.Name
		local hrp = new("Part")
		hrp.Name = "HumanoidRootPart"
		hrp.CFrame = (W.markers["Arrive" .. i] or arrive) + V3(0, 3, 0)
		hrp.Parent = ch
		local hum = new("Humanoid")
		hum.Parent = ch
		hum.WalkSpeed = 10
		ch.Parent = workspace
		rawget(p, "_r").Character = ch
		p.Parent = workspace
		table.insert(W.players, p)
	end
	W.hp = {}
	W.dmgTaken = 0
	-- the Players module double (the real one belongs to core)
	cache["src/server/Players.luau"] = { v = o.realPlayers and nil or {
		list = function() return W.players end,
		info = function(p) return { hp = W.hp[p] or 100, wandId = "w" .. p.UserId, down = (W.hp[p] or 100) <= 0 } end,
		damage = function(p, n)
			W.hp[p] = math.max(0, (W.hp[p] or 100) - n)
			W.dmgTaken += n
		end,
		heal = function(p, n) W.hp[p] = math.min(100, (W.hp[p] or 100) + n) end,
		revive = function(p) W.hp[p] = 45 end,
		isUp = function(p) return p.Parent ~= nil and (W.hp[p] or 100) > 0 end,
		root = function(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end,
		teleport = function(p, cf) p.Character:PivotTo(cf) end,
	} }
	if o.realPlayers then cache["src/server/Players.luau"] = nil end
	local state = load("src/server/State.luau")
	W.state = state
	for _, p in W.players do state.data.wands["w" .. p.UserId] = o.wand or { id = "w", name = "Test wand", wood = "oak", core = "feather", rune = "spark", handle = "plain", length = 11, grade = 55, tier = "Decent", temper = 0.1, aff = { care = 0.3, power = 0.6, precision = 0.5, luck = 0.2, nature = 0.2, mischief = 0.1 }, value = 20, power = 0.6, given = false, history = "", maker = "Bot1" } end
	-- ── what bots can do ──
	local Net = load("src/shared/Net.luau")
	W.Net = Net
	local remotes = rs:FindFirstChild("Remotes")
	function W.send(p, name, ...) remotes:FindFirstChild(name).OnServerEvent:Fire(p, ...) end
	function W.input(p, kind, payload) W.send(p, "MissionInput", kind, payload or {}) end
	function W.root(p) return p.Character.HumanoidRootPart end
	function W.pos(p) return W.root(p).Position end
	function W.alive(p) return (W.hp[p] or 100) > 0 end
	function W.goTo(p, target, speed, near, timeout) -- walks (yields); stops when close
		if typeof(target) == "CFrame" then target = target.Position end
		local t = 0
		while true do
			local r = W.root(p)
			local goal = if type(target) == "function" then target() else target
			if not goal then return false end
			local d = (goal - r.Position) * V3(1, 0, 1)
			if d.Magnitude <= (near or 1.5) then return true end
			local dt = task.wait(0.1)
			t += dt
			if timeout and t > timeout then return false end
			if not r.Anchored and W.alive(p) then
				local pos = r.Position + d.Unit * math.min(d.Magnitude, (speed or 10) * dt)
				local hit = W.raycast(V3(pos.X, math.max(r.Position.Y, goal.Y) + 4, pos.Z), V3(0, -60, 0))
				local y = if W.realMap and hit then hit.Position.Y + 3 else r.Position.Y + (goal.Y + 3 - r.Position.Y) * math.min(1, dt * 3)
				r.CFrame = CF.lookAt(V3(pos.X, y, pos.Z), V3(pos.X, y, pos.Z) + d.Unit)
			end
		end
	end
	function W.put(p, target) if not W.root(p).Anchored then W.root(p).CFrame = CF.new(if typeof(target) == "CFrame" then target.Position + V3(0, 3, 0) else target + V3(0, 3, 0)) end end
	function W.look(p, dir, fov)
		W.input(p, "look", { d = dir.Unit, f = fov or 80 })
	end
	function W.lookAt(p, at, fov) W.look(p, at - (W.pos(p) + V3(0, 2, 0)), fov) end
	function W.findPrompt(match, near) -- match = pattern on ActionText / ObjectText / Name
		local best, bd = nil, 1e9
		for _, pr in W.prompts do
			if pr.Enabled and pr.Parent and (string.find(pr.ActionText, match) or string.find(pr.ObjectText or "", match) or pr.Name == match) then
				local d = near and (pr.Parent.Position - near).Magnitude or 0
				if d < bd then best, bd = pr, d end
			end
		end
		return best, bd
	end
	function W.use(p, match, o2) -- walk to the nearest matching prompt and use it; false if there is none
		o2 = o2 or {}
		local pr = if type(match) == "string" then W.findPrompt(match, W.pos(p)) else match
		if not pr then return false end
		local reach = pr.MaxActivationDistance
		if not o2.stay and not W.goTo(p, function() return pr.Parent and pr.Parent.Position end, o2.speed or 14, math.min(reach * 0.6, 5), o2.timeout or 60) then return false end
		if pr.HoldDuration > 0 then task.wait(pr.HoldDuration) end
		if not pr.Parent or not pr.Enabled or not W.alive(p) then return false end
		if (pr.Parent.Position - W.pos(p)).Magnitude > reach + 6 then return false end
		pr.Triggered:Fire(p)
		return true
	end
	local seq = 0
	function W.shoot(p, target, charge, zone) -- target = enemy handle; casts, waits for the flight, claims the hit
		local Combat = load("src/server/Combat.luau")
		if not target or not target.alive then return end
		seq += 1
		local from = W.pos(p) + V3(0, 1.6, 0)
		local function centre()
			for _, z in target.zones or {} do if z.name == zone then return (target.part.CFrame * CF.new(z.off)).Position end end
			return target:center()
		end
		local at = centre()
		local st = Combat.stats(p)
		W.send(p, "Cast", { origin = from, dir = (at - from).Unit, charge = charge or 0, seq = seq })
		local mine = seq
		task.wait(math.min(1.5, (at - from).Magnitude / (st.speed * (1 + 0.25 * (charge or 0)))))
		W.input(p, "hit", { seq = mine, id = target.id, at = if target.alive then at else at, zone = zone })
		task.wait(math.max(0.02, 1 / st.rate))
	end
	function W.fight(p, o2) -- one decision of a simple fighter; false when nothing is left
		o2 = o2 or {}
		local Combat = load("src/server/Combat.luau")
		local me, best, bd = W.pos(p), nil, o2.range or 90
		for _, e in Combat.enemies do
			if e.alive and not e.thing and (not o2.skip or not o2.skip(e)) then
				local d = (e:center() - me).Magnitude
				if d < bd then best, bd = e, d end
			end
		end
		if not best then return false end
		W.lookAt(p, best:center())
		W.shoot(p, best, 0, o2.zone)
		if W.t % 3 < 0.4 then
			W.send(p, "Ward", true)
			task.wait(0.5)
			W.send(p, "Ward", false)
		end
		return true
	end
	function W.bot(p, fn) return task.spawn(function() 
		task.wait(0.3)
		local ok, err = xpcall(fn, function(e) return tostring(e) .. debug.traceback() end, p)
		if not ok and p.Parent then error(err) end -- a bot that has left may trip over itself
	end) end
	function W.leave(p)
		local i = table.find(W.players, p)
		if i then table.remove(W.players, i) end
		W.services.Players.PlayerRemoving:Fire(p)
		p.Character:Destroy()
		rawget(p, "_r").Character = nil
		p.Parent = nil
	end
	-- ── ctx, as documented in MODULES.md ──
	function W.ctx(minutes)
		local c = { map = map, flags = o.flags or {}, day = o.day or 3, chapter = o.chapter or 2, rng = env.Random.new(o.seed or 7), actor = load("src/shared/Actor.luau") }
		local ends = W.t + minutes * 60
		W.given, W.toasts, W.goals = {}, {}, {}
		function c.players() return table.clone(W.players) end
		function c.marker(n) return W.markers[n] end
		function c.give(m, n) assert(type(m) == "string") W.given[m] = (W.given[m] or 0) + (n or 1) end
		function c.toast(t, tone) assert(type(t) == "string" and not string.find(t, "^%.+$") and not string.find(t, "[{}]"), "toast " .. tostring(t)) if o.talk then print(string.format("  %5.1f  . %s", W.t, t)) end table.insert(W.toasts, t) end
		function c.setObjective(t) assert(type(t) == "string" and not string.find(t, "^%.+$") and not string.find(t, "[{}]"), "objective " .. tostring(t)) if o.talk then print(string.format("  %5.1f  » %s", W.t, t)) end table.insert(W.goals, t) end
		function c.setBars(b) for _, x in b do assert(type(x.label) == "string" and x.value == x.value and x.max, "bar") end end
		function c.fx(n, cf, params) assert(type(n) == "string" and (typeof(cf) == "CFrame" or typeof(cf) == "Vector3" or typeof(cf) == "table"), "fx " .. tostring(n)) W.fxCount += 1 W.fxNames = W.fxNames or {} W.fxNames[n] = true end
		function c.sound(n, pos) assert(type(n) == "string") W.soundNames = W.soundNames or {} W.soundNames[n] = true end
		function c.cue(k, d) for _, p in W.players do Net.fire(p, "MissionCue", k, d) end end
		function c.damage(p, n) W.hp[p] = math.max(0, (W.hp[p] or 100) - n) end
		function c.ended() return W.t >= ends or #W.players == 0 end
		function c.timeLeft() return math.max(0, ends - W.t) end
		function c.wandOf(p) return state.data.wands["w" .. p.UserId] end
		function c.choice(p, tbl)
			assert(tbl.speaker and type(tbl.text) == "string" and tbl.text ~= "", "choice without text")
			for _, ch in tbl.choices do assert(ch.id and type(ch.text) == "string" and ch.text ~= "", "choice option") end
			task.wait(o.thinkTime or 1.5)
			if not o.answer then return tbl.choices[1].id end
			return o.answer(tbl, p)
		end
		return c
	end
	-- pcall'ed ctx helpers hide assertion errors in the mission kit, so wrap them to report
	function W.mission(id, minutes, limit)
		local mod = if type(id) == "table" then id else load("src/server/Missions/" .. id .. ".luau")
		local ctx = W.ctx(minutes or mod.minutes)
		for _, k in { "toast", "setObjective", "setBars", "fx", "sound", "choice" } do
			local f = ctx[k]
			ctx[k] = function(...)
				local a = table.pack(...)
				local r = table.pack(xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end, table.unpack(a, 1, a.n)))
				if not r[1] then
					table.insert(W.warnings, "CTX " .. k .. ": " .. tostring(r[2]))
					return nil
				end
				return table.unpack(r, 2, r.n)
			end
		end
		local result
		local start = W.t
		task.spawn(function() result = mod.run(ctx) end)
		W.M = mod.live
		W.mod = mod
		W.run(function() return result ~= nil end, limit or (minutes or mod.minutes) * 60 + 20)
		W.took = W.t - start
		return result
	end
	return W
end
-- invented places, good enough to walk about in, when the wilds are not built yet
function Mock.fakeMarkers(area)
	local m = { Exit = V3(4, 0, 92) }
	for i = 1, 4 do m["Arrive" .. i] = V3(i * 3 - 7, 0, 88) end
	for i = 1, 8 do local a = i / 8 * 6.283 m["Forage" .. i] = V3(math.cos(a) * 60, 0, math.sin(a) * 60) end
	local function ring(n, c, r, k) for i = 1, k do local a = i / k * 6.283 m[n .. i] = V3(math.cos(a) * r, 0, math.sin(a) * r) + c end end
	if area == "Area_oak" then
		m.Oak, m.Notch, m.FallL, m.FallR = V3(0, 0, -8), V3(-13, 0, -8), V3(-52, 0, 11), V3(-52, 0, -27)
		ring("Wight", V3(0, 0, -8), 24, 4)
	elseif area == "Area_wood" then
		ring("Tree", V3(0, 0, 20), 34, 14)
		m.Heart = V3(0, 0, -110)
		for i = 1, 6 do m["Path" .. i] = V3(math.sin(i) * 16, 0, 60 - i * 25) end
	elseif area == "Area_bridge" then
		m.TrollSpot, m.BridgeA, m.BridgeB = V3(0, 0, 0), V3(0, 0, 24), V3(0, 0, -24)
		m.Rope1, m.Rope2, m.Jam = V3(-4, 0, 26), V3(4, 0, 26), V3(30, 0, 50)
		for i = 1, 3 do m["Under" .. i] = V3(i * 8 - 16, -14, 6) end
	elseif area == "Area_glade" then
		ring("Unicorn", V3(0, 0, -20), 50, 8) ring("Poacher", V3(0, 0, -20), 80, 4) ring("Hide", V3(0, 0, -20), 60, 6)
		m.Pool = V3(0, 0, -20)
	elseif area == "Area_church" then
		ring("Serpent", V3(0, -2, 0), 40, 8) ring("Dry", V3(0, 1, 0), 24, 6) ring("Bell", V3(0, 2, 0), 56, 4)
		m.Gate1, m.Gate2, m.Lever1, m.Lever2, m.Altar = V3(-38, 0, 14), V3(-38, 0, -14), V3(-24, 1, 20), V3(-24, 1, -20), V3(0, 2, -60)
	elseif area == "Area_cliffs" then
		m.Nest, m.Top = V3(0, 0, 60), V3(0, 124, -60)
		for i = 1, 12 do m["Climb" .. i] = V3(math.sin(i * 1.3) * 18, i * 10, 60 - i * 9) end
		for i = 1, 6 do m["Shelter" .. i] = V3(math.sin(i * 2.6) * 18 + 4, i * 20, 60 - i * 18) end
	elseif area == "Area_mountain" then
		for i = 1, 6 do m["Track" .. i] = V3(math.sin(i * 2) * 30, 0, 80 - i * 16) end
		m.Farm, m.Cave, m.Lair, m.Arena = V3(40, 0, 20), V3(-40, 0, -50), V3(-50, 0, -60), V3(0, 0, -90)
		ring("Perch", V3(0, 30, -90), 44, 4) ring("Rock", V3(0, 0, -90), 30, 6)
		m.Ballista1, m.Ballista2 = V3(-36, 0, -70), V3(36, 0, -70)
	else -- the emporium
		m.Till, m.Customer, m.Door, m.Bell, m.HollowSpot, m.AmbroseSpot = V3(0, 0, 40), V3(0, 0, 32), V3(0, 0, 2), V3(6, 3, 38), V3(0, 0, 30), V3(10, 0, 40)
		m.FinaleHollow, m.Skeleton, m.Mirror, m.Vault = V3(0, 0, 34), V3(0, 28, 45), V3(-20, 0, 50), V3(20, 0, 60)
		for i = 1, 4 do m["SpawnShop" .. i] = V3(i * 4 - 10, 0, 50) m["Raid" .. i] = V3(i * 14 - 35, 0, 8) m["Balcony" .. i] = V3(i * 16 - 40, 14, 60) end
	end
	return m
end
return Mock
