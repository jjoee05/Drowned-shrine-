--!nonstrict
-- FROM THE TITLE STRAIGHT TO THE GUILD HALL. Owner: hands. Does nothing at all while Shared/HallWay.TITLE is off.
-- He goes alone: nobody else's evening is decided at a title. His save is only read here, never begun: when he leaves, server/Game gives it back by itself (the host left before the game began), and the hall waits for it.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Way = require(Shared.HallWay)
local State = require("./State")
local Players = require("./Players")
local Gate = require("./LoadGate")
local Link = require("./Link")
local Cast = require("./Cast")
local Title = { going = {} :: { [Player]: boolean } }
function Title.go(p: Player): boolean
	local t = State.data.title
	if State.data.phase ~= "Title" or Title.going[p] or not t or t.host ~= Players.uid(p) or t.ready == false or not Way.may(t.save) then return false end
	Title.going[p] = true
	Gate.cover("The Guild Hall", "The carriage is at the door.", { p })
	local code = Link.hall(1)
	local sent, why = false, "no hall"
	if code then sent, why = Link.send(code, { p }) end
	if not sent then
		warn("[HallTitle] " .. tostring(why))
		Title.going[p] = nil
		if p.Parent then
			Gate.lift({ p })
			Cast.toast("hall_no", {}, "No carriage came. Try again, or go to your shop.", "bad", "moon", { p })
		end
		return false
	end
	task.delay(25, function() -- turned away at the last moment: he is still here, and may choose again
		Title.going[p] = nil
		if p.Parent then Gate.lift({ p }) end
	end)
	return true
end
function Title.start()
	Net.on("TitleHall", function(p) Title.go(p) end)
end
return Title
