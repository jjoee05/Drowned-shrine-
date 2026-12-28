local Signal = loadModule("Shared.Signal")
local State = { data = { phase = "Title", customersLeft = 0 }, changed = nil }
State.changed = Signal.new()
stubs["Client.ClientState"] = State
local function patch(p, full)
	for k, v in p do State.data[k] = v end
	State.changed:Fire(p, full)
end
local function clean(what)
	assert(#FAKE.warnings == 0, what .. ": " .. table.concat(FAKE.warnings, " | "))
end
-- 1. LIGHT
do
	local A, Moods = loadModule("Client.Atmosphere"), loadModule("Shared.Moods")
	A.init()
	assert(A.key == "Title")
	patch({ phase = "Dawn" })
	assert(near(Lighting.ClockTime, 6.7), "the first morning is a cut")
	patch({ phase = "Day", customersLeft = 8 })
	local last = Lighting.ClockTime
	for left = 8, 0, -1 do -- the sun only ever goes forward through a shop day
		patch({ customersLeft = left })
		for _ = 1, 26 do
			FAKE.run(0.5)
			assert(Lighting.ClockTime >= last - 1e-6, `the sun ran back: {last} to {Lighting.ClockTime}`)
			last = Lighting.ClockTime
		end
	end
	assert(near(last, 16.6), "evening at the last customer, got " .. last)
	for _, p in { "Closing", "Night", "Dawn", "Finale", "Ending" } do
		patch({ phase = p })
		FAKE.run(9)
		assert(A.key == p and near(Lighting.ClockTime, Moods.list[p].clock), p)
	end
	patch({ phase = "Night" })
	for _, a in { "oak", "wood", "bridge", "glade", "church", "cliffs", "mountain" } do
		netHandlers.Teleported("Area_" .. a)
		assert(A.key == "Area_" .. a, a .. " has no mood")
	end
	netHandlers.Teleported("Shop3")
	assert(A.key == "Night")
	A.set("Nonsense")
	assert(#FAKE.warnings == 1)
	table.clear(FAKE.warnings)
	A.set("Finale", 0)
	assert(A.key == "Finale")
	A.set(nil, 0)
	-- close-ups notice themselves, focus on the wand, and give the light back
	local lens = Lighting:FindFirstChild("Lens")
	assert(lens.Enabled == false)
	for i, row in Moods.stages do
		local map, marks, mk = Instance.new("Model"), Instance.new("Folder"), Instance.new("Part")
		map.Name, marks.Name, mk.Name = row.name, "Markers", row.at
		map:SetAttribute("Scale", 4)
		local spot = Vector3.new(-2500 * i, 60, 4000)
		mk.CFrame = CFrame.lookAt(spot, spot + Vector3.new(-1, 0, 0))
		mk.Parent, marks.Parent, map.Parent = marks, map, ws
		camera.CFrame = CFrame.lookAt(spot + Vector3.new(-2, 30, 8), spot + Vector3.new(-2, 0, 0))
		FAKE.run(0.3)
		assert(A.key == "CloseUp" and lens.Enabled, row.name .. " not noticed")
		local want = if row.length > 0 then math.sqrt(30 ^ 2 + 8 ^ 2) else 31
		assert(math.abs(lens.FocusDistance - want) < 1.2, `{row.name} focus {lens.FocusDistance}, wanted {want}`)
		assert(Lighting.Brightness == 0)
		camera.CFrame = CFrame.lookAt(spot + Vector3.new(-2, 12, 4), spot + Vector3.new(-2, 0, 0)) -- leans in
		FAKE.run(3)
		assert(math.abs(lens.FocusDistance - math.sqrt(12 ^ 2 + 4 ^ 2)) < 0.8, `{row.name} did not refocus: {lens.FocusDistance}`)
		camera.CFrame = CFrame.new(0, 5, -20)
		FAKE.run(0.3)
		assert(A.key == "Night" and not lens.Enabled, "the night did not come back")
	end
	clean("light")
	print("light: phases, seven areas, four close-ups")
end
-- 2. EFFECTS
do
	local FX, R = loadModule("Client.FX"), loadModule("Client.FX.Recipes")
	FX.play("coin", Vector3.zero).stop() -- before init: harmless
	FX.init()
	FAKE.run(1)
	local want = "cast castHit ward wardBreak chop woodchips sparkle explodeWand soot coin levelup wax smoke confetti splash fire breathFire breathStorm lightning dust snow leafburst glowrune heal revive ghost curse mist embers feathers ringPulse shadowBurst footstepDust bell magicTrail"
	local n = 0
	for name in string.gmatch(want, "%S+") do
		assert(FX.has(name), "missing effect " .. name)
		local at = CFrame.lookAt(Vector3.new(0, 3, -10), Vector3.new(1, 3, -11))
		local part = Instance.new("Part")
		part.CFrame, part.Parent = at, ws
		for _, p in { {}, { color = "#7a4b9c", size = 3, small = true }, { color = Color3.new(1, 0, 0), time = 0.5, amount = 0.6, power = 1, n = 24 }, { size = 6, amount = 3, dir = Vector3.new(1, 0, 0), to = Vector3.new(4, 2, 0), time = 0.2 } } do
			for _, where in { at, at.Position, part } do
				local h = FX.play(name, where, p)
				FAKE.run(0.15)
				if n % 5 == 0 then h.stop() end
				n += 1
			end
		end
		part:Destroy() -- the thing it followed goes away while it runs
		FAKE.run(0.4)
		clean(name)
	end
	netHandlers.FX("coin", CFrame.new(0, 3, -10), { n = 24 })
	FAKE.run(8)
	clean("effects at rest")
	local before = table.clone(FAKE.count)
	for _ = 1, 60 do
		for _, name in { "coin", "dust", "cast", "castHit", "woodchips" } do FX.play(name, Vector3.new(0, 3, -10)) end
		FAKE.run(0.2)
	end
	FAKE.run(8)
	local middle = table.clone(FAKE.count)
	for _ = 1, 60 do
		for _, name in { "coin", "dust", "cast", "castHit", "woodchips" } do FX.play(name, Vector3.new(0, 3, -10)) end
		FAKE.run(0.2)
	end
	for c, k in FAKE.count do assert(k - (middle[c] or 0) <= 4, `{c}: {k - middle[c]} new ones in a second identical minute: something leaks`) end
	assert(FX.play("nonsense", Vector3.zero) and #FAKE.warnings == 1)
	table.clear(FAKE.warnings)
	print(`effects: {n} plays, no warnings, pools hold`)
end
if LOOK_SURFACES then LOOK_SURFACES() end
print("ALL GOOD")
