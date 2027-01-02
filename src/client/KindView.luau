--!nonstrict
-- WHAT THE FIFTY LEAVE IN THE WORLD (talk/12_WANDS.md, Shared/WandArts.kinds). Owner: wands. Drawn for everybody from what the server says; my own sweep and shot at once from client/Combat.
--   Kind.fan(from, dir, r, cos, color, big)    a broom's stroke: a curved band of moving air and what it carries
--   Kind.sound(from, dir, color, dist, secs)   a whistle: rings, one behind the other, and no bolt
--   cues: pool { at, r, time }   plant { who, at, look, r, till }   unplant { who, broken }   fan, warded { plant }
-- and THE CANDLE-END's trick: whoever carries one walks in its light after dusk, unless his block has just put it out (attribute Snuffed)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local ClientState = require("./ClientState")
local Draw = require("./Missions/_draw")
local Me = require("./Feel/Me")
local V3 = Vector3.new
local Kind: any = {}
local live: { any } = {} -- { t, secs, step(k, dt), stop() }
local function add(secs, step, stop) table.insert(live, { t = 0, secs = secs, step = step, stop = stop }) end
function Kind.fan(from: Vector3, dir: Vector3, r: number, cos: number, color, big: boolean?)
	local flat = dir * V3(1, 0, 1)
	if flat.Magnitude < 0.01 then return end
	local look = CFrame.lookAt(from, from + flat.Unit)
	local half = math.acos(math.clamp(cos, -1, 1))
	local bands = {}
	for i = 1, (if big then 4 else 3) do bands[i] = Draw.wisp(color, (if big then 1.5 else 0.9) * (1.15 - i * 0.2), 0.25) end
	local side = if math.random() < 0.5 then -1 else 1
	local secs = if big then 0.42 else 0.28
	add(secs, function(k)
		local e = 1 - (1 - k) ^ 3
		for i, b in bands do
			local a1 = side * half * (-1 + 2 * e - 0.1 * i)
			local a0 = a1 - side * half * 0.85 * (1 - 0.5 * k)
			local d = r * (0.42 + 0.17 * i) * (0.75 + 0.25 * e)
			local function at(a) return (look * CFrame.Angles(0, -a, 0) * CFrame.new(0, -2.1 + 0.35 * i, -d)).Position end
			b.set(at(a0), at(a1), 0.55 * side, math.sin(math.pi * math.min(1, k * 1.05)) * (0.85 - 0.14 * i))
		end
	end, function() for _, b in bands do b.free() end end)
	for i = -1, 1 do
		local a = half * 0.6 * i
		task.delay(0.05 + 0.04 * (i + 1), function()
			local p = (look * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -r * 0.6)).Position
			Me.fx("dust", CFrame.new((Draw.ground(p, 3, 9))), { size = if big then 1.3 else 0.7 })
		end)
	end
	Me.sound("whoosh", from, { pitch = if big then 0.7 else 1.05, vol = if big then 0.9 else 0.6 })
end
function Kind.sound(from: Vector3, dir: Vector3, color, dist: number, secs: number, big: boolean?)
	local n = if big then 4 else 2
	for i = 0, n - 1 do
		task.delay(i * 0.05, function()
			local segs, parts = 10, {}
			for j = 1, segs do parts[j] = Draw.stroke(from, from + V3(0, 0.1, 0), 0.05, color, {}) end
			local cf = CFrame.lookAt(from, from + dir)
			add(math.clamp(secs, 0.12, 0.7), function(k)
				local r = (if big then 0.5 else 0.25) + (if big then 2.6 else 1.1) * k
				local here = cf * CFrame.new(0, 0, -dist * k)
				for j, p in parts do
					local a, b = (j - 1) / segs * 2 * math.pi, j / segs * 2 * math.pi
					Draw.setStroke(p, (here * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0)).Position, (here * CFrame.new(math.cos(b) * r, math.sin(b) * r, 0)).Position, 0.05 * (1 - 0.6 * k))
					p.Transparency = 0.35 + 0.65 * k
				end
			end, function() for _, p in parts do Draw.free(p) end end)
		end)
	end
	Me.sound("whistle", from, { pitch = if big then 1.15 else 1.9, vol = if big then 0.55 else 0.25 })
end
local cues: { [string]: any } = {}
-- what was planted: a small brown thing with a spark in it. What grows: stems that come up crooked, and sink again
local sown: { [number]: any } = {}
local function grow(d)
	local stems, n = {}, math.floor(4 + d.r * 1.6)
	for i = 1, n do
		local a, far = i * 2.4, d.r * 0.92 * math.sqrt((i - 0.5) / n)
		local foot = Draw.ground(d.at + V3(math.cos(a) * far, 0, math.sin(a) * far), 3, 9)
		local lean = V3(math.cos(a + 1.3) * 0.5, 0, math.sin(a + 1.3) * 0.5)
		stems[i] = { foot = foot, lean = lean, h = 0.9 + 1.1 * (i * 0.618 % 1), p = Draw.stroke(foot, foot + V3(0, 0.05, 0), 0.2, "#4d3a24", { mat = "Wood" }), q = Draw.stroke(foot, foot + V3(0, 0.05, 0), 0.12, "#6f8a3d", { mat = "Grass" }) }
	end
	local w = d.wait or 0.5
	task.delay(w, Me.sound, "creak", d.at, { pitch = 1.3, vol = 0.5 })
	task.delay(w, Me.fx, "leafburst", CFrame.new(d.at), { amount = 0.5 })
	local secs = d.time + 0.4
	add(secs, function(k)
		local t = k * secs
		local up = math.clamp((t - w) / 0.18, 0, 1) * math.clamp((secs - t) / 0.35, 0, 1)
		for i, s in stems do
			local u = up * (1 + 0.06 * math.sin(t * 5 + i))
			local mid = s.foot + s.lean * 0.5 * u + V3(0, s.h * 0.6 * u - 0.1, 0)
			Draw.setStroke(s.p, s.foot - V3(0, 0.2, 0), mid, 0.2)
			Draw.setStroke(s.q, mid, mid - s.lean * 0.55 * u + V3(0, s.h * 0.45 * u, 0), 0.12)
		end
	end, function() for _, s in stems do Draw.free(s.p) Draw.free(s.q) end end)
end
function cues.poolEnd(d)
	local w = d.id and sown[d.id]
	if w then sown[d.id] = nil Draw.free(w.p) end
	if d.burst then
		Me.fx("artHit", CFrame.new(d.at + V3(0, 0.6, 0)), { color = "#e0b060", element = "whisker", power = 0.8, r = d.r })
		Me.fx("woodchips", CFrame.new(d.at + V3(0, 0.6, 0)), { amount = 1.5 })
		Me.sound("wood_crack", d.at, { pitch = 0.9, vol = 1 })
	end
end
function cues.pool(d)
	if d.kind == "root" then return grow(d) end
	if d.kind == "mine" then
		local at = Draw.ground(d.at, 4, 14)
		local p = Draw.stroke(at + V3(0, 0.05, 0), at + V3(0, 0.6, 0), if d.r > 4 then 0.6 else 0.42, "#7a5230", { mat = "Wood", light = 5, bright = 0.5 })
		sown[d.id] = { p = p }
		task.delay(d.time, function() if sown[d.id] and sown[d.id].p == p then sown[d.id] = nil Draw.fade(p, 0.3) end end)
		return
	end
	local at, normal = Draw.ground(d.at, 4, 14)
	Me.fx("fire", CFrame.new(at, at + normal) * CFrame.Angles(math.rad(-90), 0, 0), { time = d.time, size = math.clamp(d.r * 0.32, 0.6, 2.4) })
	for i = 1, math.floor(d.r) do -- and little ones round it, so that one sees how far it reaches
		local a = i / math.floor(d.r) * 2 * math.pi + d.at.X
		local p = Draw.ground(at + V3(math.cos(a), 0, math.sin(a)) * d.r * 0.72, 3, 6)
		Me.fx("fire", CFrame.new(p), { time = d.time * (0.75 + 0.2 * math.sin(a * 3)), size = 0.45, small = true })
	end
end
-- the peg: five stakes driven in a curve, a rope of light from head to head. It loses a stake for every fifth it has taken
local stands: { [number]: any } = {}
local function fell(w, broken)
	for _, p in w.parts do if broken then Draw.fade(p, 0.35) else Draw.fade(p, 0.15) end end
	w.parts = {}
end
function cues.plant(d)
	local old = stands[d.who]
	if old then fell(old) end
	local cf = CFrame.lookAt(d.at, d.at + d.look)
	local w = { parts = {}, stakes = {}, at = d.at, k = 1 }
	local gold = Draw.color("#ffcf8a")
	local heads = {}
	for i = 1, 5 do
		local a = (i - 3) / 2
		local foot = Draw.ground((cf * CFrame.new(a * d.r * 0.92, 0, 0.9 * a * a)).Position + V3(0, 1, 0), 4, 12)
		local lean = (cf * CFrame.Angles(math.rad(-9), 0, math.rad(-7 * a))).UpVector
		local p = Draw.stroke(foot - lean * 0.3, foot + lean * 4.6, 0.34, "#8a6238", { mat = "Wood" })
		heads[i] = foot + lean * 4.3
		table.insert(w.parts, p)
		w.stakes[i] = p
		if i > 1 then
			for _, h in { 0, -1.5, -3 } do table.insert(w.parts, Draw.stroke(heads[i - 1] + V3(0, h, 0), heads[i] + V3(0, h, 0), 0.07, gold, if h == 0 then { light = 7, bright = 0.5, trans = 0.1 } else { trans = 0.35 })) end
		end
		task.delay(0.04 * math.abs(i - 3), Me.fx, "dust", CFrame.new(foot), { size = 0.6 })
	end
	stands[d.who] = w
	Me.sound("knock_wood", d.at, { pitch = 0.7, vol = 1 })
	task.delay(0.09, Me.sound, "knock_wood", d.at, { pitch = 0.62, vol = 0.9 })
end
function cues.unplant(d)
	local w = stands[d.who]
	if not w then return end
	stands[d.who] = nil
	if d.broken then
		Me.fx("woodchips", CFrame.new(w.at + V3(0, 2, 0)), { amount = 2 })
		Me.sound("ward_break", w.at)
	end
	fell(w, d.broken)
end
function cues.warded(d)
	local w = d.plant and stands[d.who]
	if not w then return end
	Me.fx("woodchips", CFrame.new(d.at), { amount = 0.6 })
	Me.sound("knock_wood", d.at, { pitch = 1.1 })
	local left = math.ceil((d.k or 0) * 5)
	for i, p in w.stakes do if i % 5 + 1 > left and p.Color ~= Color3.new(0.14, 0.1, 0.08) then p.Color = Color3.new(0.14, 0.1, 0.08) end end -- the spent ones are burnt black
end
-- the quill: how many times he has signed, in ink, by the crosshair
local ink: any = nil
function cues.signed(d)
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return end
	if not ink then
		ink = Instance.new("ScreenGui")
		ink.Name, ink.IgnoreGuiInset, ink.ResetOnSpawn, ink.DisplayOrder = "Signed", true, false, 5
		for i = 1, 3 do
			local l = Instance.new("TextLabel")
			l.Name, l.AnchorPoint, l.BackgroundTransparency = "S" .. i, Vector2.new(0.5, 0.5), 1
			l.Size, l.Position = UDim2.fromOffset(30, 34), UDim2.new(0.5, 54 + i * 17, 0.5, -4)
			l.Font, l.TextSize, l.Text, l.Rotation = Enum.Font.Antique, 34, "/", 8
			l.TextColor3, l.TextStrokeColor3, l.TextStrokeTransparency = Color3.fromHex("#b9ccff"), Color3.fromHex("#10182c"), 0.3
			l.Parent = ink
		end
		ink.Parent = pg
	end
	local stamp = os.clock()
	ink:SetAttribute("At", stamp)
	for i = 1, 3 do
		local l = ink:FindFirstChild("S" .. i)
		l.Visible = i <= d.n
		l.TextColor3 = Color3.fromHex(if d.n >= 3 then "#ffffff" else "#b9ccff")
	end
	Me.sound("quill", nil, { pitch = 0.9 + 0.12 * d.n, vol = 0.5 })
	task.delay(4, function() if ink:GetAttribute("At") == stamp then for _, l in ink:GetChildren() do l.Visible = false end end end)
end
function cues.fan(d) Kind.fan(d.from, d.dir, d.r, d.cos, Draw.color(d.color), d.r > 14) end
function cues.combat(d)
	if d.on == true then return end
	for who, w in stands do fell(w) stands[who] = nil end
	for id, w in sown do Draw.free(w.p) sown[id] = nil end
end
-- ── the candle ──────────────────────────────────────────────────────────────────────────
local DARK = { Night = true, Evening = true, Closing = true, Finale = true }
local lamps: { [Player]: any } = {}
local function carries(p: Player): string?
	local D = ClientState.data
	local i = D.players and D.players[tostring(p.UserId)] or D.players and D.players[p.UserId :: any]
	local w = i and i.wandId and D.wands and D.wands[i.wandId]
	return w and w.pattern
end
local function candle(now: number)
	for p, l in lamps do if not p.Parent or not l.Parent then l:Destroy() lamps[p] = nil end end
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local on = root ~= nil and DARK[ClientState.data.phase] == true and carries(p) == "candle"
		local l = lamps[p]
		if on and not l then
			l = Instance.new("PointLight")
			l.Name, l.Color, l.Range, l.Brightness, l.Shadows = "CandleEnd", Color3.fromHex("#ffb765"), 26, 0, p == Players.LocalPlayer
			l.Parent = root
			lamps[p] = l
		end
		if l then
			local out = (p:GetAttribute("Snuffed") or 0) > workspace:GetServerTimeNow()
			local want = if on and not out then 1.5 + 0.14 * math.sin(now * 9.1) + 0.1 * math.sin(now * 23.7 + 1) else 0
			l.Brightness += (want - l.Brightness) * (if out then 0.6 else 0.2)
			if not on and l.Brightness < 0.02 then l:Destroy() lamps[p] = nil end
		end
	end
end
local slow = 0
local function step(dt: number)
	for i = #live, 1, -1 do
		local e = live[i]
		e.t += dt
		if e.t >= e.secs then e.stop() table.remove(live, i) else e.step(e.t / e.secs, dt) end
	end
	slow += dt
	if slow > 0.05 then slow = 0 candle(os.clock()) end
end
function Kind.init()
	Net.on("MissionCue", function(name, d) local f = cues[name] if f then f(d or {}) end end)
end
function Kind.start() RunService.Heartbeat:Connect(step) end
Kind._ = { cues = cues, step = step, stands = stands, lamps = lamps }
return Kind
