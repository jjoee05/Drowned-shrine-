--!nocheck
-- lune run tools/tests/away_wonder : every magic at every rarity, whole and wrong: nothing lost, nothing endless, no quick flashes, over the counter where it can be seen; and what the queue pays for it. Owner: day.
local R, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local W = luau.load(fs.readFile("src/shared/DayWonder.luau"), { debugName = "DayWonder", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local Items, Models = require("../../src/shared/Items"), require("../../src/shared/gen/Models")
local bad = 0
local function check(ok, m) if not ok then bad += 1 if bad < 15 then print("  FAIL " .. m) end end end
for id, m in Items.materials do if m.kind == "core" and id ~= "none" and id ~= "string" then check(W.kind(id) ~= "none", id .. " has no magic of its own") end end
local most = 0
for kind in W.make do
	local last = 0
	for r = 1, 7 do for _, wrong in { false, true } do for _, few in { false, true } do
		local s = W.new({ kind = kind, r = r, wrong = wrong, few = few, seed = r })
		local tag = `{kind} {r}{if wrong then " wrong" else ""}`
		check(s.long <= 9.1 and s.long >= 1.5, tag .. " lasts " .. s.long)
		if not wrong and not few then check(s.long >= last, tag .. " is shorter than a plainer one") last = s.long most = math.max(most, s.n) end
		check(s.n <= (if few then 240 else 330), tag .. ": " .. s.n .. " pieces")
		local out, seen, was, lit, flash = {}, 0, nil, 0, -9
		for k = 0, math.floor(s.long * 30) do
			local t = k / 30
			s:at(t, out)
			s.now = out
			local up = 0
			for i = 1, s.n do
				local o = out[i]
				local p = o and o.cf.Position
				if not o or p.X ~= p.X or p.Y ~= p.Y or o.k ~= o.k or o.k < -0.001 or o.k > 3 or o.k > 0.01 and (p.Magnitude > 45 or p.Y < -0.1) then check(false, `{tag}: piece {i} at {t}: {o and o.k} {p}`) break end
				if o.k > 0.05 and p.Y > 3.4 and p.Y < 9.5 then up += 1 end
			end
			seen = math.max(seen, up)
			local at, b, range = s:light(t)
			check(at.X == at.X and b == b and b >= 0 and b < 16 and range < 40, tag .. ": light " .. b)
			if was and b > was * 1.6 and b - was > 1.2 then check(t - flash > 0.5 or t - flash < 0.12, tag .. ": two flashes within half a second") flash = t end -- a rise over several frames is one flash
			was = b
			check(s:dim(t) >= 0 and s:dim(t) <= 1 and s:jump(t) <= 1.2, tag .. ": dim or jump")
		end
		check(seen >= math.min(8, s.n * 0.25), tag .. ": only " .. seen .. " pieces above the counter")
		for _, p in s.pieces do
			if p.model then
				local ok = false
				for _, q in Models[p.model] and Models[p.model].pieces or {} do if q.id == p.id then ok = true end end
				if not ok then check(false, tag .. ": no piece " .. p.model .. "/" .. p.id) break end
			end
		end
	end end end
end
print("  most pieces at once " .. most)
-- who comes: always somewhere, never through the customer's head, in moves its own Anim knows, there in the middle and gone at the end
local B = luau.load(fs.readFile("src/shared/DayBeast.luau"), { debugName = "DayBeast", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
for kind, who in B.WHO do
	local text = fs.readFile("src/client/Anim/" .. who.name .. ".luau")
	for r = 1, 7 do for _, side in { 1, -1 } do
		local s = W.new({ kind = kind, r = r, seed = r })
		local b = B.new(kind, r, s.long, side)
		check((b ~= nil) == (r >= who.from), kind .. r .. ": comes or not")
		if not b then continue end
		local best, last = 0, nil
		for k = 0, math.floor(s.long * 30) do
			local t = k / 30
			local q = b:at(t)
			local p = q.cf.Position
			local lp, lb = b:lamp(t)
			check(p.X == p.X and p.Magnitude < 40 and q.see >= 0 and q.see <= 1 and lp.X == lp.X and lb <= 2.5, `{kind} {r}: lost at {t}`)
			check(not last or (p - last).Magnitude < 1.6, `{kind} {r}: jumps at {t}`)
			check(string.find(text, q.anim, 1, true) ~= nil, kind .. ": does not know " .. q.anim)
			best, last = math.max(best, q.see), p
		end
		check(best > 0.98 and b:at(s.long).see < 0.02, `{kind} {r}: seen {best}, left behind {b:at(s.long).see}`)
	end end
end
-- the server: a rare one pays, and nobody walks off in the middle
local w = require("./mock").new({ seed = 2, modules = {}, quiet = true })
w.boot()
local p = w.join("Ada")
w.run(3)
local S, E, X = w.require("src/server/State.luau"), w.require("src/server/Economy.luau"), w.require("src/server/DayWonder.luau")
E.fresh()
S.data.phase = "Day"
local actor = w.require("src/server/Cast.luau").spawn("ambrose", R.CFrame.new(0, 0, 0))
for r, want in { [1] = 0, [3] = 1, [5] = 1 } do
	local c = S.data.coins
	w.task.spawn(function() X.play(p, actor, { core = "phoenix", rarity = r }, 0.8, {}) end)
	w.run(0.2)
	check(X.left() > 2, "the customer would walk off")
	w.run(12)
	check(S.data.wonder and S.data.wonder.r == r, "nobody was told")
	check((if S.data.coins > c then 1 else 0) == want, `rarity {r} paid {S.data.coins - c}`)
	check(X.left() == 0, "it never ends")
end
local c = S.data.coins
w.task.spawn(function() X.play(p, actor, { core = "phoenix", rarity = 7 }, 0.1, {}) end)
w.run(12)
check(S.data.coins == c and S.data.wonder.wrong, "they paid for a wrong one")
print(if bad == 0 then "away_wonder: all good" else "away_wonder: " .. bad .. " FAILED")
if bad > 0 then require("@lune/process").exit(1) end
