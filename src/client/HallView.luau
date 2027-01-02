--!nonstrict
-- WHAT ONE HEARS IN THE GUILD HALL. Owner: nights. (The light is Shared/Moods.Area_hall, day.) The fire sits in the hearth and the talk at the tables, so that with closed eyes one knows where one stands; the more people, the more talk.
-- Outside the carriage door a horse waits; when a party drives off everybody hears it go. Who comes in, comes through the door. Beds, echo and the odd creak: Audio.PLACES.Area_hall.
local RS = game:GetService("ReplicatedStorage")
local HallView = { FOLK = 5 } -- the Guild's own people, who are always there
local function opt(n)
	local m = script.Parent:FindFirstChild(n)
	local ok, r = pcall(require, m)
	return m and ok and r or nil
end
function HallView.talk(people: number): number return math.clamp(0.1 + 0.035 * people, 0, 0.5) end
function HallView.start()
	local Audio, Atmosphere, ClientState = opt("Audio"), opt("Atmosphere"), opt("ClientState")
	if Atmosphere and Atmosphere.set then pcall(Atmosphere.set, "Area_hall", 0) end -- whatever order the news comes in, this is the hall and nothing else
	if not Audio or not ClientState then return end
	pcall(Audio.music, "closing", 3)
	local function at(name) -- where it is in the room, or nil while the room is not here yet
		local map = workspace:FindFirstChild("Area_hall")
		local mk = map and map:FindFirstChild("Markers")
		local m = mk and mk:FindFirstChild(name)
		return m and m.Position
	end
	local function play(name, where, o) if where then local ok, h = pcall(Audio.play, name, where, o) return ok and h or nil end return nil end
	local fire, talk, loud, base = nil, nil, 0, 1
	local D = ClientState.data
	local function count() local n = 0 for _ in D.players or {} do n += 1 end return n end
	local here, driving = nil, {}
	local up = Vector3.new(0, 4, 0)
	local function news()
		-- who has come, who has gone
		local now = {}
		for uid in D.players or {} do now[uid] = true end
		if here then
			for uid in now do
				if not here[uid] then
					play("door_open", at("LaneDoor"), { vol = 0.8, rolloff = 110 })
					play("door_close", at("LaneDoor"), { vol = 0.7, rolloff = 110, delay = 1.6 })
					break
				end
			end
		end
		here = now
		-- a carriage is called: it rolls up. It drives off: hooves, faster and then farther
		local seen = {}
		for _, q in D.parties or {} do
			seen[q.leader] = true
			if driving[q.leader] == nil then
				driving[q.leader] = false
				play("chain", at("Coach"), { vol = 0.5, rolloff = 90 })
				play("unicorn_snort", at("Coach"), { vol = 0.5, rolloff = 90, pitch = 0.72, delay = 0.8 }) -- the carriage horse
			end
			if q.going and not driving[q.leader] then
				driving[q.leader] = true
				local c = at("Coach")
				if c then
					play("gate", c, { vol = 0.6, rolloff = 130 })
					task.spawn(function()
						task.wait(0.9)
						for i = 1, 16 do
							play("hoof", c + Vector3.new(-i * 2.4, 0, 0), { vol = 0.75 * (1 - i / 20), rolloff = 130, pitch = 0.9 })
							task.wait(math.max(0.17, 0.42 - i * 0.03))
						end
					end)
				end
			end
		end
		for k in driving do if not seen[k] then driving[k] = nil end end
		local want = HallView.talk(count() + HallView.FOLK)
		if talk and talk.alive and math.abs(want - loud) > 0.01 then
			loud = want
			talk:set({ vol = want / base }) -- a handle counts from what it was begun with
		end
	end
	ClientState.changed:Connect(function(patch) if patch.players or patch.parties then news() end end)
	task.spawn(function()
		local horse = 12
		while true do
			if not fire or not fire.alive then
				local h = at("Hearth")
				fire = h and play("amb_fire", h + up, { loop = true, vol = 1, rolloff = 62, fade = 1.5, vary = 0, group = "Ambience" })
			end
			if not talk or not talk.alive then
				local a, b = at("Seat1"), at("Seat12")
				loud = HallView.talk(count() + HallView.FOLK)
				base = loud
				talk = a and b and play("murmur", a:Lerp(b, 0.5) + up, { loop = true, vol = loud, rolloff = 75, fade = 2, vary = 0, group = "Ambience" })
			end
			task.wait(1)
			horse -= 1
			if horse <= 0 then
				horse = 14 + math.random(0, 16)
				play(if math.random() < 0.3 then "unicorn_snort" else "hoof", at("Coach"), { vol = 0.4, rolloff = 60, pitch = 0.72 })
			end
		end
	end)
	HallView.live = function() return fire, talk end
end
return HallView
