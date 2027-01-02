--!nocheck
-- lune run tools/tests/night_hints   every hint of every night names the button that is meant, on a pad, a keyboard and a phone; and the board that shows how one leans. Owner: nights
local fs, process = require("@lune/fs"), require("@lune/process")
local Stub = require("../uishot/stub")
local good, bad = 0, 0
local function ok(x, what) if x then good += 1 else bad += 1 print("FAIL " .. what) end end
local used = {}
for _, n in fs.readDir("src/client/Missions") do
	local s = fs.readFile("src/client/Missions/" .. n)
	for a in string.gmatch(s, 'C:hint%("(%w+)"') do used[a] = n end
end
local count = 0
for _ in used do count += 1 end
ok(count >= 4, "the hints are found")
for device, size in { touch = { 844, 390 }, gamepad = { 1920, 1080 }, keyboard = { 1920, 1080 } } do
	for action, file in used do
		local W = Stub.new({ w = size[1], h = size[2], device = device })
		local done = false
		W.spawn(function()
			local Ui = W.require("src/client/Missions/_ui")
			local h = Ui.hint({ action = action, text = "Now" })
			W.step(1)
			local words, disc = {}, false
			for _, i in W.playerGui:GetDescendants() do
				if i.ClassName == "TextLabel" and i.Text ~= "" then table.insert(words, i.Text) end
				if device == "touch" and i.Name == "Meant" then disc = true end
			end
			ok(table.find(words, "Now") ~= nil, `{device} {action}: what it does`)
			ok(#words >= 2 or (disc and (action == "Move" or action == "Look")), `{device} {action} ({file}): which button`)
			if device ~= "touch" then ok(not table.find(words, "Move"), device .. ": 'Move' is no button") end
			h.destroy()
			local l = Ui.lean()
			l.at(-3)
			l.at(0.5)
			W.step(0.5)
			l.destroy()
			W.step(1)
			done = true
		end)
		ok(done, `{device} {action}: runs through`)
	end
end
do -- what came home: every thing named and counted, on a phone
	local W = Stub.new({ w = 844, h = 390, device = "touch" })
	W.spawn(function()
		local M = W.require("src/shared/Items").materials
		local list = {}
		for id, m in M do if id ~= "none" and #list < 6 then table.insert(list, { m = m, n = #list + 1 }) end end
		local w = W.require("src/client/Missions/_ui").haul({ first = true, list = list })
		W.step(5)
		local seen = {}
		for _, i in W.playerGui:GetDescendants() do if i.ClassName == "TextLabel" then seen[i.Text] = true end end
		for _, q in list do ok(seen[q.m.name] and seen["x" .. q.n], "home: " .. q.m.name) end
		w.destroy()
		W.step(1)
	end)
end
print(string.format("night_hints: %d good, %d failed", good, bad))
process.exit(if bad > 0 then 1 else 0)
