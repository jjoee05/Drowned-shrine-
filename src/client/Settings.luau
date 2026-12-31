--!strict
-- Player settings, kept in memory for the visit. Owner: controls.
--   Settings.get(key) · Settings.set(key, value) (clamped to the definition) · Settings.changed:Connect(fn(key, value)) · Settings.reset()
--   Settings.defs = ordered list for the pause panel: {key, label, kind="slider"|"toggle", min, max, step, default, group, show = function(value) → text}
-- Keys: padSens mouseSens touchSens invertY stickSwap sprintToggle aimAssist craftAssist | fov bob shake | textSize subtitles | vibration | sfx music voice
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Signal = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Signal)
export type Def = { key: string, label: string, kind: string, default: any, group: string, min: number?, max: number?, step: number?, show: ((any) -> string)? }
local Settings = {}
Settings.changed = Signal.new()
local function percent(v: any): string return math.round(v * 100) .. "%" end
local function degrees(v: any): string return math.round(v) .. "°" end
local calm = GuiService.ReducedMotionEnabled -- the console or phone's own accessibility choice is our starting point
local big = ({ Medium = 1, Large = 1.1, Larger = 1.2, Largest = 1.3 } :: { [string]: number })[GuiService.PreferredTextSize.Name] or 1
Settings.defs = {
	{ key = "padSens", label = "Stick look speed", kind = "slider", min = 0.3, max = 2.5, step = 0.1, default = 1, group = "Controls", show = percent },
	{ key = "mouseSens", label = "Mouse look speed", kind = "slider", min = 0.2, max = 3, step = 0.1, default = 1, group = "Controls", show = percent },
	{ key = "touchSens", label = "Touch look speed", kind = "slider", min = 0.3, max = 2.5, step = 0.1, default = 1, group = "Controls", show = percent },
	{ key = "invertY", label = "Invert up and down", kind = "toggle", default = false, group = "Controls" },
	{ key = "stickSwap", label = "Swap the two sticks", kind = "toggle", default = false, group = "Controls" },
	{ key = "sprintToggle", label = "Press once to run", kind = "toggle", default = true, group = "Controls" },
	{ key = "vibration", label = "Vibration", kind = "slider", min = 0, max = 1, step = 0.1, default = 1, group = "Controls", show = percent },
	{ key = "aimAssist", label = "Help me aim", kind = "toggle", default = true, group = "Controls" },
	{ key = "craftAssist", label = "Steady hands at the bench", kind = "toggle", default = false, group = "Controls" },
	{ key = "fov", label = "Field of view", kind = "slider", min = 60, max = 90, step = 1, default = if UserInputService.TouchEnabled then 68 else 72, group = "Picture", show = degrees },
	{ key = "bob", label = "Walking sway", kind = "slider", min = 0, max = 1, step = 0.1, default = if calm then 0 else 1, group = "Picture", show = percent },
	{ key = "shake", label = "Camera shake", kind = "slider", min = 0, max = 1, step = 0.1, default = if calm then 0.2 else 1, group = "Picture", show = percent },
	{ key = "textSize", label = "Text size", kind = "slider", min = 0.9, max = 1.5, step = 0.05, default = big, group = "Picture", show = percent },
	{ key = "subtitles", label = "Subtitles", kind = "toggle", default = true, group = "Picture" },
	{ key = "showSpeed", label = "Show speed", kind = "toggle", default = false, group = "Picture" }, -- client/Speed (Characters) writes frames and triangles in a corner
	{ key = "sfx", label = "Sounds", kind = "slider", min = 0, max = 1, step = 0.05, default = 1, group = "Sound", show = percent },
	{ key = "music", label = "Music", kind = "slider", min = 0, max = 1, step = 0.05, default = 0.8, group = "Sound", show = percent },
	{ key = "voice", label = "Voices", kind = "slider", min = 0, max = 1, step = 0.05, default = 1, group = "Sound", show = percent },
} :: { Def }
local values: { [string]: any } = {}
local byKey: { [string]: Def } = {}
for _, d in Settings.defs do
	byKey[d.key] = d
	values[d.key] = d.default
end
function Settings.get(key: string): any
	assert(byKey[key], "Settings: unknown key " .. key)
	return values[key]
end
function Settings.set(key: string, value: any)
	local d = assert(byKey[key], "Settings: unknown key " .. key)
	if d.kind == "toggle" then
		value = value == true
	else
		local n = tonumber(value)
		if not n or n ~= n then return end
		local lo, hi, step = d.min or 0, d.max or 1, d.step or 0.1
		value = math.clamp(math.round((n - lo) / step) * step + lo, lo, hi)
	end
	if values[key] == value then return end
	values[key] = value
	Settings.changed:Fire(key, value)
end
function Settings.reset()
	for _, d in Settings.defs do Settings.set(d.key, d.default) end
end
function Settings.start()
	local Lighting = game:GetService("Lighting")
	Lighting:SetAttribute("ShowSpeed", values.showSpeed)
	Settings.changed:Connect(function(key: string, v: any) if key == "showSpeed" then Lighting:SetAttribute("ShowSpeed", v) end end)
	local module = script.Parent and script.Parent:FindFirstChild("Audio")
	if not module then return end
	local ok, Audio = pcall(require, module)
	if not ok then return end
	local groups = { sfx = { "SFX", "Ambience", "UI" }, music = { "Music" }, voice = { "Voice" } } :: { [string]: { string } }
	local function apply(key: string)
		for _, g in groups[key] or {} do (Audio :: any).setVolume(g, values[key]) end
	end
	for key in groups do apply(key) end
	Settings.changed:Connect(apply)
end
return Settings
