--!nonstrict
-- THE FOURTEENTH SHIELD, on this screen. Owner: day. Times and shapes: Shared/HallHonour; who and when: server/HallHonour (Net "Cutscene" "HallHonour" { user, name }). The shield and its cloth: world/Area_hall, art/models/hall_set.
-- Until then a grey cloth hangs on the chimney breast. Whoever has his shield (attribute Fourteenth) always sees it bare. The one it is for looks up at it; he may walk on whenever he likes, and the hall goes on without his eyes.
local RS = game:GetService("ReplicatedStorage")
local RunService, Players, Lighting = game:GetService("RunService"), game:GetService("Players"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local H, Names, Net = require(Shared.HallHonour), require(Shared.Story.Names), require(Shared.Net)
local M = {}
local CF, V3 = CFrame.new, Vector3.new
local Audio, Camera, Theme, Hearth, Settings
local map, look, b = nil, 0, nil
local show = nil -- { t, name, mine, rung, shot, walk }
local function sound(name, at, vol, pitch) if Audio and Audio.play then pcall(Audio.play, name, at, { vol = vol, pitch = pitch }) end end
local function bind(m)
	local s, v = m:FindFirstChild("Prop_hall_shield_14", true), m:FindFirstChild("Prop_hall_veil", true)
	if not s or not v then return nil end
	local q = { cloth = {}, shield = {}, at = {} }
	for _, p in v:GetDescendants() do if p:IsA("BasePart") then table.insert(q.cloth, { p = p, home = p.CFrame, tr = p.Transparency }) end end
	for _, p in s:GetDescendants() do if p:IsA("BasePart") then
		table.insert(q.shield, { p = p, full = p.Color, gilt = string.find(tostring(p:GetAttribute("Mesh") or p.Name), "charge") ~= nil })
		q.mid = q.mid or p.CFrame.Position
	end end
	if #q.cloth == 0 or not q.mid then return nil end
	for i = 1, H.N do
		local g = m:FindFirstChild("Prop_hall_shield_" .. i, true)
		local p = g and g:FindFirstChildWhichIsA("BasePart", true)
		q.at[i] = p and p.CFrame.Position or q.mid
	end
	local hearth = m:FindFirstChild("Hearth", true)
	q.floor = q.mid.Y - 2 - (if hearth and hearth:IsA("BasePart") then hearth.CFrame.Position.Y else q.mid.Y - 15)
	return q
end
local function veil(s) -- s seconds after it let go; nil = it was never there
	for _, o in b.cloth do
		if s == nil then o.p.Transparency = 1
		else
			local down, turn, thin = H.cloth(s, b.floor)
			local nail = CF(b.mid + V3(-1.9, 2.2, 0)) -- it hangs by one nail a moment longer
			o.p.CFrame = CF(0, -down, 0) * nail * CFrame.Angles(0, 0, turn) * nail:Inverse() * o.home
			o.p.Transparency = o.tr + (1 - o.tr) * thin
		end
	end
end
local GOLD = Color3.fromRGB(255, 226, 160)
local function gild(k) for _, o in b.shield do if o.gilt then o.p.Color = o.full:Lerp(GOLD, k) end end end

-- words: the maker's name and his shop, low in the middle; at the end whose shield it is
local gui, scale, line, under, head, whose
local function words()
	if gui then return end
	gui = Theme.new("ScreenGui", { Name = "HallHonour", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local f = Theme.new("Frame", { Name = "Words", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromOffset(1400, 230), Parent = gui })
	scale = Theme.new("UIScale", { Parent = f })
	local o = { align = "c", v = "m", color = Color3.fromRGB(246, 232, 204), stroke = 2.5, strokeColor = Color3.fromRGB(20, 14, 10), strokeTrans = 0.25, wrap = false }
	local function t(y, h, size, font) local q = table.clone(o) q.size, q.font = size, font return Theme.text(f, "", 0, y, 1400, h, q) end
	line, under = t(40, 90, 68, Theme.F.head), t(134, 54, 36, Theme.F.italic)
	head, whose = t(20, 60, 40, Theme.F.italic), t(84, 110, 88, Theme.F.head)
end
local function say(t, s)
	local i, k = H.name(t)
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize
	if v and v.X > 0 then scale.Scale = math.clamp(math.min(v.X / 1500, v.Y / 900), 0.42, 1.6) end
	local w = i and Names.vanished[i]
	line.Text, under.Text = w and w.name or "", w and w.shop or ""
	local c = H.card(t)
	head.Text, whose.Text = if c > 0 then "The fourteenth, for the one who lit the lamps" else "", if c > 0 then s.name else ""
	for l, a in { [line] = k, [under] = k * 0.85, [head] = c, [whose] = c } do
		l.TextTransparency = 1 - a
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then st.Transparency = 1 - 0.75 * a end
	end
end
local grade, glow, blaze
local function lamps()
	if grade and grade.Parent and glow.Parent then return end
	grade = Theme.new("ColorCorrectionEffect", { Name = "HonourDark", Parent = Lighting })
	local function light(name, at, range, color)
		local p = Theme.new("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CF(at), Parent = workspace })
		return p, Theme.new("PointLight", { Range = range, Brightness = 0, Color = color, Shadows = false, Parent = p })
	end
	local g, gl = light("HonourGlow", b.mid, 14, Color3.fromRGB(255, 206, 130))
	local f, fl = light("HonourBlaze", b.mid + V3(0, -b.floor + 2, -5), 46, Color3.fromRGB(255, 138, 58))
	glow, blaze = { Parent = true, p = g, l = gl }, { p = f, l = fl }
end
local function clear()
	if grade then grade:Destroy() glow.p:Destroy() blaze.p:Destroy() end
	grade, glow, blaze = nil, nil, nil
	if gui then gui:Destroy() gui = nil end
	if Hearth then Hearth.power = 1 end
end
local function drop(s) if s.shot then s.shot.stop() s.shot = nil end end

function M.begin(d)
	if type(d) ~= "table" then return end
	if show then drop(show) clear() end
	local me = Players.LocalPlayer
	show = { t = 0, name = if type(d.name) == "string" and d.name ~= "" then d.name else "A wandmaker", mine = me and d.user == me.UserId, rung = 0, walk = 0, fell = false, up = false }
	look = 0
end
function M.step(dt)
	look -= dt
	if look <= 0 then
		look = 1
		local m = workspace:FindFirstChild("Area_hall")
		if m ~= map or not b or not b.cloth[1].p.Parent then map = m b = m and bind(m) or nil end
		if b and not show and not b.open and Players.LocalPlayer:GetAttribute("Fourteenth") then b.open = true veil(nil) end -- his own, from an earlier day. (In the night it is given the show opens it)
	end
	local s = show
	if not s then return end
	if not b then s.t += dt if s.t > 6 then show = nil end return end -- the hall is not here yet
	if not s.on then s.on, s.t = true, 0 words() lamps() end
	s.t += dt
	local t = s.t
	if t >= H.END then
		drop(s) clear() gild(0) veil(nil)
		b.open, show = true, nil
		return
	end
	if s.mine and Camera and Camera.cutscene then
		if not s.shot and not s.free then
			s.shot = Camera.cutscene(function()
				local back, up = H.eye(s.t)
				local eye = b.mid + V3(0, -up, -back)
				return CFrame.lookAt(eye, b.mid + V3(0, 2.2 - 2.2 * math.clamp((s.t - H.HUSH) / 1.2, 0, 1), 0)), 58
			end, { hold = true, blend = 1.4, sway = 0.3 })
		end
		local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		s.walk = if hum and hum.MoveDirection.Magnitude > 0.5 then s.walk + dt else 0
		if s.shot and t > 2.5 and s.walk > 0.5 then s.free = true drop(s) end -- he would rather walk
	end
	local k = H.dark(t)
	grade.Brightness, grade.Contrast, grade.Saturation = -0.11 * k, 0.1 * k, -0.15 * k
	if Hearth then Hearth.power = H.fire(t) end
	blaze.l.Brightness = math.max(0, 5 * (H.fire(t) - 1))
	local i, n = H.name(t)
	if i and i > s.rung then
		s.rung = i
		glow.p.CFrame = CF(b.at[i] + V3(0, 0.4, -2.2))
		sound("bell_silver", b.at[i], 0.45, 0.7 * 2 ^ (({ 0, 2, 3, 5, 7, 8, 10, 12, 14, 15, 17, 19, 24 })[i] / 12))
	end
	local f = H.flare(t)
	if t > H.FALL then glow.p.CFrame = CF(b.mid + V3(0, 0.3, -2.6)) glow.l.Brightness = 6 * f + 1.2 * H.card(t) else glow.l.Brightness = 3.5 * n end
	if not b.open then veil(t - H.FALL) end
	gild(f)
	if t > H.FALL and not s.fell then s.fell = true sound("rope_snap", b.mid, 0.35, 1.5) sound("whoosh", b.mid, 0.4, 0.7) end
	if t > H.FALL + 0.55 and not s.up then s.up = true sound("ward_up", b.mid, 0.7, 0.75) sound("levelup", b.mid, 0.5, 0.9) sound("amb_fire", b.mid + V3(0, -b.floor, 0), 0.5, 1.2) end
	say(t, s)
end
function M.debug() return show, b, gui end
function M.init()
	local function get(n) local m = script.Parent:FindFirstChild(n) local ok, r = pcall(function() return m and require(m) end) return ok and r or nil end
	Audio, Camera, Hearth = get("Audio"), get("Camera"), get("HearthFire")
	Theme = require(script.Parent.UI.Theme)
	Net.on("Cutscene", function(id, d) if id == "HallHonour" then M.begin(d) end end)
end
function M.start() local told RunService.RenderStepped:Connect(function(dt) local ok, e = pcall(M.step, dt) if not ok and not told then told = true warn("[HallHonour] " .. tostring(e)) end end) end
return M
