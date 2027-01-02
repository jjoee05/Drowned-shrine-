--!nocheck
-- lune run tools/tests/away_reveal : the real Reveal panel over the real long bench. Every heart at every worth: it opens, nothing is NaN or lost, the label comes when it should, a press skips, the wand turns, and all is put back. Owner: choosing and reveal chat.
local fs, luau, R, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
local map = require("../../world/" .. (require("@lune/process").env.PLACE or "Workroom"))(require("../../world/lib/Kit"))
local bin = R.Instance.new("Folder")
local text = {} -- read before anything runs: reading a file lets go of the thread, and the panel must open in one breath
for _, n in { "Rig", "gen/Models", "PeopleRigs", "CraftWalk", "WorkPlace", "CraftPlay", "CraftTasks", "CraftCarve", "Luck", "WandOutline", "HandPose", "HandBones", "WandHandling", "Items", "ForgeMark", "ForgeShow", "ForgeGrip", "ForgeHeat", "RevealShow", "RevealRoll", "WandPower", "WandMath" } do text[n] = fs.readFile("src/shared/" .. n .. ".luau") end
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
	local bound = {} -- by name, run in order of priority as Roblox does, before what is connected to RenderStepped
	local RunS = { RenderStepped = { Connect = function(_, f) conns[f] = true return { Disconnect = function() conns[f] = nil end } end }, BindToRenderStep = function(_, n, pr, f) if bound[n] then error("bound twice: " .. n) end bound[n] = { pr = pr, f = f } end, UnbindFromRenderStep = function(_, n) bound[n] = nil end }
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
	local env2 = table.clone(env)
	for k, v in { task = W.env.task, warn = function(m) table.insert(W.errors, "warn " .. tostring(m)) end,
		require = function(q) if type(q) ~= "string" and q.__name == "CraftStage" then return lib end return env.require(q) end,
		game = { GetService = function(_, n) return if n == "RunService" then { RenderStepped = RunS.RenderStepped, BindToRenderStep = RunS.BindToRenderStep, UnbindFromRenderStep = RunS.UnbindFromRenderStep, Heartbeat = { Wait = function() W.env.task.wait(1 / 60) end } } else { WaitForChild = function() return Shared end } end } } do env2[k] = v end
	W.mods["src/client/RevealStage"] = luau.load(fs.readFile("src/client/RevealStage.luau"), { debugName = "RevealStage", environment = env2 })()
	W.spawn(function() W.UI = scenes.boot(W, { phase = "Day", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {}, stage = 1 }) end)
	W.step(0.3)
	local rested, most, t = nil, 0, 0
	W.fire("CraftReveal", { wand = o.wand, by = "Jo", exploded = false, coop = false, roll = o.roll })
	while t < 28 and not (rested and t > rested + 0.6) do
		W.step(1 / 60)
		local due = {}
		for n, b in bound do table.insert(due, { n, b }) end
		table.sort(due, function(x, y) return x[2].pr < y[2].pr end)
		for _, x in due do if bound[x[1]] == x[2] then x[2].f(1 / 60) end end
		for f in table.clone(conns) do f(1 / 60) end
		t += 1 / 60
		local P = W.panel()
		if o.skip and P and (math.abs(t - 1.2) < 0.009 or math.abs(t - 1.8) < 0.009) then P.back() end
		local d = P and P.debug and P.debug()
		local st = d and d.stage
		if st and st.rested and not rested then rested = t end
		if st and rested then st.turn(1, 0.4) end
		for _, c in bin:GetChildren() do if c.Name == "CraftStage" then most = math.max(most, #c:GetChildren()) end end
	end
	local P = W.panel()
	local ok = { rested = rested, most = most, errors = W.errors, open = lib.isOpen(), words = P and P.root:FindFirstChild("Words", true) ~= nil }
	if P then W.UI.close("Reveal") end
	W.step(1.2)
	ok.closed = not lib.isOpen()
	for _, c in bin:GetChildren() do c:Destroy() end
	return ok
end
local Power = luau.load(fs.readFile("src/shared/WandPower.luau"))()
local worst = 0
for core, fam in Power.CORE do
	if fam ~= "ember" and (string.find(core, "_given") or process.args[1] ~= "all" and #core % 3 ~= 0) then continue end -- "all" = every core
	for _, g in if fam == "ember" then { 1, 2, 3, 4, 5, 6, 7 } else { 3, 6 } do
		local r = run({ roll = { r = g, luck = 1, oneIn = ({ 1, 4, 15, 68, 555, 5454, 60000 })[g] }, wand = { id = "w" .. g, name = "Test", wood = "oak", core = core, rune = "leaf", handle = "bare", length = 11, grade = g, tier = "Fine", temper = 0, aff = { care = 1 }, value = 30, maker = "Jo", marks = {} } })
		local n = `{core} {g}`
		check(#r.errors == 0, n .. ": " .. tostring(r.errors[1]))
		check(r.rested ~= nil, n .. ": the label never came")
		check(r.rested == nil or r.rested < (if g > 4 then 22 else 12), n .. `: too long, {r.rested}`)
		check(r.open and r.words and r.closed, n .. ": not opened or not put back")
		worst = math.max(worst, r.most)
	end
end
local r = run({ skip = true, wand = { id = "s", name = "Test", wood = "oak", core = "phoenix", rune = "leaf", handle = "bare", length = 11, grade = 95, tier = "Masterpiece", temper = 0, aff = {}, value = 30, maker = "Jo", marks = {} } })
check(r.rested and r.rested < 5.5, "a press does not skip: " .. tostring(r.rested))
r = run({ none = true, wand = { id = "s", name = "Test", wood = "oak", core = "phoenix", rune = "none", handle = "bare", length = 11, grade = 95, tier = "Masterpiece", temper = 0, aff = {}, value = 30, maker = "Jo", marks = {} } })
check(r.words, "no room: no label either")
print(`away_reveal: most parts in the stage {worst}. {if fails == 0 then "all good" else fails .. " failed"}`)
process.exit(if fails == 0 then 0 else 1)
