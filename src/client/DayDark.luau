--!nonstrict
-- THE ROAD GOES DARK FROM THE FAR END. Owner: day. Constable Brack, the first morning in town: "If the road goes dark, one lamp at a time, that's not weather." It is this: the man who was sold the forged wand walks off,
-- and every street lamp he passes goes out behind him. They stay out until the Constable has come and has them lit again, one after the other. flags.forged = "sold" .. flags.forgedLit
-- The lamps belong to client/LaneLight and client/Flames; both keep their lists open (._), and here only what they count from is changed, and put back.
local RunService = game:GetService("RunService")
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local Dark = { REACH = 10, DIES = 1.1, SIDE = 1 } -- SIDE: he leaves towards +X (server/Customers sends him there)
local posts, street, wait_ = {}, nil, 0
local function sound(at, name, vol, pitch) local a = Theme.audio() if a and a.play then pcall(a.play, name, at, { vol = vol, pitch = pitch }) end end
local function mod(n) local ok, m = pcall(require, script.Parent[n]) return if ok and type(m) == "table" then m._ else nil end
-- k: 1 = as it was, 0 = out. Everything of this one post that shines
local function set(q, k)
	if q.k == k then return end
	q.k = k
	for _, x in q.lamps do
		x[1].base = x[2] * k
		if x[1].l.Parent then x[1].l.Brightness = x[2] * k end
	end
	for _, x in q.flames do
		local e = x.e
		e.coreBright = x.core * k
		e.base = x.base:Lerp(Color3.fromRGB(26, 20, 16), 1 - k)
		if e.part.Parent then e.part.Color = e.base end
		if x.glow and x.glow.Parent then
			e.glow = if k > 0.02 then x.glow else nil -- let go of, so that nobody lights the glass again
			if k <= 0.02 then x.glow.Transparency = 1 end
		end
		if e.halo then e.halo.b.Width0, e.halo.b.Width1 = x.wide * k, x.wide * k end
	end
	for _, x in q.beams do x[1].Width0, x[1].Width1 = x[2] * k, x[3] * k end
	for _, l in q.wide do l.Enabled = k > 0.02 end
end
local function find(map)
	local L, F = mod("LaneLight"), mod("Flames")
	if not L then return end
	local folder, lamps, cones = L.parts()
	if not folder or #lamps == 0 then return end
	posts, street = {}, map
	for _, a in lamps do
		if not a.post or a.at.X * Dark.SIDE < 0 then continue end
		local q = { at = a.at, lamps = { { a, a.base } }, flames = {}, beams = {}, wide = {}, k = 1 }
		for _, e in F and F.all or {} do if (e.at - q.at).Magnitude < 2 then table.insert(q.flames, { e = e, core = e.coreBright, base = e.base, glow = e.glow, wide = e.halo and e.halo.b.Width0 or 0 }) end end
		for _, e in cones or {} do if (e.at - q.at).Magnitude < 1 then table.insert(q.beams, { e.b, e.b.Width0, e.b.Width1 }) end end
		for _, p in folder:GetChildren() do if p.Name == "PostWide" and (p.Position - q.at).Magnitude < 1 then table.insert(q.wide, p:FindFirstChildWhichIsA("PointLight")) end end
		table.insert(posts, q)
	end
	table.sort(posts, function(a, b) return math.abs(a.at.X) < math.abs(b.at.X) end)
end
local function walker() -- he, while he is still on the road
	local f = workspace:FindFirstChild("Actors")
	for _, a in f and f:GetChildren() or {} do if a:GetAttribute("Douses") then return a end end
	return nil
end
function Dark.step(dt)
	wait_ -= dt
	local d = ClientState.data
	local flags = d.flags or {}
	local want = flags.forged == "sold" and flags.forgedLit ~= true and d.stage == 2
	if wait_ <= 0 then
		wait_ = 0.25
		local map = workspace:FindFirstChild("Street")
		if map ~= street then posts, street = {}, nil end
		if map and want and #posts == 0 then find(map) end
		if #posts == 0 then return end
		local him = want and walker()
		for i, q in posts do
			if want and not q.out and (not him or math.abs(him.Position.X - q.at.X) < Dark.REACH or him.Position.X * Dark.SIDE > q.at.X * Dark.SIDE) then
				q.out, q.t = true, if him then 0 else 99 -- somebody who joins later finds them dark
				if him then sound(q.at, "wisp", 0.5, 0.55) end
			elseif not want and q.out and not q.back then
				q.back = 0.6 + (i - 1) * 0.9
			end
		end
	end
	for _, q in posts do
		if q.back then
			q.back -= dt
			if q.back <= 0 then
				q.back, q.out, q.t = nil, nil, nil
				set(q, 1)
				sound(q.at, "match_light", 0.6)
			end
		elseif q.out and q.k > 0 then
			q.t += dt
			local x = q.t / Dark.DIES -- it ducks, comes up once more, and is gone
			set(q, if x >= 1 then 0 else math.clamp((1 - x) * (0.55 + 0.45 * math.cos(x * 9)), 0.03, 1))
		end
	end
end
function Dark.count(): (number, number) local n = 0 for _, q in posts do if q.k <= 0.02 then n += 1 end end return n, #posts end
function Dark.start()
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(Dark.step, dt)
		if not ok then warn("[DayDark] " .. tostring(e)) wait_ = 5 end
	end)
end
return Dark
