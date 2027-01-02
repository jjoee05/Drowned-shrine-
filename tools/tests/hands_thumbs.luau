--!nocheck
-- lune run tools/tests/hands_thumbs : two thumbs on a phone in a fight, on the real client/Feel/Touch: walk, press Cast, look with the same thumb, let go. Owner: hands and interface
local R = require("@lune/roblox")
local Stub = require("../uishot/stub")
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
for _, size in { { 844, 390 }, { 667, 375 }, { 1180, 820 } } do
	local at = size[1] .. ": "
	local W = Stub.new({ w = size[1], h = size[2], device = "touch", inset = false })
	local T = W.require("src/client/Feel/Touch")
	local log = {}
	W.services.UserInputService.TouchEnabled = true
	W.services.UserInputService.WindowFocusReleased = W.services.UserInputService.WindowFocusReleased or { Connect = function() end }
	W.spawn(function() T.start({ press = function(a) table.insert(log, "+" .. a) end, release = function(a) table.insert(log, "-" .. a) end }) T.setButtons({ "Pause", "Jump", "Cast", "Ward", "Dodge" }) T.enable("play") end)
	W.step(0.6) if W.errors then for _, e in W.errors do print(string.sub(tostring(e), 1, 250)) end end
	local uis = W.services.UserInputService
	local function finger(x, y) local f = { UserInputType = R.Enum.UserInputType.Touch, Position = R.Vector3.new(x, y, 0) } uis.InputBegan:Fire(f, false) return f end
	local function to(f, x, y) f.Position = R.Vector3.new(x, y, 0) uis.InputChanged:Fire(f, false) end
	local function up(f) uis.InputEnded:Fire(f, false) end
	local function said() local s = table.concat(log, " ") table.clear(log) return s end
	local u = math.clamp(math.min(size[1], size[2]) / 390, 0.85, 1.5)
	local cx, cy = size[1] - T.PLACE.Cast.x * u, size[2] - T.PLACE.Cast.y * u
	-- the left thumb walks
	local left = finger(120, size[2] - 110)
	to(left, 120, size[2] - 110 - 50 * u)
	ok(T.move.Y > 0.9, at .. "the left thumb walks")
	-- the right thumb lands on Cast and rolls a little
	local cast = finger(cx + 6, cy + 4)
	ok(said() == "+Cast", at .. "the press is heard at once")
	to(cast, cx + 6 + 4 * u, cy + 4 - 5 * u)
	local x, y = T.takeLook(1 / 60)
	ok(x == 0 and y == 0, at .. "a thumb that rolls on the button does not throw the aim")
	-- it slides away with the charge held: the view follows, without a jump
	to(cast, cx + 6 + 12 * u, cy + 4)
	x, y = T.takeLook(1 / 60, true)
	ok(x > 0 and x * size[2] < 5 * u, at .. "the look starts softly, " .. math.round(x * size[2] * 10) / 10 .. " points")
	to(cast, cx + 6 - 88 * u, cy + 4)
	x = T.takeLook(1 / 60, true)
	ok(math.abs(x * size[2] + 100 * u) < 0.6, at .. "and then follows one to one while the charge is aimed")
	ok(T.move.Y > 0.9, at .. "still walking")
	ok(said() == "", at .. "Cast is still held, far from its disc")
	up(cast)
	ok(said() == "-Cast", at .. "and let go once")
	-- a third finger, looking, while both are busy
	local again, look = finger(cx, cy), finger(size[1] * 0.55, size[2] * 0.4)
	to(look, size[1] * 0.55 + 20, size[2] * 0.4)
	x = T.takeLook(1 / 60)
	ok(x * size[2] >= 20, at .. "a plain look has no slack, and a flick carries")
	up(look) up(again) up(left)
	ok(said() == "+Cast -Cast" and T.move.Magnitude == 0, at .. "all let go, he stands")
	-- the left thumb comes down on the right half by mistake, then a proper one: the stick is never lost
	local l1, l2 = finger(size[1] * 0.6, size[2] * 0.7), finger(100, size[2] * 0.7)
	to(l2, 100, size[2] * 0.7 - 50 * u)
	ok(T.move.Y > 0.9, at .. "the stick is free for the next thumb")
	up(l1) up(l2)
	-- the button goes away under the thumb (the fight ends): it is let go, and nothing sticks
	local c2 = finger(cx, cy) said()
	W.spawn(function() T.setButtons({ "Pause", "Jump" }) end) W.step(0.1)
	ok(said() == "-Cast", at .. "a button that leaves lets go")
	to(c2, cx - 30, cy) up(c2)
	ok(said() == "", at .. "and only once")
end
print(if bad == 0 then `hands_thumbs: all good, {n} checks` else `hands_thumbs: {bad} of {n} failed`)
if bad > 0 then require("@lune/process").exit(1) end
