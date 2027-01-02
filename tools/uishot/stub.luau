--!nocheck
-- A pretend Roblox client in Lune: Instances with validated properties, signals, a virtual clock, tweens, layout. Runs the REAL src/client/UI code
-- headless, for screenshots (shot.luau) and for behaviour tests (tools/tests/ui_*.luau). Owner: panels.
-- local W = require("../uishot/stub").new({w=1920,h=1080}); W.require("src/client/UI/init.luau"); W.step(0.5); W.dump()
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local db = R.getReflectionDatabase()
-- Lune's file calls yield, which breaks inside our own coroutines: read all sources up front
local files, dirs = {}, {}
local function slurp(d)
	dirs[d] = {}
	for _, n in fs.readDir(d) do
		local p = d .. "/" .. n
		if fs.isDir(p) then
			table.insert(dirs[d], n)
			slurp(p)
		elseif string.find(n, "%.luau$") then
			table.insert(dirs[d], n)
			files[p] = fs.readFile(p)
		end
	end
end
slurp("src/shared")
slurp("src/client")
slurp("src/first")
local serde = require("@lune/serde")
local Stub = {}
local NOKEY = { Name = "Unknown" } -- Lune's KeyCode has no Unknown
Stub.images = {}
if fs.isDir("assets/images") then for _, n in fs.readDir("assets/images") do if string.find(n, "%.png$") then table.insert(Stub.images, (string.gsub(n, "%.png$", ""))) end end end
local function signal(world)
	local s = { _l = {}, _w = {} }
	function s:Connect(fn)
		local k = { Connected = true }
		k.Disconnect = function()
			k.Connected = false
			s._l[k] = nil
		end
		s._l[k] = fn
		k.fn = fn
		return k
	end
	function s:Once(fn)
		local k
		k = s:Connect(function(...)
			k.Disconnect()
			fn(...)
		end)
		return k
	end
	function s:Wait()
		table.insert(s._w, coroutine.running())
		return coroutine.yield()
	end
	function s:Fire(...)
		local l = {}
		for k, fn in s._l do table.insert(l, { k, fn }) end
		for _, e in l do if e[1].Connected then world.spawn(e[2], ...) end end
		local w = s._w
		s._w = {}
		for _, t in w do world.resume(t, ...) end
	end
	return s
end
local classInfo = {}
local function info(class)
	if classInfo[class] then return classInfo[class] end
	local c = db:GetClass(class)
	if not c then error("stub: unknown class " .. tostring(class), 0) end
	local props, defaults, chain, bases = {}, {}, {}, {}
	local k = c
	while k do
		table.insert(chain, 1, k)
		bases[k.Name] = true
		k = k.Superclass and db:GetClass(k.Superclass) or nil
	end
	for _, b in chain do for n, p in b.Properties do props[n] = p end end
	for n, v in c.DefaultProperties do defaults[n] = v end
	local r = { props = props, defaults = defaults, bases = bases }
	classInfo[class] = r
	return r
end
local readonly = { AbsoluteSize = true, AbsolutePosition = true, AbsoluteRotation = true, TextFits = true, TextBounds = true, ContentText = true, AbsoluteCanvasSize = true }
local lateral = { "Activated", "MouseEnter", "MouseLeave", "SelectionGained", "SelectionLost", "InputBegan", "InputEnded", "InputChanged", "MouseButton1Down", "MouseButton1Up", "MouseMoved", "Destroying", "ChildAdded", "ChildRemoved", "FocusLost", "Focused", "AncestryChanged", "Triggered", "OnClientEvent", "Changed" }
local events = {}
for _, e in lateral do events[e] = true end
function Stub.new(opts)
	local W = { w = opts.w or 1920, h = opts.h or 1080, now = 100, errors = {}, sounds = {}, sent = {}, instances = 0 }
	-- measured on Jamie's own phone (shots/ref/jamie_at_cart_2jan.jpg, 2 Jan): 852 x 393 points, 59 lost to the notch on each side, 58 under Roblox's bar. A tablet has the bar alone
	W.inset = opts.inset
	if opts.inset == nil and opts.device == "touch" and require("@lune/process").env.SHOT_INSET ~= "0" then W.inset = if W.h < 560 and W.w / W.h > 1.9 then { top = 58, left = 59, right = 59, bottom = 0 } else { top = 58, left = 0, right = 0, bottom = 0 } end
	W.inset = W.inset or nil
	-- threads -------------------------------------------------------------------------------------------------
	local queue = {}
	function W.resume(t, ...)
		if coroutine.status(t) ~= "suspended" then return end
		local ok, err = coroutine.resume(t, ...)
		if not ok then
			local msg = tostring(err) .. "\n" .. debug.traceback(t)
			table.insert(W.errors, msg)
			print("[ERROR] " .. msg)
		end
	end
	function W.spawn(fn, ...)
		local t = if type(fn) == "thread" then fn else coroutine.create(fn)
		W.resume(t, ...)
		return t
	end
	local function later(sec, t, ...)
		table.insert(queue, { at = W.now + math.max(sec, 0), t = t, a = { ... }, t0 = W.now })
		return t
	end
	local dead = setmetatable({}, { __mode = "k" })
	local task = {
		spawn = W.spawn, defer = function(fn, ...) return later(0, type(fn) == "thread" and fn or coroutine.create(fn), ...) end,
		delay = function(s, fn, ...) return later(s, type(fn) == "thread" and fn or coroutine.create(fn), ...) end,
		wait = function(s)
			later(s or 0, coroutine.running(), "\0dt")
			return coroutine.yield()
		end,
		cancel = function(t) dead[t] = true end,
	}
	-- instances -----------------------------------------------------------------------------------------------
	local dirty = true
	local meta = {}
	local methods = {}
	local function isInst(x) return type(x) == "table" and rawget(x, "_c") ~= nil end
	W.isInst = isInst
	local function raw(i, k)
		local v = i._p[k]
		if v == nil then v = i._i.defaults[k] end
		return v
	end
	W.raw, W.methods, W.events = raw, methods, events
	local function ev(i, name)
		local s = i._e[name]
		if not s then
			s = signal(W)
			i._e[name] = s
		end
		return s
	end
	W.ev = ev
	local layout
	meta.__index = function(i, k)
		if k == "Parent" then return rawget(i, "_parent") end
		if string.byte(k) == 95 then return nil end
		if k == "ClassName" then return i._c end
		if methods[k] then return methods[k] end
		if W.get and W.get[k] then
			local v = W.get[k](i)
			if v ~= nil then return v end
		end
		if readonly[k] then
			if k == "ContentText" then return (string.gsub(raw(i, "Text") or "", "<[^>]->", "")) end
			if dirty then layout() end
			if k == "AbsoluteSize" then return i._as or R.Vector2.new(0, 0) end
			if k == "AbsolutePosition" then return i._ap or R.Vector2.new(0, 0) end
			if k == "AbsoluteRotation" then return i._ar or 0 end
			if k == "TextBounds" then return i._as or R.Vector2.new(0, 0) end
			return true
		end
		if events[k] then return ev(i, k) end
		if i._i.props[k] then
			local v = raw(i, k)
			if v == nil and i._i.props[k].Datatype == "Bool" then return false end
			return v
		end
		for _, c in i._ch do if raw(c, "Name") == k or c._name == k then return c end end
		error(`{k} is not a valid member of {i._c}`, 2)
	end
	local checked = {}
	meta.__newindex = function(i, k, v)
		if k == "Parent" then return methods.setParent(i, v) end
		if W.set and W.set[k] and W.set[k](i, v) then return end
		local p = i._i.props[k]
		if not p then error(`{k} is not a valid property of {i._c}`, 2) end
		if readonly[k] then error(k .. " is read only", 2) end
		local tv = R and typeof(v) or type(v)
		local key = i._c .. k .. tv
		if checked[key] == nil and v ~= nil and not isInst(v) then
			local ok, err = true, nil
			if type(v) == "table" then ok, err = false, "table given" else
				local real = pcall(R.Instance.new, i._c) and R.Instance.new(i._c)
				if real then ok, err = pcall(function() real[k] = v end) end
			end
			if not ok and not string.find(tostring(p.Datatype), "Content") then error(`{i._c}.{k} = {tostring(v)} ({tv}): {err}`, 2) end
			checked[key] = true
		end
		if type(v) == "number" and v ~= v then error(`{i._c}.{k} = NaN`, 2) end
		local old = raw(i, k)
		i._p[k] = v
		if W.tally then -- who writes what, and does it change anything (home_boot WRITES=1)
			local q, top = i, i
			while q and q._c do top = q q = raw(q, "Parent") if q and q._c == "PlayerGui" then break end end
			local key = (if top._c == "ScreenGui" then tostring(raw(top, "Name")) else "world") .. " " .. debug.info(2, "s"):match("([%w_/]+)[%.%w\"%]]*$") .. ":" .. debug.info(2, "l") .. " " .. k
			local e = W.tally[key] or { 0, 0 }
			W.tally[key] = e
			e[if old ~= v then 1 else 2] += 1
		end
		if old ~= v then
			dirty = true
			if i._pc and i._pc[k] then i._pc[k]:Fire() end
			if k == "SelectedObject" then
				if old and not old._dead then ev(old, "SelectionLost"):Fire() end
				if v then ev(v, "SelectionGained"):Fire() end
			end
		end
	end
	meta.__tostring = function(i) return raw(i, "Name") or i._c end
	function W.inst(class)
		local inf = info(class)
		W.instances += 1
		local i = setmetatable({ _c = class, _i = inf, _p = { Name = class }, _ch = {}, _e = {}, _at = {}, _id = W.instances, _name = class }, meta)
		return i
	end
	function methods.setParent(i, p)
		if i._dead and p then error("The Parent property of " .. i._c .. " is locked (destroyed)", 3) end
		local old = i._parent
		if old == p then return end
		if old then
			local at = table.find(old._ch, i)
			if at then table.remove(old._ch, at) end
			if old._e.ChildRemoved then old._e.ChildRemoved:Fire(i) end
		end
		rawset(i, "_parent", p)
		if p then
			table.insert(p._ch, i)
			if p._e.ChildAdded then p._e.ChildAdded:Fire(i) end
		end
		dirty = true
	end
	function methods:IsA(c) return self._i.bases[c] == true end
	function methods:GetChildren() return table.clone(self._ch) end
	function methods:GetDescendants()
		local r = {}
		local function walk(n) for _, c in n._ch do
			table.insert(r, c)
			walk(c)
		end end
		walk(self)
		return r
	end
	function methods:FindFirstChild(n, deep)
		for _, c in self._ch do if raw(c, "Name") == n then return c end end
		if deep then for _, c in self:GetDescendants() do if raw(c, "Name") == n then return c end end end
		return nil
	end
	function methods:FindFirstChildOfClass(n)
		for _, c in self._ch do if c._c == n then return c end end
		return nil
	end
	function methods:FindFirstChildWhichIsA(n, deep)
		for _, c in self._ch do
			if c:IsA(n) then return c end
			local q = deep and c:FindFirstChildWhichIsA(n, true)
			if q then return q end
		end
		return nil
	end
	function methods:FindFirstAncestorOfClass(n)
		local p = self._parent
		while p and p._c ~= n do p = p._parent end
		return p
	end
	function methods:WaitForChild(n) return self:FindFirstChild(n) or error("WaitForChild would hang: " .. n, 2) end
	function methods:IsDescendantOf(a)
		local p = self._parent
		while p do
			if p == a then return true end
			p = p._parent
		end
		return false
	end
	function methods:IsAncestorOf(a) return a:IsDescendantOf(self) end
	function methods:Destroy()
		if self._dead then return end
		if self._e.Destroying then self._e.Destroying:Fire() end
		for _, c in table.clone(self._ch) do c:Destroy() end
		methods.setParent(self, nil)
		rawset(self, "_dead", true)
		for _, s in self._e do s._l = {} end
		if W.gui and W.gui._p.SelectedObject == self then W.gui.SelectedObject = nil end
	end
	function methods:ClearAllChildren() for _, c in table.clone(self._ch) do c:Destroy() end end
	function methods:Clone()
		local n = W.inst(self._c)
		for k, v in self._p do n._p[k] = v end
		for k, v in self._at do n._at[k] = v end
		for _, c in self._ch do c:Clone().Parent = n end
		return n
	end
	function methods:GetAttribute(k) return self._at[k] end
	function methods:GetAttributes() return self._at end
	function methods:SetAttribute(k, v)
		self._at[k] = v
		if self._ac and self._ac[k] then self._ac[k]:Fire() end
	end
	function methods:GetPropertyChangedSignal(k)
		if not self._i.props[k] then error("no property " .. k, 2) end
		rawset(self, "_pc", self._pc or {})
		self._pc[k] = self._pc[k] or signal(W)
		return self._pc[k]
	end
	function methods:GetAttributeChangedSignal(k)
		rawset(self, "_ac", self._ac or {})
		self._ac[k] = self._ac[k] or signal(W)
		return self._ac[k]
	end
	function methods:CaptureFocus() end
	function methods:ReleaseFocus() end
	function methods:PivotTo() end
	-- layout --------------------------------------------------------------------------------------------------
	local V2 = R.Vector2
	local function kid(i, c) for _, x in i._ch do if x._c == c then return x end end return nil end
	local function lines(txt, size, w)
		local per = math.max(1, math.floor(w / (size * 0.5)))
		local n = 0
		for l in string.gmatch(txt .. "\n", "(.-)\n") do n += math.max(1, math.ceil(#l / per)) end
		return n
	end
	local isGui = {}
	local function gui(c)
		if isGui[c] == nil then isGui[c] = info(c).bases.GuiObject == true end
		return isGui[c]
	end
	local function place(i, px, py, pw, ph, scale, fixed)
		-- fixed = {x,y} from a layout; sizes are screen pixels
		local own = scale
		for _, x in i._ch do if x._c == "UIScale" then own *= raw(x, "Scale") end end
		local s, p, a = raw(i, "Size"), raw(i, "Position"), raw(i, "AnchorPoint")
		local w, h = s.X.Scale * pw * own / scale + s.X.Offset * own, s.Y.Scale * ph * own / scale + s.Y.Offset * own
		local ar, sc = kid(i, "UIAspectRatioConstraint"), kid(i, "UISizeConstraint")
		if ar then
			local r = raw(ar, "AspectRatio")
			if w / r <= h then h = w / r else w = h * r end
		end
		if sc then
			local mx, mn = raw(sc, "MaxSize"), raw(sc, "MinSize")
			w, h = math.clamp(w, mn.X * own, math.max(mn.X * own, mx.X * own)), math.clamp(h, mn.Y * own, math.max(mn.Y * own, mx.Y * own))
		end
		local auto = raw(i, "AutomaticSize")
		if auto and auto.Name == "Y" and i._i.props.Text then h = math.max(h, lines(i.ContentText, raw(i, "TextSize"), w / own) * raw(i, "TextSize") * 1.25 * own) end
		local x, y
		if fixed then x, y = fixed[1], fixed[2] else
			x, y = px + p.X.Scale * pw + p.X.Offset * scale - a.X * w, py + p.Y.Scale * ph + p.Y.Offset * scale - a.Y * h
		end
		rawset(i, "_x", x)
		rawset(i, "_y", y)
		rawset(i, "_w", w)
		rawset(i, "_h", h)
		rawset(i, "_s", own)
		rawset(i, "_as", V2.new(w, h))
		rawset(i, "_ap", V2.new(x, y))
		local pad = kid(i, "UIPadding")
		local ix, iy, iw, ih = x, y, w, h
		if pad then
			local l, r, t, b = raw(pad, "PaddingLeft"), raw(pad, "PaddingRight"), raw(pad, "PaddingTop"), raw(pad, "PaddingBottom")
			ix += l.Offset * own + l.Scale * w
			iy += t.Offset * own + t.Scale * h
			iw -= (l.Offset + r.Offset) * own + (l.Scale + r.Scale) * w
			ih -= (t.Offset + b.Offset) * own + (t.Scale + b.Scale) * h
		end
		if i._c == "ScrollingFrame" then iy -= raw(i, "CanvasPosition").Y * own end
		local ll, gl = kid(i, "UIListLayout"), kid(i, "UIGridLayout")
		local list = {}
		for n, c in i._ch do if gui(c._c) then table.insert(list, { c, n }) end end
		if ll or gl then
			table.sort(list, function(q, r)
				local a1, b1 = raw(q[1], "LayoutOrder"), raw(r[1], "LayoutOrder")
				return if a1 == b1 then q[2] < r[2] else a1 < b1
			end)
		end
		local maxy = 0
		if ll then
			local vert = (raw(ll, "FillDirection") == nil or raw(ll, "FillDirection").Name == "Vertical")
			local gap = raw(ll, "Padding").Offset * own
			local total, n = 0, 0
			for _, e in list do if raw(e[1], "Visible") then
				place(e[1], ix, iy, iw, ih, own, { 0, 0 })
				total += (vert and e[1]._h or e[1]._w)
				n += 1
			end end
			total += gap * math.max(0, n - 1)
			local ha, va = (raw(ll, "HorizontalAlignment") or { Name = "Left" }).Name, (raw(ll, "VerticalAlignment") or { Name = "Top" }).Name
			local cur = if vert then iy + (va == "Center" and (ih - total) / 2 or va == "Bottom" and ih - total or 0) else ix + (ha == "Center" and (iw - total) / 2 or ha == "Right" and iw - total or 0)
			for _, e in list do if raw(e[1], "Visible") then
				local c = e[1]
				local cx = if vert then ix + (ha == "Center" and (iw - c._w) / 2 or ha == "Right" and iw - c._w or 0) else cur
				local cy = if vert then cur else iy + (va == "Center" and (ih - c._h) / 2 or va == "Bottom" and ih - c._h or 0)
				place(c, ix, iy, iw, ih, own, { cx, cy })
				cur += (vert and c._h or c._w) + gap
				maxy = math.max(maxy, c._y + c._h - iy)
			end end
		elseif gl then
			local cs, cp = raw(gl, "CellSize"), raw(gl, "CellPadding")
			local cw, ch = cs.X.Offset * own + cs.X.Scale * iw, cs.Y.Offset * own + cs.Y.Scale * ih
			local gx, gy = cp.X.Offset * own, cp.Y.Offset * own
			local cols = math.max(1, math.floor((iw + gx) / (cw + gx)))
			local n = 0
			for _, e in list do if raw(e[1], "Visible") then
				local c = e[1]
				c._p.Size = R.UDim2.fromOffset(cw / own, ch / own)
				place(c, ix, iy, iw, ih, own, { ix + (n % cols) * (cw + gx), iy + math.floor(n / cols) * (ch + gy) })
				n += 1
				maxy = math.max(maxy, c._y + c._h - iy)
			end end
		else
			for _, e in list do
				place(e[1], ix, iy, iw, ih, own)
				maxy = math.max(maxy, e[1]._y + e[1]._h - iy)
			end
		end
		rawset(i, "_content", maxy)
		if auto and auto.Name == "Y" and not i._i.props.Text and maxy + (iy - y) > h then
			rawset(i, "_h", maxy + (iy - y) + (pad and raw(pad, "PaddingBottom").Offset * own or 0))
			rawset(i, "_as", V2.new(w, i._h))
		end
	end
	layout = function()
		dirty = false
		for _, g in W.playerGui._ch do
			if g._c == "ScreenGui" then
				-- a real phone has a notch on both sides, a line to swipe at the bottom and Roblox's own buttons over the top left (W.inset). 0,0 is under Roblox's bar, as in the engine
				local q, x, y, w, h = W.inset, 0, 0, W.w, W.h
				if q then
					local ins = tostring(raw(g, "ScreenInsets"))
					y = -q.top
					if not (raw(g, "IgnoreGuiInset") == true or string.find(ins, "None")) then
						x, w = q.left, W.w - q.left - q.right
						h = W.h - q.bottom
						if not string.find(ins, "Device") then y, h = 0, h - q.top end
					end
				end
				rawset(g, "_as", V2.new(w, h))
				rawset(g, "_ap", V2.new(x, y))
				rawset(g, "_s", 1)
				for _, c in g._ch do if gui(c._c) then place(c, x, y, w, h, 1) end end
			end
		end
	end
	W.layout = layout
	-- services ------------------------------------------------------------------------------------------------
	local rs = { Heartbeat = signal(W), RenderStepped = signal(W), Stepped = signal(W), PreRender = signal(W), binds = {} }
	function rs:IsServer() return false end
	function rs:IsClient() return true end
	function rs:IsStudio() return true end
	function rs:BindToRenderStep(n, _, fn) rs.binds[n] = fn end
	function rs:UnbindFromRenderStep(n) rs.binds[n] = nil end
	local tweens = {}
	local ease = {
		Linear = function(t) return t end, Quad = function(t) return t * t end, Cubic = function(t) return t ^ 3 end, Quart = function(t) return t ^ 4 end, Quint = function(t) return t ^ 5 end, Sine = function(t) return 1 - math.cos(t * math.pi / 2) end,
		Exponential = function(t) return if t <= 0 then 0 else 2 ^ (10 * t - 10) end, Circular = function(t) return 1 - math.sqrt(1 - t * t) end, Back = function(t) return 2.70158 * t ^ 3 - 1.70158 * t * t end,
		Elastic = function(t) return if t <= 0 then 0 elseif t >= 1 then 1 else -2 ^ (10 * t - 10) * math.sin((t * 10 - 10.75) * 2 * math.pi / 3) end,
		Bounce = function(t)
			t = 1 - t
			local r = if t < 1 / 2.75 then 7.5625 * t * t elseif t < 2 / 2.75 then 7.5625 * (t - 1.5 / 2.75) ^ 2 + 0.75 elseif t < 2.5 / 2.75 then 7.5625 * (t - 2.25 / 2.75) ^ 2 + 0.9375 else 7.5625 * (t - 2.625 / 2.75) ^ 2 + 0.984375
			return 1 - r
		end,
	}
	local function curve(st, dir, t)
		local f = ease[st]
		if dir == "In" then return f(t) elseif dir == "Out" then return 1 - f(1 - t) end
		return if t < 0.5 then f(t * 2) / 2 else 1 - f(2 - t * 2) / 2
	end
	local function mix(a, b, t)
		if type(a) == "number" then return a + (b - a) * t end
		return a:Lerp(b, t)
	end
	local ts = {}
	function ts:Create(i, inf, goal)
		for k in goal do if not i._i.props[k] then error("tween: no property " .. k .. " on " .. i._c, 2) end end
		local tw = { i = i, inf = inf, goal = goal, Completed = signal(W), PlaybackState = "Begin" }
		function tw:Play()
			for _, o in tweens do if o ~= tw and o.i == i then for k in goal do o.goal[k] = nil end end end
			tw.t0 = W.now + inf.DelayTime
			tw.from = nil
			tw.goal = table.clone(goal)
			if not table.find(tweens, tw) then table.insert(tweens, tw) end
		end
		function tw:Cancel()
			local at = table.find(tweens, tw)
			if at then table.remove(tweens, at) end
		end
		tw.Pause = tw.Cancel
		tw.Destroy = tw.Cancel
		return tw
	end
	local uis = { InputBegan = signal(W), InputChanged = signal(W), InputEnded = signal(W), LastInputTypeChanged = signal(W), TouchTap = signal(W), JumpRequest = signal(W), GamepadConnected = signal(W), GamepadDisconnected = signal(W), TouchEnabled = opts.touch == true, GamepadEnabled = opts.device ~= "touch", KeyboardEnabled = true, MouseEnabled = true, MouseBehavior = R.Enum.MouseBehavior.Default, MouseIconEnabled = true }
	W.uis = uis
	W.stick = { x = 0, y = 0 }
	W.mouse = V2.new(0, 0)
	W.keys = {}
	uis.last = if opts.device == "touch" then R.Enum.UserInputType.Touch elseif opts.device == "gamepad" then R.Enum.UserInputType.Gamepad1 else R.Enum.UserInputType.Keyboard
	function uis:GetLastInputType() return uis.last end
	function uis:GetMouseLocation() return W.mouse end
	function uis:IsKeyDown(k) return W.keys[k.Name] == true end
	function uis:IsMouseButtonPressed() return W.mouseDown == true end
	function uis:GetGamepadState() return { { KeyCode = R.Enum.KeyCode.Thumbstick1, Position = R.Vector3.new(W.stick.x, W.stick.y, 0) }, { KeyCode = R.Enum.KeyCode.ButtonR2, Position = R.Vector3.new(0, 0, W.trigger or 0) } } end
	function uis:GetConnectedGamepads() return { R.Enum.UserInputType.Gamepad1 } end
	function uis:GetFocusedTextBox() return nil end
	function uis:IsGamepadButtonDown(_, k) return W.keys[k.Name] == true end
	local remotes = {}
	W.gui = W.inst("GuiService")
	local gsProxy = W.gui
	if W.inset then W.gui._p.TopbarInset = R.Rect.new(W.inset.left + 206, 0, W.w - W.inset.right, W.inset.top) end
	W.gui._p.PreferredTextSize = R.Enum.PreferredTextSize.Medium
	local modCache = {}
	local env
	local modMeta = {}
	local function modRef(path) return setmetatable({ _mod = path, Name = string.match(path, "([^/]+)$") }, modMeta) end
	modMeta.__index = function(m, k)
		if k == "Parent" then return modRef((string.gsub(m._mod, "/[^/]+$", ""))) end
		if k == "FindFirstChild" then return function(_, n)
			local p = m._mod .. "/" .. n
			if W.mods[p] or files[p .. ".luau"] or dirs[p] then return modRef(p) end
			return nil
		end end
		if k == "WaitForChild" then return function(_, n) return modRef(m._mod .. "/" .. n) end end
		if k == "IsA" then return function(_, c) return c == "ModuleScript" end end
		if k == "GetChildren" then return function()
			local r = {}
			for _, n in dirs[m._mod] or {} do table.insert(r, modRef(m._mod .. "/" .. (string.gsub(n, "%.luau$", "")))) end
			return r
		end end
		return modRef(m._mod .. "/" .. k)
	end
	W.mods = {} -- [path without extension] = replacement table
	function W.require(path)
		path = string.gsub(path, "%.luau$", "")
		if W.mods[path] then return W.mods[path] end
		if modCache[path] ~= nil then return modCache[path] end
		local file, dir, sc = path .. ".luau", string.match(path, "^(.*)/[^/]+$"), path
		if not files[file] then file, dir = path .. "/init.luau", path end
		if not files[file] then error("stub: no module " .. path, 0) end
		if string.find(path, "/init$") then sc, dir = string.gsub(path, "/init$", ""), string.gsub(path, "/init$", "") end
		local e = table.clone(env) -- Lune copies the environment, metatables do not survive
		e.script = modRef(sc)
		e.require = function(s)
			if type(s) == "table" and s._mod then return W.require(s._mod) end
			local p = dir
			if string.sub(s, 1, 5) == "@self" then s = "." .. string.sub(s, 6) elseif string.find(file, "/init.luau$") then p = string.match(dir, "^(.*)/[^/]+$") end
			for seg in string.gmatch(s, "[^/]+") do
				if seg == ".." then p = string.match(p, "^(.*)/[^/]+$") elseif seg ~= "." then p ..= "/" .. seg end
			end
			return W.require(p)
		end
		local fn = luau.load(files[file], { debugName = file, environment = e })
		local ok, res = pcall(fn)
		if not ok then error(res, 0) end
		modCache[path] = res
		return res
	end
	W.playerGui = W.inst("PlayerGui")
	local lp = { Name = opts.name or "Jo", DisplayName = opts.name or "Jo", UserId = opts.uid or 1, PlayerGui = W.playerGui, WaitForChild = function(_, n) return W.playerGui end, FindFirstChild = function() return W.playerGui end, Character = nil, CharacterAdded = signal(W), GetAttribute = function() return nil end, SetAttribute = function() end, GetAttributeChangedSignal = function() return signal(W) end }
	W.player = lp
	local services = {
		RunService = rs, TweenService = ts, UserInputService = uis, GuiService = gsProxy,
		ReplicatedStorage = setmetatable({}, { __index = function(_, k)
			if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return modRef("src/shared") end end
			return modRef("src/shared")
		end }),
		Players = { LocalPlayer = lp, PlayerAdded = signal(W), PlayerRemoving = signal(W), GetPlayers = function() return { lp } end, GetPlayerByUserId = function() return nil end },
		HttpService = { JSONDecode = function(_, s) return serde.decode("json", s) end, JSONEncode = function(_, t) return serde.encode("json", t) end },
		HapticService = { SetMotor = function() end, IsVibrationSupported = function() return false end, IsMotorSupported = function() return false end },
		ContextActionService = { BindAction = function() end, BindActionAtPriority = function() end, UnbindAction = function() end },
		TextService = {}, Debris = { AddItem = function(_, i, t) task.delay(t, function() i:Destroy() end) end }, CollectionService = { GetTagged = function() return {} end, GetInstanceAddedSignal = function() return signal(W) end, GetInstanceRemovedSignal = function() return signal(W) end },
		StarterGui = { SetCore = function() end, SetCoreGuiEnabled = function() end }, SoundService = {}, MarketplaceService = {}, Lighting = W.inst("Lighting"),
	}
	W.services = services
	W.camera = { CFrame = R.CFrame.new(), ViewportSize = V2.new(W.w, W.h), FieldOfView = 70, GetPropertyChangedSignal = function() return signal(W) end, WorldToViewportPoint = function() return R.Vector3.new(W.w / 2, W.h / 2, 10), true end }
	local wsp = { GetServerTimeNow = function() return W.now + 1e6 end, CurrentCamera = W.camera, FindFirstChild = function() return nil end, GetPropertyChangedSignal = function() return signal(W) end }
	local clockOs = setmetatable({ clock = function() return W.now end, time = function() return math.floor(W.now) + 1.7e9 end }, { __index = os })
	local rnd = {}
	rnd.new = function(seed)
		local s = (math.floor(seed or 7) * 48271 + 11) % 2147483647
		if s == 0 then s = 5 end
		local r = {}
		function r:NextNumber(a, b)
			s = (s * 48271) % 2147483647
			local u = s / 2147483647
			return if a then a + (b - a) * u else u
		end
		function r:NextUnitVector()
			local z, a = r:NextNumber(-1, 1), r:NextNumber(0, 2 * math.pi)
			local q = math.sqrt(1 - z * z)
			return R.Vector3.new(q * math.cos(a), z, q * math.sin(a))
		end
		function r:Clone() return rnd.new(s) end
		function r:Shuffle(t) for i = #t, 2, -1 do local j = r:NextInteger(1, i) t[i], t[j] = t[j], t[i] end end
		function r:NextInteger(a, b) return a + math.floor(r:NextNumber() * (b - a + 1)) end
		return r
	end
	env = {
		task = task, game = { GetService = function(_, n) return services[n] or error("stub: no service " .. n, 2) end, IsLoaded = function() return true end }, workspace = wsp, Instance = { new = function(c, p)
			local i = W.inst(c)
			if p then i.Parent = p end
			return i
		end },
		typeof = function(x) return if isInst(x) then "Instance" elseif type(x) == "table" and x.Connected ~= nil and x.fn then "RBXScriptConnection" elseif type(x) == "table" and x._l and x._w then "RBXScriptSignal" else typeof(x) end,
		os = clockOs, Random = rnd, TweenInfo = { new = function(t, st, dir, rep, rev, d) return { Time = t or 1, EasingStyle = st or R.Enum.EasingStyle.Quad, EasingDirection = dir or R.Enum.EasingDirection.Out, RepeatCount = rep or 0, Reverses = rev == true, DelayTime = d or 0 } end },
		warn = function(...)
			print("[WARN]", ...)
			table.insert(W.errors, table.concat({ ... }, " "))
		end, print = print, shared = {}, tick = function() return W.now end,
	}
	for _, k in { "Axes", "BrickColor", "CFrame", "Color3", "ColorSequence", "ColorSequenceKeypoint", "Enum", "Faces", "Font", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "PhysicalProperties", "Ray", "Rect", "Region3", "UDim", "UDim2", "Vector2", "Vector3" } do env[k] = R[k] end
	for _, k in { "math", "table", "string", "coroutine", "utf8", "bit32", "buffer", "debug", "type", "pairs", "ipairs", "next", "select", "pcall", "xpcall", "error", "assert", "tostring", "tonumber", "setmetatable", "getmetatable", "rawget", "rawset", "rawequal", "rawlen", "unpack", "newproxy", "vector", "_VERSION" } do
		local ok, v = pcall(function() return ({ math = math, table = table, string = string, coroutine = coroutine, utf8 = utf8, bit32 = bit32, buffer = buffer, debug = debug, type = type, pairs = pairs, ipairs = ipairs, next = next, select = select, pcall = pcall, xpcall = xpcall, error = error, assert = assert, tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen, unpack = table.unpack, vector = vector, _VERSION = _VERSION })[k] end)
		if ok and env[k] == nil then env[k] = v end
	end
	W.env = env
	-- the network and the other client modules
	local handlers = {}
	W.mods["src/shared/Net"] = { names = {}, on = function(n, fn)
		handlers[n] = handlers[n] or {}
		table.insert(handlers[n], fn)
		return { Disconnect = function() handlers[n][table.find(handlers[n], fn) or 0] = nil end }
	end, send = function(n, ...) table.insert(W.sent, { n, ... }) end }
	function W.fire(n, ...) for _, fn in handlers[n] or {} do W.spawn(fn, ...) end end
	if opts.images ~= false then -- as after an upload: every painted picture has an id
		local im = {}
		for _, f in Stub.images do im[f] = "shot://" .. f end
		W.mods["src/shared/gen/AssetIds"] = { packs = {}, audio = {}, images = im }
	end
	W.mods["src/client/Audio"] = { has = function() return true end, play = function(n)
		table.insert(W.sounds, n)
		return { alive = true, stop = function() end, set = function() end }
	end, music = function() end, voice = function() return { alive = true, stop = function() end, set = function() end } end, duck = function() end, ambience = function() end }
	local ctl = { context = "play", device = opts.device or "gamepad", pressed = signal(W), released = signal(W), deviceChanged = signal(W), rumble = function() end, down = {} }
	W.controls = ctl
	W.move = V2.new(0, 0)
	W.look = V2.new(0, 0)
	function ctl.setContext(c) ctl.context = c end
	function ctl.axis(n) return if n == "Move" then W.move else W.look end
	function ctl.isDown(a) return ctl.down[a] == true end
	function ctl.value(a) return if ctl.down[a] then 1 else 0 end
	function ctl.glyph() return "A" end
	function W.press(a) -- a tap of an action
		ctl.down[a] = true
		ctl.pressed:Fire(a)
		ctl.down[a] = nil
		ctl.released:Fire(a, 0.1)
	end
	W.v2 = V2.new
	function W.panel() return W.UI and W.UI.panel() end
	if ctl.title == nil then function ctl.title() end end
	W.mods["src/client/Controls"] = ctl
	W.mods["src/client/Camera"] = { setUIMode = function(on) W.uiMode = on end, shake = function(a) W.shaken = (W.shaken or 0) + a end, kick = function() end, punchFov = function() end }
	W.mods["src/client/Hud"] = { show = function(on) W.hud = on end }
	-- clock ---------------------------------------------------------------------------------------------------
	function W.step(sec, dt)
		dt = dt or 1 / 60
		local n = math.max(1, math.floor(sec / dt + 0.5))
		for _ = 1, n do
			W.now += dt
			for idx = #tweens, 1, -1 do
				local tw = tweens[idx]
				if tw and W.now >= tw.t0 then
					if tw.i._dead then table.remove(tweens, idx) else
						if not tw.from then
							tw.from = {}
							for k in tw.goal do tw.from[k] = raw(tw.i, k) end
						end
						local rep = tw.inf.RepeatCount
						local raw_ = (W.now - tw.t0) / math.max(tw.inf.Time, 1e-4)
						local done = rep >= 0 and raw_ >= (rep + 1) * (tw.inf.Reverses and 2 or 1)
						local u = raw_ % 1
						if tw.inf.Reverses and math.floor(raw_) % 2 == 1 then u = 1 - u end
						local k = if done then (if tw.inf.Reverses then 0 else 1) else curve(tw.inf.EasingStyle.Name, tw.inf.EasingDirection.Name, u)
						for p, g in tw.goal do tw.i[p] = if done and k == 1 then g else mix(tw.from[p], g, k) end
						if done then
							local at = table.find(tweens, tw)
							if at then table.remove(tweens, at) end
							tw.Completed:Fire(R.Enum.PlaybackState.Completed)
						end
					end
				end
			end
			local due = {}
			for idx = #queue, 1, -1 do
				if queue[idx].at <= W.now then table.insert(due, 1, table.remove(queue, idx)) end
			end
			table.sort(due, function(a, b) return a.at < b.at end)
			for _, q in due do
				if not dead[q.t] then
					if q.a[1] == "\0dt" then W.resume(q.t, W.now - q.t0) else W.resume(q.t, table.unpack(q.a)) end
				end
			end
			for _, fn in rs.binds do W.spawn(fn, dt) end
			rs.PreRender:Fire(dt)
			rs.RenderStepped:Fire(dt)
			rs.Heartbeat:Fire(dt)
		end
	end
	-- input helpers for tests ---------------------------------------------------------------------------------
	local function io(ty, key, state, x, y, z) return { UserInputType = ty, KeyCode = key or NOKEY, UserInputState = state or R.Enum.UserInputState.Begin, Position = R.Vector3.new(x or 0, y or 0, z or 0), Delta = R.Vector3.new() } end
	function W.device(d)
		uis.last = if d == "touch" then R.Enum.UserInputType.Touch elseif d == "gamepad" then R.Enum.UserInputType.Gamepad1 else R.Enum.UserInputType.Keyboard
		uis.LastInputTypeChanged:Fire(uis.last)
	end
	function W.key(name, down)
		local k = R.Enum.KeyCode[name]
		local ty = if string.find(name, "^Button") or string.find(name, "^DPad") or string.find(name, "^Thumb") then R.Enum.UserInputType.Gamepad1 else R.Enum.UserInputType.Keyboard
		W.keys[name] = down ~= false
		uis[if down == false then "InputEnded" else "InputBegan"]:Fire(io(ty, k), false)
	end
	function W.tap(name)
		W.key(name)
		W.step(1 / 60)
		W.key(name, false)
	end
	function W.pointer(x, y, state, ty)
		W.mouse = V2.new(x, y)
		local t = ty or R.Enum.UserInputType.MouseButton1
		if state == "down" then
			W.mouseDown = true
			uis.InputBegan:Fire(io(t, nil, nil, x, y), false)
		elseif state == "up" then
			W.mouseDown = false
			uis.InputEnded:Fire(io(t, nil, R.Enum.UserInputState.End, x, y), false)
		else
			uis.InputChanged:Fire(io(if ty then t else R.Enum.UserInputType.MouseMovement, nil, R.Enum.UserInputState.Change, x, y), false)
		end
	end
	function W.click(btn) ev(btn, "Activated"):Fire(io(R.Enum.UserInputType.MouseButton1), 1) end
	function W.find(txt, root) -- first visible button whose label holds this text
		for _, d in (root or W.playerGui):GetDescendants() do
			if d._c == "TextButton" and W.shown(d) then
				if string.find(raw(d, "Name"), txt, 1, true) then return d end
				for _, c in d:GetDescendants() do if c._c == "TextLabel" and string.find(raw(c, "Text"), txt, 1, true) then return d end end
			end
		end
		return nil
	end
	function W.shown(i)
		while i and i ~= W.playerGui do
			if i._c == "ScreenGui" then if not raw(i, "Enabled") then return false end elseif gui(i._c) and not raw(i, "Visible") then return false end
			i = i._parent
		end
		return i ~= nil
	end
	-- dump ----------------------------------------------------------------------------------------------------
	local function hex(c) return "#" .. c:ToHex() end
	local function gradient(g)
		local cs, ns = raw(g, "Color"), raw(g, "Transparency")
		local st = {}
		local function at(kp, t, f)
			for n = 1, #kp - 1 do if t <= kp[n + 1].Time then
				local a = (t - kp[n].Time) / math.max(1e-6, kp[n + 1].Time - kp[n].Time)
				return f(kp[n].Value, kp[n + 1].Value, a)
			end end
			return kp[#kp].Value
		end
		local ts2 = {}
		for _, k in cs.Keypoints do ts2[k.Time] = true end
		for _, k in ns.Keypoints do ts2[k.Time] = true end
		for t in ts2 do
			local c = at(cs.Keypoints, t, function(a, b, k) return a:Lerp(b, k) end)
			table.insert(st, { t, c.R, c.G, c.B, at(ns.Keypoints, t, function(a, b, k) return a + (b - a) * k end) })
		end
		table.sort(st, function(a, b) return a[1] < b[1] end)
		return { rot = raw(g, "Rotation"), stops = st, ox = raw(g, "Offset").X }
	end
	local node
	node = function(i, px, py)
		if gui(i._c) and not raw(i, "Visible") then return nil end
		local n = { c = i._c, n = raw(i, "Name"), x = i._x - px, y = i._y - py, w = i._w, h = i._h, r = raw(i, "Rotation"), z = raw(i, "ZIndex"), clip = raw(i, "ClipsDescendants") or i._c == "ScrollingFrame", k = {} }
		if W.gui._p.SelectedObject == i and raw(i, "SelectionImageObject") then
			local s = raw(i, "SelectionImageObject")
			place(s, i._x, i._y, i._w, i._h, i._s)
			local k = node(s, i._x, i._y)
			k.z = 999
			table.insert(n.k, k)
		end
		n.bg = { raw(i, "BackgroundColor3").R, raw(i, "BackgroundColor3").G, raw(i, "BackgroundColor3").B, 1 - raw(i, "BackgroundTransparency") }
		if i._c == "CanvasGroup" then n.op = 1 - raw(i, "GroupTransparency") end
		if i._i.props.Text then
			local tx = raw(i, "Text")
			if raw(i, "MaxVisibleGraphemes") and raw(i, "MaxVisibleGraphemes") >= 0 then tx = string.sub(tx, 1, raw(i, "MaxVisibleGraphemes")) end
			if tx ~= "" then
				local f = raw(i, "FontFace")
				n.t = { s = tx, z = raw(i, "TextSize") * i._s, c = hex(raw(i, "TextColor3")), o = 1 - raw(i, "TextTransparency"), ax = raw(i, "TextXAlignment").Name, ay = raw(i, "TextYAlignment").Name, wrap = raw(i, "TextWrapped"), scaled = raw(i, "TextScaled"), rich = raw(i, "RichText"), f = string.match(f.Family, "([%w]+)%.json"), b = f.Weight.Value >= 600, it = f.Style.Name == "Italic", lh = raw(i, "LineHeight"), sc = i._s }
				if n.t.scaled then
					local tc = kid(i, "UITextSizeConstraint")
					n.t.z = (tc and raw(tc, "MaxTextSize") or 100) * i._s
					n.t.min = (tc and raw(tc, "MinTextSize") or 1) * i._s
				end
			end
		end
		if i._c == "ImageLabel" or i._c == "ImageButton" then 
			local st, ts, sc = raw(i, "ScaleType").Name, raw(i, "TileSize"), raw(i, "SliceCenter")
			n.img = { s = string.gsub(tostring(raw(i, "Image")), "^shot://", ""), o = 1 - raw(i, "ImageTransparency"), c = hex(raw(i, "ImageColor3")), m = st, tw = ts.X.Offset * i._s, th = ts.Y.Offset * i._s, sl = st == "Slice" and sc.Min.X or 0, k = raw(i, "SliceScale") * i._s }
			if n.img.s == "" then n.img = nil end
		end
		for _, c in i._ch do
			if c._c == "UICorner" then
				local r = raw(c, "CornerRadius")
				n.cr = r.Scale * math.min(i._w, i._h) + r.Offset * i._s
			elseif c._c == "UIStroke" and raw(c, "Enabled") ~= false then
				local s = { w = raw(c, "Thickness") * i._s, c = hex(raw(c, "Color")), o = 1 - raw(c, "Transparency"), text = i._i.props.Text and raw(c, "ApplyStrokeMode").Name == "Contextual" }
				if s.text then n.ts = s else
					n.st = n.st or {}
					table.insert(n.st, s)
				end
			elseif c._c == "UIGradient" and raw(c, "Enabled") ~= false then n.g = gradient(c)
			elseif gui(c._c) then
				local k = node(c, i._x, i._y)
				if k then table.insert(n.k, k) end
			end
		end
		return n
	end
	function W.dump()
		layout()
		local out = {}
		local gs = {}
		for _, g in W.playerGui._ch do if g._c == "ScreenGui" and raw(g, "Enabled") then table.insert(gs, g) end end
		table.sort(gs, function(a, b) return raw(a, "DisplayOrder") < raw(b, "DisplayOrder") end)
		if W.inset then -- Roblox's own two pills, over everything
			for _, q in { { 0, 43 }, { 51, 137 } } do table.insert(out, { c = "Frame", n = "Roblox", x = W.inset.left + 17 + q[1], y = 12, w = q[2], h = 43, r = 0, z = 9000000, clip = false, k = {}, cr = 22, bg = { 0.07, 0.07, 0.08, 1 } }) end
		end
		for _, g in gs do
			for _, c in g._ch do if gui(c._c) then
				local n = node(c, 0, if W.inset then -W.inset.top else 0)
				if n then
					n.z += raw(g, "DisplayOrder") * 1000
					table.insert(out, n)
				end
			end end
		end
		return out
	end
	function W.count()
		local n = 0
		for _, g in W.playerGui._ch do n += #g:GetDescendants() end
		return n
	end
	return W
end
return Stub
