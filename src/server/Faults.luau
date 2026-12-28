--!nonstrict
-- THE BLACK BOX. Owner: home lead. Jamie plays on an Xbox with no developer console, so the game remembers its own faults and how smoothly it ran.
-- What is kept: error and warning texts (names and numbers of people taken out), how often, server or client, the phase, frames a second, and the kind of device. Nothing about who played.
-- Read back by deploy/engine_tests/9_faults.luau (runs after every publish, or on a push to branch wandshop-faults).
local DataStoreService = game:GetService("DataStoreService")
local LogService = game:GetService("LogService")
local PlayersService = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Faults = {}
local MAX, PERF, EVERY, PER_PLAYER = 120, 80, 75, 40
local seen: { [string]: any }, perf, dirty = {}, {}, false
local count, budget = 0, setmetatable({}, { __mode = "k" })
local store: any = nil
local function phase(): string
	local ok, S = pcall(require, script.Parent.State)
	return if ok and S.data then `{S.data.phase} day {S.data.day} shop {S.data.stage}` else "boot"
end
local function clean(s: any): string
	s = string.sub(tostring(s), 1, 420)
	for _, p in PlayersService:GetPlayers() do
		for _, n in { p.Name, p.DisplayName } do
			if #n > 2 then s = string.gsub(s, (string.gsub(n, "%p", "%%%0")), "<player>") end
		end
	end
	return (string.gsub(s, "%d%d%d%d%d%d+", "#"))
end
function Faults.note(where: string, text: any)
	local m = clean(text)
	local k = where .. string.gsub(m, "%-?%d+%.%d+", "#")
	local e = seen[k]
	if e then e.n += 1
	elseif count < MAX then
		count += 1
		seen[k] = { m = m, w = where, n = 1, p = phase(), v = game.PlaceVersion, t = os.time() }
	end
	dirty = true
end
function Faults.flush()
	if not store or not dirty then return end
	dirty = false
	local mine, runs = seen, perf
	seen, perf, count = {}, {}, 0
	local ok = pcall(function()
		store:UpdateAsync("log", function(old)
			old = old or { faults = {}, perf = {} }
			for _, e in mine do table.insert(old.faults, 1, e) end
			for _, e in runs do table.insert(old.perf, 1, e) end
			while #old.faults > MAX do table.remove(old.faults) end
			while #old.perf > PERF do table.remove(old.perf) end
			return old
		end)
	end)
	if not ok then -- keep them for the next try
		for k, e in mine do if not seen[k] then seen[k] = e count += 1 end end
		dirty = true
	end
end
local function number(x: any, hi: number): number? return if type(x) == "number" and x == x and x >= 0 and x < hi then math.floor(x * 10) / 10 else nil end
function Faults.init()
	local ok, s = pcall(function() return DataStoreService:GetDataStore("CrookedFaults_1") end)
	if ok then store = s end
	LogService.MessageOut:Connect(function(text, kind)
		if kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning then Faults.note("server", text) end
	end)
end
function Faults.start()
	Net.on("Fault", function(player, kind, a, b)
		local left = budget[player] or PER_PLAYER
		if left <= 0 then return end
		if kind == "fault" and type(a) == "string" then
			budget[player] = left - 1
			Faults.note("client", a)
		elseif kind == "perf" and type(a) == "table" then
			budget[player] = left - 0.2
			table.insert(perf, {
				fps = number(a.fps, 1000), low = number(a.low, 1000), mem = number(a.mem, 1e5), dev = if type(a.dev) == "string" then string.sub(a.dev, 1, 12) else "?",
				q = number(a.q, 100), n = #PlayersService:GetPlayers(), p = phase(), v = game.PlaceVersion, t = os.time(),
			})
			if #perf > PERF then table.remove(perf, 1) end
			dirty = true
		end
	end)
	task.spawn(function()
		while true do
			task.wait(EVERY)
			Faults.flush()
		end
	end)
	game:BindToClose(Faults.flush)
end
return Faults
