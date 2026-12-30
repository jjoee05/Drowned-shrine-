--!nocheck
-- lune run tools/folk_queue [seconds] [out.json] [day] : a real day on the real server with robot players; writes down where everybody in the queue is ten times a second, and says how often anybody walks through anybody. Owner: characters.
-- out = { frames = [ { t, { id, who, x, y, z, yaw, anim, since, speed, first } ... } ], till = [x,y,z, lx,lz] } for tools/folk_scene
local process, fs, serde = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
local Mock, Bots = require("./tests/mock"), require("./tests/core_bots")
local S = Mock.new({ seed = tonumber(process.args[4]) or 5, modules = Bots.missions(nil, 0.85), quiet = true })
S.boot()
local team = Bots.team()
for i = 1, 4 do Bots.add(S, team, ({ "Ada", "Ben", "Cy", "Di" })[i], { skill = 0.9 }) end
local M = function(k) return S.require("src/" .. k .. ".luau") end
local D, Customers, Cast = M("server/State").data, M("server/Customers"), M("server/Cast")
local Actor, all = M("shared/Actor"), {}
local spawn0 = Actor.spawn
Actor.spawn = function(...) local a = spawn0(...) table.insert(all, a) return a end
local shop = nil
local t = 0
while not (D.phase == "Day" and D.day >= (tonumber(process.args[3]) or 2)) and t < 6000 do S.run(1) t += 1 end
local ids, n, frames, through, pairsSeen, worst, walkT = {}, 0, {}, 0, {}, 9, 0
local stands, wasAt = {}, {}
for i = 1, (tonumber(process.args[1]) or 150) * 10 do
	S.run(0.1)
	if D.phase ~= "Day" then break end
	local f, l = {}, {}
	for _, a in all do
		if a.Parent and a:GetAttribute("Look") then
			if not ids[a] then n += 1 ids[a] = n end
			local look = a:GetAttribute("Look")
			local who = string.match(tostring(look), '"person":"(%w+)"') or string.match(tostring(look), "person=(%w+)")
			local x, y, z = a.CFrame.X, a.CFrame.Y, a.CFrame.Z
			local v = a.CFrame.LookVector
			local e = { id = ids[a], who = who, look = if who then nil else tostring(look), x = x, y = y, z = z, yaw = math.atan2(-v.X, -v.Z), anim = a:GetAttribute("Anim"), since = S.now and (workspace and 0) or 0, speed = a:GetAttribute("Speed") or 0, wants = a:GetAttribute("Wants"), inst = a }
			if who or string.find(tostring(look), '"outfit"') then table.insert(l, e) end -- wands on the shelf are not people
		end
	end
	for p = 1, #l do for q = p + 1, #l do
		local d = math.sqrt((l[p].x - l[q].x) ^ 2 + (l[p].z - l[q].z) ^ 2)
		if d < 1.7 and math.abs(l[p].x - Cast.spot("Till").X) < 45 then through += 0.1 pairsSeen[l[p].id .. "-" .. l[q].id] = math.min(d, pairsSeen[l[p].id .. "-" .. l[q].id] or 9) worst = math.min(worst, d) end
	end end
	for _, e in l do
		if e.speed < 0.1 and wasAt[e.id] and math.abs(wasAt[e.id][1] - e.x) + math.abs(wasAt[e.id][2] - e.z) < 0.01 then stands[string.format("%.2f,%.2f", e.x, e.z)] = true end
		wasAt[e.id] = { e.x, e.z }
		e.inst = nil
	end
	table.insert(frames, { t = i / 10, people = l })
end
local c, st = 0, 0
for _ in pairsSeen do c += 1 end
for _ in stands do st += 1 end
print(`{#frames / 10} s, {n} people: bodies inside one another for {string.format("%.1f", through)} s, {c} pairs, closest {string.format("%.2f", worst)} studs; {st} different places stood on`)
local till = Cast.spot("Till")
if process.args[2] then fs.writeFile(process.args[2], serde.encode("json", { frames = frames, till = { till.X, till.Y, till.Z, till.LookVector.X, till.LookVector.Z } })) end
print(serde.encode("json", frames[math.min(#frames, 300)] and frames[math.min(#frames, 300)].people or {}):sub(1, 700))
