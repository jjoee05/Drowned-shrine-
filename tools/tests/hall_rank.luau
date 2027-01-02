--!nocheck
-- lune run tools/tests/hall_rank : the moment a rank is given (client/RankView, UI/RankUp): never at the start, never in a fight or over a page, once for two steps at a time; pad, phone and keys close it
local process = require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
for _, d in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } } do
	local m = d[1]
	local W = Stub.new({ device = d[1], touch = d[1] == "touch", w = d[2], h = d[3] })
	local rank, tell = nil, nil
	W.player.GetAttribute = function(_, k) return if k == "Rank" then rank else nil end
	W.player.GetAttributeChangedSignal = function(_, k) return { Connect = function(_, fn) if k == "Rank" then tell = fn end return { Disconnect = function() end } end } end
	W.UI = scenes.boot(W, { phase = "Day", day = 1, players = scenes.players })
	W.require("src/client/RankView.luau").start()
	local function set(r) rank = r tell() W.step(2.5) end
	W.step(1)
	W.step(9) W.UI.close() W.step(0.5) -- the story so far has been read
	set(2) check(W.UI.current == nil, m .. ": what he was before he came is no news: " .. tostring(W.UI.current))
	W.fire("State", { phase = "Night" }, false) set(3) check(W.UI.current == nil, m .. ": not in a fight")
	set(4) W.fire("State", { phase = "Day" }, false) W.UI.open("Pause") W.step(3) check(W.UI.current == "Pause", m .. ": not over another page")
	W.UI.close() W.step(4)
	check(W.UI.current == "RankUp", m .. ": now")
	local f = W.panel().root:FindFirstChild("Name", true)
	check(f and W.raw(f, "Text") == "You are a Master", m .. ": two steps, one moment")
	W.press("Back") W.step(0.6) if W.UI.current then W.press("Back") W.step(0.6) end
	check(W.UI.current == nil, m .. ": closed")
	set(4) check(W.UI.current == nil, m .. ": the same again is no news") set(3) check(W.UI.current == nil, m .. ": nor is a lower one")
	check(#W.errors == 0, m .. ": " .. table.concat(W.errors, " | "))
end
print(if bad == 0 then `hall_rank: all good, {n} checks` else `hall_rank: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
