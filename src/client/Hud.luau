--!nonstrict
-- What the player sees of the game's state while walking about: light words on dark air, thin gold, and as little of it as possible (30 Dec: ink and gilt, see UI/Theme). Owner: controls.
--   Hud.show(on, key?)                 hides everything but the warnings (panels and cutscenes call it; also hidden by itself in cutscenes and on the title)
--   Hud.toast{text, tone="good"|"bad"|"info", icon = "coin"|"clue"|"soot"|"wand"|"bell"|"heart"|"moon"|"tick"|"cross"|"X"}   a wax-sealed note (Net "Toast" does this)
--   Hud.subtitle(speaker?, text, seconds?)   one line at the bottom (respects the Subtitles setting); Hud.subtitle() clears it
--   Hud.objective(text)                shows a goal of your own until State.objective changes
--   Hud.hurt(amount, from?)            red edge and a mark towards the danger (Net "Hurt" does this)
--   Hud.canvas                         Frame in Theme design pixels (1920×1080, a little larger on small screens) inside the safe area
-- From the state it draws: objective ribbon, sky dial with the day, purse, party lockets, mission bars, the timer candle, the countdown. It also draws every ProximityPrompt with Style Custom.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Camera = require("./Camera")
local ClientState = require("./ClientState")
local Controls = require("./Controls")
local Settings = require("./Settings")
local Viewmodel = require("./Viewmodel")
local Haptics = require("./Feel/Haptics")
local Poses = require("./Feel/Poses")
local Kit = require("./Feel/HudKit")
local FirstDay = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").FirstDay)
local DayGoal = require(Shared.DayGoal)
local DayGuide = require("./DayGuide")
local DayFair = require("./DayFair")
local DayCoach = require("./DayCoach")
local DayCase = require("./DayCase")
local RankLook = require("./UI/RankLook")
local DayJar = require("./DayJar")
local DaySheet = require("./DaySheet")
local DaySeven = require("./DaySeven")
local DayChapter = require("./DayChapter")
local DayMakers = require("./DayMakers")
local DayLetter = require("./DayLetter")
local DayDark = require("./DayDark")
local DayFog = require("./DayFog")
local DayPetals = require("./DayPetals")
local DayStorm = require("./DayStorm")
local DayKinds = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").DayKinds)
local DayKeen = require("./DayKeen")
local DayWonder = require("./DayWonder")
local Maths = require("./Feel/Maths")
local Me = require("./Feel/Me")
local Theme = require("./UI/Theme")
local Touch = require("./Feel/Touch")
local Draw = require("./UI/Draw")
local C, F, box, text, tween, hex = Theme.C, Theme.F, Theme.box, Theme.text, Theme.tween, Theme.hex
local player = Players.LocalPlayer
local Hud = { canvas = nil }

local gui, over, canvas, scaler
local hidden = {}
local visible = 1 -- 0..1, everything slides out with it
local clock = 0
local small = false -- phone or iPad: thumbs own the lower corners
local function has(p) return ClientState.data.phase == p end

-- ── stage: Theme's canvas, a touch larger on small screens and by the player's text size, with TV margins ────────
local margin = { x = 40, y = 26 }
-- On glass the HUD and the round buttons (Feel/Touch) live in the SAME box: the whole screen less the notch. Roblox's own bar takes the top left of it (bar = how far down), and the round
-- menu button the top right (corner = how far in). Before 2 Jan the HUD alone stood under Roblox's bar and lay across Map, Look and Book on Jamie's phone (shots/ref/jamie_at_cart_2jan.jpg)
local bar, corner, pills = 0, 0, 0 -- pills = where Roblox's own buttons end, from the left
local relayout = {}
local function fit()
	small = Controls.device == "touch"
	local box2 = if small then Enum.ScreenInsets.DeviceSafeInsets else Enum.ScreenInsets.CoreUISafeInsets
	if gui.ScreenInsets ~= box2 then gui.ScreenInsets = box2 end
	local s = gui.AbsoluteSize
	if s.X < 2 then return end
	local k = Theme.scaleFor(s) * Settings.get("textSize") * (if small then (if s.Y < 560 then 1.32 else 1.12) else 1)
	scaler.Scale = k
	canvas.Size = UDim2.fromOffset(s.X / k, s.Y / k)
	if GuiService:IsTenFootInterface() then margin.x, margin.y = s.X / k * 0.045, s.Y / k * 0.04 else margin.x, margin.y = if small then 24 else 40, if small then 14 else 26 end
	bar, corner, pills = 0, 0, 0
	if small then
		local okBar, free = pcall(function() return (GuiService :: any).TopbarInset end)
		bar = (if okBar and typeof(free) == "Rect" and free.Height > 0 then free.Height else 58) / k
		pills = (if okBar and typeof(free) == "Rect" and free.Width > 0 then free.Min.X - gui.AbsolutePosition.X else 220) / k
		local u, b = math.clamp(math.min(s.X, s.Y) / 390, 0.85, 1.5), Touch.PLACE.Pause
		corner = math.max(0, (b.x + b.d / 2 + 5) * u / k - margin.x)
	end
	for _, fn in relayout do fn() end
end

-- dark air behind words, thinning out to nothing: side = "l" (thick at the left), "r", "c"
local function air(parent, x, y, w, h, side, a)
	return box(parent, x, y, w, h, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = if side == "l" then { { 0, 1 }, { 0.05, 1 - (a or 0.72) }, { 0.5, 1 - (a or 0.72) * 0.8 }, { 1, 1 } } elseif side == "r" then { { 0, 1 }, { 0.5, 1 - (a or 0.72) * 0.8 }, { 0.95, 1 - (a or 0.72) }, { 1, 1 } } else { 1, 1 - (a or 0.72), 1 - (a or 0.72), 1 }, z = 0, name = "Air" })
end
-- ── objective: a strip of paper that unrolls from its seal, is written on, and rolls up again when it has been read ─
local bars = { key = "", list = {}, out = 0 } -- the job's own bars, top middle
local goal = { text = "", open = false, w = 0, readT = 0, still = 0 }
local function goalParts()
	goal.frame = box(canvas, 0, 0, 900, 150, { name = "Objective" })
	goal.clip = box(goal.frame, 44, 0, 0, 200, { clip = true })
	goal.rod = box(goal.frame, 44, 0, 2, 100, { anchor = { 0.5, 0 }, color = C.gilt, gradRot = 90, grad = { C.gilt }, gradTrans = { 1, 0, 0, 1 }, z = 5 })
	goal.seal = box(goal.frame, 26, 56, 26, 26, { anchor = { 0.5, 0.5 }, z = 8, name = "Seal" })
	box(goal.seal, 13, 13, 17, 17, { anchor = { 0.5, 0.5 }, rot = 45, color = C.glassLow, stroke = 2.5, strokeColor = C.gilt })
	box(goal.seal, 13, 13, 7, 7, { anchor = { 0.5, 0.5 }, rot = 45, color = C.brassLight, z = 2 })
end
local function placeGoal()
	if goal.frame then goal.frame.Position = UDim2.fromOffset(margin.x, margin.y + bar - (1 - visible) * (260 + bar)) end
end
local function rollTo(open)
	if goal.open == open then return end
	goal.open = open
	local w = if open then goal.w else 0
	local style = if open then Enum.EasingStyle.Quint else Enum.EasingStyle.Quad
	tween(goal.clip, if open then 0.75 else 0.4, { Size = UDim2.fromOffset(w, 200) }, style)
	tween(goal.rod, if open then 0.75 else 0.4, { Position = UDim2.fromOffset(44 + w, goal.y or 0) }, style)
	goal.rod.Visible = false
	Me.sound("paper", nil, { vol = if open then 0.4 else 0.2, pitch = if open then 1 else 1.25, group = "UI" })
end
local function writeGoal(str, title)
	if title and string.sub(str, 1, #title + 2) == title .. ": " then -- its name stands over it already
		str = string.sub(str, #title + 3)
		str = string.upper(string.sub(str, 1, 1)) .. string.sub(str, 2)
	end
	if str == goal.text and title == goal.title then return end
	goal.text, goal.title = str, title
	goal.token = {}
	local mine = goal.token
	if goal.typing then goal.typing.skip() end
	if str == "" then
		rollTo(false)
		return
	end
	local function lay()
		if goal.token ~= mine then return end
		Theme.clear(goal.clip)
		local n = utf8.len(str) or #str
		local lines = if small then math.clamp(math.ceil(n / 25), 1, 3) elseif n > 44 then 2 else 1 -- on a phone it is narrow: the notes stand next to it
		local w = if small then (if lines > 1 then 396 else math.clamp(n * 15 + 70, 300, 396)) else math.clamp((if lines == 2 then n * 0.56 else n) * 17.5 + 110, 330, 830)
		local top = if title then 34 else 0
		local h = (if lines == 3 then 138 elseif lines == 2 then 104 else 74) + top
		goal.w, goal.y = w, math.max(0, (112 - h) / 2)
		goal.rod.Size = UDim2.fromOffset(2, h + 8)
		goal.rod.Position = UDim2.fromOffset(44, goal.y)
		local paper = box(goal.clip, 0, goal.y + 4, w, h, { name = "Words" })
		air(paper, 0, 0, w, h, "l", 0.8)
		if title then text(paper, title, 18, 8, w - 30, 34, { font = F.head, size = 28, color = C.gilt, v = "m", wrap = false, z = 2 }) end
		local lab = text(paper, str, 18, top, w - 40, h - top - 6, { font = F.body, size = 29, color = C.cream, v = "m", lh = 1, z = 2, scaled = true, min = 20 })
		-- the pen goes under it once it is written
		local rule = box(paper, 18, h - 3, 1, 2, { color = C.gilt, grad = { C.gilt }, gradRot = 0, gradTrans = { 0.1, 1 }, z = 2 })
		rule.AnchorPoint = Vector2.new(0, 0.5)
		rule.Position = UDim2.fromOffset(18, h - 3)
		rule.Visible = false
		lab.MaxVisibleGraphemes = 0
		goal.rolling, goal.open = false, false -- in between somebody may have rolled it out to the old width: the rod then stood in the air beside its paper (day chat, 30 Dec)
		rollTo(true)
		goal.readT = 0
		task.delay(0.35, function()
			if goal.token ~= mine or not lab.Parent then return end
			Me.sound("quill", nil, { vol = 0.35, group = "UI" })
			goal.typing = Theme.typeOn(lab, 46, function()
				if not rule.Parent then return end
				rule.Visible = true
				tween(rule, 0.5, { Size = UDim2.fromOffset(math.min(w - 40, 80 + n * 11), 2) }, Enum.EasingStyle.Quint)
			end)
		end)
		Theme.pop(goal.seal, 1.25, 0.45)
	end
	if goal.open then
		goal.rolling = true
		rollTo(false)
		task.delay(0.42, lay)
	else
		lay()
	end
end
function Hud.objective(str)
	goal.mine = str
	if str == nil then -- and the game's own again
		local d = ClientState.data
		writeGoal(d.objective or "", d.mission and d.mission.title or nil)
	else writeGoal(str, nil) end
end
-- AWAY FROM HOME (front, 2 Jan; Jamie's own picture of 16:08: he stood at the Falling Oak on the second morning and thought it was his cart. The line had been read, rolled itself up, and nothing on the screen said where he was)
--   Hud.errand({ text, touch, button, on })   the line says this, stays open, and a thumb has one button under it.    Hud.errand(nil) = home again: what there is to do there
function Hud.errand(o)
	if goal.errand and goal.errand.b then goal.errand.b:Destroy() end
	goal.errand = nil
	if not o then
		local d = ClientState.data
		goal.mine = nil
		writeGoal(d.objective or "", d.mission and d.mission.title or nil)
		return
	end
	local e = { text = o.text }
	goal.mine = o.text
	writeGoal(o.text, o.title)
	if o.button and Theme.device() == "touch" then
		local function put(words, color) -- one stray thumb takes nobody away (Jamie, 2 Jan 16:29): the first tap asks, a second one within four seconds goes
			if e.b then e.b:Destroy() end
			e.b = Theme.brassButton(goal.frame, 44, 112, 350, 88, { name = "Errand", text = words, size = 40, z = 9, color = color, on = function()
				if goal.errand ~= e or e.gone then return end
				local t = os.clock()
				if e.asked and t - e.asked < 0.3 then return end -- the same tap, twice
				if e.asked and t - e.asked < 4 then
					e.gone = true
					task.delay(6, function() e.gone = nil end) -- should the road be shut, he may ask again
					return o.on()
				end
				e.asked = t
				put("Yes, go back", "green")
				task.delay(4, function() if goal.errand == e and not e.gone and e.asked == t then e.asked = nil put(o.button) end end)
			end })
		end
		put(o.button)
	end
	goal.errand = e
end
local put = Theme.put
local function stepGoal(dt)
	if goal.text == "" then
		goal.seal.Visible = false
		goal.rod.Visible = false
		return
	end
	goal.seal.Visible = true
	if goal.rolling then return end
	goal.readT += dt
	rollTo(true) -- it stays: rolled up after nine seconds it left a lone diamond, and nobody knew what to do next (Jamie's phone, 2 Jan)
	if not goal.open and goal.clip.Size.X.Offset < 4 then goal.rod.Visible = false end
end

-- ── top right: the sky, the purse, the candle ───────────────────────────────────────────────────────────────
local sky, purse, candle, count, save
local dialT, dialNight, dialTop, dialLow = 0.2, 0, C.dusk, C.lantern
local SKY = {
	Dawn = { 0.12, 0, "#7d8fc9", "#ffc48a" }, Day = { 0.5, 0, "#5f8fc4", "#e8d9b4" }, Closing = { 0.9, 0, "#4d4a86", "#f08a4a" }, Night = { 0.5, 1, "#0f1830", "#33487a" }, Finale = { 0.5, 1, "#1b0f2e", "#7a4b9c" }, Ending = { 0.1, 0, "#7d8fc9", "#ffd9a0" },
}
local WORD = { Hall = "Evening", Dawn = "Making", Day = "Open", Closing = "Closed", Night = "Night", Finale = "Tonight" }
local function topRight()
	sky = Kit.dial(canvas, 0, 0, 148)
	sky.pos = 0
	purse = { frame = box(canvas, 0, 0, 260, 74, { name = "Coins" }), shown = nil, goal = 0, out = 0, showT = 0 }
	air(purse.frame, -30, 6, 300, 54, "r", 0.6)
	Draw.coin(purse.frame, 228, 33, 40, 3)
	purse.label = text(purse.frame, "", 0, 0, 196, 66, { font = F.bold, size = 40, color = C.cream, align = "r", v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.6, wrap = false })
	purse.delta = text(purse.frame, "", 0, 58, 196, 40, { font = F.bold, size = 28, color = C.brassLight, align = "r", v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.6, wrap = false, trans = 1 })
	purse.delta:FindFirstChildOfClass("UIStroke").Transparency = 1
	candle = { frame = box(canvas, 0, 0, 170, 170, { name = "Timer" }), out = 0 }
	candle.set, candle.stick, candle.flame = Draw.candle(candle.frame, 112, 158, 108)
	candle.label = text(candle.frame, "", -46, 92, 118, 50, { font = F.bold, size = 36, color = C.cream, align = "r", v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.6, wrap = false })
	-- what we are saving for: a name, and a thin bar of brass that fills. The next good thing is never far off (owner of this strip: day)
	save = { frame = box(canvas, 0, 0, 260, 64, { name = "Saving" }), out = 0, v = -1 }
	air(save.frame, -70, -2, 340, 60, "r", 0.5)
	save.label = text(save.frame, "", -60, 0, 320, 36, { font = F.head, size = 27, color = C.cream, align = "r", v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.6, scaled = true, min = 20, wrap = false })
	save.set, save.bar = Theme.meter(save.frame, 20, 38, 240, 20, { color = C.brassLight })
	count = { frame = box(canvas, UDim.new(0.5, 0), 0, 460, 110, { anchor = { 0.5, 0 }, name = "Countdown" }), out = 0 }
	Theme.ribbon(count.frame, 60, 18, 340, 62, { text = "", color = C.velvet, tails = true, font = F.bold, size = 36 })
	count.label = count.frame:FindFirstChildWhichIsA("TextLabel", true)
end
local function stepTopRight(dt)
	local d = ClientState.data
	local s = SKY[d.phase] or SKY.Dawn
	local now = workspace:GetServerTimeNow()
	local t = s[1]
	if d.phase == "Day" then -- the sun crosses as the queue shortens
		sky.most = math.max(sky.most or 1, d.customersLeft or 0)
		t = 0.25 + 0.55 * (1 - (d.customersLeft or 0) / sky.most)
	else
		sky.most = nil
	end
	if d.timer and candle.total and s[2] == 1 then t = 0.12 + 0.76 * (1 - Maths.clamp01((d.timer - now) / candle.total)) end
	local k = Maths.damp(1.4, dt)
	dialT += (t - dialT) * k
	dialNight += (s[2] - dialNight) * k
	dialTop, dialLow = dialTop:Lerp(hex(s[3]), k), dialLow:Lerp(hex(s[4]), k)
	if clock - (sky.last or -1) > 0.2 then -- five times a second is plenty for a sun: new colours mean the whole plate is drawn again
		sky.last = clock
		sky.set(dialT, dialNight, dialTop, dialLow)
	end
	put(sky.word, "Text", if d.phase == "Day" and DayKinds.WORD[d.dayKind] then DayKinds.WORD[d.dayKind] else WORD[d.phase] or "")
	put(sky.num, "Text", if d.phase == "Hall" then "The Hall" else "Day " .. tostring(math.max(1, d.day or 1)))
	local rank = player:GetAttribute("Rank")
	if rank ~= sky.rank then -- my own rank in the Guild: a seal on the rim of the day
		sky.rank = rank
		if sky.seal then sky.seal:Destroy() sky.seal = nil end
		if RankLook.WAX[rank] then sky.seal = Theme.waxSeal(sky.frame, if small then 74 else 12, if small then 152 else 116, if small then 46 else 58, { color = RankLook.WAX[rank], letter = RankLook.NUM[rank], seed = 7, z = 9, name = "Rank" }) end
	end
	local right = -margin.x - (if small then corner else 0) -- clear of the round menu button; the Book, Look and Map buttons are a row further down
	local up = margin.y - (1 - visible) * 300
	local turn = FirstDay.shows(d) -- the first day: each thing comes when it is its turn
	sky.out = (sky.out or (if turn.dial then 1 else 0)) + ((if turn.dial then 1 else 0) - (sky.out or (if turn.dial then 1 else 0))) * Maths.damp(5, dt)
	put(sky.frame, "Position", UDim2.new(1, right - 148, 0, up - (1 - sky.out) * 300))
	-- purse
	local coins = if d.phase == "Hall" then Hud.hallCoins or 0 else d.coins or 0 -- in the hall: what is in my own save (Net "HallMe"), not what this server calls a shop
	put(purse.frame, "Visible", (d.phase ~= "Hall" or Hud.hallCoins ~= nil) and purse.out > 0.02) -- put away is gone: beside the notch it still looked round the corner
	if purse.shown == nil then purse.shown, purse.goal = coins, coins end
	if coins ~= purse.goal then
		local diff = coins - purse.goal
		purse.goal, purse.showT = coins, 6
		purse.delta.Text = (if diff > 0 then "+" else "−") .. Maths.thousands(math.abs(diff))
		purse.delta.TextColor3 = if diff > 0 then C.brassLight else hex("#f0a08a")
		local st = purse.delta:FindFirstChildOfClass("UIStroke")
		for _, x in { { purse.delta, "TextTransparency" }, { st, "Transparency" } } do
			x[1][x[2]] = if x[2] == "Transparency" then 0.3 else 0
			tween(x[1], 0.7, { [x[2]] = 1 }, nil, nil, 1.7)
		end
		local dx, dy = if small then -104 else 0, if small then 12 else 58 -- on a phone the line we are saving for stands right under the purse: beside it, then
		purse.delta.Position = UDim2.fromOffset(dx, dy + 20)
		tween(purse.delta, 0.45, { Position = UDim2.fromOffset(dx, dy) }, Enum.EasingStyle.Back)
		Me.sound(if diff > 0 then "coins" else "coin", nil, { vol = 0.5, group = "UI" })
	end
	if purse.shown ~= purse.goal then
		local before = math.floor(purse.shown)
		purse.shown = Kit.count(purse.shown, purse.goal, dt)
		if math.floor(purse.shown) ~= before and clock - (purse.tick or 0) > 0.07 then
			purse.tick = clock
			Me.sound("coin", nil, { vol = 0.18, pitch = 1.1 + math.random() * 0.25, group = "UI" })
			Theme.pop(purse.label, 1.06, 0.12)
		end
	end
	put(purse.label, "Text", Maths.thousands(purse.shown))
	purse.showT = math.max(0, purse.showT - dt)
	local want = if not turn.purse then 0 elseif has("Night") or has("Finale") then (if purse.showT > 0 then 1 else 0) else 1
	purse.out += (want - purse.out) * Maths.damp(8, dt)
	-- on a phone the thumbs own the right edge under the dial (the coins lay under "Look"): there they stand beside it, and make room for the candle
	local aside = if small then (160 * sky.out + 180 * (candle.out or 0)) else 0
	local top = if small then up else up + 24 + 142 * sky.out
	put(purse.frame, "Position", UDim2.new(1, right - 260 - aside + (1 - purse.out) * (340 + aside), 0, top))
	-- saving
	local g = if d.phase == "Dawn" or d.phase == "Day" or d.phase == "Closing" then DayGoal.next(d) else nil
	if g then
		local full = g.found and coins >= g.cost
		local v = if g.found then Maths.clamp01(purse.shown / g.cost) else 0
		local str = if not g.found then `Next: {g.name}` elseif full and d.phase ~= "Closing" then `{g.name}: tonight!` elseif full then (if g.name == "Move to town" then "Move to town now!" else `{g.name}: buy it!`) else `{g.name}: {Maths.thousands(math.min(coins, g.cost))} of {Maths.thousands(g.cost)}{if (d.stage or 1) == 1 then " coins" else ""}`
		if small then str = string.gsub(str, " coins$", "") end -- a coin stands right over it, and the notes need the room
		if save.label.Text ~= str then save.label.Text = str end
		if math.abs(v - save.v) > 0.004 then save.set(v, save.v < 0) save.v = v end
		if full ~= save.full then
			save.full = full
			save.label.TextColor3 = if full then C.lantern else C.paperLight
			if full then Theme.pop(save.frame, 1.15, 0.4) Me.sound("ui_ready", nil, { vol = 0.4, group = "UI" }) end
		end
	end
	if g then put(save.bar, "Visible", g.found == true) end -- nothing to fill yet: no empty groove under it
	save.out += ((if g and turn.saving then 1 else 0) - save.out) * Maths.damp(6, dt)
	put(save.frame, "Position", UDim2.new(1, right - 260 - aside + (1 - save.out) * (340 + aside), 0, top + (if small then 66 else 84)))
	put(save.frame, "Visible", save.out > 0.02)
	-- candle
	local left = d.timer and d.timer - now
	if left and left > 0 then
		if candle.timer ~= d.timer then
			candle.timer = d.timer
			candle.total = math.max(left, 1)
			candle.from = clock
		end
		if clock - (candle.last or -1) > 0.5 then
			candle.last = clock
			candle.set(left / candle.total, left < 20)
		end
		local close = left < 60 or clock - (candle.from or 0) < 8
		put(candle.label, "Text", if close then Maths.clock(left) else "")
		put(candle.label, "TextColor3", if left < 20 then hex("#ffb09a") else C.paperLight)
		if left < 10.5 and math.ceil(left) ~= candle.beat then
			candle.beat = math.ceil(left)
			Me.sound("clock_tick", nil, { vol = 0.5, group = "UI" })
			Theme.pop(candle.label, 1.25, 0.3)
			Haptics.pulse(0, 0.15, 0.05)
		end
		-- a draught: the flame leans and breathes
		put(candle.flame, "Rotation", Maths.noise(clock * 2.3, 51) * 7)
		local g = 1 + Maths.noise(clock * 9, 52) * 0.07
		put(candle.flame, "Size", UDim2.fromOffset(108 * 0.24 * g, 108 * 0.34 * (2 - g)))
	else
		candle.timer, candle.total = nil, nil
	end
	candle.out += ((if candle.timer then 1 else 0) - candle.out) * Maths.damp(6, dt)
	put(candle.frame, "Position", UDim2.new(1, right - 148 - 178, 0, up - 6 - (1 - candle.out) * 240))
	put(candle.frame, "Visible", candle.out > 0.02) -- put away means gone: on a phone its foot still hung into the picture (Jamie's screenshot, 28 Dec 16:47)
	-- "Setting off in 5"
	local cd = d.countdown
	local on = type(cd) == "table" and type(cd.at) == "number" and cd.at - now > 0 and cd.at - now < 30
	if on then
		local n = math.ceil(cd.at - now)
		put(count.label, "Text", `{cd.label or ""}  {n}`)
		if n ~= count.n then
			count.n = n
			Theme.pop(count.label, 1.18, 0.3)
			if n <= 5 then Me.sound("clock_tick", nil, { vol = 0.4, group = "UI" }) end
		end
	end
	count.out += ((if on then 1 else 0) - count.out) * Maths.damp(9, dt)
	put(count.frame, "Position", UDim2.new(0.5, 0, 0, margin.y + 40 + (if bars.on then (if small then 100 else 12) + 78 * math.min(#bars.list, 3) else 0) - (1 - count.out * visible) * 220))
	put(count.frame, "Visible", count.out * visible > 0.02)
end

-- ── party ───────────────────────────────────────────────────────────────────────────────────────────────────
local party = {}
local partyOrder = {}
local function along() -- in the Guild Hall twelve people are not a party: only those who sit in my carriage
	if ClientState.data.phase ~= "Hall" then return nil end
	local id = tostring(player.UserId)
	for _, q in ClientState.data.parties or {} do if table.find(q.members, id) then return q.members end end
	return {}
end
local function lockets()
	local seen = {}
	local mine = along()
	for _, p in Players:GetPlayers() do
		local i = Me.infoOf(p)
		if i and (not mine or table.find(mine, tostring(p.UserId))) then
			seen[p] = true
			local e = party[p]
			if e and e.coat ~= i.coat then
				e.frame:Destroy()
				party[p], e = nil, nil
			end
			if not e then
				e = { coat = i.coat, out = 0, y = 0, me = p == player, hp = 1, calm = 0 }
				e.frame = box(canvas, 0, 0, 360, 108, { name = "Locket" })
				e.face = Kit.portrait(e.frame, 0, 4, 96, p, i.coat)
				if not e.me then e.name = text(e.frame, p.DisplayName, 110, 14, 240, 40, { font = F.head, size = 32, color = C.cream, v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.6, wrap = false }) end
				e.set, e.bar = Theme.meter(e.frame, 104, 50, 236, 40, { color = hex("#e2503a") })
				e.bar.Visible = false
				e.tick = Kit.seal(e.frame, 82, 84, 44, "good", "tick", 9)
				e.tick.Visible = false
				party[p] = e
			end
			local rank = p:GetAttribute("Rank")
			if rank ~= e.rank then -- his rank in the Guild: a small seal in its colour on the rim of the locket
				e.rank = rank
				if e.seal then e.seal:Destroy() e.seal = nil end
				if RankLook.WAX[rank] then e.seal = Theme.waxSeal(e.frame, 12, 88, 46, { color = RankLook.WAX[rank], letter = RankLook.NUM[rank], seed = 7, z = 9, name = "Rank" }) end
			end
			local hp = Maths.clamp01((i.hp or 100) / math.max(1, i.maxHp or 100))
			if hp ~= e.hp then
				if hp < e.hp then
					Theme.shake(e.face.frame, 6, 0.3)
					if e.name then e.name.TextColor3 = hex("#ffb09a") end
					task.delay(0.5, function() if e.name and e.name.Parent and not i.down then e.name.TextColor3 = C.paperLight end end)
				end
				e.hp, e.calm = hp, 0
				e.set(hp)
			end
			if i.down ~= e.isDown then
				e.isDown = i.down
				e.face.down(i.down)
				if e.name then e.name.TextColor3 = if i.down then hex("#ffb09a") else C.paperLight end
			end
			e.bar.Visible = hp < 0.995 or i.down == true
			local ready = i.ready == true and (has("Dawn") or has("Closing") or has("Night"))
			if ready ~= e.tick.Visible then
				e.tick.Visible = ready
				if ready then
					Theme.pop(e.tick, 1.8, 0.3)
					if not e.me then Me.sound("ui_stamp", nil, { vol = 0.3, group = "UI" }) end
				end
			end
		end
	end
	for p, e in party do
		if not seen[p] then
			e.frame:Destroy()
			party[p] = nil
		end
	end
	table.clear(partyOrder)
	for p, e in party do table.insert(partyOrder, e) end
	table.sort(partyOrder, function(a, b) return if a.me ~= b.me then a.me else (a.coat or 0) < (b.coat or 0) end)
end
local function stepParty(dt)
	local row = 0
	for _, e in partyOrder do
		e.calm += dt
		-- my own locket only comes out when I am hurt; friends stay
		local want = if e.me then (e.hp < 0.995 and (e.calm < 5 or e.hp < 0.5) or e.isDown) else true
		e.out += ((if want then 1 else 0) - e.out) * Maths.damp(8, dt)
		local y
		if small then y = margin.y + bar + 184 + row * 104 else y = -margin.y - 104 - row * 112 end
		e.y += (y - e.y) * (if e.y == 0 then 1 else Maths.damp(10, dt))
		put(e.frame, "Position", UDim2.new(0, margin.x - (1 - e.out * visible) * 460, if small then 0 else 1, e.y))
		if e.out > 0.1 then row += 1 end
		if e.hp < 0.3 and not e.isDown then e.bar.Rotation = math.sin(clock * 9) * 0.8 else e.bar.Rotation = 0 end
	end
end

local settleNotes
-- ── mission bars, top middle ────────────────────────────────────────────────────────────────────────────────
local function missionBars()
	local m = ClientState.data.mission
	local list = m and m.bars or {}
	local key = ""
	for _, b in list do key ..= tostring(b.label) .. "|" end
	if key ~= bars.key then
		bars.key = key
		if #list > 0 then
			Theme.clear(bars.frame)
			bars.list = {}
			for i, b in list do
				if i > 3 then break end
				local y = (i - 1) * 78
				text(bars.frame, b.label or "", 0, y, 620, 38, { font = F.head, size = 32, color = C.paperLight, align = "c", v = "m", stroke = 1.5, strokeColor = C.shadow, strokeTrans = 0.6, wrap = false })
				local set, tube = Theme.meter(bars.frame, 20, y + 38, 580, 32, { color = if b.color then hex(b.color) else C.lantern })
				bars.list[i] = { set = set, tube = tube, v = -1 }
			end
		end
	end
	if bars.on ~= (#list > 0) then
		bars.on = #list > 0
		if small and settleNotes then settleNotes() end
	end
	for i, b in list do
		local e = bars.list[i]
		if e then
			local v = Maths.clamp01((b.value or 0) / math.max(1e-6, b.max or 1))
			if math.abs(v - e.v) > 0.002 or b.color ~= e.color then
				if e.v >= 0 and v < e.v - 0.04 then Theme.shake(e.tube, 5, 0.2) end
				e.set(v, e.v < 0, b.color and hex(b.color))
				e.v, e.color = v, b.color
			end
		end
	end
end

-- ── notes sealed with wax ───────────────────────────────────────────────────────────────────────────────────
local notes, waiting = {}, {}
local function noteW() return if small then 410 else 470 end
local function notePlace(i) -- below the purse, or beside the sky on a small screen where thumbs own the right edge
	local fight = small and bars.on -- a phone in a fight: under the bars and to the right of the crosshair
	local ring = small and ClientState.data.phase == "Hall" and require("./DuelView").isUp() -- the two names and their bars have the top
	local y = if fight then margin.y + 170 elseif ring then margin.y + 150 elseif small then margin.y + 4 else margin.y + 334
	local low = small and not fight and not ring and canvas.Size.X.Offset - margin.x - corner - 440 - noteW() < pills + 8 -- a narrow phone, or a long row of Roblox's buttons: under the goal, then
	if low then y = margin.y + bar + 120 end
	for j = 1, i - 1 do y += notes[j].h + 20 end
	return UDim2.new(1, (if fight then -margin.x - 150 elseif small then -margin.x - corner - 440 else -margin.x) - noteW(), 0, y)
end
function settleNotes() for i, n in notes do tween(n.frame, 0.35, { Position = notePlace(i) }, Enum.EasingStyle.Quint) end end
local nextNote
local inRing, ringUp = false, false
local function dropNote(n)
	local i = table.find(notes, n)
	if not i then return end
	table.remove(notes, i)
	tween(n.frame, 0.32, { Position = n.frame.Position + UDim2.fromOffset(620, 30) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.34, function() n.frame:Destroy() end)
	settleNotes()
	nextNote()
end
function nextNote()
	if inRing then return end -- my own duel: the big words have the middle
	if DayChapter.soon() then return end -- a chapter's title is up: the notes wait for it (step)
	if #notes >= (if Theme.device() ~= "touch" then 3 elseif require(script.Parent.UI).current == "Reveal" then 1 else 2) or #waiting == 0 then return end -- on a phone whoever speaks over a new wand stands right under the first note
	local t = table.remove(waiting, 1)
	local n = utf8.len(t.text) or #t.text
	local lines = math.clamp(math.ceil(n / (if small then 19 else 23)), 1, 5)
	local h = 44 + lines * 37
	local note = { h = h, text = t.text }
	local at = notePlace(#notes + 1)
	note.frame = box(canvas, 0, 0, noteW(), h, { name = "Note", z = 3 })
	note.frame.Position = at + UDim2.fromOffset(640, -20)
	local tone = if t.tone == "bad" then hex("#e0685a") elseif t.tone == "good" then hex("#86c79a") else C.gilt
	local pane = Theme.glass(note.frame, 0, 0, noteW(), h, { plain = true, tint = if t.tone == "bad" then C.wax else nil })
	box(pane, 0, 0, 5, h, { color = tone, z = 5, corner = 2 })
	local words = text(pane, t.text, 92, 8, noteW() - 110, h - 16, { font = F.body, size = 28, color = C.cream, v = "m", scaled = true, min = 21, z = 6 })
	table.insert(notes, note)
	Me.sound("paper", nil, { vol = 0.4, group = "UI" })
	tween(note.frame, 0.45, { Position = at }, Enum.EasingStyle.Quint)
	task.delay(0.36, function() -- thump: the seal
		if not note.frame.Parent then return end
		local s = Kit.seal(note.frame, 48, h / 2, 60, t.tone or "info", t.icon, 8)
		Theme.pop(s, 1.4, 0.25)
		Me.sound("wax_seal", nil, { vol = 0.45, group = "UI" })
	end)
	task.delay(2.9 + n * 0.055, dropNote, note)
	nextNote()
end
local KEYS = { Map = { gamepad = "The up arrow", keyboard = "M", touch = "The Map button" }, Give = { gamepad = "press X", keyboard = "press E", touch = "tap on them" }, Next = { gamepad = "press RB", keyboard = "press R", touch = "the Next button" } } -- a note that names a button says [Map], and everybody reads his own (front, 2 Jan)
function Hud.toast(t)
	if type(t) == "string" then t = { text = t } end
	if type(t) ~= "table" or type(t.text) ~= "string" or t.text == "" then return end
	local said = string.gsub(t.text, "%[(%a+)%]", function(k) local w = KEYS[k] return if w then w[Theme.device()] or w.keyboard else nil end)
	if said ~= t.text then t = { text = said, tone = t.tone, icon = t.icon } end
	for _, l in { notes, waiting } do for _, o in l do if o.text == t.text then return end end end -- never say it twice at once
	if #waiting >= 5 then table.remove(waiting, 1) end
	table.insert(waiting, { text = t.text, tone = t.tone or "info", icon = t.icon })
	nextNote()
end

-- ── subtitles ───────────────────────────────────────────────────────────────────────────────────────────────
local sub = {}
function Hud.subtitle(speaker, str, seconds)
	sub.token = {}
	if not str or str == "" or not Settings.get("subtitles") then
		if sub.frame then sub.frame.Visible = false end
		return
	end
	local mine = sub.token
	if not sub.frame then
		sub.frame = box(over, UDim.new(0.5, 0), UDim.new(1, 0), 10, 10, { anchor = { 0.5, 1 }, name = "Subtitle" })
		sub.back = box(sub.frame, -26, -8, 0, 0, { color = C.glassLow, grad = { C.glassLow }, gradRot = 0, gradTrans = { 1, 0.25, 0.25, 1 } })
		sub.label = text(sub.frame, "", 0, 0, 10, 10, { font = F.body, size = 36, color = C.paperLight, align = "c", v = "m", rich = true })
	end
	local safe = string.gsub(string.gsub(string.gsub(str, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
	local n = (utf8.len(str) or #str) + (speaker and #speaker + 2 or 0)
	local k = scaler.Scale
	local room = over.AbsoluteSize.X / k * 0.7
	local lines = math.clamp(math.ceil(n * 18.5 / room), 1, 3)
	local w, h = math.min(room, n * 18.5 + 40), lines * 46
	sub.scale = sub.scale or Theme.new("UIScale", { Parent = sub.frame })
	sub.scale.Scale = k
	sub.frame.Size = UDim2.fromOffset(w, h)
	sub.frame.Position = UDim2.new(0.5, 0, 1, -(margin.y + 34) * k)
	sub.back.Position, sub.back.Size = UDim2.fromOffset(-110, -8), UDim2.fromOffset(w + 220, h + 16)
	sub.label.Size = UDim2.fromOffset(w, h)
	sub.label.Text = (if speaker and speaker ~= "" then `<font color="#e8c98a">{speaker}:</font> ` else "") .. safe
	sub.frame.Visible = true
	task.delay(seconds or (1.4 + n * 0.06), function() if sub.token == mine then sub.frame.Visible = false end end)
end

-- ── harm ────────────────────────────────────────────────────────────────────────────────────────────────────
local edge, bleed, arcs, downUi, grey = {}, {}, {}, nil, nil
local red, redHold, beat = 0, 0, 0
local function harmParts()
	for i, r in { 90, 180, 270, 0 } do -- top, right, bottom, left: colour at the rim, clear inwards
		local side = i % 2 == 0
		local f = box(over, if i == 2 then UDim.new(0.84, 0) else 0, if i == 3 then UDim.new(0.8, 0) else 0, UDim.new(if side then 0.16 else 1, 0), UDim.new(if side then 1 else 0.2, 0), { color = hex("#3a0406"), gradRot = r, grad = { Color3.new(1, 1, 1) }, gradTrans = { 0, 0.62, 0.9, 1 }, trans = 1, name = "Edge" })
		edge[i] = f
	end
	-- the edge bleeds in like ink into paper: slanting strokes, no two as long, and the picture in the middle stays clean
	local rng = Theme.rng(11)
	local function stroke(px, py, long, thick)
		local f = box(over, UDim.new(px, 0), UDim.new(py, 0), UDim.new(0, 1), UDim.new(0, thick), { anchor = { 0.5, 0.5 }, color = hex(if rng() > 0.4 then "#4a0608" else "#7d1012"), rot = -24, trans = 1, name = "Bleed" })
		f.Size = UDim2.new(long * 2, 0, 0, thick)
		Theme.grad(f, { C.white, C.white }, 0, { { 0, 1 }, { 0.16, 0.9 }, { 0.42, 0.12 }, { 0.58, 0.12 }, { 0.84, 0.9 }, { 1, 1 } })
		table.insert(bleed, { f = f, k = 0.55 + 0.45 * rng() })
	end
	for i = 1, 34 do
		local y = (i - 0.5) / 34 + rng(-0.012, 0.012)
		local mid = 1 - math.sin(y * math.pi) * 0.5 -- longer towards the corners
		for x = 0, 1 do stroke(x, y, (0.05 + 0.11 * rng()) * mid, rng(3, 9)) end
	end
	for i = 1, 26 do
		local x = (i - 0.5) / 26 + rng(-0.015, 0.015)
		for y = 0, 1 do stroke(x, y, (0.05 + 0.06 * rng()) * (1 - math.sin(x * math.pi) * 0.45), rng(3, 9)) end
	end
	for i = 1, 3 do -- a stroke of red round the middle of the view, pointing at what hurt us
		local f = box(over, UDim.new(0.5, 0), UDim.new(0.5, 0), UDim.new(0.46, 0), UDim.new(0.46, 0), { anchor = { 0.5, 0.5 }, corner = 0.5, name = "From" })
		f.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local s = Theme.stroke(f, 14, hex("#d2362a"), 1)
		local g = Theme.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.05, 0.1), NumberSequenceKeypoint.new(0.13, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = s })
		arcs[i] = { s = s, g = g, t = 1, from = nil }
	end
	grey = Instance.new("ColorCorrectionEffect")
	grey.Name = "Harm"
	grey.Parent = Lighting
	downUi = { frame = box(over, 0, 0, UDim.new(1, 0), UDim.new(1, 0), { color = hex("#0b0705"), trans = 1, name = "Down" }), k = 0 }
	downUi.title = text(downUi.frame, "", 0, UDim.new(0.38, 0), UDim.new(1, 0), 100, { font = F.title, size = 84, color = C.paperLight, align = "c", v = "m", trans = 1 })
	downUi.line = text(downUi.frame, "", UDim.new(0.15, 0), UDim.new(0.38, 100), UDim.new(0.7, 0), 90, { font = F.italic, size = 38, color = C.honey, align = "c", v = "m", trans = 1 })
	for _, l in { downUi.title, downUi.line } do Theme.new("UIScale", { Parent = l }) end
end
function Hud.hurt(amount, from)
	amount = tonumber(amount) or 10
	local k = Maths.clamp01(amount / 40)
	red = math.max(red, 0.35 + 0.6 * k)
	redHold = 0.12
	Haptics.pulse(0.35 + 0.6 * k, 0.4 + 0.3 * k, 0.18 + 0.2 * k)
	local side = 0
	if typeof(from) == "Vector3" then
		local v = Camera.cframe:VectorToObjectSpace(from - Camera.cframe.Position)
		if Vector2.new(v.X, v.Z).Magnitude > 0.5 then
			side = math.clamp(v.X / math.max(v.Magnitude, 0.1), -1, 1)
			table.sort(arcs, function(a, b) return a.t > b.t end)
			arcs[1].t, arcs[1].from = 0, from
		end
	end
	Viewmodel.play("hurt", { take = if side < -0.4 then 2 elseif side > 0.4 then 3 else 1, force = 0.62 + 0.5 * k })
	Camera.kick(1.2 + 1.6 * k, side * 1.5, side * (1.5 + 2.5 * k))
	Camera.shake(0.12 + 0.35 * k, 0.4)
end
local function downWords(d)
	local best, near = nil, 1e9
	local here = Camera.cframe.Position
	for _, p in Players:GetPlayers() do
		if p ~= player then
			local i = Me.infoOf(p)
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if i and not i.down and root and (root.Position - here).Magnitude < near then best, near = p, (root.Position - here).Magnitude end
		end
	end
	if not best then return "" end
	local paces = math.max(1, math.round(near / 3))
	return if paces <= 3 then `{best.DisplayName} is right beside you.` else `{best.DisplayName} is {paces} paces away.`
end
local function stepHarm(dt)
	local me = Me.info()
	local hp = me and Maths.clamp01((me.hp or 100) / math.max(1, me.maxHp or 100)) or 1
	local down = me ~= nil and me.down == true
	redHold -= dt
	if redHold <= 0 then red = math.max(0, red - dt * (0.6 + red * 1.6)) end
	-- below a third the heart is heard and felt
	local low = if down then 0 else Maths.clamp01((0.34 - hp) / 0.34)
	local pulse = 0
	if low > 0 and Controls.context == "play" then
		beat += dt * Maths.lerp(1, 1.75, low)
		if beat >= 1 then
			beat -= 1
			Haptics.pulse(0.22 + 0.2 * low, 0, 0.09)
			task.delay(0.16, function() Haptics.pulse(0.14 + 0.14 * low, 0, 0.09) end)
		end
		pulse = (math.exp(-beat * 9) + 0.6 * math.exp(-math.max(0, beat - 0.16) * 11) * (if beat > 0.16 then 1 else 0)) * (0.18 + 0.2 * low) + 0.2 * low
	end
	local a = math.min(1, math.max(red, pulse))
	for _, f in edge do
		put(f, "Visible", a > 0.01)
		put(f, "BackgroundTransparency", 1 - a * 0.7)
	end
	if a > 0.01 or bleed.on then for _, q in ipairs(bleed) do -- the long ones only when it is bad
		local v = Maths.clamp01(a * 1.9 - (1 - q.k) * 1.4)
		put(q.f, "Visible", v > 0.01)
		put(q.f, "BackgroundTransparency", 1 - v * 0.9)
	end end
	bleed.on = a > 0.01
	for _, r in arcs do
		if r.t < 1 then
			r.t = math.min(1, r.t + dt / 1.5)
			local v = Camera.cframe:VectorToObjectSpace(r.from - Camera.cframe.Position)
			-- the clear half of the gradient lies away from the danger: point it from the danger to the opposite side
			put(r.g, "Rotation", math.deg(math.atan2(-v.Z, -v.X)))
			put(r.s, "Transparency", 0.1 + 0.9 * Maths.smooth(r.t))
		elseif r.s.Transparency < 1 then
			put(r.s, "Transparency", 1)
		end
	end
	downUi.k = Maths.approach(downUi.k, if down then 1 else 0, dt / (if down then 1.1 else 0.6))
	local k = Maths.smooth(downUi.k)
	put(downUi.frame, "Visible", k > 0.01)
	if k > 0.01 then
		put(downUi.frame, "BackgroundTransparency", 1 - k * (0.5 + 0.06 * math.sin(clock * 1.6)))
		put(downUi.title, "TextTransparency", 1 - k)
		put(downUi.line, "TextTransparency", 1 - k)
		for _, l in { downUi.title, downUi.line } do l:FindFirstChildOfClass("UIScale").Scale = scaler.Scale end
		put(downUi.title, "Text", "Knocked flat")
		if clock - (downUi.last or 0) > 0.4 then
			downUi.last = clock
			put(downUi.line, "Text", downWords())
		end
	end
	local sat = -0.85 * k - 0.35 * low
	put(grey, "Enabled", sat < -0.01)
	put(grey, "Saturation", sat)
	put(grey, "Brightness", -0.06 * k)
end

-- ── prompts: a paper tag tied to the thing ──────────────────────────────────────────────────────────────────
local tags = {}
local function whereIs(prompt)
	local p = prompt.Parent
	if not p then return nil end
	if p:IsA("Attachment") then return p.WorldPosition end
	if p:IsA("BasePart") then return p.Position end
	if p:IsA("Model") then return p:GetPivot().Position end
	return nil
end
local SLIP = 18 -- a finger that slides further than this was looking round
local function makeTag(prompt)
	local t = { prompt = prompt, k = 0, goal = 1, hold = 0, holding = false, tilt = Maths.spring(0, 1.5, 0.3), x = nil, y = nil }
	local action, object = prompt.ActionText, prompt.ObjectText
	local both = object ~= ""
	local n = math.max((utf8.len(action) or #action) * 25, (utf8.len(object) or #object) * 17) -- wider: on a phone "Make a wand" lost its last word (Jamie, 28 Dec 16:47)
	local w, h = math.clamp(n + 128, 210, 560), if both then 104 else 80
	t.w, t.h = w, h
	t.frame = box(canvas, 0, 0, w, h, { anchor = { 0.5, 1 }, name = "Prompt", z = 2 })
	t.scale = Theme.new("UIScale", { Scale = 0, Parent = t.frame })
	t.string = box(canvas, 0, 0, 2, 10, { anchor = { 0.5, 0 }, color = C.gilt, grad = { C.gilt }, gradTrans = { 0.2, 0.85 }, z = 1, name = "String" })
	t.knot = box(canvas, 0, 0, 9, 9, { anchor = { 0.5, 0.5 }, color = C.brassLight, rot = 45, z = 1, stroke = 4, strokeColor = C.ember, strokeTrans = 0.7, name = "Knot" })
	local paper = Theme.glass(t.frame, 0, 0, w, h, { plain = true, corner = 8 })
	if both then text(paper, object, 104, 10, w - 118, 34, { font = F.head, size = 27, color = C.gilt, v = "m", scaled = true, min = 20, wrap = false, z = 5 }) end
	text(paper, action, 104, if both then 40 else 6, w - 118, if both then 54 else h - 14, { font = F.head, size = 41, color = C.cream, v = "m", scaled = true, min = 26, wrap = false, z = 5 })
	local cy = h / 2 - 1
	Theme.stroke(box(paper, 53, cy, 70, 70, { anchor = { 0.5, 0.5 }, corner = 0.5, z = 4 }), 3, C.gilt, 0.8)
	t.ring = Kit.ring(paper, 53, cy, 70, 5, C.brassLight, 5)
	local touch = Controls.device == "touch"
	if touch then -- a fingertip instead of a button
		local dot = box(paper, 53, cy, 46, 46, { anchor = { 0.5, 0.5 }, corner = 0.5, grad = { C.brassLight, C.brass, C.brassDark }, gradRot = 60, z = 6 })
		box(dot, 13, 13, 20, 20, { corner = 0.5, color = C.paperLight, trans = 0.25 })
		local hit = Theme.new("TextButton", { Size = UDim2.new(1, 30, 1, 30), Position = UDim2.fromOffset(-15, -15), ZIndex = 20, Selectable = false, Parent = t.frame })
		hit.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then
				t.finger, t.from, t.begun = i, i.Position, false -- it begins in stepTags, once he stands still
				tween(t.scale, 0.08, { Scale = 0.94 })
			end
		end)
		hit.InputEnded:Connect(function(i)
			if i == t.finger then
				local tap = not t.begun and prompt.HoldDuration <= 0 and (i.Position - t.from).Magnitude < SLIP and Touch.calm()
				if tap then prompt:InputHoldBegin() end
				if tap or t.begun then prompt:InputHoldEnd() end
				t.finger, t.begun = nil, false
				tween(t.scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
	else
		Theme.glyph(paper, "Interact", 53, cy, 54, { z = 6 })
	end
	tween(t.scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	Me.sound("ui_tick", nil, { vol = 0.25, group = "UI" })
	return t
end
local function loseTag(prompt, used)
	local t = tags[prompt]
	if not t then return end
	tags[prompt] = nil
	for _, c in t.conns do c:Disconnect() end
	if t.begun then prompt:InputHoldEnd() end
	t.string:Destroy()
	t.knot:Destroy()
	tween(t.scale, if used then 0.2 else 0.14, { Scale = 0 }, if used then Enum.EasingStyle.Back else Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.22, function() t.frame:Destroy() end)
end
local function shown(prompt)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
	loseTag(prompt)
	local t = makeTag(prompt)
	local function redo() if tags[prompt] == t then shown(prompt) end end
	t.conns = { prompt:GetPropertyChangedSignal("ActionText"):Connect(redo), prompt:GetPropertyChangedSignal("ObjectText"):Connect(redo) }
	tags[prompt] = t
end
local function handOf(p) return p:GetAttribute("Hand") or Poses.handFor(p.ActionText) end
local function promptEvents()
	ProximityPromptService.PromptShown:Connect(shown)
	ProximityPromptService.PromptHidden:Connect(function(p) loseTag(p) end)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(p, who)
		local t = tags[p]
		if who ~= player or not t or p.HoldDuration <= 0 then return end
		t.holding = true
		local h = handOf(p) -- a thing to take or a door is felt for first; the taking itself comes when the ring is full
		if h ~= "" then Viewmodel.play(if h == "take" or h == "open" then "reach" else h) end
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(p, who)
		local t = tags[p]
		if who ~= player then return end
		if t then t.holding = false end
		for _, n in { "reach", "peer", "stroke" } do Viewmodel.stop(n) end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(p, who)
		if who ~= player then return end
		local t = tags[p]
		if t then
			t.ring(1)
			t.hold = 1
			Theme.pop(t.frame, 0.86, 0.3)
		end
		local h = handOf(p)
		if p.HoldDuration <= 0 then
			if h ~= "" then Viewmodel.play(h) end
		elseif h == "take" or h == "open" then Viewmodel.play(h, { at = 0.24 }) end -- the hand is there already
		for _, n in { "reach", "peer", "stroke" } do Viewmodel.stop(n) end
		Haptics.pulse(0.1, 0.35, 0.08)
		Me.sound("ui_click", nil, { vol = 0.4, group = "UI" })
	end)
	Controls.deviceChanged:Connect(function() for p in table.clone(tags) do shown(p) end end)
end
local function stepTags(dt)
	if next(tags) == nil then return end -- nothing to press near by: nothing to ask
	local cam = workspace.CurrentCamera
	local k = scaler.Scale
	local size, corner = canvas.AbsoluteSize / k, canvas.AbsolutePosition -- asked once, before anything is moved: after a move each question makes the engine lay out the screen again
	for prompt, t in tags do
		local at = whereIs(prompt)
		if not at then
			loseTag(prompt)
			continue
		end
		if t.finger and not t.begun then
			if (t.finger.Position - t.from).Magnitude > SLIP then t.finger = nil tween(t.scale, 0.2, { Scale = 1 })
			elseif prompt.HoldDuration > 0 and Touch.calm() then t.begun = true prompt:InputHoldBegin() end
		end
		local sp = cam:WorldToScreenPoint(at)
		local px, py = (sp.X - corner.X) / k, (sp.Y - corner.Y) / k
		if sp.Z < 0 then px, py = size.X / 2, size.Y * 0.7 end
		local x = math.clamp(px, size.X * 0.16 + t.w / 2, size.X * 0.84 - t.w / 2)
		local y = math.clamp(py - 58, size.Y * 0.24 + t.h, size.Y * (if small then 0.6 else 0.74))
		if not t.x then t.x, t.y = x, y end
		local vx = x - t.x
		local f = Maths.damp(17, dt)
		t.x += (x - t.x) * f
		t.y += (y - t.y) * f
		t.tilt.goal = 0
		put(t.frame, "Position", UDim2.fromOffset(t.x, t.y))
		put(t.frame, "Rotation", Maths.stepSpring(t.tilt, dt))
		-- the string runs from the tag to the thing, if the thing is near enough to be tied to
		local dx, dy = px - t.x, py - t.y
		local len = math.sqrt(dx * dx + dy * dy)
		local tied = len > 16 and len < 260 and dy > 0 and sp.Z > 0 and t.scale.Scale > 0.6
		put(t.string, "Visible", tied)
		put(t.knot, "Visible", tied)
		if tied then
			put(t.string, "Size", UDim2.fromOffset(3, len))
			t.string.AnchorPoint = Vector2.new(0.5, 0.5)
			put(t.string, "Position", UDim2.fromOffset(t.x + dx / 2, t.y + dy / 2))
			put(t.string, "Rotation", math.deg(math.atan2(dy, dx)) - 90)
			put(t.knot, "Position", UDim2.fromOffset(px, py))
		end
		if t.holding then
			t.hold = math.min(1, t.hold + dt / math.max(prompt.HoldDuration, 0.05))
			t.ring(t.hold)
			Haptics.pulse(0, 0.08 + 0.12 * t.hold, 0.05)
		elseif t.hold > 0 then
			t.hold = math.max(0, t.hold - dt * 4)
			t.ring(t.hold)
		end
	end
end

-- ── the middle of the view: a grain of brass that keeps the eyes level ──────────────────────────────────────
local dot
local function stepDot(dt)
	local combat = Me.module("Combat")
	local want = Controls.context == "play" and Camera.mode == "play" and not Camera.uiMode and not Me.down() and not (combat and combat.active)
	dot.k += ((if want then 1 else 0) - dot.k) * Maths.damp(8, dt)
	local near = next(tags) ~= nil
	dot.n += ((if near then 1 else 0) - dot.n) * Maths.damp(12, dt)
	put(dot.frame, "Visible", dot.k > 0.03)
	local s = (6 + 4 * dot.n) * scaler.Scale
	put(dot.frame, "Size", UDim2.fromOffset(s, s))
	put(dot.frame, "BackgroundTransparency", 1 - dot.k * (0.4 + 0.45 * dot.n))
	put(dot.stroke, "Transparency", 1 - dot.k * 0.45)
end

-- ── together ────────────────────────────────────────────────────────────────────────────────────────────────
function Hud.show(on, key) hidden[key or "hide"] = if on then nil else true end
local function fromState(patch)
	if patch.objective ~= nil or patch.mission ~= nil or patch.phase ~= nil then
		if patch.objective ~= nil and not goal.errand then goal.mine = nil end -- what the shop wants waits until he is home
		if not goal.mine then
			local d = ClientState.data
			writeGoal(d.objective or "", d.mission and d.mission.title or nil)
		end
	end
	if patch.players ~= nil or patch.phase ~= nil then lockets() end
	missionBars()
end
local handsTold, handsT = false, 0
local function step(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	local phase = ClientState.data.phase
	local want = next(hidden) == nil and Camera.mode ~= "cutscene" and phase ~= "Title" and phase ~= "Ending"
	visible += ((if want then 1 else 0) - visible) * Maths.damp(if want then 7 else 10, dt)
	put(canvas, "Visible", visible > 0.02)
	local card = DayChapter.isUp()
	Controls.title(card)
	DayChapter.wait = #notes > 0 -- it lets what is being read be read first
	if phase == "Hall" then
		local D = require("./DuelView")
		local mine, up = D.mine(), D.isUp()
		if mine ~= inRing then
			inRing = mine
			if mine then for _, n in table.clone(notes) do dropNote(n) end end
		end
		if up ~= ringUp then ringUp = up settleNotes() end
	end
	if not DayChapter.soon() and #notes == 0 and #waiting > 0 then nextNote() end
	stepHarm(dt)
	stepDot(dt)
	-- once, when there is a quiet moment: what the wand in your hand can do
	if not handsTold and FirstDay.shows(ClientState.data).book and Viewmodel.canPlay and Viewmodel.canPlay() and Controls.context == "play" and Camera.body.speed < 1 then
		handsT += dt
		if handsT > 12 then
			handsTold = true
			local dv = Controls.device
			Hud.toast({ icon = "wand", text = if dv == "touch" then "Your wand: Look holds it up, Trick tosses it. Tap again on the catch." elseif dv == "gamepad" then "Your wand: click the right stick to look at it, D-pad right to toss it." else "Your wand: V to look at it, G to toss it. Press again on the catch." })
		end
	end
	if not canvas.Visible then return end
	placeGoal()
	stepGoal(dt)
	stepTopRight(dt)
	stepParty(dt)
	bars.out += ((if bars.on then 1 else 0) - bars.out) * Maths.damp(8, dt)
	put(bars.frame, "Position", UDim2.new(0.5, if small then 45 else 0, 0, margin.y + (if small then math.max(96, bar - 4) else 6) - (1 - bars.out * visible) * 330))
	put(bars.frame, "Visible", bars.out * visible > 0.02)
	stepTags(dt)
end
function Hud.init()
	local pg = player:WaitForChild("PlayerGui")
	over = Theme.new("ScreenGui", { Name = "HudWarnings", ResetOnSpawn = false, DisplayOrder = 3, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = pg })
	gui = Theme.new("ScreenGui", { Name = "Hud", ResetOnSpawn = false, DisplayOrder = 5, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ClipToDeviceSafeArea = false, Parent = pg })
	canvas = Theme.new("Frame", { Name = "Canvas", BackgroundTransparency = 1, Parent = gui })
	scaler = Theme.new("UIScale", { Parent = canvas })
	Hud.canvas = canvas
	harmParts()
	local d = box(over, UDim.new(0.5, 0), UDim.new(0.5, 0), 6, 6, { anchor = { 0.5, 0.5 }, corner = 0.5, color = C.brassLight, trans = 1, name = "Dot" })
	dot = { frame = d, stroke = Theme.stroke(d, 1.5, C.shadow, 1), k = 0, n = 0 }
	goalParts()
	topRight()
	bars.frame = box(canvas, UDim.new(0.5, 0), 0, 620, 240, { anchor = { 0.5, 0 }, name = "Bars" })
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Controls.deviceChanged:Connect(function()
		fit()
		for _, e in partyOrder do e.y = 0 end
		settleNotes()
	end)
	Settings.changed:Connect(function(key) if key == "textSize" then fit() elseif key == "subtitles" and not Settings.get("subtitles") then Hud.subtitle() end end)
	Net.on("Toast", Hud.toast)
	Net.on("HallMe", function(m) 
		local first = Hud.hallCoins == nil
		Hud.hallCoins = type(m) == "table" and tonumber(m.coins) or nil
		if first then purse.shown = nil end -- he had them already: nothing to count up
	end)
	Net.on("Hurt", function(h) if type(h) == "table" then Hud.hurt(h.amount, h.from) end end)
	ClientState.changed:Connect(fromState)
	Players.PlayerRemoving:Connect(function() task.defer(lockets) end)
	promptEvents()
end
function Hud.start()
	RunService:BindToRenderStep("GameHud", Enum.RenderPriority.Camera.Value + 8, step)
	DayWonder.start()
	DayFair.start()
	DayCoach.start()
	DayCase.start()
	DayJar.start()
	DaySheet.start()
	DaySeven.start()
	DayMakers.start()
	DayLetter.start()
	DayDark.start()
	DayFog.start()
	DayPetals.start()
	DayStorm.start()
	DayKeen.start()
	DayChapter.start(canvas)
	require("./FirstSteps").start(canvas, function() return visible, canvas.AbsoluteSize / scaler.Scale, scaler.Scale end)
	DayGuide.start(canvas, function() return visible, canvas.AbsoluteSize / scaler.Scale, scaler.Scale end)
end
return Hud
