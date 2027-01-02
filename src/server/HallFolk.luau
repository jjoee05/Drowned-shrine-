--!nonstrict
-- THE SIX WHO LIVE IN THE GUILD HALL. Owner: front. Who, where and what they say: Shared/HallFolkWords. server/HallRoom calls HallFolk.start() once.
-- The porter stands at the doors, the old Master sleeps by the fire, the apprentice sweeps an aisle, a lady goes from case to case, two makers argue over a wand. Come near and one of them says a thing to you, once. When the hall fills up, all but the porter and the Master go home.
local Shared = game:GetService("ReplicatedStorage").Shared
local Actor, Looks, Folk = require(Shared.Actor), require(Shared.Looks), require(Shared.HallFolkWords)
local Maps, Players, Cast = require("./Maps"), require("./Players"), require("./Cast")
local V3, CF = Vector3.new, CFrame.new
local M: any = { here = {} } -- i → { a = actor, home, said = { [uid] = time } }
local heard: { [string]: any } = {} -- uid → { [i] = { [k] = true }, row = { [n] = true } }
local base = V3()
local function at(q) return base + V3(q[1], 0, q[2]) end
local function facing(f) return CFrame.lookAt(at(f.at), at(f.face)) + V3(0, f.up or 0, 0) end
local function near(pos, r)
	local l = {}
	for _, p in Players.list() do
		local root = Players.root(p)
		if root and ((root.Position - pos) * V3(1, 0, 1)).Magnitude < r then table.insert(l, p) end
	end
	return l
end
local function mine(uid) heard[uid] = heard[uid] or { row = {} } return heard[uid] end
local function back(e, f) if e.a.Parent and not e.going then Actor.anim(e.a, f.anim) end end
local function say(e, f, text, to)
	e.busy = true
	local root = Players.root(to[1])
	if root and e.a.Parent then e.a:SetAttribute("LookAt", root.Position + V3(0, 1.5, 0)) end
	Cast.say(f.name, text, { actor = e.a, mood = f.mood, to = to, anim = if f.act == "sit" then "sit" else "talk" })
	if e.a.Parent then e.a:SetAttribute("LookAt", nil) end
	back(e, f)
	e.busy = false
end
-- what each does when nobody talks to him
local function sweep(e, f)
	local a, b = at(f.at), at(f.to)
	local way, k, n = 1, 0, 7
	while e.a.Parent and not e.going do
		if not e.busy then
			k += way
			if k >= n or k <= 0 then way = -way end
			if Actor.walk(e.a, { a:Lerp(b, k / n) }, 2.2) and not e.going and not e.busy then Actor.anim(e.a, f.anim) end
		end
		task.wait(4.5)
	end
end
local function stroll(e, f)
	local k, way = 2, 1
	while e.a.Parent and not e.going do
		task.wait(7)
		if not e.busy and not e.going then
			if k + way > #f.along or k + way < 1 then way = -way end
			k += way
			local to = at(f.along[k])
			if Actor.walk(e.a, { to }, 2.6, CFrame.lookAt(to, to + V3(-1, 0, 0))) and not e.going then back(e, f) end
		end
	end
end
local function argue()
	local i, j
	for k, f in Folk.LIST do if f.act == "argue" then if not i then i = k else j = k end end end
	while true do
		task.wait(6)
		local a, b = M.here[i], M.here[j]
		if a and b and not (a.busy or b.busy or a.going or b.going) then
			local l, row = {}, nil
			for _, p in near(a.a.Position, 15) do
				local r = mine(Players.uid(p)).row
				for n = 1, #Folk.ROW do
					if not r[n] then
						if row == nil then row = n end
						if row == n then table.insert(l, p) r[n] = true end
						break
					end
				end
			end
			if row and #l > 0 then
				say(a, Folk.LIST[i], Folk.ROW[row][1], l)
				if b.a.Parent then say(b, Folk.LIST[j], Folk.ROW[row][2], l) end
			end
		end
	end
end
local function come(i)
	local f = Folk.LIST[i]
	local a = Actor.spawn("customer", facing(f), { Who = f.who, Anim = f.anim, Mood = f.mood, Holding = f.hold, Breath = false, Look = Looks.finish({ person = f.who, groups = { body = "slim", outfit = "coat", cloak = "none", head = "long", nose = "long", hair = "short", beard = "none", brow = "soft", hat = "none", extra = "none" }, colors = {} }) }, nil, f.id)
	local e = { a = a, last = {} }
	M.here[i] = e
	if f.act == "sweep" then task.spawn(sweep, e, f) elseif f.act == "stroll" then task.spawn(stroll, e, f) end
end
local function go(i)
	local e = M.here[i]
	e.going = true
	M.here[i] = nil
	task.spawn(function()
		local out = base + V3(0, 0, 2.5)
		Actor.walk(e.a, { V3(e.a.Position.X * 0.2 + base.X * 0.8, base.Y, e.a.Position.Z), out }, 5)
		if e.a.Parent then e.a:Destroy() end
	end)
end
function M.step()
	local n = #Players.list()
	for i, f in Folk.LIST do
		local e = M.here[i]
		if f.stay or n < Folk.FULL - (if e then 0 else 1) then -- they do not turn on their heel for one more guest
			if not e or not e.a.Parent then come(i) end
		elseif e and not e.busy then go(i) end
	end
	for i, e in M.here do
		local f = Folk.LIST[i]
		if not e.busy and e.a.Parent then
			for _, p in near(e.a.Position, Folk.NEAR) do
				local uid = Players.uid(p)
				local h = mine(uid)
				h[i] = h[i] or {}
				if os.clock() - (e.last[uid] or -99) > Folk.REST and os.clock() - (h.at or -99) > 5 then
					local text, k = Folk.line(i, h[i])
					if text and k then
						h[i][k], e.last[uid], h.at = true, os.clock(), os.clock()
						task.spawn(say, e, f, text, { p })
						break
					end
				end
			end
		end
	end
end
function M.start()
	local m = Maps.marker("LaneDoor", "Area_hall")
	if not m then return warn("[HallFolk] the hall has no marker LaneDoor") end
	base = m.Position - V3(0, 0, 1.5)
	Players.left:Connect(function(p) heard[Players.uid(p)] = nil end)
	task.spawn(argue)
	task.spawn(function()
		while true do
			local ok, e = pcall(M.step)
			if not ok then warn("[HallFolk] " .. tostring(e)) task.wait(10) end
			task.wait(0.6)
		end
	end)
end
return M
