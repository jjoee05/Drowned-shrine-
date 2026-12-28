--!nonstrict
-- The black box, client side (see src/server/Faults.luau): tells the server about errors here and how smoothly the game runs. Owner: home lead.
local LogService = game:GetService("LogService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Faults = {}
local told: { [string]: boolean }, left = {}, 25
local function tell(text: string)
	local k = string.gsub(text, "%-?%d+%.?%d*", "#")
	if told[k] or left <= 0 then return end
	told[k] = true
	left -= 1
	pcall(Net.send, "Fault", "fault", string.sub(text, 1, 400))
end
local function device(): string
	if GuiService:IsTenFootInterface() then return "console" end
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then return "touch" end
	return "pc"
end
function Faults.init()
	-- what already went wrong before this module was listening
	pcall(function()
		for _, e in LogService:GetLogHistory() do
			if e.messageType == Enum.MessageType.MessageError or e.messageType == Enum.MessageType.MessageWarning then tell(e.message) end
		end
	end)
	LogService.MessageOut:Connect(function(text, kind)
		if kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning then tell(text) end
	end)
end
function Faults.start()
	-- does every menu fit this screen? What hangs over the edge is reported by name: Jamie's phone cut them off and our own viewer does not
	task.spawn(function()
		local ok, UI = pcall(require, script.Parent.UI)
		if not ok or not UI.changed then return end
		local last: { [string]: boolean } = {}
		UI.changed:Connect(function(name)
			if not name then return end
			task.wait(1.5)
			local gui = UI.gui :: ScreenGui
			if UI.current ~= name or last[name] or not gui then return end
			last[name] = true
			local v = workspace.CurrentCamera.ViewportSize
			local a, z = gui.AbsolutePosition, gui.AbsoluteSize
			local out = {}
			for _, d in gui:GetDescendants() do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and #out < 5 then
					local q, w = d.AbsolutePosition, d.AbsoluteSize
					if w.X > 4 and (q.X < a.X - 6 or q.Y < a.Y - 6 or q.X + w.X > a.X + z.X + 6 or q.Y + w.Y > a.Y + z.Y + 6) then
						table.insert(out, `{d.Name}@{math.floor(q.X)},{math.floor(q.Y)} {math.floor(w.X)}x{math.floor(w.Y)}`)
					end
				end
			end
			tell(`LAYOUT {name}: view {v.X}x{v.Y}, room {z.X}x{z.Y} at {a.X},{a.Y}, outside: {if #out == 0 then "none" else table.concat(out, " ; ")}`)
		end)
	end)
	local frames, total, worst, t = 0, 0, {}, 0
	RunService.Heartbeat:Connect(function(dt)
		frames += 1
		total += dt
		if #worst < 12 then table.insert(worst, dt) else
			local i, least = 1, worst[1]
			for k = 2, #worst do if worst[k] < least then i, least = k, worst[k] end end
			if dt > least then worst[i] = dt end
		end
		t += dt
		if t < 45 then return end
		t = 0
		local sum = 0
		for _, w in worst do sum += w end
		local mem, q = nil, nil
		pcall(function() mem = game:GetService("Stats"):GetTotalMemoryUsageMb() end)
		pcall(function() q = (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value end)
		pcall(Net.send, "Fault", "perf", { fps = frames / total, low = #worst / math.max(sum, 1e-3), mem = mem, q = q, dev = device() })
		frames, total, worst = 0, 0, {}
	end)
end
return Faults
