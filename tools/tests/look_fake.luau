-- A strict little fake Roblox for tools/look_check.py. Not run on its own.
local MODULES = {}
local REAL_TYPEOF = typeof
local TYPES = setmetatable({}, { __mode = "k" })
local function typeof(x) return TYPES[x] or (type(x) == "table" and getmetatable(x) and getmetatable(x).__rt) or REAL_TYPEOF(x) end
local function near(a, b) return math.abs(a - b) < 1e-4 end
-- ── Vector3, Vector2, Color3, CFrame ──
local Vector3, V = {}, { __rt = "Vector3" }
function Vector3.new(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V) end
V.__index = function(s, k)
	if k == "Magnitude" then return math.sqrt(s.X ^ 2 + s.Y ^ 2 + s.Z ^ 2) end
	if k == "Unit" then return s / s.Magnitude end
	return V[k] or error("Vector3." .. tostring(k))
end
V.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
V.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function V.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V.Cross(a, b) return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V.Lerp(a, b, k) return a + (b - a) * k end
Vector3.zero, Vector3.one, Vector3.yAxis = Vector3.new(), Vector3.new(1, 1, 1), Vector3.new(0, 1, 0)
local Vector2 = { new = function(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, { __rt = "Vector2" }) end }
Vector2.zero = Vector2.new()
local Color3, C = {}, { __rt = "Color3" }
C.__index = C
function Color3.new(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C) end
function Color3.fromHex(s)
	local a, b, c = string.match(s, "^#?(%x%x)(%x%x)(%x%x)$")
	assert(a, "bad hex " .. tostring(s))
	return Color3.new(tonumber(a, 16) / 255, tonumber(b, 16) / 255, tonumber(c, 16) / 255)
end
function C.Lerp(a, b, k) return Color3.new(a.R + (b.R - a.R) * k, a.G + (b.G - a.G) * k, a.B + (b.B - a.B) * k) end
function C.ToHex(c) return string.format("%02x%02x%02x", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)) end
local CFrame, M = {}, { __rt = "CFrame" }
local function cf(p, x, y, z) return setmetatable({ Position = p, XVector = x, YVector = y, ZVector = z }, M) end
M.__index = function(s, k)
	if k == "LookVector" then return -s.ZVector end
	if k == "RightVector" then return s.XVector end
	if k == "UpVector" then return s.YVector end
	return M[k] or error("CFrame." .. tostring(k))
end
local I3 = { Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1) }
function CFrame.new(x, y, z)
	local p = if typeof(x) == "Vector3" then x else Vector3.new(x, y, z)
	return cf(p, I3[1], I3[2], I3[3])
end
CFrame.identity = CFrame.new()
function CFrame.fromMatrix(p, x, y, z) return cf(p, x, y, z or x:Cross(y)) end
function CFrame.fromAxisAngle(a, t)
	a = a.Unit
	local function r(v) return v * math.cos(t) + a:Cross(v) * math.sin(t) + a * (a:Dot(v) * (1 - math.cos(t))) end
	return cf(Vector3.zero, r(I3[1]), r(I3[2]), r(I3[3]))
end
function CFrame.Angles(x, y, z) return CFrame.fromAxisAngle(I3[1], x) * CFrame.fromAxisAngle(I3[2], y) * CFrame.fromAxisAngle(I3[3], z) end
CFrame.fromEulerAngles = CFrame.Angles
function CFrame.fromEulerAnglesYXZ(x, y, z) return CFrame.fromAxisAngle(I3[2], y) * CFrame.fromAxisAngle(I3[1], x) * CFrame.fromAxisAngle(I3[3], z) end
function CFrame.lookAt(a, b)
	local z = (a - b).Unit
	local x = Vector3.yAxis:Cross(z)
	x = if x.Magnitude < 1e-5 then I3[1] else x.Unit
	return cf(a, x, z:Cross(x), z)
end
function M.VectorToWorldSpace(s, v) return s.XVector * v.X + s.YVector * v.Y + s.ZVector * v.Z end
function M.VectorToObjectSpace(s, v) return Vector3.new(s.XVector:Dot(v), s.YVector:Dot(v), s.ZVector:Dot(v)) end
function M.PointToObjectSpace(s, v) return s:VectorToObjectSpace(v - s.Position) end
function M.Inverse(s) return cf(s:VectorToObjectSpace(-s.Position), Vector3.new(s.XVector.X, s.YVector.X, s.ZVector.X), Vector3.new(s.XVector.Y, s.YVector.Y, s.ZVector.Y), Vector3.new(s.XVector.Z, s.YVector.Z, s.ZVector.Z)) end
function M.Lerp(a, b, k) return if k < 0.5 then a else b end
function M.ToEulerAnglesYXZ() return 0, 0, 0 end
M.__mul = function(a, b)
	if typeof(b) == "Vector3" then return a.Position + a:VectorToWorldSpace(b) end
	return cf(a * b.Position, a:VectorToWorldSpace(b.XVector), a:VectorToWorldSpace(b.YVector), a:VectorToWorldSpace(b.ZVector))
end
M.__add = function(a, v) return cf(a.Position + v, a.XVector, a.YVector, a.ZVector) end
local function seqType(name)
	return { new = function(a, b)
		if type(a) == "table" and not TYPES[a] and not getmetatable(a) then
			assert(#a >= 2 and #a <= 20, name .. ": 2 to 20 keypoints, got " .. #a)
			assert(a[1].Time == 0 and a[#a].Time == 1, name .. ": must run from 0 to 1")
			for i = 2, #a do assert(a[i].Time >= a[i - 1].Time, name .. ": out of order") end
		else
			a = { { Time = 0, Value = a, Envelope = 0 }, { Time = 1, Value = b or a, Envelope = 0 } }
		end
		return setmetatable({ Keypoints = a }, { __rt = name })
	end }
end
local NumberSequence, ColorSequence = seqType("NumberSequence"), seqType("ColorSequence")
local NumberSequenceKeypoint = { new = function(t, v, e)
	assert(type(t) == "number" and type(v) == "number")
	return { Time = t, Value = v, Envelope = e or 0 }
end }
local ColorSequenceKeypoint = { new = function(t, c)
	assert(typeof(c) == "Color3")
	return { Time = t, Value = c }
end }
local NumberRange = { new = function(a, b)
	assert(type(a) == "number" and (b == nil or b >= a), "NumberRange")
	return setmetatable({ Min = a, Max = b or a }, { __rt = "NumberRange" })
end }
local RaycastParams = { new = function() return {} end }
local Random = { new = function() return { NextUnitVector = function() return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5 + 1e-3).Unit end } end }
local ENUM = { Material = "SmoothPlastic Wood WoodPlanks Brick Metal Foil CorrodedMetal Leather Fabric Glass Ground Neon ForceField Slate Concrete Sand", ParticleOrientation = "FacingCamera VelocityParallel", RaycastFilterType = "Exclude Include", RenderPriority = "Camera", MeshType = "Sphere", PartType = "Ball Block", BulkMoveMode = "FireCFrameChanged", AlphaMode = "Overlay Opaque Transparency", ImageCombineType = "Overwrite" }
local Enum = {}
for k, list in ENUM do
	Enum[k] = setmetatable({}, { __index = function(_, n) error(`Enum.{k}.{n}`) end })
	for n in string.gmatch(list, "%S+") do
		local item = setmetatable({ Name = n, Value = 200, kind = k }, { __rt = "EnumItem" })
		rawset(Enum[k], n, item)
	end
end
-- ── instances: class → property → type or {min, max} ──
local N, B, S = "number", "boolean", "string"
local U = { 0, 1 }
local PART = { Size = "Vector3", CFrame = "CFrame", Position = "Vector3", Color = "Color3", Transparency = { -1, 1 }, Material = "EnumItem", Anchored = B, CanCollide = B, CanQuery = B, CanTouch = B, CastShadow = B, Shape = "EnumItem", TextureID = S, Reflectance = U }
local PROPS = {
	Lighting = { ColorShift_Top = "Color3", ClockTime = { 0, 24 }, Brightness = { 0, 10 }, ExposureCompensation = { -5, 5 }, ShadowSoftness = U, EnvironmentDiffuseScale = U, EnvironmentSpecularScale = U, Ambient = "Color3", OutdoorAmbient = "Color3" },
	Atmosphere = { Density = U, Offset = U, Haze = { 0, 10 }, Glare = { 0, 10 }, Color = "Color3", Decay = "Color3" },
	ColorCorrectionEffect = { Saturation = { -1, 1 }, Contrast = { -1, 1 }, Brightness = { -1, 1 }, TintColor = "Color3", Enabled = B },
	BloomEffect = { Intensity = { 0, 10 }, Size = { 0, 56 }, Threshold = { 0, 4 }, Enabled = B },
	SunRaysEffect = { Intensity = U, Spread = U, Enabled = B },
	DepthOfFieldEffect = { FarIntensity = U, NearIntensity = U, InFocusRadius = { 0, 500 }, FocusDistance = { 0, 500 }, Enabled = B },
	Part = PART, WedgePart = PART, MeshPart = PART, Folder = {}, Model = {}, Camera = { CFrame = "CFrame" },
	Attachment = { CFrame = "CFrame", WorldCFrame = "CFrame", WorldPosition = "Vector3", Position = "Vector3" },
	SpecialMesh = { MeshType = "EnumItem" }, CylinderMesh = {},
	PointLight = { Color = "Color3", Range = { 0, 60 }, Brightness = { 0, 40 }, Enabled = B, Shadows = B },
	ParticleEmitter = { Enabled = B, Texture = S, Lifetime = "NumberRange", Size = "NumberSequence", Transparency = "NumberSequence", Speed = "NumberRange", SpreadAngle = "Vector2", Acceleration = "Vector3", Drag = N, Rotation = "NumberRange", RotSpeed = "NumberRange", LightEmission = U, LightInfluence = U, Brightness = N, ZOffset = N, Squash = "NumberSequence", Orientation = "EnumItem", Color = "ColorSequence", Rate = { 0, 1000 } },
	Beam = { Attachment0 = "Instance", Attachment1 = "Instance", Segments = N, FaceCamera = B, LightInfluence = U, LightEmission = U, Color = "ColorSequence", Brightness = N, Enabled = B, CurveSize0 = N, CurveSize1 = N, Width0 = { 0, 1000 }, Width1 = { 0, 1000 }, Transparency = "NumberSequence" },
	Trail = { Attachment0 = "Instance", Attachment1 = "Instance", FaceCamera = B, LightEmission = U, LightInfluence = U, Transparency = "NumberSequence", WidthScale = "NumberSequence", Enabled = B, Color = "ColorSequence", Lifetime = { 0.01, 20 }, Brightness = N, MinLength = N },
	SurfaceAppearance = { Color = "Color3", AlphaMode = "EnumItem" }, ModuleScript = {},
}
local ISA = { Part = "BasePart", WedgePart = "BasePart", MeshPart = "BasePart" }
local FAKE = { count = {}, warnings = {}, sets = 0 }
local OBJ = { __rt = "Instance" }
local methods = {}
local Instance = {}
function Instance.new(class)
	assert(PROPS[class], "Instance.new: unknown class " .. tostring(class))
	FAKE.count[class] = (FAKE.count[class] or 0) + 1
	return setmetatable({ _c = class, _k = {}, _p = {}, _a = {}, _n = class, _tags = {} }, OBJ)
end
OBJ.__index = function(s, k)
	if methods[k] then return methods[k] end
	if k == "ChildAdded" then return { Connect = function() return { Disconnect = function() end } end } end
	if k == "DescendantAdded" then return { Connect = function(_, f)
		rawset(s, "_added", f)
		return { Disconnect = function() end }
	end } end
	if k == "Name" then return rawget(s, "_n") end
	if k == "Parent" then return rawget(s, "_parent") end
	if k == "ClassName" then return rawget(s, "_c") end
	local def = PROPS[s._c][k]
	if def then
		local v = s._p[k]
		if v ~= nil then return v end
		if k == "Color" or k == "Ambient" then return Color3.new(1, 1, 1) end
		if k == "CFrame" or k == "WorldCFrame" then return CFrame.identity end
		if k == "Position" then return s.CFrame.Position end
		if k == "Size" then return Vector3.one end
		if k == "Material" then return Enum.Material.SmoothPlastic end
		return if type(def) == "table" or def == N then 0 elseif def == B then true elseif def == S then "" else error(`{s._c}.{k} read before it was set`)
	end
	for _, c in s._k do if c._n == k then return c end end
	error(`{s._c} has no "{k}"`)
end
OBJ.__newindex = function(s, k, v)
	FAKE.sets += 1
	if k == "Name" then rawset(s, "_n", v) return end
	if k == "Parent" then
		local old = rawget(s, "_parent")
		if old then table.remove(old._k, table.find(old._k, s)) end
		rawset(s, "_parent", v)
		if v then table.insert(v._k, s) end
		local up = v
		while up do
			if rawget(up, "_added") then rawget(up, "_added")(s) end
			up = rawget(up, "_parent")
		end
		return
	end
	local def = PROPS[s._c][k] or error(`{s._c}.{tostring(k)} does not exist`)
	if type(def) == "table" then
		assert(type(v) == "number" and v == v, `{s._c}.{k} = {tostring(v)}`)
		assert(v >= def[1] - 1e-6 and v <= def[2] + 1e-6, `{s._c}.{k} = {v} is outside {def[1]}..{def[2]}`)
	else
		assert(typeof(v) == def, `{s._c}.{k} wants {def}, got {typeof(v)}`)
	end
	s._p[k] = v
	for _, e in rawget(s, "_sig") or {} do if e[1] == k then e[2]() end end
end
function methods.FindFirstChild(s, n, deep)
	for _, c in s._k do
		if c._n == n then return c end
		local r = deep and c:FindFirstChild(n, true)
		if r then return r end
	end
	return nil
end
methods.WaitForChild = function(s, n) return s:FindFirstChild(n) or error("WaitForChild would hang: " .. n) end
function methods.FindFirstChildOfClass(s, n) for _, c in s._k do if c._c == n then return c end end return nil end
function methods.IsA(s, n) return s._c == n or ISA[s._c] == n or (n == "PVInstance" and (ISA[s._c] ~= nil or s._c == "Model")) end
function methods.GetAttribute(s, n) return s._a[n] end
function methods.SetAttribute(s, n, v) s._a[n] = v end
function methods.GetPivot(s) return s.CFrame end
function methods.GetTags() return {} end
function methods.GetChildren(s) return table.clone(s._k) end
function methods.GetDescendants(s)
	local o = {}
	local function walk(q) for _, c in q._k do table.insert(o, c) walk(c) end end
	walk(s)
	return o
end
function methods.Emit(s, n)
	assert(s._c == "ParticleEmitter" and n >= 0 and n == math.floor(n))
	FAKE.emitted = (FAKE.emitted or 0) + n
end
function methods.Clear() end
function methods.GetPropertyChangedSignal(s, k)
	assert(PROPS[s._c][k], `{s._c}.{k} does not exist`)
	if not rawget(s, "_sig") then rawset(s, "_sig", {}) end
	return { Connect = function(_, f)
		table.insert(s._sig, { k, f })
		return { Disconnect = function() end }
	end }
end
function methods.Destroy(s)
	s.Parent = nil
	rawset(s, "_dead", true)
	for _, c in table.clone(s._k) do c:Destroy() end
end
function methods.Clone(s)
	local o = Instance.new(s._c)
	rawset(o, "_n", s._n)
	for k, v in s._p do o._p[k] = v end
	for k, v in s._a do o._a[k] = v end
	for _, c in s._k do c:Clone().Parent = o end
	return o
end
-- ── time ──
local clock, seq, queue = 0, 0, {}
local os = { clock = function() return clock end }
local task = {}
local function at(t, th, ...)
	seq += 1
	table.insert(queue, { t = t, s = seq, th = th, a = table.pack(...) })
end
local function resume(th, ...)
	local ok, err = coroutine.resume(th, ...)
	if not ok then error(debug.traceback(th, tostring(err)), 0) end
end
function task.spawn(f, ...) resume(type(f) == "thread" and f or coroutine.create(f), ...) end
function task.delay(t, f, ...) at(clock + math.max(t, 1 / 60), coroutine.create(f), ...) end
function task.defer(f, ...) task.delay(0, f, ...) end
function task.wait(t)
	at(clock + math.max(t or 0, 1 / 60), coroutine.running())
	coroutine.yield()
	return t or 0
end
local steps, sims = {}, {}
local RunServiceF = { BindToRenderStep = function(_, n, pr, f)
	table.insert(steps, { n, pr, f })
	table.sort(steps, function(a, b) return a[2] < b[2] end)
end, IsServer = function() return false end }
local function signal() return { Connect = function(_, f) table.insert(sims, f) return { Disconnect = function() end } end } end
RunServiceF.PreSimulation, RunServiceF.PostSimulation, RunServiceF.Heartbeat, RunServiceF.RenderStepped = signal(), signal(), signal(), signal()
function FAKE.run(seconds, dt)
	local stop = clock + seconds
	dt = dt or 1 / 60
	while clock < stop do
		clock += dt
		table.sort(queue, function(a, b) return a.t < b.t or (a.t == b.t and a.s < b.s) end)
		while queue[1] and queue[1].t <= clock do
			local e = table.remove(queue, 1)
			resume(e.th, table.unpack(e.a, 1, e.a.n))
		end
		for _, f in sims do f(dt) end
		for _, s in steps do s[3](dt) end
	end
end
function FAKE.clock() return clock end
-- ── the world ──
local workspace = Instance.new("Model")
workspace.Name = "Workspace"
local camera = Instance.new("Camera")
camera.CFrame = CFrame.new(0, 5, -20)
local WS = setmetatable({}, { __rt = "Instance", __index = function(_, k)
	if k == "CurrentCamera" then return camera end
	if k == "BulkMoveTo" then return function(_, p, c, m)
		assert(#p == #c, "BulkMoveTo: lists differ")
		for i, q in p do q.CFrame = c[i] end
	end end
	if k == "Raycast" then return function(_, o) return { Position = Vector3.new(o.X, 0, o.Z) } end end
	return workspace[k]
end, __newindex = function(_, k, v) workspace[k] = v end })
local ws = WS
local realParent = OBJ.__newindex
OBJ.__newindex = function(s, k, v) realParent(s, k, if k == "Parent" and v == ws then workspace else v) end
local Lighting = Instance.new("Folder")
rawset(Lighting, "_c", "Lighting")
local Shared, Client, RSF = Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder")
Shared.Name, Client.Name = "Shared", "Client"
Shared.Parent = RSF
local assetBudget = { left = math.huge }
FAKE.budget = assetBudget
local Content = { fromObject = function(o) return setmetatable({ Object = o }, { __rt = "Content" }) end }
local AssetServiceF = {
	CreateEditableImage = function(_, o)
		local w, h = o.Size.X, o.Size.Y
		assert(w >= 1 and h >= 1 and w <= 1024 and h <= 1024 and w == math.floor(w), "EditableImage size")
		if assetBudget.left < w * h * 4 then return nil end
		assetBudget.left -= w * h * 4
		return setmetatable({ Size = o.Size, WritePixelsBuffer = function(s, p, size, b)
			assert(typeof(p) == "Vector2" and size.X * size.Y * 4 == buffer.len(b), "WritePixelsBuffer: buffer is the wrong length")
			s.data = b
		end, Destroy = function() assetBudget.left += w * h * 4 end }, { __rt = "EditableImage" })
	end,
	CreateSurfaceAppearanceAsync = function(_, c)
		task.wait(0.05)
		for k, v in c do
			assert(k == "ColorMap" or k == "NormalMap" or k == "RoughnessMap" or k == "MetalnessMap", "unknown map " .. k)
			assert(typeof(v) == "Content" and v.Object.data, "map " .. k .. " is not a filled EditableImage")
		end
		return Instance.new("SurfaceAppearance")
	end,
}
FAKE.touch, FAKE.sofa = false, false
local services = { Lighting = Lighting, ReplicatedStorage = RSF, RunService = RunServiceF, AssetService = AssetServiceF, UserInputService = setmetatable({}, { __index = function(_, k) return k == "TouchEnabled" and FAKE.touch end }), GuiService = { IsTenFootInterface = function() return FAKE.sofa end }, Players = { LocalPlayer = {} } }
local game = { GetService = function(_, n) return services[n] or error("no service " .. n) end }
TYPES[game] = "Instance"
methods.IsDescendantOf = function(s) return not rawget(s, "_dead") and rawget(s, "_parent") ~= nil end
local function warn(...)
	local t = {}
	for _, v in { ... } do table.insert(t, tostring(v)) end
	table.insert(FAKE.warnings, table.concat(t, " "))
end
-- ── modules ──
local loaded, stubs = {}, {}
local function proxy(path) return setmetatable({ _path = path }, { __index = function(t, k)
	if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return proxy(path .. "." .. n) end end
	if k == "GetAttribute" then return function() return nil end end
	if k == "Parent" then return proxy((string.gsub(path, "%.[^.]+$", ""))) end
	return proxy(path .. "." .. k)
end }) end
local loadModule
local function requireFrom(path)
	return function(x)
		if type(x) == "table" then return loadModule(rawget(x, "_path")) end
		local dir = string.match(x, "^@self/(.+)$")
		if dir then return loadModule(path .. "." .. dir) end
		return loadModule(string.gsub(path, "[^.]+$", "") .. string.match(x, "^%./(.+)$"))
	end
end
function loadModule(path)
	if stubs[path] then return stubs[path] end
	if loaded[path] == nil then loaded[path] = (MODULES[path] or error("no module " .. path))(proxy(path), requireFrom(path), game, ws, task, warn, RunServiceF) end
	return loaded[path]
end
rawset(RSF, "WaitForChild", function(_, n) return proxy(n) end)
rawset(Shared, "_path", "Shared")
local netHandlers = {}
stubs["Shared.Net"] = { on = function(n, f) netHandlers[n] = f end }
