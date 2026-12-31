--!nonstrict
-- People who talk, in a language nobody knows and everybody understands. Owner: characters.
-- ONE voice for one line, and one line at a time: they are at a counter, not in a choir. There is no speech of Roblox's here any more, and nobody reads the subtitles out.
-- Two roads lead here and both end in begin(): the server's Actor.say (attribute Say = "<n>|<text>") and a panel's Audio.voice(speaker, #text, actor). The same line by both roads is still one voice.
-- client/FolkVoice decides the words; the mouth, the head and the hands follow them: rig.mem.voice (0..1, nil = silent), .tone (how it is meant), .asking (0..1). It ends when the line ends, is skipped or closed.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Way = require(Shared.PeopleWay) :: any
local Words = require(Shared.FolkWords) :: any
local Net = require(Shared.Net)
local ActorRenderer = require("./ActorRenderer")
local Audio = require("./Audio")
local Folk = require("./FolkVoice")
local Gaze = require("./FolkGaze")
local Voices = { spoken = 0, live = 0 }
local now = nil :: any -- the line being said
local last = nil :: any -- the last line the server showed: { text, mood, speaker, actor, at }
local TYPE = 52 -- letters a second on the screen (UI/Dialogue)
local mouth = nil :: any
local FALL = { low = { "v_low", 0.92 }, man = { "v_low", 1.08 }, oldman = { "v_old", 0.9 }, woman = { "v_high", 0.95 }, oldwoman = { "v_old", 1.25 }, youth = { "v_young", 1.05 } } -- until the new sounds are uploaded
local function lips()
	if mouth and mouth.Parent then return mouth end
	mouth = Instance.new("Part")
	mouth.Name, mouth.Anchored, mouth.CanCollide, mouth.CanQuery, mouth.CanTouch, mouth.Transparency, mouth.Size = "Mouth", true, false, false, false, 1, Vector3.one * 0.2
	mouth.Parent = workspace
	return mouth
end
local function quiet(rig)
	if rig then rig.mem.voice, rig.mem.asking, rig.mem.line = nil, nil, nil end
end
function Voices.hush(fade: number?)
	local s = now
	if not s then return end
	now = nil
	s.over = true
	if s.h and s.h.alive then s.h:stop(fade or 0.06) end
	quiet(s.inst and ActorRenderer.rigOf(s.inst))
	Gaze.talking(nil)
	Audio.duck(false, "voice")
end
function Voices.seconds(text: string): number return math.clamp(1.7 + #text * 0.052, 2.4, 7.5) - 0.45 end -- how long the line stays (server/Cast.seconds), less a breath
local function head(inst)
	local rig = inst and inst.Parent and ActorRenderer.rigOf(inst)
	return rig, rig and rig:boneCF("Head")
end
local function begin(inst, who, text, mood, anim)
	if #text < 2 then return nil end
	if now and now.text == text and now.inst == inst and os.clock() - now.t0 < 3 then return now end -- the other road was quicker
	Voices.hush()
	local rig = head(inst)
	local person = rig and rig.person
	local voice = Folk.person(person and Way[person], 0, person or who)
	local manner = Folk.manner(text, mood, anim)
	local s = { inst = inst, who = who, text = text, t0 = os.clock(), i = 0, plan = Folk.plan(Words, text, voice, manner, Voices.seconds(text)), voice = voice, flat = inst == nil }
	if #s.plan.words == 0 then return nil end
	now = s
	if rig then rig.mem.tone = manner end
	Voices.spoken += 1
	Gaze.talking(inst)
	Audio.duck(true, "voice")
	return s
end
local function sound(s, w)
	if s.h and s.h.alive then s.h:stop(0.03) end -- never two, not even for the tail of a word
	local where = if s.flat then nil else lips()
	s.h, s.w = Audio.play(w.name, where, { pitch = w.pitch * w.from, vol = w.vol, vary = 0, group = "Voice", rolloff = 60 }), w
	if not s.h.alive and not Audio.ready(w.name) then -- not uploaded yet: the old little sounds, in the same rhythm
		local f = FALL[s.voice.throat]
		s.h = Audio.play(f[1], where, { pitch = f[2] * s.voice.pitch * w.from, vol = w.vol, vary = 0.02, group = "Voice", rolloff = 60 })
		s.w = nil
	end
end
local function step()
	local s = now
	if not s then return end
	local rig, h
	if not s.flat then
		rig, h = head(s.inst)
		if not s.inst.Parent then return Voices.hush() end
		if h then lips().CFrame = h * CFrame.new(0, 0.1, -0.35) elseif s.inst:IsA("BasePart") then lips().CFrame = s.inst.CFrame * CFrame.new(0, 5, 0) end
	end
	local t = os.clock() - s.t0
	local nextWord = s.plan.words[s.i + 1]
	if nextWord and t >= nextWord.at then
		if t - nextWord.at > 0.12 then -- the machine stumbled: the line waits for it, words do not pile up
			s.t0 += t - nextWord.at
			t = nextWord.at
		end
		s.i += 1
		sound(s, nextWord)
	end
	local w = s.w
	if w and s.h and s.h.alive and w.from ~= w.to then s.h:set({ pitch = (w.from + (w.to - w.from) * math.clamp((t - w.at) / w.len, 0, 1)) / w.from }) end
	if t > s.plan.len + 0.05 then return Voices.hush() end
	if rig then
		local open, asking = Folk.at(s.plan, t)
		rig.mem.voice, rig.mem.asking = open, if asking > 0 then asking else nil
		rig.mem.line, rig.mem.lineT = Folk.score(s.plan), t
	end
end
local function shown(inst, text) -- how the server said it was meant, if it said
	if last and last.text == text and os.clock() - last.at < 2 then return last.mood end
	return inst and inst:GetAttribute("Mood")
end
local function watch(inst)
	local n = 0
	local function said()
		local v = inst:GetAttribute("Say")
		local text = type(v) == "string" and string.match(v, "^%d+|(.*)$")
		if not text then return end
		n += 1
		local mine = n
		task.defer(function() -- the subtitle's own message comes in the same breath: it knows the mood
			if mine ~= n or not inst.Parent then return end
			if text == "" then
				if now and now.inst == inst then Voices.hush() end
			else begin(inst, inst:GetAttribute("Who") or inst.Name, text, shown(inst, text), inst:GetAttribute("Anim")) end
		end)
	end
	inst:GetAttributeChangedSignal("Say"):Connect(said)
end
-- a panel shows a line letter by letter and wants it said. It tells us how long the words are, not the words: we know them from the server's message
local function panel(speaker, length, where)
	local h = { alive = true, born = os.clock(), len = length or 40 }
	function h:stop(fade)
		if not self.alive then return end
		-- the letters are all there: the voice may finish its sentence. Skipped, or the paper is gone: it stops at once
		if fade == 0.15 and os.clock() - self.born > self.len / TYPE - 0.25 then return end
		self.alive = false
		if self.s and self.s == now then Voices.hush() end
	end
	function h:set() end
	task.defer(function()
		if not h.alive then return end
		local inst = if typeof(where) == "Instance" then where else nil
		local text = if last and #last.text == length and os.clock() - last.at < 2 then last.text else nil
		if not text and inst then
			local v = inst:GetAttribute("Say")
			text = type(v) == "string" and string.match(v, "^%d+|(.*)$") or nil
			if text and #text ~= length then text = nil end
		end
		if not text then text = string.rep("mora li ", math.max(1, math.floor((length or 40) / 9))) .. "." end -- nobody told us: so many beats of anything
		h.s = begin(inst, tostring(speaker), text, shown(inst, text), inst and inst:GetAttribute("Anim"))
	end)
	return h
end
function Voices.start()
	Audio.voicer = panel
	Net.on("Dialogue", function(d)
		if type(d) == "table" and type(d.text) == "string" then last = { text = d.text, mood = d.mood, speaker = d.speaker, actor = d.actor, at = os.clock() } elseif d == nil then
			last = nil
			Voices.hush()
		end
	end)
	CollectionService:GetInstanceAddedSignal("Actor"):Connect(watch)
	for _, i in CollectionService:GetTagged("Actor") do watch(i) end
	ActorRenderer.heard = function(cf, seed, n) -- somebody's palms have met: each pair of hands has its own sound, and no two claps are quite as loud
		if not cf or not Audio.ready("fv_clap1") then return end
		Audio.play("fv_clap" .. 1 + math.floor(seed) % 6, cf.Position, { pitch = 0.94 + 0.12 * ((seed * 7.31 + n * 0.37) % 1), vol = 0.32 + 0.16 * ((n * 0.61 + seed) % 1), vary = 0.04, group = "SFX" })
	end
	RunService:BindToRenderStep("Voices", Enum.RenderPriority.Camera.Value + 4, step)
end
Voices.say = begin
function Voices.now() return now end
return Voices
