--!nonstrict
-- THE WAY TO THE GUILD HALL from a shop. Owner: nights. Reached from the map only (talk/11: not the way in until it is tested with twelve and Jamie has walked it). Called by server/Stroll for the place "hall".
-- The owner of the shop takes everybody with him: a shop is never left open without him. Anybody else may go alone.
local Shared = game:GetService("ReplicatedStorage").Shared
local WM = require(Shared.WorldMap)
local State = require("./State")
local Players = require("./Players")
local Gate = require("./LoadGate")
local Cast = require("./Cast")
local Save = require("./Save")
local Link = require("./Link")
local HallDoor = { going = false }
local D = State.data
function HallDoor.owner(p: Player) return Save.key == "shop_" .. Players.uid(p) end
function HallDoor.go(p: Player): (boolean, string?)
	if HallDoor.going then return false, "busy" end
	local ok, why = WM.can("hall", D, true)
	if not ok then
		Cast.toast("hall_no", {}, why, "info", "moon", { p })
		return false, why
	end
	local owner = HallDoor.owner(p)
	if owner and D.phase == "Day" and #Players.list() > 0 then
		Cast.toast("hall_no", {}, "The shop is open, and it is your shop. After closing.", "info", "moon", { p })
		return false, "open"
	end
	HallDoor.going = true
	local who = if owner then Players.list() else { p }
	Gate.cover("The Guild Hall", "The carriage is at the door.", who)
	if owner then Save.write() end -- and once more as they leave, and for good when this server closes
	local code = Link.hall(#who)
	local sent, err = false, "no hall"
	if code then sent, err = Link.send(code, who) end
	HallDoor.going = false
	if not sent then
		warn("[HallDoor] " .. tostring(err))
		Gate.lift(who)
		Cast.toast("hall_no", {}, "No carriage came. Try again in a moment.", "bad", "moon", who)
		return false, err
	end
	task.delay(25, function() Gate.lift(who) end) -- whoever Roblox turned away at the last moment sees his shop again
	return true
end
return HallDoor
