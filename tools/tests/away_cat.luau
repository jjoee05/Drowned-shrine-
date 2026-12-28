--!nocheck
-- lune run tools/tests/away_cat : the street cat's model and src/client/Anim/cat.luau together. Every state moves, no joint opens, no paw sinks or floats. Needs node art/build.mjs first. Not Roblox. Owner: front.
local process, serde, Rig = require("@lune/process"), require("@lune/serde"), nil
local Models = require("../../src/shared/gen/Models")
local n, fails = 0, 0
local function check(ok, msg) n += 1 if not ok then fails += 1 print("FAIL " .. msg) end end
local bones = {}
for _, b in Models.cat.bones do bones[b[1]] = b end
local times = {}
for i = 0, 40 do times[i + 1] = string.format("%.3f", 5 + i * 0.07) end
local moved = {}
for _, anim in { "idle", "walk", "sit", "sleep", "purr", "hiss" } do
	local r = process.exec("../bin/lune", { "run", "tools/pose", "cat", anim, table.concat(times, ","), '{"Speed":' .. (anim == "walk" and 4.5 or 0) .. "}" })
	check(r.ok, anim .. " runs: " .. string.sub(r.stderr, 1, 200))
	if r.ok then
		local out = serde.decode("json", r.stdout)
		local lo, hi, range = 9, -9, 0
		local first = out[1]
		for _, w in out do
			for _, q in { "PawFR", "PawFL", "PawBR", "PawBL" } do
				local y = w[q][2] - 0.085
				lo, hi = math.min(lo, y), math.max(hi, y)
				range = math.max(range, math.abs(w[q][3] - first[q][3]))
			end
			for i, b in Models.cat.bones do -- distance from the parent stays what it was built, apart from the leg sliding in its socket
				if b[2] then
					local p, q = bones[b[2]], w[b[2]]
					local a = math.sqrt((b[3] - p[3]) ^ 2 + (b[4] - p[4]) ^ 2 + (b[5] - p[5]) ^ 2)
					local c = math.sqrt((w[b[1]][1] - q[1]) ^ 2 + (w[b[1]][2] - q[2]) ^ 2 + (w[b[1]][3] - q[3]) ^ 2)
					if b[2] ~= "Root" then check(math.abs(a - c) < 0.41, anim .. " joint " .. b[1] .. " open by " .. math.abs(a - c)) end
				end
			end
		end
		check(lo > -0.03, anim .. " paw sinks to " .. lo)
		check(hi < (anim == "walk" and 0.2 or 0.03), anim .. " paw floats at " .. hi)
		if anim == "walk" then check(range > 0.3, "walk takes steps: " .. range) end
		local d = 0
		for _, w in out do for k, c in w do for i = 1, 12 do d = math.max(d, math.abs(c[i] - first[k][i])) end end end
		check(d > 0.02, anim .. " is not a statue: " .. d)
		moved[anim] = string.format("%.2f", d)
	end
end
print("away_cat: " .. (n - fails) .. "/" .. n .. " passed, movement " .. serde.encode("json", moved))
if fails > 0 then process.exit(1) end
