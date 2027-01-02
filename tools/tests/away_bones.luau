--!nocheck
-- lune run tools/tests/away_bones : client/SkinRig and client/BeastRig place a bone by (fixed half) * (its pose). Here against the long way round they used until 2 Jan, on real skeletons in real movements. First: python3 tools/folk_bones.py. Owner: front.
local fs, R, process, luau = require("@lune/fs"), require("@lune/roblox"), require("@lune/process"), require("@lune/luau")
local Pose = require("../folk_pose")
local CF = R.CFrame
local HALF = CF.Angles(0, math.pi, 0)
local n, bad, worst = 0, 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 print("FAIL " .. m) end end
local function apply(file, name) -- the function itself, out of the file
	local src = fs.readFile(file)
	local a = string.find(src, "function " .. name .. ":apply", 1, true)
	local b = select(2, string.find(src, "\nend\n", a, true))
	local body = string.gsub(string.sub(src, a, b), "function " .. name .. ":apply%(root%)", "return function(self, root)")
	return luau.load(body, { debugName = file, environment = setmetatable({ CF = CF.new, CFrame = CF, HALF = HALF, ID = CF.identity, Rig = { apply = function() end } }, { __index = getfenv() }) })()
end
local new = { SkinRig = apply("src/client/SkinRig.luau", "SkinRig"), BeastRig = apply("src/client/BeastRig.luau", "Beast") }
local function long(bones, w, base) local r = {} for _, q in bones do if w[q.name] then r[q.name] = ((if q.parent then w[q.parent] else base) * q.rest):Inverse() * w[q.name] end end return r end
local function far(a, b) local x, y, m = { a:GetComponents() }, { b:GetComponents() }, 0 for i = 1, 12 do m = math.max(m, math.abs(x[i] - y[i])) end return m end
local told, all, tl, tn = 0, 0, 0, 0
for kind, fn in new do for who, scale in { mate1 = 1, wat = 1, nib = 0.9, brack = 1.15, granny = 1 } do
	local P = Pose.new(who, { seed = 5 })
	local d, bones = P.rig.d, {}
	for k, name in d.order do
		local b = d.bones[name]
		table.insert(bones, { name = name, parent = b.parent, rest = (if k == 1 then CF.Angles(0.1, 0.4, -0.2) else CF.identity) * CF.new(b.off.Position * scale), b = {} }) -- the importer may turn the first bone
	end
	local w = {}
	local self = { d = d, scale = scale, bones = bones, base = {}, world = w, pose = nil, coarse = false, solve = function() end }
	for _, act in { "idle", "walk", "wave", "tradeshake", "laugh" } do
		P.s.speed = if act == "walk" then 4 else 0
		P:play(act)
		for f = 1, 40 do
			P:step(1 / 30)
			local root = CF.new(f, 1, -f) * CF.Angles(0, f * 0.1, 0)
			for _, name in d.order do local b = d.bones[name] local p = P.rig.pose[name] local base = (b.parent and w[b.parent] or root) * CF.new(b.off.Position * scale) w[name] = p and base * p or base end
			self.pose = P.rig.pose
			local c = os.clock() local want = long(bones, w, root * HALF) tl += os.clock() - c
			for _, q in bones do q.was = q.b.Transform end
			c = os.clock() fn(self, root) tn += os.clock() - c
			for _, q in bones do
				local e = if q.b.Transform then far(q.b.Transform, want[q.name]) else 9
				worst = math.max(worst, e)
				all += 1
				if rawequal(q.was, q.b.Transform) then told += 1 end
				if e > 2e-4 then ok(false, `{kind} {who} {act}: {q.name} is {e} off`) return process.exit(1) end
			end
			ok(far(self.base.CFrame, root * HALF) < 1e-4, "the body stands where he stands")
		end
	end
end end
ok(all > 50000, "enough bones looked at")
print(string.format("  %d bones, the worst %.6f off; %.0f%% had not moved and were left alone; the long way %.2f s, now %.2f s", all, worst, told / all * 100, tl, tn))
print(if bad == 0 then `away_bones: all good, {n} checks` else `away_bones: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
