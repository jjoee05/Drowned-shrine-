--!nocheck
-- lune run tools/tests/away_craftwalk : the real Bench panel over the real long bench: a bot plays all four games, client/CraftStage and Shared/CraftWalk move the real hands, wand and tools of world/Workroom. Owner: next chat.
-- Checks: all four games end and hand in the sims' own scores; time never runs back and reaches the end of every station; the eye walks between them; nothing jumps, nothing is NaN; everything is put back; without the room the old pictures take over.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local Bots = require("./play_bots")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local map = require("../../world/" .. (require("@lune/process").env.PLACE or "Workroom"))(require("../../world/lib/Kit"))
local bin = R.Instance.new("Folder")
local text = {} -- read before anything runs: reading a file lets go of the thread, and the panel must open in one breath
for _, n in { "Rig", "gen/Models", "PeopleRigs", "CraftWalk", "WorkPlace", "CraftPlay", "CraftTasks", "CraftCarve", "Luck", "WandOutline", "HandPose", "HandBones", "WandHandling", "Items", "ForgeMark", "ForgeShow", "ForgeGrip", "ForgeHeat" } do text[n] = fs.readFile("src/shared/" .. n .. ".luau") end
local function run(o)
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = o.device or "gamepad" })
	local moved, step, soft, cam, locked = 0, nil, {}, nil, 0
	local cache = {}
	local env
	local function shared(n)
		if not cache[n] then cache[n] = luau.load(text[n] or fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = env })() end
		return cache[n]
	end
	local function lookUp(_, n) return { __name = n } end
	local Shared = setmetatable({}, { __index = function(_, n) return { __name = n } end })
	local conns = {}
	local RunS = { RenderStepped = { Connect = function(_, f) conns[f] = true return { Disconnect = function() conns[f] = nil end } end }, BindToRenderStep = function(_, _, _, f) conns.step = f conns[f] = true end, UnbindFromRenderStep = function() if conns.step then conns[conns.step] = nil conns.step = nil end end }
	local ws = { FindFirstChild = function(_, n) return if n == (require("@lune/process").env.PLACE or "Workroom") and not o.none then map else nil end, BulkMoveTo = function(_, ps, cfs)
		moved += #ps
		for i, q in ps do
			local c = cfs[i]
			if c.X ~= c.X or c.LookVector.X ~= c.LookVector.X then error("NaN CFrame on " .. q.Name) end
			if (c.Position - map.Markers.Origin.CFrame.Position).Magnitude > 1200 then error("lost in space: " .. q.Name) end
		end
	end }
	-- what a real client's instances have and the file kind have not: the client's own see-through, emit
	local function wrap(i, c)
		local extra = {}
		return setmetatable({}, { __index = function(_, k)
			if k == "Emit" then return function() end end
			if extra[k] ~= nil then return extra[k] end
			if k == "Destroy" then return function() i:Destroy() extra.dead = true end end
			local v = i[k]
			return if type(v) == "function" then function(_, ...) return v(i, ...) end else v
		end, __newindex = function(_, k, v)
			if k == "LocalTransparencyModifier" then extra[k] = v return end
			if k == "Parent" then i.Parent = if v == ws then bin elseif v == nil then nil else soft[v] or v return end
			i[k] = v
		end }), i
	end
	env = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, Color3 = R.Color3, Enum = R.Enum, NumberRange = R.NumberRange, NumberSequence = R.NumberSequence, NumberSequenceKeypoint = R.NumberSequenceKeypoint, ColorSequence = R.ColorSequence,
		Instance = { new = function(c) local p, i = wrap(R.Instance.new(c), c) soft[p] = i return p end }, workspace = ws, typeof = function(v) return if soft[v] then "Instance" else R and typeof(v) end,
		task = { spawn = function(f, ...) end, delay = function(_, f) f() end }, warn = function(m) table.insert(W.errors, "warn " .. m) end,
		game = { GetService = function(_, n) return if n == "RunService" then RunS else { WaitForChild = function() return Shared end } end },
		script = { Parent = { BeastRig = { __name = "BeastRig" }, FindFirstChild = function(_, n) return { __name = n } end } },
		require = function(q)
			if type(q) == "string" then return shared((string.gsub(q, "^%./", ""))) end
			if q.__name == "ClientState" then return { data = { stage = 1 } } end
			if q.__name == "Camera" then return { setUIMode = function() end, shake = function() end, cutscene = function(f) cam = f locked += 1 end, release = function() cam = nil locked -= 1 end } end
			if q.__name == "BeastRig" then -- the skinned hand (people/hands.py): a stand-in that counts, and looks at the half bones
				return { made = function(n) return n == "hand_right" or n == "hand_left" end, new = function(n, look)
					W.skins = (W.skins or 0) + 1
					return { skin = { hand1_Skin = {} }, apply = function(me, at)
						W.bent = (W.bent or 0) + 1
						local a, h = me.pose.Index2, me.pose.IndexH2
						if a and (not h or math.abs(a.LookVector:Angle(h.LookVector) * 2 - (R.CFrame.new()).LookVector:Angle(a.LookVector)) > 0.05) then table.insert(W.errors, "a half bone does not turn half way") end
					end }
				end }
			end
			if q.__name == "Audio" then return { play = function(n) W.heard = W.heard or {} W.heard[n] = true end } end
			return shared(q.__name)
		end }
	for _, n in { "Rig", "HandBones", "CraftWalk", "Items", "ForgeMark" } do shared(n) end
	local lib = luau.load(fs.readFile("src/client/CraftStage.luau"), { debugName = "CraftStage", environment = env })()
	lib.init()
	W.mods["src/client/CraftStage"] = lib
	W.env.workspace.CurrentCamera = W.env.workspace.CurrentCamera or nil
	W.spawn(function()
		W.UI = scenes.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = o.upgrades or {}, stage = o.stage or 1 })
		W.fire("CraftBegin", { jobId = "j1", wood = o.wood or "oak", core = o.core or "phoenix_given", design = { pattern = o.pattern, rune = o.rune or "leaf", handle = o.handle or "cord", length = 11 }, steps = o.steps or { "carve", "core", "bind", "flick" } })
	end)
	local t, before, eye, far, opened, seenSteps, windT, aim, forI = 0, 0, nil, 0, false, {}, 0, 0, 0
	local spent = 0
	local kinds, playing, bot = {}, nil, nil
	while t < (o.limit or 260) do
		local P = W.panel()
		local d = P and W.UI.current == "Bench" and P.debug()
		W.move = W.v2(0, 0)
		if d and d.running and d.V and d.V.game then -- the new games: a robot with the stick (tools/tests/play_bots)
			local g = d.V.game
			kinds[g.kind] = true
			if not Bots.Play then Bots.Play = shared("CraftPlay") end
			if g ~= playing then playing, bot = g, Bots.new(1, "stick", 3) end
			if lib.live() and not g.done then
				local inp = bot(g, 1 / 60)
				W.move = W.v2(math.clamp(inp.sx or 0, -1, 1), math.clamp(inp.sy or 0, -1, 1))
				if inp.press then P.action("Confirm") end
			end
		elseif d and d.running and d.V then
			local s, n = d.V.sim, d.V.name
			seenSteps[n] = true
			if not (getmetatable(s) and s.done) then
				if n == "Carve" then W.move = W.v2(0, math.clamp((s:line(math.min(1, s.x + 0.012)) - s.edge) * 14, -1, 1))
				elseif n == "Core" then
					W.move = W.v2(math.clamp(-s.px * 2.4 - s.vx * 0.35, -1, 1), math.clamp(-s.py * 2.4 - s.vy * 0.35, -1, 1))
					windT = if s.wind > 0 then windT + 1 else 0
					if windT == 16 then P.action("Confirm") end
				elseif n == "Bind" then
					local q = s.pts[math.min(s.n, s.i + 5)]
					local dx, dy = q[1] - s.x, q[2] - s.y
					local l = math.max(math.sqrt(dx * dx + dy * dy), 1e-4)
					W.move = W.v2(dx / l * 0.85, -dy / l * 0.85)
				elseif n == "Flick" then
					if forI ~= s.i and s.beats[s.i] then forI = s.i aim = s.beats[s.i].at end
					if forI == s.i and s.t >= aim then P.action("Confirm") aim = math.huge end
				end
			end
		end
		W.step(1 / 60)
		local c0 = os.clock()
		for f in table.clone(conns) do if type(f) == "function" then f(1 / 60) end end
		spent = math.max(spent, os.clock() - c0)
		t += 1 / 60
		if lib.isOpen() then
			opened = true
			local now = lib.time()
			if now < before - 1e-6 then check(false, "time ran back from " .. before .. " to " .. now) end
			before = now
			if cam then
				local c = cam()
				if eye then
					far = math.max(far, (c.Position - eye).Magnitude)
				end
				eye = c.Position
			end
		end
		if d and d.over then break end
	end
	local scores = W.panel() and W.panel().scores or {}
	for _ = 1, 60 do W.step(1 / 60) for f in table.clone(conns) do if type(f) == "function" then f(1 / 60) end end end
	local tag = (o.device or "gamepad") .. " " .. (o.wood or "oak") .. " " .. (o.core or "phoenix_given")
	for i = #W.errors, 1, -1 do if string.find(tostring(W.errors[i]), "[ForgeView]", 1, true) then table.remove(W.errors, i) end end -- the furnace map is not in this test
	check(#W.errors == 0, tag .. ": " .. table.concat(W.errors, " | "))
	W.UI.close()
	for _ = 1, 90 do W.step(1 / 60) end
	check(not lib.isOpen(), tag .. ": the stage stayed open")
	check(locked == 0 or not opened, tag .. ": the camera was not given back")
	return { scores = scores, t = t, opened = opened, moved = moved, far = far, last = before, seen = seenSteps, kinds = kinds, spent = spent, bent = W.bent or 0, heard = W.heard or {} }
end
for _, q in { { "twig", "none", "none", "bare", {}, 1, { "carve", "catch", "dip", "candles" } }, { "oak", "feather", "leaf", "bare", { cart2 = true }, 1, { "catch", "brand", "grow" } }, { "yew", "whisker", "mending", "resin", { cart2 = true, cart3 = true }, 1, { "tug", "amber", "mend" } },
	{ "oak", "unicorn_given", "clover", "brass", {}, 2, { "weave", "collar", "cups" } }, { "yew", "serpent", "moon", "bare", {}, 3, { "charm", "brand", "stars" } }, { "oak", "phoenix", "grin", "carved", {}, 4, { "rebirth", "spiral", nil } }, { "yew", "dragon_tempest", "crown", "bare", {}, 5, { "heart", "silver", "surge" } }, { "oak", "whisker", "needle", "carved", {}, 5, { "tug", "spiral", "stitch" } } } do
	local r = run({ wood = q[1], core = q[2], rune = q[3], handle = q[4], upgrades = q[5], stage = q[6] })
	for _, k in q[7] do check(r.kinds[k], `{q[2]} {q[3]} {q[4]}: {k} did not come`) end
	check(r.opened and r.moved > 100000, q[1] .. ": the hands never moved")
	for _, id in { "carve", "core", "bind", "flick" } do check((r.scores[id] or 0) > 0.55, `{q[1]} {id}: a good bot scores {r.scores[id]}`) end
	check(r.last > 70, q[1] .. ": the last station never finished, T = " .. r.last)
	check(r.far < 2.4, q[1] .. ": the eye jumped " .. r.far .. " studs in one frame")
	check(r.bent > 100, q[1] .. ": the real hands were not used")
	check(r.heard.sparkle, q[1] .. ": the forge was silent")
	print(string.format("%-6s %-14s %-5s %.0f s in all, scores %.2f %.2f %.2f %.2f, eye %.2f studs a frame at most, slowest frame %.0f ms", q[1], q[2], q[3], r.t, r.scores.carve or -1, r.scores.core or -1, r.scores.bind or -1, r.scores.flick or -1, r.far, r.spent * 1000))
end
do
	local r = run({ steps = { "bind" }, limit = 80 })
	check(r.opened and (r.scores.bind or 0) > 0.55, "one step of a shared job: " .. tostring(r.scores.bind))
	local q = run({ steps = { "core" }, limit = 80, none = true })
	check(not q.opened and (q.scores.core or 0) > 0.55, "without the room the old pictures should take over: " .. tostring(q.scores.core))
end
print(if fails == 0 then "away_craftwalk: all good" else "away_craftwalk: " .. fails .. " failures")
if fails > 0 then process.exit(1) end
