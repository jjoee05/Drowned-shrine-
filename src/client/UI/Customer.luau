--!nonstrict
-- There is no counter screen any more (Jamie, 30 Dec: "I just want to give them the wand and not have to enter like a specific thing to do so"). A wand is given to the person: client/FolkGive, server/Customers.
-- If something still asks for this panel, it gives the wand in the hand and is gone at once. Owner: characters.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Theme = require("./Theme")
return function(ui)
	local c = ui.data.customer
	if c and c.stage == "talking" then Net.send("OfferWand") end
	task.defer(function() ui.close() end)
	return { root = Theme.box(ui.canvas, 0, 0, 0, 0, { name = "Customer" }), selfOpen = true, context = "ui", full = false, dim = 0 }
end
