--!nonstrict
-- THE FIRST FLICK, REDESIGNED: the rules. Pure. Owner: bench. Design: docs/drafts/MAKING.md. Test: tools/tests/away_wake.luau.
-- Three things stand on the desk: a candle, a bell, a cup. Draw the wand back and it fills: a rising note, a light at the tip. When it is full it SINGS, clear and steady, for a moment. Let fly then and it does as it is
-- told. Too soon is a cough; too long and it does something of its own. One stick, one button or one thumb: pull and hold, then let go.
--   local s = Sim.new({ core, tier, assist, skill, chain, seed })     s:step(dt, { pull = 0..1 }) → events: draw   sing   strain   throw {i, q, how}   hit {i, how, last}   next {i}   done
--   how = "neat" | "fair" | "weak" | "wild"     s.fill 0..1 (1 = singing)   s.over 0..1 (0 while it sings, 1 = it goes off by itself)   s.i which thing   s.flown time since the throw
local Wake = {}
Wake.__index = Wake
export type Way = { rise: number, sing: number, fall: number, quirk: string?, say: string }
-- rise: seconds to fill; sing: how long it holds; fall: from the end of the song to going off by itself
Wake.WAYS = {
	none = { rise = 1.2, sing = 1.2, fall = 1.2, say = "Give it a wave. Lower your expectations." },
	feather = { rise = 1.15, sing = 0.95, fall = 1, say = "Draw it back. When it sings, let go." },
	whisker = { rise = 1.6, sing = 0.85, fall = 1.2, quirk = "sulk", say = "It starts, it sulks, it starts again. Wait for the song." },
	unicorn_given = { rise = 1.05, sing = 1.25, fall = 1.2, say = "It wants to. Just show it where." },
	unicorn_taken = { rise = 0.95, sing = 0.62, fall = 0.8, say = "It shies. It will not sing for you twice." },
	serpent = { rise = 1.75, sing = 0.75, fall = 0.8, say = "It coils a long time. Then it is quick." },
	phoenix = { rise = 1.1, sing = 0.75, fall = 1, quirk = "twice", say = "It calls, and calls again. Either will do." },
	dragon_cinder = { rise = 0.75, sing = 0.6, fall = 0.55, say = "Hot. Do not stand there holding it." },
	dragon_tempest = { rise = 1.3, sing = 0.62, fall = 0.7, quirk = "bluff", say = "Storms flash before they strike. A flash is not a song." },
	dragon_pale = { rise = 1.35, sing = 0.7, fall = 0.9, quirk = "dark", say = "Its light goes out when it is ready. Listen." },
} :: { [string]: Way }
Wake.THINGS = { "candle", "bell", "cup" }
local W = { 1, 1, 1.4 }
function Wake.new(p: any): any
	local id = p.core or "none"
	local given = string.find(id, "_given$") ~= nil
	local kind = if Wake.WAYS[id] then id else string.gsub(id, "_given$", "")
	local w = Wake.WAYS[kind] or Wake.WAYS.feather
	local steady = 0.75 + 0.25 * math.clamp((p.chain and p.chain.steady) or 1, 0, 1) -- a hasty burn or a badly seated core sings shorter (Shared/CraftChain)
	local help = (1 + 0.6 * (p.assist or 0) + 1.2 * (p.skill or 0)) * (if given and id ~= "unicorn_given" then 1.25 else 1) * steady
	return setmetatable({ id = id, kind = kind, way = w, rise = w.rise, sing = w.sing * help, fall = w.fall * help, t = 0, i = 1, state = "rest", held = 0, fill = 0, over = 0, flown = 0, songs = 0, grades = {}, sum = 0, weight = 0, idle = 0, done = false } :: any, Wake)
end
function Wake.singing(self: any): boolean return self.state == "draw" and self.held >= self.rise and self.over <= 0 end
function Wake.jolt(_: any, _: number) end
function Wake.progress(self: any): number return math.min(1, #self.grades / #Wake.THINGS) end
function Wake.score(self: any): number return if self.weight == 0 then 0 else math.clamp(self.sum / (W[1] + W[2] + W[3]), 0, 1) end
-- what the throw is worth, and which way it was wrong
function Wake.judge(self: any): (number, string)
	if self.over > 0 then
		local q = 0.85 - 0.65 * self.over
		return q, if q >= 0.55 then "fair" else "wild"
	elseif self.held >= self.rise then return 1, "neat" end
	local u = self.held / self.rise
	local q = if u > 0.9 then 0.85 elseif u > 0.45 then 0.2 + (u - 0.45) / 0.45 * 0.6 else 0.15
	return q, if q >= 0.55 then "fair" else "weak"
end
function Wake.step(self: any, dt: number, input: any): { any }
	local ev = {}
	if self.done then return ev end
	self.t += dt
	local pull = input.pull or 0
	if self.state == "rest" then
		self.idle += dt
		if pull < 0.3 then self.free = true end -- the hand must have been open once since the last throw
		if pull > 0.55 and self.free then
			self.state, self.held, self.over, self.fill, self.idle, self.songs = "draw", 0, 0, 0, 0, 0
			table.insert(ev, { kind = "draw" })
		elseif self.idle > 14 then -- nobody there: it goes off like a sneeze
			self.held, self.over = 0.1, 0
			self:_throw(ev)
		end
	elseif self.state == "draw" then
		self.held += dt
		local late = self.held - self.rise
		if late < 0 then
			local u = self.held / self.rise
			self.fill = if self.way.quirk == "sulk" then (if u < 0.35 then u / 0.35 * 0.55 elseif u < 0.6 then 0.55 - (u - 0.35) / 0.25 * 0.35 else 0.2 + (u - 0.6) / 0.4 * 0.75) else u * 0.95
			if self.way.quirk == "bluff" then self.flash = (u > 0.4 and u < 0.47) or (u > 0.68 and u < 0.74) end
		else
			self.flash = false
			local s, f = self.sing, self.fall
			-- the phoenix calls a second time
			if self.way.quirk == "twice" and late > s + f * 0.55 and self.songs < 2 then
				self.held = self.rise
				late = 0
			end
			self.over = math.clamp((late - s) / f, 0, 1)
			self.fill = 1
			if self.over <= 0 and not self.sung then
				self.sung = true
				self.songs += 1
				table.insert(ev, { kind = "sing" })
			elseif self.over > 0 and self.sung then
				self.sung = false
				table.insert(ev, { kind = "strain" })
			end
		end
		if self.over >= 1 then self:_throw(ev)
		elseif pull < 0.35 then
			if self.held < 0.16 then -- a brush of the thumb is not a throw
				self.state, self.fill, self.free = "rest", 0, true
			else self:_throw(ev) end
		end
	else -- it is on its way, it lands, and something happens
		local was = self.flown
		self.flown += dt
		self.fill = math.max(0, self.fill - dt * 4)
		local g = self.grades[#self.grades]
		if was < 0.2 and self.flown >= 0.2 then table.insert(ev, { kind = "hit", i = self.i, how = g.how, last = self.i == #Wake.THINGS }) end
		if self.flown > (if self.i == #Wake.THINGS then 2.1 else 1.55) then
			if self.i == #Wake.THINGS then
				self.done = true
				table.insert(ev, { kind = "done" })
			else
				self.i += 1
				self.state, self.flown, self.fill, self.over, self.idle, self.free = "rest", 0, 0, 0, 0, false
				table.insert(ev, { kind = "next", i = self.i })
			end
		end
	end
	return ev
end
function Wake._throw(self: any, ev: { any })
	local q, how = self:judge()
	self.sum += q * W[self.i]
	self.weight += W[self.i]
	table.insert(self.grades, { q = q, how = how })
	self.state, self.flown, self.sung, self.flash, self.over = "flown", 0, false, false, 0
	table.insert(ev, { kind = "throw", i = self.i, q = q, how = how })
end
return Wake
