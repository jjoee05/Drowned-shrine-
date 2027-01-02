--!nonstrict
-- THE WAND WALL on this screen: a wand turning slowly in every glass case, its brass plate, and the step up to one of them. Owner: hands. Server: server/WallCases, page: UI/Case.
-- In a case (world/Hall: a museum case with velvet under curved glass) the wand LIES. Step up to it: it rises out of the glass, stands before your eyes and turns; step back: it lies down again.
-- On the three plinths the best ones always stand and turn.
-- The marks are parts with the tag "WandCase" and the attribute Case = its number (server/WallCases.place); they look OUT of the glass. Above 100 = a plinth. A brass plate with the maker's name is hung on the front of every case here.
-- Far cases hang still, and wands beyond 90 studs are not there at all: twelve wands must cost a phone nothing.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Rig = require(Shared.Rig)
local Mark = require(Shared.GuildMark)
local Case: any = { wall = {}, open = nil }
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local NEAR, FAR, SPIN, TILT, RISE = 60, 90, 0.42, math.rad(24), 0.9
local LIE, UP = V3(0, 0, -0.05), 2.75 -- from the mark: where the velvet is; how far it rises
local PLATE = CF(0, -1.52, -1.24)
local hung: { [string]: any } = {} -- number → { id, rig, mid, axis }
local folder, meshes, Camera, UI
local function opt(n) local m = script.Parent:FindFirstChild(n) local ok, r = pcall(function() return m and require(m) end) return ok and r or nil end
local function marks(tag) local r = {} for _, p in CollectionService:GetTagged(tag) do local i = p:GetAttribute("Case") if i then r[tostring(i)] = p end end return r end
-- where it is at this moment. up 0 = on the velvet, tip to the right of whoever looks; 1 = risen, leaning, tip up, turning about its own length: one always sees all of it
local function ease(x) return x * x * (3 - 2 * x) end
function Case.centre(mark: CFrame, h, up: number): CFrame
	if h.best then return mark * CF(0, h.long / 2 + 0.3, 0) end
	return mark * CF(V3(0, h.thick / 2 - 0.99, LIE.Z):Lerp(V3(0, UP, -0.5), ease(up)))
end
function Case.pose(mark: CFrame, h): CFrame
	local k = ease(h.up)
	local lean = if h.best then math.rad(9) else math.rad(88) + (TILT - math.rad(88)) * k
	return Case.centre(mark, h, h.up) * A(0, 0, lean) * A(0, h.turn, 0) * h.stand * CF(-h.mid)
end
local function hang(i, w)
	local Items = require(Shared.Items)
	local plain = Items.wandModel(w)
	local name = if Rig.exists(plain .. "_fine") then plain .. "_fine" else plain
	if not Rig.exists(name) then return nil end
	local m = marks("WandCase")[i]
	if not m then return nil end
	meshes = meshes or RS:FindFirstChild("Meshes")
	local colors = {}
	local core = Items.materials[w.core]
	if core and w.core ~= "none" then colors.core = core.color end
	local rig = Rig.new(name, { colors = colors, scale = m:GetAttribute("Scale") or (if (tonumber(i) or 0) > 100 then 1.5 else 1.12) }, folder, meshes)
	pcall(function() local F = require(Shared.ForgeMark) local b = F.look(w) if b then F.dress(rig, b) end end)
	rig:solve(CF())
	-- its own box, so that every pattern stands in the middle whatever its shape
	local lo, hi = V3(1, 1, 1) * 1e3, V3(1, 1, 1) * -1e3
	for _, it in rig.items do
		local c, s = (rig.world[it.bone] * it.off).Position, it.part.Size / 2
		lo, hi = lo:Min(c - s), hi:Max(c + s)
	end
	local tip, size = rig:boneCF("Tip"), hi - lo
	local mid = (lo + hi) / 2
	-- the long way of the model is stood upright, tip at the top
	local up = if tip then tip.Position - mid else V3(0, 0, -1)
	local stand = if size.Z >= size.X and size.Z >= size.Y then A(if up.Z < 0 then math.pi / 2 else -math.pi / 2, 0, 0) elseif size.X >= size.Y then A(0, 0, if up.X > 0 then math.pi / 2 else -math.pi / 2) else A(if up.Y < 0 then math.pi else 0, 0, 0)
	return { id = w.id, grade = w.grade, rig = rig, mid = mid, stand = stand, best = (tonumber(i) or 0) > 100, up = 0, turn = 0, thick = math.abs((stand * size).X), long = math.max(size.X, size.Y, size.Z), mark = m, far = nil }
end
local plates: { [string]: any } = {}
local function plate(i, e, mark)
	if (tonumber(i) or 0) > 100 then return end
	local p = plates[i]
	if not p then
		if not e then return end
		p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "CasePlate", true, false, false, false, false
		p.Size, p.Color, p.Material = V3(2.3, 0.46, 0.05), Color3.fromHex("#b08a45"), Enum.Material.Metal
		p.CFrame = mark.CFrame * PLATE
		p.Parent = folder
		plates[i] = p
	end
	p.Transparency = if e then 0 else 1
	local g = p:FindFirstChild("Name")
	if not g then
		g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = "Name", Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 90, 1
		for k = 1, 2 do
			local t = Instance.new("TextLabel")
			t.Name, t.BackgroundTransparency, t.TextScaled, t.TextColor3 = "L" .. k, 1, true, Color3.fromHex("#2a1a0c")
			t.FontFace = Font.new(if k == 1 then "rbxasset://fonts/families/GrenzeGotisch.json" else "rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
			t.Size, t.Position = UDim2.fromScale(0.92, if k == 1 then 0.5 else 0.34), UDim2.fromScale(0.04, if k == 1 then 0.06 else 0.58)
			t.Parent = g
		end
		g.Parent = p
	end
	g.L1.Text = if e then e.name else ""
	g.L2.Text = if e and e.wand then `{e.wand.name}, no. {e.wand.no or "?"}` else ""
	if e and e.wand and not e.wand.no then g.L2.Text = e.wand.name end
end
local function drop(i) local h = hung[i] if h then h.rig:destroy() hung[i] = nil end end
function Case._hung() return hung end -- tests
local function step(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local at = cam.CFrame.Position
	for i, h in hung do
		local want = if Case.open == i then 1 else 0
		local moves = h.up ~= want or want == 1
		if h.best then moves = (h.mark.CFrame.Position - at).Magnitude < NEAR end
		if moves or not h.done then
			h.done = true
			h.up = if want == 1 then math.min(1, h.up + dt / RISE) else math.max(0, h.up - dt / RISE)
			h.turn = if h.best or want == 1 then h.turn + dt * SPIN else ((h.turn + math.pi) % (2 * math.pi) - math.pi) * math.exp(-dt * 6) -- lying down it shows its good side again
			if h.up == 0 and not h.best then h.turn = 0 end
			h.rig:apply(Case.pose(h.mark.CFrame, h))
		end
	end
end
-- who should hang there now: twice a second, one new wand at a time
local function look()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local m, made = marks("WandCase"), false
	for i, h in hung do
		local e = Case.wall[i]
		local p = m[i]
		if not e or not e.wand or e.wand.id ~= h.id or e.wand.grade ~= h.grade or p ~= h.mark or (p.CFrame.Position - cam.CFrame.Position).Magnitude > FAR + 10 then drop(i) end
	end
	for i, p in m do
		local e = Case.wall[i]
		if not made and e and e.wand and not hung[i] and (p.CFrame.Position - cam.CFrame.Position).Magnitude < FAR then
			local ok, h = pcall(hang, i, e.wand)
			if ok and h then hung[i], made = h, true elseif not ok then warn("[HallCase] " .. tostring(h)) Case.wall[i] = { uid = e.uid, name = e.name } end
		end
		plate(i, e, p)
	end
end
-- the eye in front of the glass. The page lies on the right, so the wand has to stand left of the middle
function Case.eye(mark: CFrame, long: number, aspect: number): (CFrame, number)
	local fov, share = 40, 0.58 -- the page takes the rest
	local tan = math.tan(math.rad(fov / 2))
	local d = math.max(long * 0.62 / tan, long * 0.62 / (tan * aspect * share)) + 0.6
	local side = tan * d * aspect * (1 - share)
	return mark * CF(0, 0, -d) * A(0, math.pi, 0) * CF(side, 0, 0), fov
end
function Case.step(d) -- { i, mine, own } from the server: he has walked up to it
	local i = tostring(d.i)
	local m, e = marks("WandCase")[i], Case.wall[i]
	if not m or not e or not UI then return end
	local p = UI.open("Case", { i = i, mine = d.mine, own = d.own, e = e })
	if not p then return end
	Case.open = i
	if Camera then
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(16, 9)
		local cf, fov = Case.eye(if hung[i] then Case.centre(m.CFrame, hung[i], 1) else m.CFrame * CF(0, UP, -0.5), hung[i] and hung[i].long or 3.4, v.X / math.max(1, v.Y))
		Camera.setUIMode(true, "case")
		Camera.lock(cf, 0.8, fov)
		if not Case.lamp then -- a lamp held up to the glass, from the side: the grain and the carving show
			local a = Instance.new("Part")
			a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency, a.Size = true, false, false, false, 1, V3(0.2, 0.2, 0.2)
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromHex("#ffdcae"), 1.7, 11, false
			l.Parent = a
			a.Parent = folder
			Case.lamp = { part = a, light = l }
		end
		Case.lamp.part.CFrame = (if hung[i] then Case.centre(m.CFrame, hung[i], 1) else m.CFrame) * CF(2.6, 1.6, -3.2)
		Case.lamp.light.Enabled = true
	end
end
function Case.left() -- the page is closed
	if not Case.open then return end
	Case.open = nil
	if Case.lamp then Case.lamp.light.Enabled = false end
	if Camera then
		Camera.setUIMode(false, "case")
		Camera.release(0.6)
	end
end
function Case.start()
	Camera, UI = opt("Camera"), opt("UI")
	folder = Instance.new("Folder")
	folder.Name = "WandWall"
	folder.Parent = workspace
	Net.on("Case", function(a, d)
		if a == "wall" then
			Case.wall = d or {}
			local p = Case.open and UI and UI.panel and UI.panel()
			if p and p.case then p.case(Case.wall[Case.open]) end
			if not Case.loop then -- nothing of this runs in a shop
				Case.loop = RunService.RenderStepped:Connect(step)
				task.spawn(function() while true do look() task.wait(0.25) end end)
			end
		elseif a == "open" then Case.step(d) end
	end)
end
return Case
