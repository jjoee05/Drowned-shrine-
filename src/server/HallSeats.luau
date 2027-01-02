--!nonstrict
-- WHAT THE OTHERS SEE OF SOMEBODY WHO TRADES OR LOOKS INTO A CASE (talk/11_GUILD_HALL.md, Characters' 4). Owner: front.
-- Only attributes on the player; client/HallPose draws them. No save, no rule of the trade and no body is moved here.
--   Chair = CFrame on the floor under his stool, facing the cloth      Opposite = true while somebody sits across      Hand, HandAt = "seal" | "pull" | "shake" and since when (server time)
--   AtCase = Vector3, the wand in the case he has stopped in front of
-- TradeTable calls show(player, what, table, chair); HallRoom calls start() once.
local M: any = { REACH = 2.9, STILL = 0.7, SEAT = 3, TOP = 2.08 } -- SEAT: how far a stool stands from the middle of its table (world/Area_hall)
local Maps, Players
local MAP = "Area_hall"
local cases: { any } = {}
local still: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
function M.chair(id, at: Vector3?): CFrame?
	local t = at and Maps.marker("Table" .. tostring(id), MAP)
	if not t or not at then return nil end
	local d = flat(at - t.Position)
	if d.Magnitude < 0.1 then return nil end
	local seat = flat(t.Position) + d.Unit * M.SEAT + Vector3.new(0, at.Y, 0)
	return CFrame.lookAt(seat, seat - d.Unit)
end
function M.show(p, what: string, id, at)
	if what == "sit" then
		p:SetAttribute("AtCase", nil)
		p:SetAttribute("Chair", M.chair(id, at))
		p:SetAttribute("SeatHeight", M.TOP) -- the top of real_stool: read by the sitting pose
	elseif what == "pair" then p:SetAttribute("Opposite", true)
	elseif what == "rise" then
		for _, n in { "Chair", "Opposite", "Hand", "HandAt", "SeatHeight" } do p:SetAttribute(n, nil) end
	else
		p:SetAttribute("HandAt", workspace:GetServerTimeNow())
		p:SetAttribute("Hand", what)
	end
end
function M.step(now: number) -- who has stopped in front of a glass and looks at it
	for _, p in Players.list() do
		local r = Players.root(p)
		local s = still[p]
		local there = nil
		if r and not p:GetAttribute("Chair") then
			if not s or (s.at - r.Position).Magnitude > 0.35 then
				s = { at = r.Position, t = now }
				still[p] = s
			end
			if now - s.t >= M.STILL then
				for _, c in cases do
					local d = flat(c.wand - r.Position)
					if flat(c.view - r.Position).Magnitude < M.REACH and d.Magnitude > 0.5 and flat(r.CFrame.LookVector):Dot(d.Unit) > 0.6 then there = c.wand break end
				end
			end
		end
		if p:GetAttribute("AtCase") ~= there then p:SetAttribute("AtCase", there) end
	end
end
function M.init(maps, players) Maps, Players = maps, players end
function M.start()
	cases = {}
	for i = 1, 12 do
		local c, v = Maps.marker("Case" .. i, MAP), Maps.marker("View" .. i, MAP)
		if c and v then table.insert(cases, { wand = c.Position, view = v.Position }) end
	end
	task.spawn(function()
		local warned
		while true do
			task.wait(0.4)
			local ok, e = pcall(M.step, os.clock())
			if not ok and not warned then warned = true warn("[HallSeats] " .. tostring(e)) end
		end
	end)
	return #cases
end
return M
