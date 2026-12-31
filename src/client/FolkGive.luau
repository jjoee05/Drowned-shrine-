--!nonstrict
-- GIVING SOMEBODY A WAND, on the player's side. Owner: characters. There is no screen for it.
--   pad X / key E at the customer: the prompt on them (server/Customers) · touch: tap the person anywhere, or the paper tag · RB / R / wheel / the Next button: another wand in the hand
--   What they want is one line over them (attribute Wants), read from where you stand.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local ClientState = require("./ClientState")
local Controls = require("./Controls")
local Me = require("./Feel/Me")
local Theme = require("./UI/Theme")
local Give = {}
local REACH = 13 -- studs: as far as the prompt itself
-- ── another wand in the hand ───────────────────────────────────────────────────────────────────────────────
function Give.order(wands, players, mine, uid) -- the wands this player may take up, always in the same order
	local others, l = {}, {}
	for k, p in players or {} do if tostring(k) ~= tostring(uid) and p.wandId then others[p.wandId] = true end end
	for id, w in wands or {} do if not others[id] and not w.keep then table.insert(l, { id = id, w = w }) end end
	table.sort(l, function(a, b)
		local x, y = a.w.grade or 0, b.w.grade or 0
		return if x ~= y then x > y else tostring(a.id) < tostring(b.id)
	end)
	local at = 0
	for i, x in l do if x.id == mine then at = i end end
	return l, at
end
local function free()
	local d, me = ClientState.data, Me.info()
	if not me then return {}, 0, nil end
	return Give.order(d.wands, d.players, me.wandId, Players.LocalPlayer.UserId)
end
local label, labelAt = nil, 0
local function tellName(w) -- its name, for a moment, down where the hand is
	if not label or not label.Parent then
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = "FolkGive", false, 6, true
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		label = Theme.new("TextLabel", { Name = "WandName", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromScale(0.6, 0.055), BackgroundTransparency = 1, TextScaled = true, FontFace = Theme.F.head, TextColor3 = Theme.C.paperLight, TextStrokeColor3 = Theme.C.shadow, TextStrokeTransparency = 0.35, Parent = gui })
	end
	label.Text = w.name or "A wand"
	label.TextTransparency, label.TextStrokeTransparency = 0, 0.35
	labelAt = os.clock()
	local mine = labelAt
	task.delay(1.6, function() if labelAt == mine and label.Parent then Theme.tween(label, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 }) end end)
end
local swapped = 0
function Give.swap()
	if os.clock() - swapped < 0.18 then return end
	local c = ClientState.data.customer
	local l, at = free()
	if #l == 0 or (#l == 1 and at == 1) then return end
	for i = 1, #l do -- skip the one that is in the customer's hand
		local x = l[(at + i - 1) % #l + 1]
		if not (c and c.stage == "testing" and c.wandId == x.id) then
			swapped = os.clock()
			Net.send("EquipWand", x.id)
			tellName(x.w)
			return
		end
	end
end
-- ── a finger on the person ─────────────────────────────────────────────────────────────────────────────────
local function served() -- the person at the counter who may be given something
	for _, a in CollectionService:GetTagged("Actor") do
		if a:GetAttribute("Wants") and a:FindFirstChild("GiveWand") then return a end
	end
	return nil
end
Give.served = served
function Give.near(a, b, c) -- how far the finger is from the line feet to head, in heights of the person
	local d = b - a
	local len = math.max(d.Magnitude, 1)
	local t = math.clamp((c - a):Dot(d) / (len * len), 0, 1)
	return (a + d * t - c).Magnitude / len
end
function Give.tap(x, y)
	local a, cam, me = served(), workspace.CurrentCamera, Players.LocalPlayer.Character
	if not a or not cam or Controls.context ~= "play" then return false end
	local root = me and me:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - a.Position).Magnitude > REACH then return false end
	local feet, head = cam:WorldToScreenPoint(a.Position), cam:WorldToScreenPoint(a.Position + Vector3.new(0, 5.8, 0))
	if feet.Z <= 0 or head.Z <= 0 then return false end
	if Give.near(Vector2.new(feet.X, feet.Y), Vector2.new(head.X, head.Y), Vector2.new(x, y)) > 0.24 then return false end
	Net.send("OfferWand")
	return true
end
-- ── what they want ─────────────────────────────────────────────────────────────────────────────────────────
local lines = {} -- [actor] = BillboardGui
local function want(a)
	local text = a:GetAttribute("Wants")
	local g = lines[a]
	if not text or not a.Parent then
		if g then
			lines[a] = nil
			g:Destroy()
		end
		return
	end
	if not g then
		g = Theme.new("BillboardGui", { Name = "Wants", Size = UDim2.fromScale(5.2, 0.8), StudsOffsetWorldSpace = Vector3.new(0, 6.7, 0), MaxDistance = 42, LightInfluence = 0, AlwaysOnTop = false, Adornee = a, Parent = a })
		Theme.new("TextLabel", { Name = "Line", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextScaled = true, TextWrapped = true, FontFace = Theme.F.hand, TextColor3 = Theme.C.paperLight, TextStrokeColor3 = Theme.C.shadow, TextStrokeTransparency = 0.25, TextTransparency = 1, Parent = g })
		lines[a] = g
		Theme.tween(g.Line, 0.5, { TextTransparency = 0 })
	end
	g.Line.Text = text
end
local function watch(a)
	a:GetAttributeChangedSignal("Wants"):Connect(function() want(a) end)
	want(a)
end
-- ── by itself ──────────────────────────────────────────────────────────────────────────────────────────────
local shown = false
local function buttons() -- on a phone the button for another wand is only there when there is another wand
	local d = ClientState.data
	local l, at = free()
	local on = d.phase == "Day" and (#l > 1 or (#l == 1 and at == 0))
	if on == shown then return end
	shown = on
	Controls.setButtons(if on then { "Jump", "Journal", "Pause", "Next" } else nil)
end
function Give.start()
	require("./FolkSign").start() -- the ink when Hollow signs
	Controls.pressed:Connect(function(action) if action == "Next" and Controls.context == "play" then Give.swap() end end)
	-- a tap: a finger that goes down and comes up again in the same place. A finger on a button is that button's (taken)
	local fingers = {}
	UserInputService.InputBegan:Connect(function(i, taken)
		if i.UserInputType == Enum.UserInputType.Touch and not taken then fingers[i] = { i.Position, os.clock() } end
	end)
	UserInputService.InputEnded:Connect(function(i)
		local f = fingers[i]
		fingers[i] = nil
		if f and os.clock() - f[2] < 0.35 and (i.Position - f[1]).Magnitude < 18 then Give.tap(i.Position.X, i.Position.Y) end
	end)
	ClientState.changed:Connect(buttons)
	CollectionService:GetInstanceAddedSignal("Actor"):Connect(watch)
	CollectionService:GetInstanceRemovedSignal("Actor"):Connect(function(a) lines[a] = nil end)
	for _, a in CollectionService:GetTagged("Actor") do watch(a) end
end
return Give
