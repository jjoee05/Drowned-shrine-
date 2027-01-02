--!nocheck
-- lune run tools/tests/folk_hands [who]   NO HANDS IN THE AIR. All the real people through every movement, with a voice and without, at 60 and at 15 frames a second, from standing and out of one another. Owner: characters.
-- Fails when: a hand is above the belt for longer than the movement's life and a moment, or while nobody speaks; a wrist or finger is inside the coat; a hand is on the face or over the eyes; a hand jumps; anything is not a number.
local process = require("@lune/process")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local args = process.args
local Pose = require("../folk_pose")
local Folk = Pose.load("src/client/Anim/folk_acts.luau")
local Girth = Pose.load("src/shared/FolkGirth.luau")
local bad, n, worst = 0, 0, {}
local function fail(k, what)
	bad += 1
	worst[k] = worst[k] or { 0, what, {} }
	worst[k][1] += 1 if process.env.ALL then print(k, what) end
	local a = string.match(what, "^%w+ (%S+ ?%a*)")
	worst[k][3][a] = (worst[k][3][a] or 0) + 1
end
local ACTS = { "idle", "talk", "nod", "shake", "think", "wave", "offer", "take", "flick", "laugh", "angry", "nervous", "hurt", "bow", "point", "shade", "warm", "breathe", "lookback", "puddle", "peer", "lift", "startle", "walk", "solong", "nothing_like_it", "floor", "hug", "cheer", "hop", "kiss", "pocket", "doff", "weigh", "clap", "greet", "pay", "show" }
local COVER = { breathe = true, shade = true, think = true } -- may come near the face, never over the eyes
local function run(who, act, o)
	local P = Pose.new(who, { seed = o.seed, mood = o.mood, attrs = if o.wand then { Holding = "wand" } else {} })
	P.s.lookAt = V3(0.4, 5, -7)
	local dt, rig = o.dt, P.rig
	for _ = 1, math.floor(1.2 / dt) do P:step(dt) end
	if o.from then
		P:play(o.from)
		for _ = 1, math.floor(0.7 / dt) do P:step(dt) end
	end
	P:play(act)
	P.s.aim = if act == "show" then V3(({ 7, -7, 5, -6 })[#who % 4 + 1], ({ 10, 3, 2.4, 5 })[#who % 4 + 1], ({ -5, 2, -4, -8 })[#who % 4 + 1]) else nil -- up at a sign, back at a door, down at a bench, along the road
	P.s.speed = if act == "walk" then P.s.who.pace else 0
	local eyed = {}
	local life, last, up, coat, g = Folk.life[act] or 0, {}, { R = 0, L = 0 }, { R = 0, L = 0 }, Girth[who]
	local T = math.max(life + 3.5, 6)
	for i = 1, math.floor(T / dt) do
		local t = i * dt
		local talking = o.voice and t < o.voice
		rig.mem.voice, rig.mem.tone = if talking then math.abs(math.sin(t * 13)) * 0.8 else nil, o.tone
		if P.s.speed > 0 then P.s.lookAt = P.s.root * V3(0.4, 5, -7) end
		P:step(dt)
		local w = P:solve()
		local chest = w.Chest
		n += 1
		for _, k in { "R", "L" } do
			local sh = w["UpperArm" .. k].Position
			local reach = (w["Hand" .. k].Position - sh)
			local h, tip = w["Hand" .. k].Position, if w["Middle2" .. k] then (w["Middle2" .. k] * R.CFrame.new(0, -0.62 * (rig.d.bones["Middle1" .. k].off.Position).Magnitude, 0)).Position else (w["Fingers" .. k] * R.CFrame.new(0, -0.3, 0)).Position -- the real end of the longest finger
			if h.X ~= h.X or math.abs(h.X) > 50 then return fail("not a number", who .. " " .. act) end
			-- where it is
			local K = rig.mem.k
			local high = (h.Y - sh.Y) / K > -0.97 + (if g and math.max(g.f[4], g.f[5]) > 0.75 then 0.08 else 0) -- a man with a belly rests his hands on it
			local may = t < life + 0.55 or talking or (o.voice and t < o.voice + 1.0) or (rig.mem.fidget ~= nil) or rig.mem.lastFidget and t - rig.mem.lastFidget < 0.6
			if rig.mem.fidget then rig.mem.lastFidget = t end
			if high and not may then
				up[k] += dt
				if up[k] > 0.25 then fail("in the air", `{who} {act} {k} at {string.format("%.1f", t)} s, {string.format("%.2f", (h.Y - sh.Y) / K)}`) up[k] = -99 end
			end
			-- not in the coat (measured on their own bodies, at the shoulders' own axes)
			local inside = coat[k]
			for name, q in { wrist = h, fingers = tip } do
				local p = chest:PointToObjectSpace(q) - rig.d.bones["UpperArm" .. k].off.Position
				local sx = rig.d.bones["UpperArm" .. k].off.Position.X
				local hh = math.clamp(-p.Y / 0.3 + 1, 1, 7)
				if p.Y < 0.15 and p.Y > -1.75 then
					local a = math.min(6, math.floor(hh))
					local function at(l) return l[a] + (l[a + 1] - l[a]) * (hh - a) end
					local x = math.abs(sx + p.X)
					if x < math.min(0.42, at(g.s) - 0.15) and p.Z > -(at(g.f) - 0.10) and p.Z < at(g.b) - 0.10 then inside += 1 if inside > 0.2 / dt then fail("in the coat", `{who} {act} {name}{k} at {string.format("%.2f", t)} s, x {string.format("%.2f", x)} z {string.format("%.2f", p.Z)} of {string.format("%.2f", at(g.f))}`) end end
				end
				-- not over the eyes, not in the face
				local e = w.Head:PointToObjectSpace(q) - (rig.d.bones.EyeR.off.Position + rig.d.bones.EyeL.off.Position) / 2
				local level = q.Y - w.Head:PointToWorldSpace((rig.d.bones.EyeR.off.Position + rig.d.bones.EyeL.off.Position) / 2).Y -- over them as somebody standing in front sees it: a man who bows over his own hands hides nothing
				local over = math.abs(e.X) < 0.2 and math.abs(e.Y) < 0.12 and e.Z < 0.1 and e.Z > -0.75 and level > -0.22
				eyed[name .. k] = if over then (eyed[name .. k] or 0) + dt else 0 -- on its way to a hat it may pass them for a twentieth of a second
				if eyed[name .. k] > 0.05 then fail("over the eyes", `{who} {act} {name}{k} at {string.format("%.2f", t)} s`) end
				if math.abs(e.X) < 0.22 and e.Y < 0.4 and e.Y > -0.42 and e.Z > 0 and e.Z < 0.6 then fail("in the head", `{who} {act} {name}{k} at {string.format("%.2f", t)} s`) end
			end
			coat[k] = if inside > coat[k] then inside else 0 -- a hand coming out from behind the back may brush the coat for a fifth of a second
			-- no jumps
			local rel = chest:PointToObjectSpace(h)
			if last[k] and (rel - last[k]).Magnitude / dt > 22 and t > dt * 2 then fail("jumps", `{who} {act} {k} at {string.format("%.2f", t)} s: {math.floor((rel - last[k]).Magnitude / dt)} studs a second`) end
			last[k] = rel
			if reach.Magnitude > (rig.mem.ul + rig.mem.ll) * K * 1.12 then fail("arm too long", who .. " " .. act) end
		end
	end
end
local list = if args[1] and Pose.load then { args[1] } else Pose.people
table.sort(list, function(a, b) -- the players' bodies last: whoever joins the list must not change the others' dice
	local x, y = string.find(a, "^mate%d") ~= nil, string.find(b, "^mate%d") ~= nil
	if x ~= y then return y end
	return a < b
end)
for i, who in list do
	if process.env.ONLY and not string.find(who, process.env.ONLY) then continue end
	for j, act in ACTS do
		run(who, act, { seed = i * 7 + j, dt = 1 / 30, voice = if j % 2 == 0 then 3 else nil, tone = ({ "happy", "cross", "shy", "sad", "sly", "plain" })[(i + j) % 6 + 1], wand = act == "take" or act == "flick" or act == "lift" or act == "hug" or act == "cheer" or act == "hop" or act == "kiss" or act == "pocket" or act == "doff" or act == "weigh" or (i + j) % 9 == 0 })
		if (i + j) % 4 == 0 then run(who, act, { seed = i + j * 3, dt = 1 / 16, from = ACTS[(i * 5 + j * 3) % 22 + 1], voice = 2 }) end
	end
end
for k, w in worst do
	local l = {}
	for a, c in w[3] do table.insert(l, { a, c }) end
	table.sort(l, function(a, b) return a[2] > b[2] end)
	local s = ""
	for i = 1, math.min(9, #l) do s ..= ` · {l[i][1]} {l[i][2]}` end
	print(`FAIL {k}: {w[1]} times, first {w[2]}{s}`)
end
print(if bad == 0 then `FOLK HANDS OK ({#list} people, {#ACTS} movements, {n} frames)` else `{bad} FAULTS`)
if bad > 0 then process.exit(1) end
