--!nocheck
-- lune run tools/tests/away_pause : the real Pause panel in the UI stub on pad, touch and mouse: opens, every setting reachable and changed, tabs, reset asks twice, closes, survives the phase changing. Owner: front.
local process = require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local function state(phase, two) return { phase = phase, players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" }, ["2"] = two and { name = "Al", coat = 2, ready = false, hp = 100, maxHp = 100, where = "Shop" } or nil }, day = 4, stage = 3, chapter = 3, coins = 50, rep = 60, wands = {}, upgrades = {}, materials = {}, flags = {}, records = {}, jobs = {} } end
local function find(W, k) return W.panel() and W.panel().root:FindFirstChild(k, true) end
local function tap(W, b) W.step(0.25) b.Activated:Fire() W.step(0.25) end
for _, v in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } } do
	for _, phase in { "Dawn", "Day", "Closing", "Night" } do
		local W = Stub.new({ w = v[2], h = v[3], device = v[1] })
		W.UI = scenes.boot(W, state(phase, phase == "Day"))
		W.step(0.5)
		W.UI.open("Pause", {})
		W.step(0.6)
		local tag = v[1] .. " " .. phase .. ": "
		check(W.UI.current == "Pause", tag .. "did not open")
		check(#W.errors == 0, tag .. table.concat(W.errors, " | "))
		if W.UI.current ~= "Pause" then continue end
		check(string.find(find(W, "Note").Text, if phase == "Day" then "others" else "clock") ~= nil, tag .. "tells the truth about the clock")
		local S = W.require("src/client/Settings.luau")
		local seen = 0
		for _, t in { "Controls", "Picture", "Sound", "Buttons" } do
			if t ~= "Controls" then tap(W, find(W, "Tab_" .. t)) end
			for _, d in S.defs do
				if d.group == t and find(W, "Row_" .. d.key) then
					seen += 1
					local was = S.get(d.key)
					if d.kind == "toggle" then
						tap(W, find(W, "Toggle_" .. d.key))
						check(S.get(d.key) == not was, tag .. d.key .. " does not switch")
						check(string.find(find(W, "Toggle_" .. d.key):FindFirstChild("Label", true).Text, if was then "No" else "Yes") ~= nil, tag .. d.key .. " shows the old answer")
					else
						local up = was < d.max
						tap(W, find(W, (if up then "More_" else "Less_") .. d.key))
						check(if up then S.get(d.key) > was else S.get(d.key) < was, tag .. d.key .. " does not move")
						check(find(W, "Row_" .. d.key):FindFirstChild("Value", true).Text == d.show(S.get(d.key)), tag .. d.key .. " shows the old number")
						for _ = 1, 45 do S.set(d.key, S.get(d.key) + d.step) end
						tap(W, find(W, "More_" .. d.key))
						check(S.get(d.key) == d.max, tag .. d.key .. " runs past its end")
					end
				end
			end
		end
		check(seen == #S.defs - (if v[1] == "gamepad" then 2 else 4), tag .. "settings shown: " .. seen .. " of " .. #S.defs)
		check(find(W, "Row_stickSwap") == nil, tag .. "last page still there")
		if v[1] == "touch" then local c = 0 for _, q in find(W, "Body"):GetDescendants() do if q.Name == "Disc" then c += 1 end end check(c == 11, tag .. "touch buttons are pictured: " .. c) end
		local function changed() local c = 0 for _, d in S.defs do if S.get(d.key) ~= d.default then c += 1 end end return c end
		local c = changed()
		tap(W, find(W, "Reset"))
		check(changed() == c, tag .. "reset did not ask first")
		tap(W, find(W, "Reset"))
		check(changed() == 0, tag .. "reset left something")
		W.fire("State", { phase = "Closing" }, false)
		W.step(0.3)
		check(#W.errors == 0, tag .. table.concat(W.errors, " | "))
		if W.UI.current == "Pause" then tap(W, find(W, "Resume")) end
		W.step(0.6)
		check(W.UI.current == nil, tag .. "does not close: " .. tostring(W.UI.current))
		check(#W.sent == 0 or not table.find(W.sent, "Pause"), tag .. "sends nothing")
	end
end
print(if bad == 0 then `away_pause: {n}/{n} all good` else `away_pause: {bad} of {n} failed`)
process.exit(if bad == 0 then 0 else 1)
