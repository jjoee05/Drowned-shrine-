--!nonstrict
-- The player's rank in the Guild on his own screen. Owner: hands. The server says it with one attribute on the player: Rank = 1..5 (HallRoom in the hall; the shop does the same when Shared/GuildRank is there).
-- The first value is only noted (he had it already). When it goes up later, the moment (UI/RankUp) waits until he is free: no fight, no customer's page, no film.
local Players = game:GetService("Players")
local View: any = { known = nil, due = nil }
local function opt(n) local m = script.Parent:FindFirstChild(n) local ok, r = pcall(function() return m and require(m) end) return ok and r or nil end
function View.free(UI, data): boolean
	return not UI.busy() and data.phase ~= "Night" and data.phase ~= "Title" and data.scene == nil
end
function View.start()
	local me, UI, State = Players.LocalPlayer, opt("UI"), opt("ClientState")
	if not me or not UI or not State then return end
	local function heard()
		local n = me:GetAttribute("Rank")
		if type(n) ~= "number" then return end
		if View.known and n > View.known then
			local from = View.due and View.due.from or View.known
			local first = View.due == nil
			View.due = { n = n, from = from, opens = nil }
			if first then
				task.spawn(function()
					task.wait(1.2)
					while not View.free(UI, State.data) do task.wait(0.5) end
					local d = View.due
					View.due = nil
					UI.open("RankUp", d)
				end)
			end
		end
		View.known = n
	end
	me:GetAttributeChangedSignal("Rank"):Connect(heard)
	heard()
end
return View
