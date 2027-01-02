--!nonstrict
-- IS THIS SERVER THE GUILD HALL? Owner: nights (talk/11_GUILD_HALL). Halls and shops are both reserved servers of this same place. Whoever reserved one left a note under its id (server/Link):
-- { kind = "hall" } or { kind = "shop", host = user id }. No note, or none to be read: it is a shop, as it always was. The server tells its clients: workspace attribute Hall = true | false
local HallMode = { on = false, note = nil :: any }
if game:GetService("RunService"):IsServer() then
	local id = game.PrivateServerId
	if type(id) == "string" and id ~= "" and game.PrivateServerOwnerId == 0 then
		for i = 1, 3 do
			local ok, n = pcall(function() return game:GetService("MemoryStoreService"):GetHashMap("Servers_1"):GetAsync(id) end)
			if ok then HallMode.note = if type(n) == "table" then n else nil break end
			task.wait(0.4 * i)
		end
		HallMode.on = HallMode.note ~= nil and HallMode.note.kind == "hall"
	end
	workspace:SetAttribute("HallTest", if HallMode.on and HallMode.note.test ~= nil then true else nil) -- the owner's test hall (server/HallTest)
	workspace:SetAttribute("Hall", HallMode.on)
else
	local t = os.clock()
	while workspace:GetAttribute("Hall") == nil and os.clock() - t < 25 do task.wait() end
	HallMode.on = workspace:GetAttribute("Hall") == true
end
return HallMode
