--!strict
-- THE GRAPHICS DEMO (Jamie, 29 Dec 15:10: "a demo of the graphics, I want to see the starting cart, have a button which instantly upgrades so I can see next ones and I also want to see the town and the
-- characters I can cycle through"; 15:35: "I want the demo on Roblox"). on = true: the game opens as the demo (server/Demo, client/Demo) and nothing of the real game runs or is saved. false: the game. Owner: people chat.
-- Both live in the same place now: the server everybody arrives on is the demo; its Play button takes you to a server of your own (a reserved one), and that one runs the game. The server tells its clients which it is.
local on = true
if game:GetService("RunService"):IsServer() then
	on = not (game.PrivateServerId ~= nil and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0)
	workspace:SetAttribute("Mode", if on then "look" else "play")
else
	local t = os.clock()
	while workspace:GetAttribute("Mode") == nil and os.clock() - t < 25 do task.wait() end
	on = workspace:GetAttribute("Mode") ~= "play"
end
return {
	on = on,
	nights = {
		{ "oak", "The Falling Oak", "A great tree is coming down. Save its heart" }, { "wood", "The Walking Wood", "Something is moving the trees" }, { "bridge", "The Bridge Troll", "He wants an answer, or a wand" },
		{ "glade", "The Unicorn", "Be very quiet" }, { "church", "The Drowned Bell", "It still rings, under the water" }, { "cliffs", "The Last Ember", "A nest on the cliff, and a cold wind" }, { "dragon", "The Dragon", "Up on the mountain. Good luck" },
	} :: { { string } },
	stages = {
		{ map = "Area_road", name = "The handcart", sub = "Where you start: a forest road and one lantern" },
		{ map = "Area_road2", name = "The bigger cart", sub = "A roof, a proper counter, more wands" },
		{ map = "Area_road3", name = "The wagon", sub = "The last one on the road" },
		{ map = "Shop2", stage = 2, name = "The wagon in Lantern Lane", sub = "In town, outside a shop that is still shut" },
		{ map = "Shop3", stage = 3, name = "Your first real shop", sub = "The door is open. Walk in" },
		{ map = "Shop4", stage = 4, name = "The shop grows", sub = "More rooms, and a vault under the floor" },
		{ map = "Shop5", stage = 5, name = "The big shop", sub = "Upstairs is open" },
		{ map = "Shop6", stage = 6, name = "The great wand shop", sub = "As big as it gets" },
	} :: { { map: string, stage: number?, name: string, sub: string } },
	small = {
		{ id = "crake", name = "Isidor Crake", trade = "Puts out lights. The one you duel", line = "You keep a light in the window. How brave. I could see it from the other side of the wood.", more = { "Do go on. I like to watch people work while they still can see to do it." } }, { id = "rafe", name = "Rafe", trade = "Eighteen, wants a practice duel", line = "I am eighteen. Well, I am eighteen tomorrow. Do you want to practise? I promise I will only aim at your hat.", more = { "I have been practising on a fence post. The fence post won, but only just." } },
		{ id = "granny", name = "Granny", trade = "Wants to know if her wand still works", line = "It used to hum, dear. Would you listen for me? My ears went before the wand did.", more = { "It was my wedding present. I got the wand, and he got me." } }, { id = "thief", name = "The thief", trade = "Grabs a wand and runs for the trees", line = "I was only looking. You can look, can you not? It is dark. I was looking closely.", more = { "Which one would you say is the lightest? No reason." } },
	} :: { { id: string, name: string, trade: string, line: string?, more: { string }? } },
}
