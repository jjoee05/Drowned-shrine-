--!strict
-- NIGHT JOBS (pure). Owner: writer.
-- Jobs[id] = { id, kind="legend"|"forage"|"commission", title, blurb (Mother Tansy's words), area = map name, danger 0..5, reward (text), chapter, core? (material id),
--   goals = {[step]=objective line}, win = {lines}, lose = {lines} }     ids: oak wood bridge glade church cliffs dragon forage finale
-- Jobs.commissions = { {id, from, title, text, want (Wants id), minGrade, reward} }   Jobs.goal(id, step) -> string
local Jobs = {} :: { [string]: any }
Jobs.oak = { id = "oak", kind = "legend", title = "The Falling Oak", blurb = "It's been about to fall for ninety years. Help it make up its mind.", area = "Area_oak", danger = 1, reward = "Oak heart-grain", chapter = 1, core = "oak",
	goals = { grain = "Find the grain: walk round the oak and listen", notch = "Cut the notch on the side it should fall", saw = "Saw in time. Breathe with the blade", steer = "Steer the fall between the markers", wights = "Something was asleep in there. Fight!", leave = "Take the wood back to the lantern" }, win = { "Down like a gentleman." }, lose = { "The oak is still thinking about it." } }
Jobs.forage = { id = "forage", kind = "forage", title = "A Quiet Forage", blurb = "Sticks, feathers, resin. Nothing with a name. Take a basket and don't be clever.", area = "Area_wood", danger = 0, reward = "Woods, feathers, odds and ends", chapter = 1, goals = { find = "Fill the bag. Head for the lantern when you've had enough" }, win = { "Full bag, dry socks. That's a triumph." }, lose = { "Dawn caught you. It does that." } }
Jobs.commissions = {}
function Jobs.goal(id: string, step: string): string
	local j = Jobs[id]
	return j and j.goals and j.goals[step] or ""
end
return Jobs
