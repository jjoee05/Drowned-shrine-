--!nocheck
-- lune run tools/tests/hall_case : the Wand Wall. The real server (server/WallCases), the wand in the glass (client/HallCase), the page (UI/Case), the numbers (Shared/GuildMark).
-- Also writes build/film/case.json for node tools/case_view.mjs
local process, fs, serde, luau, R = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local Mock, Stub, scenes = require("./mock"), require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
-- ── the numbers ──
local w = Mock.new({ seed = 5, quiet = true })
w.boot() w.run(3)
local Mark = w.require("src/shared/GuildMark.luau")
ok(Mark.of({ maker = "Jimponio", no = 14 }) == "No. 14 by Jimponio" and Mark.of({ maker = "Jo" }) == "by Jo" and Mark.of({}) == "maker unknown" and Mark.of(nil) == "maker unknown", "the words")
local f = {}
ok(Mark.next(f, "Jo", { a = { maker = "Jo" }, b = { maker = "Ann" } }) == 2 and Mark.next(f, "Jo") == 3 and Mark.next(f, "Ann") == 1, "each maker counts for himself, old wands are counted in")
-- ── its story ──
local x = { maker = "Jo", no = 3, day = 5 }
ok(#Mark.story(x) == 2 and Mark.story(x)[1][1] == "Made by Jo" and Mark.story(x)[2][1] == "Never left the shop it was made in", "a wand that stayed at home")
Mark.pass(x, "Jo", "Ann", 1.7989e9) ok(#x.owned == 2 and #Mark.story(x) == 2 and string.find(Mark.story(x)[2][1], "Now with Ann") and string.find(Mark.story(x)[2][2], "2027"), "given on once")
for i = 1, 30 do Mark.pass(x, "A" .. i, "B" .. i, 1.7989e9 + i * 86400) end
ok(#x.owned == Mark.KEEP and x.owned[1].n == "Jo" and x.owned[Mark.KEEP].n == "B30" and x.passed == 31, "it never grows for ever, the first and the last ones stay") ok(#Mark.story(x) <= 12, "and the card has room")
ok(Mark.story({ maker = "Jo", marks = {} })[2][1] == "Made without a slip" and Mark.story({ maker = "Jo", marks = { { text = "A slip of the knife" } } })[2][1] == "A slip of the knife", "the slips are told")
ok(#Mark.story({}) == 2 and #Mark.story({ maker = "?", won = 1 }) == 3, "an old wand nobody knows")
-- ── the server ──
local Net, Players, Cases = w.require("src/shared/Net.luau"), w.require("src/server/Players.luau"), w.require("src/server/WallCases.luau")
local p, q = w.join("Jo", 1), w.join("Marlow", 2)
w.run(4)
local P, Q = Players.uid(p), Players.uid(q)
local function wand(id, g, by) return { id = id, name = "The " .. id, wood = "oak", core = "feather", pattern = "fern", grade = g, maker = by or "Jo", no = 3, tier = "Fine" } end
local bags = { [P] = { wands = { a = wand("a", 40), b = wand("b", 71), c = wand("c", 71) } }, [Q] = { wands = {} } }
local wall, opened, walls, act = nil, {}, 0, nil
local all, fire, on = Net.all, Net.fire, Net.on
Net.all = function(name, a, d, ...) if name == "Case" then wall = d walls += 1 end return all(name, a, d, ...) end
Net.fire = function(pl, name, a, d, ...) if name == "Case" then opened[Players.uid(pl)] = d end return fire(pl, name, a, d, ...) end
Net.on = function(name, fn) if name == "Case" then act = fn end return on(name, fn) end
Cases.saveOf = function(uid) return bags[uid] end
Cases.keep = function(uid, id) bags[uid].case = id end
Cases.init()
local function part(nm) local i = w.env.Instance.new("Part") i.Name = nm i.Parent = w.env.workspace return i end
local glass, best = {}, {}
for i = 1, 2 do glass[i] = part("Case" .. i) end
for i = 1, 3 do best[i] = part("Best" .. i) end
Cases.place(glass, best)
ok(Cases.take(p) == 1 and Cases.take(p) == 1 and Cases.take(q) == 2, "a case each, and only one")
ok(wall["1"].wand.id == "b" and wall["2"].wand == nil and wall["101"].wand.id == "b" and wall["102"] == nil, "nobody has chosen: his best hangs there; one wand, one plinth")
local k = walls Cases.refresh() ok(walls == k, "nothing new: nothing sent")
local now = 0
local function put(pl, id) w.run(0.5) act(pl, "put", id) end
put(p, "a") ok(wall["1"].wand.id == "a", "chosen")
put(p, "zz") put(p, 7) put(p, nil) put(p, string.rep("x", 90)) put(q, "a") ok(wall["1"].wand.id == "a" and wall["2"].wand == nil, "not his wand: nothing")
bags[P].wands.a = nil Cases.refresh() ok(wall["1"].wand.id == "b", "traded away: it leaves the glass")
bags[Q].wands.z = wand("z", 90, "Marlow") Cases.refresh() ok(wall["101"].wand.id == "z" and wall["101"].name == "Marlow" and wall["102"].wand.id == "b", "the best in the hall")
Cases.drop(p) ok(wall["1"] == nil and wall["102"] == nil, "he has gone home, his wand too")
ok(Cases.take(p) == 1, "and comes back")
-- ── on the screen: the real Rig, the real wands ──
local cache = {}
local parts, cam = {}, { CFrame = R.CFrame.new(0, 5, -20), ViewportSize = R.Vector2.new(1920, 1080) }
local moved, got, heard, locked, released, step = 0, nil, nil, nil, 0, nil
local env = {}
local function load(path)
	if path == "src/client/UI" then return { open = function(_, d) got = { case = function(e) got.e = e end, d = d } return got end, panel = function() return got end } end
	if path == "src/client/Camera" then return { setUIMode = function() end, lock = function(cf, _, fov) locked = { cf = cf, fov = fov } end, release = function() released += 1 end } end
	if path == "src/shared/Net" then return { on = function(_, fn) heard = fn end } end
	if path == "src/shared/ForgeMark" then return { look = function() end } end
	if cache[path] == nil then
		local file = if fs.isFile(path .. ".luau") then path .. ".luau" else path .. "/init.luau"
		local e = {}
		for k3, v3 in env do e[k3] = v3 end
		e.require = function(s) return load(if type(s) == "table" then s._m else ("src/shared/" .. string.gsub(s, "^%./", ""))) end
		if path == "src/client/HallCase" then local function thing() return setmetatable({ FindFirstChild = function() return nil end }, { __index = function(t, k4) if k4 == "L1" or k4 == "L2" then t[k4] = {} return t[k4] end return nil end }) end e.Instance = { new = thing } end -- its folder and its lamp are only noted
		setmetatable(e, { __index = getfenv() })
		cache[path] = luau.load(fs.readFile(file), { debugName = path, environment = e })()
	end
	return cache[path]
end
local function ref(path) return setmetatable({ _m = path }, { __index = function(t, k2)
	if k2 == "WaitForChild" or k2 == "FindFirstChild" then return function(_, c) if c == "Meshes" then return nil end return ref(if c == "Shared" then "src/shared" else path .. "/" .. c) end end
	if k2 == "Parent" then return ref((string.gsub(path, "/[^/]+$", ""))) end
	return ref(path .. "/" .. k2)
end }) end
for _, c in { "CFrame", "Vector3", "Vector2", "Color3", "Enum", "Instance", "UDim2", "UDim", "Font", "NumberRange", "ColorSequence" } do env[c] = R[c] end
env.script = ref("src/client/HallCase")
env.game = { GetService = function(_, s)
	if s == "ReplicatedStorage" then return ref("src") end
	if s == "RunService" then return { RenderStepped = { Connect = function(_, fn) step = fn end } } end
	return { GetTagged = function(_, t) return parts[t] or {} end }
end }
local looks
env.workspace = setmetatable({ CurrentCamera = cam, BulkMoveTo = function(_, ps, cs) moved += 1 for i, x in ps do x.CFrame = cs[i] end end }, { __newindex = function() end })
env.Instance = { new = function(c) local i = R.Instance.new(c) return if c == "Folder" then setmetatable({}, { __newindex = function() end }) else i end }
env.task = { spawn = function(fn) looks = coroutine.create(fn) local g, er = coroutine.resume(looks) if not g then error(er) end end, wait = function() coroutine.yield() end }
env.os = { clock = function() return now end }
env.warn = function(m) bad += 1 print("FAIL warn: " .. m) end
env.pcall = pcall
local H = load("src/client/HallCase")
local realHang = R.Instance.new("Model")
H.start()
local Items = load("src/shared/Items")
local marks = {}
for i = 1, 18 do
	local m = R.Instance.new("Part")
	m.CFrame = R.CFrame.new(i * 5, 6, 0)
	m:SetAttribute("Case", i)
	marks[i] = m
end
parts.WandCase = marks
local plates = {} -- the plates are parts of the hall
parts.CasePlate = plates
-- folders are stand-ins here, so rigs are kept in the air
local Rig = load("src/shared/Rig")
local newRig = Rig.new
Rig.new = function(a, b, _, c) return newRig(a, b, nil, c) end
local list = {}
for i, pt in Items.patterns do if i <= 18 then list[tostring(i)] = { uid = tostring(i), name = "Maker " .. i, wand = { id = "w" .. i, name = "Wand " .. i, wood = "yew", core = "feather", pattern = pt.id, grade = 50 + i, maker = "Jo", no = i } } end end
cam.CFrame = R.CFrame.new(45, 6, -20)
heard("wall", list)
for _ = 1, 30 do local g, er = coroutine.resume(looks) if not g then print(er) end now += 0.25 step(0.25) end
for i in list do ok(H._hung()[i], "hangs: " .. i) end
local V = R.Vector3
local out = {}
for i, e in list do
	local m = marks[tonumber(i)]
	cam.CFrame = m.CFrame * R.CFrame.new(0, 0, -6)
	got, locked = nil, nil
	heard("open", { i = tonumber(i), mine = false })
	ok(got and locked, `case {i}: opens`)
	for _, size in { { 1920, 1080 }, { 844, 390 }, { 1180, 820 } } do
		cam.ViewportSize = R.Vector2.new(size[1], size[2])
		heard("open", { i = tonumber(i), mine = false })
		for _ = 1, 40 do step(1 / 30) end
		local lo, hi, near = V.new(9, 9, 9), V.new(-9, -9, -9), 99
		local tipY, gripY
		for t = 0, 15, 1.5 do
			step(if t == 0 then 0 else 1.5)
			for _, part2 in (function() local r = {} for _, h in { H } do for _, x in h._hung()[i].rig.items do table.insert(r, x.part) end end return r end)() do
				for cx = -1, 1, 2 do for cy = -1, 1, 2 do for cz = -1, 1, 2 do
					local c = locked.cf:PointToObjectSpace(part2.CFrame * V.new(part2.Size.X * cx / 2, part2.Size.Y * cy / 2, part2.Size.Z * cz / 2))
					local tan = math.tan(math.rad(locked.fov / 2))
					local sx, sy = c.X / (-c.Z * tan * size[1] / size[2]), c.Y / (-c.Z * tan)
					lo, hi, near = lo:Min(V.new(sx, sy, 0)), hi:Max(V.new(sx, sy, 0)), math.min(near, -c.Z)
				end end end
			end
			local rig = H._hung()[i].rig
			tipY, gripY = rig:boneCF("Tip").Position.Y, rig:boneCF("Root").Position.Y
			ok(tipY > gripY, `case {i}: the tip is up`)
		end
		-- the page begins at about 61 in a hundred: 0.22 on a scale from -1 to 1
		ok(lo.X > -1 and hi.X < 0.24 and lo.Y > -1 and hi.Y < 1 and near > 1, string.format("case %s on %d: whole and left of the page (%.2f..%.2f, %.2f..%.2f)", i, size[1], lo.X, hi.X, lo.Y, hi.Y))
		ok(hi.Y - lo.Y > 0.75, string.format("case %s on %d: large enough (%.2f)", i, size[1], hi.Y - lo.Y))
	end
	if i == "7" or i == "11" then
		cam.ViewportSize = if i == "7" then R.Vector2.new(1920, 1080) else R.Vector2.new(844, 390)
		heard("open", { i = tonumber(i), mine = false })
		local h = H._hung()[i]
		table.insert(out, { model = h.rig.name, scale = h.rig.scale, pose = { H.pose(h.mark.CFrame, h):GetComponents() }, cam = { locked.cf:GetComponents() }, fov = locked.fov, w = cam.ViewportSize.X, h = cam.ViewportSize.Y, mark = { h.mark.CFrame:GetComponents() } })
		-- and as it lies there
		local lie = table.clone(h)
		lie.up, lie.turn = 0, 0
		out[#out].stand = { (m.CFrame * R.CFrame.new(0, 1.9, -3.9) * R.CFrame.Angles(0, math.pi, 0) * R.CFrame.Angles(math.rad(-33), 0, 0)):GetComponents() } -- the eyes of somebody at View
		out[#out].lie = { H.pose(h.mark.CFrame, lie):GetComponents() }
	end
	H.left()
	for _ = 1, 60 do step(1 / 30) end
	-- back on the velvet, inside the glass: 4.5 wide, and from the mark down 1.05, up 0.45, to the front 0.95, back 0.75
	local a, b = V.new(9, 9, 9), V.new(-9, -9, -9)
	for _, x in H._hung()[i].rig.items do for cx = -1, 1, 2 do for cy = -1, 1, 2 do for cz = -1, 1, 2 do
		local c = m.CFrame:PointToObjectSpace(x.part.CFrame * V.new(x.part.Size.X * cx / 2, x.part.Size.Y * cy / 2, x.part.Size.Z * cz / 2))
		a, b = a:Min(c), b:Max(c)
	end end end end
	ok(b.X < 2.26 and a.X > -2.26 and a.Y > -1.1 and b.Y < 0.45 and a.Z > -0.95 and b.Z < 0.75, string.format("case %s: lies inside the glass (%.2f..%.2f, %.2f..%.2f, %.2f..%.2f)", i, a.X, b.X, a.Y, b.Y, a.Z, b.Z))
end
ok(released == 18, "every time he gets his eyes back: " .. released)
fs.writeDir("build/film")
fs.writeFile("build/film/case.json", serde.encode("json", out))
-- far away nothing moves, and then nothing is there
cam.CFrame = R.CFrame.new(45, 6, -70) coroutine.resume(looks) moved = 0 step(0.03) ok(moved == 0, "wands at rest cost nothing")
cam.CFrame = R.CFrame.new(45, 6, -900) coroutine.resume(looks) ok(next(H._hung()) == nil, "beyond the hall: none")
cam.CFrame = R.CFrame.new(45, 6, -20) for _ = 1, 20 do coroutine.resume(looks) end
heard("open", { i = 3, mine = true }) list["3"] = nil heard("wall", list) ok(got.e == nil, "his case is gone: the page hears it")
-- ── the page ──
for _, d in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } } do
	for _, s in { "case", "casemine", "casebest", "caseempty" } do
		local W = Stub.new({ device = d[1], touch = d[1] == "touch", w = d[2], h = d[3] })
		scenes.list[s](W)
		local m = `{s} {d[1]}`
		ok(W.UI.current == "Case" and #W.errors == 0, m .. ": " .. table.concat(W.errors, " | "))
		if W.UI.current == "Case" then
			local function find(nm) return W.panel().root:FindFirstChild(nm, true) end
			if s == "case" then ok(find("Maker") and W.raw(find("Maker"), "Text") == "No. 14 by Jimponio, Journeyman", m .. ": number and maker") ok(find("Own") == nil, m .. ": a stranger's wands stay his") end
			if s == "casemine" then
				W.ev(find("Own_w2"), "Activated"):Fire() W.step(0.2)
				local last = W.sent[#W.sent] ok(last and last[1] == "Case" and last[2] == "put" and last[3] == "w2", m .. ": another one")
				local c = #W.sent W.ev(find("Own_w1"), "Activated"):Fire() W.step(0.2) ok(#W.sent == c, m .. ": the one that hangs there already")
				W.panel().case({ uid = "1", name = "Jimponio", wand = { id = "w2", name = "Zip", wood = "oak", core = "none", grade = 12, tier = "Dud" } }) W.step(0.2)
				ok(W.raw(find("WandName"), "Text") == "Zip", m .. ": the page follows the glass")
			end
			W.press("Back") W.step(0.6) ok(W.UI.current == nil, m .. ": back closes it")
		end
	end
end
print(if bad == 0 then `hall_case: all good, {n} checks` else `hall_case: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
