--!strict
-- ProximityPrompt factory (Style = Custom, the HUD draws it). Owner: lead.
local Prompt = {}
export type Opts = { action: string, object: string?, hold: number?, dist: number?, los: boolean?, name: string? }
-- what takes one out of where one stands is held, not tapped: a ring fills for a third of a second (Jamie, 2 Jan: "accidentally started crafting things multiple times")
Prompt.STARTS = { ["Make a wand"] = true, ["Split a log"] = true, ["Open the shop"] = true, ["Look for work"] = true, ["Buy it"] = true, ["Step into the ring"] = true, ["The carriage"] = true, ["Ask to come along"] = true, ["Sit down and trade"] = true, ["Have a go"] = true, ["Practise"] = true }
Prompt.HOLD = 0.35
function Prompt.make(part: Instance, o: Opts, fn: (Player) -> ()): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = o.name or "Prompt"
	p.ActionText = o.action
	p.ObjectText = o.object or ""
	p.HoldDuration = o.hold or if Prompt.STARTS[o.action] then Prompt.HOLD else 0
	p.MaxActivationDistance = o.dist or 9
	p.RequiresLineOfSight = o.los == true
	p.Style = Enum.ProximityPromptStyle.Custom
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.Triggered:Connect(function(player)
		local ok, err = pcall(fn, player)
		if not ok then warn("[Prompt] " .. o.action .. ": " .. tostring(err)) end
	end)
	p.Parent = part
	return p
end
return Prompt
