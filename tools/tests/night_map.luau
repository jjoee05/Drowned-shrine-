--!nocheck
-- lune run tools/tests/night_map : the map on pad, touch and mouse, from the first evening to the last: opens and shuts with its own button, every place is in reach and can be looked at, fog where nobody has been, nothing off the screen. Owner: nights
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 if bad < 25 then print("FAIL " .. m) end end end
local function places(W)
	local WM = W.require("src/shared/WorldMap")
	return WM
end
local function state(stage, missions, makers) return { phase = "Day", day = 9, stage = stage, chapter = stage, players = { ["1"] = { name = "Jo", coat = 1, hp = 100, maxHp = 100, where = "Shop" } }, flags = { missions = missions or {}, makers = makers or {} } } end
for _, v in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "touch", 1180, 820 }, { "keyboard", 1366, 768 } } do
	for stage = 1, 6 do
		local W = Stub.new({ w = v[2], h = v[3], device = v[1] })
		local root = { Position = W.env.Vector3.new(30, 3, -12) }
		W.player.Character = { FindFirstChild = function(_, k) return if k == "HumanoidRootPart" then root else nil end }
		local UI = scenes.boot(W, state(stage, { oak = { n = 1, tries = 1 } }, { m1 = 1, m6 = 2 }))
		local tag = `{v[1]} {v[2]} stage {stage}`
		W.step(0.2)
		W.press("Map")
		W.step(1)
		check(UI.current == "Map", tag .. ": its button does not open it")
		if UI.current ~= "Map" then print(W.errors[1]) break end
		local r = W.panel().root
		local WM = places(W)
		local fog, names = 0, 0
		for _, d in r:GetDescendants() do
			if d.Name == "Fog" then fog += 1 elseif d.Name == "Name" then names += 1 end
			if d.ClassName == "TextButton" and d.Name ~= "Reach" and W.shown(d) then
				local a, z = d.AbsolutePosition, d.AbsoluteSize
				check(a.X > -6 and a.Y > -6 and a.X + z.X < W.w + 6 and a.Y + z.Y < W.h + 6, `{tag}: {d.Name} hangs off the screen`)
				if v[1] == "touch" then check(math.min(z.X, z.Y) >= 22, `{tag}: {d.Name} is only {math.floor(z.X)}x{math.floor(z.Y)}`) end
			end
		end
		local unknown = 0
		for _, p in WM.LIST do if WM.known(p.id, state(stage, { oak = { n = 1 } })) == "fog" then unknown += 1 end end
		check(fog == unknown * 3 and names == #WM.LIST - unknown, `{tag}: {fog} clouds and {names} names for {unknown} unknown places`)
		check(r:FindFirstChild("Me", true) ~= nil, tag .. ": where am I?")
		for i = 1, #WM.LIST do
			W.press("Next")
			W.step(0.2)
			local t = r:FindFirstChild("PlaceName", true)
			check(t and t.Text ~= "", tag .. ": an empty slip")
			if v[1] == "gamepad" then
				local s = W.gui.SelectedObject
				check(s and s:IsDescendantOf(r), tag .. ": the pad has lost its place")
			end
		end
		-- a night is done while it is open: the fog goes, nothing breaks
		W.fire("State", { flags = { missions = { oak = { n = 1 }, wood = { n = 1 }, bridge = { n = 1 }, glade = { n = 1 }, church = { n = 1 }, cliffs = { n = 1 }, dragon = { n = 1 } }, makers = {} } }, false)
		W.step(6)
		local left = 0
		for _, d in r:GetDescendants() do if d.Name == "Fog" then left += 1 end end
		check(left == 0, `{tag}: {left} clouds stay`)
		W.press("Map")
		W.step(0.6)
		check(UI.current == nil, tag .. ": its button does not shut it")
		check(#W.errors == 0, tag .. ": " .. tostring(W.errors[1]))
	end
end
do -- the thinking part
	local W = Stub.new({ w = 1920, h = 1080, device = "gamepad" })
	local WM = W.require("src/shared/WorldMap")
	for _, p in WM.LIST do
		for _, a in p.area do for _, q in { { 0, 0 }, { 900, -900 }, { -50, 60 } } do
			local u, v, e = WM.where(a, q[1], q[2])
			check(e == p and math.abs(u - p.u) < 0.07 and math.abs(v - p.v) < 0.05, a .. ": the pin stands somewhere else")
		end end
	end
	check(WM.where("Shop4", 0, 0) ~= nil and WM.where("Nowhere", 0, 0) == nil, "a shop is on the Lane, nowhere is nowhere")
	check(WM.known("dragon", { stage = 1 }) == "fog" and WM.known("dragon", { stage = 6 }) == "heard" and WM.known("lane", { stage = 1 }) == "heard", "what is known")
end
print(if bad == 0 then `night_map: all good ({n} checks)` else `night_map: {bad} of {n} failed`)
