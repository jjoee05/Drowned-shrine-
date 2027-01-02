--!nonstrict
-- THE FOURTEENTH SHIELD, when. Owner: day. Times: Shared/HallHonour; shown by client/HallHonour. server/HallRoom calls Honour.start(Saves) once.
-- Who has all thirteen lamps (attribute Makers, written by HallRoom from his own save) and has stood by the hearth long enough is honoured, once in his save (flags.fourteenth). Everybody in the hall sees it. One at a time.
local Shared = game:GetService("ReplicatedStorage").Shared
local H, Net = require(Shared.HallHonour), require(Shared.Net)
local Maps, Players = require("./Maps"), require("./Players")
local MAP = "Area_hall"
local ALL = string.rep("1", H.N)
local Honour: any = { free = nil } -- free(p) → false while he trades or duels
local stood: { [any]: number } = {}
local busy = 0
function Honour.step(Saves, now: number, dt: number)
	local m = Maps.marker("Hearth", MAP)
	if not m then return end
	for _, p in Players.list() do
		local save = Saves.saveOf(Players.uid(p))
		local flags = save and save.flags
		if type(flags) == "table" and flags.fourteenth and not p:GetAttribute("Fourteenth") then p:SetAttribute("Fourteenth", true) end -- an old honour: his shield hangs bare
		local r = Players.root(p)
		local near = r and (r.Position - m.Position).Magnitude < H.NEAR
		if save and near and p:GetAttribute("Makers") == ALL and not p:GetAttribute("Fourteenth") and (not Honour.free or Honour.free(p)) then
			stood[p] = (stood[p] or 0) + dt
			if stood[p] >= H.STAY and now >= busy then
				-- first the save, then the show: a hall that goes down in the middle owes nobody anything
				local ok = Saves.change(Players.uid(p), function(s) s.flags = s.flags or {} s.flags.fourteenth = true end)
				if ok ~= false then
					busy, stood[p] = now + H.END + 2, nil
					p:SetAttribute("Fourteenth", true)
					Net.all("Cutscene", "HallHonour", { user = p.UserId, name = p.DisplayName })
				else
					stood[p] = H.STAY - 5 -- his bag was being written: in a moment again
				end
			end
		elseif not near then
			stood[p] = nil
		end
	end
	for p in stood do if not p.Parent then stood[p] = nil end end
end
function Honour.start(Saves)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, e = pcall(Honour.step, Saves, os.clock(), 0.5)
			if not ok then warn("[HallHonour] " .. tostring(e)) task.wait(10) end
		end
	end)
end
return Honour
