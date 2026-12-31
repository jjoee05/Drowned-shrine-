--!nocheck
-- lune run tools/tests/away_touch [kind] : do the hands at the bench really hold things? A robot plays every task; at every tenth frame each finger (as capsules) is measured against every solid thread, ball, tool handle and the wand.
-- cut = how deep flesh goes into something solid; far = how far the nearest thing is from the thumb's pad of a hand that should hold something. Units: one hand is about 1.9 long. Owner: hands and interface chat.
local fs, luau, R, process, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process"), require("@lune/serde")
local Bots = require("./play_bots")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local V3, CF = R.Vector3.new, R.CFrame.new
local Play, Walk, Bones, HP = load("CraftPlay"), load("CraftWalk"), load("HandBones"), load("HandPose")
Bots.Play = Play
local w = Walk.new(CF(), CF(94, 2, 3), 4)
local STEP = { carve = "carve", catch = "core", tug = "core", weave = "core", charm = "core", rebirth = "core", heart = "core", dip = "bind", amber = "bind", spiral = "bind", brand = "bind", collar = "bind", silver = "bind" }
local CORE = { tug = "whisker", weave = "unicorn", charm = "serpent", rebirth = "phoenix", heart = "dragon", catch = "feather" }
local LIMIT = tonumber(process.env.CUT) or 0.075
-- handles of tools: a stick in the tool's own frame { from, to, radius }
local ROD = { hammer = { V3(0, 0, 0.5), V3(0, 0, -0.95), 0.05 }, iron = { V3(0, 0, 0), V3(0, -1.5, 0), 0.055 }, gouge = { V3(0, 0, 0.6), V3(0, 0, -0.4), 0.075 } }
local sk = HP.skin(Walk.WAND)
local function seg(p, a, b) -- nearest point of a..b to p
	local d = b - a
	local l = d:Dot(d)
	return a + d * math.clamp(if l > 0 then (p - a):Dot(d) / l else 0, 0, 1)
end
local bad, worstAll, where = 0, 0, ""
local only = process.args[1]
for k in string.gmatch(process.env.OFF or "", "%a+") do load("HandLife").TUNE[k] = 0 end -- to find out which part of HandLife does it
for _, kind in { "carve", "catch", "tug", "weave", "charm", "rebirth", "heart", "dip", "amber", "spiral", "brand", "collar", "silver", "candles", "mend", "stitch", "grow", "cups", "birds", "stars", "surge" } do
	if only and only ~= kind then continue end
	local step = STEP[kind] or "flick"
	local ok, err = pcall(function()
		local g = Play.new(kind, { walk = w, level = 5, core = CORE[kind] or "phoenix", color = "#ff8a3c", seed = 5 })
		local bot = Bots.new(1, "stick", 3)
		local base, n = w:at(Play.HOLD[step]), 0
		local life = load("HandLife").new(4)
		local cut, what, at, who, sum, count, transit = 0, "", 0, "", 0, 0, 0 -- transit: while the hand flies from one place to another, a fifth of a second: said, not judged
		while g.t < 40 and not g.done do
			g:step(1 / 60, bot(g, 1 / 60))
			n += 1
			local o = table.clone(base)
			o.props = table.clone(base.props)
			o = life:step(1 / 60, Play.show(w, o, g:picture())) -- as client/CraftStage draws it: with the weight of the hand
			if n % 10 ~= 0 then continue end
			local things = {}
			for _, e in o.extra do
				if e.fire or (e.tr or 0) > 0.2 or not e.size or e.neon and (e.k == "ball" or e.size.X < e.size.Y) or e.skin == "linen" or e.k == "cyl" and (e.size.X < 0.32 or e.size.Y < 0.06) then continue end -- light is not a thing
				if e.k == "cyl" then
					local h = e.cf.RightVector * e.size.X / 2
					table.insert(things, { a = (e.cf.Position - h) / 4, b = (e.cf.Position + h) / 4, r = math.min(e.size.Y, e.size.Z) / 8, n = "thread " .. string.format("r%.3f l%.2f %s", math.min(e.size.Y, e.size.Z) / 8, e.size.X / 4, if typeof(e.color) == "string" then e.color else "") .. tostring(e.skin or e.wood or "") })
				elseif e.k == "ball" and e.size.X > 0.2 then table.insert(things, { a = e.cf.Position / 4, b = e.cf.Position / 4, r = e.size.X / 8, n = "ball" }) end
			end
			for name, q in ROD do
				local p = o.props[name]
				if p and p.cf then table.insert(things, { a = (p.cf * (q[1] * 4)) / 4, b = (p.cf * (q[2] * 4)) / 4, r = q[3], n = name }) end
			end
			local wand = o.props.wand and not o.turn and o.props.wand.cf
			for _, side in { "right", "left" } do
				local h = o[side]
				if not h then continue end
				local hand = CF(h.wrist.Position / 4) * h.pose.Hand.Rotation
				local m = if side == "left" then -1 else 1
				for i, f in Bones do
					local c = hand
					for k = 1, 3 do
						local from = if k == 1 then f.at[1] else f.at[k] - f.at[k - 1]
						c = c * CF(from.X * m, from.Y, from.Z) * h.pose[f.name .. k]
						local d = f.at[k + 1] - f.at[k]
						d = V3(d.X * m, d.Y, d.Z)
						for u = 0.15, 1, 0.28 do
							local p = c * (d * u)
							local r = f.r[k] + (f.r[k + 1] - f.r[k]) * u
							for _, T in things do
								local deep = r + T.r - (p - seg(p, T.a, T.b)).Magnitude
								if life[side].travel then transit = math.max(transit, deep) elseif deep > cut then cut, what, at, who = deep, T.n, g.t, side .. " " .. f.name .. k where = tostring(hand.Position) .. " finger " .. tostring(p) .. " thing " .. tostring(T.a) .. " .. " .. tostring(T.b) end
							end
							if wand then
								local q = CF(wand.Position / 4) * wand.Rotation
								local l = q:PointToObjectSpace(p)
								if l.Z < 0.6 and l.Z > -2.8 then
									local deep = r + HP.radius(sk, l.Z, math.atan2(l.Y, l.X)) - math.sqrt(l.X ^ 2 + l.Y ^ 2)
									deep -= 0.03 -- the capsules are fuller than the thumb: away_hands measures the real mesh on the wand
									if life[side].travel then transit = math.max(transit, deep) elseif deep > cut then cut, what, at, who = deep, "wand", g.t, side .. " " .. f.name .. k end
								end
							end
						end
					end
				end
			end
		end
		worstAll = math.max(worstAll, cut)
		local LIMIT = if kind == "weave" then 0.1 else LIMIT -- a hair brushes the fingers it passes
		if cut > LIMIT then bad += 1 end
		print(string.format("%s %-8s cut %.3f  %s in %s at %.1f s  (on its way %.3f) %s", if cut > LIMIT then "FAIL" else "    ", kind, cut, who, what, at, transit, process.env.WHERE and where or ""))
	end)
	if not ok then bad += 1 print("FAIL " .. kind .. " " .. tostring(err)) end
end
print(if bad == 0 then "away_touch: all good" else "away_touch: " .. bad .. " tasks cut")
if bad > 0 then process.exit(1) end
