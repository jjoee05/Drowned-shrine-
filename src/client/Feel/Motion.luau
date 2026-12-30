--!nonstrict
-- HOW A HAND GETS FROM POSE TO POSE. Feel/Poses says where the hand is at each key; this makes it an arm. Owner: hands. Pure: no Roblox services, so tools/feel_pose.luau shows exactly this.
-- Jamie, 30 Dec: "The animations look terrible". What was wrong: every number of a pose went from key to key together, in a straight line, and changed speed at each key.
--   Motion.track(Poses, keys, dur, t, base, abs, out)   as Poses.track, but one curve through all the keys (no corner at a key, so the hand travels in bows), and the arm goes first, then the hand, then the wrist, then the fingers one by one
--   local m = Motion.new() ; m:step(cur, goal, dt, busy)   the last bit to the goal: springs; the wrist swings a little too far and settles
local Motion = {}
Motion.__index = Motion
-- when each part of the arm hears about it, seconds: the shoulder, the turn of the hand, the wrist. Fingers from the first to the last
local LATE = { 0, 0, 0, 0.024, 0.028, 0.03, 0.058, 0.062, 0.055 }
local FINGER = { 0.012, 0.02, 0.028, 0.038, 0.05 }
local function late(i)
	if i <= 9 then return LATE[i] end
	local j = math.floor((i - 10) / 2) + 1 -- Thumb1 Thumb2, then three joints a finger
	return if j <= 2 then FINGER[1] else FINGER[2 + math.floor((j - 3) / 3)]
end
-- one number through its keys: a cubic that never leaves the span of its two keys except where the key asks for it (ease "snap")
local function at(T, P, S, i, t)
	local n = #T
	if t <= T[1] then return P[1][i] end
	if t >= T[n] then return P[n][i] end
	local a = 1
	while T[a + 1] <= t do a += 1 end
	local b = a + 1
	local h = T[b] - T[a]
	local k = (t - T[a]) / h
	local pa, pb = P[a][i], P[b][i]
	local d = (pb - pa) / h
	local function slope(j) -- how fast it goes through key j: not at all where it turns back
		if j <= 1 or j >= n then return 0 end
		local l, r = (P[j][i] - P[j - 1][i]) / (T[j] - T[j - 1]), (P[j + 1][i] - P[j][i]) / (T[j + 1] - T[j])
		if l * r <= 0 then return 0 end
		return 2 * l * r / (l + r)
	end
	local ma, mb = slope(a), slope(b)
	local e = S[b]
	if e == "in" then -- a blow: it gathers, and is at its fastest just before it lands
		k = k * k * (1.55 - 0.55 * k)
		ma *= 0.4
		mb = math.max(math.abs(mb), math.abs(d) * 0.35) * math.sign(d)
	elseif e == "out" then k = 1 - (1 - k) ^ 1.7
	elseif e == "snap" then
		local s = k - 1
		return pa + (pb - pa) * (1 + 2.4 * s ^ 3 + 1.4 * s ^ 2)
	end
	local k2, k3 = k * k, k * k * k
	return (2 * k3 - 3 * k2 + 1) * pa + (k3 - 2 * k2 + k) * h * ma + (3 * k2 - 2 * k3) * pb + (k3 - k2) * h * mb
end
function Motion.track(Poses, keys, dur, t, base, abs, out, firm) -- firm 0..1: a wrist held stiff by both hands on a heavy thing comes with the arm
	local loose = 1 - (firm or 0)
	out = out or table.create(Poses.count)
	local T, P, S = { 0 }, { base }, { "soft" }
	for _, key in keys do
		local p = Poses.resolve(key, base, abs)
		if key[1] <= 0 then P[1] = p else table.insert(T, key[1]) table.insert(P, p) table.insert(S, key.ease or "soft") end
	end
	if T[#T] < dur then table.insert(T, dur) table.insert(P, base) table.insert(S, "soft") end
	for i = 1, Poses.count do out[i] = at(T, P, S, i, t - late(i) * loose) end
	return out
end
function Motion.new() return setmetatable({ v = {} }, Motion) end
function Motion:step(cur, goal, dt, busy)
	local v = self.v
	local n = math.max(1, math.ceil(dt * 150))
	local d = dt / n
	for i = 1, #goal do
		if i <= 9 then
			-- how quick, and how much it swings over: the arm hardly, the wrist plainly
			local w = if busy then (if i <= 3 then 46 elseif i <= 6 then 40 else 31) else (if i <= 3 then 15 elseif i <= 6 then 13 else 10.5)
			local z = if i <= 3 then 0.86 elseif i <= 6 then 0.66 else 0.46
			local x, u, g = cur[i], v[i] or 0, goal[i]
			for _ = 1, n do
				u += ((g - x) * w * w - 2 * z * w * u) * d
				x += u * d
			end
			cur[i], v[i] = x, u
		else
			local rate = (if busy then 34 else 12) * (1 - (i - 10) * 0.012)
			cur[i] += (goal[i] - cur[i]) * (1 - math.exp(-rate * dt))
		end
	end
	return cur
end
return Motion
