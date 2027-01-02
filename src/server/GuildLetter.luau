--!nonstrict
-- Brings the Guild's letter (Shared/GuildLetter) and puts it away when somebody in this shop has read it. Owner: craft.
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS.Shared.Net)
local Letter = require(RS.Shared.GuildLetter)
local State = require("./State")
local Cast = require("./Cast")
local Post = {}
function Post.step() if Letter.due(State.data) then Cast.flag("guildLetter", "here") end end
function Post.read() if State.data.flags.guildLetter == "here" then Cast.flag("guildLetter", "read") end end
function Post.start()
	if not Letter.ON then return end
	Net.on("GuildLetter", function() Post.read() end)
	task.spawn(function()
		while true do
			task.wait(3)
			Post.step()
		end
	end)
end
return Post
