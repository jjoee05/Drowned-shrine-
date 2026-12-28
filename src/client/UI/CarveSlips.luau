--!strict
-- What the chisel did wrong, and where: the slips CARVE hands to CraftChain. Pure. Owner: bench. It only watches CarveSim; the score and the rules are untouched.
--   local w = Slips.new()   w:step(sim, dt, events) → the slip that has just happened, or nil     w.list = { { x = 0..1 handle to tip, kind = "gouge" | "crack" | "chatter" }, ... }
-- gouge   too deep for longer than a slip of the hand, or straight into a knot
-- crack   the strain got too much (CarveSim's own crack)
-- chatter the chisel jumping up and down instead of cutting
-- Never more than six on one wand, never two of a kind on the same spot; the worst are kept (crack, then gouge, then chatter).
local Slips = {}
Slips.__index = Slips
local RANK = { crack = 3, gouge = 2, chatter = 1 }
Slips.MOST = 6
function Slips.new(): any
	return setmetatable({ list = {}, deep = 0, turns = {}, way = 0 } :: any, Slips)
end
function Slips.add(self: any, x: number, kind: string): any
	x = math.clamp(x, 0, 1)
	for _, s in self.list do if s.kind == kind and math.abs(s.x - x) < 0.06 then return nil end end
	local slip = { x = x, kind = kind }
	if #self.list >= Slips.MOST then
		local low, at = RANK[kind], nil
		for i, s in self.list do if RANK[s.kind] < low then low, at = RANK[s.kind], i end end
		if not at then return nil end
		table.remove(self.list, at)
	end
	table.insert(self.list, slip)
	return slip
end
function Slips.step(self: any, sim: any, dt: number, events: { any }): any
	local new = nil
	for _, e in events do
		if e.kind == "crack" then new = self:add(sim.x, "crack") or new elseif e.kind == "knot" then new = self:add(sim.x, "gouge") or new end
	end
	if sim.done or sim.x < 0.03 then return new end
	if (sim.err or 0) < -sim.tol * 1.5 then
		self.deep += dt
		if self.deep > 0.16 then
			self.deep = -0.8
			new = self:add(sim.x, "gouge") or new
		end
	else self.deep = if self.deep < 0 then math.min(0, self.deep + dt) else 0 end
	local way = if sim.v > 0.3 then 1 elseif sim.v < -0.3 then -1 else 0
	if way ~= 0 and way ~= self.way then
		if self.way ~= 0 then table.insert(self.turns, sim.t) end
		self.way = way
	end
	while self.turns[1] and sim.t - self.turns[1] > 0.8 do table.remove(self.turns, 1) end
	if #self.turns >= 5 and math.abs(sim.err or 0) > sim.tol * 0.5 then
		table.clear(self.turns)
		new = self:add(sim.x, "chatter") or new
	end
	return new
end
return Slips
