--!nocheck
-- A small fake Roblox for Lune: boots the real server modules with stub services, a fake clock and remotes that bots can use. Owner: core.
-- local Mock = require("./mock")
-- local w = Mock.new({ maps = {Name = {marker = {x,y,z,...}}}?, modules = {["src/server/Missions/oak.luau"] = function(env) return module end}?, quiet = bool, strictPayloads = true })
-- w.boot()                       runs src/server/init.server.luau through the real loader
-- local p = w.join("Ada", id?)   a player appears; w.leave(p)
-- w.send(p, "ReadyUp", true)     client → server; w.on(p, function(name, ...) end)   server → client (called for every remote this player gets)
-- w.run(seconds)                 advances the fake clock; w.runUntil(fn, maxSeconds) → bool; w.now()
-- w.spawn(fn)                    a thread on the fake scheduler (w.task.wait inside);  w.require("src/server/State.luau")  the module instance the server uses
-- w.problems                     every warn() and every error that escaped a thread
local fs, luau, serde, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/roblox")
-- every source is read before anything runs: fs.readFile yields, and a yield in the middle of a require lets two threads load the same module ("cyclic require")
local SRC = {}
local function slurp(dir)
	for _, n in fs.readDir(dir) do
		local q = dir .. "/" .. n
		if fs.isDir(q) then slurp(q) elseif string.match(n, "%.luau$") then SRC[q] = fs.readFile(q) end
	end
end
slurp("src")
local Mock = {}
local V3, CF = roblox.Vector3, roblox.CFrame
function Mock.new(opts)
	opts = opts or {}
	opts.modules = table.clone(opts.modules or {})
	if not opts.demo then opts.modules["src/shared/DemoMode.luau"] = opts.modules["src/shared/DemoMode.luau"] or function() return { on = false, stages = {}, small = {} } end end -- the tests play the game, not the graphics demo
	opts.modules["src/shared/gen/AssetIds.luau"] = opts.modules["src/shared/gen/AssetIds.luau"] or function() return { packs = {}, audio = {}, images = {} } end -- nothing is uploaded in here
	opts = opts or {}
	local w = { problems = {}, log = {}, sent = {}, opts = opts }
	-- ── scheduler ──────────────────────────────────────────────────────────────────────────────────────────
	local clock, seq = 1000, 0
	local heap, dead = {}, setmetatable({}, { __mode = "k" })
	local function less(a, b) return a.t < b.t or (a.t == b.t and a.s < b.s) end
	local function pushHeap(e)
		local i = #heap + 1
		heap[i] = e
		while i > 1 do
			local p = i // 2
			if less(heap[i], heap[p]) then heap[i], heap[p] = heap[p], heap[i] i = p else break end
		end
	end
	local function popHeap()
		local top, n = heap[1], #heap
		heap[1] = heap[n]
		heap[n] = nil
		n -= 1
		local i = 1
		while true do
			local l, r, m = i * 2, i * 2 + 1, i
			if l <= n and less(heap[l], heap[m]) then m = l end
			if r <= n and less(heap[r], heap[m]) then m = r end
			if m == i then break end
			heap[i], heap[m] = heap[m], heap[i]
			i = m
		end
		return top
	end
	local function problem(kind, msg)
		table.insert(w.problems, string.format("[%7.1f] %s: %s", clock - 1000, kind, tostring(msg)))
		if not opts.quiet then print("  !! " .. w.problems[#w.problems]) end
	end
	w.problem = problem
	local function resume(th, ...)
		if dead[th] or coroutine.status(th) ~= "suspended" then return end
		local ok, err = coroutine.resume(th, ...)
		if not ok then problem("ERROR", tostring(err) .. "\n" .. debug.traceback(th)) end
	end
	local function at(t, th, args)
		seq += 1
		pushHeap({ t = t, s = seq, th = th, a = args })
	end
	local task = {}
	function task.wait(n)
		local th, t0 = coroutine.running(), clock
		if not coroutine.isyieldable() then error("attempt to yield from the main thread", 2) end
		at(clock + math.max(tonumber(n) or 0, 1 / 60), th, false)
		coroutine.yield()
		return clock - t0
	end
	local function thread(f) return if type(f) == "thread" then f else coroutine.create(f) end
	function task.spawn(f, ...)
		local th = thread(f)
		resume(th, ...)
		return th
	end
	function task.defer(f, ...)
		local th = thread(f)
		at(clock, th, table.pack(...))
		return th
	end
	function task.delay(n, f, ...)
		local th = thread(f)
		at(clock + math.max(n or 0, 1 / 60), th, table.pack(...))
		return th
	end
	function task.cancel(th)
		dead[th] = true
		if coroutine.status(th) == "suspended" then coroutine.close(th) end
	end
	w.task, w.spawn = task, task.spawn
	function w.now() return clock - 1000 end
	function w.run(seconds)
		local stop = clock + seconds
		while heap[1] and heap[1].t <= stop do
			local e = popHeap()
			clock = math.max(clock, e.t)
			if e.a then resume(e.th, table.unpack(e.a, 1, e.a.n)) else resume(e.th) end
		end
		clock = stop
	end
	function w.runUntil(fn, max)
		local stop = clock + max
		while clock < stop do
			if fn() then return true end
			w.run(0.5)
		end
		return fn() == true
	end
	-- ── signals ────────────────────────────────────────────────────────────────────────────────────────────
	local function signal()
		local s = { _l = {} }
		function s:Connect(fn)
			local c = { Connected = true }
			function c.Disconnect()
				c.Connected = false
				s._l[c] = nil
			end
			s._l[c] = fn
			return c
		end
		function s:Once(fn)
			local c
			c = s:Connect(function(...)
				c:Disconnect()
				fn(...)
			end)
			return c
		end
		function s:Wait()
			local th = coroutine.running()
			s:Once(function(...) resume(th, ...) end)
			return coroutine.yield()
		end
		function s:Fire(...) for _, fn in table.clone(s._l) do task.spawn(fn, ...) end end
		return s
	end
	w.signal = signal
	-- ── instances ──────────────────────────────────────────────────────────────────────────────────────────
	local PARTS = { Part = true, MeshPart = true, WedgePart = true }
	local SIGNALS = { Triggered = true, OnServerEvent = true, OnClientEvent = true, PlayerAdded = true, PlayerRemoving = true, CharacterAdded = true, Died = true, AncestryChanged = true, Changed = true, ChildAdded = true, Heartbeat = true, Touched = true, Destroying = true, CharacterRemoving = true }
	local WRITABLE = { "Name", "Parent", "Size", "Transparency", "Anchored", "CanCollide", "CanQuery", "CanTouch", "Massless", "Material", "Color", "Reflectance", "CastShadow", "Enabled", "ActionText", "ObjectText", "HoldDuration", "MaxActivationDistance", "RequiresLineOfSight", "Style", "KeyboardKeyCode", "GamepadKeyCode", "AssemblyLinearVelocity", "WalkSpeed", "JumpHeight", "MaxHealth", "Health", "PrimaryPart", "TextureID", "FloorMaterial", "Archivable", "Value", "ExclusivityMode", "UIOffset", "ClickablePrompt", "AutoRotate", "PlatformStand" }
	local OKSET = { Brightness = true, Range = true, Shadows = true,}
	for _, n in WRITABLE do OKSET[n] = true end
	local Inst = {}
	local meta = {}
	local tagged = {}
	local function isInst(x) return type(x) == "table" and rawget(x, "_inst") == true end
	local function new(class, name)
		return setmetatable({ _inst = true, _p = { ClassName = class, Name = name or class }, _c = {}, _a = {}, _s = {}, _as = {} }, meta)
	end
	w.instance = new
	function meta.__index(self, k)
		local m = Inst[k]
		if m then return m end
		if k == "Position" then return self._p.CFrame and self._p.CFrame.Position end
		if k == "Parent" then return self._p.Parent end
		local v = self._p[k]
		if v ~= nil then return v end
		if SIGNALS[k] then
			self._s[k] = self._s[k] or signal()
			return self._s[k]
		end
		for _, c in self._c do if c._p.Name == k then return c end end
		if OKSET[k] or k == "Character" then return nil end
		error(`{k} is not a valid member of {self._p.ClassName} "{self._p.Name}"`, 2)
	end
	local function untag(i)
		for _, set in tagged do set[i] = nil end
		for _, c in i._c do untag(c) end
	end
	function meta.__newindex(self, k, v)
		if rawget(self, "_dead") and k == "Parent" and v ~= nil then error(`The Parent property of {self._p.Name} is locked`, 2) end
		if k == "Parent" then
			local old = self._p.Parent
			if old == v then return end
			if old then table.remove(old._c, table.find(old._c, self)) end
			self._p.Parent = v
			if v then
				if not isInst(v) then error("Parent must be an Instance", 2) end
				table.insert(v._c, self)
			end
			if self._s.AncestryChanged then self._s.AncestryChanged:Fire(self, v) end
			return
		end
		if k == "Position" then k, v = "CFrame", (self._p.CFrame or CF.new()).Rotation + v end
		if k == "CFrame" then
			if typeof(v) ~= "CFrame" then error("CFrame expected, got " .. typeof(v), 2) end
			local pos = v.Position
			if pos.X ~= pos.X or math.abs(pos.X) > 1e6 then error("NaN or huge CFrame on " .. self._p.Name, 2) end
			self._p.CFrame = v
			return
		end
		if not OKSET[k] and self._p[k] == nil then error(`{k} is not a valid (writable) member of {self._p.ClassName} "{self._p.Name}"`, 2) end
		self._p[k] = v
	end
	function meta.__tostring(self) return self._p.Name end
	function Inst:FindFirstChild(n, deep)
		for _, c in self._c do if c._p.Name == n then return c end end
		if deep then for _, c in self._c do local r = c:FindFirstChild(n, true) if r then return r end end end
		return nil
	end
	function Inst:FindFirstChildOfClass(n) for _, c in self._c do if c._p.ClassName == n then return c end end return nil end
	function Inst:WaitForChild(n, limit)
		local t0 = clock
		while true do
			local c = self:FindFirstChild(n)
			if c then return c end
			if limit and clock - t0 >= limit then return nil end
			if clock - t0 > 60 then error("Infinite yield possible on WaitForChild " .. n, 2) end
			task.wait(0.05)
		end
	end
	function Inst:GetChildren() return table.clone(self._c) end
	function Inst:GetDescendants()
		local r = {}
		local function go(i) for _, c in i._c do table.insert(r, c) go(c) end end
		go(self)
		return r
	end
	function Inst:IsA(n)
		local c = self._p.ClassName
		return c == n or n == "Instance" or (n == "BasePart" and PARTS[c] == true) or (n == "PVInstance" and (PARTS[c] == true or c == "Model"))
	end
	function Inst:IsDescendantOf(o)
		local p = self._p.Parent
		while p do if p == o then return true end p = p._p.Parent end
		return false
	end
	function Inst:GetFullName() return self._p.Name end
	function Inst:Destroy()
		if rawget(self, "_dead") then return end
		untag(self)
		for _, c in table.clone(self._c) do c:Destroy() end
		self.Parent = nil
		rawset(self, "_dead", true)
	end
	function Inst:ClearAllChildren() for _, c in table.clone(self._c) do c:Destroy() end end
	function Inst:Clone()
		local r = new(self._p.ClassName, self._p.Name)
		for k, v in self._p do if k ~= "Parent" then r._p[k] = v end end
		for k, v in self._a do r._a[k] = v end
		for _, c in self._c do c:Clone().Parent = r end
		return r
	end
	local ATTR = { string = true, number = true, boolean = true, Vector3 = true, CFrame = true, Color3 = true, ["nil"] = true }
	function Inst:SetAttribute(k, v)
		if not ATTR[typeof(v)] or type(v) == "table" then error(`{typeof(v)} is not a supported attribute type ({k})`, 2) end
		if not string.match(k, "^[%w_]+$") then error("bad attribute name " .. k, 2) end
		if self._a[k] == v then return end
		self._a[k] = v
		if self._as[k] then self._as[k]:Fire() end
	end
	function Inst:GetAttribute(k) return self._a[k] end
	function Inst:GetAttributes() return table.clone(self._a) end
	function Inst:GetAttributeChangedSignal(k)
		self._as[k] = self._as[k] or signal()
		return self._as[k]
	end
	function Inst:PivotTo(cf)
		if typeof(cf) ~= "CFrame" then error("PivotTo needs a CFrame", 2) end
		if self._p.PrimaryPart then self._p.PrimaryPart.CFrame = cf elseif PARTS[self._p.ClassName] then self.CFrame = cf end
	end
	function Inst:GetPivot() return self._p.PrimaryPart and self._p.PrimaryPart.CFrame or self._p.CFrame or CF.new() end
	function Inst:AddTag(t) tagged[t] = tagged[t] or {} tagged[t][self] = true end
	function Inst:HasTag(t) return tagged[t] ~= nil and tagged[t][self] == true end
	local function make(class)
		local i = new(class)
		if PARTS[class] then
			for k, v in { CFrame = CF.new(), Size = V3.new(4, 1, 2), Transparency = 0, Anchored = false, CanCollide = true, CanQuery = true, CanTouch = true, AssemblyLinearVelocity = V3.zero, CastShadow = true, Reflectance = 0 } do i._p[k] = v end
		elseif class == "ProximityPrompt" then i._p.Enabled = true
		elseif class == "Humanoid" then
			i._p.WalkSpeed, i._p.JumpHeight, i._p.MaxHealth, i._p.Health = 10, 3.2, 100, 100
		end
		return i
	end
	-- ── services ───────────────────────────────────────────────────────────────────────────────────────────
	local services = {}
	local gameI = new("DataModel", "game")
	gameI._p.JobId, gameI._p.PlaceId, gameI._p.PrivateServerOwnerId, gameI._p.PrivateServerId = "job-" .. (opts.job or 1), 1, 0, (if opts.demo then "" else "play")
	gameI._p.PlaceVersion = 1
	local closers = {}
	function Inst.BindToClose(_, fn) table.insert(closers, fn) end
	function Inst.IsLoaded() return true end
	local function service(name)
		if not services[name] then
			services[name] = new(name, name)
			services[name]._p.Parent = gameI
			if name == "LogService" then services[name]._p.MessageOut = signal() end
		end
		return services[name]
	end
	function Inst.GetService(_, name) return service(name) end
	local workspaceI = service("Workspace")
	local PlayersS = service("Players")
	local plrs, handlers = {}, {}
	Inst.GetPlayers = function() return table.clone(plrs) end
	Inst.GetPlayerByUserId = function(_, id) for _, p in plrs do if p._p.UserId == id then return p end end return nil end
	Inst.IsServer = function() return true end
	Inst.IsClient = function() return false end
	Inst.IsStudio = function() return false end
	service("RunService")._p.Heartbeat = signal()
	Inst.GetServerTimeNow = function() return clock + 1.7e9 end
	function Inst.Raycast(_, from, dir) -- flat ground at y = 0 (and nothing else)
		if dir.Y < 0 and from.Y > 0 and from.Y + dir.Y < 0 then
			local k = from.Y / -dir.Y
			local g = make("Part")
			return { Instance = g, Position = from + dir * k, Normal = V3.yAxis, Distance = dir.Magnitude * k }
		end
		return nil
	end
	-- http
	local function plain(v, path)
		local t = typeof(v)
		if t == "table" then
			if isInst(v) then error("cannot encode Instance at " .. path, 0) end
			for k, x in v do plain(x, path .. "." .. tostring(k)) end
		elseif t ~= "string" and t ~= "number" and t ~= "boolean" and t ~= "nil" then error(`cannot encode {t} at {path}`, 0)
		elseif t == "number" and v ~= v then error("NaN at " .. path, 0) end
	end
	Inst.JSONEncode = function(_, v) plain(v, "json") return serde.encode("json", v) end
	Inst.JSONDecode = function(_, s) return serde.decode("json", s) end
	Inst.GenerateGUID = function() seq += 1 return "guid" .. seq end
	-- tags
	Inst.GetTagged = function(_, t) local r = {} for i in tagged[t] or {} do table.insert(r, i) end return r end
	Inst.GetInstanceAddedSignal = function() return signal() end
	Inst.GetInstanceRemovedSignal = function() return signal() end
	service("CollectionService")._p.AddTag = nil
	local CS = service("CollectionService")
	rawset(CS, "AddTag", function(_, i, t) i:AddTag(t) end)
	rawset(CS, "RemoveTag", function(_, i, t) if tagged[t] then tagged[t][i] = nil end end)
	rawset(CS, "HasTag", function(_, i, t) return i:HasTag(t) end)
	-- data stores (shared between worlds through opts.store, contents must survive JSON)
	w.store = opts.store or {}
	w.storeFails = 0
	local function storeCheck()
		task.wait(0.15)
		if w.storeFails > 0 then
			w.storeFails -= 1
			error("DataStore request failed (mock)", 0)
		end
	end
	local function copy(v)
		if v == nil then return nil end
		plain(v, "save")
		-- like the real thing: no mixed tables, no holes
		local function walk(t, p)
			if type(t) ~= "table" then return end
			local nums, strs = 0, 0
			for k, x in t do
				if type(k) == "number" then nums += 1 else strs += 1 end
				walk(x, p .. "." .. tostring(k))
			end
			if nums > 0 and strs > 0 then error("mixed table in save at " .. p, 0) end
			if nums > 0 and nums ~= #t then error("sparse array in save at " .. p, 0) end
		end
		walk(v, "save")
		return serde.decode("json", serde.encode("json", v))
	end
	Inst.GetDataStore = function(_, name)
		w.store[name] = w.store[name] or {}
		local s = w.store[name]
		return {
			GetAsync = function(_, k) storeCheck() return copy(s[k]) end,
			SetAsync = function(_, k, v) storeCheck() s[k] = copy(v) end,
			UpdateAsync = function(_, k, fn)
				storeCheck()
				local v = fn(copy(s[k]))
				if v ~= nil then s[k] = copy(v) end
				return v
			end,
		}
	end
	Inst.GetHashMap = function() local m = {} return { GetAsync = function(_, k) return m[k] end, SetAsync = function(_, k, v) m[k] = v return true end } end -- MemoryStore: nobody left a note (tools/tests/night_hall has a real one)
	-- remotes ---------------------------------------------------------------------------------------------------
	local function wire(v, path, depth) -- what survives a RemoteEvent
		local t = typeof(v)
		if t == "function" or t == "thread" then error(`{t} in a remote payload at {path}`, 0) end
		if t == "number" and v ~= v then error("NaN in a remote payload at " .. path, 0) end
		if t ~= "table" or isInst(v) then return v end
		if depth > 12 then error("payload too deep (cycle?) at " .. path, 0) end
		if getmetatable(v) then error("metatable in a remote payload at " .. path, 0) end
		local r, nums, strs = {}, 0, 0
		for k, x in v do
			if type(k) == "number" then nums += 1 elseif type(k) == "string" then strs += 1 else error(`key of type {typeof(k)} in a remote payload at {path}`, 0) end
			r[k] = wire(x, path .. "." .. tostring(k), depth + 1)
		end
		if nums > 0 and strs > 0 then error("mixed table in a remote payload at " .. path, 0) end
		if nums > 0 and nums ~= #v then error("sparse array in a remote payload at " .. path, 0) end
		return r
	end
	local function toClient(p, remote, ...)
		local name = remote._p.Name
		local a = table.pack(...)
		for i = 1, a.n do a[i] = wire(a[i], name .. "#" .. i, 0) end
		w.sent[name] = (w.sent[name] or 0) + 1
		local h = handlers[p]
		if h then task.defer(h, name, table.unpack(a, 1, a.n)) end
		if w.tap then w.tap(p, name, table.unpack(a, 1, a.n)) end -- tools/tests/home_boot listens in
	end
	function Inst.FireClient(self, p, ...)
		if not isInst(p) then error("FireClient needs a player", 2) end
		if not p._p.Parent then return end
		toClient(p, self, ...)
	end
	function Inst.FireAllClients(self, ...) for _, p in table.clone(plrs) do toClient(p, self, ...) end end
	function w.send(p, name, ...)
		if not p._p.Parent then return end
		local r = service("ReplicatedStorage"):FindFirstChild("Remotes")
		r = r and r:FindFirstChild(name)
		if not r then error("no remote " .. name, 2) end
		r.OnServerEvent:Fire(p, ...)
	end
	function w.on(p, fn) handlers[p] = fn end
	function w.also(p, fn) -- a second pair of ears
		local first = handlers[p]
		handlers[p] = function(...)
			if first then task.spawn(first, ...) end
			fn(...)
		end
	end
	-- players ---------------------------------------------------------------------------------------------------
	function w.join(name, id)
		local p = new("Player", name)
		p._p.UserId, p._p.DisplayName = id or (#name * 1000 + string.byte(name)), name
		p._p.LoadCharacter = function(self)
			task.wait(0.1)
			if not self._p.Parent then error("player has left", 0) end
			if self._p.Character then self._p.Character:Destroy() end
			local c = new("Model", name)
			local root = make("Part")
			root.Name = "HumanoidRootPart"
			root.Parent = c
			c._p.PrimaryPart = root
			make("Humanoid").Parent = c
			self._p.Character = c
			c.Parent = workspaceI
			self.CharacterAdded:Fire(c)
		end
		p.Parent = PlayersS
		table.insert(plrs, p)
		PlayersS.PlayerAdded:Fire(p)
		return p
	end
	function w.leave(p)
		local i = table.find(plrs, p)
		if not i then return end
		PlayersS.PlayerRemoving:Fire(p)
		table.remove(plrs, i)
		handlers[p] = nil
		if p._p.Character then p._p.Character:Destroy() end
		p.Parent = nil
	end
	function w.prompt(name) -- the first enabled prompt with this ActionText/ObjectText
		for _, d in workspaceI:GetDescendants() do
			if d._p.ClassName == "ProximityPrompt" and d._p.Enabled and (d._p.ActionText == name or d._p.ObjectText == name) then return d end
		end
		return nil
	end
	function w.trigger(p, name)
		local pr = w.prompt(name)
		if pr then pr.Triggered:Fire(p) end
		return pr ~= nil
	end
	-- maps ------------------------------------------------------------------------------------------------------
	local mapsF = new("Folder", "Maps")
	mapsF.Parent = service("ServerStorage")
	local function mapModel(name, marks)
		local m = new("Model", name)
		local f = new("Folder", "Markers")
		f.Parent = m
		for n, cf in marks do
			local p = make("Part")
			p.Name = n
			p.CFrame = cf
			p.Parent = f
		end
		m.Parent = mapsF
	end
	local function T(x, y, z, back) return CF.new(x, y, z) * (if back then CF.Angles(0, math.pi, 0) else CF.new()) end
	local AREAS = { "Area_road", "Area_road2", "Area_road3", "Area_oak", "Area_wood", "Area_bridge", "Area_glade", "Area_church", "Area_cliffs", "Area_mountain", "Area_hall" }
	local synthetic
	function synthetic(name)
		local r = {}
		if name == "Street" then
			r = { QueueStart = T(38, 0, -16), QueueEnd = T(-40, 0, -18), NightBoard = T(20, 4, -4), TansySpot = T(17, 0, -6), PipSpot = T(-18, 0, -14), BrackSpot = T(30, 0, -20), HollowEnter = T(-42, 0, -20) }
			for i = 1, 4 do r["PlayerSpawn" .. i] = T(i * 3 - 8, 0, -16) end
			for i = 1, 6 do r["WalkA" .. i] = T(-60 + i * 18, 0, -26) end
		elseif string.sub(name, 1, 9) == "Area_road" then -- stage 1: a shop and a street in one (world/lib/road.luau)
			local o = V3.new(table.find(AREAS, name) * 2500, 0, 4000)
			for _, src in { synthetic("Shop1"), synthetic("Street") } do for n, cf in src do r[n] = CF.new(o) * cf end end
			for i = 1, 4 do r["Arrive" .. i] = T(o.X + i * 2, 0, o.Z) end
		elseif string.sub(name, 1, 4) == "Shop" then
			local s = tonumber(string.sub(name, 5))
			local z, k = if s <= 2 then -5 else 20, if s <= 2 then -1 else -1
			r = { Till = T(0, 0, z), Customer = T(0, 0, z - 5, true), Queue1 = T(2, 0, z - 8, true), Queue2 = T(3, 0, z - 10, true), Queue3 = T(4, 0, z - 12, true), Door = T(0, 0, 0), Bench = T(-8, 0, z + 2), CertSpot = T(2, 3.4, z), Catalogue = T(5, 3, z), PaperSpot = T(7, 3, z), Bell = T(-3, 4, z), HollowSpot = T(-3, 0, z - 5, true), AmbroseSpot = T(4, 0, z - 4, true) }
			for i = 1, 4 do
				r["SpawnShop" .. i] = T(i * 2 - 5, 0, z + 1)
				if i > 1 then r["Bench" .. i] = T(-8 - i * 3, 0, z + 3) end
				if s >= 4 then r["Raid" .. i] = T(i * 4 - 10, 0, 3) end
			end
			for i = 1, 6 do r["Stock" .. i] = T(i * 2, 4, z + 6) end
			if s >= 4 then r.Vault, r.Mirror, r.FittingRoom = T(12, 0, z + 5), T(9, 0, z), T(14, 0, z) end
			if s == 6 then
				r.FinaleHollow, r.Skeleton = T(0, 0, 40), T(0, 20, 40)
				for i = 1, 4 do r["Balcony" .. i] = T(i * 8 - 20, 16, 50) end
			end
		else
			local o = V3.new(table.find(AREAS, name) * 2500, 0, 4000)
			r.Exit = T(o.X, 3, o.Z + 4)
			for i = 1, 4 do r["Arrive" .. i] = T(o.X + i * 2, 0, o.Z) end
			for i = 1, 8 do r["Forage" .. i] = T(o.X + i * 6, 0, o.Z - 30) end
		end
		return r
	end
	w.realMaps = 0
	local list = { "Street", "Shop1", "Shop2", "Shop3", "Shop4", "Shop5", "Shop6", "Inspect", "Forge", "Bench", "CoreBench" }
	for _, a in AREAS do table.insert(list, a) end
	for _, name in list do
		local marks = if name == "Inspect" or name == "Forge" or name == "Bench" or name == "CoreBench" then {} else synthetic(name)
		local file = "build/maps/" .. name .. ".json"
		if not opts.synthetic and fs.isFile(file) then
			local ok, j = pcall(function() return serde.decode("json", fs.readFile(file)) end)
			if ok and j.markers and #j.markers > 0 then
				w.realMaps += 1
				if opts.checkMarkers then for n in marks do
					local found = false
					for _, m in j.markers do if m.name == n then found = true end end
					if not found then print(`  map {name}: marker {n} is missing`) end
				end end
				marks = {}
				for _, m in j.markers do marks[m.name] = CF.new(table.unpack(m.cf)) end
			end
		end
		mapModel(name, marks)
	end
	-- ── the module tree and require ────────────────────────────────────────────────────────────────────────
	local loaded, files = {}, {}
	local function tree(dir, parent)
		for _, f in fs.readDir(dir) do
			local path = dir .. "/" .. f
			if fs.isDir(path) then
				local init = path .. "/init.luau"
				local inst = new(if fs.isFile(init) then "ModuleScript" else "Folder", f)
				if fs.isFile(init) then files[inst] = init end
				inst.Parent = parent
				tree(path, inst)
			elseif string.match(f, "%.luau$") and not string.match(f, "^init%.") then
				local inst = new("ModuleScript", (string.gsub(f, "%.luau$", "")))
				files[inst] = path
				inst.Parent = parent
			end
		end
	end
	local shared, server = new("Folder", "Shared"), new("Script", "Server")
	shared.Parent = service("ReplicatedStorage")
	server.Parent = service("ServerScriptService")
	tree("src/shared", shared)
	tree("src/server", server)
	for path, make_ in opts.modules or {} do -- modules that do not exist as files
		local dir, base = string.match(path, "^(.*)/([^/]+)%.luau$")
		local parent = if string.match(dir, "Missions$") then server:FindFirstChild("Missions") else server
		local inst = parent:FindFirstChild(base) or new("ModuleScript", base)
		files[inst] = path
		inst.Parent = parent
	end
	for _, path in opts.without or {} do
		for inst, p in files do if p == path then inst:Destroy() files[inst] = nil end end
	end
	local byPath = {}
	for inst, p in files do byPath[p] = inst end
	local env = {}
	for k, v in { assert = assert, error = error, getmetatable = getmetatable, setmetatable = setmetatable, ipairs = ipairs, pairs = pairs, next = next, pcall = pcall, xpcall = xpcall, rawequal = rawequal, rawget = rawget, rawset = rawset, rawlen = rawlen, select = select, tonumber = tonumber, tostring = tostring, type = type, unpack = unpack, newproxy = newproxy,
		math = math, string = string, table = table, coroutine = coroutine, bit32 = bit32, utf8 = utf8, buffer = buffer, debug = debug, Vector3 = V3, Vector2 = roblox.Vector2, CFrame = CF, Color3 = roblox.Color3, UDim2 = roblox.UDim2, UDim = roblox.UDim, Enum = roblox.Enum, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, ColorSequence = roblox.ColorSequence } do env[k] = v end
	env._G = env
	env.game, env.workspace, env.task = gameI, workspaceI, task
	env.typeof = function(v) return if isInst(v) then "Instance" else typeof(v) end
	env.type = function(v) return if isInst(v) then "userdata" else type(v) end
	env.print = function(...) if opts.verbose then print(...) end end
	env.warn = function(...)
		local t = table.pack(...)
		for i = 1, t.n do t[i] = tostring(t[i]) end
		problem("WARN", table.concat(t, " "))
	end
	env.os = { clock = function() return clock end, time = function() return math.floor(clock + 1.7e9) end, date = os.date, difftime = os.difftime }
	env.tick = function() return clock end
	env.time = function() return clock end
	env.RaycastParams = { new = function() return {} end }
	env.OverlapParams = { new = function() return {} end }
	env.TweenInfo = { new = function() return {} end }
	env.Instance = { new = function(class, parent)
		local i = make(class)
		if parent then i.Parent = parent end
		return i
	end }
	local seed = opts.seed or 1
	local rs = seed * 7919 + 17
	local function rnd()
		rs = (rs * 48271) % 2147483647
		return rs / 2147483647
	end
	w.rnd = rnd
	env.Random = { new = function()
		return { NextNumber = function(_, a, b) return if a then a + (b - a) * rnd() else rnd() end, NextInteger = function(_, a, b) return a + math.floor(rnd() * (b - a + 1)) end }
	end }
	env.math = setmetatable({ random = function(a, b) if not a then return rnd() elseif not b then return 1 + math.floor(rnd() * a) end return a + math.floor(rnd() * (b - a + 1)) end }, { __index = math })
	local load
	local function resolve(from, s)
		local dir = string.match(from, "^(.*)/[^/]+$")
		if string.match(from, "/init%.luau$") or string.match(from, "init%.server%.luau$") then dir = string.match(dir, "^(.*)/[^/]+$") .. "/" .. string.match(dir, "([^/]+)$") end
		local parts = string.split(dir, "/")
		for _, seg in string.split(s, "/") do
			if seg == ".." then table.remove(parts) elseif seg ~= "." then table.insert(parts, seg) end
		end
		local p = table.concat(parts, "/")
		return if SRC[p .. ".luau"] or fs.isFile(p .. ".luau") or (opts.modules and opts.modules[p .. ".luau"]) then p .. ".luau" else p .. "/init.luau"
	end
	function load(path)
		local got = loaded[path]
		if got == "loading" then error("cyclic require of " .. path, 0) end
		if got then return got.v end
		loaded[path] = "loading"
		local inst = byPath[path] or (path == "src/server/init.server.luau" and server) or nil
		local special = opts.modules and opts.modules[path]
		local v
		if special then v = special(env, w) else
			local e = setmetatable({ script = inst, require = function(x)
				if type(x) == "string" then return load(resolve(path, x)) end
				if not isInst(x) then error("require of " .. typeof(x), 2) end
				local f = files[x]
				if not f then error("require of something that is not a module: " .. x._p.Name, 2) end
				return load(f)
			end }, { __index = env })
			local ok, fn = pcall(luau.load, SRC[path] or fs.readFile(path), { environment = e, injectGlobals = false, debugName = path })
			if not ok then
				loaded[path] = nil
				error(`cannot compile {path}: {fn}`, 0)
			end
			local good, res = pcall(fn)
			if not good then
				loaded[path] = nil
				error(res, 0)
			end
			v = res
		end
		loaded[path] = { v = v }
		return v
	end
	w.env, w.require, w.workspace, w.players = env, load, workspaceI, plrs
	function w.boot()
		task.spawn(function() load("src/server/init.server.luau") end)
		w.run(0.1)
	end
	function w.close()
		local left = #closers
		for _, fn in closers do task.spawn(function() fn() left -= 1 end) end
		return w.runUntil(function() return left == 0 end, 30)
	end
	return w
end
return Mock
