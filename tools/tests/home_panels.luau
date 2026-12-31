--!nocheck
-- lune run tools/tests/home_panels : the night board, the Candle, the credits and the cutscene director, driven through the real client code in the UI stub: pad, touch and mouse; missing data; late joiners;
-- force-close on a phase change; every Cutscene id the server sends (read out of its source), and the one rule: whatever happens, the camera and the controls come back. Owner: story screens.
local process, fs, R = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local V3, CF = R.Vector3.new, R.CFrame.new
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local function clean(W, m) check(#W.errors == 0, m .. ": " .. table.concat(W.errors, " | ")) end
local DEV = { { "gamepad", 1920, 1080 }, { "touch", 1180, 820 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } }
local two = scenes.players
local function sent(W, name) for i = #W.sent, 1, -1 do if W.sent[i][1] == name then return W.sent[i][2], i end end return nil, 0 end
local function find(W, name) return W.panel() and W.panel().root:FindFirstChild(name, true) end
local function tap(W, b) W.ev(b, "Activated"):Fire() W.step(0.3) end
local function boot(v, state)
	local W = Stub.new({ device = v[1], touch = v[1] == "touch", w = v[2], h = v[3] })
	W.UI = scenes.boot(W, state)
	return W
end
-- ── the night board ─────────────────────────────────────────────────────────────────────────────────────────
for _, v in DEV do
	local m = `board {v[1]} {v[2]}`
	local st = { phase = "Night", players = two, day = 6, stage = 5, jobs = scenes.jobs, votes = {}, timer = 1e6 + 300 }
	local W = boot(v, st)
	W.fire("Open", "Jobs", {})
	W.step(1.5)
	check(W.UI.current == "Jobs", m .. ": did not open")
	clean(W, m)
	for _, j in scenes.jobs do check(find(W, "Job_" .. j.id), `{m}: no note for {j.id}`) end
	check(not sent(W, "ChooseJob"), m .. ": voted by itself")
	tap(W, find(W, "Job_church"))
	if v[1] == "touch" then
		check(not sent(W, "ChooseJob"), m .. ": the first tap must only read")
		tap(W, find(W, "Job_church"))
	end
	check(sent(W, "ChooseJob") == "church", m .. ": pressing a note is not a vote")
	W.fire("State", { votes = { ["1"] = "church", ["2"] = "wood" } }, false)
	W.step(0.3)
	check(find(W, "Job_church"):FindFirstChild("Seal_1", true) and find(W, "Job_wood"):FindFirstChild("Seal_2", true), m .. ": who is going is not shown")
	local _, at = sent(W, "ChooseJob")
	tap(W, find(W, "Job_dragon")) tap(W, find(W, "Job_dragon")) tap(W, find(W, "Go"))
	check(select(2, sent(W, "ChooseJob")) == at, m .. ": a shut road can be voted for")
	tap(W, find(W, "Job_rest")) if v[1] == "touch" then tap(W, find(W, "Go")) end
	check(sent(W, "ChooseJob") == "rest", m .. ": cannot change to bed")
	W.fire("State", { jobs = {} }, false) W.step(0.3)
	clean(W, m .. " emptied")
	W.fire("State", { mission = { id = "rest" } }, false) W.step(0.6)
	check(W.UI.current == nil, m .. ": still up when the job began")
	W.fire("Open", "Jobs", {}) W.step(0.4)
	W.fire("State", { phase = "Dawn" }, false) W.step(0.6)
	check(W.UI.current == nil and W.controls.context == "play" and not W.uiMode, m .. ": a phase change does not close it")
	clean(W, m .. " end")
end
do -- half a state: no votes, no players, jobs without words, a place nobody drew
	local W = boot(DEV[1], { phase = "Night", jobs = { { id = "x" }, { id = "y", kind = "legend", area = "Area_nowhere", danger = 99, unlocked = true }, { id = "oak", kind = "legend", area = "Area_oak" } } })
	W.fire("Open", "Jobs") W.step(1)
	check(W.UI.current == "Jobs", "board: thin data does not open") clean(W, "board, thin data")
	local W2 = boot(DEV[1], { phase = "Night" })
	W2.fire("Open", "Jobs", {}) W2.step(1) clean(W2, "board, no jobs at all")
	W2.press("Back") W2.step(0.5) check(W2.UI.current == nil, "board: B does not close it")
end
-- ── the Candle ─────────────────────────────────────────────────────────────────────────────────────────────
local function texts(W) local l = {} for _, d in W.panel().root:GetDescendants() do if d._c == "TextLabel" then table.insert(l, W.raw(d, "Text")) end end return table.concat(l, "\n") end
for _, v in DEV do
	for _, day in (if v[1] == "gamepad" then { 1, 5, 13, 24, 30, 38, 41, 90 } else { 6 }) do
		local m = `candle {v[1]} {v[2]} day {day}`
		local W = boot(v, { phase = "Dawn", players = two, day = day, stage = 3, chapter = 3 })
		local q = W.require("src/shared/Story/Newspaper").issue(day, 3)
		W.fire("State", { paper = q }, false)
		W.fire("Open", "Newspaper", {}) W.step(1.6)
		check(W.UI.current == "Newspaper", m .. ": did not open") clean(W, m)
		local all = texts(W)
		for _, s in { q.headline, q.lead, q.articles[1].text, q.articles[2].title, q.ad, q.weather, q.hint, q.date } do check(string.find(all, s, 1, true), `{m}: missing "{s}"`) end
		tap(W, find(W, "RingIt")) W.step(1)
		check(W.UI.candle.ringed and #find(W, "Ring"):GetChildren() > 20, m .. ": the ring is not drawn")
		tap(W, find(W, "FoldUp")) W.step(0.4)
		check(W.UI.current == nil, m .. ": does not fold up")
		W.fire("Open", "Newspaper", {}) W.step(1.4)
		check(#find(W, "Ring"):GetChildren() > 20, m .. ": the ring is forgotten")
		tap(W, find(W, "ReadyButton")) check(sent(W, "ReadyUp") == true, m .. ": the bell")
		W.fire("State", { phase = "Night" }, false) W.step(0.5)
		W.fire("State", { phase = "Dawn", day = day + 1, paper = W.require("src/shared/Story/Newspaper").issue(day + 1, 3) }, false) W.step(0.5)
		if W.UI.current == nil then W.fire("Open", "Newspaper", {}) W.step(1.4) end
		check(#find(W, "Ring"):GetChildren() == 0, m .. ": yesterday's ring on today's paper")
		clean(W, m .. " end")
	end
end
for i, paper in { false, {}, { title = "x", date = "4 October", lead = { head = "FIRE", text = "Out now." }, items = { { head = "A", text = "B" } }, hint = "Look at the feet." }, { headline = 4, lead = false, articles = "none", hint = {} } } do
	local W = boot(DEV[1], { phase = "Day", players = {}, paper = paper or nil })
	W.fire("Open", "Newspaper", {}) W.step(1.5)
	check(W.UI.current == "Newspaper", `candle, odd paper {i}: did not open`) clean(W, `candle, odd paper {i}`)
	check((find(W, "RingIt") ~= nil) == (i == 3), `candle, odd paper {i}: a hint out of nowhere, or none where there was one`)
	if i == 3 then check(string.find(texts(W), "Out now.", 1, true) and string.find(texts(W), "Look at the feet.", 1, true), "candle: the server's plain fallback is not read") end
end
-- ── the end ────────────────────────────────────────────────────────────────────────────────────────────────
for _, v in DEV do
	local m = `ending {v[1]} {v[2]}`
	local W = boot(v, { phase = "Ending", players = two, day = 41, stage = 6, flags = {} })
	W.UI.open("Ending", { day = 41, sold = 100, creatures = { dragon = "kind" }, wand = scenes.wands.w4 })
	W.step(20) check(W.panel() and W.panel().lit() < 13 and not find(W, "ReadyButton"), m .. ": over too soon")
	W.step(42)
	check(W.panel().lit() == 13, m .. `: {W.panel().lit()} of 13 names came home`)
	check(find(W, "ReadyButton"), m .. ": no way on after the credits")
	W.press("Back") W.step(0.3) check(W.UI.current == "Ending", m .. ": closed on nothing")
	tap(W, find(W, "ReadyButton")) check(sent(W, "ReadyUp") == true, m .. ": tomorrow")
	W.fire("State", { phase = "Dawn" }, false) W.step(1) check(W.UI.current == nil, m .. ": still there in the morning")
	clean(W, m)
	local W2 = boot(v, { phase = "Ending" }) -- nothing known, and in a hurry
	W2.UI.open("Ending") W2.step(1) W2.press("Back") W2.step(1)
	check(find(W2, "ReadyButton"), m .. ": B does not skip the credits") clean(W2, m .. ", no data")
end
-- ── the director ───────────────────────────────────────────────────────────────────────────────────────────
local Moods = {}
local function director(o)
	o = o or {}
	local W = Stub.new({ device = o.device or "gamepad", w = 1920, h = 1080 })
	local cam = W.mods["src/client/Camera"]
	cam.mode, W.shots, W.mood = "play", 0, "none"
	function cam.cutscene(fn, q)
		W.shots += 1
		local h = { done = false, time = 0 }
		W.shot = { fn = fn, h = h, t = 0 }
		cam.mode = "cutscene"
		h.stop = function() cam.release() end
		return h
	end
	function cam.release() if W.shot then W.shot.h.done = true end W.shot = nil cam.mode = "play" end
	W.services.RunService.Heartbeat:Connect(function(dt)
		local s = W.shot
		if not s then return end
		s.t += dt
		local ok, cf, fov = pcall(s.fn, s.t, dt)
		if not ok then table.insert(W.errors, "camera: " .. tostring(cf)) return cam.release() end
		check(typeof(cf) == "CFrame" and cf.Position.X == cf.Position.X and cf.Position.Magnitude < 500, `film {W.story.busy()}: the camera is nowhere`)
		check(cf.Position.Y > 1.2 and (fov == nil or fov > 25 and fov < 95), `film {W.story.busy()}: camera under the floor or a mad lens ({cf.Position.Y}, {fov})`)
		W.last = cf
	end)
	W.mods["src/client/Atmosphere"] = { set = function(k) W.mood = k end }
	W.mods["src/client/ShopBuild"] = { busy = function() return W.building == true end }
	W.UI = scenes.boot(W, o.state or { phase = "Day", players = two, stage = 3 })
	W.story = W.require("src/client/Story")
	W.story.init()
	return W
end
local function part(W, at) local p = W.inst("Part") p.CFrame = CF(at) return p end
local function free(W, m)
	check(W.story.busy() == nil, m .. ": still running")
	check(W.mods["src/client/Camera"].mode == "play", m .. ": the camera is locked")
	check(W.controls.context ~= "cutscene", m .. ": the controls are locked")
	local g = W.playerGui:FindFirstChild("Story")
	W.step(1.2)
	check(W.raw(g:FindFirstChild("Veil"), "BackgroundTransparency") > 0.99, m .. ": left in the dark")
	check(W.raw(g:FindFirstChild("BarTop"), "Position").Y.Scale < 0.01, m .. ": the bars stay")
	clean(W, m)
end
-- every id in the server's source, with full, empty and nonsense parameters
local ids, PH = {}, { Intro = "Title", Hollow = "Finale", Raid = "Night", Travel = "Night", Ending = "Ending", ShopUpgrade = "Closing", Unseen = "Night", Alone = "Closing", Thirteen = "Dawn" }
for _, f in fs.readDir("src/server") do if string.find(f, "%.luau$") then for id in string.gmatch(fs.readFile("src/server/" .. f), '"Cutscene", "([%w_]+)"') do ids[id] = true end end end
ids.LampsOut = true -- and one it has not thought of yet
local count = 0
for id in ids do
	count += 1
	for i = 1, 4 do
		local m = `{id} #{i}`
		local W = director({ state = { phase = PH[id] or "Day", players = two, stage = 3 } })
		local a = part(W, V3(2.5, 0, 10))
		-- what server/Hooks and server/Game (alone) really send: a film with a camera of its own is told where it is
		local own = if id == "Unseen" then { n = 1, seconds = 9, from = V3(6, 5, 4), to = V3(4, 5, 6), at0 = V3(2.5, 4, 10), at1 = V3(2.5, 4.4, 10) } elseif id == "Alone" then { n = 4, seconds = 4.6, at = a.CFrame, actor = a } else nil
		W.fire("Cutscene", id, if i == 1 and own then own elseif i == 1 then { actor = a, seconds = 6, name = "Sorrel Dankworth", title = "The Falling Oak", to = 2, sold = true, shake = 0.4, text = "One by one." } elseif i == 2 then nil elseif i == 3 then { actor = "gone", seconds = 0 / 0, title = 7, name = {}, at = "there" } else { seconds = 1e9, actor = a })
		W.step(0.5)
		if i == 1 then check(W.story.busy() == id, m .. ": nothing plays") end
		W.step(if i == 4 then 125 else 16)
		if id == "Ending" then check(W.UI.current == "Ending", m .. ": the credits never came") end
		free(W, m)
	end
end
check(count >= 7, "the server's cutscenes were not found in its source")
do -- hold to skip: a tap is not enough, a hold is
	for _, stage in { 1, 2 } do for _, dev in { "gamepad", "touch" } do -- the first evening is on the forest road; an old save opens on the Lane
		local light = if stage == 1 then "Area_road" else "Dawn"
		local W = director({ device = dev, state = { phase = "Title", players = two, title = { host = "1", ready = true }, stage = stage } })
		if stage == 1 then -- the road's way points (world/lib/road)
			local map, l = W.inst("Folder"), W.inst("Folder")
			map.Name, l.Name = "Area_road", "Markers"
			for n, at in { WalkA1 = V3(-72, 0, 40), WalkA2 = V3(-44, 0, 40), WalkA3 = V3(-18, 0, 40), Till = V3(0, 3, 44) } do local m = part(W, at) m.Name, m.Position, m.Parent = n, at, l end
			l.Parent = map
			local find = W.env.workspace.FindFirstChild
			W.env.workspace.FindFirstChild = function(me, n, ...) if n == "Area_road" then return map end return find and find(me, n, ...) end
		end
		W.fire("Cutscene", "Intro", { seconds = 14 }) W.step(1.2)
		check(W.UI.current ~= "Title", "intro: the title is in the way") check(W.mood == light, "intro: the wrong light")
		local b = W.playerGui:FindFirstChild("Story"):FindFirstChild("Skip", true)
		check(W.shown(b), "intro: no way to skip")
		local function hold(on) if dev == "touch" then W.ev(b, if on then "InputBegan" else "InputEnded"):Fire({ UserInputType = R.Enum.UserInputType.Touch }) else W.controls.down.Back = on or nil end end
		hold(true) W.step(0.3) hold(false) W.step(0.6)
		check(W.story.busy() == "Intro", dev .. ": a tap skips the film")
		hold(true) W.step(1) hold(false)
		free(W, dev .. " skip")
		check(W.mood == light, "skipped intro: back to dusk while the server is still waiting")
		W.fire("State", { phase = "Dawn" }, false) W.step(0.2) check(W.mood == nil, "intro: the light is never given back")
	end end
end
do -- a phase that does not belong to it, an actor that vanishes, one film on top of another, a bench under the hands
	local W = director({ state = { phase = "Day", players = two, stage = 3 } })
	local a = part(W, V3(2.5, 0, 10))
	W.fire("Cutscene", "Hushed", { actor = a, seconds = 60, name = "X" }) W.step(0.5) a:Destroy() W.step(0.5)
	W.fire("State", { phase = "Title" }, false) W.step(0.1) free(W, "phase change")
	W.fire("State", { phase = "Night" }, false)
	W.fire("Cutscene", "Raid", { seconds = 3 }) W.step(0.4) W.fire("Cutscene", "Travel", { title = "The Drowned Bell" }) W.step(0.8)
	check(W.story.busy() == "Travel" and W.mods["src/client/Camera"].mode == "play", "one film on another: the first keeps the camera")
	W.fire("Teleported", "Area_church") W.step(0.8) free(W, "arrival")
	W.fire("Cutscene", "Travel", {}) W.step(6) free(W, "never arrived")
	local n0 = W.shots
	W.mods["src/client/Camera"].mode = "lock"
	W.fire("Cutscene", "Raid", { seconds = 3 }) W.step(0.3)
	check(W.shots == n0 and W.story.busy() == nil, "it takes the camera from a close-up")
	W.mods["src/client/Camera"].mode = "play"
	W.building = true W.fire("Cutscene", "ShopUpgrade", { from = 3, to = 4 }) W.step(0.4) check(W.story.busy() == nil, "it fights ShopBuild")
	W.fire("State", { phase = "Day" }, false) W.fire("CraftBegin", { jobId = "j", wood = "ash", core = "none", design = { rune = "none", handle = "cord", length = 10 }, steps = { "carve" } }) W.step(1)
	W.fire("Cutscene", "Hushed", { actor = part(W, V3(0, 0, 9)), seconds = 3 }) W.step(0.3)
	check(W.UI.current == "Bench" and W.story.busy() == nil, "it pulls the bench away") clean(W, "interruptions")
end
do -- the end: not while people talk, not twice, and also for somebody who comes in late
	local W = director({ state = { phase = "Finale", players = two, stage = 6 } })
	W.fire("State", { phase = "Ending" }, false) W.step(20)
	check(W.UI.current == nil, "the credits run over the last scene")
	W.fire("Cutscene", "Ending", { seconds = 75, day = 9 }) W.step(5) check(W.story.busy() == "Ending", "no last film")
	W.step(10) check(W.UI.current == "Ending", "no credits after the film")
	W.fire("State", { phase = "Dawn" }, false) W.step(1) check(W.UI.current == nil, "credits in the morning") W.step(170) check(W.UI.current == nil, "the credits came back")
	local L = director({ state = { phase = "Day" } })
	L.fire("State", { phase = "Ending", day = 9 }, true) L.step(3.5) check(L.UI.current == "Ending", "a late joiner sees nothing of the end")
	clean(W, "ending order") clean(L, "late joiner")
end
do -- a loaded shop opens the notebook at what we know, once; a new one does not
	local L = director({ state = { phase = "Title" } })
	L.fire("State", { phase = "Dawn", day = 12, chapter = 3, flags = { seen_wand_back = true, seen_hollow_first = true, seven = { oak = true }, missions = { oak = { n = 1 } } } }, true) L.step(8)
	check(L.UI.current == "Journal", "a loaded shop is not told what happened so far")
	if L.UI.current == "Journal" then L.UI.close("Journal") end
	L.fire("State", { phase = "Day" }, false) L.step(8) check(L.UI.current ~= "Journal", "so far comes twice")
	local N = director({ state = { phase = "Title" } })
	N.fire("State", { phase = "Dawn", day = 1, chapter = 1, flags = {} }, true) N.step(8) check(N.UI.current ~= "Journal", "a new shop is told about a past it has not got")
end
print(if bad == 0 then `home_panels: all good ({n} checks)` else `{bad} of {n} failed`)
process.exit(if bad == 0 then 0 else 1)
