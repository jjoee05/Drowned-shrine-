--!nocheck
-- tools/night_film.sh night_finale_film <seed> <friend>@<sec after it comes>...   the last night from my own eyes: wood troll serpent dragon unicorn phoenix (the people are not drawn: only the friends)
local process, R = require("@lune/process"), require("@lune/roblox")
local Mock, F, Bot = require("./tests/missions_mock"), require("./night_film"), require("./tests/night_finale_bot")
local V3, CF = R.Vector3.new, R.CFrame.new
local a, want = process.args, {}
for i = 2, #a do local n, s = string.match(a[i], "^(%a+)@([%d%.]+)$") want[i - 1] = { spec = a[i], k = i - 1, who = n, s = tonumber(s) } end
local W = Mock.world({ map = "Shop6", noRays = true, players = 1, seed = tonumber(a[1]) or 52, flags = {}, day = 40, chapter = 6, thinkTime = 1 })
W.flags = { allies = Bot.every(process.env.HOW or "kind"), dragonHunt = { last = "cinder" } }
W.opts.flags = W.flags
local film = F.start(W, "Shop6", "Shop6")
film.sheet, film.roll = "assets/images/night_clouds.png", true
Bot.setup({ players = 1 })(W)
local p = W.players[1]
local cl = W.client(p)
local Rig = cl.load("src/shared/Rig.luau")
local NAME = { wood = "wood", troll = "grumbold", serpent = "serpent", dragon = "dragon", unicorn = "unicorn", phoenix = "phoenix" }
local MODEL = { grumbold = "troll", serpent = "serpent", dragon = "dragon", unicorn = "unicorn", phoenix = "phoenix" }
for _, m in MODEL do F.beast(Rig, m, {}) cl.load("src/client/Anim/" .. m .. ".luau") end
cl.load("src/client/Anim/walking_tree.luau")
local seen = {}
local function find(n) for _, x in W.map.Parent:GetDescendants() do if x.Name == n and x.ClassName ~= "Model" and x.CFrame and x:GetAttribute("Model") then return x end end end
table.insert(film.extra, function(put, lights, eye)
	for id in NAME do
		local x = find(NAME[id])
		if x then
			local m = MODEL[x.Name]
			local rig = if m then F.beast(Rig, m, { scale = 1 }) else Rig.new("night_tree", {}, nil, nil)
			local Anim = cl.load("src/client/Anim/" .. (m or "walking_tree") .. ".luau")
			for n = 1, 40 do local ok, err = pcall(Anim, rig, { anim = x:GetAttribute("Anim"), animT = n * 0.05, speed = 0, seed = 1, tells = {}, lookAt = x:GetAttribute("LookAt"), aim = x:GetAttribute("Aim"), root = x.CFrame, attr = function(k) return x:GetAttribute(k) end }, W.t + n * 0.05, 0.05) if not ok and n == 1 then print("ANIM", id, err) end end
			rig:apply(x.CFrame)
			if m then table.insert(film.now, { rig = rig }) else for _, q in rig.items do put(q.part, "night_tree") end end
		end
	end
end)
-- also: roots@<sec after they start> candle@<sec> silence@<sec after a ring sets out> warn@<0..1: the enemies' three ground warnings, laid out in front of you>
local cueAt = {}
table.insert(W.listeners, function(_, n, k, x) if n == "MissionCue" then
	if k == "fin_roots" and x.on then cueAt.roots = { W.t, x } elseif k == "fin_candle" and x.mark and not cueAt.candle then cueAt.candle = { W.t, x } elseif k == "fin_ring" and x.t0 then cueAt.silence = { W.t, x } end
end end)
W.task.spawn(function()
	local shown
	while true do
		W.task.wait(0.03)
		for _, w in want do
			local c = cueAt[w.who]
			local eye = W.root(p).Position + V3(0, 1.6, 0)
			if w.who == "warn" and not w.done and cueAt.roots then
				local Draw = cl.load("src/client/Missions/_draw.luau")
				local door, into = cueAt.roots[2].door, cueAt.roots[2].inwards
				local side = V3(-into.Z, 0, into.X)
				local mid = V3(29, door.Y, 33)
				local l = { Draw.warn("ring", { at = mid - side * 6, r = 3.4 }), Draw.warn("cone", { at = mid + side * 1, r = 7, dir = into, cos = 0.8 }), Draw.warn("line", { at = mid + side * 7, len = 9, width = 3, dir = into }) }
				for _, h in l do h.set(w.s) end
				w.done = true
				film.still(w.k, w.spec, R.CFrame.lookAt(mid - into * 11 + V3(0, 4.6, 0), mid), 84)
				for _, h in l do h.stop(0) end
			elseif c and not w.done and W.t - c[1] >= w.s then
				w.done = true
				if w.who == "roots" then film.still(w.k, w.spec, R.CFrame.lookAt(c[2].door + c[2].inwards * 9 + V3(0, 5, 0), c[2].door + V3(0, 4, 0)), 84)
				elseif w.who == "candle" then local at = c[2].a.Position + c[2].a.CFrame.LookVector * 1.6 + V3(0, 3.9, 0) film.still(w.k, w.spec, R.CFrame.lookAt(at + c[2].a.CFrame.RightVector * 2.6 + c[2].a.CFrame.LookVector * 1.4, at), 60)
				else film.still(w.k, w.spec, R.CFrame.lookAt(eye, c[2].from + V3(0, 2, 0)), 84) end
			end
		end
	end
end)
W.task.spawn(function()
	while true do
		W.task.wait(0.1)
		for _, x in (process.env.DBG and W.map.Parent:GetDescendants() or {}) do local m = x.CFrame and x.GetAttribute and x:GetAttribute("Model") if m and m ~= "customer" and m ~= "hollow" and not seen[x] then seen[x] = true print("SEE", W.t, x.Name, m, x.Position) end end
		for _, w in want do
			local x = not w.done and NAME[w.who] and find(NAME[w.who])
			if x then
				seen[w.who] = seen[w.who] or W.t
				if W.t - seen[w.who] >= w.s then
					w.done = true
					local eye = W.root(p).Position + V3(0, 1.6, 0)
					local cam, fov = R.CFrame.lookAt(eye, x.Position + V3(0, ({ wood = 9, troll = 9, dragon = 20, serpent = 4, unicorn = 5, phoenix = 2 })[w.who], 0)), 84
					if process.env.BEAT then local at = x.Position + V3(0, if w.who == "troll" then 14 else 13.5, 0) cam, fov = R.CFrame.lookAt(at + x.CFrame.LookVector * 7 + V3(0, 0.7, 0), at), 62 end
					film.still(w.k, w.spec, cam, fov)
					print("AT", w.who, eye, x.Position)
				end
			end
		end
	end
end)
local r = W.mission("finale", 14)
film.write()
 print("END", r and r.why, W.t)
for i, x in W.warnings do print("WARN", string.sub(x, 1, 300)) if i > 3 then break end end
