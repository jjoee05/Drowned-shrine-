--!strict
-- Vibration. Pulses add up and fade; the setting scales them. Pads use both motors, phones a single tap. Owner: controls.
local HapticService = game:GetService("HapticService")
local UserInputService = game:GetService("UserInputService")
local Settings = require("../Settings")
local Haptics = {}
type Pulse = { low: number, high: number, t: number, len: number }
local pulses: { Pulse } = {}
local pad = Enum.UserInputType.Gamepad1
local sentLow, sentHigh = 0, 0
local supported: { [any]: boolean } = {}
local tap: HapticEffect? = nil
local touch = false
local lastTap = 0
function Haptics.use(device: string, inputType: Enum.UserInputType?)
	touch = device == "touch"
	if inputType and string.match(inputType.Name, "^Gamepad") and inputType ~= pad then
		Haptics.stop()
		pad = inputType
	end
end
-- low = the heavy motor, high = the light one, both 0..1
function Haptics.pulse(low: number, high: number, seconds: number)
	if Settings.get("vibration") <= 0 then return end
	if touch then
		if math.max(low, high) < 0.25 or os.clock() - lastTap < 0.08 then return end
		lastTap = os.clock()
		if not tap then
			local h = Instance.new("HapticEffect")
			h.Name = "Tap"
			h.Type = Enum.HapticEffectType.UIClick
			h.Parent = workspace
			tap = h
		end
		(tap :: HapticEffect).Type = if low >= 0.6 then Enum.HapticEffectType.GameplayExplosion elseif low >= 0.35 then Enum.HapticEffectType.GameplayCollision else Enum.HapticEffectType.UIClick;
		(tap :: HapticEffect):Play()
		return
	end
	if #pulses >= 8 then table.remove(pulses, 1) end
	table.insert(pulses, { low = low, high = high, t = 0, len = math.max(seconds, 0.03) })
end
local function send(low: number, high: number)
	if math.abs(low - sentLow) < 0.02 and math.abs(high - sentHigh) < 0.02 and (low > 0 or sentLow == 0) and (high > 0 or sentHigh == 0) then return end
	if supported[pad] == nil then
		local ok, yes = pcall(function() return HapticService:IsVibrationSupported(pad) end)
		supported[pad] = ok and yes == true
	end
	sentLow, sentHigh = low, high
	if not supported[pad] then return end
	HapticService:SetMotor(pad, Enum.VibrationMotor.Large, low)
	HapticService:SetMotor(pad, Enum.VibrationMotor.Small, high)
end
function Haptics.step(dt: number)
	local low, high = 0, 0
	for i = #pulses, 1, -1 do
		local p = pulses[i]
		p.t += dt
		local k = 1 - p.t / p.len
		if k <= 0 then
			table.remove(pulses, i)
		else
			k = k * (2 - k) -- strong start, soft tail
			low += p.low * k
			high += p.high * k
		end
	end
	local v = Settings.get("vibration")
	send(math.min(1, low) * v, math.min(1, high) * v)
end
function Haptics.stop()
	table.clear(pulses)
	send(0, 0)
end
function Haptics.init()
	UserInputService.GamepadConnected:Connect(function(t) supported[t] = nil end)
	UserInputService.WindowFocusReleased:Connect(Haptics.stop)
end
return Haptics
