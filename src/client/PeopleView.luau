--!nonstrict
-- PEOPLE IN THE GUILD HALL on this screen: the page of whoever I say hello to (UI/Person), and the slips with a question for me (UI/Ask), one after the other, never over another page. Owner: hands. Server: server/HallPeople.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local View: any = { queue = {}, now = nil }
local me = Players.LocalPlayer
local function opt(n) local m = script.Parent:FindFirstChild(n) local ok, r = pcall(function() return m and require(m) end) return ok and r or nil end
local function pump(UI)
	while #View.queue > 0 do
		local q = View.queue[1]
		if os.clock() > q.till then table.remove(View.queue, 1)
		elseif not UI.busy() then
			table.remove(View.queue, 1)
			View.now = q.id
			UI.open("Ask", { title = q.title, text = q.text, yes = q.yes, no = q.no, seconds = q.till - os.clock(), on = function(yes)
				if View.now == q.id then View.now = nil Net.send("Slip", q.id, yes) end
			end })
		end
		task.wait(0.25)
	end
	View.pumping = false
end
-- NAMES over heads, in the hall only: who is near, and never more than six at once, or twelve names are all one sees on a phone. Roblox' own labels are switched off for it.
local NEAR, MOST = 34, 6
local signs: { [Player]: any } = {}
function View.pick(list, at: Vector3) -- list = { { p, pos } } → the nearest few (pure)
	local r = {}
	for _, q in list do local d = (q[2] - at).Magnitude if d < NEAR then table.insert(r, { q[1], d }) end end
	table.sort(r, function(a, b) return a[2] < b[2] end)
	local on = {}
	for i = 1, math.min(MOST, #r) do on[r[i][1]] = true end
	return on
end
function View.mates() -- the three stand-ins of the test hall (server/HallMates): actors, not players, and to be met like players. → { { it, name, where its middle is } }
	local r, f = {}, workspace:FindFirstChild("Actors")
	for _, a in f and f:GetChildren() or {} do
		local n = a:IsA("BasePart") and string.match(a.Name, "^mate_(%a+)$")
		if n then table.insert(r, { a, string.upper(string.sub(n, 1, 1)) .. string.sub(n, 2), a.CFrame.Position + Vector3.new(0, 3.1, 0) }) end
	end
	return r
end
function View.names()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local list = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and h.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
		if p ~= me and r then table.insert(list, { p, r.Position, r }) end
	end
	for _, q in View.mates() do table.insert(list, { q[1], q[3], q[1], name = q[2], up = 7 }) end -- an actor stands on its own feet, a player on the middle of himself
	local on = View.pick(list, cam.CFrame.Position)
	local Theme, Look = require("./UI/Theme"), require("./UI/RankLook")
	for _, q in list do
		local p, r = q[1], q[3]
		local g = signs[p]
		if on[p] and (not g or g.Adornee ~= r) then
			if g then g:Destroy() end
			g = Theme.new("BillboardGui", { Name = "Who", Size = UDim2.fromScale(4.4, 0.95), StudsOffsetWorldSpace = Vector3.new(0, q.up or 3.9, 0), MaxDistance = NEAR + 6, LightInfluence = 0, AlwaysOnTop = false, Adornee = r, Parent = r })
			Theme.new("TextLabel", { Name = "Nm", Size = UDim2.fromScale(1, 0.62), BackgroundTransparency = 1, TextScaled = true, FontFace = Theme.F.head, TextColor3 = Theme.C.cream, TextStrokeColor3 = Theme.C.shadow, TextStrokeTransparency = 0.35, Text = q.name or p.DisplayName, Parent = g })
			Theme.new("TextLabel", { Name = "Rk", Size = UDim2.fromScale(1, 0.36), Position = UDim2.fromScale(0, 0.64), BackgroundTransparency = 1, TextScaled = true, FontFace = Theme.F.hand, TextColor3 = Theme.C.honey, TextStrokeColor3 = Theme.C.shadow, TextStrokeTransparency = 0.5, Text = "", Parent = g })
			signs[p] = g
		end
		if g then
			if g.Enabled ~= (on[p] == true) then g.Enabled = on[p] == true end
			local w = Look.NAME[p:GetAttribute("Rank")] or ""
			if g.Rk.Text ~= w then g.Rk.Text = w end
		end
	end
	for p, g in signs do if not p.Parent then g:Destroy() signs[p] = nil end end
end
local OWN = { -- what I notice of it myself
	bow = function() local C = opt("Camera") if C then C.push(Vector3.new(0, -7, -2)) C.kick(-5, 0, 0) end end,
	present = function() local V = opt("Viewmodel") if V and V.inspect then V.inspect(true) task.delay(2.6, V.inspect, false) end end,
	wave = function() local V = opt("Viewmodel") if V and V.flick then V.flick() end end,
	beckon = function() local V = opt("Viewmodel") if V and V.flick then V.flick() end end,
}
function View.greet(what)
	Net.send("Greet", what)
	if OWN[what] then pcall(OWN[what]) end
end
function View.start()
	pcall(function() require(script.Parent.Anim.hands_gestures) end)
	local Controls = opt("Controls")
	if Controls then Controls.pressed:Connect(function(a)
		local UI = opt("UI")
		if a == "Greet" and workspace:GetAttribute("Hall") == true and Controls.context == "play" and UI and not UI.busy() then UI.open("Greet", { on = View.greet }) end
	end) end
	local UI = opt("UI")
	if not UI then return end
	Net.on("Slip", function(a)
		if a.gone then
			for i = #View.queue, 1, -1 do if View.queue[i].id == a.id then table.remove(View.queue, i) end end
			if View.now == a.id then View.now = nil UI.close("Ask") end
			return
		end
		a.till = os.clock() + (a.seconds or 15)
		table.insert(View.queue, a)
		if not View.pumping then
			View.pumping = true
			task.spawn(pump, UI)
		end
	end)
	Net.on("Person", function(v) UI.open("Person", v) end)
	if workspace:GetAttribute("Hall") == true then task.spawn(function() while true do View.names() task.wait(0.4) end end) end
	-- nobody says hello to himself
	task.spawn(function()
		while true do
			task.wait(1)
			local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
			local p = r and r:FindFirstChild("Person")
			if p and p.Enabled then p.Enabled = false end
		end
	end)
end
return View
