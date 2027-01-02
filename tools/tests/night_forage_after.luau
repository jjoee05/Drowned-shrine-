--!nocheck
-- lune run tools/tests/night_forage_after   somebody else's errand (Night.play, the real one) in the wood where the oak fell: the oak is down while he is there, and the place is put back after. Owner: nights
local process = require("@lune/process")
local Mock = require("./mock")
local w = Mock.new({ seed = 3, quiet = true })
local Night = w.require("src/server/Night.luau")
local Stroll = w.require("src/server/Stroll.luau")
local D = w.require("src/server/State.luau").data
D.flags.missions = { oak = { n = 1, tries = 1 } }
local seen, undone, inside = 0, 0, nil
local old = Stroll.after.oak
Stroll.after.oak = function(map, flags) seen += 1 assert(flags.missions.oak.n == 1) return function() undone += 1 end end
local done = false
w.spawn(function()
	Night.play({ id = "forage", area = "Area_oak", title = "x", minutes = 0.05, module = { run = function() inside = seen return { success = false, materials = {} } end, play = function() return {} end } })
	Night.play({ id = "oak", area = "Area_oak", title = "x", minutes = 0.05, module = { run = function() return { success = false, materials = {} } end } })
	done = true
end)
w.run(120)
print(`night_forage_after: done {done}, changed {seen} (before it began: {inside}), put back {undone}`)
process.exit(if done and seen == 1 and undone == 1 then 0 else 1)
