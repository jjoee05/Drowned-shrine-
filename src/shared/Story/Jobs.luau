--!strict
-- NIGHT JOBS (pure). Owner: writer.
-- Jobs[id] = { id, kind="legend"|"forage"|"commission", title, blurb (Mother Tansy's words), area = map name, danger 0..5, reward (text), chapter, core? (material id),
--   goals = {[step]=objective line}, win = {lines}, lose = {lines} }     ids: oak wood bridge glade church cliffs dragon forage finale
-- Jobs.commissions = { {id, from, title, text, want (Wants id), minGrade, reward} }   Jobs.goal(id, step) -> string
local Jobs = {} :: { [string]: any }
Jobs.oak = { id = "oak", kind = "legend", title = "The Falling Oak", blurb = "It's been about to fall for ninety years. Help it make up its mind.", area = "Area_oak", danger = 1, reward = "Oak heart-grain", chapter = 1, core = "oak",
	goals = { grain = "Find the grain: walk round the oak and listen", notch = "Cut the notch on the side it should fall", saw = "Saw in time. Breathe with the blade", steer = "Steer the fall between the markers", wights = "Something was asleep in there. Fight!", leave = "Take the wood back to the lantern" }, win = { "Down like a gentleman." }, lose = { "The oak is still thinking about it." } }
Jobs.forage = { id = "forage", kind = "forage", title = "A Quiet Forage", blurb = "Sticks, feathers, resin. Nothing with a name. Take a basket and don't be clever.", area = "Area_wood", danger = 0, reward = "Woods, feathers, odds and ends", chapter = 1, goals = { find = "Fill the bag. Head for the lantern when you've had enough" }, win = { "Full bag, dry socks. That's a triumph." }, lose = { "Dawn caught you. It does that." } }
Jobs.wood = { id = "wood", kind = "legend", title = "The Walking Wood", blurb = "One of them has a light in it. Don't blink all at once.", area = "Area_wood", danger = 2, reward = "Heartwood", chapter = 2, core = "heartwood", goals = {}, win = {}, lose = {} }
Jobs.bridge = { id = "bridge", kind = "legend", title = "The Bridge Troll", blurb = "His name is Grumbold. He's not angry, he's lonely. It looks the same from underneath.", area = "Area_bridge", danger = 2, reward = "A troll's whisker", chapter = 2, core = "whisker", goals = {}, win = {}, lose = {} }
Jobs.glade = { id = "glade", kind = "legend", title = "The Unicorn's Trial", blurb = "It does what you do. So be somebody worth copying.", area = "Area_glade", danger = 2, reward = "Unicorn hair", chapter = 3, core = "unicorn_given", goals = {}, win = {}, lose = {} }
Jobs.church = { id = "church", kind = "legend", title = "The Drowned Bell", blurb = "Ring it and the serpent comes. Ring it wrong and the serpent comes to you.", area = "Area_church", danger = 3, reward = "A serpent's scale", chapter = 4, core = "serpent", goals = {}, win = {}, lose = {} }
Jobs.cliffs = { id = "cliffs", kind = "legend", title = "The Last Ember", blurb = "Something is dying at the bottom of the cliff that ought to be at the top. Mind the wind.", area = "Area_cliffs", danger = 4, reward = "A phoenix plume", chapter = 5, core = "phoenix", goals = {}, win = {}, lose = {} }
Jobs.dragon = { id = "dragon", kind = "legend", title = "The Dragon", blurb = "I've no advice. I've a very good view from here, and I'm keeping it.", area = "Area_mountain", danger = 5, reward = "A dragon's heartstring", chapter = 6, core = "dragon_cinder", goals = {}, win = {}, lose = {} }
Jobs.raid = { id = "raid", kind = "event", title = "The Hushed Are in the Shop", blurb = "", area = "", danger = 3, reward = "", chapter = 4, goals = { fight = "Drive them out before they open the vault" }, win = {}, lose = {} }
Jobs.finale = { id = "finale", kind = "event", title = "The Unmaking", blurb = "", area = "", danger = 5, reward = "", chapter = 6, goals = {}, win = {}, lose = {} }
Jobs.commissions = {}
function Jobs.goal(id: string, step: string): string
	local j = Jobs[id]
	return j and j.goals and j.goals[step] or ""
end
return Jobs
