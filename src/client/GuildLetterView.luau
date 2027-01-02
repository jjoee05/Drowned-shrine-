--!nonstrict
-- Shows the Guild's letter once, as soon as this player is free: no fight, no customer's page, no film (the same rule as a new rank). Owner: craft.
local RS = game:GetService("ReplicatedStorage")
local View: any = { shown = false }
local function opt(n) local m = script.Parent:FindFirstChild(n) local ok, r = pcall(function() return m and require(m) end) return ok and r or nil end
function View.start()
	local Letter = require(RS:WaitForChild("Shared"):WaitForChild("GuildLetter"))
	local UI, State, Rank = opt("UI"), opt("ClientState"), opt("RankView")
	if not Letter.ON or not UI or not State or not Rank then return end
	task.spawn(function()
		while not View.shown do
			task.wait(1)
			if Letter.lies(State.data) and Rank.free(UI, State.data) then
				View.shown = true
				UI.open("GuildLetter")
			end
		end
	end)
end
return View
