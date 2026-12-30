--!nocheck
-- lune run tools/ui_film <core|flick> [fps] → build/film/<step>.json + _ui.json : a bench step that has no 3D stage, played by the photographer's bot through the real panel. Draw it with tools/forge_film.mjs --ui --back picture.jpg
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local Stub, S = require("./uishot/stub"), require("./uishot/scenes")
local step, FPS = process.args[1], tonumber(process.args[2] or "30")
local W = Stub.new({ w = 1920, h = 1080, device = "gamepad" })
local frames, ui, heard, real, left = {}, {}, 0, W.step, 0
local UI
local function snap()
	local fr = { d = {}, fx = {}, flows = {}, snd = {}, cam = { { 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1 }, 40 }, light = { 1, "ffffff" }, hot = { 0, 0, 0, 0 } }
	for i = heard + 1, #W.sounds do table.insert(fr.snd, { W.sounds[i], 1, 1 }) end
	heard = #W.sounds
	table.insert(frames, fr)
	table.insert(ui, W.dump())
end
local on = false
W.step = function(dt)
	while dt > 1e-6 do
		local d = math.min(dt, 1 / 60)
		real(d)
		dt -= d
		left += d
		if on and left >= 1 / FPS - 1e-6 then left -= 1 / FPS snap() end
	end
end
W.spawn(function()
	UI = S.boot(W, { phase = "Dawn", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, upgrades = {} })
	W.fire("CraftBegin", { jobId = "j7", wood = "yew", core = "phoenix", design = { rune = "leaf", handle = "brass", length = 11, pattern = "acorn" }, pattern = "acorn", steps = { step } })
end)
W.step(0.5)
on = true
W.step(2.8)
local t = 0
while t < 24 do
	local d = UI and UI.current == "Bench" and W.panel() and W.panel().debug()
	if not d or d.over then break end
	S.play(W, UI, 0.25)
	t += 0.25
end
W.move = W.v2(0, 0)
W.step(2.6)
fs.writeFile("build/film/" .. step .. ".json", serde.encode("json", { fps = FPS, S = 4, parts = {}, frames = frames, acts = {}, hotR = 10, fx = {}, key = { p = { 0, 5, 0 }, r = 10 }, fill = { p = { 0, 5, 0 }, r = 10, b = 1, k = "ffffff" } }))
fs.writeFile("build/film/" .. step .. "_ui.json", serde.encode("json", ui))
print(step, #frames, "frames; errors:", table.concat(W.errors, " | "), "sounds", #W.sounds)
