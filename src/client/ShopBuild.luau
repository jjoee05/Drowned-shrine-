--!nonstrict
-- THE ROOM IS BUILT IN FRONT OF YOU. Owner: shop. Answers Cutscene "ShopUpgrade" for every step that adds a room to the one shop (world/lib/shop_one.luau); choreography in Shared/BuildShow.
-- Looks only: the server swaps the map underneath at 1.4 s (Game.moveHouse). This player's copy of the new room (group Step_n) is hidden as it arrives and then raised; what boarded it up
-- (group Until_n) is copied first, so that it can fly off after the server has taken the old map away. Whatever happens, everything ends exactly where the map says.
--   ShopBuild.changed:Connect(fn(what, step))   "start" "rise" "done"        ShopBuild.busy() → bool
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Show = require(Shared.BuildShow)
local ShopBuild = { changed = Signal.new() }
local Real
local Camera, Audio, FX
local run = nil
local V3, CF = Vector3.new, CFrame.new
local function opt(n)
	local m = script.Parent:FindFirstChild(n)
	local ok, r = pcall(require, m)
	return m and ok and r or nil
end
local WAIT = 8 -- seconds a slow phone gets to fetch the new house while the old one still stands (server/Game keeps it that long)
local function sound(n, vol, pitch) if Audio and Audio.play then pcall(Audio.play, n, nil, { vol = vol, pitch = pitch }) end end
local function fx(n, at, p) if FX and FX.has and FX.has(n) then pcall(FX.play, n, at, p) end end
local function partsOf(m)
	local l = {}
	if m:IsA("BasePart") then table.insert(l, m) end
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(l, d) end end
	return l
end
-- one unit = one direct child of the group: a wall, or a whole piece of furniture. Lights belong to whatever hangs nearest above them
local function gather(groups, hid) -- a step may be laid down in several groups of one name (the front room's things and the new room itself): all of them rise. Until 31 Dec only the first did, and the vault stood there at once
	local units, lights = {}, {}
	local all = {}
	for _, g in groups do for _, c in g:GetChildren() do table.insert(all, c) end end
	for _, c in all do
		local ps = partsOf(c)
		local e = { parts = {}, lights = {} }
		local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
		for _, p in ps do
			local l = p:FindFirstChildWhichIsA("Light")
			if l then table.insert(lights, { l = l, on = l.Enabled, pos = p.CFrame.Position }) end
			local tr = if hid and hid[p] then hid[p] else p.Transparency
			if tr < 1 then
				table.insert(e.parts, { p = p, home = p.CFrame, trans = tr })
				-- as it stands in the room: the boards of a wall lie on their sides, and by their own measure every wall was a floor and came late (the missing walls of 2 Jan)
				local c2, z = p.CFrame.Position, p.Size / 2
				local x, y, w = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
				local s = V3(math.abs(x.X) * z.X + math.abs(y.X) * z.Y + math.abs(w.X) * z.Z, math.abs(x.Y) * z.X + math.abs(y.Y) * z.Y + math.abs(w.Y) * z.Z, math.abs(x.Z) * z.X + math.abs(y.Z) * z.Y + math.abs(w.Z) * z.Z)
				lo, hi = V3(math.min(lo.X, c2.X - s.X), math.min(lo.Y, c2.Y - s.Y), math.min(lo.Z, c2.Z - s.Z)), V3(math.max(hi.X, c2.X + s.X), math.max(hi.Y, c2.Y + s.Y), math.max(hi.Z, c2.Z + s.Z))
			end
		end
		if #e.parts > 0 then
			e.pos, e.size, e.prop = (lo + hi) / 2, hi - lo, c:IsA("Model")
			e.shell = string.find(c.Name, "vault_wall") ~= nil or string.find(c.Name, "vault_end") ~= nil or string.find(c.Name, "vault_roof") or string.find(c.Name, "room_wall") ~= nil
			e.lamp = string.find(c.Name, "lantern") ~= nil or string.find(c.Name, "chandelier") ~= nil or string.find(c.Name, "candle") ~= nil
			e.flame = c:IsA("BasePart") and c.Material.Name == "Neon" and c.Size.Magnitude < 1
			table.insert(units, e)
		end
	end
	for _, l in lights do
		local best, bd = nil, 7
		for _, u in units do if u.lamp then
			local d = (u.pos - l.pos).Magnitude
			if d < bd then best, bd = u, d end
		end end
		l.unit = best
	end
	return units, lights
end
local function finish(s)
	if s.over then return end
	s.over = true
	for p, tr in s.hid or {} do if p.Parent then p.Transparency = tr end end
	for _, u in s.units or {} do for _, q in u.parts do if q.p.Parent then q.p.CFrame, q.p.Transparency = q.home, q.trans end end end
	for _, l in s.lights or {} do if l.l.Parent then l.l.Enabled = l.on end end
	if s.folder then s.folder:Destroy() end
	if s.conn then s.conn:Disconnect() end
	if Camera and s.shot then
		Camera.release(0.8)
		Camera.setUIMode(false, "build")
	end
	if run == s then run = nil end
	if Real and Real.move then Real.move(false) end
	ShopBuild.changed:Fire("done", s.step)
end
function ShopBuild.busy() return run ~= nil end
-- has the whole of a map arrived here? (the server writes how many pieces it has: Maps.load)
function ShopBuild.whole(name)
	local map = workspace:FindFirstChild(name)
	local all = map and map:GetAttribute("Pieces")
	if not map then return false elseif type(all) ~= "number" then return true end
	local c = 0
	for _, d in map:GetDescendants() do if d:IsA("BasePart") then c += 1 end end
	return c >= all * 0.985
end
function ShopBuild.start_(step)
	if run then finish(run) end
	if not Show.views[step] then return false end
	local s = { step = step, t = 0, rise = nil, dust = 0 }
	run = s
	-- the old boards: copied, because the server is about to take them away
	local old = workspace:FindFirstChild("Shop" .. (step - 1))
	local away = if step == 2 then V3(0, 0, -1) elseif step == 3 then V3(-1, 0, 0) elseif step == 4 then V3(0, 1, -0.3) else V3(0, -1, -0.2)
	s.folder = Instance.new("Folder")
	s.folder.Name = "ShopBuild"
	s.folder.Parent = workspace
	s.boards = {}
	local gone = old and old:FindFirstChild("Until_" .. step)
	if gone then
		for _, p in partsOf(gone) do
			if p.Transparency < 1 then
				if #s.boards < 90 then
					local c = p:Clone()
					c.CanCollide, c.CanQuery = false, false
					c.Parent = s.folder
					table.insert(s.boards, { p = c, home = p.CFrame })
				end
				p.Transparency = 1
			end
		end
		table.sort(s.boards, function(a, b) return a.home.Position.Y > b.home.Position.Y end)
	end
	s.away = away
	if Camera then
		Camera.setUIMode(true, "build")
		s.shot = Camera.cutscene(function() return Show.camera(step, s.t) end, { hold = true, blend = 0.6, sway = 0.35 })
	end
	if Real and Real.move then Real.move(true) end
	sound("wood_crack", 0.8, 0.8)
	sound("sting_upgrade", 0.8, 1)
	ShopBuild.changed:Fire("start", step)
	s.conn = RunService.RenderStepped:Connect(function(dt)
		if s.over then return end
		s.t += dt
		-- boards off
		if s.folder and s.t < Show.OLD + 0.6 then
			for i, b in s.boards do
				local turn, fall, done = Show.off(i, #s.boards, s.t, s.away)
				b.p.CFrame = CF(b.home.Position + fall.Position) * turn * b.home.Rotation
				if done then b.p.Transparency = 1 end
				if not b.hit and fall.Position.Magnitude > 0.01 then
					b.hit = true
					if i % 4 == 1 then
						sound("wood_crack", 0.4, 0.9 + (i % 5) * 0.08)
						fx("dust", CF(b.home.Position), { amount = 0.7 })
					end
				end
			end
		elseif s.boards[1] then
			for _, b in s.boards do b.p:Destroy() end
			s.boards = {}
		end
		-- the new map has come: hide the room at once, wait for its pieces, then raise it
		if not s.units then
			local map = workspace:FindFirstChild("Shop" .. step)
			local groups, n = {}, 0
			for _, g in if map then map:GetChildren() else {} do if g.Name == "Step_" .. step then table.insert(groups, g) end end
			if map then n = #map:GetDescendants() end
			if #groups > 0 then
				-- 2 Jan (Jamie: "things oversized and walls missing, very glitchy"): one frame without a new piece used to count as "it has all come". On a phone the room comes in bursts, so
				-- the show began with a third of it and the rest popped in at full size around half-risen walls. Now every piece is hidden the moment it lands, and the room rises when
				-- nothing has come for half a second and the map is whole (the server writes how many pieces it has), or after five seconds whatever has come.
				s.count = s.count or -1
				s.hid = s.hid or {}
				s.first = s.first or s.t
				if n ~= s.count then
					s.quiet = s.t
					-- the WHOLE new house, not only the new room: its old walls come in bursts too, and until the last of it is here the old house stands (day, 2 Jan)
					for _, g in { map } do for _, d in g:GetDescendants() do
						if d:IsA("BasePart") and s.hid[d] == nil and d.Transparency < 1 then
							s.hid[d] = d.Transparency
							d.Transparency = 1
						end
					end end
				end
				local whole = true
				local all = map:GetAttribute("Pieces")
				if type(all) == "number" and s.t - s.first < WAIT then
					local c = 0
					for _, d in map:GetDescendants() do if d:IsA("BasePart") then c += 1 end end
					whole = c >= all * 0.985
				end
				-- and nothing is shown before it wears its surface: twelve pieces a frame made three thousand pieces of bare plaster for four seconds and more (old PM, 2 Jan)
				if whole and Real and Real.left and Real.left() > 0 and s.t - s.first < WAIT then whole = false end
				if n == s.count and whole and (s.t - s.quiet >= 0.5 or s.t - s.first >= WAIT) then
					s.units, s.lights = gather(groups, s.hid)
					-- one frame: the old house goes, the new one stands in its place, and only the new room is still to come
					for p, tr in s.hid do
						local new = false
						for _, g in groups do if p:IsDescendantOf(g) then new = true end end
						if not new then p.Transparency = tr end
					end
					local was = workspace:FindFirstChild("Shop" .. (step - 1))
					if was then
						for _, d in was:GetDescendants() do if d:IsA("BasePart") then d.Transparency = 1 elseif d:IsA("Light") or d:IsA("SurfaceGui") or d:IsA("ParticleEmitter") then d.Enabled = false end end
					end
					s.plan = Show.plan(s.units, step)
					s.rise = s.t
					for _, l in s.lights do l.l.Enabled = false end
					sound("ladder_roll", 0.5, 0.8)
					ShopBuild.changed:Fire("rise", step)
				end
				s.count = n
			end
		end
		if s.units then
			local t = s.t - s.rise
			local ps, cs = {}, {}
			for i, u in s.units do
				if not u.home then
					local q = s.plan[i]
					local seen, off = Show.at(q, t)
					local at = CF(u.pos) * off * CF(-u.pos)
					for _, e in u.parts do
						if e.p.Parent then
							table.insert(ps, e.p)
							table.insert(cs, if seen >= 1 and off == CF() then e.home else at * e.home)
							e.p.Transparency = 1 - seen * (1 - e.trans)
						end
					end
					if not u.landed and t > q.delay + q.len * 0.28 then
						u.landed = true
						if u.size.Magnitude > 12 and s.t - s.dust > 0.16 then
							s.dust = s.t
							sound(if q.kind == "prop" then "chop" else "ladder_roll", 0.3, 0.7 + 0.06 * (i % 6))
							fx("dust", CF(u.pos - V3(0, u.size.Y / 2, 0)), { amount = 1 })
							if Camera and Camera.shake then Camera.shake(0.05, 0.25) end
						end
					end
					if t >= q.delay + q.len then
						u.home = true
						for _, l in s.lights do if l.unit == u and l.l.Parent then
							l.l.Enabled = l.on
							sound("match_light", 0.4, 0.95 + 0.1 * (i % 3))
						end end
					end
				end
			end
			if #ps > 0 then workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged) end
			if t > Show.RISE * 0.86 then for _, l in s.lights do if not l.unit and l.l.Parent then l.l.Enabled = l.on end end end
			if t >= Show.RISE then finish(s) end
		elseif s.t > Show.LENGTH + WAIT then finish(s) end -- the map never came: give the player his eyes back
	end)
	return true
end
function ShopBuild.init() Camera, Audio, FX, Real = opt("Camera"), opt("Audio"), opt("FX"), opt("RealSurfaces") end
function ShopBuild.start()
	Net.on("Cutscene", function(id, params)
		if id == "ShopUpgrade" and type(params) == "table" and type(params.to) == "number" and workspace:FindFirstChild("Shop" .. (params.to - 1)) then
			local map = workspace:FindFirstChild("Shop" .. (params.to - 1))
			if map:FindFirstChild("Step_1") then ShopBuild.start_(params.to) end -- from the street to the door is the front's own waking (ShopFront)
		end
	end)
end
return ShopBuild
