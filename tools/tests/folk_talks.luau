--!nocheck
-- lune run tools/tests/folk_talks : client/Voices itself, in a small fake game: one line by both roads is one voice; a new line stops the old; skipping, closing and leaving stop it; silence afterwards. Owner: characters.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local function signal() local l = {} return { Connect = function(_, f) table.insert(l, f) return { Disconnect = function() end } end, Fire = function(_, ...) for _, f in l do f(...) end end } end
local clock, later = 100, {}
local function actor(who)
	local at, sig = { Who = who, Anim = "talk" }, {}
	local a = { Parent = true, Name = who, CFrame = R.CFrame.new() }
	function a:GetAttribute(k) return at[k] end
	function a:SetAttribute(k, v) at[k] = v if sig[k] then sig[k]:Fire() end end
	function a:GetAttributeChangedSignal(k) sig[k] = sig[k] or signal() return sig[k] end
	function a:IsA(c) return c == "BasePart" end
	return a
end
local wat, nan = actor("wat"), actor("nan")
local rigs = { [wat] = { mem = {}, person = "wat" }, [nan] = { mem = {}, person = "nan" } }
for _, r in rigs do function r:boneCF() return R.CFrame.new(0, 5, 0) end end
local living, played, ducked, step, net = {}, 0, nil, nil, {}
local Audio = { duck = function(on) ducked = on end, ready = function() return true end }
function Audio.play(name, where, o)
	played += 1
	local h = { alive = true, name = name, ends = clock + 0.7 }
	function h:stop() self.alive = false end
	function h:set() end
	table.insert(living, h)
	return h
end
local function count() local c = 0 for _, h in living do if h.ends < clock then h.alive = false end if h.alive then c += 1 end end return c end
local function mod(p) return luau.load(fs.readFile(p), { debugName = p })() end
local mods = { PeopleWay = mod("src/shared/PeopleWay.luau"), FolkWords = mod("src/shared/FolkWords.luau"), Net = { on = function(k, f) net[k] = f end }, ["./ActorRenderer"] = { rigOf = function(i) return rigs[i] end }, ["./Audio"] = Audio, ["./FolkGaze"] = { talking = function() end }, ["./FolkVoice"] = mod("src/client/FolkVoice.luau") }
local Shared = { PeopleWay = "PeopleWay", FolkWords = "FolkWords", Net = "Net" }
local services = {
	CollectionService = { GetInstanceAddedSignal = function() return signal() end, GetTagged = function() return { wat, nan } end },
	RunService = { BindToRenderStep = function(_, _, _, f) step = f end },
	ReplicatedStorage = { WaitForChild = function() return Shared end },
}
local env = setmetatable({
	game = { GetService = function(_, k) return services[k] end }, require = function(k) return mods[k] end, os = { clock = function() return clock end }, workspace = {}, Enum = { RenderPriority = { Camera = { Value = 200 } } },
	Instance = { new = function() return { } end }, Vector3 = { one = R.Vector3.new(1, 1, 1) }, CFrame = R.CFrame, typeof = function(x) return if x == wat or x == nan then "Instance" else typeof(x) end,
	task = { defer = function(f) table.insert(later, f) end },
}, { __index = getfenv() })
local Voices = luau.load(fs.readFile("src/client/Voices.luau"), { debugName = "Voices", environment = env })()
Voices.start()
local function run(s)
	local most, talked = 0, 0
	for _ = 1, math.floor(s * 60) do
		local l = later
		later = {}
		for _, f in l do f() end
		clock += 1 / 60
		step(1 / 60)
		most = math.max(most, count())
		if rigs[wat].mem.voice and rigs[nan].mem.voice then most = 9 end
		if rigs[wat].mem.voice or rigs[nan].mem.voice then talked += 1 / 60 end
	end
	return most, talked
end
local serial = 0
local function say(a, text, mood)
	serial += 1
	a:SetAttribute("Say", serial .. "|" .. text)
	net.Dialogue({ text = text, mood = mood, speaker = a.Name, actor = a })
	return Audio.voicer(a.Name, #text, a)
end
local LINE = "Good evening. I want a wand that does not argue with me. Have you got one?"
say(wat, LINE)
local most, talked = run(8)
check(most == 1, "one line, " .. most .. " voices") check(Voices.spoken == 1, "one line was said " .. Voices.spoken .. " times") check(talked > 2 and talked < 5.4, "he talked for " .. talked .. " s")
check(rigs[wat].mem.voice == nil and count() == 0 and not Voices.now(), "still going after the line") check(ducked == false, "the music stays down")
say(wat, LINE) run(0.8) say(nan, "Mind yourselves, some of us are cold.")
most = run(0.5)
check(most == 1, "two people at once") check(rigs[wat].mem.voice == nil and rigs[nan].mem.voice ~= nil, "the first one goes on over the second")
nan:SetAttribute("Say", "999|") run(0.1)
check(not Voices.now() and count() == 0, "hushed, and still talking")
local h = say(wat, LINE) run(0.5) h:stop(0.15) check(not Voices.now(), "skipped, and still talking")
h = say(nan, LINE) run(#LINE / 52) h:stop(0.15) check(Voices.now() ~= nil, "cut off when the letters were all there") h:stop(0.1) check(not Voices.now(), "the paper is gone, and still talking")
say(wat, LINE) run(0.5) net.Dialogue(nil) check(not Voices.now(), "the scene is over, and still talking")
say(wat, LINE, "angry") run(0.3) check(rigs[wat].mem.tone == "cross", "cross, but sounds " .. tostring(rigs[wat].mem.tone))
wat.Parent = nil run(0.1) check(not Voices.now() and count() == 0, "gone home, and still talking")
Audio.voicer("tansy", 40, nil) most, talked = run(5) check(most == 1 and not Voices.now(), "a voice from a panel")
print(if bad == 0 then `FOLK TALKS OK ({n} checks, {played} words played)` else `{bad} of {n} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
