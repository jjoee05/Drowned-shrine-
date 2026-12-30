--!nocheck
-- lune run tools/motion_check [kind] : how the hands of the bench's games MOVE (not where they are). A robot plays each task at 60 frames a second.
--   stiff = share of the moving time in which the wrist turns less than 6 degrees a second (a hand slid about like a stamp)   snap = the hardest start or stop, in hand lengths / s²   dead = share of the time in which nothing in the hand moves
-- Owner: hands. LIFE=1 puts Shared/HandLife on top, as client/CraftStage does.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local Bots = require("./tests/play_bots")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local Play, Walk = load("CraftPlay"), load("CraftWalk")
Bots.Play = Play
if process.env.PINCH then print(Walk.util.PINCH.Position) end
local Life = process.env.LIFE and load("HandLife")
local m = {}
for _, k in serde.decode("json", fs.readFile("build/maps/Workroom.json")).markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local w = Walk.new(m.Origin, m.WandRest, 4)
local CORE = { tug = "whisker_x", weave = "unicorn", charm = "serpent", rebirth = "phoenix", heart = "dragon_pale" }
local function turn(a, b) local q = a:Inverse() * b local _, r = q:ToAxisAngle() return math.deg(math.abs(r)) end
local kinds = { "catch", "tug", "weave", "charm", "rebirth", "heart", "dip", "amber", "collar", "spiral", "brand", "silver", "candles", "mend", "stitch", "grow", "cups", "birds", "stars", "surge" }
local all = { 0, 0, 0, 0 }
for _, kind in kinds do
	if process.args[1] and process.args[1] ~= kind then continue end
	local g = Play.new(kind, { walk = w, level = 3, core = CORE[kind] or "feather", color = "#ff8a3c", seed = 6 })
	local bot = Bots.new(0.9, "stick", 4)
	local life = Life and Life.new(4)
	local pops, pop = 0, 0
	local last, lv, n, moving, stiff, dead, snap, gap = {}, {}, 0, 0, 0, 0, 0, 0
	while not g.done and g.t < 40 do
		g:step(1 / 60, bot(g, 1 / 60))
		local o = Play.show(w, { props = {}, flames = {} }, g:picture())
		if life then life:step(1 / 60, o) end
		for _, side in { "right", "left" } do
			local h, p = o[side], last[side]
			if h and p then
				n += 1
				local v = (h.wrist.Position - p.wrist.Position) * 60 / 4
				local t = turn(p.wrist * p.pose.Hand, h.wrist * h.pose.Hand) * 60
				local f = 0
				for b, c in h.pose do if p.pose[b] and b ~= "Hand" and b ~= "Forearm" then f = math.max(f, turn(p.pose[b], c) * 60) end end
				if f > 1200 then pops += 1 end
				pop = math.max(pop, f / 60)
				if v.Magnitude > 0.15 then moving += 1 if t < 6 then stiff += 1 end end
				if v.Magnitude < 0.004 and t < 0.3 and f < 0.3 then dead += 1 end
				if lv[side] then local a = (v - lv[side]).Magnitude * 60 if a > snap then snap, gap = a, g.t end end
				lv[side] = v
			else lv[side] = nil end
			last[side] = h
		end
	end
	print(string.format("%-8s stiff %3.0f%%  dead %3.0f%%  snap %5.0f at %4.1f  fingers pop %3d times, worst %3.0f deg in a frame  (%d s)", kind, 100 * stiff / math.max(1, moving), 100 * dead / math.max(1, n), snap, gap, pops, pop, g.t))
	all[1] += stiff all[2] += moving all[3] += dead all[4] += n
end
print(string.format("ALL      stiff %3.0f%%  dead %3.0f%%", 100 * all[1] / math.max(1, all[2]), 100 * all[3] / math.max(1, all[4])))
