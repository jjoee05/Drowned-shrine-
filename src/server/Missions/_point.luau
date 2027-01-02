--!nonstrict
-- One button for every night job: point your wand at a thing, press. Owner: night. The other half: client/Missions/_point.
-- local P = Point.new(M, { reach = 60, hit = fn(player, target, wand, seq) → table | nil, ground = fn(player, at, wand, seq) → table | nil, press = fn(player, wand, dir) })
--   P.put(id, { actor | at, up = 0, r = 2, kind = "bell", on = true, reach })   something that can be pointed at      P.set(id, {on = false})   P.drop(id)
--   P.wand(p) → what the wand in this hand does (shared/NightWand)      P.tell(p) says it in one line      P.spares(cf, object) the other wands you brought
--   P.lift(p, id) → bool   the thing (an actor target) floats after p's wand     P.free(id, cf?)   P.held(p) → ids    P.fly(id, cf, time, up)   P.onLost = fn(player, id)  he fell or left
-- Cues: pt_list {list}(keep) · pt_hit {id, by, seq, color, at, ...what hit() returned} · pt_no {id, seq}(me) · pt_lift {id, by} · pt_free {id, to} · pt_fly {id, from, to, t0, time, up}
-- Input: pt {id | nil, at | nil, seq, d}
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require("./_kit")
local NightWand = require(Shared.NightWand)
local WandMath = require(Shared.WandMath)
local V3, FLAT = Vector3.new, Kit.FLAT
local Point = {}
local function num(x, a) return type(x) == "number" and x == x and math.abs(x) <= (a or 1e6) end
function Point.new(M, o)
	local P: any = { list = {}, last = {}, by = {}, taken = {}, onLost = nil }
	local dirty = false
	local function view()
		local l = {}
		for id, t in P.list do l[id] = { actor = t.actor, at = t.at, up = t.up or 0, r = t.r or 2, kind = t.kind, on = t.on ~= false, reach = t.reach, tag = t.tag } end
		return l
	end
	function P.publish() dirty = true end
	M:every(0.05, function()
		if dirty then
			dirty = false
			local l = {}
			for id, t in view() do
				t.id = id
				table.insert(l, t)
			end
			M:keep("pt_list", { list = l })
		end
	end)
	function P.put(id, t)
		P.list[id] = t
		dirty = true
		return t
	end
	function P.set(id, patch)
		local t = P.list[id]
		if not t then return end
		for k, v in patch do
			if t[k] ~= v then
				t[k] = v
				dirty = true
			end
		end
	end
	function P.drop(id)
		if P.list[id] then
			P.list[id] = nil
			P.by[id] = nil
			dirty = true
		end
	end
	function P.pos(t) return (if t.actor then t.actor.Position else t.at) + V3(0, t.up or 0, 0) end
	function P.wand(p)
		local w = M.ctx.wandOf and M.ctx.wandOf(p) or nil
		if not w then
			local ok, State = pcall(require, "../State")
			local i = ok and State.data and (State.data.players or {})[tostring(p.UserId)]
			w = ok and State.data.wands and State.data.wands[i and i.wandId or "w" .. p.UserId] or nil
		end
		return NightWand.of(w, w and WandMath.combat(w) or nil), w
	end
	function P.tell(p)
		local pr, w = P.wand(p)
		if M.ctx.net then pcall(M.ctx.net.fire, p, "Toast", { text = (if w then w.name else "The old stick from under the seat") .. ". " .. NightWand.words(M.id, w, pr), tone = "info", icon = "wand" }) end
	end
	function P.spares(cf)
		if not M.ctx.nextWand then return end
		M:prompt(cf, { action = "Take another wand", object = "The spare ones", dist = 8 }, function(p) if M.ctx.nextWand(p) then P.tell(p) else Kit.Net.fire(p, "Toast", { text = "That's the only one you brought.", tone = "info" }) end end)
	end
	M:spawn(function()
		task.wait(1.2)
		for _, p in M:players() do P.tell(p) end
	end)
	-- ── the press ──
	M:on("pt", function(p, v)
		if not num(v.seq) or not M:isUp(p) then return end
		local pr, now = P.wand(p), os.clock()
		if now - (P.last[p] or -9) < 0.75 / (o.rate or pr.rate) then return end
		local me = M:pos(p)
		local t = v.id ~= nil and (type(v.id) == "number" or type(v.id) == "string") and P.list[v.id] or nil
		if t then
			local at = P.pos(t)
			if t.on == false or (at - me).Magnitude > (t.reach or o.reach or 60) * pr.reach + 8 then
				M:cueTo(p, "pt_no", { id = v.id, seq = v.seq })
				return
			end
			P.last[p] = now
			t.id = v.id
			local r = o.hit(p, t, pr, v.seq)
			if r == nil or r == false then
				M:cueTo(p, "pt_no", { id = v.id, seq = v.seq })
				return
			end
			local out = if type(r) == "table" then table.clone(r) else {}
			out.id, out.by, out.seq, out.color, out.at, out.kind = v.id, p.UserId, v.seq, pr.color, at, t.kind
			M:cue("pt_hit", out)
		elseif typeof(v.at) == "Vector3" and o.ground then
			local at = v.at
			if not num(at.X) or not num(at.Y) or not num(at.Z) or (at - me).Magnitude > (o.reach or 60) * pr.reach + 8 then return end
			P.last[p] = now
			local r = o.ground(p, at, pr, v.seq)
			if not r then return end
			local out = if type(r) == "table" then table.clone(r) else {}
			out.by, out.seq, out.color, out.at = p.UserId, v.seq, pr.color, out.at or at
			M:cue("pt_hit", out)
		elseif o.press then
			P.last[p] = now
			o.press(p, pr, M:look(p), v.seq)
		end
	end)
	-- ── things that float after a wand ──
	function P.held(p)
		local r = {}
		for id, q in P.by do if q == p then table.insert(r, id) end end
		table.sort(r, function(a, b) return tostring(a) < tostring(b) end)
		return r
	end
	function P.lift(p, id)
		local t = P.list[id]
		if not t or not t.actor or P.by[id] then return false end
		P.by[id] = p
		P.set(id, { on = false })
		local pr = P.wand(p)
		M:cue("pt_lift", { id = id, by = p.UserId, steady = pr.steady, color = pr.color })
		return true
	end
	function P.free(id, cf) -- put down where it is, or there
		local t = P.list[id]
		local p = P.by[id]
		P.by[id] = nil
		if not t or not t.actor then return end
		if not cf then cf = CFrame.new(M:ground(t.actor.Position + V3(0, 2, 0), 4, 60) + V3(0, 0.05, 0)) * t.actor.CFrame.Rotation end
		Kit.Actor.move(t.actor, cf, 0)
		M:cue("pt_free", { id = id, to = cf, by = p and p.UserId })
		return cf
	end
	function P.fly(id, cf, time, up, follow) -- follow: afterwards it goes where the server moves it (somebody else has it)
		local t = P.list[id]
		P.by[id] = nil
		if not t or not t.actor then return end
		local from = t.actor.CFrame
		M:cue("pt_fly", { id = id, from = from, to = cf, t0 = workspace:GetServerTimeNow(), time = time or 0.7, up = up or 3, follow = follow })
		Kit.Actor.move(t.actor, cf, 0)
	end
	M:every(0.06, function(dt)
		for id, p in table.clone(P.by) do
			local t = P.list[id]
			if not t then P.by[id] = nil continue end
			if not M:isUp(p) or not table.find(M:players(), p) then
				if P.onLost then P.onLost(p, id) else
					P.free(id)
					P.set(id, { on = true })
				end
			else
				local look = Kit.unit(M:look(p) * FLAT)
				local mine = P.held(p)
				local k = table.find(mine, id) or 1
				local right = look:Cross(Vector3.yAxis)
				local to = M:pos(p) + look * (o.hang or 5) + right * (if #mine > 1 then (k - (#mine + 1) / 2) * 1.8 else 0) + V3(0, 0.6, 0)
				local at = t.actor.Position:Lerp(to, math.min(1, dt * 10))
				Kit.Actor.move(t.actor, CFrame.lookAt(at, at + look), 0)
			end
		end
	end)
	-- the end of a night: one quiet look at what you brought, then home. key = a line of the job's own
	function P.dawn(at, key)
		if M.ctx.net then pcall(M.ctx.net.all, "Cutscene", "OakHome", { at = at, seconds = 5, text = M:line(key), dark = true }) end
		task.wait(5)
	end
	return P
end
return Point
