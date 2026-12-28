--!nonstrict
-- Small shared things of the last night: how loud the shop is, short films, walking people, finding free floor. Owner: finale.
-- d.voices 0..100 = how loud the shop is. People you shelter raise it, mistakes and silence lower it. A loud shop gives longer openings, longer looks and slower rings.
local Kit = require("./_kit")
local Players = require("../Players")
local Actor, Net = Kit.Actor, Kit.Net
local V3, FLAT = Vector3.new, Kit.FLAT
local H = {}
function H.voices(M, n)
	local d = M.data
	d.voices = math.clamp((d.voices or 40) + n, 0, 100)
	H.bars(M)
end
-- the noise of the shop, and whatever the moment needs beside it (label, value, max, color) or nil
function H.bars(M, extra)
	local d = M.data
	if extra ~= nil then d.bar = extra or nil end
	local l = { { label = "How loud the shop is", value = math.floor(d.voices or 0), max = 100, color = "#d9a648" } }
	if d.bar then table.insert(l, d.bar) end
	local key = l[1].value .. (d.bar and `{d.bar.label}{math.floor(d.bar.value * 2)}` or "") -- bars go to everyone: only when something can be seen to change
	if key == d.barKey then return end
	d.barKey = key
	M:bars(l)
end
function H.film(M, name, o) -- a beat of the cutscene director; the server waits it out
	Net.all("Cutscene", name, o)
	M:wait(o.seconds + 0.2)
end
function H.heal(M, n, up)
	for _, p in M:players() do
		if M:isUp(p) then Players.heal(p, n) elseif up then Players.revive(p) end
	end
end
-- walks somebody through points on the ground; a newer walk of the same person cancels it
local walks = setmetatable({}, { __mode = "k" })
function H.go(M, a, points, speed, after, face)
	local token = {}
	walks[a] = token
	M:spawn(function()
		M:anim(a, "walk")
		for _, at in points do
			while a.Parent and walks[a] == token and M:step(a, at, speed, M:wait(0.06)) > 0.3 do end
		end
		if not a.Parent or walks[a] ~= token then return end
		Actor.move(a, if face then CFrame.new(a.Position) * face.Rotation else a.CFrame, 0)
		M:anim(a, "idle")
		if after then after() end
	end)
end
function H.halt(a) walks[a] = nil end
-- n free places on the floor round `mid`, at least `gap` apart, as far from walls and furniture as the room allows
function H.spots(M, mid, n, gap, radii)
	local y, r, ok = M:ground(mid).Y, {}, {}
	for _, rad in radii or { 9, 6, 12 } do
		local a0 = M:rand(0, 6.28)
		for i = 0, 11 do
			local a = a0 + i / 12 * 2 * math.pi
			local at = mid + V3(math.cos(a), 0, math.sin(a)) * rad
			local clear = true
			for _, o in { V3(0, 0, 0), V3(1.4, 0, 0), V3(-1.4, 0, 0), V3(0, 0, 1.4), V3(0, 0, -1.4) } do if math.abs(M:ground(at + o).Y - y) > 0.8 then clear = false break end end
			if clear then table.insert(ok, V3(at.X, y, at.Z)) end
		end
	end
	for _, at in ok do
		local free = true
		for _, b in r do if (b - at).Magnitude < gap then free = false end end
		if free then table.insert(r, at) end
		if #r >= n then return r end
	end
	while #r < n do -- a very full room: a plain ring
		local a = #r / n * 2 * math.pi
		table.insert(r, V3(mid.X + math.cos(a) * 8, y, mid.Z + math.sin(a) * 8))
	end
	return r
end
-- a person of the story who may already stand in the shop (core keeps them) or is made for tonight
function H.person(M, who, model, cf, attrs)
	for _, a in Actor.folder():GetChildren() do
		if a:GetAttribute("Who") == who and a.Parent then
			Actor.move(a, cf, 0)
			M:anim(a, "idle")
			return a
		end
	end
	attrs.Who = who
	return M:actor(model, cf, attrs, nil, who)
end
function H.facing(from, to) return Kit.face(from, to - from) end
H.FLAT = FLAT
return H
