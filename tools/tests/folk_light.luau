--!nocheck
-- lune run tools/tests/folk_light : a face near a lamp is exposed for the face (Shared/FaceLight): gives way to a strong lamp, stays warm, untouched away from it, dark skin not held back, cloth keeps its colour. Owner: characters.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local V, C = R.Vector3.new, R.Color3
local F = luau.load(fs.readFile("src/shared/FaceLight.luau"), { environment = setmetatable({ Color3 = C, Vector3 = R.Vector3 }, { __index = getfenv() }) })()
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL", m) end end
local oil = C.fromHex("#ffb06a")
local lamps = { { p = V(0, 6, -3), r = 19, b = 2.47, c = oil }, { p = V(5, 6, -5), r = 9.6, b = 1.6, c = oil } }
local pale = { 0.71, 0.52, 0.44 }
local r, g, b = F.light(lamps, V(0, 5, 0), V(0, 0, -1))
local t = F.tint(r, g, b, F.skin("wat"))
local before, after = pale[1] ^ 2.2 * r, (pale[1] * t.R) ^ 2.2 * r
print(string.format("light on the face %.2f %.2f %.2f; red on pale skin %.2f before, %.2f now", r, g, b, before, after))
check(before > 1, "this lamp did not burn: the test proves nothing")
check(after < before * 0.9, "the strong lamp is not held back")
-- How bright is right is NOT tested here: it hangs on the engine's exposure, which this sum does not know. Two limits I made up (0.85, 1.0) made shadows of everybody. shots/folk/faces_both.jpg decided it (31 Dec), Roblox has the last word.
local cloth = F.tint(r, g, b, F.LINEN, 1)
check(math.abs(cloth.R - cloth.G) < 0.01 and math.abs(cloth.R - cloth.B) < 0.01, "white cloth changes colour")
check((pale[1] * t.R) ^ 2.2 * r > (pale[2] * t.G) ^ 2.2 * g * 1.4, "no warmth left")
local r2, g2, b2 = F.light(lamps, V(40, 5, 0), V(0, 0, -1))
local far = F.tint(r2, g2, b2, F.SKIN)
check(far.R == 1 and far.G == 1 and far.B == 1, "touched away from the lamp")
check(F.tint(r, g, b, F.skin("jory")).R == 1, "dark skin is held back")
local back = F.light(lamps, V(0, 5, 0), V(0, 0, 1))
check(back < r * 0.6, "a face turned away is lit the same")
print(bad == 0 and "FOLK LIGHT OK" or bad .. " FAULTS")
if bad > 0 then require("@lune/process").exit(1) end
