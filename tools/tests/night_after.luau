--!nocheck
-- lune run tools/tests/night_after [write] : what the nights leave behind (server/Stroll.after), on the REAL maps: what changes, that the way stays safe to walk, and that a night gets its place back exactly. write = build/maps/*.json as it then looks, for a picture
local fs, process, R, serde = require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde")
local Mock = require("./mock")
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
local w = Mock.new({ seed = 2, quiet = true })
w.env.CFrame = R.CFrame
local S = w.require("src/server/Stroll.luau")
for _, e in { { "oak", "Area_oak" }, { "bridge", "Area_bridge" } } do
	local map = R.deserializeModel(fs.readFile("build/maps/" .. e[2] .. ".rbxm"))[1]
	local was, solids = {}, 0
	local function val(p) local c, t = p.CanCollide, p.Transparency return c, t, p.CFrame end
	for _, p in map:GetDescendants() do if p:IsA("BasePart") then local c, t, cf = val(p) was[p] = { c, t, cf } end end
	local undo = S.after[e[1]](map, { missions = { [e[1]] = { n = 1 } } })
	check(type(undo) == "function", e[1] .. ": something has changed")
	local moved, gone, loose = 0, 0, 0
	for p, q in was do
		local c, t, cf = val(p)
		if cf ~= q[3] then moved += 1 check((cf.Position - q[3].Position).Magnitude < 1.2, p.Name .. " stays in its place") end
		if t ~= q[2] then if t >= 1 then gone += 1 end end
		if c ~= q[1] then loose += 1 end
	end
	print(`   {e[1]}: {moved} turned, {gone} gone, {loose} no longer in the way`)
	if e[1] == "oak" then
		check(gone > 20 and moved == 0 and loose >= 1, "the tree is gone and one may walk where it stood")
		local st = map:FindFirstChild("Prop_night_oak", true)
		for _, k in { "stump", "roots", "stump_end" } do local p = st:FindFirstChild(k, true) check(p and p.Transparency == 0, k .. " is there") end
	else
		check(moved >= 8 and gone >= 2 and gone <= 8 and loose == 0, "nearly every plank, and what the feet stand on is whole")
	end
	if process.args[1] == "write" then
		local f = "build/maps/" .. e[2] .. ".json"
		local j = serde.decode("json", fs.readFile(f))
		local at = {}
		for p, q in was do
			local _, t, cf = val(p)
			if cf ~= q[3] or t ~= q[2] then at[string.format("%.1f,%.1f,%.1f", q[3].X, q[3].Y, q[3].Z)] = { t, cf } end
		end
		local out = {}
		for _, p in j.parts do
			local h = at[string.format("%.1f,%.1f,%.1f", p.c[1], p.c[2], p.c[3])]
			if h then p.t = h[1] p.c = { h[2]:GetComponents() } end
			if p.t < 1 then table.insert(out, p) end
		end
		j.parts = out
		fs.writeFile(f, serde.encode("json", j))
	end
	undo()
	for p, q in was do local c, t, cf = val(p) check(c == q[1] and t == q[2] and cf == q[3], p.Name .. " is as it was") end
end
print(`night_after: {n} checks, {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 then 0 else 1)
