--!nocheck
-- lune run tools/tests/away_catalogue : the real Catalogue panel in the UI stub at every stage, on pad, touch and mouse; what it sends; and the server refusing a room the story has not found. Owner: shop.
local process = require("@lune/process")
local Stub, scenes = require("../uishot/stub"), require("../uishot/scenes")
local Items = require("../../src/shared/Items")
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL " .. m) end end
local GATE = { { certFirst = true }, { missions = { wood = { n = 1, tries = 1 } } }, { missions = { glade = { n = 1, tries = 1 } } }, { missions = { church = { n = 1, tries = 1 } } }, { missions = { cliffs = { n = 1, tries = 1 } } } }
local function open(o)
	local W = Stub.new({ w = o.w or 1920, h = o.h or 1080, device = o.device or "gamepad" })
	W.UI = scenes.boot(W, scenes.closing and scenes.closing(o.state) or o.state)
	W.fire("Open", "Catalogue", {})
	W.step(1)
	return W
end
local function base(s, coins, flags) return { phase = "Closing", players = { ["1"] = { name = "Jo", coat = 1, ready = false, hp = 100, maxHp = 100, where = "Shop" } }, day = 6, stage = s, chapter = s, coins = coins, rep = 60, wands = {}, upgrades = if s == 1 and next(flags) then { cart2 = true, cart3 = true } else {}, flags = flags or {}, materials = {}, bought = {} } end
local function find(W, n) return W.panel() and W.panel().root:FindFirstChild(n, true) end
local function last(W) for i = #W.sent, 1, -1 do if W.sent[i][1] == "BuyUpgrade" then return W.sent[i][2] end end return nil end
local function tap(W, b) b.Activated:Fire() W.step(0.2) end
for s = 1, 6 do
	for _, v in { { "gamepad", 1920, 1080 }, { "touch", 844, 390 }, { "keyboard", 1366, 768 } } do
		local W = open({ device = v[1], w = v[2], h = v[3], state = base(s, 1e5, GATE[s]) })
		check(W.UI.current == "Catalogue", `stage {s} {v[1]}: did not open`)
		check(#W.errors == 0, `stage {s} {v[1]}: ` .. table.concat(W.errors, " | "))
		local b = find(W, "Build")
		if s < 6 then
			check(b, `stage {s}: rich, and the room is found, but it cannot be built`)
			if b then tap(W, b) check(last(W) == "stage", `stage {s}: Build did not ask the server`) end
			W.fire("State", { building = s + 1, coins = 5 }, false)
			W.step(0.3)
			check(not find(W, "Build"), `stage {s}: it can be bought twice`)
		else check(not b, "nothing left to build at six") end
		for _, u in Items.upgrades do local r = find(W, "Buy_" .. u.id) check((r ~= nil) == (u.stage <= s + 1 and (not u.only or u.only == s)), `stage {s}: {u.id} listed wrongly`) end
	end
	if s < 6 then
		check(not find(open({ state = base(s, 1e5, {}) }), "Build"), `stage {s}: money alone shows a Build button`)
		local W = open({ state = base(s, 3, GATE[s]) })
		local b = find(W, "Build")
		check(b and b:GetAttribute("Off"), `stage {s}: poor, but the button is on`)
	end
end
local W = open({ state = base(1, 25, { certFirst = true }) })
tap(W, find(W, "Buy_whetstone"))
check(last(W) == "whetstone", "a fitting was not asked for")
W.fire("State", { upgrades = { whetstone = true }, coins = 3 }, false)
W.step(0.2)
local n = #W.sent
tap(W, find(W, "Buy_whetstone")) tap(W, find(W, "Buy_teapot"))
check(#W.sent == n, "it asks for what is owned, or cannot be paid")
tap(W, find(W, "Tab_store"))
check(find(W, "Buy_s_ash") and not find(W, "Buy_s_yew"), "the stores show the wrong shelf")
print(if bad == 0 then "away_catalogue: all good" else bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
