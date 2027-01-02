--!nonstrict
-- FROM ONE SERVER TO ANOTHER. Owner: nights. Reserves a server, leaves a note for it (Shared/HallMode reads it), and sends people there together.
--   Link.hall(n) → code | nil      a hall with room for n: one that is open, or a new one
--   Link.test(owner) → code | nil  the owner's own test hall, in no list
--   Link.front(players) → bool     back to the first screen (server/Demo)
--   Link.shop(host) → code | nil   a new server for that player's own shop
--   Link.send(code, players, first?) → true | false, why      `first` goes ahead of the others: whoever arrives first in a shop opens his own
--   Link.keep(count)               a hall says it is there and how full it is (every 20 s); Link.drop() it is closing
local Link = { SEATS = 12, FRESH = 70 }
local function place() return game:GetService("TeleportService") end
local function memory() return game:GetService("MemoryStoreService") end
local function notes() return memory():GetHashMap("Servers_1") end
local function halls() return memory():GetSortedMap("Halls_1") end
function Link.seats(): number -- never more than Roblox lets in
	local ok, n = pcall(function() return game:GetService("Players").MaxPlayers end)
	return if ok and type(n) == "number" and n > 0 then math.min(Link.SEATS, n) else 4
end
local function try(fn, times)
	local err
	for i = 1, times or 3 do
		local ok, a, b = pcall(fn)
		if ok then return true, a, b end
		err = a
		task.wait(0.5 * i)
	end
	return false, err
end
local function reserve(note)
	local ok, code, id = try(function() return place():ReserveServer(game.PlaceId) end)
	if not ok or not code or not id then warn("[Link] no server: " .. tostring(code)) return nil end
	local put, why = try(function() notes():SetAsync(id, note, 6 * 3600) end)
	if not put then warn("[Link] no note: " .. tostring(why)) return nil end -- without it a hall would open as somebody's shop
	return code, id
end
function Link.shop(host: Player): string?
	return (reserve({ kind = "shop", host = tostring(host.UserId) }))
end
function Link.test(p: Player, from: string?): string? -- a hall for the game's owner alone (server/HallTest). It is never put on the list of halls: no carriage finds it
	return (reserve({ kind = "hall", test = tostring(p.UserId), from = from }))
end
function Link.hall(n: number): string?
	local ok, list = try(function() return halls():GetRangeAsync(Enum.SortDirection.Ascending, 50) end, 2)
	if ok and type(list) == "table" then
		for _, e in list do
			local took = nil
			local done = pcall(function()
				halls():UpdateAsync(e.key, function(v) -- two parties at once: the second sees the first one's seats taken
					took = nil
					if type(v) ~= "table" or os.time() - (v.at or 0) > Link.FRESH or (v.n or 0) + n > Link.seats() then return nil end
					v.n += n
					took = v.code
					return v
				end, Link.FRESH)
			end)
			if done and took then return took end
		end
	end
	local code, id = reserve({ kind = "hall" })
	if not code then return nil end
	pcall(function() halls():SetAsync(id, { code = code, n = n, at = os.time() }, Link.FRESH) end)
	return code
end
function Link.keep(count: number)
	return (pcall(function()
		halls():UpdateAsync(game.PrivateServerId, function(v)
			if type(v) ~= "table" then return nil end
			v.n, v.at = count, os.time()
			return v
		end, Link.FRESH)
	end))
end
function Link.drop() pcall(function() halls():RemoveAsync(game.PrivateServerId) end) end
local function go(code, who)
	local o = Instance.new("TeleportOptions")
	o.ReservedServerAccessCode = code
	return try(function() place():TeleportAsync(game.PlaceId, who, o) end, 2)
end
function Link.front(who: { Player }): boolean -- back to the first screen: any open server of this place
	return (try(function() place():TeleportAsync(game.PlaceId, who) end, 2))
end
function Link.send(code: string, who: { Player }, first: Player?): (boolean, string?)
	local rest = {}
	for _, p in who do if p.Parent and p ~= first then table.insert(rest, p) end end
	if first then
		if not first.Parent then return false, "gone" end
		local ok, why = go(code, { first })
		if not ok then return false, tostring(why) end
		local t = 0
		while first.Parent and t < 20 do t += task.wait(0.2) end
		if first.Parent then return false, "stuck" end -- he never left: nobody follows
		if #rest > 0 then task.wait(1.5) end
	end
	if #rest == 0 then return true end
	local ok, why = go(code, rest)
	return ok, if ok then nil else tostring(why)
end
return Link
