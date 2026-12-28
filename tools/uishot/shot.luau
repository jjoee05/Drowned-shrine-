--!nocheck
-- lune run tools/uishot/shot <scene> <w> <h> <device> → last line = JSON {nodes, count}. Scenes live in scenes.luau.
local process, serde = require("@lune/process"), require("@lune/serde")
local scenes = require("./scenes")
local name, w, h, device = process.args[1], tonumber(process.args[2]) or 1920, tonumber(process.args[3]) or 1080, process.args[4] or "gamepad"
local W = scenes.run(name, w, h, device)
print(serde.encode("json", { nodes = W.dump(), count = W.count() }))
