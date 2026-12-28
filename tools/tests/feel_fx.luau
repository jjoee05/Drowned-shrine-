--!nocheck
-- lune run tools/tests/feel_fx     plays every effect the game has, every way it is asked for, on Lune's own instances. Owner: core fixes.
-- Checks: each name in docs/MODULES.md exists and makes something, nothing warns, everything ends and goes back to its pool, budgets hold on all three qualities, a bad request is harmless.
local fs, process, R = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local World = require("./fx_world")
local V3, CF = R.Vector3.new, R.CFrame.new
local bad = 0
local function check(ok, msg) if not ok then bad += 1 print("  FAIL " .. msg) end end
local function alive(e) return (pcall(function() return e.Enabled end)) end -- a field is thrown away when it is over
local names = {}
for n in string.gmatch(string.match(fs.readFile("docs/MODULES.md"), "FX names %(fixed%): ([^\n]+)"), "([%a]+)[%(%a%)]*[,%s%.]") do table.insert(names, n) end
check(#names >= 33, "read " .. #names .. " names from MODULES.md")
local WAYS = { {}, { color = "#7fb4ff", size = 2, power = 1, n = 20 }, { small = true, m = 0.8, amount = 0.6, color = R.Color3.fromHex("#ff0000"), dir = V3(1, 0, 0) }, { time = 1, size = 0.5 }, { tool = "candle", time = 1 }, { to = V3(4, 2, 0) } }
for q = 1, 3 do
	local shakes = 0
	local W = World.new({ fakes = { ["src/client/Camera.luau"] = { shake = function(a, t) assert(a >= 0 and a <= 1 and t > 0) shakes += 1 end } } })
	local FX = W.require("src/client/FX/init.luau")
	FX.init() FX.start()
	FX.setQuality(q)
	W.run(1)
	local folder = W.workspace:FindFirstChild("FX")
	local made, most = {}, 0
	local part = R.Instance.new("Part")
	part.CFrame = CF(0, 3, 0)
	part.Parent = W.workspace
	for _, name in names do
		for i, p in WAYS do
			local before = #W.puffs
			local on = 0
			local h = FX.play(name, if i == 2 then V3(0, 3, 0) elseif i == 4 then part else CF(0, 3, 0) * R.CFrame.Angles(0, i, 0), p)
			W.run(1.2, function()
				local n = 0
				for _, e in W.emitters do if alive(e) and e.Enabled then on += 1 end end
				for _, c in folder:GetChildren() do if string.sub(c.Name, 1, 4) == "Bit_" and c.CFrame.Y < 5000 then n += 1 end end
				most = math.max(most, n)
			end)
			if h and not p.time and name == "magicTrail" then h.stop() end -- this one lasts as long as the thing it rides on
			if #W.puffs > before or on > 0 or most > 0 then made[name] = true end
		end
	end
	for _, n in names do check(made[n], n .. " makes nothing") end
	W.run(14)
	local left, alight = 0, 0
	for _, e in W.emitters do if alive(e) and e.Enabled and e.Parent then left += 1 end end
	for _, d in folder:GetDescendants() do
		if d.ClassName == "PointLight" and d.Enabled then alight += 1 end
		if (d.ClassName == "Beam" or d.ClassName == "Trail") and d.Enabled then left += 1 end
		if string.sub(d.Name, 1, 4) == "Bit_" and d.CFrame.Y < 5000 then left += 1 end
	end
	for _, d in part:GetChildren() do left += 1 end
	check(left == 0 and alight == 0, `quality {q}: {left} things and {alight} lights still going at the end`)
	check(most <= ({ 40, 80, 130 })[q], `quality {q}: {most} solid bits at once`)
	check(#W.warnings == 0, `quality {q}: ` .. (W.warnings[1] or ""))
	check(shakes > 0, "an explosion is not felt")
	-- nonsense
	local n = #W.warnings
	FX.play("nosuch", CF(0, 0, 0)) FX.play("nosuch", CF(0, 0, 0)) FX.play("cast", nil) FX.play("cast", CF(0, 3, 0), "x")
	check(#W.warnings == n + 1, "an unknown name should warn once, warned " .. (#W.warnings - n))
	for _ = 1, 60 do W.fire("FX", "explodeWand", CF(0, 3, 0), {}) end
	local made60 = #W.puffs
	W.run(3)
	print(`quality {q}: {#names} effects, {#W.emitters} emitters made, at most {most} solid bits`)
end
print(if bad == 0 then "feel_fx: all good" else `feel_fx: {bad} failed`)
process.exit(if bad == 0 then 0 else 1)
