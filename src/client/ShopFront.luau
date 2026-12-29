--!nonstrict
-- THE SHOPFRONT, alive. Owner: front (row SHOP). Rules: Shared/ShopHours. Parts: world/lib/shop_front.luau (F.tiny) and every LitWindow in the street.
-- Reads phase and stage from ClientState and moves this player's copy of the parts: the door opens for whoever comes near and stands open by day, the sign turns, the shutters go up and
-- come down, windows and lamps follow the hour, the loose magic drifts, and the first time the shop is ours (stage 2 to 3) the whole building wakes, once somebody is in the street to see it.
-- Upgrades that show outside: a ShopToggle group with Key "Up_<upgrade id>" appears when State.upgrades has that id, and is set down with a bump if it was bought just now.
--   ShopFront.changed:Connect(fn(what))   "bought"  "door_open" "door_shut" "open" "closed" "waking" "awake"     (for tips, camera, music)
--   ShopFront.wakeNow()                   play the waking again
-- Looks only: nothing here collides or decides anything, so players cannot get stuck and clients cannot disagree about the game.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PlayersS = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Hours = require(Shared.ShopHours)
local Signal = require(Shared.Signal)
local ShopFront = { changed = Signal.new() }
local CF, A = CFrame.new, CFrame.Angles
local DARK = Color3.fromRGB(20, 26, 38)
local ClientState, Audio
local shop: any, panes: any, count = nil, {}, {}
local S = { t = 0, near = false, angle = 0, v = 0, shut = 0, win = 0, lamp = 0, magic = 0, wakeT = nil, wakeWait = false, slow = 0, look = 0, stage = nil }
local want = Hours.of("Title", 1)

local function opt(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local function sound(name, at, vol, pitch) if Audio and Audio.play then pcall(Audio.play, name, at, { vol = vol, pitch = pitch }) end end
local function parts(g) local l = {} for _, d in g:GetDescendants() do if d:IsA("BasePart") then table.insert(l, d) end end return l end
-- one number per window that is the same for everybody
local function hash(p) local v = math.sin(p.X * 12.9898 + p.Y * 78.233 + p.Z * 37.719) * 43758.5453 return v - math.floor(v) end
local function setToggle(t, on)
	if not t or t.on == on then return end
	t.on = on
	for _, d in t.g:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency = on and (d:GetAttribute("ShowT") or 0) or 1
		elseif d:IsA("Light") or d:IsA("SurfaceGui") then d.Enabled = on end
	end
end
-- look the shop's parts up again: after a map change, and while its pieces are still arriving
local function bind(model)
	local b = { model = model, toggles = {}, wake = {}, floats = {}, lights = {}, panes = {} }
	for _, d in model:GetDescendants() do
		local o = d:GetAttribute("WakeOrder")
		if d:GetAttribute("Hinge") and d:HasTag("FrontDoor") then
			local h = d:GetAttribute("Hinge")
			b.door = { hinge = h, list = parts(d), rest = {}, cfs = {} }
			local back = h * A(0, math.rad(-Hours.WIDE), 0) * h:Inverse() -- built standing open: this shuts it
			for i, p in b.door.list do b.door.rest[i] = back * p.CFrame end
		elseif d:HasTag("ShopToggle") then b.toggles[d:GetAttribute("Key")] = { g = d }
		elseif d:HasTag("ShopFloat") then
			local f = { list = parts(d), rest = {}, cfs = {}, bob = d:GetAttribute("Bob") or 0.3, phase = d:GetAttribute("Phase") or 0, spin = d:GetAttribute("Spin") or 0 }
			local mid = Vector3.zero
			for i, p in f.list do f.rest[i] = p.CFrame mid += p.CFrame.Position end
			f.mid = CF(mid / math.max(1, #f.list))
			table.insert(b.floats, f)
		end
		if (d:IsA("PointLight") or d:IsA("SpotLight")) and d:GetAttribute("Front") then -- the lamps inside are not ours
			local n = d.Name ~= "PointLight" and d.Name ~= "SpotLight" and d.Name or d.Parent.Name
			local kind = (string.find(n, "Star") or string.find(n, "Circle") or string.find(n, "Crystal")) and "magic" or string.find(n, "Shop") and "win" or "lamp"
			table.insert(b.lights, { l = d, full = d:GetAttribute("Full") or d.Brightness, kind = kind, seed = #b.lights })
			d:SetAttribute("Full", b.lights[#b.lights].full)
		end
		if d:GetAttribute("Lit") ~= nil and d:IsA("BasePart") then
			local c = d:GetAttribute("Full") or d.Color
			d:SetAttribute("Full", c)
			if d:GetAttribute("Lit") and (d.Material == Enum.Material.Neon or d:GetAttribute("Window")) then table.insert(b.panes, { p = d, c = c, ours = o ~= nil, h = hash(d.CFrame.Position) }) end
		elseif o then
			for _, p in d:IsA("BasePart") and { d } or parts(d) do
				local full = p:GetAttribute("FullT") or p.Transparency
				p:SetAttribute("FullT", full)
				table.insert(b.wake, { p = p, o = o, full = full })
			end
		end
	end
	return b
end
local function hiddenUntilWoken(k)
	for _, w in shop.wake do w.p.Transparency = 1 - (1 - w.full) * (k and k[w.o] or 1) end
end
-- windows and lamps. force = redraw even if nothing moved
local function light(k)
	local w, l, m = S.win * (k and k[3] or 1), S.lamp * (k and k[3] or 1), S.magic * (k and k[6] or 1)
	for _, b in panes do
		for _, q in b.panes do
			local on = q.ours and w or Hours.window(S.phase, q.h)
			q.now = q.now and q.now + (on - q.now) * 0.12 or on
			if not q.shown or math.abs(q.now - q.shown) > 0.01 then
				q.shown = q.now
				if q.p:GetAttribute("Window") then q.p:SetAttribute("Glow", q.now) else q.p.Color = DARK:Lerp(q.c, q.now) end -- client/Windows draws the room behind it
			end
		end
	end
	if shop and shop.ours then
		for _, q in shop.lights do
			local f = if q.kind == "lamp" then Hours.flicker(S.t, q.seed) else 1
			q.l.Brightness = q.full * f * (if q.kind == "win" then w elseif q.kind == "magic" then m else l)
		end
	end
end
local function moveAll(list, cfs)
	for _, p in list do if p.Parent == nil then return end end -- the shop was swapped a moment ago; look() binds the new one
	workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
-- what was bought stands there; a new thing drops the last hand's width and settles
local function upgrades(dt)
	local have = ClientState.data.upgrades or {}
	for key, t in shop.toggles do
		if string.sub(key, 1, 3) == "Up_" then
			local id = string.sub(key, 4)
			local on = have[id] and true or false
			if on and not t.on and S.had and not S.had[id] then
				t.drop, t.v = 1, 0
				if not t.rest then
					t.list, t.rest, t.cfs = parts(t.g), {}, {}
					for i, p in t.list do t.rest[i] = p.CFrame end
				end
			end
			setToggle(t, on)
			if t.drop then
				t.v -= 26 * math.min(dt, 0.05)
				t.drop += t.v * math.min(dt, 0.05)
				if t.drop <= 0 then
					if not t.hit then
						t.hit = true
						sound("step_wood", t.rest[1].Position, 0.7, 1)
						ShopFront.changed:Fire("bought")
					end
					t.drop, t.v = 0, -t.v * 0.3
				end
				local lift = CF(0, t.drop, 0)
				for i in t.list do t.cfs[i] = lift * t.rest[i] end
				moveAll(t.list, t.cfs)
				if t.hit and t.drop == 0 and t.v < 0.6 then t.drop, t.hit = nil, nil end
			end
		end
	end
	if not S.had and ClientState.data.phase ~= "Title" then S.had = {} end
	if S.had then for id, v in have do if v then S.had[id] = true end end end
end
local function near(pos, r)
	for _, p in PlayersS:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - pos).Magnitude < r then return true end
	end
	return false
end
-- maps come and go, and their pieces arrive over a few frames: bind again whenever the number of pieces has changed
local function look()
	for _, name in { "Street", "Shop1", "Shop2", "Shop3", "Shop4", "Shop5", "Shop6" } do
		local m = workspace:FindFirstChild(name)
		local n = m and #m:GetDescendants() or nil
		if n ~= count[name] then
			count[name] = n
			local old = panes[name]
			if old and old.door then -- back to the pose it was built in, also when the map leaves: a half open door is not one to measure from
				for i, p in old.door.list do p.CFrame = old.door.hinge * A(0, math.rad(Hours.WIDE), 0) * old.door.hinge:Inverse() * old.door.rest[i] end
			end
			if old then for _, f in old.floats do moveAll(f.list, f.rest) end end
			panes[name] = m and bind(m) or nil
			if string.sub(name, 1, 4) == "Shop" then
				if m then
					shop = panes[name]
					shop.ours = shop.door ~= nil
					S.shown = nil
				elseif shop and old == shop then shop = nil end
			end
		end
	end
end
local function read()
	local d = ClientState.data
	local stage = d.stage or 1
	if S.stage and S.stage < 3 and stage >= 3 and S.phase and S.phase ~= "Title" then S.wakeWait = true end -- bought just now, not loaded from a save
	S.stage, S.phase = stage, d.phase or "Title"
	local w = Hours.of(S.phase, stage)
	if want.sign ~= w.sign and w.sign and want.sign then
		ShopFront.changed:Fire(w.sign == "Open" and "open" or "closed")
		if shop and shop.door then sound("bell_counter", shop.door.hinge.Position, 0.6, w.sign == "Open" and 1.1 or 0.8) end
	end
	want = w
end
function ShopFront.wakeNow() S.wakeWait, S.wakeT = true, nil end
function ShopFront.step(dt)
	S.t += dt
	S.look -= dt
	if S.look <= 0 then S.look = 0.5 look() end
	local b = shop
	local k = math.min(1, dt * 1.6)
	S.win += (want.windows - S.win) * k
	S.lamp += (want.lamps - S.lamp) * k
	S.magic += (want.magic - S.magic) * k
	S.slow -= dt
	local tick = S.slow <= 0
	if tick then S.slow = 0.1 end
	if b then upgrades(dt) end
	if not (b and b.ours) then if tick then light(nil) end return end
	local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or b.door.hinge.Position
	local close = (eye - b.door.hinge.Position).Magnitude < 150
	-- waking: wait until this player stands in the street, then play it once
	local wk = nil
	if S.wakeWait then
		if not S.wakeT then
			local p = b.door.hinge:PointToObjectSpace(eye)
			if p.Z < -5 and p.Magnitude < 75 then
				S.wakeT = 0
				ShopFront.changed:Fire("waking")
			end
		else S.wakeT += dt end
		local done
		wk, done = Hours.wake(S.wakeT or 0)
		if S.wakeT then
			for i, at in Hours.WAKE do if S.wakeT >= at and S.wakeT - dt < at then sound(({ "ward_up", "unicorn_chime", "match_light", "creak", "troll_voice", "wand_pop" })[i], b.door.hinge.Position, 0.6, 1) end end
		end
		if done then
			S.wakeWait, S.wakeT, wk = false, nil, nil
			hiddenUntilWoken(nil)
			ShopFront.changed:Fire("awake")
		else hiddenUntilWoken(wk) end
	end
	if tick or wk then light(wk) end
	if not close then return end
	-- the sign and the shutters
	setToggle(b.toggles.SignOpen, want.sign == "Open")
	setToggle(b.toggles.SignClosed, want.sign ~= "Open")
	setToggle(b.toggles.Shutters, want.shutters)
	-- the door
	if tick then
		local n = near(b.door.hinge.Position + b.door.hinge.RightVector * 2.3, S.near and 9 or 7) -- a little further to shut than to open, so that it does not chatter
		if n ~= S.near then S.near = n end
	end
	local goal = Hours.doorAngle(want.door, S.near)
	if goal ~= S.goal then
		if S.goal ~= nil then
			sound(goal == 0 and "door_close" or "door_open", b.door.hinge.Position, 0.6, 1)
			ShopFront.changed:Fire(goal == 0 and "door_shut" or "door_open")
		end
		S.goal = goal
	end
	S.angle, S.v = Hours.spring(S.angle, S.v, goal, dt, goal == 0 and 0.9 or 0.7, 0.62)
	if S.angle > 0 then S.angle, S.v = 0, -S.v * 0.25 end -- it meets its frame and bounces once
	if not S.shown or math.abs(S.angle - S.shown) > 0.02 then
		S.shown = S.angle
		local m = b.door.hinge * A(0, math.rad(S.angle), 0) * b.door.hinge:Inverse()
		for i in b.door.list do b.door.cfs[i] = m * b.door.rest[i] end
		moveAll(b.door.list, b.door.cfs)
	end
	-- books, candles, the study and the brass rings: slow, each in its own time
	for _, f in b.floats do
		local a = S.t * 0.7 + f.phase
		local m = CF(0.12 * f.bob * math.sin(a * 0.53), f.bob * math.sin(a), 0) * f.mid * A(math.rad(1.6 * math.sin(a * 0.8)), math.rad(f.spin * S.t + (f.spin == 0 and 5 * math.sin(a * 0.37) or 0)), math.rad(1.2 * math.cos(a * 0.6))) * f.mid:Inverse()
		for i in f.list do f.cfs[i] = m * f.rest[i] end
		moveAll(f.list, f.cfs)
	end
end
function ShopFront.debug() return S, shop, want end
function ShopFront.init()
	ClientState, Audio = require(script.Parent.ClientState), opt("Audio")
	read()
	ClientState.changed:Connect(function(patch) if patch.phase or patch.stage then read() end end)
end
function ShopFront.start() RunService.RenderStepped:Connect(function(dt) local ok, e = pcall(ShopFront.step, dt) if not ok and not S.warned then S.warned = true warn("[ShopFront] " .. tostring(e)) end end) end
return ShopFront
