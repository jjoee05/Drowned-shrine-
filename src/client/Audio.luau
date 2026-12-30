--!nonstrict
-- Everything you hear. Owner: writer.
-- Audio.play(name, where?, opts?) -> handle?   where = nil (flat, in your head) | Vector3 | CFrame | BasePart/Attachment (follows it)
--     opts = { pitch=1, vol=1, loop=false, rolloff=studs, delay=s, fade=s, vary=0.06, group="SFX"|"UI"|"Voice"|"Ambience" }
--     names: Shared/gen/Sounds.regions; a name in Sounds.variants ("step_wood") picks one of its takes, never the same one twice running.
-- handle:stop(fade?)  handle:set({vol, pitch})  handle.alive
-- Audio.music(key?, fade?)   force a piece (title day dawn closing night hushed mission dragon finale ending); nil = let the phase decide again; "" = silence
-- Audio.ambience(list?)      force beds, e.g. {amb_rain=0.6, amb_wind=0.3}; nil = let the place decide
-- Audio.voice(speaker, textLength, where?) -> handle   gibberish speech for a line being typed out; stop() it when the player skips. Ducks the music by itself.
-- Audio.duck(on, key?)       hold the music down (panels, cutscenes). Audio.setVolume(group, 0..1)  groups: Master Music Ambience SFX Voice UI
-- Server: Net "Sound" (name, vector3?, {pitch, vol}); name "music:<key>" / "music:" forces / frees the music.
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Sounds = require(Shared.gen.Sounds) :: any
local Ids = require(Shared.gen.AssetIds) :: any
local Net = require(Shared.Net)
local ClientState = require("./ClientState")
local Audio = {}
local regions, variants, music = Sounds.regions or {}, Sounds.variants or {}, Sounds.music or {}
local groups = {} -- [name] = SoundGroup
local wish = { Master = 1, Music = 1, Ambience = 1, SFX = 1, Voice = 1, UI = 1 } -- player's sliders
local base = { Master = 1, Music = 0.55, Ambience = 0.7, SFX = 0.9, Voice = 0.8, UI = 0.7 } -- our mix
local ducks = {}
local duckNow = 1
local MAX_LIVE = 40
local liveCount = 0
local free = {} -- pooled {sound, att}
local lastTake = {}

local function idOf(file)
	local id = Ids.audio and Ids.audio[file]
	if not id or id == "" or id == 0 then return nil end
	return if type(id) == "number" then "rbxassetid://" .. id else (if string.match(id, "^%d+$") then "rbxassetid://" .. id else id)
end
-- names the game asks for that have no recording of their own: the nearest one in the box, how loud, how high. A recording made later under the asked name wins by itself.
local STAND_IN = {
	shop_bell = { "bell_open" }, shop_open = { "door_open" }, door_bell = { "bell_door" }, raid_bell = { "bell_tower", 1, 1.1 }, whistle = { "phoenix_cry", 0.55, 1.7 }, wand_explode = { "explode" }, wand_good = { "sparkle", 0.9 },
	hushed_reveal = { "sting_hushed" }, hushed_die = { "curse", 0.8, 0.8 }, cat_hiss = { "serpent_hiss", 0.45, 1.8 }, enemy_cast = { "cast_hushed" }, cast = { "cast_power", 0.8 }, cast_big = { "cast_storm" }, bolt_hit = { "hit_magic" }, bolt_wood = { "hit", 0.7, 0.9 },
	bolt_pass = { "flick", 0.35, 0.7 }, hit_tick = { "ui_tick", 0.8, 1.2 }, hit_weak = { "hit_magic", 0.8, 1.35 }, tell_bolt = { "wisp", 0.7, 1.2 }, tell_blow = { "creak", 0.6, 0.8 }, foe_down = { "sting_sold", 0.4, 1.2 }, charge = { "charge_loop" }, charge_full = { "ui_ready", 0.8, 1.2 },
	parry = { "bell_counter", 0.9, 1.5 }, ward_dead = { "ui_error", 0.6 }, ward_ready = { "ward_up", 0.5, 1.3 }, dodged = { "dodge", 0.5, 1.4 }, mend = { "heal", 0.7 }, slam = { "tree_fall", 0.55, 1.7 }, whoosh = { "flick", 0.8, 0.7 },
	chalk = { "quill", 0.9, 0.7 }, creak_soft = { "creak", 0.4, 0.9 }, grain_read = { "wisp", 0.6, 0.8 }, saw_bind = { "wood_crack", 0.7, 0.7 }, wedge = { "chop", 0.8, 1.3 }, knock_wood = { "hit", 0.8, 0.7 }, rope = { "creak", 0.5, 1.4 }, rope_heave = { "creak", 0.8, 1.1 },
	wind_gust = { "cast_storm", 0.5, 0.6 }, tree_crash = { "tree_fall" }, tree_split = { "wood_crack", 1, 0.7 }, birds_scatter = { "crow", 0.8, 1.2 }, snore_small = { "cat_purr", 0.6, 1.2 },
	wight_wake = { "wight_screech", 0.8, 0.8 }, wight_grumble = { "troll_voice", 0.6, 1.3 }, wight_die = { "wood_crack", 0.9, 0.8 }, wight_cry = { "wight_screech", 0.4, 1.6 }, wight_purr = { "cat_purr", 0.8, 0.8 },
	lens = { "unicorn_chime", 0.5, 1.2 }, candle = { "match_light" }, bell_silver = { "bell_counter", 0.9, 1.6 },
}
Audio.standIn = STAND_IN
local function known(name) return regions[name] ~= nil or variants[name] ~= nil end
function Audio.has(name) return known(name) or (STAND_IN[name] ~= nil and known(STAND_IN[name][1])) end
local function take(name)
	local n = variants[name]
	if not n then return name end
	local i = math.random(1, n)
	if n > 1 and lastTake[name] == i then i = i % n + 1 end
	lastTake[name] = i
	return name .. "_" .. i
end
-- ---------------------------------------------------------------- pool
local holder
local function fresh()
	local e = table.remove(free)
	if e and e.sound.Parent then return e end
	local att = Instance.new("Attachment")
	att.Name = "Sfx"
	att.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.Name = "Sfx"
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.Parent = holder
	return { sound = s, att = att }
end
local Handle = {}
Handle.__index = Handle
local dead = setmetatable({ alive = false }, Handle)
function Handle:_free()
	if not self.alive then return end
	self.alive = false
	liveCount -= 1
	if self.tween then self.tween:Cancel() end
	local e = self.e
	if e.sound.Parent then -- the thing it was riding on may have been destroyed
		e.sound:Stop()
		e.sound.Parent = holder
		table.insert(free, e)
	elseif e.att.Parent then
		e.att:Destroy()
	end
end
function Handle:stop(fade)
	if not self.alive or self.stopping then return end
	self.stopping = true
	if not fade or fade <= 0 then
		self:_free()
		return
	end
	if self.tween then self.tween:Cancel() end
	local tw = TweenService:Create(self.e.sound, TweenInfo.new(fade, Enum.EasingStyle.Sine), { Volume = 0 })
	self.tween = tw
	tw:Play()
	task.delay(fade, function() self:_free() end)
end
function Handle:set(o)
	if not self.alive or self.stopping then return end
	if self.tween then
		self.tween:Cancel()
		self.tween = nil
	end
	if o.vol then self.e.sound.Volume = self.vol * o.vol end
	if o.pitch then self.e.sound.PlaybackSpeed = self.pitch * o.pitch end
	if o.pos and self.e.sound.Parent == self.e.att then self.e.att.WorldPosition = o.pos end
end
function Audio.play(name, where, o)
	o = o or {}
	local other = not known(name) and STAND_IN[name]
	if other then
		o = table.clone(o)
		o.vol, o.pitch = (o.vol or 1) * (other[2] or 1), (o.pitch or 1) * (other[3] or 1)
		name = other[1]
	end
	local r = regions[take(name)]
	local id = r and idOf(r.file)
	if not r or not id or (r.len or 0) <= 0 then return dead end
	if liveCount >= MAX_LIVE and not o.loop then return dead end
	if where and not o.loop then -- too far to hear: do not spend a voice on it
		local p = if typeof(where) == "Vector3" then where elseif typeof(where) == "CFrame" then where.Position elseif where:IsA("Attachment") then where.WorldPosition else where.Position
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - p).Magnitude > (o.rolloff or r.rolloff or 90) * 1.3 then return dead end
	end
	local e = fresh()
	local s = e.sound
	local vary = o.vary or (r.loop and 0 or r.vary or 0.05)
	local pitch = (o.pitch or 1) * (1 + (math.random() * 2 - 1) * vary)
	local vol = (r.vol or 1) * (o.vol or 1)
	if typeof(where) == "Vector3" or typeof(where) == "CFrame" then
		e.att.WorldPosition = if typeof(where) == "CFrame" then where.Position else where
		s.Parent = e.att
	elseif typeof(where) == "Instance" then
		s.Parent = where
	else
		s.Parent = holder
	end
	s.RollOffMinDistance = r.near or 7
	s.RollOffMaxDistance = o.rolloff or r.rolloff or 90
	s.SoundGroup = groups[o.group or r.group or "SFX"]
	if s.SoundId ~= id then s.SoundId = id end
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(r.start, r.start + r.len)
	s.LoopRegion = NumberRange.new(r.start, r.start + r.len)
	s.Looped = o.loop == true
	s.PlaybackSpeed = pitch
	s.Volume = vol
	local h = setmetatable({ e = e, alive = true, vol = vol, pitch = pitch, len = r.len }, Handle)
	liveCount += 1
	local function go()
		if not h.alive then return end
		s.TimePosition = r.start
		s:Play()
		if o.fade then
			s.Volume = 0
			h.tween = TweenService:Create(s, TweenInfo.new(o.fade, Enum.EasingStyle.Sine), { Volume = vol })
			h.tween:Play()
		end
		if not o.loop then task.delay(r.len / math.max(0.05, pitch) + 0.08, function() h:_free() end) end
	end
	if o.delay then task.delay(o.delay, go) else go() end
	return h
end
-- ---------------------------------------------------------------- music: two decks, equal-power-ish crossfade
local decks, playing, forced = {}, nil, nil
local function deckFor(key)
	local d = decks[key]
	if d then return d end
	local m = music[key]
	local id = m and idOf(m.file)
	if not id then return nil end
	local s = Instance.new("Sound")
	s.Name = "Music_" .. key
	s.SoundId = id
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(m.start or 0, (m.start or 0) + m.len)
	s.LoopRegion = NumberRange.new((m.start or 0) + (m.intro or 0), (m.start or 0) + m.len)
	s.Looped = m.once ~= true
	s.Volume = 0
	s.SoundGroup = groups.Music
	s.Parent = holder
	d = { sound = s, vol = m.vol or 1, start = m.start or 0 }
	decks[key] = d
	return d
end
local function cross(key, fade)
	if key == playing then return end
	local oldKey = playing
	local old = oldKey and decks[oldKey]
	playing = key
	if old then
		if old.tween then old.tween:Cancel() end
		old.tween = TweenService:Create(old.sound, TweenInfo.new(fade, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Volume = 0 })
		old.tween:Play()
		task.delay(fade + 0.1, function() if playing ~= oldKey then old.sound:Stop() end end)
	end
	local d = key and key ~= "" and deckFor(key)
	if not d then return end
	if d.tween then d.tween:Cancel() end
	if not d.sound.IsPlaying then
		d.sound.Volume = 0
		d.sound.TimePosition = d.start
		d.sound:Play()
	end
	d.tween = TweenService:Create(d.sound, TweenInfo.new(fade, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Volume = d.vol })
	d.tween:Play()
end
local MISSION = { dragon = "dragon", finale = "finale", forage = "night" }
local function wanted()
	if forced then return forced, 1.6 end
	local d = ClientState.data
	local p = d.phase
	if p == "Title" then return "title", 2.5 end
	if p == "Dawn" then return "dawn", 3 end
	if p == "Day" then return "day", 2.5 end
	if p == "Closing" then return "closing", 3 end
	if p == "Finale" then return "finale", 1.2 end
	if p == "Ending" then return "ending", 3 end
	if p == "Night" then
		local m = d.mission
		if m and m.id then return MISSION[m.id] or "mission", 2.5 end
		return "night", 3.5
	end
	return "title", 2.5
end
local function refresh(fade)
	local k, f = wanted()
	cross(k, fade or f)
end
function Audio.music(key, fade)
	forced = key
	refresh(fade)
end
-- ---------------------------------------------------------------- places: ambience beds + room reverb
local R = Enum.ReverbType
local PLACES = {
	Street = { rev = R.Alley, beds = { amb_street = 1 } },
	StreetNight = { rev = R.Alley, beds = { amb_night = 0.8, amb_wind = 0.25 } },
	Shop = { rev = R.LivingRoom, beds = { amb_shop = 1, amb_street = 0.16 } },
	ShopNight = { rev = R.LivingRoom, beds = { amb_shop = 1, amb_night = 0.12 } },
	Hall = { rev = R.Room, beds = { amb_shop = 0.8, amb_street = 0.12 } },
	HallNight = { rev = R.StoneRoom, beds = { amb_shop = 0.7, amb_wind = 0.15 } },
	Finale = { rev = R.StoneRoom, beds = { amb_hush = 0.9, amb_wind = 0.25 } },
	Area_oak = { rev = R.Forest, beds = { amb_forest = 1, amb_wind = 0.25 } },
	Area_road = { rev = R.Forest, beds = { amb_forest = 0.8, amb_wind = 0.15 } }, Area_road2 = { rev = R.Forest, beds = { amb_forest = 0.8, amb_wind = 0.15 } }, Area_road3 = { rev = R.Forest, beds = { amb_forest = 0.8, amb_wind = 0.15 } },
	Area_wood = { rev = R.Forest, beds = { amb_forest = 0.6, amb_hush = 0.45 } },
	Area_bridge = { rev = R.Mountains, beds = { amb_river = 1, amb_night = 0.4 } },
	Area_glade = { rev = R.Forest, beds = { amb_forest = 0.8, amb_night = 0.4 } },
	Area_church = { rev = R.Cave, beds = { amb_water = 1, amb_hush = 0.2 } },
	Area_cliffs = { rev = R.Mountains, beds = { amb_storm = 1, amb_wind = 0.8 } },
	Area_mountain = { rev = R.Mountains, beds = { amb_wind = 1, amb_fire = 0.12 } },
}
local area, forcedBeds, curPlace = "Street", nil, nil
local beds = {} -- [name] = {h, vol}
local function placeNow()
	if string.sub(area, 1, 5) == "Area_" and PLACES[area] then return area end
	local d = ClientState.data
	local p = d.phase
	if p == "Finale" then return "Finale" end
	local night = p == "Night" or p == "Closing"
	local cam = workspace.CurrentCamera
	local pos = cam and cam.CFrame.Position or Vector3.zero
	local inside = (d.stage or 1) >= 3 and pos.Z > 0.5 and pos.Z < 96 and math.abs(pos.X) < 46 and pos.Y > -20 and pos.Y < 90
	if not inside then return night and "StreetNight" or "Street" end
	return ((d.stage or 1) >= 5 and "Hall" or "Shop") .. (night and "Night" or "")
end
local function setBeds(list, fade)
	for n, b in beds do
		if not list[n] then
			b.h:stop(fade)
			beds[n] = nil
		end
	end
	for n, v in list do
		local b = beds[n]
		if not b or not b.h.alive then
			local h = Audio.play(n, nil, { loop = true, vol = v, fade = fade, vary = 0, group = "Ambience" })
			if h.alive then
				h.e.sound.TimePosition = regions[n].start + math.random() * regions[n].len * 0.8
				beds[n] = { h = h, vol = v }
			end
		elseif math.abs(b.vol - v) > 0.01 then
			b.vol = v
			if b.h.tween then b.h.tween:Cancel() end
			b.h.tween = TweenService:Create(b.h.e.sound, TweenInfo.new(fade, Enum.EasingStyle.Sine), { Volume = (regions[n].vol or 1) * v })
			b.h.tween:Play()
		end
	end
end
local function refreshPlace(force)
	local key = placeNow()
	if key == curPlace and not force then return end
	curPlace = key
	SoundService.AmbientReverb = PLACES[key].rev
	setBeds(forcedBeds or PLACES[key].beds, 1.8)
end
function Audio.ambience(list)
	forcedBeds = list
	refreshPlace(true)
end
-- lonely one-offs so that a place is never a loop: owls, crows, a far tower bell, creaks
local ODD = {
	Street = { { "crow", 40 }, { "cat_meow", 90 }, { "bell_tower", 120 }, { "coins", 70 } }, StreetNight = { { "owl", 26 }, { "cat_meow", 70 }, { "bell_tower", 110 } },
	Shop = { { "creak", 30 }, { "cat_purr", 120 } }, ShopNight = { { "creak", 20 }, { "owl", 60 } }, Hall = { { "creak", 26 } }, HallNight = { { "creak", 18 } }, Finale = { { "creak", 9 } },
	Area_oak = { { "owl", 22 }, { "tree_groan", 45 } }, Area_road = { { "owl", 40 }, { "crow", 70 } }, Area_wood = { { "tree_groan", 16 }, { "crow", 40 } }, Area_bridge = { { "owl", 30 } }, Area_glade = { { "owl", 34 } },
	Area_church = { { "drip", 5 } }, Area_cliffs = { { "thunder", 17 } }, Area_mountain = { { "crow", 24 }, { "thunder", 60 } },
}
local nextOdd = {}
local function oddments(now)
	local l = ODD[curPlace or ""]
	local cam = workspace.CurrentCamera
	if not l or not cam then return end
	for _, o in l do
		local k = curPlace .. o[1]
		if not nextOdd[k] then nextOdd[k] = now + o[2] * (0.3 + math.random()) end
		if now >= nextOdd[k] then
			nextOdd[k] = now + o[2] * (0.6 + math.random() * 0.9)
			local a = math.random() * math.pi * 2
			Audio.play(o[1], cam.CFrame.Position + Vector3.new(math.cos(a) * 38, 8, math.sin(a) * 38), { vol = 0.5, rolloff = 160, group = "Ambience" })
		end
	end
end
-- ---------------------------------------------------------------- voices
local VOICE = { -- region stem, pitch, blips per second, pitch spread
	ambrose = { "v_ambrose", 1, 7.2, 0.1 }, hollow = { "v_hollow", 1, 5.6, 0.025 }, brack = { "v_brack", 1, 8, 0.1 }, pip = { "v_pip", 1, 10, 0.14 },
	tansy = { "v_tansy", 1, 7.4, 0.12 }, grumbold = { "troll_voice", 1, 4.2, 0.08 }, hushed = { "v_hushed", 1, 4.5, 0.04 },
}
local CUST = { "v_low", "v_high", "v_old", "v_young" }
function Audio.voice(speaker, textLength, where)
	local key = string.lower(tostring(speaker or ""))
	if key == "narrator" or key == "you" or key == "" then return dead end
	local v = VOICE[key]
	if not v then -- a customer: the name always gives the same voice
		local h = 7
		for i = 1, #key do h = (h * 31 + string.byte(key, i)) % 99991 end
		v = { CUST[h % #CUST + 1], 0.88 + (h % 25) / 100, 6.5 + h % 3, 0.1 }
	end
	local ctl = { alive = true }
	Audio.mumbling = ctl
	local tag = {}
	ducks[tag] = 0.45
	function ctl:stop()
		if not self.alive then return end
		self.alive = false
		ducks[tag] = nil
		if self.h then self.h:stop(0.05) end
	end
	task.spawn(function()
		local dur = math.clamp((textLength or 40) / 26, 0.5, 5)
		local n = math.max(2, math.floor(dur * v[3]))
		for i = 1, n do
			if not ctl.alive then return end
			local x = i / n
			local lilt = 1 + math.sin(x * 5.1 + #key) * v[4] * 0.6 - x * v[4] * 0.5 -- sentences fall at the end
			if math.random() > 0.12 or i == 1 then ctl.h = Audio.play(v[1], where, { pitch = v[2] * lilt, vary = v[4] * 0.6, group = "Voice", rolloff = 70 }) end
			task.wait((1 / v[3]) * (0.75 + math.random() * 0.5) * (if math.random() < 0.1 then 1.9 else 1))
		end
		ctl:stop()
	end)
	return ctl
end
-- ---------------------------------------------------------------- mix
function Audio.hushVoice() if Audio.mumbling then Audio.mumbling:stop() end end -- somebody is really speaking (client/Voices)
function Audio.level(group) return (wish[group] or 1) * (wish.Master or 1) end
function Audio.duck(on, key) ducks[key or "panel"] = if on then 0.5 else nil end
function Audio.setVolume(group, v)
	wish[group] = math.clamp(v, 0, 1)
	local g = groups[group]
	if g and group ~= "Music" then g.Volume = base[group] * wish[group] end
end
function Audio.init()
	holder = Instance.new("Folder")
	holder.Name = "CrookedAudio"
	holder.Parent = SoundService
	SoundService.RolloffScale = 1
	SoundService.DistanceFactor = 3.25
	local master = Instance.new("SoundGroup")
	master.Name = "Master"
	master.Parent = SoundService
	groups.Master = master
	for _, n in { "Music", "Ambience", "SFX", "Voice", "UI" } do
		local g = Instance.new("SoundGroup")
		g.Name = n
		g.Volume = base[n]
		g.Parent = master
		groups[n] = g
	end
	local glue = Instance.new("CompressorSoundEffect") -- keeps an explosion from flattening the room
	glue.Threshold = -14
	glue.Ratio = 3
	glue.Attack = 0.02
	glue.Release = 0.25
	glue.GainMakeup = 0
	glue.Parent = groups.SFX
	Net.on("Sound", function(name, pos, params)
		if type(name) ~= "string" then return end
		local m = string.match(name, "^music:(.*)$")
		if m then Audio.music(if m == "" then nil else m) else Audio.play(name, pos, params) end
	end)
	Net.on("Teleported", function(key)
		area = if type(key) == "string" then key else "Street"
		refreshPlace(true)
	end)
	ClientState.changed:Connect(function(patch)
		if patch.phase or patch.mission ~= nil then
			if patch.phase and forced and forced ~= "" then forced = nil end
			refresh()
		end
		if patch.phase and patch.phase ~= "Night" and patch.phase ~= "Finale" then area = if ClientState.data.stage == 1 and patch.phase ~= "Title" then "Area_road" else "Street" end
		if patch.phase or patch.stage then refreshPlace(true) end
	end)
end
function Audio.start()
	task.spawn(function()
		local list = {}
		for file in Sounds.files or {} do
			local id = idOf(file)
			if id then
				local s = Instance.new("Sound")
				s.SoundId = id
				table.insert(list, s)
			end
		end
		if #list > 0 then pcall(function() ContentProvider:PreloadAsync(list) end) end
		for _, s in list do s:Destroy() end
	end)
	refresh(3)
	refreshPlace(true)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		local want = 1
		for _, v in ducks do want = math.min(want, v) end
		duckNow += (want - duckNow) * (1 - math.exp(-dt * (if want < duckNow then 7 else 1.8)))
		groups.Music.Volume = base.Music * wish.Music * duckNow
		acc += dt
		if acc > 0.4 then
			acc = 0
			refreshPlace(false)
			oddments(os.clock())
		end
	end)
end
return Audio
