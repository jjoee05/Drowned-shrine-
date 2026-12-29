--!nonstrict
-- People who speak out loud. Owner: people chat.
-- The speech is Roblox's own (AudioTextToSpeech): nothing is recorded or uploaded, the words are the ones already on the screen. The server says a line with Actor.say(actor, text), which sets the actor's attribute
-- Say = "<n>|<text>"; every player's own machine speaks it from that person's mouth. Shared/PeopleWay gives each their voice, height and speed. The mouth and the hands follow the sound itself (rig.mem.voice, 0..1).
-- Roblox makes only so many lines a minute (1 + 6 for each player). Over that, or refused: the line stays on the screen and nobody hears it.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Way = require(Shared.PeopleWay)
local ActorRenderer = require("./ActorRenderer")
local Audio = require("./Audio")
local Voices = { spoken = 0, missed = 0 }
local asked, kept, order = {}, {}, {}
local KEEP = 20
local dead = false
local now = nil -- { inst, tts, mouth, ... } one voice at a time: they are at a counter, not in a choir
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do (o :: any)[k] = v end
	o.Parent = parent
	return o
end
local function wire(a, b, parent) return make("Wire", { SourceInstance = a, TargetInstance = b }, parent) end
local function ears()
	if SoundService:FindFirstChild("PeopleOut") then return end
	local out = make("AudioDeviceOutput", { Name = "PeopleOut" }, SoundService)
	pcall(function() out.Player = Players.LocalPlayer end)
	local cam = workspace.CurrentCamera
	local l = make("AudioListener", { Name = "PeopleEar" }, cam)
	wire(l, out, l)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() if workspace.CurrentCamera then l.Parent = workspace.CurrentCamera end end)
end
function Voices.clean(text) -- what is read, not how it is printed
	text = string.gsub(text, "<[^>]+>", "")
	text = string.gsub(text, "[%*_~]", "")
	text = string.gsub(text, "%u%u%u+", function(w) return string.sub(w, 1, 1) .. string.lower(string.sub(w, 2)) end) -- SHOUTED words are not spelt out
	text = string.gsub(text, "%s+", " ")
	return string.sub(text, 1, 295)
end
function Voices.may(t, players) -- is there one left this minute?
	while asked[1] and t - asked[1] > 60 do table.remove(asked, 1) end
	return #asked < 1 + 6 * players - 1
end
local function speech(who, text)
	local w = Way[who]
	local v = if w then w.voice else { 1, 0, 1 }
	local key = who .. "|" .. text
	if kept[key] then return kept[key] end
	if not Voices.may(os.clock(), #Players:GetPlayers()) then return nil end
	table.insert(asked, os.clock())
	local mouth = make("Part", { Name = "Mouth", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2 }, workspace)
	local tts = make("AudioTextToSpeech", { Text = text, VoiceId = tostring(v[1]), Pitch = v[2], Speed = v[3], Volume = 1 }, mouth)
	local fader = make("AudioFader", { Volume = 1 }, mouth)
	local eq = make("AudioEqualizer", { LowGain = if w and w.weight > 0.6 then 3 else 0, MidGain = 0, HighGain = if w and w.age > 0.8 then -5 else -2 }, mouth)
	local ear = make("AudioAnalyzer", {}, mouth)
	local em = make("AudioEmitter", {}, mouth)
	pcall(function() em:SetDistanceAttenuation({ [0] = 1, [7] = 0.95, [16] = 0.6, [32] = 0.22, [70] = 0 }) end)
	wire(tts, eq, mouth)
	wire(eq, fader, mouth)
	wire(fader, em, mouth)
	wire(tts, ear, mouth)
	local s = { tts = tts, mouth = mouth, fader = fader, ear = ear, key = key }
	kept[key] = s
	table.insert(order, key)
	if #order > KEEP then
		local old = kept[order[1]]
		if old and old ~= now then
			old.mouth:Destroy()
			kept[order[1]] = nil
			table.remove(order, 1)
		end
	end
	return s
end
local function hush()
	if not now then return end
	pcall(function() now.tts:Pause() end)
	local rig = now.inst and ActorRenderer.rigOf(now.inst)
	if rig then rig.mem.voice = nil end
	now.inst = nil
	now = nil
	Audio.duck(false, "voice")
end
Voices.hush = hush
function Voices.say(inst, who, text)
	if dead then return end
	text = Voices.clean(text)
	if #text < 2 then return end
	local ok, s = pcall(speech, who, text)
	if not ok then
		dead = true
		warn("[Voices] no speech here: " .. tostring(s))
		return
	end
	if not s then
		Voices.missed += 1
		return
	end
	hush()
	now = s
	s.inst, s.t, s.level, s.top, s.heard = inst, os.clock(), 0, 0.05, false
	pcall(function() s.tts.TimePosition = 0 end)
	pcall(function() s.tts:Play() end)
	Audio.duck(true, "voice")
end
local function step(dt)
	local s = now
	if not s then return end
	local rig = s.inst and s.inst.Parent and ActorRenderer.rigOf(s.inst)
	if not rig then return hush() end
	local h = rig:boneCF("Head")
	if h then s.mouth.CFrame = h * CFrame.new(0, 0.12, -0.35) end
	local playing = s.tts.IsPlaying
	local level = if playing then s.ear.RmsLevel else 0
	if level > 0.002 then
		if not s.heard then
			s.heard = true
			Voices.spoken += 1
			if Audio.hushVoice then Audio.hushVoice() end -- the old mumbling makes way
		end
		s.last = os.clock()
	end
	s.top = math.max(s.top * (1 - dt * 0.25), level, 0.03)
	local want = math.clamp(level / s.top, 0, 1) ^ 0.7
	s.level += (want - s.level) * math.min(1, dt * (if want > s.level then 28 else 16))
	rig.mem.voice = if s.heard then s.level else nil
	s.fader.Volume = Audio.level and Audio.level("Voice") or 1
	local t = os.clock()
	if (s.heard and not playing and t - (s.last or t) > 0.35) or (not s.heard and t - s.t > 7) then
		if not s.heard then Voices.missed += 1 end
		hush()
	end
end
local function watch(inst)
	local function said()
		local v = inst:GetAttribute("Say")
		if type(v) ~= "string" then return end
		local text = string.match(v, "^%d+|(.*)$")
		local rig = ActorRenderer.rigOf(inst)
		if text and text ~= "" then Voices.say(inst, rig and rig.person or "", text) elseif now and now.inst == inst then hush() end
	end
	inst:GetAttributeChangedSignal("Say"):Connect(said)
	if inst:GetAttribute("Say") then task.delay(0.3, said) end
end
function Voices.start()
	local ok, e = pcall(ears)
	if not ok then
		dead = true
		return warn("[Voices] no ears: " .. tostring(e))
	end
	CollectionService:GetInstanceAddedSignal("Actor"):Connect(watch)
	for _, i in CollectionService:GetTagged("Actor") do watch(i) end
	RunService:BindToRenderStep("Voices", Enum.RenderPriority.Camera.Value + 4, step)
end
return Voices
