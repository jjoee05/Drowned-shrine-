--!nonstrict
-- PEOPLE IN THE GUILD HALL on this screen: the page of whoever I say hello to (UI/Person), and the slips with a question for me (UI/Ask), one after the other, never over another page. Owner: hands. Server: server/HallPeople.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local View: any = { queue = {}, now = nil }
local me = Players.LocalPlayer
local function opt(n) local m = script.Parent:FindFirstChild(n) local ok, r = pcall(function() return m and require(m) end) return ok and r or nil end
local function pump(UI)
	while #View.queue > 0 do
		local q = View.queue[1]
		if os.clock() > q.till then table.remove(View.queue, 1)
		elseif not UI.busy() then
			table.remove(View.queue, 1)
			View.now = q.id
			UI.open("Ask", { title = q.title, text = q.text, yes = q.yes, no = q.no, seconds = q.till - os.clock(), on = function(yes)
				if View.now == q.id then View.now = nil Net.send("Ask", q.id, yes) end
			end })
		end
		task.wait(0.25)
	end
	View.pumping = false
end
function View.start()
	local UI = opt("UI")
	if not UI then return end
	Net.on("Ask", function(a)
		if a.gone then
			for i = #View.queue, 1, -1 do if View.queue[i].id == a.id then table.remove(View.queue, i) end end
			if View.now == a.id then View.now = nil UI.close("Ask") end
			return
		end
		a.till = os.clock() + (a.seconds or 15)
		table.insert(View.queue, a)
		if not View.pumping then
			View.pumping = true
			task.spawn(pump, UI)
		end
	end)
	Net.on("Person", function(v) UI.open("Person", v) end)
	-- nobody says hello to himself
	task.spawn(function()
		while true do
			task.wait(1)
			local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
			local p = r and r:FindFirstChild("Person")
			if p and p.Enabled then p.Enabled = false end
		end
	end)
end
return View
