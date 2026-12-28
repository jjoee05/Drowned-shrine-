--!strict
-- ProximityPrompt factory (Style = Custom, the HUD draws it). Owner: lead.
local Prompt = {}
export type Opts = { action: string, object: string?, hold: number?, dist: number?, los: boolean?, name: string? }
function Prompt.make(part: Instance, o: Opts, fn: (Player) -> ()): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = o.name or "Prompt"
	p.ActionText = o.action
	p.ObjectText = o.object or ""
	p.HoldDuration = o.hold or 0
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
