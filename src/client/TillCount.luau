--!nonstrict
-- THE TILL COUNTS: its four paper cards show our coins and turn over one by one when somebody pays. Owner: front. Cards: world/lib/till_count (tag TillCard, attribute N, 1 = left).
--   cards(coins) → { "", "", "1", "2" }     step(dt) is called by the heartbeat; a card that does not change costs nothing
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ClientState = require("./ClientState")
local M = { TURN = 0.11 } -- seconds for half a turn
function M.cards(coins)
	local s = tostring(math.clamp(math.floor(tonumber(coins) or 0), 0, 9999))
	local r = { "", "", "", "" }
	for i = 1, #s do r[4 - #s + i] = string.sub(s, i, i) end
	return r
end
local state: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local wait, list = 0, {}
function M.step(dt)
	wait -= dt
	if wait <= 0 then
		wait, list = 0.3, CollectionService:GetTagged("TillCard")
	end
	if #list == 0 then return end
	local want = M.cards(ClientState.data.coins)
	for _, p in list do
		local c = state[p]
		if not c then
			local g = p:FindFirstChildWhichIsA("SurfaceGui")
			local l = g and g:FindFirstChildWhichIsA("TextLabel")
			if not l then continue end
			c = { l = l, text = nil, t = 0 }
			state[p] = c
		end
		local n = want[p:GetAttribute("N") or 1]
		if c.text == nil then -- first seen: it simply says what is in it
			c.text = n
			c.l.Text = n
		elseif c.text ~= n and c.t <= 0 then
			c.text, c.t = n, 2 * M.TURN + 0.05 * (4 - (p:GetAttribute("N") or 1)) -- from the right, like a clock
			c.old = true
		end
		if c.t > 0 then
			c.t -= dt
			local k = math.clamp(c.t / M.TURN, 0, 2) -- 2 → 1 the old one folds away, 1 → 0 the new one comes down
			if c.old and k < 1 then
				c.old = false
				c.l.Text = c.text
			end
			local h = math.max(0.04, math.abs(k - 1))
			c.l.Size = UDim2.new(1, 0, if c.t <= 0 then 1 else h, 0)
			c.l.Position = UDim2.new(0, 0, if c.t <= 0 then 0 else (1 - h) / 2, 0)
		end
	end
end
function M.start()
	local warned
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(M.step, dt)
		if not ok and not warned then
			warned = true
			warn("[TillCount] " .. tostring(e))
		end
	end)
end
return M
