--!nocheck
local Stub = require("./stub")
local S = {}
local L = {}
function L.theme(W)
	local T = W.require("src/client/UI/Theme")
	local g = T.new("ScreenGui", { Name = "T", Parent = W.playerGui })
	local c = T.canvas(g)
	T.desk(c, 0, 0, 1920, 1080)
	local p = T.parchment(c, 80, 80, 560, 640, { seed = 4, rot = -1.5, z = 10 })
	T.text(p, "Leave to Carry a Wand", 40, 40, 480, 70, { font = T.F.head, size = 46, align = "c" })
	T.rule(p, 60, 120, 440)
	T.text(p, "The bearer may wave, flourish and point, but not at horses, bishops or the weather.", 50, 150, 460, 200, {})
	T.text(p, "It must light candles. It must not light curtains.", 50, 300, 460, 200, { font = T.F.hand, size = 36, color = T.ink[1] })
	T.waxSeal(p, 430, 540, 150, { letter = "V" })
	local q = T.parchment(c, 700, 90, 420, 300, { tone = "old", seed = 9, rot = 2, z = 10 })
	T.text(q, "Old & stained", 30, 30, 360, 60, { font = T.F.news, size = 50 })
	T.parchment(c, 1160, 60, 340, 220, { tone = "grey", seed = 2, z = 10 })
	T.parchment(c, 1540, 60, 300, 220, { tone = "blue", seed = 3, z = 10, lines = 34 })
	T.ribbon(c, 740, 440, 460, 76, { text = "Masterpiece", z = 12 })
	T.brassButton(c, 720, 580, 380, 84, { text = "Open the shop", action = "Confirm", z = 12 })
	T.brassButton(c, 1130, 580, 330, 84, { text = "Call the guards", color = "red", action = "Alt", z = 12 })
	T.brassButton(c, 1490, 580, 330, 84, { text = "Very well", color = "green", z = 12 })
	local b = T.paperButton(c, 720, 700, 560, 74, { text = "When does a baker start work?", z = 12, rot = -1 })
	T.paperButton(c, 720, 800, 560, 74, { text = "Come far?", z = 12, rot = 0.7, seed = 7 })
	local off = T.brassButton(c, 1320, 700, 330, 74, { text = "Not yet", z = 12 })
	T.enable(off, false)
	local set = T.meter(c, 1320, 820, 420, 40, { color = T.C.bottle, z = 12 })
	set(0.6, true)
	local inner = T.woodFrame(c, 1240, 310, 580, 230, { z = 11 })
	T.text(inner, "Lantern Lane", 0, 0, 512, 162, { font = T.F.title, size = 80, color = T.C.honey, align = "c", v = "m" })
	T.closeButton(c, 1840, 60)
	T.pushFocus(c, b)
	W.step(1)
end
S.list = L
function S.run(name, w, h, device)
	local W = Stub.new({ w = w, h = h, device = device })
	local fn = L[name] or error("no scene " .. name)
	W.spawn(function() fn(W) end)
	return W
end
return S
