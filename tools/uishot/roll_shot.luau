--!nocheck
-- the luck meter and what is said after it, over a picture: <rarity>_<seconds> w h device. tools/roll_ui.mjs draws it. Owner: reveal chat
local process, serde = require("@lune/process"), require("@lune/serde")
local Stub, scenes = require("./stub"), require("./scenes")
local r, t = string.match(process.args[1], "^r(%d)_(%d+)$")
r, t = tonumber(r), tonumber(t) / 10
local W = Stub.new({ w = tonumber(process.args[2]) or 1920, h = tonumber(process.args[3]) or 1080, device = process.args[4] or "gamepad" })
W.mods["src/client/RevealStage"] = { start = function(_, o) o.onLive() local s = { skip = function() end, turn = function() end, nudge = function() end, close = function() end } s.go = o.onBurst W.burst = o return s end }
W.spawn(function()
	scenes.boot(W, { phase = "Day", stage = 2, players = { ["1"] = { name = "Jo", coat = 1 } } })
	local w = table.clone(scenes.wands and scenes.wands.w1 or { id = "w1" }) w.name = "Quiet Stormpine Wand"
	W.fire("CraftReveal", { wand = w, by = "Jo", exploded = false, coop = false, roll = { r = r, luck = 1, oneIn = ({ 1, 4, 15, 68, 555, 5454, 60000 })[r], new = r > 4 } })
	for _ = 1, t * 60 do W.step(1 / 60) local d = W.panel().debug() if d.roll.done and not d.label then W.burst.onBurst() end end
	W.step(0.4)
end)
print(serde.encode("json", { nodes = W.dump(), count = W.count() }))
