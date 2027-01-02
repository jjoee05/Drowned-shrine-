--!nonstrict
-- The look of every panel. Since 30 Dec (Jamie: "way better, more like an AAA game"): INK AND GILT. Smoked glass, one thin line of gold, quiet serif letters. Paper only where the thing IS paper
-- (certificate, newspaper, journal, the map, a letter). slate = drop-in for parchment on the new glass: whatever ink is written on it turns light by itself (see `lit`). Owner: hands and interface chat.
-- The Hud may use it too: `local Theme = require("./UI/Theme")`.
--
-- UNITS. Everything is laid out in DESIGN PIXELS of a 1920x1080 sofa screen. `Theme.canvas(screenGui)` returns a Frame that covers the
-- screen and carries a UIScale, so children can use plain Offset numbers and still fit a phone or a 4K TV. Smallest text: Theme.S.small (28).
-- BUILDERS (parent, x, y, w, h, opts) → instance. x,y may be numbers (offset) or UDim; opts always optional:
--   box      plain frame      {color, trans, corner, stroke, strokeColor, strokeTrans, grad={c1,c2,..}|ColorSequence, gradRot, gradTrans, rot, z, clip, anchor={ax,ay}, name}
--   text     label            (parent, text, x, y, w, h, {font, size, color, align="l|c|r", v="t|m|b", wrap=true, rich, rot, z, scaled, anchor, stroke, strokeColor, lh})
--   parchment sheet of paper  {tone="cream|old|white|grey|blue", seed, deckle=true, rot, z, shadow=true, lines, stain=true, anchor}  → content Frame, sheet Frame
--   wood     stained board    {tone="walnut|oak|dark|red", seed, vertical, z, corner, nails=true, bevel=true} → Frame
--   woodFrame  open frame of 4 mouldings with brass corners {thick, tone} → inner Frame (transparent), outer Frame
--   brass    polished plate   {corner, screws=true, dull, z} → Frame
--   ribbon   {text, color, size, tails=true, z, rot} → Frame, TextLabel
--   waxSeal  (parent, cx, cy, diameter, {color, letter, seed, z}) → Frame (centre anchored)
--   line     (parent, x1, y1, x2, y2, thick, color, opts) → Frame      dashes the same with {dash, gap}
--   glyph    (parent, action, cx, cy, size, {z}) → Frame that follows the last used input device
-- BUTTONS (all: hover, press, sound, selection ring; opts.on = function() on Activated; returned table/instance is the TextButton)
--   brassButton{text, on, action?, size?, color?="brass|red|green|ghost", sound?}    paperButton{text, on, tone, hand=true, icon?}    tab…
--   Theme.enable(btn, bool, whyText?)
-- MOTION  tween(inst, time, props, style?, dir?) → Tween · open(frame, style) · close(frame, style, done?) · pop(inst, amount) · shake(inst, px, time) · spring-free helpers
-- FOCUS   pushFocus(frame, firstButton) → token · popFocus(token)   (gamepad selection is trapped in frame, restored afterwards)
-- MISC    sound(name, opts) · ink[1..4] coat colours · device() · onDevice(fn) · scaleOf() · clear(frame) · bin() for connections
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Theme = {}

local function hex(s) return Color3.fromHex(s) end
Theme.hex = hex
Theme.C = {
	ink = hex("#2a1a10"), inkSoft = hex("#5b3e27"), inkFaint = hex("#8b6c47"), inkRed = hex("#8e1d1d"), inkBlue = hex("#22407d"), inkGreen = hex("#24603f"),
	paper = hex("#ecd8ab"), paperLight = hex("#f6e9c9"), paperOld = hex("#d9be87"), paperEdge = hex("#b08a52"), paperGrey = hex("#d5d2c6"), paperBlue = hex("#c3d0d6"),
	walnut = hex("#6b4527"), oak = hex("#a0743f"), dark = hex("#3a2415"), redwood = hex("#5d2a1c"), honey = hex("#dcb884"),
	brass = hex("#d9a648"), brassLight = hex("#ffe6a2"), brassDark = hex("#7a531a"), lantern = hex("#ffc48a"), wax = hex("#8c1721"), waxCandle = hex("#f3e1b8"),
	velvet = hex("#7c1526"), bottle = hex("#3d6f5a"), night = hex("#27395c"), dusk = hex("#8fa8ff"), ash = hex("#9aa3ad"), sick = hex("#7a4b9c"),
	glass = hex("#15110f"), glassLow = hex("#0a0807"), gilt = hex("#cfa968"), cream = hex("#f3e8d2"), mist = hex("#b9aa92"), ember = hex("#ff9a4d"),
	good = hex("#2f7a4b"), bad = hex("#a32a20"), shadow = hex("#120a05"), white = hex("#fffaf0"),
}
local C = Theme.C
Theme.ink = { hex("#1f4a9a"), hex("#a3202c"), hex("#1f7046"), hex("#b0620f") } -- one ink per coat (players 1-4)
Theme.coatNames = { "blue", "crimson", "green", "amber" }
local function fam(name, weight, style) return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight or Enum.FontWeight.Regular, style or Enum.FontStyle.Normal) end
Theme.F = {
	title = fam("Balthazar"), head = fam("Balthazar"), body = fam("Merriweather"), bold = fam("Merriweather", Enum.FontWeight.Bold),
	italic = fam("Merriweather", nil, Enum.FontStyle.Italic), hand = fam("Kalam"), handBold = fam("Kalam", Enum.FontWeight.Bold), child = fam("IndieFlower"),
	type = fam("SpecialElite"), news = fam("GrenzeGotisch", Enum.FontWeight.Bold), print = fam("AccanthisADFStd"), hollow = fam("Merriweather", nil, Enum.FontStyle.Italic),
}
local F = Theme.F
Theme.textScale = 1 -- "text size" from the settings: every `scaled` text may grow that much if its box has room
Theme.S = { small = 28, body = 31, big = 38, head = 54, title = 84 }

-- ── plumbing ────────────────────────────────────────────────────────────────────────────────────────────────
local isText = { TextLabel = true, TextButton = true, TextBox = true }
function Theme.new(class, props, kids)
	local i = Instance.new(class)
	if class ~= "ScreenGui" and i:IsA("GuiObject") then
		i.BorderSizePixel = 0
		if isText[class] then
			i.BackgroundTransparency = 1
			i.Text = ""
		end
		if class == "TextButton" or class == "ImageButton" then i.AutoButtonColor = false end
		if class == "ImageLabel" then i.BackgroundTransparency = 1 end
	end
	local parent = props and props.Parent
	for k, v in props or {} do
		if k ~= "Parent" then i[k] = v end
	end
	for _, c in kids or {} do c.Parent = i end
	if parent then i.Parent = parent end
	return i
end
local new = Theme.new
local function ud(v) return if typeof(v) == "UDim" then v else UDim.new(0, v or 0) end
local function place(i, x, y, w, h, o)
	i.Position = UDim2.new(ud(x), ud(y))
	i.Size = UDim2.new(ud(w), ud(h))
	if o.anchor then i.AnchorPoint = Vector2.new(o.anchor[1], o.anchor[2]) end
	if o.rot then i.Rotation = o.rot end
	if o.z then i.ZIndex = o.z end
	if o.name then i.Name = o.name end
	if o.order then i.LayoutOrder = o.order end
end
function Theme.seq(list)
	if typeof(list) == "ColorSequence" then return list end
	if #list == 1 then return ColorSequence.new(list[1]) end
	local k = {}
	for i, c in list do k[i] = ColorSequenceKeypoint.new((i - 1) / (#list - 1), c) end
	return ColorSequence.new(k)
end
function Theme.nseq(list) -- {0,1,0} evenly spaced or {{t,v},..}
	local k = {}
	for i, v in list do
		k[i] = if type(v) == "table" then NumberSequenceKeypoint.new(v[1], v[2]) else NumberSequenceKeypoint.new((i - 1) / (#list - 1), v)
	end
	return NumberSequence.new(k)
end
function Theme.grad(i, list, rot, trans)
	return new("UIGradient", { Color = Theme.seq(list or { Color3.new(1, 1, 1) }), Rotation = rot or 90, Transparency = trans and Theme.nseq(trans) or NumberSequence.new(0), Parent = i })
end
function Theme.corner(i, r) return new("UICorner", { CornerRadius = if r and r < 1 then UDim.new(r, 0) else UDim.new(0, r or 8), Parent = i }) end
function Theme.stroke(i, thick, color, trans, mode)
	return new("UIStroke", { Thickness = thick or 2, Color = color or C.ink, Transparency = trans or 0, Parent = i,
		ApplyStrokeMode = if mode == "text" then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border })
end
function Theme.shade(c, k) return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1)) end
function Theme.toHex(c) return "#" .. c:ToHex() end
function Theme.rng(seed) -- tiny deterministic generator: r(a,b)
	local s = (math.floor(seed or 1) * 7919 + 104729) % 2147483647
	return function(a, b)
		s = (s * 48271) % 2147483647
		local u = s / 2147483647
		return if a then a + (b - a) * u else u
	end
end
function Theme.clear(f, keep)
	for _, c in f:GetChildren() do
		if not keep or not keep[c.Name] then c:Destroy() end
	end
end
function Theme.bin() -- collects connections, instances, functions and threads; bin:clean()
	local b = { _l = {} }
	function b:add(x)
		table.insert(self._l, x)
		return x
	end
	function b:clean()
		local l = self._l
		self._l = {}
		for i = #l, 1, -1 do
			local x = l[i]
			local t = typeof(x)
			if t == "function" then x() elseif t == "Instance" then x:Destroy() elseif t == "thread" then if x ~= coroutine.running() then pcall(task.cancel, x) end elseif t == "table" and x.clean then x:clean() else x:Disconnect() end
		end
	end
	return b
end
local assetIds
function Theme.image(name) -- optional uploaded picture; nil when there is none (all looks work without)
	if assetIds == nil then
		local ok, t = pcall(function() return require(RS:WaitForChild("Shared").gen.AssetIds) end)
		assetIds = ok and t.images or {}
	end
	local id = assetIds[name]
	if not id then return nil end
	return if type(id) == "number" then "rbxassetid://" .. id else id
end
local function texture(parent, name, trans, tile, color, corner)
	local id = Theme.image(name)
	if not id then return nil end
	local t = new("ImageLabel", { Name = "Texture", Image = id, ImageTransparency = trans, ImageColor3 = color or Color3.new(1, 1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(tile, tile), Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = parent })
	if corner then Theme.corner(t, corner) end
	return t
end
Theme.texture = texture
-- one picture laid over x,y,w,h; o = {color, trans, z, rot, slice = margin px, of = picture size, k = slice scale, name}
function Theme.picture(parent, name, x, y, w, h, o)
	local id = Theme.image(name)
	if not id then return nil end
	o = o or {}
	local t = new("ImageLabel", { Name = o.name or "Picture", Image = id, ImageTransparency = o.trans or 0, ImageColor3 = o.color or Color3.new(1, 1, 1), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Rotation = o.rot or 0, ZIndex = o.z or 1 })
	if o.slice then
		t.ScaleType = Enum.ScaleType.Slice
		t.SliceCenter = Rect.new(o.slice, o.slice, o.of - o.slice, o.of - o.slice)
		t.SliceScale = o.k or 1
	end
	t.Parent = parent
	return t
end
-- what a thing lying on the desk throws: a tight dark line where it touches, a wide soft one where it does not. lift = how high it lies. false without the picture
function Theme.shadow(parent, x, y, w, h, lift, z)
	lift = lift or 8
	local function one(k, dx, dy, trans)
		local m = 34 * k
		return Theme.picture(parent, "ui_shadow", x + dx - m, y + dy - m, w + m * 2, h + m * 2, { slice = 60, of = 128, k = k, trans = trans, z = z or 1, name = "Shadow" })
	end
	if not one(0.22, lift * 0.25, lift * 0.4, 0.35) then return false end
	one(0.3 + lift / 20, lift * 0.9, lift * 1.5, 0.52)
	return true
end

-- ── sound: a UI verb → a region or variant of Shared/gen/Sounds (names agreed with the writer) ─────────────────
local wants = {
	hover = { "ui_move", 0.45 }, press = { "ui_click", 0.8 }, back = { "ui_back" }, open = { "ui_open" }, close = { "ui_close" }, page = { "paper", 1, 0.92 }, paper = { "paper", 0.8, 1.08 }, coin = { "coin" }, coins = { "coins" },
	stamp = { "ui_stamp" }, quill = { "quill", 0.6 }, wood = { "box_close", 0.7 }, drawer = { "drawer", 0.8 }, bell = { "bell_counter" }, bad = { "ui_error", 0.7 }, good = { "ui_ready", 0.8 }, clue = { "ui_clue" }, tick = { "ui_tick", 0.6 },
	shave = { "carve", 0.55 }, crack = { "crack" }, knot = { "wood_crack", 0.8, 1.2 }, whoosh = { "flick", 0.8 }, spark = { "sparkle", 0.6, 1.2 }, thump = { "ui_stamp", 1, 0.8 }, boom = { "explode" }, chime = { "sparkle", 0.7 },
	seal = { "wax_seal" }, glass = { "teacup", 0.6, 1.4 }, perfect = { "ui_ready", 0.8, 1.25 }, combo = { "ui_tick", 0.9 }, wall = { "hit", 0.7, 0.8 }, hum = { "charge_loop", 0.4 }, bolt = { "cast_storm", 0.5 },
	reveal = { "reveal_good" }, dud = { "reveal_bad" }, tear = { "paper", 1, 0.7 }, match = { "match_light" }, name = { "sting_name" }, letter = { "sting_letter" }, sold = { "sting_sold" }, fail = { "sting_fail", 0.7 },
	lathe = { "lathe_loop", 0.35 }, core = { "core_loop", 0.4 }, rune = { "rune_loop", 0.4 }, heart = { "heartbeat_loop", 0.6 },
}
Theme.wants = wants
local Audio
function Theme.audio()
	if Audio == nil then
		local m = script.Parent.Parent:FindFirstChild("Audio")
		local ok, a = pcall(function() return m and require(m) end)
		Audio = ok and a or false
	end
	return Audio
end
function Theme.sound(name, o) -- o = {vol, pitch, loop, fade}; returns the Audio handle or nil
	local A = Theme.audio()
	if not A or not A.play then return nil end
	local w = wants[name]
	local real = w and w[1] or name
	if A.has and not A.has(real) then return nil end
	local q = { group = "UI", vol = (w and w[2] or 1) * (o and o.vol or 1), pitch = (w and w[3] or 1) * (o and o.pitch or 1), loop = o and o.loop, fade = o and o.fade }
	return A.play(real, nil, q)
end

-- ── screen scale and input device ─────────────────────────────────────────────────────────────────────────────
local DW, DH = 1920, 1080
local canvases = {}
function Theme.scaleFor(size)
	if size.X < 2 or size.Y < 2 then return 1 end
	local dh = if size.Y < 560 then 1000 else DH -- a phone: every pixel counts
	return math.min(size.X / DW, size.Y / dh)
end
function Theme.canvas(gui, name)
	local f = new("Frame", { Name = name or "Canvas", BackgroundTransparency = 1, Parent = gui })
	local sc = new("UIScale", { Parent = f })
	local function fit()
		local s = gui.AbsoluteSize
		if s.X < 1 or s.Y < 1 then return end -- it has no size yet: nothing to divide by
		local k = Theme.scaleFor(s)
		sc.Scale = k
		f.Size = UDim2.fromOffset(s.X / k, s.Y / k)
	end
	canvases[f] = sc
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	f.Destroying:Connect(function() canvases[f] = nil end)
	fit()
	return f
end
-- a w×h stage in the middle of a canvas that shrinks if the canvas is lower than the design (wide phones)
-- for what is worked out every frame: writes only what is new. Telling the engine the same thing sixty times a second costs as much as telling it something. Only for properties nobody else moves (no tweens)
local kept = setmetatable({}, { __mode = "k" })
function Theme.put(inst, prop, v)
	if type(v) == "number" then v = math.floor(v * 256 + 0.5) / 256 end
	local t = kept[inst]
	if not t then
		t = {}
		kept[inst] = t
	end
	if t[prop] == v then return end
	t[prop] = v
	inst[prop] = v
end
function Theme.stage(canvas, w, h, o)
	o = o or {}
	local f = new("Frame", { Name = o.name or "Stage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), ZIndex = o.z or 1, Parent = canvas })
	local sc = new("UIScale", { Name = "Fit", Parent = f })
	local function fit()
		local s = canvas.Size
		sc.Scale = math.min(1.12, s.X.Offset / (w + (o.pad or 24)), s.Y.Offset / (h + (o.pad or 24)))
	end
	canvas:GetPropertyChangedSignal("Size"):Connect(fit)
	fit()
	return f
end
local dev = nil
local devFns = {}
local function classify(t)
	if t == Enum.UserInputType.Touch then return "touch" end
	if string.find(t.Name, "Gamepad") then return "gamepad" end
	if t == Enum.UserInputType.Keyboard or string.find(t.Name, "Mouse") then return "keyboard" end
	return nil
end
function Theme.device() return dev or "keyboard" end
function Theme.onDevice(fn)
	local k = {}
	devFns[k] = fn
	task.spawn(fn, Theme.device())
	return { Disconnect = function() devFns[k] = nil end }
end
dev = classify(UserInputService:GetLastInputType()) or (UserInputService.GamepadEnabled and "gamepad") or (UserInputService.TouchEnabled and "touch") or "keyboard"
UserInputService.LastInputTypeChanged:Connect(function(t)
	local d = classify(t)
	if d and d ~= dev then
		dev = d
		for _, fn in table.clone(devFns) do task.spawn(fn, d) end
	end
end)

-- ── motion ──────────────────────────────────────────────────────────────────────────────────────────────────
Theme.calm = false -- "reduce motion": UI/init sets it from Settings
function Theme.tween(i, t, props, style, dir, delay)
	local tw = TweenService:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tw:Play()
	return tw
end
local tween = Theme.tween
local home = setmetatable({}, { __mode = "k" })
local function scaler(f, name)
	local s = f:FindFirstChild(name or "Pop")
	if not s then s = new("UIScale", { Name = name or "Pop", Parent = f }) end
	return s
end
-- it grows from its middle from now on: a wide line of words grew from its left top corner, and the word on it came in from beyond the edge of the screen
function Theme.centre(i)
	local a, s, q = i.AnchorPoint, i.Size, i.Position
	local kx, ky = 0.5 - a.X, 0.5 - a.Y
	i.Position = UDim2.new(q.X.Scale + s.X.Scale * kx, q.X.Offset + s.X.Offset * kx, q.Y.Scale + s.Y.Scale * ky, q.Y.Offset + s.Y.Offset * ky)
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	return i
end
function Theme.pop(i, from, t)
	local s = scaler(i)
	s.Scale = from or 1.15
	tween(s, t or 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end
-- styles: drop (sheet lands on the desk), rise, left, right, down (comes from above), unroll, pop
local offsets = { drop = { 0, -120, 0 }, rise = { 0, 900, 0 }, left = { -1300, 0, 0 }, right = { 1300, 0, 0 }, down = { 0, -1000, 0 }, pop = { 0, 24, 0 }, unroll = { 0, -30, 0 } }
function Theme.open(f, style, quiet)
	local h = home[f]
	if not h then
		h = { pos = f.Position, rot = f.Rotation }
		home[f] = h
	end
	local o = offsets[style or "drop"] or offsets.drop
	if Theme.calm then o = offsets.pop end
	f.Visible = true
	f.Position = h.pos + UDim2.fromOffset(o[1], o[2])
	f.Rotation = h.rot + o[3]
	local s = scaler(f, "OpenScale")
	s.Scale = if style == "drop" or style == nil then 1.05 elseif style == "pop" or style == "unroll" then 0.93 else 1
	tween(f, 0.42, { Position = h.pos }, Enum.EasingStyle.Quint)
	tween(f, 0.42, { Rotation = h.rot }, Enum.EasingStyle.Quint)
	tween(s, 0.42, { Scale = 1 }, Enum.EasingStyle.Quint)
	if not quiet then Theme.sound("open") end
end
-- an open panel belongs somewhere else from now on (f.Position says where): it glides there, also out of the middle of its opening
function Theme.rehome(f, from)
	home[f] = { pos = f.Position, rot = (home[f] or { rot = f.Rotation }).rot }
	local to = f.Position
	f.Position = from or to
	tween(f, 0.3, { Position = to }, Enum.EasingStyle.Quint)
end
function Theme.close(f, style, done, quiet)
	local h = home[f] or { pos = f.Position, rot = f.Rotation }
	home[f] = h
	local o = offsets[style or "drop"] or offsets.drop
	if Theme.calm then o = offsets.pop end
	local s = scaler(f, "OpenScale")
	local far = if style == "drop" or style == nil then UDim2.fromOffset(0, 1150) else UDim2.fromOffset(o[1] * 1.15, o[2] * 1.15)
	tween(f, 0.26, { Position = h.pos + far, Rotation = h.rot + (if o[3] == 0 then 0 else -o[3]) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if style == "pop" or style == "unroll" or Theme.calm then tween(s, 0.2, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	if not quiet then Theme.sound("close") end
	task.delay(0.28, function()
		if done then done() end
	end)
end
function Theme.shake(i, px, t)
	if Theme.calm then px = px * 0.3 end
	local h = i.Position
	local dur, t0 = t or 0.35, os.clock()
	local c
	c = RunService.RenderStepped:Connect(function()
		local k = 1 - (os.clock() - t0) / dur
		if k <= 0 or not i.Parent then
			c:Disconnect()
			i.Position = h
			return
		end
		local a = os.clock() * 70
		i.Position = h + UDim2.fromOffset(math.sin(a) * px * k * k, math.cos(a * 1.37) * px * k * k)
	end)
end
function Theme.typeOn(label, speed, onDone) -- reveals text letter by letter; returns {skip=fn, done=bool}
	local total = utf8.len(label.ContentText ~= "" and label.ContentText or label.Text) or 0
	label.MaxVisibleGraphemes = 0
	local h = { done = false }
	local function finish()
		if h.done then return end
		h.done = true
		label.MaxVisibleGraphemes = -1
		if onDone then onDone() end
	end
	h.skip = finish
	task.spawn(function()
		local n, last = 0, 0
		while not h.done and label.Parent do
			n += RunService.RenderStepped:Wait() * (speed or 45)
			label.MaxVisibleGraphemes = math.floor(n)
			if n - last > 3 then
				last = n
				if h.tick then h.tick() end
			end
			if n >= total then finish() end
		end
	end)
	return h
end

-- ── writing on glass ──
-- Anything that says attribute Glass turns dark inks into light ones for all that is written inside it, so a panel made for paper can move to glass by one word
local function onGlass(p)
	for _ = 1, 14 do
		if not p or not p:IsA("GuiObject") then return false end
		local g = p:GetAttribute("Glass")
		if g ~= nil then return g end
		p = p.Parent
	end
	return false
end
Theme.onGlass = onGlass
local function lit(c)
	local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	if l > 0.5 then return c end
	local top, low = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	if c == C.ink or l < 0.13 and top - low < 0.16 then return C.cream end
	if c == C.inkSoft or c == C.inkFaint or c == C.paperEdge then return C.mist end
	local k = 0.86 / math.max(top, 0.05) -- a coloured ink keeps its colour, as light
	return Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k)):Lerp(C.cream, 0.42)
end
Theme.lit = lit
-- ── builders ────────────────────────────────────────────────────────────────────────────────────────────────
function Theme.box(parent, x, y, w, h, o)
	o = o or {}
	local f = new("Frame", { BackgroundColor3 = o.color or (o.grad and Color3.new(1, 1, 1)) or C.paper, BackgroundTransparency = o.trans or (if o.color or o.grad then 0 else 1) })
	place(f, x, y, w, h, o)
	if o.clip then f.ClipsDescendants = true end
	if o.corner then Theme.corner(f, o.corner) end
	if o.stroke then Theme.stroke(f, o.stroke, o.strokeColor, o.strokeTrans) end
	if o.grad or o.gradTrans then Theme.grad(f, o.grad, o.gradRot, o.gradTrans) end
	f.Parent = parent
	return f
end
local box = Theme.box
local AX = { l = Enum.TextXAlignment.Left, c = Enum.TextXAlignment.Center, r = Enum.TextXAlignment.Right }
local AY = { t = Enum.TextYAlignment.Top, m = Enum.TextYAlignment.Center, b = Enum.TextYAlignment.Bottom }
function Theme.text(parent, str, x, y, w, h, o)
	o = o or {}
	if onGlass(parent) then
		o = table.clone(o)
		o.color = lit(o.color or C.ink)
		if o.font == F.hand or o.font == F.handBold then
			o.font = if o.font == F.hand then F.body else F.bold
			o.size = math.floor((o.size or Theme.S.body) * 0.84)
		end
	elseif (o.font == F.hand or o.font == F.handBold) and o.color and o.color.R * 0.3 + o.color.G * 0.59 + o.color.B * 0.11 > 0.6 then -- light writing in the open air was never a pen's
		o = table.clone(o)
		o.font, o.size = F.italic, math.floor((o.size or Theme.S.body) * 0.84)
	end
	local t = new("TextLabel", {
		Text = str or "", FontFace = o.font or F.body, TextSize = o.size or Theme.S.body, TextColor3 = o.color or C.ink, TextXAlignment = AX[o.align or "l"], TextYAlignment = AY[o.v or "t"],
		TextWrapped = o.wrap ~= false, RichText = o.rich == true, LineHeight = o.lh or 1, TextTransparency = o.trans or 0,
	})
	place(t, x, y, w, h, o)
	if o.scaled then -- shrink to fit, never grow past size
		t.TextScaled = true
		new("UITextSizeConstraint", { MaxTextSize = math.min(100, (o.size or Theme.S.body) * Theme.textScale), MinTextSize = o.min or 14, Parent = t })
	end
	if o.stroke then Theme.stroke(t, o.stroke, o.strokeColor, o.strokeTrans, "text") end
	t.Parent = parent
	return t
end
local text = Theme.text

function Theme.line(parent, x1, y1, x2, y2, thick, color, o)
	o = o or {}
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local f = box(parent, (x1 + x2) / 2, (y1 + y2) / 2, len + (o.round and thick or 0), thick, { color = color or C.ink, trans = o.trans or 0, anchor = { 0.5, 0.5 }, rot = math.deg(math.atan2(dy, dx)), z = o.z, name = o.name })
	if o.round then Theme.corner(f, 0.5) end
	return f
end
function Theme.dashes(parent, x1, y1, x2, y2, thick, color, o)
	o = o or {}
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local step = (o.dash or 14) + (o.gap or 10)
	for i = 0, math.floor(len / step) do
		local a, b = i * step / len, math.min(1, (i * step + (o.dash or 14)) / len)
		if a < 1 then Theme.line(parent, x1 + dx * a, y1 + dy * a, x1 + dx * b, y1 + dy * b, thick, color, o) end
	end
end
-- a printer's flourish: thin double rule with a lozenge
function Theme.rule(parent, x, y, w, color, o) -- a hair of gold that fades at both ends, a lozenge in the middle
	o = o or {}
	color = color or C.inkSoft
	if onGlass(parent) then color = C.gilt end
	local z = o.z
	box(parent, x, y, w * 0.5 - 14, 2, { color = color, grad = { color, color }, gradRot = 0, gradTrans = { 1, 0.1 }, z = z })
	box(parent, x + w * 0.5 + 14, y, w * 0.5 - 14, 2, { color = color, grad = { color, color }, gradRot = 0, gradTrans = { 0.1, 1 }, z = z })
	box(parent, x + w * 0.5, y + 1, 9, 9, { color = color, rot = 45, anchor = { 0.5, 0.5 }, z = z })
end

local tones = {
	cream = { "#f4e6c2", "#e9d3a1", "#b48d53" }, old = { "#e6cd98", "#cfae72", "#8f6a39" }, white = { "#fbf4e2", "#f0e3c4", "#bfa67a" },
	grey = { "#e3e1d8", "#cfccc0", "#8f8c80" }, blue = { "#d8e0e0", "#bccacc", "#7f9094" }, rose = { "#f0d5bd", "#dfb596", "#a36e50" }, green = { "#dbe0c2", "#bcc697", "#7c8a57" },
}
Theme.tones = tones
function Theme.parchment(parent, x, y, w, h, o)
	o = o or {}
	local t = tones[o.tone or "cream"] or tones.cream
	local light, mid, edge = hex(t[1]), hex(t[2]), hex(t[3])
	local r = Theme.rng((o.seed or 1) + w * 3 + h)
	local sheet = new("Frame", { BackgroundTransparency = 1, Name = o.name or "Sheet" })
	place(sheet, x, y, w, h, o)
	if Theme.image("ui_sheet") then -- real paper: a torn sheet, its fibres, and (big sheets) the folds it was carried in
		local m = math.min(w, h)
		if o.shadow ~= false then Theme.shadow(sheet, 3, 3, w - 6, h - 6, o.lift or math.clamp(m / 34, 5, 15), 1) end
		local k = math.clamp(m / 620, 0.16, 0.62)
		local out = 15 * k - 1
		Theme.picture(sheet, "ui_sheet", -out, -out, w + out * 2, h + out * 2, { slice = 128, of = 1024, k = k, color = mid:Lerp(light, 0.72), z = 3, name = "Base" })
		local face = box(sheet, 3, 3, w - 6, h - 6, { z = 4, name = "Face" })
		if m > 90 then box(face, 0, 0, w - 6, h - 6, { color = edge, grad = { edge }, gradRot = 62, gradTrans = { 1, 0.94, 0.7 }, z = 1 }) end
		local tile = texture(face, "ui_paper", if m < 90 then 0.3 else 0.05, 512)
		if tile then tile.ZIndex = 2 end
		if o.folds ~= false and o.stain ~= false and w > 300 and h > 210 then
			Theme.picture(face, "ui_folds", 0, 0, w - 6, h - 6, { trans = o.foldTrans or 0.12, z = 3 })
		end
	else
		if o.shadow ~= false then
			local k = math.clamp(math.min(w, h) / 40, 5, 16)
			box(sheet, k * 0.7, k, w, h, { color = C.shadow, trans = 0.62, corner = 6, z = 1, rot = r(-0.4, 0.4) })
			box(sheet, k * 1.4, k * 1.9, w - 6, h - 4, { color = C.shadow, trans = 0.82, corner = 10, z = 1, rot = r(-0.6, 0.6) })
		end
		if o.deckle ~= false then
			-- torn edge: many small crooked scraps, a darker layer behind a lighter one, sizes all different
			local thick = math.clamp(math.min(w, h) / 9, 10, 26)
			for pass = 1, 2 do
				local span = math.clamp(math.max(w, h) / (if pass == 1 then 13 else 17), 26, 84)
				local col, out = if pass == 1 then edge else mid, if pass == 1 then 2.6 else 1
				for side = 0, 3 do
					local len = if side % 2 == 0 then w else h
					local at = 2
					while at < len - 6 do
						local L = math.min(span * r(0.45, 1.5), len - at)
						local d = r(-1, 1.2) * (if pass == 1 then 1.5 else 1.2)
						local along = at + L / 2
						local px = if side == 0 or side == 2 then along elseif side == 1 then w - thick / 2 + out + d else thick / 2 - out - d
						local py = if side == 1 or side == 3 then along elseif side == 0 then thick / 2 - out - d else h - thick / 2 + out + d
						local q = L + 9
						box(sheet, px, py, if side % 2 == 0 then q else thick, if side % 2 == 0 then thick else q, { color = col, anchor = { 0.5, 0.5 }, rot = r(-1, 1) * math.min(3.4, 110 / q), corner = 4, z = 1 + pass })
						at += L
					end
				end
			end
		end
		local base = box(sheet, 2, 2, w - 4, h - 4, { grad = { light, light, mid }, gradRot = 62, z = 4, corner = 3, name = "Base" })
		texture(base, "ui_paper", 0.35, 512, nil, 3)
		if o.stain ~= false then
			-- darkened rim and a few old stains
			local e = math.clamp(math.min(w, h) * 0.13, 10, 70)
			local dim = { 0.45, 0.86, 1 }
			box(sheet, 2, 2, w - 4, e, { color = edge, grad = { edge }, gradTrans = dim, gradRot = 90, z = 5 })
			box(sheet, 2, h - 2 - e, w - 4, e, { color = edge, grad = { edge }, gradTrans = { 1, 0.82, 0.35 }, gradRot = 90, z = 5 })
			box(sheet, 2, 2, e, h - 4, { color = edge, grad = { edge }, gradTrans = dim, gradRot = 0, z = 5 })
			box(sheet, w - 2 - e, 2, e, h - 4, { color = edge, grad = { edge }, gradTrans = { 1, 0.86, 0.45 }, gradRot = 0, z = 5 })
			if w > 260 and h > 160 then
				for i = 1, 3 do
					local d = r(0.12, 0.34) * math.min(w, h)
					box(sheet, r(0.1, 0.9) * (w - d), r(0.08, 0.92) * (h - d), d, d * r(0.7, 1), { color = edge, trans = 0.9, corner = 0.5, rot = r(0, 90), z = 5 })
				end
				local d = math.clamp(math.min(w, h) * 0.2, 60, 130) -- where somebody stood a mug
				if o.mug ~= false and r() > 0.45 then
					local q = box(sheet, r(0.55, 0.92) * (w - d), r(0.6, 0.95) * (h - d), d, d, { corner = 0.5, z = 5 })
					Theme.stroke(q, 4, edge, 0.72)
				end
				for i = 1, math.clamp(math.floor(w * h / 26000), 4, 26) do -- fibres in the paper
					box(sheet, r(12, w - 40), r(12, h - 12), r(8, 26), 1, { color = edge, trans = r(0.45, 0.75), rot = r(-35, 35), z = 5 })
				end
			end
		end
	end
	if o.lines then
		for yy = o.lineTop or 70, h - 30, o.lines do box(sheet, 26, yy, w - 52, 1, { color = C.inkBlue, trans = 0.72, z = 5 }) end
	end
	sheet:SetAttribute("Glass", false) -- ink stays ink on paper, also when the paper lies on glass
	local content = new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = sheet })
	sheet.Parent = parent
	return content, sheet
end

-- a pane of smoked glass. o = { z, anchor, name, corner, plain (no lozenges), clear 0..1, tint } → Frame (attribute Glass)
function Theme.glass(parent, x, y, w, h, o)
	o = o or {}
	local f = new("Frame", { BackgroundTransparency = 1, Name = o.name or "Glass" })
	place(f, x, y, w, h, { anchor = o.anchor, z = o.z, order = o.order })
	f:SetAttribute("Glass", true)
	local m, r = math.min(w, h), o.corner or 5
	if o.shadow ~= false then Theme.shadow(f, 4, 4, w - 8, h - 8, math.clamp(m / 30, 4, 12), 0) end
	local a, b = C.glass, C.glassLow
	if o.tint then a, b = a:Lerp(o.tint, 0.34), b:Lerp(o.tint, 0.12) end
	local body = box(f, 0, 0, w, h, { grad = { a, b }, gradRot = 90, trans = o.clear or 0.09, corner = r, z = 0, name = "Base" }) -- all of the pane is at 0: whatever is put on it needs no z of its own
	Theme.stroke(body, 1.6, C.gilt, 0.5)
	box(f, 2, 2, w - 4, math.min(h * 0.5, 90), { color = C.cream, grad = { C.cream }, gradTrans = { 0.93, 1 }, corner = r, z = 0 }) -- the light it catches along the top
	if m > 84 then
		local inner = box(f, 8, 8, w - 16, h - 16, { corner = math.max(1, r - 2), z = 0 })
		Theme.stroke(inner, 1, C.gilt, 0.84)
		if not o.plain then for i = 0, 3 do box(f, if i % 2 == 0 then 8 else w - 8, if i < 2 then 8 else h - 8, 8, 8, { color = C.gilt, rot = 45, anchor = { 0.5, 0.5 }, z = 0 }) end end
	end
	f.Parent = parent
	return f
end
function Theme.slate(parent, x, y, w, h, o) -- takes what parchment takes, returns what parchment returns
	o = o or {}
	local tint = if o.tone == "rose" then C.wax elseif o.tone == "grey" or o.tone == "blue" then C.night elseif o.tone == "green" then C.bottle else nil
	local sheet = Theme.glass(parent, x, y, w, h, { anchor = o.anchor, z = o.z, name = o.name or "Sheet", tint = tint, shadow = o.shadow, order = o.order })
	return new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = sheet }), sheet
end

local woods = { walnut = { "#7d5230", "#5e3a20", "#3c2312" }, oak = { "#b5854c", "#8f6334", "#57391c" }, dark = { "#4d311d", "#352012", "#1c1009" }, red = { "#7d3b26", "#5a2517", "#33130b" }, pale = { "#d9b57c", "#c0975c", "#83612f" } }
Theme.woods = woods
function Theme.wood(parent, x, y, w, h, o)
	o = o or {}
	local t = woods[o.tone or "walnut"]
	local a, b, c = hex(t[1]), hex(t[2]), hex(t[3])
	local r = Theme.rng((o.seed or 3) + w + h * 7)
	local vert = o.vertical
	local f = box(parent, x, y, w, h, { grad = { a, b, a, b, c }, gradRot = if vert then 0 else 90, corner = o.corner or 5, z = o.z, anchor = o.anchor, rot = o.rot, name = o.name or "Wood" })
	if o.shadow ~= false then Theme.stroke(f, 3, hex("#1b0f07"), 0.15) end
	local long, wide = if vert then h else w, if vert then w else h
	local real = Theme.image("ui_wood") ~= nil
	local n = if real then 0 else math.clamp(math.floor(wide / 9), 3, 34)
	for i = 1, n do -- grain
		local across = (i - 0.5) / n * wide + r(-3, 3)
		local len = long * r(0.25, 0.95)
		local at = r(0, long - len)
		local th = r(1, 3)
		local col = if r() > 0.3 then c else a
		local tr = r(0.5, 0.82)
		if across > 3 and across < wide - 5 then
			local g = if vert then box(f, across, at, th, len, { color = col, trans = tr }) else box(f, at, across, len, th, { color = col, trans = tr })
			Theme.corner(g, 0.5)
		end
	end
	if wide > 70 and o.knots ~= false and not real then
		for i = 1, math.clamp(math.floor(w * h / 240000), 1, 4) do
			local kx, ky = r(0.08, 0.92) * w, r(0.2, 0.8) * h
			for j = 3, 1, -1 do box(f, kx, ky, (if vert then 7 else 26) * j * 0.6, (if vert then 26 else 7) * j * 0.6, { color = if j == 2 then b else c, trans = 0.6, corner = 0.5, anchor = { 0.5, 0.5 } }) end
		end
	end
	if real then -- every board is cut from another part of the tree
		local hold = box(f, 0, 0, w, h, { clip = true, name = "Grain" })
		if o.corner ~= 1 then Theme.corner(hold, o.corner or 5) end
		local ox, oy = math.floor(r(0, 511)), math.floor(r(0, 511))
		local t = texture(hold, if vert then "ui_wood_v" else "ui_wood", 0, 512, nil, if o.corner == 1 then nil else (o.corner or 5))
		t.Position, t.Size = UDim2.fromOffset(-ox, -oy), UDim2.fromOffset(w + ox, h + oy)
	end
	if o.bevel ~= false then
		box(f, 0, 0, w, math.min(4, h / 5), { color = hex("#ffd9a0"), trans = 0.62, corner = 3 })
		box(f, 0, h - math.min(6, h / 5), w, math.min(6, h / 5), { color = hex("#0e0703"), trans = 0.55, corner = 3 })
	end
	return f
end
function Theme.nail(parent, x, y, d, z)
	local n = box(parent, x, y, d, d, { grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 55, corner = 0.5, anchor = { 0.5, 0.5 }, z = z or 6 })
	Theme.stroke(n, 1.5, hex("#2a1606"), 0.2)
	box(n, d * 0.2, d * 0.44, d * 0.6, math.max(1, d * 0.1), { color = hex("#4a2f0c"), rot = 32, trans = 0.2 })
	return n
end
function Theme.woodFrame(parent, x, y, w, h, o) -- a dark border with two gold lines round whatever it holds
	o = o or {}
	local th = o.thick or 34
	local f = new("Frame", { BackgroundTransparency = 1, Name = "WoodFrame" })
	place(f, x, y, w, h, o)
	Theme.shadow(f, 0, 0, w, h, 16, 1)
	for _, q in { { 0, 0, w, th }, { 0, h - th, w, th }, { 0, th, th, h - th * 2 }, { w - th, th, th, h - th * 2 } } do box(f, q[1], q[2], q[3], q[4], { color = C.glass, z = 2 }) end
	Theme.stroke(box(f, 0, 0, w, h, { z = 4, corner = 4 }), 1.6, C.gilt, 0.45)
	Theme.stroke(box(f, th - 3, th - 3, w - th * 2 + 6, h - th * 2 + 6, { z = 4 }), 2, C.gilt, 0.2)
	for i = 0, 3 do box(f, if i % 2 == 0 then th / 2 else w - th / 2, if i < 2 then th / 2 else h - th / 2, th * 0.36, th * 0.36, { color = C.gilt, rot = 45, anchor = { 0.5, 0.5 }, z = 5 }) end
	local inner = box(f, th, th, w - th * 2, h - th * 2, { z = 2, name = "Inner" })
	f.Parent = parent
	return inner, f
end
function Theme.brass(parent, x, y, w, h, o) -- the name plate: glass now, with its gold line
	o = o or {}
	if o.metal or (o.screws == false and math.min(w, h) < 60) then -- a small real piece of metal: a slider's knob, a pin
		local f = box(parent, x, y, w, h, { grad = { hex("#f6e2ae"), C.gilt, hex("#8d6a33") }, gradRot = 82, corner = o.corner or 4, z = o.z, anchor = o.anchor, name = o.name or "Brass", rot = o.rot })
		Theme.stroke(f, 1.5, C.shadow, 0.3)
		return f
	end
	return Theme.glass(parent, x, y, w, h, { corner = o.corner, z = o.z, anchor = o.anchor, name = o.name or "Brass", plain = true })
end
function Theme.ribbon(parent, x, y, w, h, o) -- a heading: no ribbon any more, dark air behind the words and a gold line that runs out to both sides
	o = o or {}
	local f = new("Frame", { BackgroundTransparency = 1, Name = "Ribbon" })
	place(f, x, y, w, h, { anchor = o.anchor, z = o.z, name = o.name })
	f:SetAttribute("Glass", true)
	box(f, -w * 0.12, 0, w * 1.24, h, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = { 1, 0.12, 0.05, 0.12, 1 }, z = 1 })
	for _, yy in { 0, h - 2 } do box(f, -w * 0.12, yy, w * 1.24, 2, { color = C.gilt, grad = { C.gilt }, gradRot = 0, gradTrans = { 1, 0.25, 0.1, 0.25, 1 }, z = 2 }) end
	local lab = text(f, o.text or "", 14, 0, w - 28, h, { font = o.font or F.head, size = o.size or h * 0.62, color = o.textColor or C.cream, align = "c", v = "m", scaled = true, z = 3 })
	f.Parent = parent
	return f, lab
end
function Theme.waxSeal(parent, cx, cy, d, o)
	o = o or {}
	local col = o.color or C.wax
	local r = Theme.rng(o.seed or 5)
	local f = new("Frame", { BackgroundTransparency = 1, Name = o.name or "WaxSeal" })
	place(f, cx, cy, d, d, { anchor = { 0.5, 0.5 }, z = o.z, rot = o.rot })
	local real = Theme.image("ui_wax1") ~= nil
	if real then -- poured, pressed and still a little wet
		local v = 1 + (o.seed or 5) % 2
		local e = d * 1.12
		local off = (d - e) / 2
		Theme.picture(f, "ui_wax_shadow", off + d * 0.03, off + d * 0.055, e, e, { trans = 0.25, z = 1 })
		Theme.picture(f, "ui_wax" .. v, off, off, e, e, { color = Theme.shade(col, 1.25), z = 2 })
		Theme.picture(f, "ui_wax_shine" .. v, off, off, e, e, { z = 7, trans = 0.05 })
	else
		box(f, d * 0.06, d * 0.09, d, d, { color = C.shadow, trans = 0.6, corner = 0.5, z = 1 })
	end
	for i = 1, if real then 0 else 11 do -- the squeezed-out rim
		local a = i / 11 * math.pi * 2 + r(-0.2, 0.2)
		local q = d * r(0.26, 0.42)
		local R = d * 0.5 - q * r(0.3, 0.42)
		local s = 0.72 + 0.38 * (0.5 - 0.5 * math.sin(a + 0.8))
		box(f, d / 2 + math.cos(a) * R, d / 2 + math.sin(a) * R, q, q, { color = Theme.shade(col, s), corner = 0.5, anchor = { 0.5, 0.5 }, z = 2 })
	end
	if not real then
	box(f, d * 0.08, d * 0.08, d * 0.84, d * 0.84, { grad = { Theme.shade(col, 1.45), col, Theme.shade(col, 0.72) }, gradRot = 58, corner = 0.5, z = 3 })
	local dish = box(f, d * 0.18, d * 0.18, d * 0.64, d * 0.64, { grad = { Theme.shade(col, 0.68), Theme.shade(col, 1.02) }, gradRot = 58, corner = 0.5, z = 4 })
	Theme.stroke(dish, math.max(1, d * 0.018), Theme.shade(col, 1.6), 0.45)
	end
	if o.letter then
		text(f, o.letter, d * 0.18 + d * 0.012, d * 0.18 + d * 0.016, d * 0.64, d * 0.64, { font = o.font or F.head, size = math.min(100, d * 0.5), color = Theme.shade(col, 1.9), align = "c", v = "m", z = 5, trans = 0.35, wrap = false })
		text(f, o.letter, d * 0.18, d * 0.18, d * 0.64, d * 0.64, { font = o.font or F.head, size = math.min(100, d * 0.5), color = Theme.shade(col, 0.42), align = "c", v = "m", z = 6, wrap = false })
	end
	if not real then box(f, d * 0.24, d * 0.15, d * 0.2, d * 0.09, { color = C.white, trans = 0.62, corner = 0.5, rot = -32, z = 7 }) end
	f.Parent = parent
	return f
end

-- ── glyphs ──────────────────────────────────────────────────────────────────────────────────────────────────
local glyphs = {
	gamepad = { Confirm = "A", Back = "B", Interact = "X", Journal = "Y", Cast = "RT", Ward = "LT", Sprint = "LB", Next = "RB", Prev = "LB", Pause = "≡", Dodge = "B", Jump = "A", Alt = "X", Extra = "Y", Stick = "L", Look = "R", Flick = "▸", Map = "▴", Inspect = "R3" },
	keyboard = { Confirm = "↵", Back = "Q", Interact = "E", Journal = "J", Cast = "LMB", Ward = "RMB", Sprint = "⇧", Next = "E", Prev = "Z", Pause = "P", Dodge = "Q", Jump = "␣", Alt = "F", Extra = "R", Stick = "WS", Look = "◎", Flick = "G", Map = "M", Inspect = "V" },
}
local btnColor = { A = hex("#3f8a4a"), B = hex("#a3322a"), X = hex("#2f62a8"), Y = hex("#c79224") }
function Theme.glyphText(action, d)
	d = d or Theme.device()
	if d == "touch" then return nil end
	return (glyphs[d] or glyphs.keyboard)[action] or action
end
function Theme.glyph(parent, action, cx, cy, size, o)
	o = o or {}
	local f = new("Frame", { BackgroundTransparency = 1, Name = "Glyph" })
	place(f, cx, cy, size, size, { anchor = { 0.5, 0.5 }, z = o.z or 8 })
	local d = box(f, 0, 0, size, size, { grad = { hex("#2a2422"), hex("#0c0a09") }, corner = 0.5, stroke = math.max(1.5, size * 0.045), strokeColor = C.cream, strokeTrans = 0.25 })
	local l = text(d, "", 0, 0, size, size, { font = F.bold, size = size * 0.56, color = C.paperLight, align = "c", v = "m", wrap = false, scaled = true })
	local con = Theme.onDevice(function(dv)
		local g = Theme.glyphText(action, dv)
		f.Visible = g ~= nil
		if not g then return end
		l.Text = g
		local bc = dv == "gamepad" and btnColor[g]
		l.TextColor3 = if bc then Theme.shade(bc, 1.5):Lerp(C.white, 0.35) else C.cream
		d.BackgroundColor3 = Color3.new(1, 1, 1)
		local gr = d:FindFirstChildOfClass("UIGradient")
		if gr then gr.Color = if bc then Theme.seq({ Theme.shade(bc, 0.62), Theme.shade(bc, 0.2) }) else Theme.seq({ hex("#2a2422"), hex("#0c0a09") }) end
	end)
	f.Destroying:Connect(function() con:Disconnect() end)
	f.Parent = parent
	return f
end

-- ── buttons ─────────────────────────────────────────────────────────────────────────────────────────────────
local function selectionImage() -- what the pad stands on: a clean gold line with its glow
	local s = new("Frame", { Name = "Sel", BackgroundTransparency = 1, Size = UDim2.new(1, 8, 1, 8), Position = UDim2.fromOffset(-4, -4) })
	Theme.corner(s, 8)
	Theme.stroke(s, 3, hex("#ffe2a0"), 0)
	for i, q in { { 6, 0.62 }, { 14, 0.84 } } do
		local g = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, q[1], 1, q[1]), Position = UDim2.fromOffset(-q[1] / 2, -q[1] / 2), Parent = s })
		Theme.corner(g, 8 + q[1] / 2)
		Theme.stroke(g, 3 + i * 2, C.ember, q[2])
	end
	return s
end
local selShared
-- A BUTTON THAT STARTS SOMETHING IS HELD, NOT TAPPED (Jamie, 2 Jan 16:29: "harder to like accidentally click stuff, accidentally started crafting things multiple times"). Gold runs across it for a third
-- of a second; let go before, and nothing happens but the word "Hold". Works on any TextButton: Theme.holding(b, fn, seconds?) → began(input), ended(input), activated()
Theme.HOLD = 0.35
function Theme.holding(b, fn, secs)
	secs = secs or Theme.HOLD
	local now, seen, fill, word = nil, -9, nil, nil
	local function pressing(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA end
	local function drain() if fill then tween(fill, 0.15, { Size = UDim2.new(0, 0, 1, 0) }) end end
	local function began(i)
		if not pressing(i) or b:GetAttribute("Off") or now then return end
		seen = os.clock()
		if not fill or not fill.Parent then
			fill = new("Frame", { Name = "Hold", BackgroundColor3 = Color3.fromRGB(255, 236, 170), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 30, Parent = b })
			Theme.corner(fill, 5)
		end
		local mine, from = {}, i.Position
		now = mine
		fill.Size = UDim2.new(0, 0, 1, 0)
		tween(fill, secs, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Linear)
		task.delay(secs, function()
			if now ~= mine then return end
			now = nil
			drain()
			if b.Parent and (typeof(from) ~= "Vector3" or (i.Position - from).Magnitude < 24) then fn() end -- a finger that slid was turning the page
		end)
	end
	local function ended(i)
		if not pressing(i) or not now then return end
		now, seen = nil, os.clock()
		drain()
		if word and word.Parent then word:Destroy() end -- and it is said how
		word = new("TextLabel", { Name = "HoldWord", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0, -38), Font = Enum.Font.SourceSansBold, TextSize = 28, Text = "Hold it a moment", TextColor3 = Color3.fromRGB(255, 244, 214), TextStrokeTransparency = 0.2, ZIndex = 31, Parent = b })
		local w = word
		task.delay(1.2, function() if w.Parent then w:Destroy() end end)
	end
	local function activated() if not now and os.clock() - seen > 1 then fn() end end -- pressed by something that has no finger (a key of our own)
	return began, ended, activated
end
local THUMB = 106 -- the least a thumb should have to hit, in panel units (about 41 points on a phone)
-- makes any TextButton behave: hover lift, press squash, sounds. o = {on, lift, hover=function(bool), sound, tilt}
function Theme.wire(b, o)
	o = o or {}
	selShared = selShared or selectionImage()
	b.SelectionImageObject = selShared
	local s = scaler(b, "Press")
	local hovered = false
	local baseRot = b.Rotation
	local function hover(on)
		if on == hovered then return end
		hovered = on
		if b:GetAttribute("Off") then return end
		tween(s, 0.16, { Scale = if on then (o.lift or 1.045) else 1 }, Enum.EasingStyle.Back)
		if o.tilt then tween(b, 0.2, { Rotation = if on then baseRot + o.tilt else baseRot }, Enum.EasingStyle.Back) end
		if on then Theme.sound("hover", { vol = 0.5 }) end
		if o.hover then o.hover(on) end
	end
	b.MouseEnter:Connect(function() hover(true) end)
	b.MouseLeave:Connect(function() hover(false) end)
	b.SelectionGained:Connect(function() hover(true) end)
	b.SelectionLost:Connect(function() hover(false) end)
	local function down(i)
		if b:GetAttribute("Off") then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA then tween(s, 0.07, { Scale = 0.94 }) end
	end
	local function up(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA then
			tween(s, 0.22, { Scale = if hovered and i.UserInputType ~= Enum.UserInputType.Touch then (o.lift or 1.045) else 1 }, Enum.EasingStyle.Back)
		end
	end
	local last = 0
	local function act()
		if b:GetAttribute("Off") then
			Theme.sound("bad", { vol = 0.6 })
			Theme.shake(b, 7, 0.25)
			return
		end
		if os.clock() - last < 0.18 then return end
		last = os.clock()
		s.Scale = 0.95
		tween(s, 0.25, { Scale = if hovered then (o.lift or 1.045) else 1 }, Enum.EasingStyle.Back)
		if o.sound ~= false then Theme.sound(o.sound or "press") end
		if o.on then o.on() end
	end
	if o.hold then
		local began, ended, activated = Theme.holding(b, act, if o.hold == true then nil else o.hold)
		local down0, up0 = down, up
		down, up, act = function(i) down0(i) began(i) end, function(i) up0(i) ended(i) end, activated
	end
	b.InputBegan:Connect(down)
	b.InputEnded:Connect(up)
	b.Activated:Connect(act)
	return b, act, down, up
end
function Theme.button(parent, x, y, w, h, o) -- bare hit area with behaviour; draw into it yourself
	o = o or {}
	local b = new("TextButton", { Name = o.name or "Button", Size = UDim2.fromOffset(w, h) })
	place(b, x, y, w, h, o)
	local _, act, down, up = Theme.wire(b, o)
	if Theme.device() == "touch" then -- a thumb is wider than it looks: the button answers a little outside its edges (o.reach = how far)
		local far = o.reach or 8
		local rx, ry = math.clamp((THUMB - w) / 2, 0, far), math.clamp((THUMB - h) / 2, 0, far)
		if rx + ry > 0 then
			local r = new("TextButton", { Name = "Reach", Size = UDim2.fromOffset(w + rx * 2, h + ry * 2), Position = UDim2.fromOffset(-rx, -ry), ZIndex = -1, Selectable = false, Parent = b })
			r.InputBegan:Connect(down)
			r.InputEnded:Connect(up)
			r.Activated:Connect(act)
		end
	end
	b.Parent = parent
	return b
end
-- the button. color: nil = dark glass, "green" = the one thing to do (gold), "red" = cannot be undone, "dark"/"ghost" = quiet
function Theme.brassButton(parent, x, y, w, h, o)
	o = table.clone(o or {})
	local kind, glow, l = o.color or "brass", nil, nil
	local gold = kind == "green"
	local own = o.hover
	o.lift = o.lift or 1.02
	function o.hover(on)
		if glow and glow.Parent then tween(glow, 0.18, { BackgroundTransparency = if on then (if gold then 0.35 else 0.55) else 1 }) end
		if own then own(on) end
	end
	local b = Theme.button(parent, x, y, w, h, o)
	Theme.shadow(b, 2, 2, w - 4, h - 4, 5, 1)
	local a, c = hex("#2b2420"), hex("#120e0c")
	if gold then a, c = hex("#efd395"), hex("#b98a41") elseif kind == "red" then a, c = hex("#5c1a1c"), hex("#2a0b0d") elseif kind == "dark" or kind == "ghost" then a, c = C.glass, C.glassLow end
	local p = box(b, 0, 0, w, h, { grad = { a, c }, gradRot = 90, trans = if gold then 0 elseif kind == "dark" or kind == "ghost" then 0.35 else 0.05, corner = 5, z = 2, name = "Plate" })
	p:SetAttribute("Glass", not gold)
	Theme.stroke(p, if gold then 1.5 else 1.8, if gold then hex("#fff0c6") elseif kind == "red" then hex("#d9776a") else C.gilt, if gold then 0.2 else 0.35)
	glow = box(b, 0, 0, w, h, { color = if gold then C.white else C.gilt, grad = { C.white }, gradRot = 0, gradTrans = { 0.1, 0.75, 1 }, corner = 5, z = 3, name = "Glow" })
	glow.BackgroundTransparency = 1
	if h > 60 and w > 190 then for _, q in { 0, 1 } do box(b, if q == 0 then 15 else w - 15, h / 2, 7, 7, { color = if gold then hex("#6b4a18") else C.gilt, rot = 45, anchor = { 0.5, 0.5 }, z = 4 }) end end
	local gx = if o.action then math.min(h * 0.62, 52) else 0
	l = text(b, o.text or "", 30 + (if gx > 0 then gx + 4 else 0), 0, w - 60 - (if gx > 0 then gx + 4 else 0), h - 2, { font = o.font or F.head, size = o.size or math.min(46, h * 0.54), color = C.white, align = "c", v = "m", scaled = true, z = 9 })
	l.TextColor3 = if gold then hex("#1d1206") else C.cream
	l.Name = "Label"
	if gx > 0 then Theme.glyph(b, o.action, 22 + gx / 2, h / 2, gx, { z = 9 }) end
	return b
end
function Theme.paperButton(parent, x, y, w, h, o) -- a slip of paper pinned to the desk
	o = o or {}
	local b = Theme.button(parent, x, y, w, h, { on = o.on, rot = o.rot, z = o.z, anchor = o.anchor, tilt = o.tilt or 0.6, lift = o.lift or 1.03, name = o.name, sound = o.sound or "paper", hover = o.hover, order = o.order })
	local content = (if onGlass(parent) or o.glass then Theme.slate else Theme.parchment)(b, 0, 0, w, h, { tone = o.tone or "white", seed = o.seed or 2, z = 2, stain = h > 60, mug = false })
	local l = text(content, o.text or "", o.padL or 24, 4, w - (o.padL or 24) - (o.padR or 20), h - 8, { font = o.font or F.hand, size = o.size or 34, color = o.color or C.ink, align = o.align or "l", v = "m", scaled = true, min = 20, rich = o.rich })
	l.Name = "Label"
	return b, content, l
end
function Theme.label(b) return b:FindFirstChild("Label", true) end
function Theme.enable(b, on)
	b:SetAttribute("Off", if on then nil else true)
	local veil = b:FindFirstChild("Veil")
	if on and veil then veil:Destroy() end
	if not on and not veil then
		new("Frame", { Name = "Veil", Size = UDim2.new(1, 4, 1, 4), Position = UDim2.fromOffset(-2, -2), BackgroundColor3 = hex("#4a3a2a"), BackgroundTransparency = 0.45, ZIndex = 20, Parent = b }, { new("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	end
end
-- round wax "close" button, top right of most panels
function Theme.closeButton(parent, cx, cy, on)
	local d = 74
	local b = Theme.button(parent, cx, cy, d, d, { anchor = { 0.5, 0.5 }, on = on, sound = "back", z = 40, name = "Close", reach = 20 })
	local x = box(b, 0, 0, d, d, { grad = { hex("#2b2420"), hex("#0e0b0a") }, corner = 0.5, stroke = 2, strokeColor = C.gilt, strokeTrans = 0.25, z = 2 })
	Theme.line(x, d * 0.36, d * 0.36, d * 0.64, d * 0.64, 3, C.cream, { round = true })
	Theme.line(x, d * 0.64, d * 0.36, d * 0.36, d * 0.64, 3, C.cream, { round = true })
	Theme.glyph(b, "Back", d * 0.9, d * 0.88, 36, { z = 12 })
	return b
end
-- ROBLOX'S OWN BUTTONS on glass: they have the top left, and a tap there is theirs whatever one draws. right, height = where they end, in the units of a canvas that fills the screen less the notch; 0, 0 otherwise
function Theme.pills(canvas)
	if Theme.device() ~= "touch" then return 0, 0 end
	local okB, r = pcall(function() return (game:GetService("GuiService") :: any).TopbarInset end)
	local k = canvas.AbsoluteSize.Y / math.max(1, canvas.Size.Y.Offset)
	if k <= 0 then return 0, 0 end
	if not (okB and typeof(r) == "Rect" and r.Height > 0) then return 210 / k, 58 / k end
	return math.max(0, r.Min.X - canvas.AbsolutePosition.X) / k, r.Height / k
end
-- LEAVE: a clear word at the top left, the same place on every screen (Jamie, 2 Jan 16:29: "no option to cancel"); on glass it stands in the free strip right beside Roblox's buttons
function Theme.leaveAt(canvas) -- x, y, w, h in the canvas's own units
	local right, bar = Theme.pills(canvas)
	if bar == 0 then return 24, 116, 230, 80 end
	return right + 22, bar * 0.13, 230, bar * 0.74
end
function Theme.leave(parent, canvas, on)
	local x, y, w, h = Theme.leaveAt(canvas)
	local b = Theme.brassButton(parent, x, y, w, h, { name = "Leave", text = "Leave", size = if h > 90 then 46 else 38, z = 60, sound = "back", on = on })
	b.Selectable = false
	if Theme.device() ~= "touch" then Theme.glyph(b, "Back", 226, 76, 40, { z = 12 }) end
	return b
end
-- a meter in a brass tube. returns set(0..1, instant?)
function Theme.meter(parent, x, y, w, h, o) -- a slim dark groove that fills with light
	o = o or {}
	local th = math.clamp(h * 0.42, 7, 16)
	local f = box(parent, x, y, w, h, { z = o.z, name = "Meter" })
	local t = box(f, 0, (h - th) / 2, w, th, { color = C.glassLow, trans = 0.15, corner = 0.5, z = 3 })
	Theme.stroke(t, 1.4, C.gilt, 0.5)
	local col = o.color or C.lantern
	local hold = box(t, 2, 2, w - 4, th - 4, { z = 4 })
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = hold })
	Theme.corner(fill, 0.5)
	local g = Theme.grad(fill, { Theme.shade(col, 0.72), Theme.shade(col, 1.1), col:Lerp(C.white, 0.35) }, 0)
	local aura = Theme.stroke(fill, 4, col, 0.78)
	return function(v, instant, color)
		v = math.clamp(v, 0, 1)
		if color then
			g.Color = Theme.seq({ Theme.shade(color, 0.72), Theme.shade(color, 1.1), color:Lerp(C.white, 0.35) })
			aura.Color = color
		end
		fill.Visible = v > 0.001
		local size = UDim2.fromScale(if v <= 0.001 then 0 else v, 1)
		if instant then fill.Size = size else tween(fill, 0.25, { Size = size }) end
	end, f
end
-- dark, slightly blue desk-shadow behind a full-screen panel; returns fade(on)
function Theme.vignette(gui, z)
	local v = new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("#0b0705"), BackgroundTransparency = 1, ZIndex = z or 0, Active = true, Parent = gui })
	return v, function(on, amount) tween(v, 0.3, { BackgroundTransparency = if on then 1 - (amount or 0.55) else 1 }) end
end
-- the desk top itself: planks across a w×h area, for full-screen work (papers, crafting)
function Theme.desk(parent, x, y, w, h, o)
	o = o or {}
	local f = box(parent, x, y, w, h, { color = C.dark, z = o.z, name = "Desk", clip = true })
	local n = o.planks or math.max(3, math.floor(h / 190))
	for i = 0, n - 1 do Theme.wood(f, -6, math.floor(i * h / n), w + 12, math.ceil(h / n) + 1, { tone = o.tone or "walnut", seed = 20 + i * 5, corner = 1, shadow = true }) end
	for i = 0, n - 1 do
		Theme.nail(f, 26, (i + 0.5) * h / n, 14, 3)
		Theme.nail(f, w - 26, (i + 0.5) * h / n, 14, 3)
	end
	box(f, 0, 0, w, h, { color = C.glassLow, trans = 0.4, z = 7 }) -- the wood is only just seen
	-- lamplight pooling in the middle
	box(f, 0, 0, w * 0.5, h, { color = C.shadow, grad = { C.shadow }, gradRot = 0, gradTrans = { 0.25, 0.75, 1 }, z = 8 })
	box(f, w * 0.5, 0, w * 0.5, h, { color = C.shadow, grad = { C.shadow }, gradRot = 0, gradTrans = { 1, 0.75, 0.25 }, z = 8 })
	box(f, 0, 0, w, h * 0.4, { color = C.shadow, grad = { C.shadow }, gradTrans = { 0.35, 1 }, z = 8 })
	box(f, 0, h * 0.6, w, h * 0.4, { color = C.shadow, grad = { C.shadow }, gradTrans = { 1, 0.35 }, z = 8 })
	return f
end
-- scrolling column with a brass thumb
function Theme.scroll(parent, x, y, w, h, o)
	o = o or {}
	local s = new("ScrollingFrame", { BackgroundTransparency = 1, ScrollBarThickness = 12, ScrollBarImageColor3 = C.brassDark, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Always, Name = o.name or "Scroll", Selectable = false })
	place(s, x, y, w, h, o)
	if o.gap then new("UIListLayout", { Padding = UDim.new(0, o.gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s }) end
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, o.padL or 8), PaddingRight = UDim.new(0, 20), Parent = s })
	s.Parent = parent
	return s
end

-- ── focus ───────────────────────────────────────────────────────────────────────────────────────────────────
local stack = {}
local function firstButton(f)
	local best, by
	for _, d in f:GetDescendants() do
		if d:IsA("GuiButton") and d.Visible and d.Selectable and d.Name ~= "Close" then
			local p = d.AbsolutePosition
			local k = p.Y * 3 + p.X
			if not by or k < by then best, by = d, k end
		end
	end
	return best or f:FindFirstChild("Close", true)
end
function Theme.focus(first) -- select within the current trap
	local top = stack[#stack]
	if not top then return end
	if first then top.first = first end
	if Theme.device() == "gamepad" then
		local t = if top.first and top.first.Parent then top.first else firstButton(top.frame)
		GuiService.SelectedObject = t
	end
end
function Theme.pushFocus(frame, first)
	local t = { frame = frame, first = first, prev = GuiService.SelectedObject }
	frame.SelectionGroup = true
	for _, d in { "Up", "Down", "Left", "Right" } do frame["SelectionBehavior" .. d] = Enum.SelectionBehavior.Stop end
	table.insert(stack, t)
	GuiService.AutoSelectGuiEnabled = false
	Theme.focus()
	return t
end
function Theme.popFocus(t)
	local i = table.find(stack, t)
	if not i then return end
	table.remove(stack, i)
	local sel = GuiService.SelectedObject
	if #stack == 0 then
		GuiService.SelectedObject = nil
	elseif i > #stack or (sel and t.frame and sel:IsDescendantOf(t.frame)) then
		local top = stack[#stack]
		if t.prev and t.prev.Parent and t.prev:IsDescendantOf(top.frame) then top.first = t.prev end
		Theme.focus()
	end
end
function Theme.focusTop() return stack[#stack] and stack[#stack].frame or nil end
Theme.onDevice(function(d)
	if #stack == 0 then return end
	if d == "gamepad" then
		if not GuiService.SelectedObject then Theme.focus() end
	else
		GuiService.SelectedObject = nil
	end
end)
RunService.Heartbeat:Connect(function() -- a selected thing was destroyed or hidden: never leave a pad player stranded
	local top = stack[#stack]
	if top and dev == "gamepad" and not top.free then
		local s = GuiService.SelectedObject
		if not s or not s:IsDescendantOf(top.frame) then
			local n = os.clock()
			if n - (top.t or 0) > 0.25 then
				top.t = n
				Theme.focus()
			end
		end
	end
end)
return Theme
