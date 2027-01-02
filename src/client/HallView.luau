--!nonstrict
-- THE GUILD HALL's light, until the room has its own (step 2 is Day's). Owner: nights. Evening outside, fire inside.
local Lighting = game:GetService("Lighting")
local HallView = {}
function HallView.start()
	local function set()
		Lighting.ClockTime = 19.2
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(92, 80, 70), Color3.fromRGB(70, 74, 92)
		Lighting.Brightness = 1
	end
	set()
	task.delay(2, set)
	task.delay(8, set)
end
return HallView
