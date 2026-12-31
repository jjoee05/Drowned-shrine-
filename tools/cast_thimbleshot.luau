--!nocheck
-- lune run tools/cast_thimbleshot <in.json> <out.json> : Mags and her three thimbles (Shared/Cups) for tools/folk_film.mjs --pose tools/cast_thimbleshot. in = [{who, times, seed, round, pick?}]. Owner: cast
local fs, serde, process, R = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox")
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local Pose = require("./folk_pose")
local Cups = require("../src/shared/Cups")
local ring = { { 0.0, 0.31 }, { 0.10, 0.33 }, { 0.14, 0.30 }, { 0.42, 0.25 }, { 0.52, 0.19 }, { 0.57, 0.0 } }
local function lathe(s)
	local p = {}
	local function at(i, a) return { ring[i][2] * s * math.cos(a), ring[i][1] * s, ring[i][2] * s * math.sin(a) } end
	for i = 1, #ring - 1 do for j = 0, 23 do
		local a, b = j * math.pi / 12, (j + 1) * math.pi / 12
		for _, q in { at(i, a), at(i + 1, a), at(i + 1, b), at(i, a), at(i + 1, b), at(i, b) } do for _, n in q do table.insert(p, n) end end
	end end
	return p
end
local shape, all = lathe(1.08), {}
for _, q in serde.decode("json", fs.readFile(process.args[1])) do
	local P = Pose.new(q.who, q)
	P.s.lookAt = V3(0, 5, -7)
	P:play("idle")
	for _ = 1, 60 do P:step(1 / 60) end
	P:play("weave")
	local plan, t, frames = Cups.plan(q.seed, q.round), 0, {}
	for _, want in q.times do
		while t < want do P:step(1 / 60) t += 1 / 60 end
		local w, out = P:solve(), {}
		for k = 1, 3 do
			local x, y, z, tip = Cups.at(plan, k, t)
			local up = Cups.lift(plan, k, t, math.floor(x + 2.5))
			local at = CF(0, 3.35, -1.75) * CF(-x * 0.95, y, -z)
			table.insert(out, { c = { (at * CF(0, up * 0.72, 0) * A(-up * 0.55, 0, tip)):GetComponents() }, k = "#d9a648", p = shape })
			if k == plan.start and up > 0.05 then table.insert(out, { c = { (at * CF(0, 0.2, 0)):GetComponents() }, z = { 0.16, 0.16, 0.16 }, k = "#fff0b0" }) end
		end
		local f = { _things = out }
		for n, c in w do f[n] = { c:GetComponents() } end
		table.insert(frames, f)
	end
	table.insert(all, frames)
end
fs.writeFile(process.args[2], serde.encode("json", all))
