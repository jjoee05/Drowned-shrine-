--!strict
-- NIB'S JARS (31 Dec): in the evening, when the shop has shut, the sweep stands in the Lane with a crate of other people's jam jars and throws them up for whoever wants to shoot. Owner: day. Pure: when each one goes up, how it flies, what it comes to.
-- Half a minute, nobody has to, and it is the one place where one learns to aim before the night does the teaching. Server: server/DayJars. Test: tools/tests/day_kinds
local J = { G = 13.5, FROM = Vector3.new(12.2, 5.2, -20.5), NIB = Vector3.new(13.4, 0, -20.6), LAST = 3.6 }
-- the round: { t = when, gold = worth three }. One at a time, then two, then handfuls
J.WAVES = { { 1, 1.7 }, { 1, 1.7 }, { 1, 1.6 }, { 1, 1.5 }, { 1, 1.4 }, { 1, 2.2 }, { 2, 2.5 }, { 2, 2.4 }, { 2, 2.3 }, { 2, 2.8 }, { 3, 2.8 }, { 4, 0 } }
function J.plan(): { { t: number, gold: boolean } }
	local l, t, n = {}, 1.2, 0
	for _, w in J.WAVES do
		for k = 1, w[1] do
			n += 1
			table.insert(l, { t = t + (k - 1) * 0.28, gold = n % 6 == 0 })
		end
		t += w[2]
	end
	return l
end
function J.most(): number local n = 0 for _, q in J.plan() do n += if q.gold then 3 else 1 end return n end
-- a throw: a, b, c in 0..1 are dice. gold goes higher and is gone sooner
function J.throw(a: number, b: number, c: number, gold: boolean): Vector3
	local up = if gold then 17.5 + 1.5 * a else 13 + 3.5 * a
	local fly = (up + math.sqrt(up * up + 2 * J.G * J.FROM.Y)) / J.G
	return Vector3.new(-(12 + 13 * b) / fly, up, (-3.5 + 7 * c) / fly)
end
function J.at(v: Vector3, t: number): Vector3 return J.FROM + v * t - Vector3.new(0, 0.5 * J.G * t * t, 0) end
J.MEDAL = { { name = "bronze", need = 0.3, pay = 0.12 }, { name = "silver", need = 0.55, pay = 0.22 }, { name = "gold", need = 0.8, pay = 0.4 } }
function J.medal(score: number): number
	local n = 0
	for i, m in J.MEDAL do if score >= math.ceil(m.need * J.most()) then n = i end end
	return n
end
return J
