--!nocheck
-- lune run tools/tests/wands_duel [rounds] : every kind against every other in the ring of the Guild Hall, by the rules of server/Combat and server/HallDuel (what a blow takes, wards, parries, breath, how long a spell flies there),
-- played by two people who aim, block, step aside and miss. Prints who wins too often. Pure: no server. Owner: wands.
local process = require("@lune/process")
local Items, Arts, WandMath = require("../../src/shared/Items"), require("../../src/shared/WandArts"), require("../../src/shared/WandMath")
local N = tonumber(process.args[1]) or 120
local seed = 11
local function rnd() seed = seed * 48271 % 2147483647 return seed / 2147483647 end
-- server/Combat.TUNE, as far as the ring knows it
local T = { maxHit = 36, perfect = 1.4, breakTime = 2.4, drain = 0.07, back = 0.24, wait = 0.9, lightCost = 0.018, chargeMul = 2.7, dodge = 0.36, dodgeGap = 0.85, mercy = 0.3 }
local function wand(kind, grade)
	local q = Items.pattern[kind]
	local d = WandMath.preview({ wood = q.home.wood, core = q.home.core, rune = "leaf", pattern = kind })
	return { wood = q.home.wood, core = q.home.core, rune = "none", pattern = kind, grade = grade, temper = d.temper, aff = d.aff }
end
local DT = 0.05
-- skill 0..1: how often he blocks what he sees coming, steps out of slow things, lets go in the flash, keeps the distance that suits his wand
local function side(kind, grade, skill)
	local w = wand(kind, grade)
	local a = Arts.of(w)
	local L, H = a.light, a.heavy
	local reach = math.min((L.fan and L.fan.r or L.reach or 60), 60)
	return { kind = kind, a = a, st = a.stats, L = L, H = H, ward = a.ward, skill = skill, grade = grade, hp = 100, focus = 1, next = 0.3 + rnd() * 0.5, beat = 0, wardT = nil, wardOff = -9, broken = -9, mercy = -9, dodgeT = -9, outT = -9, want = if reach < 20 then reach * 0.7 elseif L.lob then 17 elseif L.volley and L.volley.cross then 20 elseif L.volley then 10 else 15, pools = {}, plant = nil, charge = nil }
end
local function round(A, B)
	local S, air, dist, t = { A, B }, {}, 20, 0
	while t < 60 and A.hp > 0 and B.hp > 0 do
		t += DT
		-- each goes where his wand is good; they pull at the distance between them
		local pull = 0
		for i, s in S do pull += math.clamp(s.want - dist, -1, 1) * (if s.want < 11 then 2.3 else 1) * -- who must come close, comes: the ring is ten paces to its edge and nobody runs backwards as fast as forwards
			 (if t < (s.still or -9) then 0 elseif t < (s.slow or -9) then 0.45 elseif s.wardT then 0.5 elseif s.charge then 0.7 else 1) * (0.6 + 0.6 * s.skill) end
		dist = math.clamp(dist + pull * 7 * DT * 0.5 + (rnd() - 0.5) * 0.5, 4, 30)
		for i, s in S do
			local o = S[3 - i]
			local st = s.st
			-- breath
			if s.wardT then
				s.focus -= T.drain * st.drain * DT
				if s.focus <= 0 then s.focus, s.wardT, s.broken = 0, nil, t end
			elseif t - s.wardOff > T.wait then s.focus = math.min(1, s.focus + T.back * st.refill * DT) end
			for k = #s.pools, 1, -1 do -- fire under the other's feet: he walks out of it, sooner the better he is
				local q = s.pools[k]
				if t > q.till or q.left <= 0 then table.remove(s.pools, k) elseif t >= q.next then
					q.next, q.left = t + 0.5, q.left - 1
					if q.kind == "mine" then o.hp -= 9 * q.dps elseif q.slow then o.hp -= q.dps * 0.5 * Arts.RINGFIRE o.slow = t + 0.7 else o.hp -= q.dps * 0.5 * Arts.RINGFIRE end
				end
			end
			if s.plant and (t > s.plant.till or s.plant.hp <= 0 or rnd() < DT / 7) then s.plant = nil end -- and now and then they have walked round it
			-- what is coming at me?
			local near = nil
			for _, b in air do if b.to == s and (not near or b.at < near.at) then near = b end end
			if near and not near.seen and near.at - t < 0.34 then
				near.seen = true
				local long = near.fly -- a slow thing is easy to step out of
				if t - s.dodgeT > T.dodgeGap + 0.6 and t > (s.still or -9) and rnd() < s.skill * math.clamp((long - 0.3) * 0.75, 0, 0.8) then
					s.dodgeT, near.miss = near.at - 0.1, true
				elseif not s.wardT and not s.ward.plant and not near.sound and not (t < (s.still or -9)) and s.focus > 0.12 and t - s.broken > T.breakTime and rnd() < 0.25 + 0.5 * s.skill then
					local early = rnd() * (0.34 - 0.16 * s.skill) -- how much too soon it goes up
					if s.ward.notch and s.notch == 1 then s.notch = 2 end
					s.wardT, s.wardUntil = near.at - early, near.at + 0.12 + rnd() * 0.3
				end
			end
			if s.ward.plant and not s.plant and s.focus > 0.5 and rnd() < DT * (0.5 + s.skill) then
				s.focus -= s.ward.plant.cost
				s.wardOff = t
				s.plant = { hp = st.ward * s.ward.plant.soak * Arts.RINGPLANT, till = t + s.ward.plant.s }
			end
			if s.wardT and t > s.wardUntil then
				s.wardT, s.wardOff = nil, t
				if s.ward.out then s.outT = t + s.ward.out end
				s.next = math.max(s.next, t + 0.12)
			end
			-- what do I do?
			local function shoot(how, charge, perfect, beat)
				if how.root then s.still = t + how.root end
				if charge > 0 and how.spent then s.spentT = t + how.spent end
				if how.fan and dist > how.fan.r + 1.5 or how.reach and dist > how.reach then return end
				local fly = if how.fan then 0.1 else dist / (st.speed * how.speed * (1 + 0.25 * charge) * Arts.RING)
				if how.lob then fly *= 1.12 end
				local aim = math.clamp((0.72 + 0.24 * s.skill) + 0.05 * (how.size - 1) - math.max(0, fly - 0.35) * 0.3 - (if how.fan then 0 else dist * 0.003), 0.2, 0.97)
				if how.fan then aim = 0.95 end
				local opened = how.turn and s.notch == 2
				if how.turn then s.notch = 0 end
				local n = (if how.turn then (if opened then how.turn else 0.8) else 1) * how.dmg * (1 + (T.chargeMul - 1) * charge) * (if perfect then T.perfect else 1) * (if beat == 3 then Arts.THIRD else 1) * (9 + 2 * s.grade / 100) * (if charge == 0 and t < (s.spentT or -9) then Arts.SPENT else 1)
				if how.curl then aim *= 0.9 fly *= 1.05 end -- nobody helps him aim
				local q = how.volley
				for i = 1, (if q then q.n else 1) do
				local miss = rnd() > aim
				if q and q.wide and i > 1 then miss = miss or rnd() > math.clamp(1.9 / (dist * math.tan(math.rad(q.wide))), 0, 1) elseif q and q.cross then miss = miss or math.abs(q.apart * math.sin(math.pi * dist / q.cross)) > 1.9 end
				table.insert(air, { again = i > 1, to = o, from = s, at = t + fly, fly = fly, n = math.min(T.maxHit, n), miss = miss, sound = how.sound or how.under or how.round or opened, how = how, charge = charge, out = t < s.outT })
				end
			end
			if s.charge then
				if t >= s.charge.done then
					local c = s.charge
					s.charge = nil
					if s.focus >= st.cost * 0.6 then
						s.focus = math.max(0, s.focus - st.cost * (if c.perfect then 0.5 else 1))
						s.wardOff, s.beat = t, 0
						shoot(s.H, 1, c.perfect, 1)
						if c.perfect and st.perfectMend > 0 then s.hp = math.min(100, s.hp + st.perfectMend) end
						if s.H.near then s.hp = math.min(100, s.hp + s.H.mend) end
					end
					s.next = t + 1 / st.rate
				end
			elseif not s.wardT and t >= s.next then
				local far = s.L.fan and dist > s.L.fan.r + 1.5
				if s.H.turn and s.notch == 1 and not s.wardT and rnd() < 0.25 * s.skill then s.notch = 2 s.next = t + 0.25 s.wardOff = t -- up and down again, to turn the key
				elseif s.focus > st.cost + 0.25 and rnd() < (if s.H.turn then (if s.notch == 2 then 0.9 else 0.12 - 0.1 * s.skill) else 0.3) and not (s.H.fan and dist > s.H.fan.r) then
					s.charge = { done = t + 0.22 + st.charge + 0.05, perfect = rnd() < 0.15 + 0.6 * s.skill * math.min(1.3, st.perfect / 0.18) }
				elseif not far then
					s.beat = if rnd() < 0.45 + 0.5 * s.skill then s.beat % 3 + 1 else 1
					s.focus = math.clamp(s.focus - T.lightCost + (if s.beat == 3 then st.beatFocus else 0), 0, 1)
					shoot(s.L, 0, false, s.beat)
					if s.beat == 3 and s.L.mend then s.hp = math.min(100, s.hp + s.L.mend) end
					s.next = t + 1 / st.rate + 0.03 + rnd() * 0.1
				end
			end
		end
		for k = #air, 1, -1 do
			local b = air[k]
			if t >= b.at then
				table.remove(air, k)
				local s, st = b.to, b.to.st
				local landed = not b.miss
				if landed and (b.again or not (t < s.mercy)) then
					local n, res = b.n * s.a.soft * (if t < (s.litT or -9) then 1.15 else 1), "hit"
					if b.how.notch then b.from.notch = 1 end
					if b.how.sign then b.from.signed = math.min(3, (b.from.signed or 0) + 1) elseif b.how.collect then
						if (b.from.signed or 0) >= 3 then n *= b.how.collect end
						b.from.signed = 0
					end
					if b.sound then
					elseif s.plant then s.plant.hp -= n res = "ward"
					elseif s.wardT then
						if b.at - s.wardT <= 0.054 + st.parry * 0.98 and b.at >= s.wardT then
							res = "parry"
							if s.ward.ricochet then b.from.hp -= 4 end
							if s.ward.catch then b.from.next = math.max(b.from.next, t + s.ward.catch) dist = math.max(5, dist - 8) end
							s.focus = math.min(1, s.focus + 0.35)
							b.from.focus = math.max(0, b.from.focus - (if s.ward.scream then 0.45 else 0.3))
						else
							s.focus -= n / st.ward * st.drain
							if s.ward.riposte then b.from.hp -= n * s.ward.riposte end
							if s.ward.change and s.focus > 0 then s.focus = math.min(1, s.focus + s.ward.change) end
							if s.ward.dazzle then b.from.litT = t + s.ward.dazzle end
							if s.ward.spare and s.focus <= 0 and t > (s.spareT or -99) + s.ward.spare then s.focus, s.spareT = 0.3, t end
							if s.ward.clause then s.signed = math.min(3, (s.signed or 0) + 1) end
							if s.ward.dust then b.from.slow = t + s.ward.dust[2] end
							if s.focus > 0 then res = "ward" else s.focus, s.wardT, s.broken, n = 0, nil, t, n * 0.5 end
						end
					end
					if res == "hit" then
						s.hp -= n
						if b.how.tie then s.slow = t + b.how.tie[2] * 0.7 end
						if b.how.chill and false then s.slow = t end
						if b.how.mark then s.litT = t + b.how.mark * 0.6 end
						if b.how.hook then dist = math.max(5, dist - 9) s.focus = math.min(1, s.focus + 0.2) end
						s.mercy = t + T.mercy
						s.charge = if s.charge and rnd() < 0.25 then nil else s.charge
						if b.how.fan and b.how.fan.push then dist = math.min(30, dist + b.how.fan.push * 0.2) end
					end
				end
				local q = b.how.pool
				if q and not b.out and #b.from.pools < 5 then table.insert(b.from.pools, { kind = q.kind, slow = q.slow, dps = q.dps, till = t + q.s, next = t + (if q.kind == "mine" then 1 + rnd() * 5 else q.wait or 0.4), left = if q.kind == "mine" then (if rnd() < (0.5 - 0.25 * s.skill) * q.r / 3.2 then 1 else 0) elseif landed then math.ceil((q.r / 3) * (2.4 - 1.6 * s.skill)) else (if rnd() < 0.3 then 1 else 0) }) end
			end
		end
	end
	return if math.abs(A.hp - B.hp) < 1 then 0.5 elseif A.hp > B.hp then 1 else 0
end
local function match(a, b, ga, gb, sa, sb, n)
	local won = 0
	for i = 1, n do won += if i % 2 == 0 then round(side(a, ga, sa), side(b, gb, sb)) else 1 - round(side(b, gb, sb), side(a, ga, sa)) end
	return won / n
end
local kinds, built = {}, {}
for _, q in Items.patterns do if q.art then table.insert(kinds, q.id) if Arts.kinds[q.id] then table.insert(built, q.id) end end end
local bad = 0
local function ok(c, m) if not c then bad += 1 print("FAIL " .. m) end end
-- 1. everybody against everybody, equal hands: three levels of making, two of playing
local sum, games, worst = {}, {}, {}
for i, a in kinds do for j = i + 1, #kinds do
	local b, w, c = kinds[j], 0, 0
	for _, g in { 30, 60, 90 } do for _, s in { 0.35, 0.8 } do w += match(a, b, g, g, s, s, math.ceil(N / 6)) c += 1 end end
	w /= c
	sum[a], games[a] = (sum[a] or 0) + w, (games[a] or 0) + 1
	sum[b], games[b] = (sum[b] or 0) + 1 - w, (games[b] or 0) + 1
	for _, q in { { a, b, w }, { b, a, 1 - w } } do if not worst[q[1]] or q[3] > worst[q[1]][2] then worst[q[1]] = { q[2], q[3] } end end
end end
table.sort(kinds, function(a, b) return sum[a] / games[a] > sum[b] / games[b] end)
print("   wins in a hundred against all the others, in equal hands            * = fights its own way already")
for _, a in kinds do
	local k = sum[a] / games[a] * 100
	print(string.format("   %s %-10s %5.1f  %s  best against %s, %d", if Arts.kinds[a] then "*" else " ", a, k, if k > 58 then "TOO OFTEN " elseif k < 42 then "TOO SELDOM" else "          ", worst[a][1], worst[a][2] * 100))
	if Arts.kinds[a] then ok(k <= 60 and k >= 40, `{a} wins {math.floor(k + 0.5)} of a hundred`) end
end
-- 2. the promise: a Common well made beats a Legendary badly made, and making matters for everybody
for _, a in built do
	if Items.pattern[a].step <= 2 then
		local w = match(a, "master", 75, 40, 0.6, 0.6, N * 4)
		local m = match(a, a, 85, 35, 0.6, 0.6, N * 4)
		print(string.format("   %-10s of grade 75 against Our Masterwork of grade 40: %d    against itself, 85 to 35: %d", a, w * 100, m * 100))
		ok(w > 0.5, `{a}, well made, loses to a Legendary badly made: {math.floor(w * 100)}`)
		ok(m > 0.53, `{a}: how well it is made hardly matters: {math.floor(m * 100)}`)
	end
end
-- 3. whoever plays better wins, whatever he holds
for _, a in built do local w = match(a, a, 60, 60, 0.85, 0.3, N * 2) ok(w > 0.6, `{a}: a good player with it beats a poor one only {math.floor(w * 100)} times`) end
print(if bad == 0 then `wands_duel: all good ({#kinds} kinds, {#built} of them fighting their own way)` else `wands_duel: {bad} FAILED`)
